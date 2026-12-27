// @summary Journey tests for P06-S08: JNY-01 first-run welcome and secure setup, JNY-05 delete account with export first and undo, JNY-10 inactive account manager from Security centre, JNY-11 local alert log tiles and alert sheet.
// SG:JNY-01 SG:JNY-05 SG:JNY-10 SG:JNY-11
// SG:SCR-001 SG:SCR-006 SG:SCR-021 SG:SCR-022 SG:SCR-023
// SG:ALR-01 SG:ALR-03 SG:ALR-04 SG:ALR-07 SG:ALR-12 SG:ACC-18
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_account_lifecycle.dart';
import 'package:sargoshi/data/sg_database_health.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_providers.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_safe_mode.dart';
import 'package:sargoshi/features/account/application/sg_account_lifecycle_providers.dart';
import 'package:sargoshi/features/account/presentation/data_request_screen.dart';
import 'package:sargoshi/features/account/presentation/delete_account_screen.dart';
import 'package:sargoshi/features/account/presentation/inactive_screen.dart';
import 'package:sargoshi/features/account/presentation/secure_setup_screen.dart';
import 'package:sargoshi/features/account/presentation/welcome_screen.dart';
import 'package:sargoshi/features/security/application/sg_account_security_providers.dart';
import 'package:sargoshi/features/security/security_centre_screen.dart';
import 'package:sargoshi/shared/sg_bidi_text.dart';

import '../support/sg_account_lifecycle_test_support.dart';
import '../support/sg_account_security_test_support.dart';
import '../support/sg_profile_test_support.dart';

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

Finder _text(String fragment) => find.byWidgetPredicate(
  (widget) => widget is SgBidiText && widget.text.contains(fragment),
);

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
  '/security': (_) => const SgSecurityCentreScreen(),
};

List<Override> _accountOverrides({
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

  testWidgets('JNY-01 first run: welcome pages to secure setup to sign-up', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      sgSecurityTestApp(home: const SgWelcomeScreen(), routes: _routes()),
    );
    await _settle(tester);
    for (var page = 0; page < 3; page++) {
      await _tap(tester, find.byKey(const Key('sg-welcome-primary')));
    }
    expect(find.byKey(const Key('sg-setup-scaffold')), findsOneWidget);
    expect(find.byKey(const Key('sg-setup-app-lock')), findsOneWidget);
    expect(find.byKey(const Key('sg-setup-recovery')), findsOneWidget);
    expect(find.byKey(const Key('sg-setup-vault')), findsOneWidget);
    await _tap(tester, find.byKey(const Key('sg-setup-continue')));
    expect(find.byKey(const Key('sg-test-signup')), findsOneWidget);
  });

  testWidgets('JNY-05 export first, then delete with undo cancel', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('sg_jny05');
    addTearDown(() => dir.deleteSync(recursive: true));
    final api = FakeAccountLifecycleApi();
    final service = SgDataExportService(
      api: api,
      clockMs: () => 1700000000000,
      exportDirectory: () async => dir,
      seal: (phrase, payload) async => Uint8List.fromList(<int>[5, ...payload]),
    );
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgDeleteAccountScreen(),
        routes: _routes(),
        overrides: _accountOverrides(
          api: api,
          vault: FakeRecoveryVault('alpha beta gamma'),
          exportService: service,
        ),
      ),
    );
    await _settle(tester);
    await _tap(tester, find.byKey(const Key('sg-delete-export')));
    expect(find.byKey(const Key('sg-data-request-scaffold')), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const Key('sg-data-request-action')),
    );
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
    Navigator.of(
      tester.element(find.byKey(const Key('sg-data-request-scaffold'))),
    ).pop();
    await _settle(tester);
    await _tap(tester, find.byKey(const Key('sg-delete-request')));
    await _tap(tester, find.byKey(const Key('sg-delete-confirm-action')));
    expect(api.deletionRequests, 1);
    expect(find.byKey(const Key('sg-delete-scheduled')), findsOneWidget);
    await _tap(tester, find.byKey(const Key('sg-delete-cancel')));
    expect(api.deletionCancels, 1);
    expect(find.byKey(const Key('sg-delete-list')), findsOneWidget);
    expect(_text('Deletion cancelled'), findsOneWidget);
  });

  testWidgets('JNY-10 JNY-11 security centre alerts and inactive manager', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('sg_jny11');
    addTearDown(() => dir.deleteSync(recursive: true));
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: FileSgDatabaseKeyStore(dir),
      clockMs: () => 1700000000000,
    );
    addTearDown(() async {
      await tester.runAsync(runtime.dispose);
    });
    final api = FakeAccountLifecycleApi()
      ..alerts = <SgServerAlert>[
        const SgServerAlert(
          id: 'row-01',
          alertId: 'ALR-01',
          payload: <String, Object?>{},
          createdAtMs: 1700000000000,
        ),
        const SgServerAlert(
          id: 'row-03',
          alertId: 'ALR-03',
          payload: <String, Object?>{},
          createdAtMs: 1699999900000,
        ),
        const SgServerAlert(
          id: 'row-07',
          alertId: 'ALR-07',
          payload: <String, Object?>{},
          createdAtMs: 1699999800000,
        ),
        const SgServerAlert(
          id: 'row-12',
          alertId: 'inactivity_reminder',
          payload: <String, Object?>{'days_left': 7},
          createdAtMs: 1699999700000,
        ),
      ];
    late List<SgDatabaseAlert> storedAlerts;
    await tester.runAsync(() async {
      await runtime.start();
      await sgSyncServerAlerts(
        api: api,
        accessToken: 'at-1',
        runtime: runtime,
      );
      await sgRecordWrongPinAlert(runtime);
      storedAlerts = await runtime.allAlerts();
    });
    final safeMode = ValueNotifier<SgSafeModeSnapshot>(
      const SgSafeModeSnapshot.normal(),
    );
    addTearDown(safeMode.dispose);
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: SgSecurityCentreScreen(loader: () async => storedAlerts),
        routes: _routes(),
        overrides: <Override>[
          ..._accountOverrides(api: api),
          sgDatabaseRuntimeProvider.overrideWithValue(runtime),
          sgSafeModeProvider.overrideWithValue(safeMode),
        ],
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('sg-security-alert-ALR-01')), findsOneWidget);
    expect(find.byKey(const Key('sg-security-alert-ALR-03')), findsOneWidget);
    expect(find.byKey(const Key('sg-security-alert-ALR-04')), findsOneWidget);
    expect(find.byKey(const Key('sg-security-alert-ALR-07')), findsOneWidget);
    expect(
      find.byKey(const Key('sg-security-alert-inactivity_reminder')),
      findsOneWidget,
    );
    expect(_text('New device signed in'), findsOneWidget);
    expect(_text('Three wrong PINs'), findsOneWidget);
    expect(_text('Inactive account reminder'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const Key('sg-security-inactive-entry')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('sg-security-inactive-entry')));
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('sg-inactive-scaffold')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('sg-inactive-option-24')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('sg-inactive-option-24')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(api.setMonths, <int>[24]);
    await tester.ensureVisible(find.byKey(const Key('sg-inactive-keep-alive')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('sg-inactive-keep-alive')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(api.keepAliveCalls, 1);
  });
}
