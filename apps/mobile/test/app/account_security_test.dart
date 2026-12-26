// @summary Widget tests for the P06-S04/S06 account security screens: recovery key kit and quiz, recovery-key sign-in, passkeys and security keys, device list, details, QR linking and approval sheet, RTL and text scaling.
// SG:ACC-13 SG:ACC-20 SG:ACC-07 SG:STC-04 SG:STC-05 SG:STC-14 SG:SCR-008 SG:SCR-018 SG:ACC-03 SG:ACC-04 SG:ACC-12 SG:ACC-17 SG:ALR-18 SG:STC-06 SG:STC-07 SG:STC-12 SG:SCR-011 SG:SCR-012 SG:SCR-013 SG:SCR-014
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_account_security.dart';
import 'package:sargoshi/data/sg_device_linking.dart';
import 'package:sargoshi/features/security/presentation/device_detail_screen.dart';
import 'package:sargoshi/features/security/presentation/device_link_panel.dart';
import 'package:sargoshi/features/security/presentation/device_link_screen.dart';
import 'package:sargoshi/features/security/presentation/devices_screen.dart';
import 'package:sargoshi/features/security/presentation/passkey_screen.dart';
import 'package:sargoshi/features/security/presentation/recovery_key_screen.dart';
import 'package:sargoshi/features/security/presentation/recovery_signin_screen.dart';

import '../support/sg_account_security_test_support.dart';
import '../support/sg_app_lock_test_support.dart' show FakeAppLockPlatform;
import '../support/sg_profile_test_support.dart';
import '../support/sg_signup_test_support.dart' show FakeSignupStore;

Finder _field(String key) => find.descendant(
  of: find.byKey(Key(key)),
  matching: find.byType(EditableText),
);

String _fieldText(WidgetTester tester, String key) =>
    tester.widget<EditableText>(_field(key)).controller.text;

Future<void> _enter(WidgetTester tester, String key, String text) async {
  await tester.tap(_field(key));
  await tester.pump();
  tester.testTextInput.enterText(text);
  await tester.pump();
}

void _bigView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('SCR-008 recovery kit shows 24 words, QR, saves and prints', (
    tester,
  ) async {
    _bigView(tester);
    final store = FakeAccountSecurityStore();
    final api = FakeRecoverySignInApi();
    final platform = FakeIdentityPlatform();
    final service = FakeRecoveryKeyService();
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: SgRecoveryKeyScreen(
          nowMs: () => 1700000000000,
          captureKit: (_) async => Uint8List.fromList(<int>[1, 2, 3]),
        ),
        overrides: sgSecurityOverrides(
          store: store,
          service: service,
          api: api,
          identityPlatform: platform,
        ),
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key('sg-recovery-warning')), findsOneWidget);
    expect(find.byKey(const Key('sg-recovery-qr')), findsOneWidget);
    expect(find.byKey(const Key('sg-recovery-word-23')), findsOneWidget);
    expect(find.textContaining('abandon'), findsWidgets);

    await tester.tap(find.byKey(const Key('sg-recovery-save')));
    await tester.pump();
    await _settle(tester);
    expect(api.registeredTokens, <String>[testIdentity().accessToken]);
    expect(api.registeredVerifiers, <String>[
      'verifier-${testKitWords.join(' ').length}',
    ]);
    expect(platform.savedFilenames, <String>['sargoshi-recovery-kit.png']);
    expect(store.recovery.kitSavedAtMs, 1700000000000);
    expect(find.byKey(const Key('sg-recovery-notice')), findsOneWidget);

    await tester.tap(find.byKey(const Key('sg-recovery-print')));
    await _settle(tester);
    expect(platform.printedTitles, <String>['Recovery Kit']);
  });

  testWidgets('SCR-008 recovery quiz rejects wrong words and records pass', (
    tester,
  ) async {
    _bigView(tester);
    final store = FakeAccountSecurityStore();
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: SgRecoveryKeyScreen(
          nowMs: () => 1700000000001,
          quizIndices: const <int>[0, 1, 23],
        ),
        overrides: sgSecurityOverrides(store: store),
      ),
    );
    await _settle(tester);
    await tester.tap(find.byKey(const Key('sg-recovery-quiz-start')));
    await _settle(tester);
    await _enter(tester, 'sg-recovery-quiz-0', 'zoo');
    await _enter(tester, 'sg-recovery-quiz-1', 'abandon');
    await _enter(tester, 'sg-recovery-quiz-2', 'art');
    await tester.tap(find.byKey(const Key('sg-recovery-quiz-submit')));
    await _settle(tester);
    expect(find.byKey(const Key('sg-recovery-quiz-error')), findsOneWidget);
    expect(store.recovery.quizPassedAtMs, isNull);

    await _enter(tester, 'sg-recovery-quiz-0', 'abandon');
    await _settle(tester);
    // ignore: avoid_print
    print(
      'DBGQ q0=${_fieldText(tester, 'sg-recovery-quiz-0')} q1=${_fieldText(tester, 'sg-recovery-quiz-1')} q2=${_fieldText(tester, 'sg-recovery-quiz-2')}',
    );
    await tester.tap(find.byKey(const Key('sg-recovery-quiz-submit')));
    await _settle(tester);
    expect(store.recovery.quizPassedAtMs, 1700000000001);
    expect(find.byKey(const Key('sg-recovery-quiz-done')), findsOneWidget);
  });

  testWidgets('STC-05 recovery sign-in allow/disallow persists', (
    tester,
  ) async {
    _bigView(tester);
    final store = FakeAccountSecurityStore(
      recovery: const SgRecoveryState(kitSavedAtMs: 1, quizPassedAtMs: 2),
    );
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgRecoveryKeyScreen(),
        overrides: sgSecurityOverrides(store: store),
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key('sg-recovery-signin-open')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-recovery-signin-disallow')));
    await _settle(tester);
    expect(store.recovery.signInAllowed, isFalse);
    await tester.tap(find.byKey(const Key('sg-recovery-signin-allow')));
    await _settle(tester);
    expect(store.recovery.signInAllowed, isTrue);

    // Tap feedback must show within 100 ms (slice test requirement).
    await tester.pump();
    final watch = Stopwatch()..start();
    await tester.tap(find.byKey(const Key('sg-recovery-signin-disallow')));
    await tester.pump();
    watch.stop();
    // ignore: avoid_print
    print('SG_TAP_RESPONSE_MS recovery-disallow ${watch.elapsedMilliseconds}');
    expect(watch.elapsedMilliseconds, lessThan(100));
  });

  testWidgets('SCR-008 recovery shows offline, permission and error states', (
    tester,
  ) async {
    _bigView(tester);
    final store = FakeAccountSecurityStore();
    final api = FakeRecoverySignInApi();
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: SgRecoveryKeyScreen(
          captureKit: (_) async => Uint8List.fromList(<int>[1]),
        ),
        overrides: sgSecurityOverrides(store: store, api: api),
      ),
    );
    await _settle(tester);
    api.registerError = const SgRecoveryAuthException(
      SgRecoveryAuthErrorKind.offline,
    );
    await tester.tap(find.byKey(const Key('sg-recovery-save')));
    await _settle(tester);
    expect(find.byKey(const Key('sg-recovery-offline')), findsOneWidget);
    api.registerError = const SgRecoveryAuthException(
      SgRecoveryAuthErrorKind.permissionDenied,
    );
    await tester.tap(find.byKey(const Key('sg-recovery-save')));
    await _settle(tester);
    expect(find.byKey(const Key('sg-recovery-permission')), findsOneWidget);
    api.registerError = StateError('boom');
    await tester.tap(find.byKey(const Key('sg-recovery-save')));
    await _settle(tester);
    expect(find.byKey(const Key('sg-recovery-error')), findsOneWidget);
  });

  testWidgets('SCR-008 recovery empty account and load error states', (
    tester,
  ) async {
    _bigView(tester);
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgRecoveryKeyScreen(),
        overrides: sgSecurityOverrides(accountLoader: () async => null),
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key('sg-recovery-state-empty')), findsOneWidget);
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgRecoveryKeyScreen(),
        overrides: sgSecurityOverrides(
          store: FakeAccountSecurityStore(loadError: Exception('nope')),
        ),
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key('sg-recovery-state-error')), findsOneWidget);
  });

  testWidgets(
    'ACC-13 recovery sign-in validates words, checksum and scans QR',
    (tester) async {
      _bigView(tester);
      final store = FakeAccountSecurityStore();
      final platform = FakePasskeyPlatform();
      final api = FakeRecoverySignInApi();
      final service = FakeRecoveryKeyService();
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: const SgRecoverySignInScreen(),
          overrides: sgSecurityOverrides(
            store: store,
            passkeyPlatform: platform,
            api: api,
            service: service,
          ),
        ),
      );
      await _settle(tester);
      await _enter(tester, 'sg-rsignin-identifier', 'ali@example.com');
      await _enter(tester, 'sg-rsignin-phrase', 'ab');
      await tester.pump();
      expect(find.byKey(const Key('sg-rsignin-suggestions')), findsOneWidget);
      await tester.tap(find.byKey(const Key('sg-rsignin-suggestion-0')));
      await _settle(tester);
      expect(_fieldText(tester, 'sg-rsignin-phrase'), 'abandon ');

      await _enter(
        tester,
        'sg-rsignin-phrase',
        'notaword ${testKitWords.skip(1).join(' ')}',
      );
      await tester.tap(find.byKey(const Key('sg-rsignin-submit')));
      await _settle(tester);
      expect(find.byKey(const Key('sg-rsignin-unknown-words')), findsOneWidget);
      expect(api.identifiers, isEmpty);

      await _enter(
        tester,
        'sg-rsignin-phrase',
        '${testKitWords.take(23).join(' ')} zoo',
      );
      await tester.tap(find.byKey(const Key('sg-rsignin-submit')));
      await _settle(tester);
      expect(
        find.text('Checksum looks wrong. Check the words.'),
        findsOneWidget,
      );
      expect(api.identifiers, isEmpty);

      platform.scanResult = 'not-a-kit';
      await tester.tap(find.byKey(const Key('sg-rsignin-scan')));
      await _settle(tester);
      expect(
        find.text('That QR code is not a Sargoshi Recovery Kit.'),
        findsOneWidget,
      );

      platform.scanResult = service.kitQrPayload(testKitWords);
      await tester.tap(find.byKey(const Key('sg-rsignin-scan')));
      await _settle(tester);
      expect(_fieldText(tester, 'sg-rsignin-phrase'), testKitWords.join(' '));
      expect(platform.scans, 2);
      await _settle(tester);
      expect(find.byKey(const Key('sg-rsignin-checksum-ok')), findsOneWidget);
      await tester.tap(find.byKey(const Key('sg-rsignin-submit')));
      await _settle(tester);
      expect(api.identifiers, <String>['ali@example.com']);
      expect(api.signedVerifiers, hasLength(1));
      expect(find.byKey(const Key('sg-rsignin-success')), findsOneWidget);
    },
  );

  testWidgets(
    'ACC-13 recovery sign-in blocked, offline, permission and fallback routes',
    (tester) async {
      _bigView(tester);
      final pushed = <RouteSettings>[];
      final platform = FakePasskeyPlatform();
      final api = FakeRecoverySignInApi();
      final store = FakeAccountSecurityStore(
        recovery: const SgRecoveryState(signInAllowed: false),
      );
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: const SgRecoverySignInScreen(),
          overrides: sgSecurityOverrides(
            store: store,
            passkeyPlatform: platform,
            api: api,
          ),
          pushedRoutes: pushed,
        ),
      );
      await _settle(tester);
      await tester.tap(find.byKey(const Key('sg-rsignin-submit')));
      await _settle(tester);
      expect(find.byKey(const Key('sg-rsignin-blocked')), findsOneWidget);

      store.recovery = const SgRecoveryState();
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: const SgRecoverySignInScreen(),
          overrides: sgSecurityOverrides(
            store: store,
            passkeyPlatform: platform,
            api: api,
          ),
          pushedRoutes: pushed,
        ),
      );
      await _settle(tester);
      await _enter(tester, 'sg-rsignin-identifier', 'a@b.c');
      await _enter(tester, 'sg-rsignin-phrase', testKitWords.join(' '));
      await _settle(tester);
      api.signInError = const SgRecoveryAuthException(
        SgRecoveryAuthErrorKind.offline,
      );
      await tester.tap(find.byKey(const Key('sg-rsignin-submit')));
      await _settle(tester);
      expect(find.byKey(const Key('sg-rsignin-offline')), findsOneWidget);

      api.signInError = const SgRecoveryAuthException(
        SgRecoveryAuthErrorKind.rateLimited,
        retryAfterSeconds: 30,
      );
      await tester.tap(find.byKey(const Key('sg-rsignin-submit')));
      await _settle(tester);
      expect(find.textContaining('30'), findsWidgets);

      platform.scanError = PlatformException(code: 'permission_denied');
      await tester.tap(find.byKey(const Key('sg-rsignin-scan')));
      await _settle(tester);
      expect(find.byKey(const Key('sg-rsignin-permission')), findsOneWidget);

      await tester.tap(find.byKey(const Key('sg-rsignin-code-fallback')));
      await _settle(tester);
      expect(pushed.last.name, '/signup');
    },
  );

  testWidgets(
    'SCR-018 passkeys empty, add passkey and security key with sheet',
    (tester) async {
      _bigView(tester);
      final passkeyApi = FakePasskeyApi();
      final platform = FakePasskeyPlatform();
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: SgPasskeyScreen(nowMs: () => 1700000000100),
          overrides: sgSecurityOverrides(
            passkeyApi: passkeyApi,
            passkeyPlatform: platform,
          ),
        ),
      );
      await _settle(tester);
      expect(find.text('No passkeys or security keys yet.'), findsOneWidget);
      expect(
        find.byKey(const Key('sg-passkeys-recovery-path')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('sg-passkeys-confirm-add')));
      await _settle(tester);
      expect(find.text('Enter a name for this key.'), findsOneWidget);

      await _enter(tester, 'sg-passkeys-name', 'Pixel phone');
      platform.createQueue.addAll(<String?>[
        testPasskeyResponse('pk-phone'),
        testPasskeyResponse('sk-key'),
      ]);
      await tester.tap(find.byKey(const Key('sg-passkeys-confirm-add')));
      await _settle(tester);
      expect(find.text('What is a passkey?'), findsOneWidget);
      expect(find.textContaining('fingerprint'), findsWidgets);
      await tester.tap(find.text('Continue'));
      await _settle(tester);
      expect(platform.createdRequests, hasLength(1));
      expect(platform.createdRequests.first, contains('server-challenge'));
      expect(platform.createdSecurityKey, <bool>[false]);
      expect(passkeyApi.records.single.name, 'Pixel phone');
      expect(passkeyApi.registeredKinds, <String>['passkey']);
      expect(find.text('Added.'), findsOneWidget);

      await _enter(tester, 'sg-passkeys-name', 'USB key');
      await tester.tap(find.byKey(const Key('sg-passkeys-kind-key')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('sg-passkeys-confirm-add')));
      await _settle(tester);
      expect(find.textContaining('USB-C'), findsWidgets);
      await tester.tap(find.text('Continue'));
      await _settle(tester);
      expect(platform.createdSecurityKey, <bool>[false, true]);
      expect(passkeyApi.records, hasLength(2));
      expect(passkeyApi.records.last.kind, SgPasskeyKind.securityKey);
      expect(passkeyApi.registeredKinds, <String>['passkey', 'securityKey']);
    },
  );

  testWidgets('SCR-018 passkeys test, sign in, remove and fallback routes', (
    tester,
  ) async {
    _bigView(tester);
    final pushed = <RouteSettings>[];
    final passkeyApi = FakePasskeyApi(
      records: const <SgPasskeyRecord>[
        SgPasskeyRecord(
          id: 'pk-1',
          name: 'Phone',
          kind: SgPasskeyKind.passkey,
          createdAtMs: 10,
        ),
        SgPasskeyRecord(
          id: 'sk-1',
          name: 'Key',
          kind: SgPasskeyKind.securityKey,
          createdAtMs: 20,
        ),
      ],
    );
    final platform = FakePasskeyPlatform();
    final link = FakeDeviceLinkService();
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: SgPasskeyScreen(nowMs: () => 1700000000200),
        overrides: sgSecurityOverrides(
          passkeyApi: passkeyApi,
          passkeyPlatform: platform,
          deviceLinkService: link,
        ),
        pushedRoutes: pushed,
      ),
    );
    await _settle(tester);
    expect(find.text('Never used'), findsNWidgets(2));

    await tester.tap(find.byKey(const Key('sg-passkey-test-sk-1')));
    await _settle(tester);
    expect(platform.assertedRequests, hasLength(1));
    expect(platform.assertedRequests.first, contains('server-test-challenge'));
    expect(platform.assertedSecurityKey, <bool>[true]);
    expect(find.text('Key test passed.'), findsOneWidget);
    expect(passkeyApi.records[1].testedAtMs, 1700000000500);

    await tester.tap(find.byKey(const Key('sg-passkeys-signin')));
    await _settle(tester);
    expect(platform.assertedRequests.last, contains('server-signin-challenge'));
    expect(link.startedTokens, <String>['rt_passkey_token']);
    expect(passkeyApi.signInUsernames, <String?>['ali_123']);
    expect(find.text('Passkey sign-in accepted.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sg-passkey-remove-pk-1')));
    await _settle(tester);
    expect(find.text('Remove this key?'), findsOneWidget);
    await tester.tap(find.text('Remove').last);
    await _settle(tester);
    expect(passkeyApi.removedIds, <String>['pk-1']);
    expect(passkeyApi.records.map((r) => r.id), <String>['sk-1']);
    expect(find.text('Key removed.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sg-passkeys-code-action')));
    await _settle(tester);
    expect(pushed.last.name, '/signup');
    Navigator.of(
      tester.element(find.byType(SgPasskeyScreen, skipOffstage: false)),
    ).pop();
    await _settle(tester);
    await tester.tap(find.byKey(const Key('sg-passkeys-recovery-action')));
    await _settle(tester);
    expect(pushed.last.name, '/signin/recovery');
  });

  testWidgets('SCR-018 passkeys unavailable and error states', (tester) async {
    _bigView(tester);
    final platform = FakePasskeyPlatform()..available = false;
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgPasskeyScreen(),
        overrides: sgSecurityOverrides(passkeyPlatform: platform),
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key('sg-passkeys-unavailable')), findsOneWidget);

    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgPasskeyScreen(),
        overrides: sgSecurityOverrides(accountLoader: () async => null),
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key('sg-passkeys-state-empty')), findsOneWidget);

    final working = FakePasskeyPlatform();
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgPasskeyScreen(),
        overrides: sgSecurityOverrides(passkeyPlatform: working),
      ),
    );
    await _settle(tester);
    await _enter(tester, 'sg-passkeys-name', 'Key');
    working.createError = PlatformException(code: 'passkey_permission_denied');
    await tester.tap(find.byKey(const Key('sg-passkeys-confirm-add')));
    await _settle(tester);
    await tester.tap(find.text('Continue'));
    await _settle(tester);
    expect(find.byKey(const Key('sg-passkeys-permission')), findsOneWidget);

    await tester.tap(find.byKey(const Key('sg-passkeys-whatis')));
    await _settle(tester);
    expect(find.text('What is a passkey?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await _settle(tester);

    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgPasskeyScreen(),
        overrides: sgSecurityOverrides(
          passkeyApi: FakePasskeyApi()..listError = Exception('x'),
        ),
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key('sg-passkeys-state-error')), findsOneWidget);
  });

  testWidgets('P06-S04 screens render in Urdu RTL at 200% with four themes', (
    tester,
  ) async {
    _bigView(tester);
    for (final themeId in <String>['dusk', 'amoled', 'hc-dark', 'hc-light']) {
      for (final entry in <String, Widget>{
        'recovery': SgRecoveryKeyScreen(
          captureKit: (_) async => Uint8List.fromList(<int>[1]),
        ),
        'signin': const SgRecoverySignInScreen(),
        'passkeys': SgPasskeyScreen(nowMs: () => 1700000000300),
      }.entries) {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          sgSecurityTestApp(
            home: entry.value,
            locale: const Locale('ur'),
            textScaler: const TextScaler.linear(2),
            themeId: themeId,
            overrides: sgSecurityOverrides(
              store: FakeAccountSecurityStore(
                recovery: const SgRecoveryState(
                  kitSavedAtMs: 1,
                  quizPassedAtMs: 2,
                ),
              ),
              passkeyApi: FakePasskeyApi(
                records: const <SgPasskeyRecord>[
                  SgPasskeyRecord(
                    id: 'pk-1',
                    name: 'فون',
                    kind: SgPasskeyKind.passkey,
                    createdAtMs: 1,
                    testedAtMs: 2,
                  ),
                ],
              ),
            ),
          ),
        );
        await _settle(tester);
        expect(tester.takeException(), isNull, reason: '${entry.key} $themeId');
        expect(
          find.byType(SgRecoveryKeyScreen).evaluate().length +
              find.byType(SgRecoverySignInScreen).evaluate().length +
              find.byType(SgPasskeyScreen).evaluate().length,
          1,
        );
        expect(find.bySemanticsLabel(RegExp(r'\S')), findsWidgets);
        expect(
          Directionality.of(tester.element(find.byType(Scaffold).first)),
          TextDirection.rtl,
        );
        semantics.dispose();
      }
    }
  });

  testWidgets('SCR-008 recovery kit uses stable stored words across visits', (
    tester,
  ) async {
    _bigView(tester);
    final service = FakeRecoveryKeyService()
      ..generated = <String>[for (var i = 0; i < 24; i++) 'zoo'];
    final vault = FakeRecoveryKeyVault(phrase: testKitWords.join(' '));
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: SgRecoveryKeyScreen(
          nowMs: () => 1700000000000,
          captureKit: (_) async => Uint8List.fromList(<int>[1]),
        ),
        overrides: sgSecurityOverrides(service: service, vault: vault),
      ),
    );
    await _settle(tester);
    expect(find.textContaining('abandon'), findsWidgets);
    expect(service.generateCalls, 0);
    expect(vault.saves, 0);

    final emptyVault = FakeRecoveryKeyVault();
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: SgRecoveryKeyScreen(
          nowMs: () => 1700000000000,
          captureKit: (_) async => Uint8List.fromList(<int>[1]),
        ),
        overrides: sgSecurityOverrides(
          service: FakeRecoveryKeyService(),
          vault: emptyVault,
        ),
      ),
    );
    await _settle(tester);
    expect(emptyVault.saves, 1);
    expect(emptyVault.phrase, testKitWords.join(' '));
  });

  testWidgets(
    'P06-S06 recovery sign-in links device, polls approval and saves account',
    (tester) async {
      _bigView(tester);
      final link = FakeDeviceLinkService()
        ..outcome = const SgLinkOutcome(
          status: SgLinkStatus.pending,
          matchCode: '🍎🌙⭐🔥',
        );
      final signupStore = FakeSignupStore();
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: const SgRecoverySignInScreen(),
          overrides: sgSecurityOverrides(
            deviceLinkService: link,
            signupStore: signupStore,
          ),
        ),
      );
      await _settle(tester);
      await _enter(tester, 'sg-rsignin-identifier', 'ali@example.com');
      await _enter(tester, 'sg-rsignin-phrase', testKitWords.join(' '));
      await tester.tap(find.byKey(const Key('sg-rsignin-submit')));
      await _settle(tester);
      expect(link.startedTokens, <String>['rt_recovery_token']);
      expect(find.byKey(const Key('sg-link-waiting')), findsOneWidget);
      expect(find.textContaining('🍎🌙⭐🔥'), findsOneWidget);
      expect(signupStore.saveAccountCalls, 0);

      link.outcome = const SgLinkOutcome(
        status: SgLinkStatus.approved,
        accountId: 'acct-linked',
        deviceId: 'dev-linked',
        username: 'linked_user',
        displayName: 'Linked User',
        accessToken: 'at_linked',
        refreshToken: 'rf_linked',
      );
      await tester.tap(find.byKey(const Key('sg-link-check')));
      await _settle(tester);
      expect(find.byKey(const Key('sg-rsignin-success')), findsOneWidget);
      expect(signupStore.saveAccountCalls, 1);
      expect(signupStore.savedAccount?.username, 'linked_user');
      expect(signupStore.savedAccount?.accountId, 'acct-linked');
      expect(signupStore.savedAccount?.accessToken, 'at_linked');
      expect(signupStore.savedAccount?.identitySecret, isNotEmpty);
    },
  );

  testWidgets('P06-S06 recovery sign-in denied state offers code fallback', (
    tester,
  ) async {
    _bigView(tester);
    final link = FakeDeviceLinkService()
      ..outcome = const SgLinkOutcome(status: SgLinkStatus.denied);
    final pushed = <RouteSettings>[];
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgRecoverySignInScreen(),
        overrides: sgSecurityOverrides(deviceLinkService: link),
        pushedRoutes: pushed,
      ),
    );
    await _settle(tester);
    await _enter(tester, 'sg-rsignin-identifier', 'ali@example.com');
    await _enter(tester, 'sg-rsignin-phrase', testKitWords.join(' '));
    await tester.tap(find.byKey(const Key('sg-rsignin-submit')));
    await _settle(tester);
    expect(find.byKey(const Key('sg-rsignin-denied')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-rsignin-code-fallback')));
    await _settle(tester);
    expect(pushed.last.name, '/signup');
  });

  testWidgets('SCR-018 passkey sign-in shows match code while waiting', (
    tester,
  ) async {
    _bigView(tester);
    final passkeyApi = FakePasskeyApi(
      records: const <SgPasskeyRecord>[
        SgPasskeyRecord(
          id: 'pk-1',
          name: 'Phone',
          kind: SgPasskeyKind.passkey,
          createdAtMs: 10,
        ),
      ],
    );
    final link = FakeDeviceLinkService()
      ..outcome = const SgLinkOutcome(
        status: SgLinkStatus.pending,
        matchCode: '🍎🌙⭐🔥',
      );
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgPasskeyScreen(),
        overrides: sgSecurityOverrides(
          passkeyApi: passkeyApi,
          deviceLinkService: link,
        ),
      ),
    );
    await _settle(tester);
    await tester.tap(find.byKey(const Key('sg-passkeys-signin')));
    await _settle(tester);
    expect(link.startedTokens, <String>['rt_passkey_token']);
    expect(find.byKey(const Key('sg-link-waiting')), findsOneWidget);
    expect(find.textContaining('🍎🌙⭐🔥'), findsOneWidget);

    link.outcome = const SgLinkOutcome(
      status: SgLinkStatus.approved,
      accountId: 'acct-linked',
      deviceId: 'dev-linked',
      username: 'linked_user',
      displayName: 'Linked User',
      accessToken: 'at_linked',
      refreshToken: 'rf_linked',
    );
    await tester.tap(find.byKey(const Key('sg-link-check')));
    await _settle(tester);
    expect(find.text('Passkey sign-in accepted.'), findsOneWidget);
    expect(find.byKey(const Key('sg-link-waiting')), findsNothing);
  });

  testWidgets('P06-S06 devices screen approves and denies pending requests', (
    tester,
  ) async {
    _bigView(tester);
    final link = FakeDeviceLinkService()
      ..approvals = const <SgPendingApproval>[
        SgPendingApproval(
          approvalId: 'approval-1',
          deviceId: 'dev-new-1',
          deviceName: 'New phone',
          matchCode: '🍎🌙⭐🔥',
          signals: <String>['recent_code_request'],
          createdAtMs: 1,
          expiresAtMs: 2,
        ),
        SgPendingApproval(
          approvalId: 'approval-2',
          deviceId: 'dev-new-2',
          deviceName: 'Tablet',
          matchCode: '🌊🍀🔔🐢',
          signals: <String>[],
          createdAtMs: 3,
          expiresAtMs: 4,
        ),
      ];
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgDevicesScreen(),
        overrides: sgSecurityOverrides(account: testIdentity(username: 'trusted'), deviceLinkService: link),
      ),
    );
    await _settle(tester);
    expect(find.text('New phone'), findsOneWidget);
    expect(find.textContaining('🍎🌙⭐🔥'), findsOneWidget);
    expect(
      find.textContaining('A sign-in code was requested'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('sg-device-scam-approval-1')), findsOneWidget);
    expect(find.byKey(const Key('sg-devices-security-caption')), findsOneWidget);

    await tester.tap(find.byKey(const Key('sg-device-approve-approval-1')));
    await _settle(tester);
    expect(link.decidedApprovalIds, <String>['approval-1']);
    expect(link.decisions, <bool>[true]);
    expect(link.decidedAccessTokens, <String>['at_secret_token']);
    expect(find.byKey(const Key('sg-devices-notice')), findsOneWidget);
    expect(find.text('New phone'), findsNothing);

    await tester.tap(find.byKey(const Key('sg-device-deny-approval-2')));
    await _settle(tester);
    expect(link.decidedApprovalIds, <String>['approval-1', 'approval-2']);
    expect(link.decisions, <bool>[true, false]);
    expect(find.text('Tablet'), findsNothing);
    expect(find.byKey(const Key('sg-devices-empty')), findsOneWidget);
  });

  const tablet = SgDeviceRecord(
    id: 'dev-tab',
    name: 'Old tablet',
    platform: 'android',
    appVersion: '0.1.0',
    health: 'healthy',
    isCurrent: false,
    lastActiveAtMs: 1700000000000,
    lastIpClass: 'local_network',
    locationClass: 'home_region',
    createdAtMs: 1690000000000,
  );
  const currentPhone = SgDeviceRecord(
    id: 'dev-me',
    name: 'My phone',
    platform: 'android',
    appVersion: '0.1.0',
    health: 'current',
    isCurrent: true,
    lastActiveAtMs: 1700000000000,
    lastIpClass: 'local_network',
    locationClass: 'home_region',
    createdAtMs: 1680000000000,
  );

  testWidgets('P06-S06 device list shows health and opens link screen', (
    tester,
  ) async {
    _bigView(tester);
    final link = FakeDeviceLinkService()
      ..devices = const <SgDeviceRecord>[currentPhone, tablet];
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgDevicesScreen(),
        overrides: sgSecurityOverrides(
          account: testIdentity(username: 'trusted'),
          deviceLinkService: link,
        ),
        routes: <String, WidgetBuilder>{
          '/you/devices/link': (_) => const SgDeviceLinkScreen(),
        },
      ),
    );
    await _settle(tester);
    expect(find.text('Linked devices'), findsOneWidget);
    expect(find.text('Old tablet'), findsOneWidget);
    expect(find.text('This phone'), findsOneWidget);
    expect(find.text('Healthy'), findsOneWidget);
    expect(find.byKey(const Key('sg-device-health-dev-tab')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-devices-link-action')));
    await _settle(tester);
    expect(find.byKey(const Key('sg-device-link-scaffold')), findsOneWidget);
  });

  testWidgets('P06-S06 device detail renames and signs out a device', (
    tester,
  ) async {
    _bigView(tester);
    final link = FakeDeviceLinkService()
      ..devices = const <SgDeviceRecord>[currentPhone, tablet];
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgDeviceDetailScreen(deviceId: 'dev-tab', initial: tablet),
        overrides: sgSecurityOverrides(
          account: testIdentity(username: 'trusted'),
          deviceLinkService: link,
        ),
      ),
    );
    await _settle(tester);
    await tester.enterText(
      find.byKey(const Key('sg-device-rename-field')),
      'Kitchen tablet',
    );
    await tester.tap(find.byKey(const Key('sg-device-rename-save')));
    await _settle(tester);
    expect(link.renamedDeviceIds, <String>['dev-tab']);
    expect(link.renamedNames, <String>['Kitchen tablet']);
    expect(find.byKey(const Key('sg-device-detail-notice')), findsOneWidget);

    await tester.tap(find.byKey(const Key('sg-device-revoke')));
    await _settle(tester);
    await tester.tap(find.byKey(const Key('sg-device-confirm-revoke')));
    await _settle(tester);
    expect(link.revokedDeviceIds, <String>['dev-tab']);
  });

  testWidgets('P06-S06 device detail requests remote wipe and one-tap not-me', (
    tester,
  ) async {
    _bigView(tester);
    final link = FakeDeviceLinkService()
      ..devices = const <SgDeviceRecord>[currentPhone, tablet];
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgDeviceDetailScreen(deviceId: 'dev-tab', initial: tablet),
        overrides: sgSecurityOverrides(
          account: testIdentity(username: 'trusted'),
          deviceLinkService: link,
        ),
      ),
    );
    await _settle(tester);
    await tester.tap(find.byKey(const Key('sg-device-wipe')));
    await _settle(tester);
    await tester.tap(find.byKey(const Key('sg-device-confirm-wipe')));
    await _settle(tester);
    expect(link.wipedDeviceIds, <String>['dev-tab']);
    expect(link.wipeRequestedBy, <String>['dev-1']);
    expect(find.text('Remote wipe queued.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sg-device-not-me')));
    await _settle(tester);
    expect(link.revokedDeviceIds, <String>['dev-tab']);
    expect(link.wipedDeviceIds, <String>['dev-tab', 'dev-tab']);
  });

  testWidgets(
    'P06-S06 QR scan matches a pending request and approves with biometrics',
    (tester) async {
      _bigView(tester);
      final appLock = FakeAppLockPlatform();
      final link = FakeDeviceLinkService()
        ..approvals = const <SgPendingApproval>[
          SgPendingApproval(
            approvalId: 'approval-qr',
            deviceId: 'dev-new-qr',
            deviceName: 'New tablet',
            matchCode: '🌊🍀🔔🐢',
            signals: <String>['active_call'],
            createdAtMs: 1,
            expiresAtMs: 2,
            platform: 'android',
            locationClass: 'new_region',
          ),
        ];
      final passkey = FakePasskeyPlatform()
        ..scanResult = 'sargoshi://device-link/v1?approval_id=approval-qr';
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: const SgDeviceLinkScreen(),
          appLockPlatform: appLock,
          overrides: sgSecurityOverrides(
            account: testIdentity(username: 'trusted'),
            deviceLinkService: link,
            passkeyPlatform: passkey,
          ),
        ),
      );
      await _settle(tester);
      await tester.tap(find.byKey(const Key('sg-device-link-scan')));
      await _settle(tester);
      expect(passkey.scans, 1);
      expect(find.byKey(const Key('sg-approval-sheet')), findsOneWidget);
      expect(find.byKey(const Key('sg-approval-sheet-scam')), findsOneWidget);
      expect(
        find.textContaining('This request arrived during a call.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('sg-approval-sheet-approve')));
      await _settle(tester);
      expect(appLock.authenticateCalls, 1);
      expect(link.decidedApprovalIds, <String>['approval-qr']);
      expect(link.decisions, <bool>[true]);
      expect(find.text('Device approved.'), findsOneWidget);
    },
  );

  testWidgets(
    'P06-S06 QR scan rejects invalid payloads and declines failed biometrics',
    (tester) async {
      _bigView(tester);
      final appLock = FakeAppLockPlatform()..authenticateResult = false;
      final link = FakeDeviceLinkService()
        ..approvals = const <SgPendingApproval>[
          SgPendingApproval(
            approvalId: 'approval-qr',
            deviceId: 'dev-new-qr',
            deviceName: 'New tablet',
            matchCode: '🌊🍀🔔🐢',
            signals: <String>[],
            createdAtMs: 1,
            expiresAtMs: 2,
          ),
        ];
      final passkey = FakePasskeyPlatform()
        ..scanResult = 'https://example.test/nope';
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: const SgDeviceLinkScreen(),
          appLockPlatform: appLock,
          overrides: sgSecurityOverrides(
            account: testIdentity(username: 'trusted'),
            deviceLinkService: link,
            passkeyPlatform: passkey,
          ),
        ),
      );
      await _settle(tester);
      await tester.tap(find.byKey(const Key('sg-device-link-scan')));
      await _settle(tester);
      expect(
        find.text('This QR code is not a Sargoshi device link.'),
        findsOneWidget,
      );
      passkey.scanResult = 'sargoshi://device-link/v1?approval_id=approval-qr';
      await tester.tap(find.byKey(const Key('sg-device-link-scan')));
      await _settle(tester);
      expect(find.byKey(const Key('sg-approval-sheet')), findsOneWidget);
      await tester.tap(find.byKey(const Key('sg-approval-sheet-approve')));
      await _settle(tester);
      expect(appLock.authenticateCalls, 1);
      expect(link.decisions, isEmpty);
    },
  );


  testWidgets('P06-S06 link panel shows QR and 24-hour countdown without another device', (
    tester,
  ) async {
    _bigView(tester);
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const Scaffold(
          body: SingleChildScrollView(
            child: SgDeviceLinkPanel(
              matchCode: '🍎🌙⭐🔥',
              approvalId: 'approval-qr',
              expiresAtMs: 1700086400000,
              nowMs: 1700000000000,
            ),
          ),
        ),
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key('sg-link-qr')), findsOneWidget);
    expect(find.byKey(const Key('sg-link-countdown')), findsOneWidget);
    expect(find.byKey(const Key('sg-link-qr')), findsOneWidget);
  });
}
