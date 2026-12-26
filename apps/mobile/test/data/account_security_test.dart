// @summary Data tests for account security: metadata, FFI recovery key rules, bridge store, passkey records and real loopback gateway recovery endpoints.
// SG:ACC-13 SG:ACC-20 SG:ACC-07 SG:STC-04 SG:STC-05 SG:STC-14
import 'dart:convert';
import 'dart:io';
import 'dart:math' show Random;

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_account_security.dart';
import 'package:sargoshi/data/sg_device_linking.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../support/sg_test_support.dart';

void main() {
  test('STC-04, STC-05 and STC-14 metadata match the settings spec', () {
    expect(SgPasskeySetting.id, 'STC-04');
    expect(SgPasskeySetting.scope, 'G');
    expect(SgPasskeySetting.featureId, 'ACC-07');
    expect(SgPasskeySetting.optionsText, 'Add, remove');
    expect(SgPasskeySetting.defaultValueText, 'None');
    expect(SgRecoverySignInSetting.id, 'STC-05');
    expect(SgRecoverySignInSetting.scope, 'G');
    expect(SgRecoverySignInSetting.featureId, 'ACC-13');
    expect(SgRecoverySignInSetting.optionsText, 'Allow, Disallow');
    expect(SgRecoverySignInSetting.defaultValueText, 'Allow');
    expect(SgSecurityKeysSetting.id, 'STC-14');
    expect(SgSecurityKeysSetting.scope, 'G');
    expect(SgSecurityKeysSetting.featureId, 'ACC-20');
    expect(SgSecurityKeysSetting.optionsText, 'Add, remove');
    expect(SgSecurityKeysSetting.defaultValueText, 'None');
  });

  test(
    'recovery key service checks words, checksum, QR payload and quiz',
    () async {
      final service = SgRecoveryKeyService();
      final words = await service.words();
      expect(words, hasLength(2048));
      expect(words, orderedEquals([...words]..sort()));
      expect(await service.suggestions('aban'), contains('abandon'));
      expect(await service.suggestions(''), isEmpty);
      expect(await service.isKnownWord('abandon'), isTrue);
      expect(await service.isKnownWord('notaword'), isFalse);

      final phrase = await service.generatePhrase();
      final generated = phrase.split(' ');
      expect(generated, hasLength(24));
      final ok = await service.check(generated);
      expect(ok.checksumState, SgRecoveryChecksumState.valid);
      expect(ok.isValid, isTrue);
      expect(ok.firstUnknownIndex, isNull);

      final unknown = await service.check(<String>[
        'notaword',
        ...generated.skip(1),
      ]);
      expect(unknown.firstUnknownIndex, 0);
      expect(unknown.checksumState, SgRecoveryChecksumState.incomplete);

      final missing = await service.check(generated.take(5).toList());
      expect(missing.checksumState, SgRecoveryChecksumState.incomplete);

      final badChecksum = await service.check(<String>[
        ...generated.take(23),
        generated.last == 'zoo' ? 'art' : 'zoo',
      ]);
      expect(badChecksum.checksumState, SgRecoveryChecksumState.invalid);

      final payload = service.kitQrPayload(generated);
      expect(payload, startsWith('sargoshi://recovery/v1?'));
      expect(service.parseKitQr(payload), generated);
      expect(service.parseKitQr('https://example.com'), isNull);
      expect(service.parseKitQr('sargoshi://recovery?phrase=a-b'), isNull);

      final v1 = await service.verifierForPhrase(generated.join(' '));
      final v2 = await service.verifierForPhrase(generated.join(' '));
      expect(v1, v2);
      expect(v1, hasLength(64));
      final other = await service.verifierForPhrase(
        '${generated.take(23).join(' ')} zoo',
      );
      expect(other, isNot(v1));

      final positions = service.quizPositions(
        // Deterministic Random is not exported; use a fixed check on indices.
        _FixedRandom(),
      );
      expect(positions, hasLength(3));
      expect(positions, orderedEquals([...positions]..sort()));
      final answers = <int, String>{
        for (final position in positions) position: generated[position],
      };
      expect(service.quizMatches(positions, generated, answers), isTrue);
      answers[positions.first] = 'zoo';
      expect(service.quizMatches(positions, generated, answers), isFalse);
    },
  );

  test(
    'BridgeSgAccountSecurityStore round trips via platform bridge',
    () async {
      final bridge = RecordingPlatformBridge();
      final store = BridgeSgAccountSecurityStore(bridge);
      expect((await store.loadRecovery()).signInAllowed, isTrue);
      expect(await store.loadPasskeys(), isEmpty);

      await store.saveRecovery(
        const SgRecoveryState(kitSavedAtMs: 100, quizPassedAtMs: 200),
      );
      final loaded = await store.loadRecovery();
      expect(loaded.kitSavedAtMs, 100);
      expect(loaded.quizPassedAtMs, 200);
      expect(loaded.signInAllowed, isTrue);

      await store.saveRecovery(
        const SgRecoveryState(
          kitSavedAtMs: 100,
          quizPassedAtMs: 200,
          signInAllowed: false,
        ),
      );
      expect((await store.loadRecovery()).signInAllowed, isFalse);
      expect(bridge.writes[SgSettingKeys.recoverySignInAllowed], 'disallow');

      final records = <SgPasskeyRecord>[
        const SgPasskeyRecord(
          id: 'pk-1',
          name: 'Phone',
          kind: SgPasskeyKind.passkey,
          createdAtMs: 1,
          testedAtMs: 2,
          lastUsedAtMs: 3,
        ),
        const SgPasskeyRecord(
          id: 'sk-1',
          name: 'USB key',
          kind: SgPasskeyKind.securityKey,
          createdAtMs: 4,
        ),
      ];
      await store.savePasskeys(records);
      final read = await store.loadPasskeys();
      expect(read.map((r) => r.id), <String>['pk-1', 'sk-1']);
      expect(read.last.kind, SgPasskeyKind.securityKey);
      expect(read.first.lastUsedAtMs, 3);

      final broken = RecordingPlatformBridge(
        settings: <String, String?>{SgSettingKeys.passkeyRecords: 'not json'},
      );
      expect(
        () => BridgeSgAccountSecurityStore(broken).loadPasskeys(),
        throwsA(isA<FormatException>()),
      );
    },
  );

  test('gateway recovery client registers and signs in over HTTP', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    final requests = <String>[];
    final bodies = <String>[];
    var failNext = false;
    var failPermission = false;
    server.listen((request) async {
      requests.add('${request.method} ${request.uri.path}');
      final body = await utf8.decoder.bind(request).join();
      bodies.add(body);
      if (failNext) {
        failNext = false;
        request.response.statusCode = 500;
        request.response.write(
          jsonEncode(<String, Object?>{'error': 'internal'}),
        );
        await request.response.close();
        return;
      }
      if (failPermission) {
        failPermission = false;
        request.response.statusCode = 403;
        request.response.write(
          jsonEncode(<String, Object?>{'error': 'forbidden'}),
        );
        await request.response.close();
        return;
      }
      if (request.uri.path == '/v1/accounts/recovery-key') {
        expect(request.method, 'PUT');
        expect(request.headers.value('authorization'), 'Bearer at_token');
        request.response.statusCode = 204;
      } else if (request.uri.path == '/v1/auth/recovery') {
        expect(request.method, 'POST');
        final data = jsonDecode(body) as Map<String, Object?>;
        if (data['verifier'] == 'bad') {
          request.response.statusCode = 401;
          request.response.write(
            jsonEncode(<String, Object?>{'error': 'invalid_recovery_key'}),
          );
        } else {
          request.response.statusCode = 200;
          request.response.write(
            jsonEncode(<String, Object?>{
              'registration_token': 'rt_token_123',
              'expires_in': 900,
            }),
          );
        }
      } else {
        request.response.statusCode = 404;
      }
      await request.response.close();
    });
    final api = SgGatewayRecoverySignInApi(
      baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
    );
    addTearDown(api.close);

    await api.registerKey(accessToken: 'at_token', verifier: 'verifier-1');
    expect(jsonDecode(bodies.last), <String, Object?>{
      'verifier': 'verifier-1',
    });

    final token = await api.signIn(
      identifier: 'ali@example.com',
      verifier: 'verifier-1',
    );
    expect(token, 'rt_token_123');
    expect(jsonDecode(bodies.last), <String, Object?>{
      'identifier': 'ali@example.com',
      'verifier': 'verifier-1',
    });

    await expectLater(
      api.signIn(identifier: 'ali@example.com', verifier: 'bad'),
      throwsA(
        isA<SgRecoveryAuthException>().having(
          (e) => e.kind,
          'kind',
          SgRecoveryAuthErrorKind.invalidKey,
        ),
      ),
    );
    failNext = true;
    await expectLater(
      api.signIn(identifier: 'ali@example.com', verifier: 'verifier-1'),
      throwsA(
        isA<SgRecoveryAuthException>().having(
          (e) => e.kind,
          'kind',
          SgRecoveryAuthErrorKind.server,
        ),
      ),
    );
    failPermission = true;
    await expectLater(
      api.registerKey(accessToken: 'at_token', verifier: 'verifier-1'),
      throwsA(
        isA<SgRecoveryAuthException>().having(
          (e) => e.kind,
          'kind',
          SgRecoveryAuthErrorKind.permissionDenied,
        ),
      ),
    );
    expect(requests, contains('PUT /v1/accounts/recovery-key'));
    expect(requests, contains('POST /v1/auth/recovery'));

    final offline = SgGatewayRecoverySignInApi(
      baseUri: Uri.parse('http://127.0.0.1:1'),
      timeout: const Duration(milliseconds: 300),
    );
    addTearDown(offline.close);
    await expectLater(
      offline.signIn(identifier: 'ali@example.com', verifier: 'verifier-1'),
      throwsA(
        isA<SgRecoveryAuthException>().having(
          (e) => e.kind,
          'kind',
          SgRecoveryAuthErrorKind.offline,
        ),
      ),
    );
  });
  test('gateway passkey client lists, registers, tests, removes and signs in', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    final requests = <String>[];
    final bodies = <String>[];
    server.listen((request) async {
      requests.add('${request.method} ${request.uri.path}');
      final body = await utf8.decoder.bind(request).join();
      bodies.add(body);
      final path = request.uri.path;
      request.response.headers.contentType = ContentType.json;
      if (path == '/v1/accounts/passkeys/options') {
        final data = jsonDecode(body) as Map<String, Object?>;
        if (data['kind'] == 'security_key') {
          expect(data['name'], 'USB');
        }
        request.response.write(
          jsonEncode(<String, Object?>{
            'challenge_id': 'challenge-1',
            'options': <String, Object?>{'challenge': 'server'},
          }),
        );
      } else if (path == '/v1/accounts/passkeys' && request.method == 'GET') {
        request.response.write(
          jsonEncode(<String, Object?>{
            'passkeys': <Object?>[
              <String, Object?>{
                'id': 'pk-1',
                'credential_id': 'cred-1',
                'name': 'Phone',
                'kind': 'passkey',
                'created_at_ms': 10,
                'last_used_at_ms': null,
                'tested_at_ms': 5,
              },
            ],
          }),
        );
      } else if (path == '/v1/accounts/passkeys' && request.method == 'POST') {
        request.response.statusCode = 201;
        request.response.write(
          jsonEncode(<String, Object?>{
            'id': 'pk-2',
            'credential_id': 'cred-2',
            'name': 'USB',
            'kind': 'security_key',
            'created_at_ms': 20,
          }),
        );
      } else if (path.endsWith('/test/options')) {
        request.response.write(
          jsonEncode(<String, Object?>{
            'challenge_id': 'test-1',
            'options': <String, Object?>{'challenge': 'test-server'},
          }),
        );
      } else if (path.endsWith('/test')) {
        request.response.write(
          jsonEncode(<String, Object?>{
            'id': 'pk-1',
            'credential_id': 'cred-1',
            'name': 'Phone',
            'kind': 'passkey',
            'created_at_ms': 10,
            'tested_at_ms': 30,
            'last_used_at_ms': 30,
          }),
        );
      } else if (path == '/v1/accounts/passkeys/pk-1' && request.method == 'DELETE') {
        request.response.statusCode = 204;
      } else if (path == '/v1/auth/passkey/options') {
        final data = jsonDecode(body) as Map<String, Object?>;
        if (data['username'] == 'missing') {
          request.response.statusCode = 401;
        } else {
          request.response.write(
            jsonEncode(<String, Object?>{
              'challenge_id': 'signin-1',
              'options': <String, Object?>{'challenge': 'signin-server'},
            }),
          );
        }
      } else if (path == '/v1/auth/passkey/verify') {
        request.response.write(
          jsonEncode(<String, Object?>{
            'registration_token': 'rt_passkey_123',
            'expires_in': 900,
          }),
        );
      } else {
        request.response.statusCode = 404;
      }
      await request.response.close();
    });
    final api = SgGatewayPasskeyApi(
      baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
    );
    addTearDown(api.close);

    final options = await api.registrationOptions(
      accessToken: 'at_token',
      name: 'USB',
      kind: SgPasskeyKind.securityKey,
    );
    expect(options.challengeId, 'challenge-1');
    expect(options.options['challenge'], 'server');

    final created = await api.register(
      accessToken: 'at_token',
      challengeId: 'challenge-1',
      credential: <String, Object?>{'id': 'cred-2'},
    );
    expect(created.id, 'pk-2');
    expect(created.kind, SgPasskeyKind.securityKey);

    final list = await api.list(accessToken: 'at_token');
    expect(list.single.testedAtMs, 5);
    expect(list.single.kind, SgPasskeyKind.passkey);

    final testOptions = await api.testOptions(accessToken: 'at_token', id: 'pk-1');
    expect(testOptions.challengeId, 'test-1');
    final tested = await api.testVerify(
      accessToken: 'at_token',
      id: 'pk-1',
      challengeId: 'test-1',
      credential: <String, Object?>{'id': 'cred-1'},
    );
    expect(tested.testedAtMs, 30);

    await api.remove(accessToken: 'at_token', id: 'pk-1');

    final signIn = await api.signInOptions(username: 'ali_123');
    expect(signIn.challengeId, 'signin-1');
    final token = await api.signInVerify(
      challengeId: 'signin-1',
      credential: <String, Object?>{'id': 'cred-1'},
    );
    expect(token, 'rt_passkey_123');
    await expectLater(
      api.signInOptions(username: 'missing'),
      throwsA(
        isA<SgPasskeyApiException>().having(
          (e) => e.kind,
          'kind',
          SgPasskeyErrorKind.unauthorized,
        ),
      ),
    );
    expect(requests, contains('POST /v1/accounts/passkeys/options'));
    expect(requests, contains('DELETE /v1/accounts/passkeys/pk-1'));
    expect(requests, contains('POST /v1/auth/passkey/verify'));
  });

  test('recovery key seals and restores a backup archive through FFI', () async {
    final service = SgRecoveryKeyService();
    final phrase = await service.generatePhrase();
    final payload = utf8.encode('sargoshi-backup-payload' * 10);
    final archive = await service.sealArchive(phrase: phrase, payload: payload);
    expect(archive.length, greaterThan(payload.length));
    final restored = await service.openArchive(phrase: phrase, archive: archive);
    expect(restored, payload);
    final otherPhrase = await service.generatePhrase();
    await expectLater(
      service.openArchive(phrase: otherPhrase, archive: archive),
      throwsA(isA<Object>()),
    );
  });

  test('gateway device link client sends idempotency key and parses responses', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    String? idempotency;
    final requests = <String>[];
    server.listen((request) async {
      requests.add('${request.method} ${request.uri.path}');
      final body = await utf8.decoder.bind(request).join();
      request.response.headers.contentType = ContentType.json;
      final path = request.uri.path;
      if (path == '/v1/devices/link-requests') {
        idempotency = request.headers.value('Idempotency-Key');
        expect(jsonDecode(body), isA<Map<String, Object?>>());
        request.response.statusCode = 201;
        request.response.write(
          jsonEncode(<String, Object?>{
            'approval_id': '11111111-1111-1111-1111-111111111111',
            'poll_token': 'poll-1',
            'status': 'pending',
            'match_code': '🍎🌙⭐🔥',
            'expires_at': 100,
            'poll': 'secret',
          }),
        );
      } else if (path.endsWith('/poll')) {
        request.response.write(
          jsonEncode(<String, Object?>{
            'approval_id': '11111111-1111-1111-1111-111111111111',
            'status': 'approved',
            'account_id': 'acct-1',
            'device_id': 'dev-2',
            'username': 'ali_123',
            'display_name': 'Ali',
            'access_token': 'at_new',
            'refresh_token': 'rf_new',
          }),
        );
      } else if (path == '/v1/devices/approvals') {
        expect(request.headers.value('authorization'), 'Bearer at_token');
        request.response.write(
          jsonEncode(<String, Object?>{
            'approvals': <Object?>[
              <String, Object?>{
                'approval_id': 'approval-1',
                'device_id': 'dev-2',
                'device_name': 'New phone',
                'match_code': '🍎🌙⭐🔥',
                'signals': <String>['recent_code_request'],
                'created_at': 10,
                'expires_at': 20,
              },
            ],
          }),
        );
      } else if (path.endsWith('/decision')) {
        expect(request.headers.value('authorization'), 'Bearer at_token');
        final data = jsonDecode(body) as Map<String, Object?>;
        expect(data['decision'], 'approve');
        expect(data['signature'], 'c2ln');
        request.response.write(
          jsonEncode(<String, Object?>{'status': 'approved'}),
        );
      } else if (path == '/v1/devices' && request.method == 'GET') {
        expect(request.headers.value('authorization'), 'Bearer at_token');
        request.response.write(
          jsonEncode(<String, Object?>{
            'devices': <Object?>[
              <String, Object?>{
                'id': 'dev-1',
                'name': 'My phone',
                'platform': 'android',
                'app_version': '0.1.0',
                'health': 'current',
                'is_current': true,
                'last_active_at': 100,
                'last_ip_class': 'local_network',
                'location_class': 'home_region',
                'created_at': 50,
              },
            ],
          }),
        );
      } else if (path == '/v1/devices/dev-2' && request.method == 'PATCH') {
        expect(request.headers.value('authorization'), 'Bearer at_token');
        final data = jsonDecode(body) as Map<String, Object?>;
        expect(data['name'], 'Kitchen tablet');
        request.response.write(
          jsonEncode(<String, Object?>{
            'id': 'dev-2',
            'name': 'Kitchen tablet',
            'platform': 'android',
            'app_version': '0.1.0',
            'health': 'healthy',
            'is_current': false,
            'last_active_at': 100,
            'last_ip_class': 'local_network',
            'location_class': 'home_region',
            'created_at': 60,
          }),
        );
      } else if (path == '/v1/devices/dev-2' && request.method == 'DELETE') {
        expect(request.headers.value('authorization'), 'Bearer at_token');
        request.response.statusCode = 204;
      } else if (path == '/v1/devices/dev-2/wipe') {
        expect(request.headers.value('authorization'), 'Bearer at_token');
        final data = jsonDecode(body) as Map<String, Object?>;
        expect(data['confirm'], true);
        expect(data['wipe_id'], 'wipe-1');
        expect(data['signature'], 'c2ln');
        request.response.write(jsonEncode(<String, Object?>{'status': 'queued'}));
      } else {
        request.response.statusCode = 404;
      }
      await request.response.close();
    });
    final api = SgGatewayDeviceLinkApi(
      baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
    );
    addTearDown(api.close);

    final created = await api.createRequest(
      registrationToken: 'rt_token',
      deviceName: 'New phone',
      uploadBundle: 'bundle',
      idempotencyKey: 'idem-1',
    );
    expect(idempotency, 'idem-1');
    expect(created['approval_id'], '11111111-1111-1111-1111-111111111111');
    expect(created['poll_token'], 'poll-1');

    final polled = await api.poll(
      approvalId: '11111111-1111-1111-1111-111111111111',
      pollToken: 'poll-1',
    );
    expect(polled['status'], 'approved');
    expect(polled['username'], 'ali_123');

    final approvals = await api.pendingApprovals(accessToken: 'at_token');
    expect(approvals.single.deviceName, 'New phone');
    expect(approvals.single.createdAtMs, 10000);
    expect(approvals.single.signals, <String>['recent_code_request']);
    expect(approvals.single.platform, 'android');

    final devices = await api.listDevices(accessToken: 'at_token');
    expect(devices.single.id, 'dev-1');
    expect(devices.single.isCurrent, isTrue);
    expect(devices.single.lastActiveAtMs, 100000);
    final renamed = await api.renameDevice(
      accessToken: 'at_token',
      deviceId: 'dev-2',
      name: 'Kitchen tablet',
    );
    expect(renamed.name, 'Kitchen tablet');
    await api.revokeDevice(accessToken: 'at_token', deviceId: 'dev-2');
    await api.requestWipe(
      accessToken: 'at_token',
      deviceId: 'dev-2',
      wipeId: 'wipe-1',
      signature: 'c2ln',
    );

    await api.decide(
      accessToken: 'at_token',
      approvalId: 'approval-1',
      decision: 'approve',
      signature: 'c2ln',
    );
    expect(requests, contains('POST /v1/devices/link-requests'));
    expect(requests, contains('POST /v1/devices/approvals/approval-1/decision'));
    expect(requests, contains('GET /v1/devices'));
    expect(requests, contains('PATCH /v1/devices/dev-2'));
    expect(requests, contains('DELETE /v1/devices/dev-2'));
    expect(requests, contains('POST /v1/devices/dev-2/wipe'));
  });
}

/// Tiny deterministic Random for quiz index selection.
class _FixedRandom implements Random {
  int _next = 0;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;

  @override
  int nextInt(int max) => _next++ % max;

}
