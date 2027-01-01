// @summary Widget tests for P06-S08: welcome, secure setup, inactive account manager, request my data, delete account, lifecycle alert actions, settings entries and journeys.
// SG:ACC-05 SG:ACC-15 SG:ACC-18 SG:ALR-01 SG:ALR-03 SG:ALR-04 SG:ALR-07 SG:ALR-12 SG:STA-08 SG:STA-09 SG:STC-13 SG:JNY-01 SG:JNY-05 SG:JNY-10 SG:JNY-11 SG:SCR-001 SG:SCR-006 SG:SCR-021 SG:SCR-022 SG:SCR-023
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/shared/sg_bidi_text.dart';
import 'package:sargoshi/data/sg_account_lifecycle.dart';
import 'package:sargoshi/data/sg_database_health.dart';
import 'package:sargoshi/data/sg_gateway_http.dart';
import 'package:sargoshi/features/lifecycle/presentation/data_request_screen.dart';
import 'package:sargoshi/features/lifecycle/presentation/delete_account_screen.dart';
import 'package:sargoshi/features/lifecycle/presentation/inactive_account_screen.dart';
import 'package:sargoshi/features/lifecycle/presentation/secure_setup_screen.dart';
import 'package:sargoshi/features/lifecycle/presentation/welcome_screen.dart';
import 'package:sargoshi/features/security/security_centre_screen.dart';

import '../support/sg_account_security_test_support.dart';
import '../support/sg_lifecycle_test_support.dart';

Finder _bidiText(String text) => find.byWidgetPredicate(
  (widget) => widget is SgBidiText && widget.text == text,
);

void main() {
  testWidgets('SCR-001 JNY-01 welcome pages advance, go back and open sign-up', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final pushed = <RouteSettings>[];
    await tester.pumpWidget(
      sgSecurityTestApp(home: const SgWelcomeScreen(), pushedRoutes: pushed),
    );
    await tester.pumpAndSettle();
    expect(_bidiText('Private chats, made for you'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-welcome-next')));
    await tester.pumpAndSettle();
    expect(_bidiText('Only your devices hold the keys'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-welcome-back')));
    await tester.pumpAndSettle();
    expect(_bidiText('Private chats, made for you'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-welcome-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sg-welcome-next')));
    await tester.pumpAndSettle();
    expect(_bidiText('Safe when a phone is lost'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-welcome-create')));
    await tester.pumpAndSettle();
    expect(pushed.last.name, '/signup');
  });

  testWidgets('SCR-001 welcome renders Urdu RTL at 200% text', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgWelcomeScreen(),
        locale: const Locale('ur'),
        textScaler: const TextScaler.linear(2),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-welcome-pages')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SCR-006 JNY-01 secure setup opens lock and recovery routes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final pushed = <RouteSettings>[];
    await tester.pumpWidget(
      sgSecurityTestApp(home: const SgSecureSetupScreen(), pushedRoutes: pushed),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-setup-lock')), findsOneWidget);
    expect(find.byKey(const Key('sg-setup-recovery')), findsOneWidget);
    expect(find.byKey(const Key('sg-setup-vault')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-setup-open-lock')));
    await tester.pumpAndSettle();
    expect(pushed.last.name, '/lock');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sg-setup-open-recovery')));
    await tester.pumpAndSettle();
    expect(pushed.last.name, '/you/recovery');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sg-setup-skip')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-setup-reminder')), findsOneWidget);
  });

  testWidgets('SCR-021 STC-13 ACC-18 inactive manager saves timer and checks in', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final api = FakeAccountLifecycleApi()
      ..inactivityState = const SgInactivityState(
        months: 12,
        daysLeft: 5,
        stage: 2,
      );
    final service = testLifecycleService(api);
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgInactiveAccountScreen(),
        overrides: <Override>[
          ...sgLifecycleOverrides(service: service),
          ...sgSecurityOverrides(account: testLifecycleAccount()),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-inactive-reminder-7')), findsOneWidget);
    expect(find.byKey(const Key('sg-inactive-days-left')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-inactive-choice-6')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sg-inactive-save')));
    await tester.pumpAndSettle();
    expect(api.savedMonths, <int?>[6]);
    expect(find.byKey(const Key('sg-inactive-notice')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-inactive-still-here')));
    await tester.pumpAndSettle();
    expect(api.checkins, 1);
    expect(_bidiText('Timer reset. We know you are still here.'), findsOneWidget);
  });

  testWidgets('SCR-021 inactive manager shows offline state with retry', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final api = FakeAccountLifecycleApi()
      ..error = const SgGatewayHttpException.offline();
    final service = testLifecycleService(api);
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgInactiveAccountScreen(),
        overrides: <Override>[
          ...sgLifecycleOverrides(service: service),
          ...sgSecurityOverrides(account: testLifecycleAccount()),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-lifecycle-problem')), findsOneWidget);
    expect(_bidiText('You are offline. Connect to change the timer.'), findsOneWidget);
    api.error = null;
    await tester.tap(find.byKey(const Key('sg-lifecycle-retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-inactive-save')), findsOneWidget);
  });

  testWidgets('SCR-022 ACC-15 data request encrypts archive and shows summary', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final api = FakeAccountLifecycleApi();
    final service = testLifecycleService(api);
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgDataRequestScreen(),
        overrides: <Override>[
          ...sgLifecycleOverrides(service: service),
          ...sgSecurityOverrides(
            account: testLifecycleAccount(),
            vault: FakeRecoveryKeyVault(phrase: 'abandon abandon about'),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sg-data-request-action')));
    for (
      var i = 0;
      i < 40 && find.byKey(const Key('sg-data-request-done')).evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    expect(find.byKey(const Key('sg-data-request-done')), findsOneWidget);
    expect(find.byKey(const Key('sg-data-request-summary-devices')), findsOneWidget);
    expect(find.byKey(const Key('sg-data-request-summary-backups')), findsOneWidget);
    expect(_bidiText('Devices: 2'), findsOneWidget);
    expect(_bidiText('Backup files: 1'), findsOneWidget);
  });

  testWidgets('SCR-022 data request asks for a Recovery Kit when missing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final service = testLifecycleService(FakeAccountLifecycleApi());
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgDataRequestScreen(),
        overrides: <Override>[
          ...sgLifecycleOverrides(service: service),
          ...sgSecurityOverrides(
            account: testLifecycleAccount(),
            vault: FakeRecoveryKeyVault(),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-data-request-empty')), findsOneWidget);
    expect(find.byKey(const Key('sg-data-request-recovery')), findsOneWidget);
  });

  testWidgets('SCR-023 ACC-05 STA-09 JNY-10 delete wizard exports first and undoes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final api = FakeAccountLifecycleApi();
    final service = testLifecycleService(api);
    final pushed = <RouteSettings>[];
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: const SgDeleteAccountScreen(),
        pushedRoutes: pushed,
        overrides: <Override>[
          ...sgLifecycleOverrides(service: service),
          ...sgSecurityOverrides(account: testLifecycleAccount()),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-delete-empty')), findsOneWidget);
    expect(find.byKey(const Key('sg-delete-disappears')), findsNothing);
    await tester.tap(find.byKey(const Key('sg-delete-export-first')));
    await tester.pumpAndSettle();
    expect(pushed.last.name, '/you/data-request');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sg-delete-action')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-delete-confirm-dialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-delete-confirm-action')));
    await tester.pumpAndSettle();
    expect(api.deleteRequests, 1);
    expect(find.byKey(const Key('sg-delete-pending')), findsOneWidget);
    expect(_bidiText('Deletion is scheduled. You have 7 days to undo.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-delete-undo')));
    await tester.pumpAndSettle();
    expect(api.deleteCancels, 1);
    expect(_bidiText('Deletion cancelled. Your account stays.'), findsOneWidget);
  });

  testWidgets('ALR-01 ALR-03 ALR-04 ALR-07 ALR-12 security centre shows alert actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(600, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final pushed = <RouteSettings>[];
    final alerts = <SgDatabaseAlert>[
      const SgDatabaseAlert(
        id: 1,
        alertId: 'ALR-01',
        severity: 'critical',
        titleKey: 'alr01Title',
        bodyKey: 'alr01Body',
        createdAtMs: 1700000000000,
      ),
      const SgDatabaseAlert(
        id: 2,
        alertId: 'ALR-03',
        severity: 'warning',
        titleKey: 'alr03Title',
        bodyKey: 'alr03Body',
        createdAtMs: 1700000000000,
      ),
      const SgDatabaseAlert(
        id: 3,
        alertId: 'ALR-04',
        severity: 'critical',
        titleKey: 'alr04Title',
        bodyKey: 'alr04Body',
        createdAtMs: 1700000000000,
      ),
      const SgDatabaseAlert(
        id: 4,
        alertId: 'ALR-07',
        severity: 'critical',
        titleKey: 'alr07Title',
        bodyKey: 'alr07Body',
        createdAtMs: 1700000000000,
      ),
      const SgDatabaseAlert(
        id: 5,
        alertId: 'ALR-12',
        severity: 'info',
        titleKey: 'alr12Title',
        bodyKey: 'alr12Body',
        createdAtMs: 1700000000000,
      ),
    ];
    await tester.pumpWidget(
      sgSecurityTestApp(
        home: SizedBox(
          height: 2400,
          child: SgSecurityCentreScreen(
            loader: () async => alerts,
          ),
        ),
        pushedRoutes: pushed,
        overrides: sgSecurityOverrides(account: testLifecycleAccount()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-security-alert-ALR-01')), findsOneWidget);
    expect(find.byKey(const Key('sg-alert-action-ALR-01-reviewDevice')), findsOneWidget);
    expect(find.byKey(const Key('sg-alert-action-ALR-03-thisWasMe')), findsOneWidget);
    expect(find.byKey(const Key('sg-alert-action-ALR-04-reset')), findsOneWidget);
    expect(find.byKey(const Key('sg-alert-action-ALR-07-review')), findsOneWidget);
    expect(find.byKey(const Key('sg-alert-action-ALR-12-makeNewLink')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-alert-action-ALR-01-reviewDevice')));
    await tester.pumpAndSettle();
    expect(pushed.last.name, '/you/devices');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sg-alert-action-ALR-12-makeNewLink')));
    await tester.pumpAndSettle();
    expect(pushed.last.name, '/you/links');
  });
}
