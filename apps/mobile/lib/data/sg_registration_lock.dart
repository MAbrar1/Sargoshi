// @summary Registration lock ACC-09 and setting STC-03: PIN rules, local status store and real gateway client for GET, PUT and DELETE /v1/accounts/registration-lock with current-PIN re-auth.
// SG:ACC-09 — registration lock PIN with hint-free copy, 14-day re-enter reminder and rate-limited retries.
// SG:STC-03 — setting STC-03 Registration lock PIN options Set, change, remove; default Off; scope G.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../platform/sg_platform_bridge.dart';
import 'sg_signup_api.dart' show SgSignupConfig;

/// Re-enter reminder interval for the registration lock PIN.
const Duration sgRegistrationLockReminderInterval = Duration(days: 14);

/// Registration lock PIN length in digits.
const int sgRegistrationLockPinLength = 6;

/// A registration lock PIN is exactly six ASCII digits.
bool sgIsValidRegistrationLockPin(String pin) =>
    RegExp(r'^[0-9]{6}$').hasMatch(pin);

/// STC-03 metadata from docs/spec-data/settings.csv. Labels live in the ARB
/// files.
abstract final class SgRegistrationLockSetting {
  static const String id = 'STC-03';
  static const String groupLetter = 'C';
  static const String labelKey = 'reglockTitle';
  static const String scope = 'G';
  static const String featureId = 'ACC-09';
  static const String settingText = 'Registration lock PIN';
  static const String optionsText = 'Set, change, remove';
  static const String defaultValueText = 'Off (suggested)';
  static const List<String> options = <String>['set', 'change', 'remove'];
}

/// Whether the 14-day re-enter reminder is due.
bool sgRegistrationLockReminderDue({
  required bool enabled,
  required int? lastConfirmedAtMs,
  required int nowMs,
}) {
  if (!enabled) return false;
  if (lastConfirmedAtMs == null) return true;
  return nowMs - lastConfirmedAtMs >=
      sgRegistrationLockReminderInterval.inMilliseconds;
}

/// Persisted registration lock status. It is not a secret: only whether the
/// lock is on and when the PIN was last confirmed.
class SgRegistrationLockState {
  const SgRegistrationLockState({
    required this.enabled,
    this.lastConfirmedAtMs,
  });

  const SgRegistrationLockState.off()
    : enabled = false,
      lastConfirmedAtMs = null;

  final bool enabled;
  final int? lastConfirmedAtMs;

  bool reminderDueAt(int nowMs) => sgRegistrationLockReminderDue(
    enabled: enabled,
    lastConfirmedAtMs: lastConfirmedAtMs,
    nowMs: nowMs,
  );
}

abstract interface class SgRegistrationLockStore {
  Future<SgRegistrationLockState> load();

  Future<void> save(SgRegistrationLockState state);
}

/// Persists the non-secret registration lock status through the platform
/// bridge so it survives process death.
class BridgeSgRegistrationLockStore implements SgRegistrationLockStore {
  const BridgeSgRegistrationLockStore(this.bridge);

  final SgPlatformBridge bridge;

  @override
  Future<SgRegistrationLockState> load() async {
    final enabled = await bridge.readSetting(SgSettingKeys.regLockEnabled);
    final lastRaw = await bridge.readSetting(
      SgSettingKeys.regLockLastConfirmedMs,
    );
    final last = int.tryParse(lastRaw ?? '');
    return SgRegistrationLockState(
      enabled: enabled == 'true',
      lastConfirmedAtMs: last == null || last <= 0 ? null : last,
    );
  }

  @override
  Future<void> save(SgRegistrationLockState state) async {
    await bridge.writeSetting(
      SgSettingKeys.regLockEnabled,
      state.enabled ? 'true' : 'false',
    );
    await bridge.writeSetting(
      SgSettingKeys.regLockLastConfirmedMs,
      '${state.enabled ? state.lastConfirmedAtMs ?? 0 : 0}',
    );
  }
}

/// Typed registration lock failures. No error carries the PIN or token.
enum SgRegistrationLockErrorKind {
  offline,
  rateLimited,
  invalidPin,
  currentPinRequired,
  invalidCurrentPin,
  permissionDenied,
  server,
  invalidResponse,
}

class SgRegistrationLockException implements Exception {
  const SgRegistrationLockException(this.kind, {this.retryAfterSeconds});

  final SgRegistrationLockErrorKind kind;
  final int? retryAfterSeconds;

  @override
  String toString() => 'SgRegistrationLockException(${kind.name})';
}

/// Gateway registration lock operations. Tests use a fake only in test
/// folders.
abstract interface class SgRegistrationLockApi {
  Future<bool> getStatus({required String accessToken});

  Future<void> setPin({
    required String accessToken,
    required String pin,
    String? currentPin,
  });

  Future<void> removePin({
    required String accessToken,
    required String currentPin,
  });

  void close();
}

class SgGatewayRegistrationLockApi implements SgRegistrationLockApi {
  SgGatewayRegistrationLockApi({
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

  @override
  Future<bool> getStatus({required String accessToken}) async {
    final response = await _request('GET', accessToken: accessToken);
    final enabled = response?['enabled'];
    if (enabled is! bool) {
      throw const SgRegistrationLockException(
        SgRegistrationLockErrorKind.invalidResponse,
      );
    }
    return enabled;
  }

  @override
  Future<void> setPin({
    required String accessToken,
    required String pin,
    String? currentPin,
  }) async {
    await _request(
      'PUT',
      accessToken: accessToken,
      body: <String, Object?>{'secret': pin, 'current_secret': ?currentPin},
    );
  }

  @override
  Future<void> removePin({
    required String accessToken,
    required String currentPin,
  }) async {
    await _request(
      'DELETE',
      accessToken: accessToken,
      body: <String, Object?>{'current_secret': currentPin},
    );
  }

  Future<Map<String, Object?>?> _request(
    String method, {
    required String accessToken,
    Map<String, Object?>? body,
  }) async {
    try {
      final request = await _client
          .openUrl(method, _baseUri.resolve('/v1/accounts/registration-lock'))
          .timeout(timeout);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $accessToken',
      );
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
          if (raw is Map) {
            decoded = raw.cast<String, Object?>();
          }
        } on FormatException {
          decoded = null;
        }
      }
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }
      final code = decoded?['error'] is String
          ? decoded!['error'] as String
          : null;
      throw _mapError(
        response.statusCode,
        code,
        response.headers.value(HttpHeaders.retryAfterHeader),
      );
    } on SgRegistrationLockException {
      rethrow;
    } on TimeoutException {
      throw const SgRegistrationLockException(
        SgRegistrationLockErrorKind.offline,
      );
    } on SocketException {
      throw const SgRegistrationLockException(
        SgRegistrationLockErrorKind.offline,
      );
    } on HandshakeException {
      throw const SgRegistrationLockException(
        SgRegistrationLockErrorKind.offline,
      );
    } on HttpException {
      throw const SgRegistrationLockException(
        SgRegistrationLockErrorKind.offline,
      );
    } on OSError {
      throw const SgRegistrationLockException(
        SgRegistrationLockErrorKind.offline,
      );
    } on FormatException {
      throw const SgRegistrationLockException(
        SgRegistrationLockErrorKind.invalidResponse,
      );
    }
  }

  SgRegistrationLockException _mapError(
    int status,
    String? code,
    String? retryAfter,
  ) {
    final retrySeconds = retryAfter == null
        ? null
        : int.tryParse(retryAfter.trim());
    if (status == 429) {
      return SgRegistrationLockException(
        SgRegistrationLockErrorKind.rateLimited,
        retryAfterSeconds: retrySeconds,
      );
    }
    if (status == 400 && code == 'weak_registration_lock') {
      return const SgRegistrationLockException(
        SgRegistrationLockErrorKind.invalidPin,
      );
    }
    if (status == 400 && code == 'registration_lock_current_required') {
      return const SgRegistrationLockException(
        SgRegistrationLockErrorKind.currentPinRequired,
      );
    }
    if (status == 400 && code == 'invalid_registration_lock_current') {
      return const SgRegistrationLockException(
        SgRegistrationLockErrorKind.invalidCurrentPin,
      );
    }
    if (status == 401 || status == 403) {
      return const SgRegistrationLockException(
        SgRegistrationLockErrorKind.permissionDenied,
      );
    }
    return const SgRegistrationLockException(
      SgRegistrationLockErrorKind.server,
    );
  }

  @override
  void close() {
    _client.close(force: true);
  }
}
