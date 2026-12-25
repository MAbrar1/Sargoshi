// @summary Widget tests for the four sign-up screens and their routes: validation, loading, empty, error with retry, offline, permission denied, SMS auto-fill, resend back-off, age wheel, RTL Urdu at 200 percent text, semantics and tap response under 100 ms.
// SG:SCR-002 — sign-up phone or email screen.
// SG:SCR-003 — verify code screen with SMS Retriever auto-fill and resend timer.
// SG:SCR-004 — choose username screen.
// SG:SCR-005 — age gate screen.
// SG:ACC-01 — sign-up flow, auto-fill and tap response.
// SG:ACC-21 — age band and defaults.
// SG:STC-15 — age settings view after save.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/app/sargoshi_app.dart';
import 'package:sargoshi/data/sg_signup_models.dart';
import 'package:sargoshi/features/signup/presentation/age_gate_screen.dart';
import 'package:sargoshi/features/signup/presentation/signup_screen.dart';
import 'package:sargoshi/features/signup/presentation/username_screen.dart';
import 'package:sargoshi/features/signup/presentation/verify_code_screen.dart';
import 'package:sargoshi/shared/sg_bidi_text.dart';

import '../support/sg_signup_test_support.dart';

const SgVerifyArgs _phoneArgs = SgVerifyArgs(
  identifier: '+923001234567',
  channel: SgSignupChannel.sms,
);

const SgUsernameArgs _usernameArgs = SgUsernameArgs(
  registrationToken: 'rt_test_token',
);

Finder _field(Key key) => find.descendant(
  of: find.byKey(key),
  matching: find.byType(TextField),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SCR-002 sign-up screen', () {
    testWidgets('phone send shows loading and tap response is under 100 ms', (
      tester,
    ) async {
      // First send warms the loading skeleton, then the retry tap is timed.
      final api = FakeSignupApi()
        ..sendError = const SgSignupException(SgSignupErrorKind.offline);
      final pushed = <RouteSettings>[];
      await tester.pumpWidget(
        sgSignupTestApp(
          api: api,
          pushedRoutes: pushed,
          home: const SgSignupScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-signup-empty')), findsOneWidget);
      expect(sgAnyText('Enter your phone number or email to start'), findsOneWidget);

      await tester.enterText(
        _field(const Key('sg-signup-identifier')),
        '+923001234567',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('sg-signup-send')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-signup-offline')), findsOneWidget);

      api.sendError = null;
      api.sendGate = Completer<void>();
      final watch = Stopwatch()..start();
      await tester.tap(find.byKey(const Key('sg-signup-retry')));
      await tester.pump();
      watch.stop();
      debugPrint('SG_TAP_RESPONSE_MS=${watch.elapsedMilliseconds}');
      expect(watch.elapsedMilliseconds, lessThan(100));
      expect(find.byKey(const Key('sg-signup-loading')), findsOneWidget);
      expect(api.sent.length, 2);
      expect(api.sent.last.channel, SgSignupChannel.sms);
      expect(api.sent.last.identifier, '+923001234567');

      api.sendGate!.complete();
      await tester.pumpAndSettle();
      expect(pushed.last.name, '/signup/verify');
      final args = pushed.last.arguments! as SgVerifyArgs;
      expect(args.identifier, '+923001234567');
      expect(args.channel, SgSignupChannel.sms);
    });

    testWidgets('email switch validates local rules before any request', (
      tester,
    ) async {
      final api = FakeSignupApi();
      final pushed = <RouteSettings>[];
      await tester.pumpWidget(
        sgSignupTestApp(
          api: api,
          pushedRoutes: pushed,
          home: const SgSignupScreen(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('sg-signup-channel')),
          matching: find.text('Email'),
        ),
      );
      await tester.pumpAndSettle();
      expect(sgAnyText('Email address'), findsOneWidget);

      await tester.tap(find.byKey(const Key('sg-signup-send')));
      await tester.pumpAndSettle();
      expect(api.sent, isEmpty);
      expect(
        sgAnyText('Enter your phone number or email to start'),
        findsWidgets,
      );

      await tester.enterText(
        _field(const Key('sg-signup-identifier')),
        'not-an-email',
      );
      await tester.tap(find.byKey(const Key('sg-signup-send')));
      await tester.pumpAndSettle();
      expect(api.sent, isEmpty);
      expect(sgAnyText('Enter a valid email address.'), findsWidgets);

      await tester.enterText(
        _field(const Key('sg-signup-identifier')),
        'ali@example.test',
      );
      await tester.tap(find.byKey(const Key('sg-signup-send')));
      await tester.pumpAndSettle();
      expect(api.sent.single.channel, SgSignupChannel.email);
      expect(pushed.last.name, '/signup/verify');
      expect(
        (pushed.last.arguments! as SgVerifyArgs).channel,
        SgSignupChannel.email,
      );
      expect(find.byKey(const Key('sg-signup-voice')), findsNothing);
    });

    testWidgets('invalid phone stays on form with a field error', (
      tester,
    ) async {
      final api = FakeSignupApi();
      await tester.pumpWidget(
        sgSignupTestApp(api: api, home: const SgSignupScreen()),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        _field(const Key('sg-signup-identifier')),
        '03001234567',
      );
      await tester.tap(find.byKey(const Key('sg-signup-voice')));
      await tester.pumpAndSettle();
      expect(api.sent, isEmpty);
      expect(
        sgAnyText('Enter a phone number in international format'),
        findsWidgets,
      );
    });

    testWidgets('voice call failure explains that voice is unavailable', (
      tester,
    ) async {
      final api = FakeSignupApi()
        ..sendError = const SgSignupException(SgSignupErrorKind.deliveryFailed);
      final pushed = <RouteSettings>[];
      await tester.pumpWidget(
        sgSignupTestApp(
          api: api,
          pushedRoutes: pushed,
          home: const SgSignupScreen(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        _field(const Key('sg-signup-identifier')),
        '+923001234567',
      );
      await tester.tap(find.byKey(const Key('sg-signup-voice')));
      await tester.pumpAndSettle();
      expect(api.sent.single.channel, SgSignupChannel.voice);
      expect(find.byKey(const Key('sg-signup-error')), findsOneWidget);
      expect(
        sgAnyText('Voice calls are not available right now. Try SMS instead.'),
        findsOneWidget,
      );
      api.sendError = null;
      await tester.tap(find.byKey(const Key('sg-signup-retry')));
      await tester.pumpAndSettle();
      expect(api.sent.length, 2);
      expect(api.sent.last.channel, SgSignupChannel.voice);
      expect(pushed.last.name, '/signup/verify');
    });

    testWidgets('offline, permission denied and server error states retry', (
      tester,
    ) async {
      final api = FakeSignupApi()
        ..sendError = const SgSignupException(SgSignupErrorKind.offline);
      final pushed = <RouteSettings>[];
      await tester.pumpWidget(
        sgSignupTestApp(
          api: api,
          pushedRoutes: pushed,
          home: const SgSignupScreen(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        _field(const Key('sg-signup-identifier')),
        '+923001234567',
      );
      await tester.tap(find.byKey(const Key('sg-signup-send')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-signup-offline')), findsOneWidget);
      expect(sgAnyText('You are offline'), findsOneWidget);

      api.sendError = const SgSignupException(SgSignupErrorKind.permissionDenied);
      await tester.tap(find.byKey(const Key('sg-signup-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-signup-permission')), findsOneWidget);
      expect(sgAnyText('Permission denied'), findsOneWidget);

      api.sendError = const SgSignupException(SgSignupErrorKind.server);
      await tester.tap(find.byKey(const Key('sg-signup-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-signup-error')), findsOneWidget);
      expect(sgAnyText('The server is busy. Try again.'), findsOneWidget);

      api.sendError = const SgSignupException(SgSignupErrorKind.rateLimited);
      await tester.tap(find.byKey(const Key('sg-signup-retry')));
      await tester.pumpAndSettle();
      expect(
        sgAnyText('Too many tries. Wait a little and try again.'),
        findsOneWidget,
      );

      api.sendError = null;
      await tester.tap(find.byKey(const Key('sg-signup-retry')));
      await tester.pumpAndSettle();
      expect(pushed.last.name, '/signup/verify');
    });

    testWidgets('Urdu RTL at 200 percent text keeps semantics and labels', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final api = FakeSignupApi();
      await tester.pumpWidget(
        sgSignupTestApp(
          api: api,
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          home: const SgSignupScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('سرگوشی میں خوش آمدید'), findsOneWidget);
      expect(find.text('فون نمبر'), findsWidgets);
      expect(find.bySemanticsLabel('فون نمبر'), findsWidgets);
      expect(find.byKey(const Key('sg-signup-send')), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(SgSignupScreen))),
        TextDirection.rtl,
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is SgBidiText && widget.text == 'سرگوشی میں خوش آمدید',
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('renders in Dusk, Parchment, AMOLED and high-contrast Dark', (
      tester,
    ) async {
      for (final themeId in <String>[
        'dusk',
        'parchment',
        'amoled',
        'hc-dark',
      ]) {
        await tester.pumpWidget(
          sgSignupTestApp(
            api: FakeSignupApi(),
            themeId: themeId,
            home: const SgSignupScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: themeId);
        expect(find.byKey(const Key('sg-signup-send')), findsOneWidget);
      }
    });
  });

  group('SCR-003 verify code screen', () {
    testWidgets('SMS Retriever auto-fills the code without SMS permission', (
      tester,
    ) async {
      final api = FakeSignupApi();
      final sms = FakeSmsRetriever();
      final pushed = <RouteSettings>[];
      await tester.pumpWidget(
        sgSignupTestApp(
          api: api,
          smsRetriever: sms,
          pushedRoutes: pushed,
          home: const SgVerifyCodeScreen(args: _phoneArgs),
        ),
      );
      await tester.pumpAndSettle();
      expect(sms.starts, 1);
      expect(sgAnyText('We sent a 6-digit code by SMS to +923001234567.'), findsOneWidget);
      expect(find.byKey(const Key('sg-signup-empty')), findsOneWidget);

      sms.emit(
        '<#> Sargoshi code: 482913. Expires in 5 minutes. FA+9qCX9VSu',
      );
      await tester.pumpAndSettle();
      expect(sms.stops, 1);
      expect(find.text('482913'), findsOneWidget);
      expect(find.byKey(const Key('sg-signup-autofilled')), findsOneWidget);
      expect(sgAnyText('Code filled from the SMS.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('sg-signup-verify')));
      await tester.pumpAndSettle();
      expect(api.verified.single.identifier, '+923001234567');
      expect(api.verified.single.code, '482913');
      expect(pushed.last.name, '/signup/username');
      expect(
        (pushed.last.arguments! as SgUsernameArgs).registrationToken,
        'rt_test_token',
      );
    });

    testWidgets('email code skips SMS Retriever and resend counts 30 seconds', (
      tester,
    ) async {
      final api = FakeSignupApi();
      final sms = FakeSmsRetriever();
      await tester.pumpWidget(
        sgSignupTestApp(
          api: api,
          smsRetriever: sms,
          home: const SgVerifyCodeScreen(
            args: SgVerifyArgs(
              identifier: 'ali@example.test',
              channel: SgSignupChannel.email,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(sms.starts, 0);
      expect(
        sgAnyText('We sent a 6-digit code by email to ali@example.test.'),
        findsOneWidget,
      );
      expect(sgAnyText('Resend in 30 s'), findsOneWidget);

      await tester.tap(find.byKey(const Key('sg-signup-resend')));
      await tester.pump();
      expect(api.sent, isEmpty);

      await tester.pump(const Duration(seconds: 10));
      expect(sgAnyText('Resend in 20 s'), findsOneWidget);
      await tester.pump(const Duration(seconds: 20));
      await tester.pumpAndSettle();
      expect(sgAnyText('Resend code'), findsOneWidget);

      await tester.tap(find.byKey(const Key('sg-signup-resend')));
      await tester.pumpAndSettle();
      expect(api.sent.single.identifier, 'ali@example.test');
      expect(api.sent.single.channel, SgSignupChannel.email);
      expect(sgAnyText('Resend in 30 s'), findsOneWidget);

      await tester.tap(find.byKey(const Key('sg-signup-change-identifier')));
      await tester.pumpAndSettle();
    });

    testWidgets('short code, invalid code and offline errors keep the copy clear', (
      tester,
    ) async {
      final api = FakeSignupApi();
      await tester.pumpWidget(
        sgSignupTestApp(
          api: api,
          home: const SgVerifyCodeScreen(
            args: SgVerifyArgs(
              identifier: 'ali@example.test',
              channel: SgSignupChannel.email,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sg-signup-verify')));
      await tester.pumpAndSettle();
      expect(api.verified, isEmpty);
      expect(sgAnyText('That code is not correct or has expired.'), findsWidgets);

      await tester.enterText(_field(const Key('sg-signup-code')), '000000');
      api.verifyError = const SgSignupException(SgSignupErrorKind.invalidCode);
      await tester.tap(find.byKey(const Key('sg-signup-verify')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-signup-error')), findsOneWidget);
      expect(
        sgAnyText('That code is not correct or has expired.'),
        findsWidgets,
      );

      // Retry after a network failure re-verifies the typed code.
      await tester.pumpWidget(
        sgSignupTestApp(
          api: api,
          home: const SgVerifyCodeScreen(
            args: SgVerifyArgs(
              identifier: 'ali@example.test',
              channel: SgSignupChannel.email,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(_field(const Key('sg-signup-code')), '482913');
      api.verifyError = const SgSignupException(SgSignupErrorKind.offline);
      await tester.tap(find.byKey(const Key('sg-signup-verify')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-signup-offline')), findsOneWidget);
      api.verifyError = const SgSignupException(
        SgSignupErrorKind.permissionDenied,
      );
      await tester.tap(find.byKey(const Key('sg-signup-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-signup-permission')), findsOneWidget);
      api.verifyError = null;
      await tester.tap(find.byKey(const Key('sg-signup-retry')));
      await tester.pumpAndSettle();
      expect(api.verified.last.code, '482913');
    });

    testWidgets('Urdu RTL at 200 percent text and four themes render', (
      tester,
    ) async {
      final sms = FakeSmsRetriever();
      await tester.pumpWidget(
        sgSignupTestApp(
          api: FakeSignupApi(),
          smsRetriever: sms,
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          home: const SgVerifyCodeScreen(args: _phoneArgs),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('کوڈ'), findsWidgets);
      for (final themeId in <String>[
        'dusk',
        'parchment',
        'amoled',
        'hc-dark',
      ]) {
        await tester.pumpWidget(
          sgSignupTestApp(
            api: FakeSignupApi(),
            smsRetriever: sms,
            themeId: themeId,
            home: const SgVerifyCodeScreen(args: _phoneArgs),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: themeId);
      }
    });
  });

  group('SCR-004 username screen', () {
    testWidgets('local rules block requests and taken username stays inline', (
      tester,
    ) async {
      final api = FakeSignupApi();
      final store = FakeSignupStore();
      final pushed = <RouteSettings>[];
      await tester.pumpWidget(
        sgSignupTestApp(
          api: api,
          store: store,
          pushedRoutes: pushed,
          home: const SgUsernameScreen(args: _usernameArgs),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-signup-empty')), findsOneWidget);

      await tester.enterText(_field(const Key('sg-signup-username')), 'a');
      await tester.tap(find.byKey(const Key('sg-signup-register')));
      await tester.pumpAndSettle();
      expect(api.registered, isEmpty);
      expect(
        sgAnyText('Use 3 to 32 lowercase letters, numbers or underscores'),
        findsWidgets,
      );

      await tester.enterText(_field(const Key('sg-signup-username')), 'admin');
      await tester.tap(find.byKey(const Key('sg-signup-register')));
      await tester.pumpAndSettle();
      expect(api.registered, isEmpty);
      expect(
        sgAnyText('That username is reserved. Try another.'),
        findsWidgets,
      );

      await tester.enterText(_field(const Key('sg-signup-username')), 'ali_123');
      api.registerError = const SgSignupException(
        SgSignupErrorKind.usernameTaken,
      );
      await tester.tap(find.byKey(const Key('sg-signup-register')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-username-scaffold')), findsOneWidget);
      expect(
        sgAnyText('That username is taken. Try another.'),
        findsWidgets,
      );
      expect(pushed, isEmpty);
      expect(store.savedAccount, isNull);

      api.registerError = null;
      await tester.tap(find.byKey(const Key('sg-signup-register')));
      await tester.pumpAndSettle();
      expect(api.registered.length, 2);
      expect(api.registered.last.username, 'ali_123');
      expect(api.registered.last.registrationToken, 'rt_test_token');
      expect(store.savedAccount?.username, 'ali_123');
      expect(store.savedAccount?.accessToken, 'at_secret_token');
      expect(pushed.last.name, '/signup/age');
      expect(
        (pushed.last.arguments! as SgAgeArgs).account.username,
        'ali_123',
      );
    });

    testWidgets('store failure retries without registering a second account', (
      tester,
    ) async {
      final api = FakeSignupApi();
      final store = FakeSignupStore()..saveAccountError = StateError('disk full');
      final pushed = <RouteSettings>[];
      await tester.pumpWidget(
        sgSignupTestApp(
          api: api,
          store: store,
          pushedRoutes: pushed,
          home: const SgUsernameScreen(args: _usernameArgs),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(_field(const Key('sg-signup-username')), 'ali_123');
      await tester.tap(find.byKey(const Key('sg-signup-register')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-signup-error')), findsOneWidget);
      expect(sgAnyText('The account could not be created.'), findsWidgets);
      expect(api.registered.length, 1);
      expect(store.saveAccountCalls, 1);

      store.saveAccountError = null;
      await tester.tap(find.byKey(const Key('sg-signup-retry')));
      await tester.pumpAndSettle();
      expect(api.registered.length, 1);
      expect(store.saveAccountCalls, 2);
      expect(store.savedAccount?.username, 'ali_123');
      expect(pushed.last.name, '/signup/age');
    });

    testWidgets('offline and permission states, Urdu 200 percent text and themes', (
      tester,
    ) async {
      final api = FakeSignupApi()
        ..registerError = const SgSignupException(SgSignupErrorKind.offline);
      await tester.pumpWidget(
        sgSignupTestApp(
          api: api,
          store: FakeSignupStore(),
          home: const SgUsernameScreen(args: _usernameArgs),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(_field(const Key('sg-signup-username')), 'ali_123');
      await tester.tap(find.byKey(const Key('sg-signup-register')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-signup-offline')), findsOneWidget);
      api.registerError = const SgSignupException(
        SgSignupErrorKind.permissionDenied,
      );
      await tester.tap(find.byKey(const Key('sg-signup-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-signup-permission')), findsOneWidget);

      await tester.pumpWidget(
        sgSignupTestApp(
          api: FakeSignupApi(),
          store: FakeSignupStore(),
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          home: const SgUsernameScreen(args: _usernameArgs),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(sgAnyText('اپنا یوزر نیم چنیں'), findsWidgets);

      for (final themeId in <String>[
        'dusk',
        'parchment',
        'amoled',
        'hc-dark',
      ]) {
        await tester.pumpWidget(
          sgSignupTestApp(
            api: FakeSignupApi(),
            store: FakeSignupStore(),
            themeId: themeId,
            home: const SgUsernameScreen(args: _usernameArgs),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: themeId);
        expect(find.byKey(const Key('sg-signup-register')), findsOneWidget);
      }
    });
  });

  group('SCR-005 age gate screen', () {
    final fixedNow = DateTime(2026, 12, 25);

    testWidgets('wheel changes age band, defaults, parent route and STC-15', (
      tester,
    ) async {
      final api = FakeSignupApi();
      final store = FakeSignupStore();
      final pushed = <RouteSettings>[];
      await tester.pumpWidget(
        sgSignupTestApp(
          api: api,
          store: store,
          pushedRoutes: pushed,
          home: SgAgeGateScreen(
            args: SgAgeArgs(account: testSignupAccount()),
            now: () => fixedNow,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-signup-age-wheels')), findsOneWidget);
      expect(sgAnyText('Date of birth: 25 December 2010'), findsOneWidget);
      expect(sgAnyText('Defaults for 16 or older'), findsOneWidget);
      expect(
        sgAnyText('Standard privacy defaults. You can change them later'),
        findsOneWidget,
      );
      expect(sgAnyText('Parent-managed accounts'), findsOneWidget);
      expect(sgAnyText('We do not ask for an ID or any document.'), findsOneWidget);
      expect(find.byKey(const Key('sg-stc15-age-profile')), findsNothing);

      final wheels = tester
          .widgetList<ListWheelScrollView>(find.byType(ListWheelScrollView))
          .toList();
      expect(wheels.length, 3);
      // Day index 14 is the 15th, month index 5 is June, year index 95 is 2021.
      wheels[0].onSelectedItemChanged?.call(14);
      wheels[1].onSelectedItemChanged?.call(5);
      wheels[2].onSelectedItemChanged?.call(95);
      await tester.pumpAndSettle();
      expect(sgAnyText('Date of birth: 15 June 2021'), findsOneWidget);
      expect(sgAnyText('Defaults for Under 13'), findsOneWidget);
      expect(
        sgAnyText('A parent manages this account. Messages from contacts only.'),
        findsOneWidget,
      );
      expect(sgAnyText('Parent-managed accounts'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('sg-signup-age-save')));
      await tester.tap(find.byKey(const Key('sg-signup-age-save')));
      await tester.pumpAndSettle();
      expect(api.ageBands.single.accessToken, 'at_secret_token');
      expect(api.ageBands.single.band, SgAgeBand.under13);
      expect(store.savedProfile?.dateOfBirth, '2021-06-15');
      expect(store.savedProfile?.ageBand, SgAgeBand.under13);
      expect(store.savedProfile?.overrides.length, 4);
      expect(store.savedProfile?.overrides.last.settingId, 'STB-22');
      expect(store.savedProfile?.overrides.last.value, 'Nobody');
      expect(find.byKey(const Key('sg-signup-age-saved')), findsOneWidget);
      expect(find.byKey(const Key('sg-stc15-age-profile')), findsOneWidget);
      expect(sgAnyText('Date of birth and age settings'), findsOneWidget);
      expect(
        sgAnyText('Date of birth: 15 June 2021, age band: Under 13'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.byKey(const Key('sg-signup-age-done')));
      await tester.tap(find.byKey(const Key('sg-signup-age-done')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-signup-age-done')), findsOneWidget);
    });

    testWidgets('13 to 15 band applies contacts-only defaults and age lock error', (
      tester,
    ) async {
      final api = FakeSignupApi();
      final store = FakeSignupStore();
      await tester.pumpWidget(
        sgSignupTestApp(
          api: api,
          store: store,
          home: SgAgeGateScreen(
            args: SgAgeArgs(account: testSignupAccount()),
            now: () => fixedNow,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final wheels = tester
          .widgetList<ListWheelScrollView>(find.byType(ListWheelScrollView))
          .toList();
      // Year index 86 is 2012 (1926 + 86): age 14 at 25 December 2026.
      wheels[2].onSelectedItemChanged?.call(86);
      await tester.pumpAndSettle();
      expect(sgAnyText('Date of birth: 25 December 2012'), findsOneWidget);
      expect(sgAnyText('Defaults for 13 to 15'), findsOneWidget);
      expect(
        sgAnyText('Messages from contacts only. Group invites from contacts only.'),
        findsOneWidget,
      );

      api.ageError = const SgSignupException(SgSignupErrorKind.ageBandLocked);
      await tester.ensureVisible(find.byKey(const Key('sg-signup-age-save')));
      await tester.tap(find.byKey(const Key('sg-signup-age-save')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-signup-error')), findsOneWidget);
      expect(
        sgAnyText('Your age band is already saved and cannot be changed.'),
        findsWidgets,
      );
      expect(store.savedProfile, isNull);

      api.ageError = null;
      await tester.tap(find.byKey(const Key('sg-signup-retry')));
      await tester.pumpAndSettle();
      expect(api.ageBands.length, 2);
      expect(api.ageBands.last.band, SgAgeBand.age13to15);
      expect(store.savedProfile?.ageBand, SgAgeBand.age13to15);
      expect(store.savedProfile?.overrides.length, 4);
      expect(store.savedProfile?.overrides.last.value, 'Contacts');
      expect(find.byKey(const Key('sg-stc15-age-profile')), findsOneWidget);
    });

    testWidgets('offline, permission, Urdu RTL 200 percent and themes', (
      tester,
    ) async {
      final api = FakeSignupApi()
        ..ageError = const SgSignupException(SgSignupErrorKind.offline);
      await tester.pumpWidget(
        sgSignupTestApp(
          api: api,
          store: FakeSignupStore(),
          home: SgAgeGateScreen(
            args: SgAgeArgs(account: testSignupAccount()),
            now: () => fixedNow,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('sg-signup-age-save')));
      await tester.tap(find.byKey(const Key('sg-signup-age-save')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-signup-offline')), findsOneWidget);
      api.ageError = const SgSignupException(SgSignupErrorKind.permissionDenied);
      await tester.tap(find.byKey(const Key('sg-signup-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-signup-permission')), findsOneWidget);

      await tester.pumpWidget(
        sgSignupTestApp(
          api: FakeSignupApi(),
          store: FakeSignupStore(),
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          home: SgAgeGateScreen(
            args: SgAgeArgs(account: testSignupAccount()),
            now: () => fixedNow,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(sgAnyText('آپ کی عمر'), findsWidgets);
      expect(sgAnyText('والدین کے زیر انتظام اکاؤنٹس'), findsOneWidget);

      for (final themeId in <String>[
        'dusk',
        'parchment',
        'amoled',
        'hc-dark',
      ]) {
        await tester.pumpWidget(
          sgSignupTestApp(
            api: FakeSignupApi(),
            store: FakeSignupStore(),
            themeId: themeId,
            home: SgAgeGateScreen(
              args: SgAgeArgs(account: testSignupAccount()),
              now: () => fixedNow,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: themeId);
        expect(find.byKey(const Key('sg-signup-age-wheels')), findsOneWidget);
      }
    });
  });

  group('routes', () {
    testWidgets('SargoshiApp registers all four sign-up routes', (
      tester,
    ) async {
      final api = FakeSignupApi();
      final sms = FakeSmsRetriever();
      await tester.pumpWidget(
        ProviderScope(
          overrides: sgSignupOverrides(
            api: api,
            store: FakeSignupStore(),
            smsRetriever: sms,
          ),
          child: const SargoshiApp(),
        ),
      );
      await tester.pumpAndSettle();
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );

      unawaited(navigator.pushNamed('/signup'));
      await tester.pumpAndSettle();
      expect(find.byType(SgSignupScreen), findsOneWidget);

      unawaited(
        navigator.pushNamed('/signup/verify', arguments: _phoneArgs),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SgVerifyCodeScreen), findsOneWidget);

      unawaited(
        navigator.pushNamed('/signup/username', arguments: _usernameArgs),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SgUsernameScreen), findsOneWidget);

      unawaited(
        navigator.pushNamed(
          '/signup/age',
          arguments: SgAgeArgs(account: testSignupAccount()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SgAgeGateScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
