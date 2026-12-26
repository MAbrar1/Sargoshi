// @summary Golden tests for P06-S05 contacts screens in dusk and amoled themes: add friend (SCR-009), public profile preview (SCR-010) and contact link manager (SCR-016).
// SG:SCR-009 SG:SCR-010 SG:SCR-016 SG:ACC-02 SG:ACC-14 SG:GRW-03
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_contacts.dart';
import 'package:sargoshi/features/contacts/application/sg_contacts_providers.dart';
import 'package:sargoshi/features/contacts/presentation/add_friend_screen.dart';
import 'package:sargoshi/features/contacts/presentation/contact_links_screen.dart';
import 'package:sargoshi/features/contacts/presentation/public_profile_screen.dart';

import '../support/sg_account_security_test_support.dart';
import '../support/sg_contacts_test_support.dart';
import '../support/sg_profile_test_support.dart';

void main() {
  for (final themeId in <String>['dusk', 'amoled']) {
    testWidgets('SCR-009 add friend golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 1500);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final store = FakeContactsStore(const <SgContact>[
        SgContact(
          username: 'sara_k',
          displayName: 'Sara Khan',
          source: 'text',
          addedAtMs: 1,
        ),
      ]);
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: const SgAddFriendScreen(initialInput: 'ali_123'),
          themeId: themeId,
          overrides: <Override>[
            ...sgSecurityOverrides(account: testIdentity(username: 'me_user')),
            sgContactsServiceProvider.overrideWithValue(
              testContactsService(store: store),
            ),
          ],
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgAddFriendScreen),
        matchesGoldenFile('goldens/contacts_add_$themeId.png'),
      );
    });

    testWidgets('SCR-010 public profile golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: const SgPublicProfileScreen(username: 'ali_123'),
          themeId: themeId,
          overrides: <Override>[
            ...sgSecurityOverrides(account: testIdentity(username: 'me_user')),
            sgContactsServiceProvider.overrideWithValue(testContactsService()),
          ],
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgPublicProfileScreen),
        matchesGoldenFile('goldens/contacts_profile_$themeId.png'),
      );
    });

    testWidgets('SCR-016 contact links golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final store = FakeContactsStore(const <SgContact>[
        SgContact(
          username: 'sara_k',
          displayName: 'Sara Khan',
          source: 'text',
          addedAtMs: 1,
        ),
      ]);
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: const SgContactLinksScreen(),
          themeId: themeId,
          overrides: <Override>[
            ...sgSecurityOverrides(
              account: testIdentity(username: 'ali_123', displayName: 'Ali Raza'),
            ),
            sgContactsServiceProvider.overrideWithValue(
              testContactsService(store: store),
            ),
          ],
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgContactLinksScreen),
        matchesGoldenFile('goldens/contacts_links_$themeId.png'),
      );
    });
  }
}
