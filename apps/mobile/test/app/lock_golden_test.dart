// @summary Golden tests for the app lock setup, the app lock gate and the registration lock screen in the Dusk and AMOLED themes at phone size.
// SG:SCR-007 — app lock setup and gate goldens.
// SG:SCR-017 — registration lock screen goldens.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_app_lock.dart';
import 'package:sargoshi/data/sg_registration_lock.dart';
import 'package:sargoshi/features/lock/presentation/lock_screen.dart';
import 'package:sargoshi/features/security/presentation/registration_lock_screen.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_profile_test_support.dart';
import '../support/sg_test_support.dart';

const int _fixedNow = 1700000000000;
int _now() => _fixedNow;

Future<void> _pumpGolden(
  WidgetTester tester, {
  required Widget home,
  required String themeId,
  List<dynamic> overrides = const <dynamic>[],
}) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    sgLockTestApp(
      home: home,
      themeId: themeId,
      overrides: overrides.cast(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final themeId in <String>['dusk', 'amoled']) {
    testWidgets('SCR-007 app lock setup golden in $themeId', (tester) async {
      final controller = testAppLockController(
        bridge: RecordingPlatformBridge(),
        platform: FakeAppLockPlatform(),
      );
      await _pumpGolden(
        tester,
        themeId: themeId,
        home: SgLockScreen(controller: controller, setup: true),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/lock_setup_scr007_$themeId.png'),
      );
    });

    testWidgets('SCR-007 app lock gate golden in $themeId', (tester) async {
      final bridge = RecordingPlatformBridge();
      await prepareAppLock(bridge, mode: SgAppLockMode.pin);
      final controller = testAppLockController(
        bridge: bridge,
        platform: FakeAppLockPlatform(),
        initialMode: SgAppLockMode.pin,
      );
      await controller.start();
      await _pumpGolden(
        tester,
        themeId: themeId,
        home: SgLockScreen(controller: controller),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/lock_gate_scr007_$themeId.png'),
      );
    });

    testWidgets('SCR-017 registration lock golden in $themeId', (tester) async {
      final api = FakeRegistrationLockApi();
      final store = FakeRegistrationLockStore(
        state: const SgRegistrationLockState(
          enabled: true,
          lastConfirmedAtMs: _fixedNow - 86400000,
        ),
      );
      await _pumpGolden(
        tester,
        themeId: themeId,
        overrides: sgReglockOverrides(
          api: api,
          store: store,
          accountLoader: () async => testIdentity(),
        ),
        home: const SgRegistrationLockScreen(nowMs: _now),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/reglock_scr017_$themeId.png'),
      );
    });
  }
}
