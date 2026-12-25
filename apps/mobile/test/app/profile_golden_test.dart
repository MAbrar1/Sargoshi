// @summary Golden tests for the profile, username, status picker and card screens in the Dusk and AMOLED themes, plus the share card in Light, Dark and Print styles.
// SG:SCR-015 — profile screen golden.
// SG:SCR-020 — username screen golden.
// SG:SCR-201 — status picker sheet golden.
// SG:SCR-202 — card screen and share card styles golden.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_identity_store.dart';
import 'package:sargoshi/data/sg_profile_models.dart';
import 'package:sargoshi/features/profile/presentation/card_screen.dart';
import 'package:sargoshi/features/profile/presentation/profile_screen.dart';
import 'package:sargoshi/features/profile/presentation/sg_share_card.dart';
import 'package:sargoshi/features/profile/presentation/status_picker_sheet.dart';
import 'package:sargoshi/features/profile/presentation/username_screen.dart';

import '../support/sg_profile_test_support.dart';

const int _now = 1700000000000;
int _fixedNow() => _now;

class _GoldenStatusHost extends StatelessWidget {
  const _GoldenStatusHost();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Builder(
          builder: (context) => ElevatedButton(
            key: const Key('open-status'),
            onPressed: () async {
              await showSgStatusPicker(context, nowMs: _fixedNow);
            },
            child: const Text('Open status'),
          ),
        ),
      ),
    );
  }
}

Future<void> _pumpGolden(
  WidgetTester tester, {
  required Widget home,
  required String themeId,
  SgLocalIdentity? account,
  SgProfile? profile,
  SgStatus? status,
  FakeIdentityStore? store,
}) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final resolvedAccount = account ?? testIdentity();
  final resolvedProfile = profile ?? testProfile();
  await tester.pumpWidget(
    sgProfileTestApp(
      home: home,
      themeId: themeId,
      account: resolvedAccount,
      profile: resolvedProfile,
      status: status,
      store:
          store ??
          FakeIdentityStore(
            account: resolvedAccount,
            profile: resolvedProfile,
            status: status,
          ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final themeId in <String>['dusk', 'amoled']) {
    testWidgets('SCR-015 profile screen golden in $themeId', (tester) async {
      await _pumpGolden(
        tester,
        themeId: themeId,
        home: const SgProfileScreen(nowMs: _fixedNow),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/profile_scr015_$themeId.png'),
      );
    });

    testWidgets('SCR-020 username screen golden in $themeId', (tester) async {
      await _pumpGolden(
        tester,
        themeId: themeId,
        home: const SgUsernameChangeScreen(nowMs: _fixedNow),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/username_scr020_$themeId.png'),
      );
    });

    testWidgets('SCR-201 status picker golden in $themeId', (tester) async {
      await _pumpGolden(
        tester,
        themeId: themeId,
        home: const _GoldenStatusHost(),
      );
      await tester.tap(find.byKey(const Key('open-status')));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/status_scr201_$themeId.png'),
      );
    });

    testWidgets('SCR-202 card screen golden in $themeId', (tester) async {
      await _pumpGolden(
        tester,
        themeId: themeId,
        home: const SgProfileCardScreen(nowMs: _fixedNow),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/card_scr202_$themeId.png'),
      );
    });
  }

  for (final style in SgShareCardStyle.values) {
    testWidgets('share card ${style.id} style golden', (tester) async {
      tester.view.physicalSize = const Size(412, 650);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final account = testIdentity();
      final profile = testProfile(
        links: const <SgProfileLink>[
          SgProfileLink(
            label: 'Site',
            url: 'https://example.test/ali',
            visibility: SgVisibility.contacts,
          ),
        ],
        audioPath: '/data/name.m4a',
        audioDurationMs: 900,
      );
      await tester.pumpWidget(
        sgProfileTestApp(
          home: Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: 300,
                height: 450,
                child: SgShareCard(
                  profile: profile,
                  style: style,
                  audience: SgShareAudience.contacts,
                ),
              ),
            ),
          ),
          account: account,
          profile: profile,
          store: FakeIdentityStore(account: account, profile: profile),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgShareCard),
        matchesGoldenFile('goldens/share_card_${style.id}.png'),
      );
    });
  }
}
