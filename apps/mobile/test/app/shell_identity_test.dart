// @summary Widget tests for the home shell identity section: welcome/first-run card opens sign-up, account card shows avatar, name, username and status chip, entries open /you routes and the status chip opens the picker, plus error and RTL states.
// SG:ACC-01 SG:SCR-001 SG:SCR-006 — welcome/first-run entry opens /welcome, then /setup, then /signup.
// SG:SCR-015 — /you/profile entry from the home shell account card.
// SG:SCR-020 — /you/username entry from the home shell account card.
// SG:SCR-202 — /you/card entry from the home shell account card.
// SG:SCR-201 — status chip opens the status picker sheet.
// SG:CMP-34 — status chip in the home shell account card.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/app/sargoshi_app.dart';
import 'package:sargoshi/data/sg_identity_api.dart';
import 'package:sargoshi/data/sg_profile_models.dart';
import 'package:sargoshi/shared/sg_bidi_text.dart';

import '../support/sg_profile_test_support.dart';
import '../support/sg_test_support.dart';

Finder _bidiText(String text) => find.byWidgetPredicate(
  (widget) => widget is SgBidiText && widget.text == text,
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('welcome card opens the sign-up route from the home shell', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(sgTestScope(child: const SargoshiApp()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sg-shell-welcome')), findsOneWidget);
    expect(_bidiText('Welcome to Sargoshi'), findsOneWidget);
    expect(find.byKey(const Key('sg-shell-create-account')), findsOneWidget);
    expect(find.byKey(const Key('sg-shell-account')), findsNothing);

    await _tap(tester, find.byKey(const Key('sg-shell-create-account')));
    expect(find.byKey(const Key('sg-welcome-scaffold')), findsOneWidget);
    for (var page = 0; page < 3; page++) {
      await _tap(tester, find.byKey(const Key('sg-welcome-primary')));
    }
    expect(find.byKey(const Key('sg-setup-scaffold')), findsOneWidget);
    await _tap(tester, find.byKey(const Key('sg-setup-skip')));
    expect(find.byKey(const Key('sg-signup-scaffold')), findsOneWidget);
  });

  testWidgets(
    'account card shows identity and opens profile, username, card and status',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final account = testIdentity();
      final profile = testProfile();
      final now = DateTime.now().millisecondsSinceEpoch;
      final status = SgStatus(
        text: 'Busy',
        emoji: '💼',
        setAtMs: now,
        endAtMs: now + 3600000,
        updatedAtMs: now,
      );
      final store = FakeIdentityStore(
        account: account,
        profile: profile,
        status: status,
      );
      await tester.pumpWidget(
        sgTestScope(
          overrides: sgProfileOverrides(
            account: account,
            profile: profile,
            status: status,
            store: store,
          ),
          child: const SargoshiApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('sg-shell-welcome')), findsNothing);
      expect(find.byKey(const Key('sg-shell-account')), findsOneWidget);
      expect(find.byKey(const Key('sg-shell-account-avatar')), findsOneWidget);
      expect(_bidiText('Ali Khan'), findsWidgets);
      expect(_bidiText('@ali_123'), findsWidgets);
      expect(find.byKey(const Key('sg-shell-status-chip')), findsOneWidget);
      expect(_bidiText('Busy'), findsWidgets);

      await _tap(tester, find.byKey(const Key('sg-shell-profile-entry')));
      expect(find.byKey(const Key('sg-profile-scaffold')), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(const Key('sg-shell-username-entry')));
      expect(find.byKey(const Key('sg-username-scaffold')), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(const Key('sg-shell-card-entry')));
      expect(find.byKey(const Key('sg-card-scaffold')), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(const Key('sg-shell-status-chip')));
      expect(find.byKey(const Key('sg-status-sheet')), findsOneWidget);
      expect(find.byKey(const Key('sg-status-current')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-bottom-sheet-close')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-status-sheet')), findsNothing);
    },
  );

  testWidgets('account load error shows retry in the home shell', (
    tester,
  ) async {
    await tester.pumpWidget(
      sgTestScope(
        overrides: sgProfileOverrides(
          accountError: const SgIdentityException(SgIdentityErrorKind.offline),
        ),
        child: const SargoshiApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-shell-account-error')), findsOneWidget);
    expect(find.byKey(const Key('sg-shell-account-retry')), findsOneWidget);
  });

  testWidgets('shell welcome renders RTL Urdu at 200 percent text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
        child: sgTestScope(
          appLanguage: 'ur',
          systemLocale: const Locale('ur'),
          child: const SargoshiApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(_bidiText('سرگوشی میں خوش آمدید'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
