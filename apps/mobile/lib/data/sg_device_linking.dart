// @summary Device linking for P06-S06: create a link request with a registration token, poll approval, approve or deny on a trusted device with an Ed25519 signature, and save the approved account.
// SG:ACC-12 — new device approval with match code and signed approve or deny on a trusted device.
// SG:ACC-13 — recovery-key sign-in completes through the same device linking flow.
// SG:ACC-07 — passkey sign-in completes through the same device linking flow.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../platform/sg_crypto_bridge.dart';
import 'sg_signup_api.dart' show SgSignupConfig;

/// Signature context agreed with the gateway for approval decisions.
const String sgApprovalSignContext = 'Sargoshi/DeviceApproval/v1';

enum SgLinkStatus { pending, approved, denied, expired }

enum SgDeviceLinkErrorKind {
  offline,
  rateLimited,
  unauthorized,
  conflict,
  notFound,
  rejected,
  permissionDenied,
  invalidResponse,
  server,
}

class SgDeviceLinkException implements Exception {
  const SgDeviceLinkException(this.kind, {this.retryAfterSeconds});

  final SgDeviceLinkErrorKind kind;
  final int? retryAfterSeconds;

  @override
  String toString() => 'SgDeviceLinkException(${kind.name})';
}

/// Pending link request state held by the new device while it waits.
class SgLinkSession {
  const SgLinkSession({
    required this.approvalId,
    required this.pollToken,
    required this.matchCode,
    required this.deviceName,
    required this.identitySecret,
    required this.prekeySecrets,
    this.expiresAtMs,
  });

  final String approvalId;
  final String pollToken;
  final String matchCode;
  final String deviceName;
  final Uint8List identitySecret;
  final Uint8List prekeySecrets;
  final int? expiresAtMs;
}

/// Result of one poll or fallback check.
class SgLinkOutcome {
  const SgLinkOutcome({
    required this.status,
    this.matchCode,
    this.expiresAtMs,
    this.fallbackAvailable = false,
    this.accountId,
    this.deviceId,
    this.username,
    this.displayName,
    this.accessToken,
    this.refreshToken,
  });

  final SgLinkStatus status;
  final String? matchCode;
  final int? expiresAtMs;
  final bool fallbackAvailable;
  final String? accountId;
  final String? deviceId;
  final String? username;
  final String? displayName;
  final String? accessToken;
  final String? refreshToken;
}

/// One pending approval shown on a trusted device.
class SgPendingApproval {
  const SgPendingApproval({
    required this.approvalId,
    required this.deviceId,
    required this.deviceName,
    required this.matchCode,
    required this.signals,
    required this.createdAtMs,
    required this.expiresAtMs,
  });

  final String approvalId;
  final String deviceId;
  final String deviceName;
  final String matchCode;
  final List<String> signals;
  final int createdAtMs;
  final int expiresAtMs;
}

/// Gateway device-link operations.
abstract interface class SgDeviceLinkApi {
  Future<Map<String, Object?>> createRequest({
    required String registrationToken,
    required String deviceName,
    required String uploadBundle,
    required String idempotencyKey,
  });

  Future<Map<String, Object?>> poll({
    required String approvalId,
    required String pollToken,
  });

  Future<Map<String, Object?>> fallback({
    required String approvalId,
    required String registrationToken,
  });

  Future<List<SgPendingApproval>> pendingApprovals({
    required String accessToken,
  });

  Future<void> decide({
    required String accessToken,
    required String approvalId,
    required String decision,
    required String signature,
  });

  void close();
}

class SgGatewayDeviceLinkApi implements SgDeviceLinkApi {
  SgGatewayDeviceLinkApi({
    Uri? baseUri,
    this.timeout = const Duration(seconds: 20),
    HttpClient? client,
  }) : _baseUri = baseUri ?? Uri.parse(SgSignupConfig.gatewayBaseUrl),
       _client = client ?? HttpClient() {
    _client.connectionTimeout = const Duration(seconds: 15);
  }

  final Uri _baseUri;
  final Duration timeout;
  final HttpClient _client;

  static String? _string(Map<String, Object?> json, String key) {
    final value = json[key];
    return value is String && value.isNotEmpty ? value : null;
  }

  @override
  Future<Map<String, Object?>> createRequest({
    required String registrationToken,
    required String deviceName,
    required String uploadBundle,
    required String idempotencyKey,
  }) async {
    final json = await _request(
      'POST',
      '/v1/devices/link-requests',
      body: <String, Object?>{
        'registration_token': registrationToken,
        'device': <String, Object?>{
          'name': deviceName,
          'upload_bundle': uploadBundle,
          'one_time_prekeys': const <Object?>[],
        },
      },
      idempotencyKey: idempotencyKey,
    );
    if (json == null) {
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.invalidResponse);
    }
    return json;
  }

  @override
  Future<Map<String, Object?>> poll({
    required String approvalId,
    required String pollToken,
  }) async {
    final json = await _request(
      'POST',
      '/v1/devices/link-requests/${Uri.encodeComponent(approvalId)}/poll',
      body: <String, Object?>{'poll_token': pollToken},
    );
    if (json == null) {
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.invalidResponse);
    }
    return json;
  }

  @override
  Future<Map<String, Object?>> fallback({
    required String approvalId,
    required String registrationToken,
  }) async {
    final json = await _request(
      'POST',
      '/v1/devices/link-requests/${Uri.encodeComponent(approvalId)}/fallback',
      body: <String, Object?>{'registration_token': registrationToken},
    );
    if (json == null) {
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.invalidResponse);
    }
    return json;
  }

  @override
  Future<List<SgPendingApproval>> pendingApprovals({
    required String accessToken,
  }) async {
    final json = await _request(
      'GET',
      '/v1/devices/approvals',
      token: accessToken,
    );
    final raw = json?['approvals'];
    if (raw is! List) {
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.invalidResponse);
    }
    final approvals = <SgPendingApproval>[];
    for (final item in raw.whereType<Map>()) {
      final map = item.cast<String, Object?>();
      final approvalId = _string(map, 'approval_id');
      final deviceId = _string(map, 'device_id');
      final deviceName = _string(map, 'device_name');
      final matchCode = _string(map, 'match_code');
      final createdAt = map['created_at'];
      final expiresAt = map['expires_at'];
      if (approvalId == null ||
          deviceId == null ||
          deviceName == null ||
          matchCode == null ||
          createdAt is! int ||
          expiresAt is! int) {
        throw const SgDeviceLinkException(
          SgDeviceLinkErrorKind.invalidResponse,
        );
      }
      final signals = map['signals'] is List
          ? (map['signals'] as List).whereType<String>().toList()
          : const <String>[];
      approvals.add(
        SgPendingApproval(
          approvalId: approvalId,
          deviceId: deviceId,
          deviceName: deviceName,
          matchCode: matchCode,
          signals: signals,
          createdAtMs: createdAt * 1000,
          expiresAtMs: expiresAt * 1000,
        ),
      );
    }
    return approvals;
  }

  @override
  Future<void> decide({
    required String accessToken,
    required String approvalId,
    required String decision,
    required String signature,
  }) async {
    await _request(
      'POST',
      '/v1/devices/approvals/${Uri.encodeComponent(approvalId)}/decision',
      token: accessToken,
      body: <String, Object?>{
        'decision': decision,
        'signature': signature,
      },
    );
  }

  Future<Map<String, Object?>?> _request(
    String method,
    String path, {
    String? token,
    Map<String, Object?>? body,
    String? idempotencyKey,
  }) async {
    try {
      final request = await _client
          .openUrl(method, _baseUri.resolve(path))
          .timeout(timeout);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (token != null) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (idempotencyKey != null) {
        request.headers.set('Idempotency-Key', idempotencyKey);
      }
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }
      final response = await request.close().timeout(timeout);
      final text = await utf8.decoder.bind(response).join().timeout(timeout);
      Map<String, Object?>? decoded;
      if (text.isNotEmpty) {
        try {
          final raw = jsonDecode(text);
          if (raw is Map) decoded = raw.cast<String, Object?>();
        } on FormatException {
          decoded = null;
        }
      }
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }
      final retry = int.tryParse(
        response.headers.value(HttpHeaders.retryAfterHeader)?.trim() ?? '',
      );
      if (response.statusCode == 429) {
        throw SgDeviceLinkException(
          SgDeviceLinkErrorKind.rateLimited,
          retryAfterSeconds: retry,
        );
      }
      if (response.statusCode == 401) {
        throw const SgDeviceLinkException(SgDeviceLinkErrorKind.unauthorized);
      }
      if (response.statusCode == 403) {
        throw const SgDeviceLinkException(
          SgDeviceLinkErrorKind.permissionDenied,
        );
      }
      if (response.statusCode == 404) {
        throw const SgDeviceLinkException(SgDeviceLinkErrorKind.notFound);
      }
      if (response.statusCode == 409) {
        throw const SgDeviceLinkException(SgDeviceLinkErrorKind.conflict);
      }
      if (response.statusCode == 400) {
        throw const SgDeviceLinkException(SgDeviceLinkErrorKind.rejected);
      }
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.server);
    } on SgDeviceLinkException {
      rethrow;
    } on TimeoutException {
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.offline);
    } on SocketException {
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.offline);
    } on HandshakeException {
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.offline);
    } on HttpException {
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.offline);
    } on OSError {
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.offline);
    } on FormatException {
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.invalidResponse);
    }
  }

  @override
  void close() {
    _client.close(force: true);
  }
}

/// Linking workflow used by recovery-key and passkey sign-in and by the
/// trusted-device approvals screen.
abstract interface class SgDeviceLinkService {
  Future<SgLinkSession> start({
    required String registrationToken,
    required String deviceName,
  });

  Future<SgLinkOutcome> poll(SgLinkSession session);

  Future<SgLinkOutcome> fallback(
    SgLinkSession session, {
    required String freshRegistrationToken,
  });

  Future<List<SgPendingApproval>> pendingApprovals({
    required String accessToken,
  });

  Future<void> decide({
    required String accessToken,
    required Uint8List identitySecret,
    required String approvalId,
    required bool approve,
  });
}

class RuntimeSgDeviceLinkService implements SgDeviceLinkService {
  RuntimeSgDeviceLinkService({
    required this.api,
    this.crypto = const SgCryptoBridge(),
  });

  final SgDeviceLinkApi api;
  final SgCryptoBridge crypto;

  static String _randomIdempotencyKey() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
  }

  static String? _string(Map<String, Object?> json, String key) {
    final value = json[key];
    return value is String && value.isNotEmpty ? value : null;
  }

  static int? _secondsToMs(Object? value) =>
      value is int ? value * 1000 : null;

  @override
  Future<SgLinkSession> start({
    required String registrationToken,
    required String deviceName,
  }) async {
    final identity = await crypto.identityCreate();
    final prekeys = await crypto.prekeysGenerate(
      identitySecretBlob: identity.secretBlob,
      spkId: 1,
      opkStartId: 1,
      opkCount: 100,
    );
    final json = await api.createRequest(
      registrationToken: registrationToken,
      deviceName: deviceName,
      uploadBundle: base64Encode(prekeys.uploadBundle),
      idempotencyKey: _randomIdempotencyKey(),
    );
    final approvalId = _string(json, 'approval_id');
    final pollToken = _string(json, 'poll_token');
    final matchCode = _string(json, 'match_code');
    if (approvalId == null || pollToken == null || matchCode == null) {
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.invalidResponse);
    }
    return SgLinkSession(
      approvalId: approvalId,
      pollToken: pollToken,
      matchCode: matchCode,
      deviceName: deviceName,
      identitySecret: identity.secretBlob,
      prekeySecrets: prekeys.secretsBlob,
      expiresAtMs: _secondsToMs(json['expires_at']),
    );
  }

  @override
  Future<SgLinkOutcome> poll(SgLinkSession session) async {
    final json = await api.poll(
      approvalId: session.approvalId,
      pollToken: session.pollToken,
    );
    final status = _string(json, 'status');
    switch (status) {
      case 'approved':
        final accountId = _string(json, 'account_id');
        final deviceId = _string(json, 'device_id');
        final username = _string(json, 'username');
        final displayName = _string(json, 'display_name');
        final accessToken = _string(json, 'access_token');
        final refreshToken = _string(json, 'refresh_token');
        if (accountId == null ||
            deviceId == null ||
            username == null ||
            displayName == null ||
            accessToken == null ||
            refreshToken == null) {
          throw const SgDeviceLinkException(
            SgDeviceLinkErrorKind.invalidResponse,
          );
        }
        return SgLinkOutcome(
          status: SgLinkStatus.approved,
          accountId: accountId,
          deviceId: deviceId,
          username: username,
          displayName: displayName,
          accessToken: accessToken,
          refreshToken: refreshToken,
        );
      case 'denied':
        return const SgLinkOutcome(status: SgLinkStatus.denied);
      case 'pending':
        return SgLinkOutcome(
          status: SgLinkStatus.pending,
          matchCode: _string(json, 'match_code') ?? session.matchCode,
          expiresAtMs: _secondsToMs(json['expires_at']) ?? session.expiresAtMs,
          fallbackAvailable: json['fallback_available'] == true,
        );
      default:
        throw const SgDeviceLinkException(
          SgDeviceLinkErrorKind.invalidResponse,
        );
    }
  }

  @override
  Future<SgLinkOutcome> fallback(
    SgLinkSession session, {
    required String freshRegistrationToken,
  }) async {
    final json = await api.fallback(
      approvalId: session.approvalId,
      registrationToken: freshRegistrationToken,
    );
    final status = _string(json, 'status');
    if (status == 'denied') {
      return const SgLinkOutcome(status: SgLinkStatus.denied);
    }
    if (status != 'approved') {
      throw const SgDeviceLinkException(
        SgDeviceLinkErrorKind.invalidResponse,
      );
    }
    return poll(session);
  }

  @override
  Future<List<SgPendingApproval>> pendingApprovals({
    required String accessToken,
  }) => api.pendingApprovals(accessToken: accessToken);

  @override
  Future<void> decide({
    required String accessToken,
    required Uint8List identitySecret,
    required String approvalId,
    required bool approve,
  }) async {
    final decision = approve ? 'approve' : 'deny';
    final message = utf8.encode(
      '$sgApprovalSignContext$approvalId:$decision',
    );
    final signature = await crypto.signMessage(
      identitySecretBlob: identitySecret,
      message: message,
    );
    await api.decide(
      accessToken: accessToken,
      approvalId: approvalId,
      decision: decision,
      signature: base64Encode(signature),
    );
  }
}
