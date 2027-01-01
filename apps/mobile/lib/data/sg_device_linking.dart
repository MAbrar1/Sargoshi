// @summary Device linking for P06-S06: create a link request with a registration token, poll approval, approve or deny on a trusted device with an Ed25519 signature, and save the approved account.
// SG:ACC-12 — new device approval with match code and signed approve or deny on a trusted device.
// SG:ACC-13 — recovery-key sign-in completes through the same device linking flow.
// SG:ACC-07 — passkey sign-in completes through the same device linking flow.
// SG:ACC-03 — linked device list, QR link payload and health data.
// SG:ACC-04 — device rename, remote sign-out and remote wipe request signing.
// SG:ALR-18 — suspicious device-link signal reasons for the approval sheet.
// SG:STC-07 — linked device management metadata for settings.
// SG:ACC-16 — pending remote wipe read, signed receipt acknowledgement and wipe application data.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../platform/sg_crypto_bridge.dart';
import 'sg_gateway_http.dart';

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
    this.platform = 'android',
    this.appVersion = '',
    this.locationClass = 'local_network',
    this.lastIpClass = 'local_network',
  });

  final String approvalId;
  final String deviceId;
  final String deviceName;
  final String matchCode;
  final List<String> signals;
  final int createdAtMs;
  final int expiresAtMs;
  final String platform;
  final String appVersion;
  final String locationClass;
  final String lastIpClass;
}

/// One active linked device returned by `GET /v1/devices`. SG:ACC-03
class SgDeviceRecord {
  const SgDeviceRecord({
    required this.id,
    required this.name,
    required this.platform,
    required this.appVersion,
    required this.health,
    required this.isCurrent,
    required this.lastActiveAtMs,
    required this.lastIpClass,
    required this.locationClass,
    required this.createdAtMs,
  });

  final String id;
  final String name;
  final String platform;
  final String appVersion;
  final String health;
  final bool isCurrent;
  final int lastActiveAtMs;
  final String lastIpClass;
  final String locationClass;
  final int createdAtMs;

  factory SgDeviceRecord.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final name = json['name'];
    final platform = json['platform'];
    final health = json['health'];
    final lastActive = json['last_active_at'];
    final createdAt = json['created_at'];
    if (id is! String ||
        name is! String ||
        platform is! String ||
        health is! String ||
        lastActive is! int ||
        createdAt is! int) {
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.invalidResponse);
    }
    return SgDeviceRecord(
      id: id,
      name: name,
      platform: platform,
      appVersion: json['app_version'] is String
          ? json['app_version']! as String
          : '',
      health: health,
      isCurrent: json['is_current'] == true,
      lastActiveAtMs: lastActive * 1000,
      lastIpClass: json['last_ip_class'] is String
          ? json['last_ip_class']! as String
          : 'unknown',
      locationClass: json['location_class'] is String
          ? json['location_class']! as String
          : 'unknown',
      createdAtMs: createdAt * 1000,
    );
  }
}

/// Pending remote wipe command for this device. SG:ACC-16
class SgPendingWipe {
  const SgPendingWipe({
    required this.wipeId,
    required this.requestedByDeviceId,
    required this.requestedAtMs,
    required this.undoUntilMs,
    required this.undoExpired,
    required this.signature,
  });

  final String wipeId;
  final String requestedByDeviceId;
  final int requestedAtMs;
  final int undoUntilMs;
  final bool undoExpired;
  final String signature;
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

  Future<List<SgDeviceRecord>> listDevices({required String accessToken});

  Future<SgDeviceRecord> renameDevice({
    required String accessToken,
    required String deviceId,
    required String name,
  });

  Future<void> revokeDevice({
    required String accessToken,
    required String deviceId,
  });

  Future<void> requestWipe({
    required String accessToken,
    required String deviceId,
    required String wipeId,
    required String signature,
  });

  Future<SgPendingWipe?> pendingWipe({required String accessToken});

  Future<Map<String, String>> deviceBundles({
    required String accessToken,
    required String username,
  });

  Future<void> acknowledgeWipe({
    required String accessToken,
    required String wipeId,
    required String receipt,
  });

  void close();
}

class SgGatewayDeviceLinkApi implements SgDeviceLinkApi {
  SgGatewayDeviceLinkApi({
    Uri? baseUri,
    Duration timeout = const Duration(seconds: 20),
    HttpClient? client,
  }) : _http = SgGatewayHttp(
         baseUri: baseUri,
         timeout: timeout,
         client: client,
       );

  final SgGatewayHttp _http;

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
          'platform': 'android',
          'app_version': const String.fromEnvironment(
            'SG_APP_VERSION',
            defaultValue: '0.1.0',
          ),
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
          platform: map['platform'] is String
              ? map['platform']! as String
              : 'android',
          appVersion: map['app_version'] is String
              ? map['app_version']! as String
              : '',
          locationClass: map['location_class'] is String
              ? map['location_class']! as String
              : 'local_network',
          lastIpClass: map['last_ip_class'] is String
              ? map['last_ip_class']! as String
              : 'local_network',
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
      body: <String, Object?>{'decision': decision, 'signature': signature},
    );
  }

  @override
  Future<List<SgDeviceRecord>> listDevices({
    required String accessToken,
  }) async {
    final json = await _request('GET', '/v1/devices', token: accessToken);
    final raw = json?['devices'];
    if (raw is! List) {
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.invalidResponse);
    }
    final devices = <SgDeviceRecord>[];
    for (final item in raw.whereType<Map>()) {
      devices.add(SgDeviceRecord.fromJson(item.cast<String, Object?>()));
    }
    return devices;
  }

  @override
  Future<SgDeviceRecord> renameDevice({
    required String accessToken,
    required String deviceId,
    required String name,
  }) async {
    final json = await _request(
      'PATCH',
      '/v1/devices/${Uri.encodeComponent(deviceId)}',
      token: accessToken,
      body: <String, Object?>{'name': name},
    );
    if (json == null) {
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.invalidResponse);
    }
    return SgDeviceRecord.fromJson(json);
  }

  @override
  Future<void> revokeDevice({
    required String accessToken,
    required String deviceId,
  }) async {
    await _request(
      'DELETE',
      '/v1/devices/${Uri.encodeComponent(deviceId)}',
      token: accessToken,
    );
  }

  @override
  Future<void> requestWipe({
    required String accessToken,
    required String deviceId,
    required String wipeId,
    required String signature,
  }) async {
    await _request(
      'POST',
      '/v1/devices/${Uri.encodeComponent(deviceId)}/wipe',
      token: accessToken,
      body: <String, Object?>{
        'confirm': true,
        'wipe_id': wipeId,
        'signature': signature,
      },
    );
  }

  @override
  Future<SgPendingWipe?> pendingWipe({required String accessToken}) async {
    final json = await _request(
      'GET',
      '/v1/devices/me/wipe',
      token: accessToken,
    );
    if (json == null) {
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.invalidResponse);
    }
    if (json['pending'] != true) return null;
    final wipe = json['wipe'];
    if (wipe is! Map) {
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.invalidResponse);
    }
    final map = wipe.cast<String, Object?>();
    final wipeId = _string(map, 'wipe_id');
    final requestedBy = _string(map, 'requested_by');
    final signature = map['signature'];
    final requestedAt = map['requested_at'];
    final undoUntil = map['undo_until'];
    if (wipeId == null ||
        requestedBy == null ||
        signature is! String ||
        requestedAt is! int ||
        undoUntil is! int) {
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.invalidResponse);
    }
    return SgPendingWipe(
      wipeId: wipeId,
      requestedByDeviceId: requestedBy,
      requestedAtMs: requestedAt * 1000,
      undoUntilMs: undoUntil * 1000,
      undoExpired: map['undo_expired'] == true,
      signature: signature,
    );
  }

  @override
  Future<Map<String, String>> deviceBundles({
    required String accessToken,
    required String username,
  }) async {
    final json = await _request(
      'GET',
      '/v1/keys/${Uri.encodeComponent(username)}',
      token: accessToken,
    );
    final raw = json?['bundles'];
    if (raw is! List) {
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.invalidResponse);
    }
    final bundles = <String, String>{};
    for (final item in raw.whereType<Map>()) {
      final deviceId = _string(item.cast<String, Object?>(), 'device_id');
      final bundle = _string(item.cast<String, Object?>(), 'upload_bundle');
      if (deviceId == null || bundle == null) {
        throw const SgDeviceLinkException(
          SgDeviceLinkErrorKind.invalidResponse,
        );
      }
      bundles[deviceId] = bundle;
    }
    return bundles;
  }

  @override
  Future<void> acknowledgeWipe({
    required String accessToken,
    required String wipeId,
    required String receipt,
  }) async {
    await _request(
      'POST',
      '/v1/devices/wipe/${Uri.encodeComponent(wipeId)}/ack',
      token: accessToken,
      body: <String, Object?>{'receipt': receipt},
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
      return await _http.send(
        method,
        path,
        token: token,
        body: body,
        idempotencyKey: idempotencyKey,
      );
    } on SgGatewayHttpException catch (error) {
      throw _errorFor(error);
    }
  }

  SgDeviceLinkException _errorFor(SgGatewayHttpException error) {
    if (error.offline) {
      return const SgDeviceLinkException(SgDeviceLinkErrorKind.offline);
    }
    if (error.invalidResponse) {
      return const SgDeviceLinkException(SgDeviceLinkErrorKind.invalidResponse);
    }
    return switch (error.statusCode) {
      429 => SgDeviceLinkException(
        SgDeviceLinkErrorKind.rateLimited,
        retryAfterSeconds: error.retryAfterSeconds,
      ),
      401 => const SgDeviceLinkException(SgDeviceLinkErrorKind.unauthorized),
      403 => const SgDeviceLinkException(
        SgDeviceLinkErrorKind.permissionDenied,
      ),
      404 => const SgDeviceLinkException(SgDeviceLinkErrorKind.notFound),
      409 => const SgDeviceLinkException(SgDeviceLinkErrorKind.conflict),
      400 => const SgDeviceLinkException(SgDeviceLinkErrorKind.rejected),
      _ => const SgDeviceLinkException(SgDeviceLinkErrorKind.server),
    };
  }

  @override
  void close() => _http.close();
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

  Future<List<SgDeviceRecord>> listDevices({required String accessToken});

  Future<SgDeviceRecord> renameDevice({
    required String accessToken,
    required String deviceId,
    required String name,
  });

  Future<void> revokeDevice({
    required String accessToken,
    required String deviceId,
  });

  Future<void> requestWipe({
    required String accessToken,
    required Uint8List identitySecret,
    required String requestedByDeviceId,
    required String deviceId,
  });

  Future<SgPendingWipe?> pendingWipe({required String accessToken});

  /// Checks the target-side signature on a pending wipe command against the
  /// requesting device's signing key from `/v1/keys/{username}`. SG:ACC-16
  Future<bool> verifyWipeCommand({
    required String accessToken,
    required String username,
    required String targetDeviceId,
    required SgPendingWipe wipe,
  });

  Future<String> acknowledgeWipe({
    required String accessToken,
    required Uint8List identitySecret,
    required String wipeId,
    required String deviceId,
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
    return bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  }

  static String? _string(Map<String, Object?> json, String key) {
    final value = json[key];
    return value is String && value.isNotEmpty ? value : null;
  }

  static int? _secondsToMs(Object? value) => value is int ? value * 1000 : null;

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
      throw const SgDeviceLinkException(SgDeviceLinkErrorKind.invalidResponse);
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
    final message = utf8.encode('$sgApprovalSignContext$approvalId:$decision');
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

  static String _randomUuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int start, int end) => bytes
        .sublist(start, end)
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
  }

  @override
  Future<List<SgDeviceRecord>> listDevices({required String accessToken}) =>
      api.listDevices(accessToken: accessToken);

  @override
  Future<SgDeviceRecord> renameDevice({
    required String accessToken,
    required String deviceId,
    required String name,
  }) => api.renameDevice(
    accessToken: accessToken,
    deviceId: deviceId,
    name: name,
  );

  @override
  Future<void> revokeDevice({
    required String accessToken,
    required String deviceId,
  }) => api.revokeDevice(accessToken: accessToken, deviceId: deviceId);

  @override
  Future<void> requestWipe({
    required String accessToken,
    required Uint8List identitySecret,
    required String requestedByDeviceId,
    required String deviceId,
  }) async {
    final wipeId = _randomUuid();
    final message = utf8.encode(
      'Sargoshi/RemoteWipe/v1$wipeId:$deviceId:$requestedByDeviceId',
    );
    final signature = await crypto.signMessage(
      identitySecretBlob: identitySecret,
      message: message,
    );
    await api.requestWipe(
      accessToken: accessToken,
      deviceId: deviceId,
      wipeId: wipeId,
      signature: base64Encode(signature),
    );
  }

  @override
  Future<SgPendingWipe?> pendingWipe({required String accessToken}) =>
      api.pendingWipe(accessToken: accessToken);

  @override
  Future<bool> verifyWipeCommand({
    required String accessToken,
    required String username,
    required String targetDeviceId,
    required SgPendingWipe wipe,
  }) async {
    try {
      final bundles = await api.deviceBundles(
        accessToken: accessToken,
        username: username,
      );
      final bundle = bundles[wipe.requestedByDeviceId];
      if (bundle == null) return false;
      final signingKey = await crypto.bundleSigningKey(base64Decode(bundle));
      final message = utf8.encode(
        'Sargoshi/RemoteWipe/v1${wipe.wipeId}:$targetDeviceId:${wipe.requestedByDeviceId}',
      );
      return await crypto.verifyMessage(
        publicKey: signingKey,
        message: message,
        signature: base64Decode(wipe.signature),
      );
    } on Object {
      return false;
    }
  }

  @override
  Future<String> acknowledgeWipe({
    required String accessToken,
    required Uint8List identitySecret,
    required String wipeId,
    required String deviceId,
  }) async {
    final message = utf8.encode(
      'Sargoshi/RemoteWipeReceipt/v1$wipeId:$deviceId',
    );
    final signature = await crypto.signMessage(
      identitySecretBlob: identitySecret,
      message: message,
    );
    final receipt = base64Encode(signature);
    await api.acknowledgeWipe(
      accessToken: accessToken,
      wipeId: wipeId,
      receipt: receipt,
    );
    return receipt;
  }
}
