// @summary Golden tests for P06-S08 screens SCR-001, SCR-006, SCR-021, SCR-022 and SCR-023 in dusk and amoled themes.
// SG:SCR-001 SG:SCR-006 SG:SCR-021 SG:SCR-022 SG:SCR-023
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/features/account/application/sg_account_lifecycle_providers.dart';
import 'package:sargoshi/features/account/presentation/data_request_screen.dart';
import 'package:sargoshi/features/account/presentation/delete_account_screen.dart';
import 'package:sargoshi/features/account/presentation/inactive_screen.dart';
import 'package:sargoshi/features/account/presentation/secure_setup_screen.dart';
import 'package:sargoshi/features/account/presentation/welcome_screen.dart';
import 'package:sargoshi/features/security/application/sg_account_security_providers.dart';

import '../support/sg_account_lifecycle_test_support.dart';
import '../support/sg_account_security_test_support.dart';
import '../support/sg_profile_test_support.dart';

List<Override> _overrides(FakeAccountLifecycleApi api) => <Override>[
  ...sgSecurityOverrides(
    account: testIdentity(username: 'ali_123', displayName: 'Ali Raza'),
  ),
  sgAccountLifecycleApiProvider.overrideWithValue(api),
  sgRecoveryKeyVaultProvider.overrideWithValue(
    FakeRecoveryVault('alpha beta gamma delta echo foxtrot'),
  ),
];

void main() {
  for (final themeId in <String>['dusk', 'amoled']) {
    testWidgets('SCR-001 welcome golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: const SgWelcomeScreen(),
          themeId: themeId,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await expectLater(
        find.byKey(const Key('sg-welcome-scaffold')),
        matchesGoldenFile('goldens/account_welcome_$themeId.png'),
      );
    });

    testWidgets('SCR-006 secure setup golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: const SgSecureSetupScreen(),
          themeId: themeId,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await expectLater(
        find.byKey(const Key('sg-setup-scaffold')),
        matchesGoldenFile('goldens/account_setup_$themeId.png'),
      );
    });

    testWidgets('SCR-022 data request golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: const SgDataRequestScreen(),
          themeId: themeId,
          overrides: _overrides(FakeAccountLifecycleApi()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await expectLater(
        find.byKey(const Key('sg-data-request-scaffold')),
        matchesGoldenFile('goldens/account_data_request_$themeId.png'),
      );
    });

    testWidgets('SCR-023 delete account golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: const SgDeleteAccountScreen(),
          themeId: themeId,
          overrides: _overrides(FakeAccountLifecycleApi()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await expectLater(
        find.byKey(const Key('sg-delete-scaffold')),
        matchesGoldenFile('goldens/account_delete_$themeId.png'),
      );
    });

    testWidgets('SCR-021 inactive account golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: const SgInactiveAccountScreen(),
          themeId: themeId,
          overrides: _overrides(FakeAccountLifecycleApi()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await expectLater(
        find.byKey(const Key('sg-inactive-scaffold')),
        matchesGoldenFile('goldens/account_inactive_$themeId.png'),
      );
    });
  }
}
