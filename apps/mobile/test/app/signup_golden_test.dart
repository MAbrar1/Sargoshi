// @summary Golden tests for each sign-up screen in the Dusk and AMOLED themes at phone size.
// SG:SCR-002 SG:SCR-003 SG:SCR-004 SG:SCR-005
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_signup_models.dart';
import 'package:sargoshi/features/signup/presentation/age_gate_screen.dart';
import 'package:sargoshi/features/signup/presentation/signup_screen.dart';
import 'package:sargoshi/features/signup/presentation/username_screen.dart';
import 'package:sargoshi/features/signup/presentation/verify_code_screen.dart';

import '../support/sg_signup_test_support.dart';

Future<void> _pumpGolden(
  WidgetTester tester, {
  required Widget home,
  required String themeId,
  SgSmsRetrieverLike? sms,
}) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final smsRetriever = sms?.retriever ?? FakeSmsRetriever();
  await tester.pumpWidget(
    sgSignupTestApp(
      api: FakeSignupApi(),
      store: FakeSignupStore(),
      smsRetriever: smsRetriever,
      themeId: themeId,
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}

class SgSmsRetrieverLike {
  SgSmsRetrieverLike(this.retriever);
  final FakeSmsRetriever retriever;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final themeId in <String>['dusk', 'amoled']) {
    testWidgets('SCR-002 sign-up golden in $themeId', (tester) async {
      await _pumpGolden(
        tester,
        themeId: themeId,
        home: const SgSignupScreen(),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/signup_scr002_$themeId.png'),
      );
    });

    testWidgets('SCR-003 verify golden in $themeId', (tester) async {
      final sms = SgSmsRetrieverLike(FakeSmsRetriever());
      await _pumpGolden(
        tester,
        themeId: themeId,
        sms: sms,
        home: const SgVerifyCodeScreen(
          args: SgVerifyArgs(
            identifier: '+923001234567',
            channel: SgSignupChannel.sms,
          ),
        ),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/signup_scr003_$themeId.png'),
      );
    });

    testWidgets('SCR-004 username golden in $themeId', (tester) async {
      await _pumpGolden(
        tester,
        themeId: themeId,
        home: const SgUsernameScreen(
          args: SgUsernameArgs(registrationToken: 'rt_token'),
        ),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/signup_scr004_$themeId.png'),
      );
    });

    testWidgets('SCR-005 age gate golden in $themeId', (tester) async {
      await _pumpGolden(
        tester,
        themeId: themeId,
        home: SgAgeGateScreen(
          args: SgAgeArgs(account: testSignupAccount()),
          now: () => DateTime(2026, 12, 25),
        ),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/signup_scr005_$themeId.png'),
      );
    });
  }
}
