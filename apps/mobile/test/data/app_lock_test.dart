// @summary Tests for app lock and registration lock: settings metadata, Argon2id PIN verifier, attempt delays, process-death persistence, lifecycle lock and the gateway client.
// SG:PRV-14 — PIN and biometric app lock, lock-after presets, attempt delays and lock surviving process death.
// SG:STC-01 — STC-01 metadata and mode wire values.
// SG:STC-02 — STC-02 metadata and lock-after wire values.
// SG:ACC-09 — registration lock PIN rules, 14-day reminder, local store and gateway client.
// SG:STC-03 — STC-03 metadata.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_app_lock.dart';
import 'package:sargoshi/data/sg_registration_lock.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_test_support.dart';

List<String> _csvRow(String line) {
  final out = <String>[];
  final current = StringBuffer();
  var quoted = false;
  for (var i = 0; i < line.length; i++) {
    final ch = line[i];
    if (ch == '"') {
      if (quoted && i + 1 < line.length && line[i + 1] == '"') {
        current.write('"');
        i++;
      } else {
        quoted = !quoted;
      }
    } else if (ch == ',' && !quoted) {
      out.add(current.toString());
      current.clear();
    } else {
      current.write(ch);
    }
  }
  out.add(current.toString());
  return out;
}

List<String> _settingsRow(String id) {
  final line = File('../../docs/spec-data/settings.csv')
      .readAsLinesSync()
      .firstWhere((line) => line.startsWith('$id,'));
  return _csvRow(line);
}

void main() {
  test('STC-01 and STC-02 metadata matches the settings catalogue rows', () {
    final stc01 = _settingsRow('STC-01');
    expect(stc01[0], SgAppLockSetting.id);
    expect(stc01[1], SgAppLockSetting.groupLetter);
    expect(stc01[2], 'Security');
    expect(stc01[3], SgAppLockSetting.settingText);
    expect(stc01[4], SgAppLockSetting.optionsText);
    expect(stc01[5], SgAppLockSetting.defaultValueText);
    expect(stc01[6], SgAppLockSetting.scope);
    expect(stc01[7], SgAppLockSetting.featureId);
    expect(
      SgAppLockSetting.options.map((mode) => mode.wireValue).toList(),
      <String>['off', 'pin', 'biometrics'],
    );

    final stc02 = _settingsRow('STC-02');
    expect(stc02[0], SgLockAfterSetting.id);
    expect(stc02[1], SgLockAfterSetting.groupLetter);
    expect(stc02[3], SgLockAfterSetting.settingText);
    expect(stc02[4], SgLockAfterSetting.optionsText);
    expect(stc02[5], SgLockAfterSetting.defaultValueText);
    expect(stc02[6], SgLockAfterSetting.scope);
    expect(stc02[7], SgLockAfterSetting.featureId);
    expect(
      SgLockAfterSetting.options.map((preset) => preset.wireValue).toList(),
      <String>['immediately', '1m', '5m', '30m'],
    );
    expect(SgAppLockSetting.defaultMode, SgAppLockMode.off);
    expect(SgLockAfterSetting.defaultLockAfter, SgLockAfter.oneMinute);
  });

  test('wire parsing uses defaults and rejects unknown values', () {
    expect(SgAppLockModeWire.fromWire(null), SgAppLockMode.off);
    expect(SgAppLockModeWire.fromWire(''), SgAppLockMode.off);
    expect(SgAppLockModeWire.fromWire('pin'), SgAppLockMode.pin);
    expect(SgAppLockModeWire.fromWire('biometrics'), SgAppLockMode.biometrics);
    expect(() => SgAppLockModeWire.fromWire('voice'), throwsFormatException);
    expect(SgLockAfterWire.fromWire(null), SgLockAfter.oneMinute);
    expect(SgLockAfterWire.fromWire('immediately'), SgLockAfter.immediately);
    expect(SgLockAfterWire.fromWire('30m'), SgLockAfter.thirtyMinutes);
    expect(SgLockAfterWire.fromWire('5m').duration, const Duration(minutes: 5));
    expect(() => SgLockAfterWire.fromWire('2h'), throwsFormatException);
    expect(sgIsValidAppLockPin('482913'), isTrue);
    expect(sgIsValidAppLockPin('48291'), isFalse);
    expect(sgIsValidAppLockPin('48291a'), isFalse);
  });

  test(
    'attempt delays start at the fifth wrong PIN and cap at five minutes',
    () {
      expect(sgAppLockDelaySeconds(0), 0);
      expect(sgAppLockDelaySeconds(4), 0);
      expect(sgAppLockDelaySeconds(5), 30);
      expect(sgAppLockDelaySeconds(6), 60);
      expect(sgAppLockDelaySeconds(7), 120);
      expect(sgAppLockDelaySeconds(8), 240);
      expect(sgAppLockDelaySeconds(9), 300);
      expect(sgAppLockDelaySeconds(20), 300);
    },
  );

  test(
    'Argon2id PIN verifier runs through the Rust core and binds PIN and salt',
    () async {
      final salt = Uint8List.fromList(List<int>.generate(16, (i) => i + 1));
      final otherSalt = Uint8List.fromList(
        List<int>.generate(16, (i) => i + 2),
      );
      final pin = Uint8List.fromList(utf8.encode('482913'));
      final otherPin = Uint8List.fromList(utf8.encode('482914'));
      final first = await sgDefaultAppLockPinDeriver(
        pin,
        sgAppLockKdfBlob(salt),
      );
      final again = await sgDefaultAppLockPinDeriver(
        pin,
        sgAppLockKdfBlob(salt),
      );
      final wrongPin = await sgDefaultAppLockPinDeriver(
        otherPin,
        sgAppLockKdfBlob(salt),
      );
      final wrongSalt = await sgDefaultAppLockPinDeriver(
        pin,
        sgAppLockKdfBlob(otherSalt),
      );
      expect(first.length, 32);
      expect(again, equals(first));
      expect(wrongPin, isNot(equals(first)));
      expect(wrongSalt, isNot(equals(first)));
      expect(sgAppLockKdfBlob(salt).length, 37);
      expect(sgAppLockKdfBlob(salt).sublist(0, 5), <int>[
        0x53,
        0x47,
        0x56,
        0x4b,
        1,
      ]);
    },
  );

  test(
    'lock survives process death and wrong PINs add a persisted delay',
    () async {
      final bridge = RecordingPlatformBridge();
      var now = 1700000000000;
      final platform = FakeAppLockPlatform();
      var derivations = 0;
      Future<Uint8List> counting(Uint8List pin, Uint8List blob) {
        derivations++;
        return testAppLockPinDeriver(pin, blob);
      }

      final first = testAppLockController(
        bridge: bridge,
        platform: platform,
        clockMs: () => now,
        deriver: counting,
      );
      await first.configure(
        mode: SgAppLockMode.pin,
        lockAfter: SgLockAfter.fiveMinutes,
        pin: '482913',
      );
      expect(first.locked, isFalse);
      expect(bridge.writes[SgSettingKeys.appLockMode], 'pin');
      expect(bridge.writes[SgSettingKeys.appLockAfter], '5m');
      expect(
        bridge.writes[SgSettingKeys.appLockCredential],
        matches(RegExp(r'^v1:[0-9a-f]{32}:[0-9a-f]{64}$')),
      );
      first.dispose();

      // A new controller simulates a cold start after process death.
      final revived = testAppLockController(
        bridge: bridge,
        platform: platform,
        initialMode: SgAppLockMode.pin,
        initialLockAfter: SgLockAfter.fiveMinutes,
        clockMs: () => now,
        deriver: counting,
      );
      expect(revived.locked, isTrue);
      await revived.start();
      expect(revived.loadingCredential, isFalse);
      expect(revived.credentialError, isFalse);

      for (var attempt = 1; attempt <= 4; attempt++) {
        expect(await revived.unlockWithPin('000000'), isFalse);
        expect(revived.failedAttempts, attempt);
        expect(revived.delayRemainingSeconds(), 0);
      }
      expect(await revived.unlockWithPin('000000'), isFalse);
      expect(revived.failedAttempts, 5);
      expect(revived.delayRemainingSeconds(), 30);
      expect(
        bridge.writes[SgSettingKeys.appLockNextAttemptMs],
        '${now + 30000}',
      );

      // During the delay even the correct PIN is refused without derivation.
      final before = derivations;
      expect(await revived.unlockWithPin('482913'), isFalse);
      expect(derivations, before);
      expect(revived.locked, isTrue);

      now += 30000;
      expect(revived.delayRemainingSeconds(), 0);
      expect(await revived.unlockWithPin('482913'), isTrue);
      expect(revived.locked, isFalse);
      expect(revived.failedAttempts, 0);
      expect(revived.nextAttemptAtMs, 0);
      expect(bridge.writes[SgSettingKeys.appLockFailedAttempts], '0');
      revived.dispose();
    },
  );

  test('biometrics needs availability and keeps PIN fallback', () async {
    final bridge = RecordingPlatformBridge();
    final platform = FakeAppLockPlatform()..available = false;
    var now = 1000;
    final controller = testAppLockController(
      bridge: bridge,
      platform: platform,
      clockMs: () => now,
    );
    await expectLater(
      controller.configure(
        mode: SgAppLockMode.biometrics,
        lockAfter: SgLockAfter.oneMinute,
        pin: '482913',
      ),
      throwsA(
        isA<SgAppLockException>().having(
          (error) => error.kind,
          'kind',
          SgAppLockErrorKind.biometricUnavailable,
        ),
      ),
    );
    await expectLater(
      controller.configure(
        mode: SgAppLockMode.pin,
        lockAfter: SgLockAfter.oneMinute,
        pin: '12345',
      ),
      throwsA(
        isA<SgAppLockException>().having(
          (error) => error.kind,
          'kind',
          SgAppLockErrorKind.invalidPin,
        ),
      ),
    );
    final failing = testAppLockController(
      bridge: RecordingPlatformBridge(failWrites: true),
      platform: platform,
    );
    await expectLater(
      failing.configure(
        mode: SgAppLockMode.pin,
        lockAfter: SgLockAfter.oneMinute,
        pin: '482913',
      ),
      throwsA(
        isA<SgAppLockException>().having(
          (error) => error.kind,
          'kind',
          SgAppLockErrorKind.storage,
        ),
      ),
    );

    platform.available = true;
    await controller.configure(
      mode: SgAppLockMode.biometrics,
      lockAfter: SgLockAfter.oneMinute,
      pin: '482913',
    );
    expect(controller.mode, SgAppLockMode.biometrics);
    final revived = testAppLockController(
      bridge: bridge,
      platform: platform,
      initialMode: SgAppLockMode.biometrics,
      clockMs: () => now,
    );
    await revived.start();
    expect(revived.locked, isTrue);
    platform.authenticateResult = false;
    expect(
      await revived.unlockWithBiometric(
        reason: 'Unlock Sargoshi',
        fallbackLabel: 'Use PIN',
      ),
      isFalse,
    );
    expect(revived.locked, isTrue);
    expect(await revived.unlockWithPin('482913'), isTrue);
    expect(revived.locked, isFalse);
    platform.authenticateResult = true;
    revived.lockNow();
    expect(
      await revived.unlockWithBiometric(
        reason: 'Unlock Sargoshi',
        fallbackLabel: 'Use PIN',
      ),
      isTrue,
    );
    expect(platform.lastReason, 'Unlock Sargoshi');
    expect(platform.lastFallbackLabel, 'Use PIN');
  });

  test(
    'lock-after presets lock on lifecycle and settings hydrate the gate',
    () async {
      var now = 5000000;
      final bridge = RecordingPlatformBridge();
      await prepareAppLock(
        bridge,
        mode: SgAppLockMode.pin,
        lockAfter: SgLockAfter.immediately,
      );
      final immediate = testAppLockController(
        bridge: bridge,
        platform: FakeAppLockPlatform(),
        initialMode: SgAppLockMode.pin,
        initialLockAfter: SgLockAfter.immediately,
        clockMs: () => now,
      );
      await immediate.start();
      expect(await immediate.unlockWithPin('482913'), isTrue);
      immediate.handleLifecycle(AppLifecycleState.paused);
      expect(immediate.locked, isTrue);

      final minuteBridge = RecordingPlatformBridge();
      await prepareAppLock(
        minuteBridge,
        mode: SgAppLockMode.pin,
        lockAfter: SgLockAfter.oneMinute,
      );
      final minute = testAppLockController(
        bridge: minuteBridge,
        platform: FakeAppLockPlatform(),
        initialMode: SgAppLockMode.pin,
        initialLockAfter: SgLockAfter.oneMinute,
        clockMs: () => now,
      );
      await minute.start();
      expect(await minute.unlockWithPin('482913'), isTrue);
      minute.handleLifecycle(AppLifecycleState.paused);
      now += 59000;
      minute.handleLifecycle(AppLifecycleState.resumed);
      expect(minute.locked, isFalse);
      minute.handleLifecycle(AppLifecycleState.paused);
      now += 60000;
      minute.handleLifecycle(AppLifecycleState.resumed);
      expect(minute.locked, isTrue);

      final late = testAppLockController(
        bridge: minuteBridge,
        platform: FakeAppLockPlatform(),
        initialMode: SgAppLockMode.off,
        clockMs: () => now,
      );
      expect(late.locked, isFalse);
      late.syncSettings(
        mode: SgAppLockMode.pin,
        lockAfter: SgLockAfter.oneMinute,
      );
      expect(late.locked, isTrue);
      await late.ready;
      expect(await late.unlockWithPin('482913'), isTrue);
      late.syncSettings(
        mode: SgAppLockMode.off,
        lockAfter: SgLockAfter.oneMinute,
      );
      expect(late.locked, isFalse);
    },
  );

  test(
    'STC-03 metadata, reminder and local store match the specification',
    () async {
      final stc03 = _settingsRow('STC-03');
      expect(stc03[0], SgRegistrationLockSetting.id);
      expect(stc03[1], SgRegistrationLockSetting.groupLetter);
      expect(stc03[3], SgRegistrationLockSetting.settingText);
      expect(stc03[4], SgRegistrationLockSetting.optionsText);
      expect(stc03[5], SgRegistrationLockSetting.defaultValueText);
      expect(stc03[6], SgRegistrationLockSetting.scope);
      expect(stc03[7], SgRegistrationLockSetting.featureId);

      expect(sgIsValidRegistrationLockPin('482913'), isTrue);
      expect(sgIsValidRegistrationLockPin('4829'), isFalse);
      const day = 24 * 60 * 60 * 1000;
      const now = 100 * day;
      expect(
        sgRegistrationLockReminderDue(
          enabled: false,
          lastConfirmedAtMs: null,
          nowMs: now,
        ),
        isFalse,
      );
      expect(
        sgRegistrationLockReminderDue(
          enabled: true,
          lastConfirmedAtMs: null,
          nowMs: now,
        ),
        isTrue,
      );
      expect(
        sgRegistrationLockReminderDue(
          enabled: true,
          lastConfirmedAtMs: now - 13 * day,
          nowMs: now,
        ),
        isFalse,
      );
      expect(
        sgRegistrationLockReminderDue(
          enabled: true,
          lastConfirmedAtMs: now - 14 * day,
          nowMs: now,
        ),
        isTrue,
      );

      final bridge = RecordingPlatformBridge();
      final store = BridgeSgRegistrationLockStore(bridge);
      expect((await store.load()).enabled, isFalse);
      await store.save(
        const SgRegistrationLockState(enabled: true, lastConfirmedAtMs: 777),
      );
      final loaded = await store.load();
      expect(loaded.enabled, isTrue);
      expect(loaded.lastConfirmedAtMs, 777);
      expect(bridge.writes[SgSettingKeys.regLockEnabled], 'true');
      expect(bridge.writes[SgSettingKeys.regLockLastConfirmedMs], '777');
      await store.save(const SgRegistrationLockState.off());
      expect((await store.load()).enabled, isFalse);
      expect((await store.load()).lastConfirmedAtMs, isNull);
    },
  );

  test(
    'registration lock client calls the real gateway paths and maps errors',
    () async {
      final methods = <String>[];
      final paths = <String>[];
      final auths = <String?>[];
      final bodies = <String>[];
      var page = 'normal';
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(server.close);
      unawaited(
        server.forEach((request) async {
          methods.add(request.method);
          paths.add(request.uri.path);
          auths.add(request.headers.value(HttpHeaders.authorizationHeader));
          final body = await utf8.decoder.bind(request).join();
          bodies.add(body);
          final response = request.response;
          if (page == 'normal' && request.method == 'GET') {
            response.statusCode = HttpStatus.ok;
            response.write(jsonEncode(<String, bool>{'enabled': true}));
          } else if (page == 'normal') {
            response.statusCode = HttpStatus.noContent;
          } else if (page == 'rate_limited') {
            response.statusCode = HttpStatus.tooManyRequests;
            response.headers.set(HttpHeaders.retryAfterHeader, '60');
            response.write(
              jsonEncode(<String, String>{'error': 'rate_limited'}),
            );
          } else if (page == 'weak') {
            response.statusCode = HttpStatus.badRequest;
            response.write(
              jsonEncode(<String, String>{'error': 'weak_registration_lock'}),
            );
          } else if (page == 'current_required') {
            response.statusCode = HttpStatus.badRequest;
            response.write(
              jsonEncode(<String, String>{
                'error': 'registration_lock_current_required',
              }),
            );
          } else if (page == 'invalid_current') {
            response.statusCode = HttpStatus.badRequest;
            response.write(
              jsonEncode(<String, String>{
                'error': 'invalid_registration_lock_current',
              }),
            );
          } else {
            response.statusCode = HttpStatus.unauthorized;
            response.write(
              jsonEncode(<String, String>{'error': 'unauthorized'}),
            );
          }
          await response.close();
        }),
      );
      final api = SgGatewayRegistrationLockApi(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
      );
      addTearDown(api.close);

      expect(await api.getStatus(accessToken: 'at_token'), isTrue);
      await api.setPin(
        accessToken: 'at_token',
        pin: '482913',
        currentPin: '111111',
      );
      await api.removePin(accessToken: 'at_token', currentPin: '482913');
      expect(methods, <String>['GET', 'PUT', 'DELETE']);
      expect(paths, everyElement('/v1/accounts/registration-lock'));
      expect(auths, <String?>[
        'Bearer at_token',
        'Bearer at_token',
        'Bearer at_token',
      ]);
      expect(jsonDecode(bodies[1]), <String, Object?>{
        'secret': '482913',
        'current_secret': '111111',
      });
      expect(jsonDecode(bodies.last), <String, Object?>{
        'current_secret': '482913',
      });

      page = 'rate_limited';
      await expectLater(
        api.setPin(accessToken: 'at_token', pin: '482913'),
        throwsA(
          isA<SgRegistrationLockException>()
              .having(
                (error) => error.kind,
                'kind',
                SgRegistrationLockErrorKind.rateLimited,
              )
              .having((error) => error.retryAfterSeconds, 'retry', 60),
        ),
      );
      page = 'weak';
      await expectLater(
        api.setPin(accessToken: 'at_token', pin: '123456'),
        throwsA(
          isA<SgRegistrationLockException>().having(
            (error) => error.kind,
            'kind',
            SgRegistrationLockErrorKind.invalidPin,
          ),
        ),
      );
      page = 'current_required';
      await expectLater(
        api.setPin(accessToken: 'at_token', pin: '482913'),
        throwsA(
          isA<SgRegistrationLockException>().having(
            (error) => error.kind,
            'kind',
            SgRegistrationLockErrorKind.currentPinRequired,
          ),
        ),
      );
      page = 'invalid_current';
      await expectLater(
        api.removePin(accessToken: 'at_token', currentPin: '000000'),
        throwsA(
          isA<SgRegistrationLockException>().having(
            (error) => error.kind,
            'kind',
            SgRegistrationLockErrorKind.invalidCurrentPin,
          ),
        ),
      );
      page = 'unauthorized';
      await expectLater(
        api.removePin(accessToken: 'at_bad', currentPin: '482913'),
        throwsA(
          isA<SgRegistrationLockException>().having(
            (error) => error.kind,
            'kind',
            SgRegistrationLockErrorKind.permissionDenied,
          ),
        ),
      );
      await server.close(force: true);
      await expectLater(
        api.setPin(accessToken: 'at_token', pin: '482913'),
        throwsA(
          isA<SgRegistrationLockException>().having(
            (error) => error.kind,
            'kind',
            SgRegistrationLockErrorKind.offline,
          ),
        ),
      );
    },
  );
}
