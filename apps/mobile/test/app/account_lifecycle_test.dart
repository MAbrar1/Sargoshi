// @summary Widget tests for account lifecycle screens and alerts: welcome, secure setup, data request, delete account, inactive account, alert sheets, ALR-04 and ALR-12 banner.
// SG:SCR-001 SG:SCR-006 SG:SCR-021 SG:SCR-022 SG:SCR-023
// SG:ACC-05 SG:ACC-15 SG:ACC-18 SG:STA-08 SG:STA-09 SG:STC-13
// SG:ALR-01 SG:ALR-03 SG:ALR-04 SG:ALR-07 SG:ALR-12
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_account_lifecycle.dart';
import 'package:sargoshi/data/sg_contacts.dart';
import 'package:sargoshi/features/account/application/sg_account_lifecycle_providers.dart';
import 'package:sargoshi/features/account/presentation/data_request_screen.dart';
import 'package:sargoshi/features/account/presentation/delete_account_screen.dart';
import 'package:sargoshi/features/account/presentation/inactive_screen.dart';
import 'package:sargoshi/features/account/presentation/secure_setup_screen.dart';
import 'package:sargoshi/features/account/presentation/welcome_screen.dart';
import 'package:sargoshi/features/contacts/application/sg_contacts_providers.dart';
import 'package:sargoshi/features/contacts/presentation/contact_links_screen.dart';
import 'package:sargoshi/features/security/application/sg_account_security_providers.dart';
import 'package:sargoshi/features/security/presentation/security_alert_sheet.dart';
import 'package:sargoshi/shared/sg_bidi_text.dart';

import '../support/sg_account_lifecycle_test_support.dart';
import '../support/sg_account_security_test_support.dart';
import '../support/sg_profile_test_support.dart';
import '../support/sg_contacts_test_support.dart';

Finder _bidiText(String text) => find.byWidgetPredicate(
  (widget) => widget is SgBidiText && widget.text.contains(text),
);

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await _settle(tester);
}

Widget _placeholder(String keyName) =>
    Scaffold(key: Key(keyName), body: const SizedBox.shrink());

Map<String, WidgetBuilder> _routes() => <String, WidgetBuilder>{
  '/welcome': (_) => const SgWelcomeScreen(),
  '/setup': (_) => const SgSecureSetupScreen(),
  '/signup': (_) => _placeholder('sg-test-signup'),
  '/lock': (_) => _placeholder('sg-test-lock'),
  '/you/recovery': (_) => _placeholder('sg-test-recovery'),
  '/you/data-request': (_) => const SgDataRequestScreen(),
  '/you/delete': (_) => const SgDeleteAccountScreen(),
  '/security/inactive': (_) => const SgInactiveAccountScreen(),
  '/security': (_) => _placeholder('sg-test-security'),
  '/you/devices': (_) => _placeholder('sg-test-devices'),
};

List<Override> _lifecycleOverrides({
  FakeAccountLifecycleApi? api,
  FakeRecoveryVault? vault,
  SgDataExportService? exportService,
}) {
  final account = testIdentity(username: 'ali_123', displayName: 'Ali Raza');
  return <Override>[
    ...sgSecurityOverrides(account: account),
    sgAccountLifecycleApiProvider.overrideWithValue(
      api ?? FakeAccountLifecycleApi(),
    ),
    if (vault != null) sgRecoveryKeyVaultProvider.overrideWithValue(vault),
    if (exportService != null)
      sgDataExportServiceProvider.overrideWithValue(exportService),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('SCR-001 welcome has three pages, skip and get started', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgWelcomeScreen(),
        routes: _routes(),
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key('sg-welcome-page-0')), findsOneWidget);
    expect(_bidiText('Welcome to Sargoshi'), findsOneWidget);
    await _tap(tester, find.byKey(const Key('sg-welcome-primary')));
    expect(find.byKey(const Key('sg-welcome-page-1')), findsOneWidget);
    await _tap(tester, find.byKey(const Key('sg-welcome-primary')));
    expect(find.byKey(const Key('sg-welcome-page-2')), findsOneWidget);
    await _tap(tester, find.byKey(const Key('sg-welcome-primary')));
    expect(find.byKey(const Key('sg-setup-scaffold')), findsOneWidget);
  });

  testWidgets('SCR-001 welcome skip opens sign-up', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgWelcomeScreen(),
        routes: _routes(),
      ),
    );
    await _settle(tester);
    await _tap(tester, find.byKey(const Key('sg-welcome-skip')));
    expect(find.byKey(const Key('sg-test-signup')), findsOneWidget);
  });

  testWidgets('SCR-006 secure setup opens app lock and recovery, and skips', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgSecureSetupScreen(),
        routes: _routes(),
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key('sg-setup-vault')), findsOneWidget);
    await _tap(tester, find.byKey(const Key('sg-setup-app-lock-action')));
    expect(find.byKey(const Key('sg-test-lock')), findsOneWidget);
    Navigator.of(tester.element(find.byKey(const Key('sg-test-lock')))).pop();
    await _settle(tester);
    await _tap(tester, find.byKey(const Key('sg-setup-recovery-action')));
    expect(find.byKey(const Key('sg-test-recovery')), findsOneWidget);
    Navigator.of(tester.element(find.byKey(const Key('sg-test-recovery')))).pop();
    await _settle(tester);
    await _tap(tester, find.byKey(const Key('sg-setup-continue')));
    expect(find.byKey(const Key('sg-test-signup')), findsOneWidget);
  });

  testWidgets('SCR-022 data request needs a Recovery Kit phrase', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgDataRequestScreen(),
        routes: _routes(),
        overrides: _lifecycleOverrides(vault: FakeRecoveryVault(null)),
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key('sg-data-request-no-key')), findsOneWidget);
    expect(find.byKey(const Key('sg-data-request-action')), findsNothing);
    await _tap(
      tester,
      find.descendant(
        of: find.byKey(const Key('sg-data-request-no-key')),
        matching: find.byKey(const ValueKey('sg-alert-action')),
      ),
    );
    expect(find.byKey(const Key('sg-test-recovery')), findsOneWidget);
  });

  testWidgets('SCR-022 data request saves an encrypted archive with summary', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('sg_data_request_ui');
    addTearDown(() => dir.deleteSync(recursive: true));
    final api = FakeAccountLifecycleApi();
    final service = SgDataExportService(
      api: api,
      clockMs: () => 1700000000000,
      exportDirectory: () async => dir,
      seal: (phrase, payload) async => Uint8List.fromList(<int>[7, ...payload]),
    );
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgDataRequestScreen(),
        routes: _routes(),
        overrides: _lifecycleOverrides(
          api: api,
          vault: FakeRecoveryVault('alpha beta gamma'),
          exportService: service,
        ),
      ),
    );
    await _settle(tester);
    await tester.ensureVisible(find.byKey(const Key('sg-data-request-action')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('sg-data-request-action')));
    await tester.pump();
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      if (find
          .byKey(const Key('sg-data-request-result'))
          .evaluate()
          .isNotEmpty) {
        break;
      }
    }
    expect(find.byKey(const Key('sg-data-request-result')), findsOneWidget);
    expect(_bidiText('Linked devices: 2'), findsOneWidget);
    expect(_bidiText('Encrypted backup files: 1'), findsOneWidget);
    expect(_bidiText('Reports you submitted: 0'), findsOneWidget);
    expect(_bidiText('sargoshi-export-ali_123-1700000000000.sgar'), findsOneWidget);
    final files = dir.listSync().whereType<File>().toList();
    expect(files.length, 1);
    expect(files.single.lengthSync(), greaterThan(1));
  });

  testWidgets('SCR-023 delete account schedules deletion and cancel restores', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final api = FakeAccountLifecycleApi();
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgDeleteAccountScreen(),
        routes: _routes(),
        overrides: _lifecycleOverrides(api: api),
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key('sg-delete-list')), findsOneWidget);
    expect(find.byKey(const Key('sg-delete-export')), findsOneWidget);
    await _tap(tester, find.byKey(const Key('sg-delete-request')));
    expect(find.byKey(const Key('sg-delete-confirm-dialog')), findsOneWidget);
    await _tap(tester, find.byKey(const Key('sg-delete-confirm-action')));
    expect(api.deletionRequests, 1);
    expect(find.byKey(const Key('sg-delete-scheduled')), findsOneWidget);
    expect(find.byKey(const Key('sg-delete-cancel')), findsOneWidget);
    await _tap(tester, find.byKey(const Key('sg-delete-cancel')));
    expect(api.deletionCancels, 1);
    expect(find.byKey(const Key('sg-delete-list')), findsOneWidget);
    expect(find.byKey(const Key('sg-delete-notice')), findsOneWidget);
  });

  testWidgets('SCR-023 delete account export first opens data request', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgDeleteAccountScreen(),
        routes: _routes(),
        overrides: _lifecycleOverrides(vault: FakeRecoveryVault('one two')),
      ),
    );
    await _settle(tester);
    await _tap(tester, find.byKey(const Key('sg-delete-export')));
    expect(find.byKey(const Key('sg-data-request-scaffold')), findsOneWidget);
    expect(find.byKey(const Key('sg-delete-request')), findsNothing);
  });

  testWidgets('SCR-021 inactive account saves months and keeps alive', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final api = FakeAccountLifecycleApi();
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgInactiveAccountScreen(),
        routes: _routes(),
        overrides: _lifecycleOverrides(api: api),
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key('sg-inactive-option-0')), findsOneWidget);
    expect(find.byKey(const Key('sg-inactive-option-6')), findsOneWidget);
    expect(find.byKey(const Key('sg-inactive-option-12')), findsOneWidget);
    expect(find.byKey(const Key('sg-inactive-option-24')), findsOneWidget);
    expect(find.byKey(const Key('sg-inactive-keep-alive')), findsOneWidget);
    await _tap(tester, find.byKey(const Key('sg-inactive-option-6')));
    expect(api.setMonths, <int>[6]);
    expect(find.byKey(const Key('sg-inactive-notice')), findsOneWidget);
    await _tap(tester, find.byKey(const Key('sg-inactive-keep-alive')));
    expect(api.keepAliveCalls, 1);
    expect(_bidiText('Your account is active again'), findsOneWidget);
    await _tap(tester, find.byKey(const Key('sg-inactive-option-0')));
    expect(api.setMonths, <int>[6, 0]);
    expect(find.byKey(const Key('sg-inactive-keep-alive')), findsNothing);
    expect(_bidiText('Inactive account deletion is off'), findsOneWidget);
  });

  testWidgets('ALR-01 ALR-03 ALR-07 sheets open their review routes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final api = FakeAccountLifecycleApi();
    for (final alertId in <String>['ALR-01', 'ALR-03', 'ALR-07']) {
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  key: const Key('sg-open-alert'),
                  onPressed: () =>
                      showSgSecurityAlertSheet(context, alertId: alertId),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
          routes: _routes(),
          overrides: _lifecycleOverrides(api: api),
        ),
      );
      await _settle(tester);
      await _tap(tester, find.byKey(const Key('sg-open-alert')));
      expect(
        find.byKey(Key('sg-security-alert-sheet-$alertId')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('sg-security-alert-primary')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('sg-security-alert-secondary')),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(const Key('sg-security-alert-secondary')));
      expect(find.byKey(const Key('sg-test-security')), findsOneWidget);
    }
  });

  testWidgets('ALR-01 primary action opens devices and inactivity opens inactive', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    for (final entry in <(String, String?)>[
      ('ALR-01', 'sg-test-devices'),
      ('ALR-03', null),
      ('ALR-07', 'sg-test-security'),
      ('inactivity_reminder', 'sg-inactive-scaffold'),
    ]) {
      await tester.pumpWidget(
        sgSecurityTestApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  key: const Key('sg-open-alert'),
                  onPressed: () =>
                      showSgSecurityAlertSheet(context, alertId: entry.$1),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
          routes: _routes(),
          overrides: _lifecycleOverrides(),
        ),
      );
      await _settle(tester);
      await _tap(tester, find.byKey(const Key('sg-open-alert')));
      await _tap(tester, find.byKey(const Key('sg-security-alert-primary')));
      await _settle(tester);
      if (entry.$2 == null) {
        expect(find.byKey(const Key('sg-open-alert')), findsOneWidget);
      } else {
        expect(find.byKey(Key(entry.$2!)), findsOneWidget, reason: entry.$1);
      }
    }
  });

  testWidgets('ALR-12 contact links warns and rotates when the link expires soon', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final now = DateTime.now().millisecondsSinceEpoch;
    final api = FakeContactsApi()
      ..link = SgContactLink(
        active: true,
        schedule: 'weekly',
        rotatedAtMs: now - 5 * 24 * 60 * 60 * 1000,
        expiresAtMs: now + 24 * 60 * 60 * 1000,
        token: 'validtoken1234567890',
      );
    final service = testContactsService(api: api);
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgContactLinksScreen(),
        overrides: <Override>[
          ...sgSecurityOverrides(
            account: testIdentity(username: 'ali_123', displayName: 'Ali Raza'),
          ),
          sgContactsServiceProvider.overrideWithValue(service),
        ],
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key('sg-alr12-banner')), findsOneWidget);
    await _tap(
      tester,
      find.descendant(
        of: find.byKey(const Key('sg-alr12-banner')),
        matching: find.byKey(const ValueKey('sg-alert-action')),
      ),
    );
    expect(api.rotatedSchedules, isNotEmpty);
  });
}
