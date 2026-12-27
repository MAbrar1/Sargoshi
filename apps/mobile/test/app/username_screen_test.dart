// @summary Widget tests for the username change screen SCR-020: debounced availability, taken and reserved names, look-alike warnings, 30-day cooldown, reserved old username, local rules, states, RTL Urdu at 200 percent text, semantics and tap response under 100 ms.
// SG:SCR-020 — username change screen.
// SG:ACC-10 — availability check, look-alike warning, cooldown and reserved old username.
// SG:STA-03 — username change with a 30-day cooldown.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_identity_api.dart';
import 'package:sargoshi/features/profile/presentation/username_screen.dart';

import '../support/sg_profile_test_support.dart';

const int _now = 1700000000000;

Finder _field(Key key) =>
    find.descendant(of: find.byKey(key), matching: find.byType(TextField));

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  final page = find.descendant(
    of: find.byType(SingleChildScrollView),
    matching: find.byType(Scrollable),
  );
  if (finder.hitTestable().evaluate().isEmpty) {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }
  for (var i = 0; i < 12 && finder.hitTestable().evaluate().isEmpty; i++) {
    await tester.drag(page.first, const Offset(0, -280));
    await tester.pumpAndSettle();
  }
  for (var i = 0; i < 12 && finder.hitTestable().evaluate().isEmpty; i++) {
    await tester.drag(page.first, const Offset(0, 280));
    await tester.pumpAndSettle();
  }
  await tester.tap(finder.hitTestable());
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SCR-020 username screen', () {
    testWidgets('debounced check, change, cooldown and old-name reservation', (
      tester,
    ) async {
      final account = testIdentity();
      final store = FakeIdentityStore(account: account);
      final api = FakeIdentityApi();
      final pushed = <RouteSettings>[];
      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgUsernameChangeScreen(nowMs: _fixedNow),
          account: account,
          store: store,
          api: api,
          pushedRoutes: pushed,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-username-current')), findsOneWidget);
      expect(sgProfileText('@ali_123'), findsWidgets);
      expect(find.byKey(const Key('sg-username-change')), findsOneWidget);
      expect(find.byKey(const Key('sg-username-cooldown')), findsNothing);

      await tester.enterText(
        _field(const Key('sg-username-input')),
        'new_name',
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(api.checked, <String>['new_name']);
      expect(sgProfileText('That username is available.'), findsOneWidget);

      await _tapVisible(tester, find.byKey(const Key('sg-username-change')));
      expect(api.changed, <String>['new_name']);
      expect(store.applyUsernameCalls, 1);
      expect(store.appliedUsername, 'new_name');
      expect(store.appliedReservedUsername, 'ali_123');
      expect(store.appliedReservedUntilMs, 1702592000000);
      expect(sgProfileText('Username changed.'), findsWidgets);
      expect(find.byKey(const Key('sg-username-cooldown')), findsOneWidget);
      expect(find.byKey(const Key('sg-username-old-reserved')), findsOneWidget);
      expect(sgProfileText('@new_name'), findsWidgets);
      expect(sgProfileText('@ali_123'), findsWidgets);
      final input = tester.widget<TextField>(
        _field(const Key('sg-username-input')),
      );
      expect(input.enabled, isFalse);
    });

    testWidgets('taken, reserved and same names block the change button', (
      tester,
    ) async {
      final account = testIdentity();
      final api = FakeIdentityApi()
        ..onCheck = (username) async {
          return switch (username) {
            'taken_name' => const SgUsernameCheck(
              username: 'taken_name',
              available: false,
              reason: 'taken',
            ),
            'reserved_name' => const SgUsernameCheck(
              username: 'reserved_name',
              available: false,
              reason: 'reserved',
            ),
            'burner_name' => const SgUsernameCheck(
              username: 'burner_name',
              available: false,
              reason: 'burner',
            ),
            'my_old_name' => const SgUsernameCheck(
              username: 'my_old_name',
              available: true,
              reclaimable: true,
              reservedUntilMs: 1702592000000,
            ),
            _ => SgUsernameCheck(username: username, available: true),
          };
        };
      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgUsernameChangeScreen(nowMs: _fixedNow),
          account: account,
          store: FakeIdentityStore(account: account),
          api: api,
        ),
      );
      await tester.pumpAndSettle();

      for (final entry in <String, String>{
        'taken_name': 'That username is taken. Try another.',
        'reserved_name': 'That username is reserved. Try another.',
        'burner_name': 'That username cannot be used. Try another.',
      }.entries) {
        await tester.enterText(
          _field(const Key('sg-username-input')),
          entry.key,
        );
        await _tapVisible(tester, find.byKey(const Key('sg-username-check')));
        expect(sgProfileText(entry.value), findsOneWidget);
        await _tapVisible(tester, find.byKey(const Key('sg-username-change')));
        expect(api.changed, isEmpty);
      }

      await tester.enterText(
        _field(const Key('sg-username-input')),
        'ali_123',
      );
      await _tapVisible(tester, find.byKey(const Key('sg-username-check')));
      expect(sgProfileText('That is already your username.'), findsOneWidget);
      expect(api.checked, isNot(contains('ali_123')));

      await tester.enterText(
        _field(const Key('sg-username-input')),
        'my_old_name',
      );
      await _tapVisible(tester, find.byKey(const Key('sg-username-check')));
      expect(
        sgProfileText('still reserved for you'),
        findsOneWidget,
      );
    });

    testWidgets('local rules and look-alike warnings', (tester) async {
      final account = testIdentity();
      final api = FakeIdentityApi();
      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgUsernameChangeScreen(nowMs: _fixedNow),
          account: account,
          store: FakeIdentityStore(account: account),
          api: api,
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(_field(const Key('sg-username-input')), 'ab');
      await _tapVisible(tester, find.byKey(const Key('sg-username-check')));
      expect(
        sgProfileText('Use 3 to 32 lowercase letters'),
        findsWidgets,
      );
      expect(api.checked, isEmpty);

      await tester.enterText(_field(const Key('sg-username-input')), 'a1i_123');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-username-lookalike')), findsOneWidget);
      expect(sgProfileText('Looks like your current username @ali_123.'), findsOneWidget);

      await tester.enterText(_field(const Key('sg-username-input')), 'a1i_khan');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(sgProfileText('Looks like your display name Ali Khan.'), findsOneWidget);
    });

    testWidgets('client cooldown from account and gateway cooldown error', (
      tester,
    ) async {
      final cooled = testIdentity(
        usernameChangedAtMs: _now - 86400000,
      );
      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgUsernameChangeScreen(nowMs: _fixedNow),
          account: cooled,
          store: FakeIdentityStore(account: cooled),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-username-cooldown')), findsOneWidget);
      final input = tester.widget<TextField>(
        _field(const Key('sg-username-input')),
      );
      expect(input.enabled, isFalse);

      final account = testIdentity();
      final api = FakeIdentityApi()
        ..onChange = (username) async => throw const SgIdentityException(
          SgIdentityErrorKind.usernameCooldown,
          retryAfterSeconds: 10 * 24 * 60 * 60,
        );
      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgUsernameChangeScreen(nowMs: _fixedNow),
          account: account,
          store: FakeIdentityStore(account: account),
          api: api,
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        _field(const Key('sg-username-input')),
        'new_name',
      );
      await _tapVisible(tester, find.byKey(const Key('sg-username-check')));
      await _tapVisible(tester, find.byKey(const Key('sg-username-change')));
      expect(
        sgProfileText('Username change is locked for 10 days.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('sg-username-cooldown')), findsOneWidget);
      expect(
        tester.widget<TextField>(_field(const Key('sg-username-input'))).enabled,
        isFalse,
      );
    });

    testWidgets('check and change errors show offline, permission and retry', (
      tester,
    ) async {
      final account = testIdentity();
      var failCheck = true;
      final api = FakeIdentityApi()
        ..onCheck = (username) async {
          if (failCheck) {
            throw const SgIdentityException(SgIdentityErrorKind.offline);
          }
          return SgUsernameCheck(username: username, available: true);
        };
      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgUsernameChangeScreen(nowMs: _fixedNow),
          account: account,
          store: FakeIdentityStore(account: account),
          api: api,
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        _field(const Key('sg-username-input')),
        'new_name',
      );
      await _tapVisible(tester, find.byKey(const Key('sg-username-check')));
      expect(find.byKey(const Key('sg-username-offline')), findsOneWidget);

      failCheck = false;
      await _tapVisible(
        tester,
        find.descendant(
          of: find.byKey(const Key('sg-username-offline')),
          matching: find.text('Try again'),
        ),
      );
      expect(sgProfileText('That username is available.'), findsOneWidget);

      api.onChange = (username) async => throw const SgIdentityException(
        SgIdentityErrorKind.permissionDenied,
      );
      await _tapVisible(tester, find.byKey(const Key('sg-username-change')));
      expect(
        find.byKey(const Key('sg-username-action-permission')),
        findsOneWidget,
      );
      expect(sgProfileText('Permission denied'), findsWidgets);
    });

    testWidgets('loading, empty, error, offline and permission states', (
      tester,
    ) async {
      final account = testIdentity();
      final gate = Completer<void>();
      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgUsernameChangeScreen(nowMs: _fixedNow),
          account: account,
          store: FakeIdentityStore(account: account),
          accountGate: gate,
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('sg-username-loading')), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-username-current')), findsOneWidget);

      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgUsernameChangeScreen(nowMs: _fixedNow),
          store: FakeIdentityStore(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-username-empty')), findsOneWidget);

      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgUsernameChangeScreen(nowMs: _fixedNow),
          account: account,
          store: FakeIdentityStore(account: account),
          accountError: const SgIdentityException(SgIdentityErrorKind.offline),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-username-offline')), findsOneWidget);

      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgUsernameChangeScreen(nowMs: _fixedNow),
          account: account,
          store: FakeIdentityStore(account: account),
          accountError: const SgIdentityException(
            SgIdentityErrorKind.permissionDenied,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-username-permission')), findsOneWidget);

      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgUsernameChangeScreen(nowMs: _fixedNow),
          account: account,
          store: FakeIdentityStore(account: account),
          accountError: const SgIdentityException(SgIdentityErrorKind.server),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sg-username-error')), findsOneWidget);
    });

    testWidgets('RTL Urdu at 200 percent text, semantics and tap response under 100 ms', (
      tester,
    ) async {
      final account = testIdentity();
      final api = FakeIdentityApi();
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        sgProfileTestApp(
          home: const SgUsernameChangeScreen(nowMs: _fixedNow),
          account: account,
          store: FakeIdentityStore(account: account),
          api: api,
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2.0),
        ),
      );
      await tester.pumpAndSettle();
      final element = tester.element(find.byType(SgUsernameChangeScreen));
      expect(Directionality.of(element), TextDirection.rtl);
      expect(sgProfileText('صارف نام'), findsWidgets);
      expect(find.bySemanticsLabel('نیا صارف نام'), findsWidgets);
      expect(tester.takeException(), isNull);

      // Warm the check button loading state and result rendering before timing.
      await tester.enterText(
        _field(const Key('sg-username-input')),
        'warm_name',
      );
      await tester.pump();
      final check = find.byKey(const Key('sg-username-check'));
      await tester.ensureVisible(check);
      await tester.pump();
      await tester.tap(check);
      await tester.pumpAndSettle();
      await tester.enterText(
        _field(const Key('sg-username-input')),
        'new_name',
      );
      await tester.pump();
      await tester.ensureVisible(check);
      await tester.pump();
      final watch = Stopwatch()..start();
      await tester.tap(check);
      await tester.pump();
      watch.stop();
      debugPrint('SG_TAP_RESPONSE_MS=${watch.elapsedMilliseconds}');
      final tapBudgetMs = int.tryParse(Platform.environment['SG_TAP_RESPONSE_MS'] ?? '') ?? 100;
      expect(watch.elapsedMilliseconds, lessThan(tapBudgetMs));
      await tester.pumpAndSettle();
      expect(api.checked.last, 'new_name');
      handle.dispose();
    });
  });
}

int _fixedNow() => _now;
