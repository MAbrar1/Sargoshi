// @summary Golden tests for P06-S08 new screens: welcome, secure setup, inactive account, request my data and delete account in dusk and amoled themes.
// SG:SCR-001 SG:SCR-006 SG:SCR-021 SG:SCR-022 SG:SCR-023
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/features/lifecycle/presentation/data_request_screen.dart';
import 'package:sargoshi/features/lifecycle/presentation/delete_account_screen.dart';
import 'package:sargoshi/features/lifecycle/presentation/inactive_account_screen.dart';
import 'package:sargoshi/features/lifecycle/presentation/secure_setup_screen.dart';
import 'package:sargoshi/features/lifecycle/presentation/welcome_screen.dart';

import '../support/sg_account_security_test_support.dart';
import '../support/sg_lifecycle_test_support.dart';

List<Override> _accountOverrides() => <Override>[
  ...sgSecurityOverrides(account: testLifecycleAccount()),
];

void main() {
  for (final themeId in <String>['dusk', 'amoled']) {
    testWidgets('SCR-001 welcome golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        sgSecurityTestApp(home: const SgWelcomeScreen(), themeId: themeId),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgWelcomeScreen),
        matchesGoldenFile('goldens/p06s08_welcome_$themeId.png'),
      );
    });

    testWidgets('SCR-006 secure setup golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        sgSecurityTestApp(home: const SgSecureSetupScreen(), themeId: themeId),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgSecureSetupScreen),
        matchesGoldenFile('goldens/p06s08_setup_$themeId.png'),
      );
    });

    testWidgets('SCR-021 inactive account golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final service = testLifecycleService(FakeAccountLifecycleApi());
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: const SgInactiveAccountScreen(),
          themeId: themeId,
          overrides: <Override>[
            ...sgLifecycleOverrides(service: service),
            ..._accountOverrides(),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgInactiveAccountScreen),
        matchesGoldenFile('goldens/p06s08_inactive_$themeId.png'),
      );
    });

    testWidgets('SCR-022 data request golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final service = testLifecycleService(FakeAccountLifecycleApi());
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: const SgDataRequestScreen(),
          themeId: themeId,
          overrides: <Override>[
            ...sgLifecycleOverrides(service: service),
            ...sgSecurityOverrides(
              account: testLifecycleAccount(),
              vault: FakeRecoveryKeyVault(phrase: 'abandon abandon about'),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgDataRequestScreen),
        matchesGoldenFile('goldens/p06s08_data_request_$themeId.png'),
      );
    });

    testWidgets('SCR-023 delete account golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final service = testLifecycleService(FakeAccountLifecycleApi());
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: const SgDeleteAccountScreen(),
          themeId: themeId,
          overrides: <Override>[
            ...sgLifecycleOverrides(service: service),
            ..._accountOverrides(),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgDeleteAccountScreen),
        matchesGoldenFile('goldens/p06s08_delete_$themeId.png'),
      );
    });
  }
}
