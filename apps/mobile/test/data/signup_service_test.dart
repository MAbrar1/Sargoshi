// @summary Real HTTP and SQLCipher tests for the sign-up client: loopback gateway calls, Rust device key bundle, typed errors, account and age profile persistence.
// SG:ACC-01 — send code, verify, register with a real SGKB device bundle over a real loopback socket and store the account encrypted.
// SG:ACC-21 — age band upload sends only the band and the local profile row is stored encrypted.
// SG:STC-15 — date of birth and age profile read back from the encrypted database.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_signup_api.dart';
import 'package:sargoshi/data/sg_signup_models.dart';
import 'package:sargoshi/data/sg_signup_store.dart';

class _RecordedRequest {
  _RecordedRequest(this.method, this.path, this.headers, this.body);
  final String method;
  final String path;
  final HttpHeaders headers;
  final Map<String, Object?> body;
}

Future<HttpServer> _startGateway({
  required List<_RecordedRequest> recorded,
  Set<String> takenUsernames = const <String>{},
  bool lockedAgeBand = false,
}) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    final text = await utf8.decoder.bind(request).join();
    Map<String, Object?> body = const <String, Object?>{};
    if (text.isNotEmpty) {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, Object?>) body = decoded;
    }
    recorded.add(
      _RecordedRequest(request.method, request.uri.path, request.headers, body),
    );
    final response = request.response;
    void json(int status, Map<String, Object?> payload, {int? retryAfter}) {
      response.statusCode = status;
      response.headers.contentType = ContentType.json;
      if (retryAfter != null) {
        response.headers.set(HttpHeaders.retryAfterHeader, '$retryAfter');
      }
      response.write(jsonEncode(payload));
    }

    switch (request.uri.path) {
      case '/v1/auth/otp':
        final identifier = body['identifier'];
        if (identifier == 'rate@example.test') {
          json(429, <String, Object?>{'error': 'rate_limited'}, retryAfter: 42);
        } else if (identifier == '+923009999999' &&
            body['channel'] == 'voice') {
          json(502, <String, Object?>{'error': 'delivery_failed'});
        } else {
          json(202, <String, Object?>{'status': 'accepted'});
        }
      case '/v1/auth/verify':
        if (body['code'] == '482913') {
          json(200, <String, Object?>{'registration_token': 'rt_token_1'});
        } else {
          json(401, <String, Object?>{'error': 'unauthorized'});
        }
      case '/v1/accounts':
        if (request.headers.value(HttpHeaders.authorizationHeader) ==
            'Bearer blocked') {
          json(403, <String, Object?>{'error': 'forbidden'});
        } else if (takenUsernames.contains(body['username'])) {
          json(409, <String, Object?>{'error': 'username_taken'});
        } else {
          json(201, <String, Object?>{
            'account_id': 'acct-1',
            'device_id': 'dev-1',
            'access_token': 'at_token_1',
            'refresh_token': 'rf_token_1',
            'access_expires_in': 900,
            'refresh_expires_in': 2592000,
          });
        }
      case '/v1/accounts/age-band':
        if (request.headers.value(HttpHeaders.authorizationHeader) !=
            'Bearer at_token_1') {
          json(401, <String, Object?>{'error': 'unauthorized'});
        } else if (lockedAgeBand) {
          json(409, <String, Object?>{'error': 'age_band_locked'});
        } else {
          json(200, <String, Object?>{
            'age_band': body['age_band'],
            'set_at': 1700000000,
          });
        }
      default:
        json(404, <String, Object?>{'error': 'not_found'});
    }
    await response.close();
  });
  return server;
}

Future<int> _closedPort() async {
  final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final port = socket.port;
  await socket.close();
  return port;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Use real loopback sockets: the test binding installs a mock HttpClient
  // that answers every request with status 400.
  HttpOverrides.global = null;

  test('real loopback gateway sign-up flow with Rust device bundle', () async {
    final recorded = <_RecordedRequest>[];
    final server = await _startGateway(
      recorded: recorded,
      takenUsernames: const <String>{'taken_name'},
    );
    addTearDown(server.close);
    final api = SgGatewaySignupApi(
      baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
    );
    addTearDown(api.close);

    await api.sendCode(
      identifier: '+923001234567',
      channel: SgSignupChannel.sms,
    );
    await api.sendCode(identifier: '+923001234567', channel: SgSignupChannel.voice);
    await api.sendCode(
      identifier: 'ali@example.test',
      channel: SgSignupChannel.email,
    );
    expect(recorded[0].body['channel'], 'sms');
    expect(recorded[1].body['channel'], 'voice');
    expect(recorded[2].body['channel'], 'email');

    await expectLater(
      api.verifyCode(identifier: '+923001234567', code: '000000'),
      throwsA(
        isA<SgSignupException>().having(
          (error) => error.kind,
          'kind',
          SgSignupErrorKind.invalidCode,
        ),
      ),
    );
    final token = await api.verifyCode(
      identifier: '+923001234567',
      code: '482913',
    );
    expect(token, 'rt_token_1');

    await expectLater(
      api.registerAccount(
        username: 'taken_name',
        displayName: 'taken_name',
        registrationToken: token,
        deviceName: 'Test Phone',
      ),
      throwsA(
        isA<SgSignupException>().having(
          (error) => error.kind,
          'kind',
          SgSignupErrorKind.usernameTaken,
        ),
      ),
    );

    final account = await api.registerAccount(
      username: 'ali_123',
      displayName: 'ali_123',
      registrationToken: token,
      deviceName: 'Test Phone',
    );
    expect(account.accountId, 'acct-1');
    expect(account.deviceId, 'dev-1');
    expect(account.accessToken, 'at_token_1');
    expect(account.refreshToken, 'rf_token_1');
    expect(account.identitySecret, isNotEmpty);
    expect(account.prekeySecrets, isNotEmpty);
    final registerCall = recorded.lastWhere((r) => r.path == '/v1/accounts');
    final device = registerCall.body['device']! as Map<String, Object?>;
    final bundle = base64Decode(device['upload_bundle']! as String);
    expect(String.fromCharCodes(bundle.sublist(0, 4)), 'SGKB');
    expect(device['one_time_prekeys'], isEmpty);

    await api.setAgeBand(accessToken: account.accessToken, band: SgAgeBand.under13);
    final ageCall = recorded.lastWhere(
      (r) => r.path == '/v1/accounts/age-band',
    );
    expect(ageCall.method, 'PUT');
    expect(ageCall.body, <String, Object?>{'age_band': 'under_13'});
    expect(ageCall.body.containsKey('date_of_birth'), isFalse);
  });

  test('typed errors map from real HTTP responses and offline sockets', () async {
    final recorded = <_RecordedRequest>[];
    final server = await _startGateway(
      recorded: recorded,
      lockedAgeBand: true,
    );
    addTearDown(server.close);
    final api = SgGatewaySignupApi(
      baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
    );
    addTearDown(api.close);

    await expectLater(
      api.sendCode(
        identifier: 'rate@example.test',
        channel: SgSignupChannel.email,
      ),
      throwsA(
        isA<SgSignupException>()
            .having((e) => e.kind, 'kind', SgSignupErrorKind.rateLimited)
            .having((e) => e.retryAfterSeconds, 'retryAfter', 42),
      ),
    );
    await expectLater(
      api.sendCode(
        identifier: '+923009999999',
        channel: SgSignupChannel.voice,
      ),
      throwsA(
        isA<SgSignupException>().having(
          (e) => e.kind,
          'kind',
          SgSignupErrorKind.deliveryFailed,
        ),
      ),
    );
    await expectLater(
      api.setAgeBand(accessToken: 'at_token_1', band: SgAgeBand.under13),
      throwsA(
        isA<SgSignupException>().having(
          (e) => e.kind,
          'kind',
          SgSignupErrorKind.ageBandLocked,
        ),
      ),
    );
    await expectLater(
      api.setAgeBand(accessToken: 'wrong', band: SgAgeBand.under13),
      throwsA(
        isA<SgSignupException>().having(
          (e) => e.kind,
          'kind',
          SgSignupErrorKind.permissionDenied,
        ),
      ),
    );

    final closed = await _closedPort();
    final offlineApi = SgGatewaySignupApi(
      baseUri: Uri.parse('http://127.0.0.1:$closed'),
      timeout: const Duration(seconds: 2),
    );
    addTearDown(offlineApi.close);
    await expectLater(
      offlineApi.sendCode(
        identifier: 'ali@example.test',
        channel: SgSignupChannel.email,
      ),
      throwsA(
        isA<SgSignupException>().having(
          (e) => e.kind,
          'kind',
          SgSignupErrorKind.offline,
        ),
      ),
    );
  });

  test('encrypted store saves account and age profile, STC-15 reads them back', () async {
    final dir = Directory.systemTemp.createTempSync('sg_signup_store');
    addTearDown(() => dir.deleteSync(recursive: true));
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: FileSgDatabaseKeyStore(dir),
      clockMs: () => 1700000000000,
    );
    await runtime.start();
    addTearDown(() async {
      await runtime.dispose();
    });
    final store = RuntimeSgSignupStore(runtime);
    expect(await store.loadAccount(), isNull);
    expect(await store.loadAgeProfile(), isNull);
    final account = SgSignupAccount(
      username: 'ali_123',
      displayName: 'ali_123',
      accountId: 'acct-1',
      deviceId: 'dev-1',
      identitySecret: Uint8List.fromList(<int>[1, 2, 3, 4]),
      prekeySecrets: Uint8List.fromList(<int>[5, 6, 7]),
      accessToken: 'at_secret_value_123',
      refreshToken: 'rf_secret_value_456',
    );
    await store.saveAccount(account, nowMs: 1700000000000);
    final loaded = await store.loadAccount();
    expect(loaded?.username, 'ali_123');
    expect(loaded?.identitySecret, account.identitySecret);
    expect(loaded?.prekeySecrets, account.prekeySecrets);
    expect(loaded?.accessToken, account.accessToken);

    final profile = SgAgeProfile(
      dateOfBirth: '2012-05-06',
      ageBand: SgAgeBand.age13to15,
      overrides: sgAgeDefaultOverrides(SgAgeBand.age13to15),
      setAtMs: 1700000000000,
    );
    await store.saveAgeProfile(profile);
    final storedProfile = await store.loadAgeProfile();
    expect(storedProfile?.dateOfBirth, '2012-05-06');
    expect(storedProfile?.ageBand, SgAgeBand.age13to15);
    expect(storedProfile?.overrides.length, 4);

    final rawFile = runtime.databaseFile.readAsBytesSync();
    final rawText = latin1.decode(rawFile, allowInvalid: true);
    expect(rawText.contains('at_secret_value_123'), isFalse);
    expect(rawText.contains('rf_secret_value_456'), isFalse);
    expect(rawText.contains('2012-05-06'), isFalse);
    expect(String.fromCharCodes(rawFile.sublist(0, 15)), isNot('SQLite format 3'));
  });
}
