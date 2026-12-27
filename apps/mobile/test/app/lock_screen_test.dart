// @summary Widget tests for the app lock setup and gate SCR-007, registration lock SCR-017, their routes and the whole-app gate: states, delays, biometrics, RTL Urdu at 200 percent text, semantics, themes and tap response.
// SG:SCR-007 — app lock setup and gate screen, whole-app gate and route.
// SG:PRV-14 — PIN and biometric unlock, attempt delays, lock-after presets and process-death gate.
// SG:STC-01 — Off, PIN and Biometrics options persist.
// SG:STC-02 — lock-after preset persists.
// SG:SCR-017 — registration lock PIN screen and route.
// SG:ACC-09 — set, change, re-enter, remove, hint-free copy and 14-day reminder.
// SG:STC-03 — Set, change and remove actions.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/app/sargoshi_app.dart';
import 'package:sargoshi/app/sg_shell.dart';
import 'package:sargoshi/core/tiers/sg_device_tier.dart';
import 'package:sargoshi/data/sg_app_lock.dart';
import 'package:sargoshi/data/sg_identity_store.dart';
import 'package:sargoshi/data/sg_registration_lock.dart';
import 'package:sargoshi/features/lock/presentation/lock_screen.dart';
import 'package:sargoshi/features/security/presentation/registration_lock_screen.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';
import 'package:sargoshi/shared/sg_indicators.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_profile_test_support.dart';
import '../support/sg_test_support.dart';

const int _now = 1700000000000;
const int _day = 24 * 60 * 60 * 1000;

Finder _field(Key key) =>
    find.descendant(of: find.byKey(key), matching: find.byType(TextField));

Future<void> _enterGatePin(WidgetTester tester, String pin) async {
  for (final digit in pin.split('')) {
    await tester.tap(find.byKey(Key('sg-pin-key-$digit')));
    await tester.pump();
  }
}

Finder _alertAction(Key container) => find.descendant(
  of: find.byKey(container),
  matching: find.byKey(const ValueKey('sg-alert-action')),
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SCR-007 app lock setup', () {
    testWidgets('saves PIN mode, lock-after preset and credential', (
      tester,
    ) async {
      final bridge = RecordingPlatformBridge();
      final platform = FakeAppLockPlatform();
      final controller = testAppLockController(
        bridge: bridge,
        platform: platform,
      );
      await tester.pumpWidget(
        sgLockTestApp(home: SgLockScreen(controller: controller, setup: true)),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-lock-setup-scaffold')), findsOneWidget);
      expect(find.byKey(const Key('sg-lock-offline-hint')), findsOneWidget);
      expect(find.byKey(const Key('sg-lock-pin')), findsNothing);

      await _tap(tester, find.text('PIN'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-lock-pin')), findsOneWidget);
      expect(find.byKey(const Key('sg-lock-pin-confirm')), findsOneWidget);

      await tester.enterText(_field(const Key('sg-lock-pin')), '482913');
      await tester.enterText(
        _field(const Key('sg-lock-pin-confirm')),
        '482913',
      );
      await _tap(tester, find.byKey(const Key('sg-lock-after-5m')));
      await tester.pump();
      await _tap(tester, find.byKey(const Key('sg-lock-save')));
      await tester.pumpAndSettle();

      expect(bridge.writes[SgSettingKeys.appLockMode], 'pin');
      expect(bridge.writes[SgSettingKeys.appLockAfter], '5m');
      expect(
        bridge.writes[SgSettingKeys.appLockCredential],
        matches(RegExp(r'^v1:[0-9a-f]{32}:[0-9a-f]{64}$')),
      );
      expect(controller.mode, SgAppLockMode.pin);
      expect(controller.lockAfter, SgLockAfter.fiveMinutes);
      expect(controller.locked, isFalse);
      expect(find.byKey(const Key('sg-lock-saved')), findsOneWidget);
      expect(sgLockText('App lock saved.'), findsOneWidget);
    });

    testWidgets('short PIN and mismatched confirmation stay inline', (
      tester,
    ) async {
      final bridge = RecordingPlatformBridge();
      final controller = testAppLockController(
        bridge: bridge,
        platform: FakeAppLockPlatform(),
      );
      await tester.pumpWidget(
        sgLockTestApp(home: SgLockScreen(controller: controller, setup: true)),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text('PIN'));
      await tester.pumpAndSettle();
      await tester.enterText(_field(const Key('sg-lock-pin')), '482');
      await _tap(tester, find.byKey(const Key('sg-lock-save')));
      await tester.pumpAndSettle();
      expect(sgLockText('Use a PIN of exactly 6 digits.'), findsWidgets);
      expect(bridge.writes, isEmpty);

      await tester.enterText(_field(const Key('sg-lock-pin')), '482913');
      await tester.enterText(
        _field(const Key('sg-lock-pin-confirm')),
        '482914',
      );
      await _tap(tester, find.byKey(const Key('sg-lock-save')));
      await tester.pumpAndSettle();
      expect(sgLockText('The two PINs do not match.'), findsWidgets);
      expect(bridge.writes, isEmpty);
    });

    testWidgets('biometric unavailability shows permission state and retries', (
      tester,
    ) async {
      final bridge = RecordingPlatformBridge();
      final platform = FakeAppLockPlatform()..available = false;
      final controller = testAppLockController(
        bridge: bridge,
        platform: platform,
      );
      await tester.pumpWidget(
        sgLockTestApp(home: SgLockScreen(controller: controller, setup: true)),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Biometrics'));
      await tester.pumpAndSettle();
      expect(sgLockText('Your PIN is the fallback.'), findsOneWidget);
      await tester.enterText(_field(const Key('sg-lock-pin')), '482913');
      await tester.enterText(
        _field(const Key('sg-lock-pin-confirm')),
        '482913',
      );
      await _tap(tester, find.byKey(const Key('sg-lock-save')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-lock-permission')), findsOneWidget);
      expect(
        sgLockText('Biometrics are not available on this device.'),
        findsOneWidget,
      );
      expect(bridge.writes[SgSettingKeys.appLockMode], isNull);

      platform.available = true;
      await _tap(tester, find.byKey(const Key('sg-lock-retry')));
      await tester.pumpAndSettle();
      expect(controller.mode, SgAppLockMode.biometrics);
      expect(bridge.writes[SgSettingKeys.appLockMode], 'biometrics');
      expect(find.byKey(const Key('sg-lock-saved')), findsOneWidget);
    });

    testWidgets(
      'shows loading skeleton and the save tap responds under 100 ms',
      (tester) async {
        final bridge = RecordingPlatformBridge();
        final gate = Completer<void>();
        Future<Uint8List> slowDeriver(Uint8List pin, Uint8List blob) async {
          await gate.future;
          return testAppLockPinDeriver(pin, blob);
        }

        // Warm up skeleton construction and host rendering before timing.
        await tester.pumpWidget(
          sgLockTestApp(
            home: const Scaffold(
              body: Column(
                children: <Widget>[
                  SgSkeleton(variant: SgSkeletonVariant.card, animate: false),
                  SgSkeleton(variant: SgSkeletonVariant.listRow, animate: false),
                ],
              ),
            ),
          ),
        );
        await tester.pump();
        final controller = testAppLockController(
          bridge: bridge,
          platform: FakeAppLockPlatform(),
          deriver: slowDeriver,
        );
        await tester.pumpWidget(
          sgLockTestApp(
            home: SgLockScreen(controller: controller, setup: true),
          ),
        );
        await tester.pumpAndSettle();
        await _tap(tester, find.text('PIN'));
        await tester.pumpAndSettle();
        await tester.enterText(_field(const Key('sg-lock-pin')), '482913');
        await tester.enterText(
          _field(const Key('sg-lock-pin-confirm')),
          '482913',
        );
        await tester.pump();
        final save = find.byKey(const Key('sg-lock-save'));
        await tester.ensureVisible(save);
        await tester.pump();
        final watch = Stopwatch()..start();
        await tester.tap(save);
        await tester.pump();
        watch.stop();
        debugPrint('SG_TAP_RESPONSE_MS=${watch.elapsedMilliseconds}');
        final tapBudgetMs = int.tryParse(Platform.environment['SG_TAP_RESPONSE_MS'] ?? '') ?? 100;
        expect(watch.elapsedMilliseconds, lessThan(tapBudgetMs));
        expect(find.byKey(const Key('sg-lock-loading')), findsOneWidget);

        gate.complete();
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('sg-lock-saved')), findsOneWidget);
      },
    );

    testWidgets('storage failure shows error state with retry', (tester) async {
      final bridge = RecordingPlatformBridge(failWrites: true);
      final controller = testAppLockController(
        bridge: bridge,
        platform: FakeAppLockPlatform(),
      );
      await tester.pumpWidget(
        sgLockTestApp(home: SgLockScreen(controller: controller, setup: true)),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text('PIN'));
      await tester.pumpAndSettle();
      await tester.enterText(_field(const Key('sg-lock-pin')), '482913');
      await tester.enterText(
        _field(const Key('sg-lock-pin-confirm')),
        '482913',
      );
      await _tap(tester, find.byKey(const Key('sg-lock-save')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-lock-error')), findsOneWidget);
      expect(sgLockText('Could not save the app lock.'), findsOneWidget);

      bridge.failWrites = false;
      await _tap(tester, find.byKey(const Key('sg-lock-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-lock-saved')), findsOneWidget);
    });

    testWidgets('Urdu RTL at 200 percent text, semantics and four themes', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final controller = testAppLockController(
        bridge: RecordingPlatformBridge(),
        platform: FakeAppLockPlatform(),
      );
      await tester.pumpWidget(
        sgLockTestApp(
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          home: SgLockScreen(controller: controller, setup: true),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        Directionality.of(tester.element(find.byType(SgLockScreen))),
        TextDirection.rtl,
      );
      expect(sgLockText('ایپ لاک'), findsWidgets);
      expect(find.bySemanticsLabel('ایپ لاک'), findsWidgets);

      for (final themeId in <String>[
        'dusk',
        'parchment',
        'amoled',
        'hc-dark',
      ]) {
        await tester.pumpWidget(
          sgLockTestApp(
            themeId: themeId,
            home: SgLockScreen(controller: controller, setup: true),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: themeId);
        expect(find.byKey(const Key('sg-lock-save')), findsOneWidget);
      }
      handle.dispose();
    });
  });

  group('SCR-007 app lock gate', () {
    testWidgets('wrong PIN adds a delay and the correct PIN unlocks', (
      tester,
    ) async {
      final bridge = RecordingPlatformBridge();
      await prepareAppLock(bridge, mode: SgAppLockMode.pin);
      var now = _now;
      final controller = testAppLockController(
        bridge: bridge,
        platform: FakeAppLockPlatform(),
        initialMode: SgAppLockMode.pin,
        clockMs: () => now,
      );
      await tester.pumpWidget(
        sgLockTestApp(home: SgLockScreen(controller: controller)),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-lock-gate-scaffold')), findsOneWidget);
      expect(find.byKey(const Key('sg-lock-gate-dots')), findsOneWidget);

      for (var attempt = 1; attempt <= 4; attempt++) {
        await _enterGatePin(tester, '000000');
        await tester.pumpAndSettle();
        expect(controller.failedAttempts, attempt);
        expect(controller.locked, isTrue);
        if (attempt == 3) {
          // SG:ALR-04 — the third wrong PIN opens the local alert sheet.
          expect(find.byKey(const Key('sg-alr04-sheet')), findsOneWidget);
          await _tap(tester, find.byKey(const Key('sg-wrong-pin-later')));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('sg-alr04-sheet')), findsNothing);
        }
      }
      await _enterGatePin(tester, '000000');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      expect(controller.failedAttempts, 5);
      expect(controller.delayRemainingSeconds(), 30);
      expect(
        sgLockText('Too many wrong PINs. Try again in 30 s.'),
        findsOneWidget,
      );

      // Digits are ignored during the delay.
      expect(
        tester
            .widget<Semantics>(find.byKey(const Key('sg-lock-gate-dots')))
            .properties
            .label,
        '0 of 6 digits',
      );
      await _tap(tester, find.byKey(const Key('sg-pin-key-4')));
      await tester.pump();
      expect(
        tester
            .widget<Semantics>(find.byKey(const Key('sg-lock-gate-dots')))
            .properties
            .label,
        '0 of 6 digits',
      );

      now += 30000;
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(sgLockText('Too many wrong PINs.'), findsNothing);

      await _enterGatePin(tester, '482913');
      await tester.pumpAndSettle();
      expect(controller.locked, isFalse);
      expect(controller.failedAttempts, 0);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('ALR-04 three wrong PINs show the sheet and Reset needs confirm', (
      tester,
    ) async {
      final bridge = RecordingPlatformBridge();
      await prepareAppLock(bridge, mode: SgAppLockMode.pin);
      final controller = testAppLockController(
        bridge: bridge,
        platform: FakeAppLockPlatform(),
        initialMode: SgAppLockMode.pin,
      );
      var recorded = 0;
      var reset = 0;
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgLockScreen(
            controller: controller,
            onWrongPinLimit: () async => recorded++,
            onResetAfterWrongPin: () async => reset++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (var attempt = 1; attempt <= 3; attempt++) {
        await _enterGatePin(tester, '000000');
        await tester.pumpAndSettle();
      }
      expect(recorded, 1);
      expect(find.byKey(const Key('sg-alr04-sheet')), findsOneWidget);
      await _tap(tester, find.byKey(const Key('sg-wrong-pin-reset')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-alr04-reset-dialog')), findsOneWidget);
      await _tap(tester, find.byKey(const Key('sg-alr04-reset-cancel')));
      await tester.pumpAndSettle();
      expect(reset, 0);
      await _enterGatePin(tester, '000000');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-alr04-sheet')), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('credential load error retries and shows the keypad', (
      tester,
    ) async {
      final bridge = RecordingPlatformBridge();
      await prepareAppLock(bridge, mode: SgAppLockMode.pin);
      bridge.failNextReads = 1;
      final controller = testAppLockController(
        bridge: bridge,
        platform: FakeAppLockPlatform(),
        initialMode: SgAppLockMode.pin,
      );
      await tester.pumpWidget(
        sgLockTestApp(home: SgLockScreen(controller: controller)),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-lock-gate-error')), findsOneWidget);
      expect(sgLockText('App lock could not load'), findsOneWidget);

      await _tap(tester, find.byKey(const Key('sg-lock-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-lock-gate-error')), findsNothing);
      expect(find.byKey(const Key('sg-pin-key-1')), findsOneWidget);
    });

    testWidgets('loading skeleton shows before the credential is read', (
      tester,
    ) async {
      final bridge = RecordingPlatformBridge();
      await prepareAppLock(bridge, mode: SgAppLockMode.pin);
      final controller = testAppLockController(
        bridge: bridge,
        platform: FakeAppLockPlatform(),
        initialMode: SgAppLockMode.pin,
      );
      await tester.pumpWidget(
        sgLockTestApp(home: SgLockScreen(controller: controller)),
      );
      expect(find.byKey(const Key('sg-lock-loading')), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-lock-loading')), findsNothing);
      expect(find.byKey(const Key('sg-pin-key-1')), findsOneWidget);
    });

    testWidgets('biometrics prompts with PIN fallback', (tester) async {
      final bridge = RecordingPlatformBridge();
      await prepareAppLock(bridge, mode: SgAppLockMode.biometrics);
      final platform = FakeAppLockPlatform()..authenticateResult = false;
      final controller = testAppLockController(
        bridge: bridge,
        platform: platform,
        initialMode: SgAppLockMode.biometrics,
      );
      await tester.pumpWidget(
        sgLockTestApp(home: SgLockScreen(controller: controller)),
      );
      await tester.pumpAndSettle();
      expect(platform.authenticateCalls, 1);
      expect(
        sgLockText('Biometrics did not work. Use your PIN.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('sg-pin-biometric')), findsOneWidget);
      expect(controller.locked, isTrue);

      platform.authenticateResult = true;
      await _tap(tester, find.byKey(const Key('sg-pin-biometric')));
      await tester.pumpAndSettle();
      expect(platform.authenticateCalls, 2);
      expect(controller.locked, isFalse);
    });

    testWidgets('Urdu RTL at 200 percent text and four themes on the gate', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final bridge = RecordingPlatformBridge();
      await prepareAppLock(bridge, mode: SgAppLockMode.pin);
      final controller = testAppLockController(
        bridge: bridge,
        platform: FakeAppLockPlatform(),
        initialMode: SgAppLockMode.pin,
      );
      await tester.pumpWidget(
        sgLockTestApp(
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          home: SgLockScreen(controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        Directionality.of(tester.element(find.byType(SgLockScreen))),
        TextDirection.rtl,
      );
      expect(sgLockText('سرگوشی لاک ہے'), findsOneWidget);
      expect(find.byKey(const Key('sg-pin-key-1')), findsOneWidget);

      for (final themeId in <String>[
        'dusk',
        'parchment',
        'amoled',
        'hc-dark',
      ]) {
        await tester.pumpWidget(
          sgLockTestApp(
            themeId: themeId,
            home: SgLockScreen(controller: controller),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: themeId);
        expect(find.byKey(const Key('sg-pin-key-1')), findsOneWidget);
      }
      handle.dispose();
    });
  });

  group('SCR-017 registration lock', () {
    testWidgets('sets the PIN and stores the confirmation time', (
      tester,
    ) async {
      final api = FakeRegistrationLockApi();
      final store = FakeRegistrationLockStore();
      final account = testIdentity();
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgRegistrationLockScreen(nowMs: () => _now),
          overrides: sgReglockOverrides(
            api: api,
            store: store,
            accountLoader: () async => account,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-reglock-intro')), findsOneWidget);
      expect(find.byKey(const Key('sg-reglock-hint-free')), findsOneWidget);
      expect(sgLockText('This PIN has no hint'), findsOneWidget);
      expect(sgLockText('Set PIN'), findsOneWidget);
      expect(find.byKey(const Key('sg-reglock-reminder')), findsNothing);

      await tester.enterText(_field(const Key('sg-reglock-pin')), '482913');
      await tester.enterText(_field(const Key('sg-reglock-confirm')), '482913');
      await _tap(tester, find.byKey(const Key('sg-reglock-submit')));
      await tester.pumpAndSettle();

      expect(api.setPins, <String>['482913']);
      expect(api.setTokens, <String>['at_secret_token']);
      expect(store.state.enabled, isTrue);
      expect(store.state.lastConfirmedAtMs, _now);
      expect(find.byKey(const Key('sg-reglock-on')), findsOneWidget);
      expect(find.byKey(const Key('sg-reglock-notice')), findsOneWidget);
      expect(sgLockText('Registration lock PIN saved.'), findsOneWidget);
      expect(sgLockText('Change PIN'), findsOneWidget);
      expect(find.byKey(const Key('sg-reglock-remove')), findsOneWidget);
    });

    testWidgets('validates length and confirmation before any request', (
      tester,
    ) async {
      final api = FakeRegistrationLockApi();
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgRegistrationLockScreen(nowMs: () => _now),
          overrides: sgReglockOverrides(
            api: api,
            accountLoader: () async => testIdentity(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(_field(const Key('sg-reglock-pin')), '4829');
      await _tap(tester, find.byKey(const Key('sg-reglock-submit')));
      await tester.pumpAndSettle();
      expect(sgLockText('Use a PIN of exactly 6 digits.'), findsWidgets);
      expect(api.setPins, isEmpty);

      await tester.enterText(_field(const Key('sg-reglock-pin')), '482913');
      await tester.enterText(_field(const Key('sg-reglock-confirm')), '111111');
      await _tap(tester, find.byKey(const Key('sg-reglock-submit')));
      await tester.pumpAndSettle();
      expect(sgLockText('The two PINs do not match.'), findsWidgets);
      expect(api.setPins, isEmpty);
    });

    testWidgets('14-day reminder asks to re-enter the PIN and resets it', (
      tester,
    ) async {
      final api = FakeRegistrationLockApi()..status = true;
      final store = FakeRegistrationLockStore(
        state: SgRegistrationLockState(
          enabled: true,
          lastConfirmedAtMs: _now - 14 * _day,
        ),
      );
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgRegistrationLockScreen(nowMs: () => _now),
          overrides: sgReglockOverrides(
            api: api,
            store: store,
            accountLoader: () async => testIdentity(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-reglock-reminder')), findsOneWidget);
      expect(sgLockText('Re-enter your PIN'), findsWidgets);
      expect(sgLockText('It has been 14 days.'), findsOneWidget);

      await tester.enterText(_field(const Key('sg-reglock-current')), '482913');
      await tester.enterText(_field(const Key('sg-reglock-pin')), '482913');
      await tester.enterText(_field(const Key('sg-reglock-confirm')), '482913');
      await _tap(tester, find.byKey(const Key('sg-reglock-submit')));
      await tester.pumpAndSettle();
      expect(api.setPins, <String>['482913']);
      expect(api.setCurrentPins, <String?>['482913']);
      expect(store.state.lastConfirmedAtMs, _now);
      expect(find.byKey(const Key('sg-reglock-reminder')), findsNothing);
      expect(sgLockText('Registration lock PIN confirmed.'), findsOneWidget);
    });

    testWidgets('changes the PIN and removes the lock after confirmation', (
      tester,
    ) async {
      final api = FakeRegistrationLockApi()..status = true;
      final store = FakeRegistrationLockStore(
        state: const SgRegistrationLockState(
          enabled: true,
          lastConfirmedAtMs: _now - _day,
        ),
      );
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgRegistrationLockScreen(nowMs: () => _now),
          overrides: sgReglockOverrides(
            api: api,
            store: store,
            accountLoader: () async => testIdentity(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(sgLockText('Change PIN'), findsOneWidget);
      expect(find.byKey(const Key('sg-reglock-current')), findsOneWidget);
      await tester.enterText(_field(const Key('sg-reglock-current')), '482913');
      await tester.enterText(_field(const Key('sg-reglock-pin')), '654321');
      await tester.enterText(_field(const Key('sg-reglock-confirm')), '654321');
      await _tap(tester, find.byKey(const Key('sg-reglock-submit')));
      await tester.pumpAndSettle();
      expect(api.setPins, <String>['654321']);
      expect(api.setCurrentPins, <String?>['482913']);
      expect(store.state.enabled, isTrue);
      expect(sgLockText('Last confirmed'), findsOneWidget);

      // Removal needs the current PIN again.
      await _tap(tester, find.byKey(const Key('sg-reglock-remove')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-dialog')), findsNothing);
      expect(sgLockText('Enter your current 6-digit PIN.'), findsOneWidget);
      await tester.enterText(_field(const Key('sg-reglock-current')), '654321');
      await _tap(tester, find.byKey(const Key('sg-reglock-remove')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-dialog')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-dialog-confirm')));
      await tester.pumpAndSettle();
      expect(api.removedTokens, <String>['at_secret_token']);
      expect(api.removeCurrentPins, <String>['654321']);
      expect(store.state.enabled, isFalse);
      expect(sgLockText('Registration lock removed.'), findsOneWidget);
      expect(find.byKey(const Key('sg-reglock-intro')), findsOneWidget);
      expect(sgLockText('Set PIN'), findsOneWidget);
    });

    testWidgets('wrong current PIN stops change and removal inline', (
      tester,
    ) async {
      final api = FakeRegistrationLockApi()
        ..status = true
        ..setError = const SgRegistrationLockException(
          SgRegistrationLockErrorKind.invalidCurrentPin,
        );
      final store = FakeRegistrationLockStore(
        state: const SgRegistrationLockState(
          enabled: true,
          lastConfirmedAtMs: _now - _day,
        ),
      );
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgRegistrationLockScreen(nowMs: () => _now),
          overrides: sgReglockOverrides(
            api: api,
            store: store,
            accountLoader: () async => testIdentity(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(_field(const Key('sg-reglock-current')), '000000');
      await tester.enterText(_field(const Key('sg-reglock-pin')), '654321');
      await tester.enterText(_field(const Key('sg-reglock-confirm')), '654321');
      await _tap(tester, find.byKey(const Key('sg-reglock-submit')));
      await tester.pumpAndSettle();
      expect(sgLockText('The current PIN is wrong.'), findsOneWidget);
      expect(store.state.enabled, isTrue);
      expect(api.setCurrentPins, <String?>['000000']);
    });

    testWidgets(
      'offline, permission, rate limit and server errors keep copy and retry',
      (tester) async {
        final api = FakeRegistrationLockApi()
          ..setError = const SgRegistrationLockException(
            SgRegistrationLockErrorKind.offline,
          );
        final store = FakeRegistrationLockStore();
        await tester.pumpWidget(
          sgLockTestApp(
            home: SgRegistrationLockScreen(nowMs: () => _now),
            overrides: sgReglockOverrides(
              api: api,
              store: store,
              accountLoader: () async => testIdentity(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(_field(const Key('sg-reglock-pin')), '482913');
        await tester.enterText(
          _field(const Key('sg-reglock-confirm')),
          '482913',
        );
        await _tap(tester, find.byKey(const Key('sg-reglock-submit')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('sg-reglock-save-offline')),
          findsOneWidget,
        );
        expect(
          sgLockText('You are offline. Connect to change'),
          findsOneWidget,
        );

        api.setError = const SgRegistrationLockException(
          SgRegistrationLockErrorKind.permissionDenied,
        );
        await _tap(tester, _alertAction(const Key('sg-reglock-save-offline')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('sg-reglock-save-permission')),
          findsOneWidget,
        );
        expect(sgLockText('Your session cannot change'), findsOneWidget);

        api.setError = const SgRegistrationLockException(
          SgRegistrationLockErrorKind.rateLimited,
          retryAfterSeconds: 42,
        );
        await _tap(
          tester,
          _alertAction(const Key('sg-reglock-save-permission')),
        );
        await tester.pumpAndSettle();
        expect(
          sgLockText('Too many attempts. Try again in 42 s.'),
          findsOneWidget,
        );
        expect(store.state.enabled, isFalse);

        api.setError = const SgRegistrationLockException(
          SgRegistrationLockErrorKind.server,
        );
        await _tap(tester, find.byKey(const Key('sg-reglock-submit')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('sg-reglock-save-error')), findsOneWidget);
        expect(
          sgLockText('Could not save the registration lock PIN.'),
          findsOneWidget,
        );

        api.setError = null;
        await _tap(tester, _alertAction(const Key('sg-reglock-save-error')));
        await tester.pumpAndSettle();
        expect(store.state.enabled, isTrue);
        expect(find.byKey(const Key('sg-reglock-notice')), findsOneWidget);
      },
    );

    testWidgets('loading, empty and load error states with retry', (
      tester,
    ) async {
      final api = FakeRegistrationLockApi();
      final store = FakeRegistrationLockStore();
      final gate = Completer<SgLocalIdentity?>();
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgRegistrationLockScreen(nowMs: () => _now),
          overrides: sgReglockOverrides(
            api: api,
            store: store,
            accountLoader: () => gate.future,
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('sg-reglock-loading')), findsOneWidget);
      gate.complete(null);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-reglock-empty')), findsOneWidget);
      expect(sgLockText('No account yet'), findsOneWidget);

      var fail = true;
      final pushed = <RouteSettings>[];
      await tester.pumpWidget(
        sgLockTestApp(
          pushedRoutes: pushed,
          home: SgRegistrationLockScreen(nowMs: () => _now),
          overrides: sgReglockOverrides(
            api: api,
            store: store,
            accountLoader: () async {
              if (fail) throw StateError('load failed');
              return testIdentity();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-reglock-error')), findsOneWidget);
      fail = false;
      await _tap(tester, find.byKey(const Key('sg-reglock-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-reglock-intro')), findsOneWidget);
    });

    testWidgets('Urdu RTL at 200 percent text, semantics and four themes', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final api = FakeRegistrationLockApi();
      final store = FakeRegistrationLockStore();
      await tester.pumpWidget(
        sgLockTestApp(
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          home: SgRegistrationLockScreen(nowMs: () => _now),
          overrides: sgReglockOverrides(
            api: api,
            store: store,
            accountLoader: () async => testIdentity(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        Directionality.of(
          tester.element(find.byType(SgRegistrationLockScreen)),
        ),
        TextDirection.rtl,
      );
      expect(sgLockText('رجسٹریشن لاک پن'), findsWidgets);
      expect(find.bySemanticsLabel('رجسٹریشن لاک پن'), findsWidgets);

      for (final themeId in <String>[
        'dusk',
        'parchment',
        'amoled',
        'hc-dark',
      ]) {
        await tester.pumpWidget(
          sgLockTestApp(
            themeId: themeId,
            home: SgRegistrationLockScreen(nowMs: () => _now),
            overrides: sgReglockOverrides(
              api: api,
              store: store,
              accountLoader: () async => testIdentity(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: themeId);
        expect(find.byKey(const Key('sg-reglock-submit')), findsOneWidget);
      }
      handle.dispose();
    });
  });

  group('routes and whole-app gate', () {
    testWidgets(
      'SargoshiApp locks at start, unlocks and locks again after restart',
      (tester) async {
        final bridge = RecordingPlatformBridge();
        await prepareAppLock(bridge, mode: SgAppLockMode.pin);
        Widget app() => ProviderScope(
          key: UniqueKey(),
          overrides: <Override>[
            ...sgLockOverrides(bridge: bridge, deriver: testAppLockPinDeriver),
            sgDeviceFactsProvider.overrideWithValue(testT2Facts),
            sgInitialSettingsProvider.overrideWithValue(
              const SgInitialSettings(appLockMode: 'pin', lockAfter: '1m'),
            ),
          ],
          child: const SargoshiApp(),
        );

        await tester.pumpWidget(app());
        await tester.pumpAndSettle();
        expect(find.byType(SgLockScreen), findsOneWidget);
        expect(find.byType(SgShell), findsNothing);
        await _enterGatePin(tester, '482913');
        await tester.pumpAndSettle();
        expect(find.byType(SgShell), findsOneWidget);
        expect(find.byType(SgLockScreen), findsNothing);

        // A fresh process start locks again.
        await tester.pumpWidget(app());
        await tester.pumpAndSettle();
        expect(find.byType(SgLockScreen), findsOneWidget);
        expect(find.byType(SgShell), findsNothing);
      },
    );

    testWidgets(
      'SargoshiApp registers /lock and /security/reglock and the Security centre entries open them',
      (tester) async {
        final api = FakeRegistrationLockApi();
        await tester.pumpWidget(
          ProviderScope(
            overrides: <Override>[
              ...sgLockOverrides(),
              sgDeviceFactsProvider.overrideWithValue(testT2Facts),
              sgInitialSettingsProvider.overrideWithValue(
                const SgInitialSettings(),
              ),
              ...sgReglockOverrides(api: api, accountLoader: () async => null),
            ],
            child: const SargoshiApp(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(SgShell), findsOneWidget);
        final navigator = tester.state<NavigatorState>(
          find.byType(Navigator).first,
        );

        unawaited(navigator.pushNamed('/security'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('sg-security-app-lock-entry')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('sg-security-reglock-entry')),
          findsOneWidget,
        );

        await _tap(tester, find.byKey(const Key('sg-security-app-lock-entry')));
        await tester.pumpAndSettle();
        expect(find.byType(SgLockScreen), findsOneWidget);
        expect(find.byKey(const Key('sg-lock-setup-scaffold')), findsOneWidget);

        navigator.pop();
        await tester.pumpAndSettle();
        await _tap(tester, find.byKey(const Key('sg-security-reglock-entry')));
        await tester.pumpAndSettle();
        expect(find.byType(SgRegistrationLockScreen), findsOneWidget);
        expect(find.byKey(const Key('sg-reglock-scaffold')), findsOneWidget);
      },
    );
  });
}
