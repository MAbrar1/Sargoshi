// @summary Real gateway client for username availability and changes: typed errors, cooldown Retry-After and reserved old usernames.
// SG:ACC-10 — instant availability check and 30-day username change against the gateway.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'sg_signup_api.dart' show SgSignupConfig;

/// Username availability answer from the gateway.
class SgUsernameCheck {
  const SgUsernameCheck({
    required this.username,
    required this.available,
    this.reason,
    this.reclaimable = false,
    this.reservedUntilMs,
  });

  final String username;
  final bool available;

  /// Stable reason when unavailable: `same`, `taken`, `reserved` or `burner`.
  final String? reason;
  final bool reclaimable;
  final int? reservedUntilMs;
}

/// Result of a successful username change.
class SgUsernameChangeResult {
  const SgUsernameChangeResult({
    required this.username,
    required this.changedAtMs,
    required this.nextChangeAtMs,
    required this.reservedUsername,
    required this.reservedUntilMs,
  });

  final String username;
  final int changedAtMs;
  final int nextChangeAtMs;
  final String reservedUsername;
  final int reservedUntilMs;
}

/// Typed identity failures. No message carries a username, token or key.
enum SgIdentityErrorKind {
  offline,
  rateLimited,
  usernameCooldown,
  invalidUsername,
  usernameTaken,
  usernameReserved,
  usernameSame,
  permissionDenied,
  notConfigured,
  server,
  invalidResponse,
}

class SgIdentityException implements Exception {
  const SgIdentityException(this.kind, {this.retryAfterSeconds});

  final SgIdentityErrorKind kind;
  final int? retryAfterSeconds;

  @override
  String toString() => 'SgIdentityException(${kind.name})';
}

/// Gateway username operations. Tests provide a fake only in test folders.
abstract interface class SgIdentityApi {
  Future<SgUsernameCheck> checkUsername({
    required String accessToken,
    required String username,
  });

  Future<SgUsernameChangeResult> changeUsername({
    required String accessToken,
    required String username,
  });

  void close();
}

class SgGatewayIdentityApi implements SgIdentityApi {
  SgGatewayIdentityApi({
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
  Future<SgUsernameCheck> checkUsername({
    required String accessToken,
    required String username,
  }) async {
    final path =
        '/v1/accounts/username?username=${Uri.encodeQueryComponent(username)}';
    final body = await _request(
      'GET',
      path,
      bearer: accessToken,
    );
    final available = body['available'];
    if (available is! bool) {
      throw const SgIdentityException(SgIdentityErrorKind.invalidResponse);
    }
    final reason = body['reason'];
    final reclaimable = body['reclaimable'];
    final reservedUntil = body['reserved_until'];
    return SgUsernameCheck(
      username: username,
      available: available,
      reason: reason is String ? reason : null,
      reclaimable: reclaimable is bool && reclaimable,
      reservedUntilMs: reservedUntil is num
          ? reservedUntil.toInt() * 1000
          : null,
    );
  }

  @override
  Future<SgUsernameChangeResult> changeUsername({
    required String accessToken,
    required String username,
  }) async {
    final body = await _request(
      'PUT',
      '/v1/accounts/username',
      bearer: accessToken,
      body: <String, Object?>{'username': username},
    );
    final newUsername = body['username'];
    final changedAt = body['changed_at'];
    final nextChangeAt = body['next_change_at'];
    final reservedUsername = body['reserved_username'];
    final reservedUntil = body['reserved_until'];
    if (newUsername is! String ||
        changedAt is! num ||
        nextChangeAt is! num ||
        reservedUsername is! String ||
        reservedUntil is! num) {
      throw const SgIdentityException(SgIdentityErrorKind.invalidResponse);
    }
    return SgUsernameChangeResult(
      username: newUsername,
      changedAtMs: changedAt.toInt() * 1000,
      nextChangeAtMs: nextChangeAt.toInt() * 1000,
      reservedUsername: reservedUsername,
      reservedUntilMs: reservedUntil.toInt() * 1000,
    );
  }

  Future<Map<String, Object?>> _request(
    String method,
    String path, {
    required String bearer,
    Map<String, Object?>? body,
  }) async {
    try {
      final request = await _client
          .openUrl(method, _baseUri.resolve(path))
          .timeout(timeout);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $bearer');
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }
      final response = await request.close().timeout(timeout);
      final text = await utf8.decoder.bind(response).join().timeout(timeout);
      Map<String, Object?> data = const <String, Object?>{};
      if (text.isNotEmpty) {
        try {
          final decoded = jsonDecode(text);
          if (decoded is Map<String, Object?>) data = decoded;
        } on FormatException {
          if (response.statusCode >= 200 && response.statusCode < 300) {
            throw const SgIdentityException(
              SgIdentityErrorKind.invalidResponse,
            );
          }
        }
      }
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return data;
      }
      throw _mapError(
        response.statusCode,
        data['error'] is String ? data['error'] as String : null,
        response.headers.value(HttpHeaders.retryAfterHeader),
      );
    } on SgIdentityException {
      rethrow;
    } on TimeoutException {
      throw const SgIdentityException(SgIdentityErrorKind.offline);
    } on SocketException {
      throw const SgIdentityException(SgIdentityErrorKind.offline);
    } on HandshakeException {
      throw const SgIdentityException(SgIdentityErrorKind.offline);
    } on HttpException {
      throw const SgIdentityException(SgIdentityErrorKind.offline);
    } on OSError {
      throw const SgIdentityException(SgIdentityErrorKind.offline);
    } on FormatException {
      throw const SgIdentityException(SgIdentityErrorKind.invalidResponse);
    }
  }

  SgIdentityException _mapError(int status, String? code, String? retryAfter) {
    int? retrySeconds;
    if (retryAfter != null) retrySeconds = int.tryParse(retryAfter.trim());
    if (status == 429) {
      if (code == 'username_cooldown') {
        return SgIdentityException(
          SgIdentityErrorKind.usernameCooldown,
          retryAfterSeconds: retrySeconds,
        );
      }
      return SgIdentityException(
        SgIdentityErrorKind.rateLimited,
        retryAfterSeconds: retrySeconds,
      );
    }
    switch (code) {
      case 'invalid_username':
      case 'invalid_lookup_handle':
        return const SgIdentityException(SgIdentityErrorKind.invalidUsername);
      case 'username_taken':
        return const SgIdentityException(SgIdentityErrorKind.usernameTaken);
      case 'username_reserved':
        return const SgIdentityException(
          SgIdentityErrorKind.usernameReserved,
        );
      case 'username_same':
        return const SgIdentityException(SgIdentityErrorKind.usernameSame);
      case 'not_configured':
        return const SgIdentityException(SgIdentityErrorKind.notConfigured);
    }
    if (status == 401 || status == 403) {
      return const SgIdentityException(SgIdentityErrorKind.permissionDenied);
    }
    return const SgIdentityException(SgIdentityErrorKind.server);
  }

  @override
  void close() {
    _client.close(force: true);
  }
}
