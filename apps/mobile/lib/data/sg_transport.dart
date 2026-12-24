// @summary Gateway transport: authenticated WebSocket receive stream with jittered reconnect backoff and idempotent HTTP relay uploads.
// SG:ENG-28 — reconnect with exponential backoff and jitter, idempotency keys for sends, and inbound frame parsing on the worker pool.
// SG:PRF-02 — WebSocket frame parsing runs on the worker pool; network sockets and HTTP live in the data layer, never in widgets.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'sg_worker_pool.dart';

/// Exponential backoff with jitter for reconnects and retries.
class SgBackoffPolicy {
  const SgBackoffPolicy({
    this.base = const Duration(milliseconds: 500),
    this.max = const Duration(seconds: 30),
    this.factor = 2.0,
    this.jitter = 0.5,
  });

  final Duration base;
  final Duration max;
  final double factor;

  /// Fraction of the computed delay that may be added as random jitter (0..1).
  final double jitter;

  /// Delay before attempt [attempt] (1-based). Equal jitter: half fixed, half
  /// random, so a noisy network does not synchronise retries.
  Duration delayFor(int attempt, Random random) {
    final safeAttempt = attempt < 1 ? 1 : attempt;
    var micros = base.inMicroseconds.toDouble();
    for (var i = 1; i < safeAttempt; i++) {
      micros *= factor;
      if (micros >= max.inMicroseconds) {
        micros = max.inMicroseconds.toDouble();
        break;
      }
    }
    final capped = micros.clamp(0, max.inMicroseconds.toDouble());
    final jitterRange = capped * jitter.clamp(0.0, 1.0);
    final extra = jitterRange == 0 ? 0.0 : random.nextDouble() * jitterRange;
    return Duration(microseconds: (capped + extra).round());
  }
}

/// Permanent send failure such as a rejected envelope; retrying cannot help.
class SgPermanentSendError implements Exception {
  const SgPermanentSendError(this.statusCode, this.reason);

  final int statusCode;
  final String reason;

  @override
  String toString() => 'SgPermanentSendError($statusCode: $reason)';
}

/// Transient send failure; the outbox retries with backoff.
class SgTransientSendError implements Exception {
  const SgTransientSendError(this.reason);

  final String reason;

  @override
  String toString() => 'SgTransientSendError($reason)';
}

/// Uploads one opaque encrypted envelope for a message id. Implementations
/// send an idempotency key so retries never deliver twice.
abstract interface class SgRelaySender {
  Future<void> sendEnvelope({
    required String username,
    required String deviceId,
    required String messageId,
    required Uint8List payload,
  });

  Future<void> close();
}

/// HTTP implementation against the gateway `POST /v1/messages/{username}`.
/// The message id travels as `Idempotency-Key`; the server drops duplicates.
class SgHttpRelaySender implements SgRelaySender {
  SgHttpRelaySender({
    required this.baseUri,
    required this.accessToken,
    HttpClient? client,
  }) : _client = client ?? HttpClient();

  final Uri baseUri;
  final String accessToken;
  final HttpClient _client;

  @override
  Future<void> sendEnvelope({
    required String username,
    required String deviceId,
    required String messageId,
    required Uint8List payload,
  }) async {
    final target = baseUri.resolve(
      '/v1/messages/${Uri.encodeComponent(username)}',
    );
    final body = jsonEncode(<String, Object?>{
      'envelopes': <Map<String, Object?>>[
        <String, Object?>{
          'device_id': deviceId,
          'bytes': base64Encode(payload),
          'class': 'message',
        },
      ],
    });
    try {
      final request = await _client.postUrl(target);
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');
      request.headers.set('Idempotency-Key', messageId);
      request.headers.contentType = ContentType.json;
      request.add(utf8.encode(body));
      final response = await request.close();
      final responseBody = await utf8.decoder.bind(response).join();
      final status = response.statusCode;
      if (status >= 200 && status < 300) return;
      if (status >= 400 && status < 500 && status != 408 && status != 429) {
        throw SgPermanentSendError(status, responseBody);
      }
      throw SgTransientSendError('http_$status');
    } on SgPermanentSendError {
      rethrow;
    } on SgTransientSendError {
      rethrow;
    } on Object catch (error) {
      throw SgTransientSendError(error.runtimeType.toString());
    }
  }

  @override
  Future<void> close() async {
    _client.close(force: true);
  }
}

/// Authenticated WebSocket for inbound envelopes. It reconnects on its own
/// with jittered backoff and parses every text frame on the worker pool.
class SgGatewayWebSocket {
  SgGatewayWebSocket({
    required this.baseUri,
    required this.accessToken,
    this.pool,
    this.backoff = const SgBackoffPolicy(),
    Random? random,
    this.reconnectDelayOverride,
  }) : _random = random ?? Random.secure();

  final Uri baseUri;
  final String accessToken;
  final SgWorkerPool? pool;
  final SgBackoffPolicy backoff;
  final Random _random;

  /// Test hook that replaces the computed backoff delay.
  final Duration Function(Duration computed)? reconnectDelayOverride;

  final StreamController<Map<String, Object?>> _frames =
      StreamController<Map<String, Object?>>.broadcast();
  WebSocket? _socket;
  bool _running = false;
  int _attempts = 0;
  int _connectionCount = 0;
  Future<void>? _loop;

  Stream<Map<String, Object?>> get frames => _frames.stream;

  /// Number of WebSocket connections opened since start.
  int get connectionCount => _connectionCount;

  bool get isConnected => _socket != null;

  /// Starts the receive loop. Each frame is parsed off the UI isolate.
  void start() {
    if (_running) return;
    _running = true;
    _loop = _run();
  }

  Future<void> _run() async {
    while (_running) {
      try {
        final httpUri = baseUri.resolve('/ws');
        final wsUri = httpUri.replace(
          scheme: httpUri.scheme == 'https' ? 'wss' : 'ws',
        );
        final socket = await WebSocket.connect(
          wsUri.toString(),
          headers: <String, Object>{'Authorization': 'Bearer $accessToken'},
        );
        if (!_running) {
          await socket.close();
          return;
        }
        _socket = socket;
        _attempts = 0;
        _connectionCount++;
        await for (final message in socket) {
          if (message is String) {
            final parsed = await _parse(message);
            if (parsed != null && !_frames.isClosed) _frames.add(parsed);
          }
        }
      } on Object {
        // Connection failures are handled by the backoff loop below.
      } finally {
        _socket = null;
      }
      if (!_running) break;
      _attempts++;
      final computed = backoff.delayFor(_attempts, _random);
      final delay = reconnectDelayOverride?.call(computed) ?? computed;
      if (delay > Duration.zero) {
        await Future<void>.delayed(delay);
      }
    }
  }

  Future<Map<String, Object?>?> _parse(String text) async {
    final bytes = Uint8List.fromList(utf8.encode(text));
    final workerPool = pool;
    try {
      if (workerPool != null && !workerPool.isDisposed) {
        return await workerPool.parseJsonObject(bytes);
      }
      return sgParseJsonObject(bytes, sgWorkerMaxFrameBytes);
    } on Object {
      return null;
    }
  }

  /// Sends an acknowledgement for a received queue entry id.
  bool ack(String entryId) {
    final socket = _socket;
    if (socket == null) return false;
    socket.add(jsonEncode(<String, String>{'ack': entryId}));
    return true;
  }

  /// Stops reconnecting, closes the socket and ends the frame stream.
  Future<void> stop() async {
    _running = false;
    final socket = _socket;
    _socket = null;
    if (socket != null) {
      await socket.close();
    }
    final loop = _loop;
    if (loop != null) {
      await loop.timeout(const Duration(seconds: 2), onTimeout: () {});
    }
    await _frames.close();
  }
}
