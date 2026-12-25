// @summary Real gateway sign-up client: one-time code send, verification, account registration with Rust device keys and age-band upload over HTTP with typed errors.
// SG:ACC-01 — code send (SMS, email, voice), verify, username registration with a real device key bundle and resend error mapping.
// SG:ACC-21 — uploads only the age band, never the date of birth.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../platform/sg_crypto_bridge.dart';
import 'sg_signup_models.dart';

/// Compile-time gateway base URL. Defaults to the Android emulator host alias.
class SgSignupConfig {
  static const String gatewayBaseUrl = String.fromEnvironment(
    'SG_GATEWAY_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );
}

/// Sign-up gateway operations. Tests provide their own implementation only in
/// test directories.
abstract interface class SgSignupApi {
  Future<void> sendCode({
    required String identifier,
    required SgSignupChannel channel,
  });

  Future<String> verifyCode({
    required String identifier,
    required String code,
  });

  Future<SgSignupAccount> registerAccount({
    required String username,
    required String displayName,
    required String registrationToken,
    required String deviceName,
  });

  Future<void> setAgeBand({
    required String accessToken,
    required SgAgeBand band,
  });

  void close();
}

class SgGatewaySignupApi implements SgSignupApi {
  SgGatewaySignupApi({
    Uri? baseUri,
    this.crypto = const SgCryptoBridge(),
    this.timeout = const Duration(seconds: 20),
    HttpClient? client,
  }) : _baseUri = baseUri ?? Uri.parse(SgSignupConfig.gatewayBaseUrl),
       _client = client ?? HttpClient() {
    _client.connectionTimeout = const Duration(seconds: 15);
  }

  final Uri _baseUri;
  final SgCryptoBridge crypto;
  final Duration timeout;
  final HttpClient _client;

  @override
  Future<void> sendCode({
    required String identifier,
    required SgSignupChannel channel,
  }) async {
    await _request(
      'POST',
      '/v1/auth/otp',
      context: 'send',
      body: <String, Object?>{
        'identifier': identifier.trim(),
        'channel': channel.name,
      },
    );
  }

  @override
  Future<String> verifyCode({
    required String identifier,
    required String code,
  }) async {
    final body = await _request(
      'POST',
      '/v1/auth/verify',
      context: 'verify',
      body: <String, Object?>{
        'identifier': identifier.trim(),
        'code': code.trim(),
        'device_name': 'Sargoshi Android',
      },
    );
    final token = body['registration_token'];
    if (token is! String || token.isEmpty) {
      throw const SgSignupException(SgSignupErrorKind.invalidResponse);
    }
    return token;
  }

  @override
  Future<SgSignupAccount> registerAccount({
    required String username,
    required String displayName,
    required String registrationToken,
    required String deviceName,
  }) async {
    final SgCryptoIdentity identity;
    final SgCryptoPrekeys prekeys;
    try {
      identity = await crypto.identityCreate();
      prekeys = await crypto.prekeysGenerate(
        identitySecretBlob: identity.secretBlob,
        spkId: 1,
        opkStartId: 1,
        opkCount: 100,
      );
    } on Object {
      throw const SgSignupException(SgSignupErrorKind.server);
    }
    final body = await _request(
      'POST',
      '/v1/accounts',
      context: 'register',
      body: <String, Object?>{
        'registration_token': registrationToken,
        'username': username.trim(),
        'display_name': displayName.trim(),
        'device': <String, Object?>{
          'name': deviceName,
          'upload_bundle': base64Encode(prekeys.uploadBundle),
          'one_time_prekeys': const <Object?>[],
        },
      },
    );
    final accountId = body['account_id'];
    final deviceId = body['device_id'];
    final accessToken = body['access_token'];
    final refreshToken = body['refresh_token'];
    if (accountId is! String ||
        deviceId is! String ||
        accessToken is! String ||
        refreshToken is! String) {
      throw const SgSignupException(SgSignupErrorKind.invalidResponse);
    }
    return SgSignupAccount(
      username: username.trim(),
      displayName: displayName.trim(),
      accountId: accountId,
      deviceId: deviceId,
      identitySecret: Uint8List.fromList(identity.secretBlob),
      prekeySecrets: Uint8List.fromList(prekeys.secretsBlob),
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }

  @override
  Future<void> setAgeBand({
    required String accessToken,
    required SgAgeBand band,
  }) async {
    await _request(
      'PUT',
      '/v1/accounts/age-band',
      context: 'age',
      bearer: accessToken,
      body: <String, Object?>{'age_band': band.wire},
    );
  }

  Future<Map<String, Object?>> _request(
    String method,
    String path, {
    required String context,
    Map<String, Object?>? body,
    String? bearer,
  }) async {
    try {
      final request = await _client
          .openUrl(method, _baseUri.resolve(path))
          .timeout(timeout);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (bearer != null) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $bearer');
      }
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }
      final response = await request.close().timeout(timeout);
      final text = await utf8.decoder
          .bind(response)
          .join()
          .timeout(timeout);
      Map<String, Object?> data = const <String, Object?>{};
      if (text.isNotEmpty) {
        try {
          final decoded = jsonDecode(text);
          if (decoded is Map<String, Object?>) data = decoded;
        } on FormatException {
          if (response.statusCode >= 200 && response.statusCode < 300) {
            throw const SgSignupException(SgSignupErrorKind.invalidResponse);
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
        context,
      );
    } on SgSignupException {
      rethrow;
    } on TimeoutException {
      throw const SgSignupException(SgSignupErrorKind.offline);
    } on SocketException {
      throw const SgSignupException(SgSignupErrorKind.offline);
    } on HandshakeException {
      throw const SgSignupException(SgSignupErrorKind.offline);
    } on HttpException {
      throw const SgSignupException(SgSignupErrorKind.offline);
    } on OSError {
      throw const SgSignupException(SgSignupErrorKind.offline);
    } on FormatException {
      throw const SgSignupException(SgSignupErrorKind.invalidResponse);
    }
  }

  SgSignupException _mapError(
    int status,
    String? code,
    String? retryAfter,
    String context,
  ) {
    int? retrySeconds;
    if (retryAfter != null) retrySeconds = int.tryParse(retryAfter.trim());
    if (status == 429) {
      return SgSignupException(
        SgSignupErrorKind.rateLimited,
        retryAfterSeconds: retrySeconds,
      );
    }
    switch (code) {
      case 'invalid_identifier':
        return const SgSignupException(SgSignupErrorKind.invalidIdentifier);
      case 'invalid_lookup_handle':
        return const SgSignupException(SgSignupErrorKind.invalidUsername);
      case 'username_taken':
        return const SgSignupException(SgSignupErrorKind.usernameTaken);
      case 'identifier_in_use':
        return const SgSignupException(SgSignupErrorKind.identifierInUse);
      case 'age_band_locked':
        return const SgSignupException(SgSignupErrorKind.ageBandLocked);
      case 'invalid_age_band':
        return const SgSignupException(SgSignupErrorKind.invalidAgeBand);
      case 'delivery_failed':
        return const SgSignupException(SgSignupErrorKind.deliveryFailed);
      case 'not_configured':
        return const SgSignupException(SgSignupErrorKind.notConfigured);
      case 'invalid_channel':
        return const SgSignupException(SgSignupErrorKind.channelInvalid);
    }
    if (status == 401 && context == 'verify') {
      return const SgSignupException(SgSignupErrorKind.invalidCode);
    }
    if (status == 401 || status == 403) {
      return const SgSignupException(SgSignupErrorKind.permissionDenied);
    }
    return const SgSignupException(SgSignupErrorKind.server);
  }

  @override
  void close() {
    _client.close(force: true);
  }
}
