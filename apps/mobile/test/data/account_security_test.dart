// @summary Data tests for account security: metadata, FFI recovery key rules, bridge store, passkey records and real loopback gateway recovery endpoints.
// SG:ACC-13 SG:ACC-20 SG:ACC-07 SG:STC-04 SG:STC-05 SG:STC-14
import 'dart:convert';
import 'dart:io';
import 'dart:math' show Random;

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_account_security.dart';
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
