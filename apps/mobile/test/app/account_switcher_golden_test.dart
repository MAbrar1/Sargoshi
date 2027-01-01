// @summary Golden tests for P06-S07 account switcher (SCR-019) and wiped notice sheet (ALR-20) in dusk and amoled themes.
// SG:SCR-019 SG:ACC-08 SG:ALR-20 SG:ACC-16
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_identity_store.dart';
import 'package:sargoshi/features/profile/presentation/account_switcher_sheet.dart';
import 'package:sargoshi/features/security/presentation/wiped_notice_sheet.dart';

import '../support/sg_account_security_test_support.dart';

SgLocalIdentity _account({
  required String accountId,
  required String username,
  required String displayName,
  required String colorRing,
  String lockMode = 'off',
}) => SgLocalIdentity(
  username: username,
  displayName: displayName,
  accountId: accountId,
  deviceId: 'dev-$accountId',
  accessToken: 'at-$accountId',
  refreshToken: 'rf-$accountId',
  colorRing: colorRing,
  lockMode: lockMode,
);

void main() {
  for (final themeId in <String>['dusk', 'amoled']) {
    testWidgets('SCR-019 account switcher golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final accounts = <SgLocalIdentity>[
        _account(
          accountId: 'acct-1',
          username: 'ali_123',
          displayName: 'Ali Raza',
          colorRing: 'dawn',
        ),
        _account(
          accountId: 'acct-2',
          username: 'sara_k',
          displayName: 'Sara Khan',
          colorRing: 'ember',
          lockMode: 'pin',
        ),
      ];
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: Scaffold(
            body: SgAccountSwitcherSheet(
              accounts: accounts,
              activeAccountId: 'acct-1',
              onSelect: (_) {},
              onAdd: () {},
            ),
          ),
          themeId: themeId,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await expectLater(
        find.byType(SgAccountSwitcherSheet),
        matchesGoldenFile('goldens/account_switcher_$themeId.png'),
      );
    });

    testWidgets('ALR-20 wiped notice golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: const Scaffold(body: SgWipedNoticeSheet()),
          themeId: themeId,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await expectLater(
        find.byType(SgWipedNoticeSheet),
        matchesGoldenFile('goldens/wiped_notice_$themeId.png'),
      );
    });
  }
}
