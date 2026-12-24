// @summary Tests for transport and outbox delivery against a real loopback HTTP and WebSocket server: 100 network flaps deliver exactly once, ordering, expiry and backoff jitter.
// SG:ENG-28 — idempotent retry over real sockets, per-chat FIFO ordering, 30-day undelivered expiry and reconnect with jitter.
// SG:PRF-02 — WebSocket frames are parsed on the worker pool.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_key.dart';
import 'package:sargoshi/data/sg_outbox_delivery.dart';
import 'package:sargoshi/data/sg_transport.dart';
import 'package:sargoshi/data/sg_worker_pool.dart';

SgDatabaseKey _key(int seed) {
  final bytes = Uint8List(sgDatabaseKeyLength);
  for (var index = 0; index < bytes.length; index++) {
    bytes[index] = (seed + index * 11) & 0xff;
  }
  return SgDatabaseKey(bytes);
}

Future<void> _openDb(SgDatabase db) async {
  await db.customSelect('SELECT 1').get();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Flutter tests install a blocking HttpClient mock. These tests use real
  // loopback sockets, so restore the platform HttpClient for this suite.
  HttpOverrides.global = null;

  test('backoff grows exponentially, is capped and adds jitter', () {
    const policy = SgBackoffPolicy(
      base: Duration(milliseconds: 100),
      max: Duration(milliseconds: 1000),
      factor: 2,
      jitter: 0.5,
    );
    final low = Random(1);
    final high = Random(1);
    final first = policy.delayFor(1, low);
    final second = policy.delayFor(2, high);
    final capped = policy.delayFor(20, Random(2));
    expect(first.inMilliseconds, inInclusiveRange(100, 150));
    expect(second.inMilliseconds, inInclusiveRange(200, 300));
    expect(capped.inMilliseconds, inInclusiveRange(1000, 1500));
    final jittered = <int>{};
    final random = Random(7);
    for (var i = 0; i < 20; i++) {
      jittered.add(policy.delayFor(3, random).inMilliseconds);
    }
    expect(jittered.length, greaterThan(1));
  });

  test('flapping the network 100 times during a send delivers exactly once', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    final delivered = <String>{};
    var requests = 0;
    var flapped = 0;
    const flapsBeforeAck = 100;
    server.listen((request) async {
      final key = request.headers.value('idempotency-key');
      final body = await utf8.decoder.bind(request).join();
      requests++;
      if (key != null && key.isNotEmpty) {
        if (delivered.add(key)) {
          // First receipt of this idempotency key: the envelope is accepted.
        }
      }
      if (flapped < flapsBeforeAck) {
        flapped++;
        final socket = await request.response.detachSocket(writeHeaders: false);
        socket.destroy();
        return;
      }
      expect(body, contains('"class":"message"'));
      request.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write('{"accepted":["dev-1"],"stale_devices":[],"missing_devices":[]}');
      await request.response.close();
    });

    final dir = Directory.systemTemp.createTempSync('sg_transport');
    addTearDown(() => dir.deleteSync(recursive: true));
    final key = _key(5);
    final db = SgDatabase(
      sgOpenEncryptedExecutor(File('${dir.path}/outbox.db'), key),
    );
    addTearDown(() async {
      await db.close();
      key.zeroize();
    });
    await _openDb(db);
    await db.writeOutgoingMessage(
      id: 'msg-flap-1',
      chatId: 'recipient',
      payload: Uint8List.fromList(<int>[1, 2, 3, 4]),
      nowMs: 1000,
    );
    var now = 2000;
    final sender = SgHttpRelaySender(
      baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
      accessToken: 'at_test_token_value',
    );
    addTearDown(sender.close);
    final delivery = SgOutboxDelivery(
      db: db,
      sender: sender,
      targetResolver: (chatId) async =>
          const SgOutboxTarget(username: 'recipient', deviceId: 'dev-1'),
      clockMs: () => now,
      backoff: const SgBackoffPolicy(
        base: Duration(milliseconds: 1),
        max: Duration(milliseconds: 4),
        jitter: 0.2,
      ),
      random: Random(3),
    );
    var passes = 0;
    while ((await db.pendingOutbox()).isNotEmpty && passes < 400) {
      await delivery.deliverDue();
      now += 10;
      passes++;
    }
    expect(await db.pendingOutbox(), isEmpty);
    expect(requests, flapsBeforeAck + 1);
    expect(delivered, <String>{'msg-flap-1'});
    final message = (await db.select(db.messages).get()).single;
    expect(message.state, 'sent');
    final remaining = await db.select(db.outboxEntries).get();
    expect(remaining, isEmpty);
  });

  test('per-chat order is strict: a blocked chat does not skip ahead, other chats continue', () async {
    final dir = Directory.systemTemp.createTempSync('sg_order');
    addTearDown(() => dir.deleteSync(recursive: true));
    final key = _key(9);
    final db = SgDatabase(
      sgOpenEncryptedExecutor(File('${dir.path}/order.db'), key),
    );
    addTearDown(() async {
      await db.close();
      key.zeroize();
    });
    await _openDb(db);
    for (final id in <String>['a1', 'a2', 'b1']) {
      await db.writeOutgoingMessage(
        id: id,
        chatId: id.startsWith('a') ? 'chat-a' : 'chat-b',
        payload: Uint8List.fromList(<int>[id.codeUnitAt(0)]),
        nowMs: 100 + id.codeUnitAt(1),
      );
    }
    await db.deferOutboxEntry('a1', attempts: 1, nextAttemptAt: 5000);
    final sentOrder = <String>[];
    final sender = _RecordingSender(script: <String, Object>{
      'a2': const SgTransientSendError('offline'),
    });
    final delivery = SgOutboxDelivery(
      db: db,
      sender: sender,
      targetResolver: (chatId) async =>
          SgOutboxTarget(username: chatId, deviceId: 'dev-1'),
      clockMs: () => 2000,
      backoff: const SgBackoffPolicy(
        base: Duration(milliseconds: 1),
        max: Duration(milliseconds: 2),
        jitter: 0,
      ),
      random: Random(1),
    );
    final result = await delivery.deliverDue();
    // a1 is not due, so a2 must wait; b1 is independent and is sent.
    expect(sentOrder, isEmpty);
    expect(sender.attempts, <String>['b1']);
    expect(result.sent, 1);
    expect(result.deferred, 0);
    final pending = await db.pendingOutbox();
    expect(pending.map((e) => e.messageId), <String>['a1', 'a2']);
    // Now a1 becomes due; a2 after it fails transiently; b1 already sent.
    final delivery2 = SgOutboxDelivery(
      db: db,
      sender: _RecordingSender(
        script: <String, Object>{'a2': const SgTransientSendError('offline')},
        log: sentOrder,
      ),
      targetResolver: (chatId) async =>
          SgOutboxTarget(username: chatId, deviceId: 'dev-1'),
      clockMs: () => 6000,
      backoff: const SgBackoffPolicy(
        base: Duration(milliseconds: 1),
        max: Duration(milliseconds: 2),
        jitter: 0,
      ),
      random: Random(1),
    );
    final second = await delivery2.deliverDue();
    expect(second.sent, 1);
    expect(second.deferred, 1);
    expect(sentOrder, <String>['a1']);
    final stillPending = await db.pendingOutbox();
    expect(stillPending.single.messageId, 'a2');
    expect(stillPending.single.attempts, 1);
  });

  test('permanent rejection marks the message undelivered', () async {
    final dir = Directory.systemTemp.createTempSync('sg_fail');
    addTearDown(() => dir.deleteSync(recursive: true));
    final key = _key(13);
    final db = SgDatabase(
      sgOpenEncryptedExecutor(File('${dir.path}/fail.db'), key),
    );
    addTearDown(() async {
      await db.close();
      key.zeroize();
    });
    await _openDb(db);
    await db.writeOutgoingMessage(
      id: 'rejected',
      chatId: 'chat-a',
      payload: Uint8List.fromList(<int>[1]),
      nowMs: 1000,
    );
    final delivery = SgOutboxDelivery(
      db: db,
      sender: _RecordingSender(
        script: <String, Object>{
          'rejected': const SgPermanentSendError(400, 'bad_envelope'),
        },
      ),
      targetResolver: (chatId) async =>
          SgOutboxTarget(username: chatId, deviceId: 'dev-1'),
      clockMs: () => 30 * 24 * 60 * 60 * 1000,
      backoff: const SgBackoffPolicy(),
      random: Random(1),
    );
    final result = await delivery.deliverDue();
    expect(result.failed, 1);
    expect(result.expired, 0);
    expect(await db.pendingOutbox(), isEmpty);
    final message = (await db.select(db.messages).get()).single;
    expect(message.state, 'failed');
  });

  test('an outbox entry older than 30 days is marked undelivered', () async {
    final dir = Directory.systemTemp.createTempSync('sg_expire');
    addTearDown(() => dir.deleteSync(recursive: true));
    final key = _key(17);
    final db = SgDatabase(
      sgOpenEncryptedExecutor(File('${dir.path}/expire.db'), key),
    );
    addTearDown(() async {
      await db.close();
      key.zeroize();
    });
    await _openDb(db);
    await db.writeOutgoingMessage(
      id: 'stale',
      chatId: 'chat-b',
      payload: Uint8List.fromList(<int>[2]),
      nowMs: 1000,
    );
    final sender = _RecordingSender();
    final delivery = SgOutboxDelivery(
      db: db,
      sender: sender,
      targetResolver: (chatId) async =>
          SgOutboxTarget(username: chatId, deviceId: 'dev-1'),
      clockMs: () => sgOutboxMaxAgeMs + 1000,
      backoff: const SgBackoffPolicy(),
      random: Random(1),
    );
    final result = await delivery.deliverDue();
    expect(result.expired, 1);
    expect(result.sent, 0);
    expect(sender.attempts, isEmpty);
    expect(await db.pendingOutbox(), isEmpty);
    final message = (await db.select(db.messages).get()).single;
    expect(message.state, 'failed');
  });

  test('WebSocket reconnects after flaps and parses inbound frames with the worker pool', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    var connections = 0;
    final acks = <String>[];
    final firstConnection = Completer<void>();
    server.listen((request) async {
      if (!WebSocketTransformer.isUpgradeRequest(request)) {
        request.response.statusCode = 404;
        await request.response.close();
        return;
      }
      final socket = await WebSocketTransformer.upgrade(request);
      connections++;
      if (connections == 1) {
        socket.add('{"id":"1-0","device_id":"dev-1","ts":1,"bytes":"AQID"}');
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await socket.close();
        return;
      }
      if (!firstConnection.isCompleted) firstConnection.complete();
      socket.listen((message) {
        if (message is String) {
          final decoded = jsonDecode(message) as Map<String, dynamic>;
          acks.add(decoded['ack'] as String);
        }
      });
    });
    final pool = SgWorkerPool();
    addTearDown(pool.dispose);
    addTearDown(server.close);
    final transport = SgGatewayWebSocket(
      baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
      accessToken: 'at_test_token_value',
      pool: pool,
      backoff: const SgBackoffPolicy(
        base: Duration(milliseconds: 2),
        max: Duration(milliseconds: 10),
        jitter: 0.1,
      ),
      random: Random(4),
      reconnectDelayOverride: (_) => const Duration(milliseconds: 5),
    );
    final received = <Map<String, Object?>>[];
    final gotFrame = Completer<void>();
    final sub = transport.frames.listen((frame) {
      received.add(frame);
      if (!gotFrame.isCompleted) gotFrame.complete();
    });
    transport.start();
    await gotFrame.future.timeout(const Duration(seconds: 10));
    expect(received.single['id'], '1-0');
    expect(received.single['device_id'], 'dev-1');
    await firstConnection.future.timeout(const Duration(seconds: 10));
    for (var i = 0; i < 200 && !transport.isConnected; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(transport.isConnected, isTrue);
    expect(transport.ack('1-0'), isTrue);
    for (var i = 0; i < 100 && acks.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(acks, <String>['1-0']);
    expect(transport.connectionCount, greaterThanOrEqualTo(2));
    await transport.stop();
    await sub.cancel();
  });
}

class _RecordingSender implements SgRelaySender {
  _RecordingSender({Map<String, Object>? script, List<String>? log})
    : script = script ?? <String, Object>{},
      log = log ?? <String>[];

  final Map<String, Object> script;
  final List<String> log;
  final List<String> attempts = <String>[];

  @override
  Future<void> sendEnvelope({
    required String username,
    required String deviceId,
    required String messageId,
    required Uint8List payload,
  }) async {
    attempts.add(messageId);
    final failure = script[messageId];
    if (failure != null) throw failure;
    if (!identical(log, attempts)) log.add(messageId);
  }

  @override
  Future<void> close() async {}
}
