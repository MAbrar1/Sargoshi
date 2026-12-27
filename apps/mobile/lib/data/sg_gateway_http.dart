// @summary Shared JSON HTTP transport for Sargoshi gateway clients: headers, JSON decode, timeout and offline mapping, and a typed status error.
// SG:ACC-09 — registration lock client.
// SG:ACC-13 — recovery-key sign-in client.
// SG:ACC-07 — server passkey client.
// SG:ACC-02 — contacts and invite client.
// SG:ACC-12 — device-link client.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'sg_signup_api.dart' show SgSignupConfig;

/// Typed gateway transport error. HTTP status failures keep the status code,
/// gateway error code and Retry-After seconds; transport failures are either
/// [offline] or [invalidResponse].
class SgGatewayHttpException implements Exception {
  const SgGatewayHttpException.status(
    this.statusCode, {
    this.code,
    this.retryAfterSeconds,
  }) : offline = false,
       invalidResponse = false;

  const SgGatewayHttpException.offline()
    : statusCode = 0,
      code = null,
      retryAfterSeconds = null,
      offline = true,
      invalidResponse = false;

  const SgGatewayHttpException.invalidResponse()
    : statusCode = -1,
      code = null,
      retryAfterSeconds = null,
      offline = false,
      invalidResponse = true;

  final int statusCode;
  final String? code;
  final int? retryAfterSeconds;
  final bool offline;
  final bool invalidResponse;

  @override
  String toString() => 'SgGatewayHttpException($statusCode)';
}

/// One HTTP client per gateway API client. It sends JSON, returns the decoded
/// object for 2xx responses and throws [SgGatewayHttpException] otherwise.
class SgGatewayHttp {
  SgGatewayHttp({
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

  Future<Map<String, Object?>?> send(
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
      final code = decoded?['error'] is String
          ? decoded!['error'] as String
          : null;
      final retry = int.tryParse(
        response.headers.value(HttpHeaders.retryAfterHeader)?.trim() ?? '',
      );
      throw SgGatewayHttpException.status(
        response.statusCode,
        code: code,
        retryAfterSeconds: retry,
      );
    } on SgGatewayHttpException {
      rethrow;
    } on TimeoutException {
      throw const SgGatewayHttpException.offline();
    } on SocketException {
      throw const SgGatewayHttpException.offline();
    } on HandshakeException {
      throw const SgGatewayHttpException.offline();
    } on HttpException {
      throw const SgGatewayHttpException.offline();
    } on OSError {
      throw const SgGatewayHttpException.offline();
    } on FormatException {
      throw const SgGatewayHttpException.invalidResponse();
    }
  }

  /// Sends one opaque binary body and expects a 2xx response.
  /// SG:ACC-11
  Future<void> putBytes(
    String path, {
    required String token,
    required List<int> bytes,
  }) async {
    try {
      final request = await _client
          .openUrl('PUT', _baseUri.resolve(path))
          .timeout(timeout);
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      request.headers.contentType = ContentType.binary;
      request.contentLength = bytes.length;
      request.add(bytes);
      final response = await request.close().timeout(timeout);
      final text = await utf8.decoder.bind(response).join().timeout(timeout);
      if (response.statusCode >= 200 && response.statusCode < 300) return;
      String? code;
      try {
        final raw = text.isEmpty ? null : jsonDecode(text);
        if (raw is Map && raw['error'] is String) code = raw['error'] as String;
      } on FormatException {
        code = null;
      }
      throw SgGatewayHttpException.status(
        response.statusCode,
        code: code,
        retryAfterSeconds: int.tryParse(
          response.headers.value(HttpHeaders.retryAfterHeader)?.trim() ?? '',
        ),
      );
    } on SgGatewayHttpException {
      rethrow;
    } on TimeoutException {
      throw const SgGatewayHttpException.offline();
    } on SocketException {
      throw const SgGatewayHttpException.offline();
    } on HandshakeException {
      throw const SgGatewayHttpException.offline();
    } on HttpException {
      throw const SgGatewayHttpException.offline();
    } on OSError {
      throw const SgGatewayHttpException.offline();
    } on FormatException {
      throw const SgGatewayHttpException.invalidResponse();
    }
  }

  /// Downloads an opaque binary body; returns null when the blob is absent.
  /// SG:ACC-11
  Future<List<int>?> getBytes(String path, {required String token}) async {
    try {
      final request = await _client
          .openUrl('GET', _baseUri.resolve(path))
          .timeout(timeout);
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      request.headers.set(HttpHeaders.acceptHeader, 'application/octet-stream');
      final response = await request.close().timeout(timeout);
      if (response.statusCode == 404) {
        await response.drain<void>();
        return null;
      }
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final builder = BytesBuilder(copy: false);
        await response.listen(builder.add).asFuture<void>().timeout(timeout);
        return builder.takeBytes();
      }
      final text = await utf8.decoder.bind(response).join().timeout(timeout);
      String? code;
      try {
        final raw = text.isEmpty ? null : jsonDecode(text);
        if (raw is Map && raw['error'] is String) code = raw['error'] as String;
      } on FormatException {
        code = null;
      }
      throw SgGatewayHttpException.status(
        response.statusCode,
        code: code,
        retryAfterSeconds: int.tryParse(
          response.headers.value(HttpHeaders.retryAfterHeader)?.trim() ?? '',
        ),
      );
    } on SgGatewayHttpException {
      rethrow;
    } on TimeoutException {
      throw const SgGatewayHttpException.offline();
    } on SocketException {
      throw const SgGatewayHttpException.offline();
    } on HandshakeException {
      throw const SgGatewayHttpException.offline();
    } on HttpException {
      throw const SgGatewayHttpException.offline();
    } on OSError {
      throw const SgGatewayHttpException.offline();
    } on FormatException {
      throw const SgGatewayHttpException.invalidResponse();
    }
  }

  void close() => _client.close(force: true);
}
