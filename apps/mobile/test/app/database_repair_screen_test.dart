// @summary Widget tests for SCR-185 /repair, ALR-25 warning sheet, next-open sheet, route wiring, RTL, screen-reader labels and 200% text.
// SG:SCR-185 — the /repair route shows repair progress, steps, results and retry action with tokens, RTL and semantics.
// SG:ALR-25 — the Warning sheet shows title, body, See what changed, Run backup check and Dismiss actions.
// SG:ENG-27 — the repair screen reads the runtime repair state shown during startup repair.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/app/sargoshi_app.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';
import 'package:sargoshi/data/sg_database_health.dart';
import 'package:sargoshi/data/sg_database_providers.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/features/repair/database_alert_sheet.dart';
import 'package:sargoshi/features/repair/repair_screen.dart';
import 'package:sargoshi/l10n/generated/app_localizations.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/shared/sg_bidi_text.dart';
import 'package:sargoshi/shared/sg_buttons.dart';
import 'package:sargoshi/shared/sg_indicators.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../support/sg_test_support.dart';

Widget _repairApp({
  required ValueNotifier<SgRepairState> state,
  Locale locale = const Locale('en'),
  TextScaler textScaler = TextScaler.noScaling,
  SgDatabaseRuntime? runtime,
  Widget? home,
  GlobalKey<NavigatorState>? navigatorKey,
}) {
  final resolved = SgThemeData.resolve(themeId: 'dusk', accentId: 'dawn');
  return ProviderScope(
    overrides: [
      sgRepairStateProvider.overrideWithValue(state),
      sgDatabaseRuntimeProvider.overrideWithValue(runtime),
      sgPlatformBridgeProvider.overrideWithValue(RecordingPlatformBridge()),
      sgInitialSettingsProvider.overrideWithValue(const SgInitialSettings()),
    ],
    child: SgThemeScope(
      controller: SgThemeController(themeId: 'dusk', accentId: 'dawn'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        navigatorKey: navigatorKey,
        locale: locale,
        supportedLocales: SgLocalizations.supportedLocales,
        localizationsDelegates: SgLocalizations.localizationsDelegates,
        theme: resolved.themeData,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: child ?? const SizedBox.shrink(),
        ),
        routes: <String, WidgetBuilder>{
          '/repair': (_) => const SgRepairScreen(),
        },
        home: home ?? const SgRepairScreen(),
      ),
    ),
  );
}

SgRepairState _repairing(SgRepairStep step, double progress) =>
    SgRepairState.repairing(progress: progress, step: step);

const SgRepairReport _backupReport = SgRepairReport(
  source: SgRepairSource.backup,
  summary: 'repaired_from_backup',
  detail: SgRepairDetail(
    source: SgRepairSource.backup,
    completedAtMs: 1700000000000,
    snapshotAtMs: 1699999990000,
    chats: 2,
    messages: 14,
    outbox: 1,
    quarantinedFileName: 'sargoshi.db.corrupt-1700000000000',
  ),
);


Finder _anyText(String fragment) => find.byWidgetPredicate(
  (widget) =>
      (widget is SgBidiText && widget.text.contains(fragment)) ||
      (widget is Text && (widget.data ?? '').contains(fragment)),
);


class _SheetRuntime extends SgDatabaseRuntime {
  _SheetRuntime()
    : super(
        supportDirectory: Directory.systemTemp,
        keyStore: FileSgDatabaseKeyStore(Directory.systemTemp),
      );

  bool acknowledged = false;

  @override
  Future<void> start() async {}

  @override
  Future<SgBackupCheckResult> runBackupCheck() async {
    return const SgBackupCheckResult(
      ok: true,
      detail: 'verified',
      checkedAtMs: 1700000000000,
      snapshotAtMs: 1700000000000,
    );
  }

  @override
  Future<void> acknowledgePendingAlert() async {
    acknowledged = true;
    pendingAlert.value = null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('repair screen SCR-185 at /repair shows step, progress and result details', (
    tester,
  ) async {
    final state = ValueNotifier<SgRepairState>(
      _repairing(SgRepairStep.restoreBackup, 0.6),
    );
    addTearDown(state.dispose);
    await tester.pumpWidget(_repairApp(state: state));
    expect(_anyText('Database repair'), findsOneWidget);
    expect(find.byKey(const Key('sg-repair-progress')), findsOneWidget);
    expect(_anyText('60% complete'), findsOneWidget);
    expect(_anyText('Restoring from backup'), findsWidgets);
    final progress = tester.widget<SgProgress>(
      find.byKey(const Key('sg-repair-progress')),
    );
    expect(progress.value, 0.6);

    state.value = SgRepairState.repaired(report: _backupReport);
    await tester.pump();
    expect(_anyText('Restored from the latest backup'), findsWidgets);
    expect(
      _anyText('0 queued messages'),
      findsNothing,
    );
    expect(
      _anyText('14 messages and 1 queued messages'),
      findsOneWidget,
    );
    expect(_anyText('Done'), findsOneWidget);
  });

  testWidgets('repair screen exposes screen-reader labels and supports RTL Urdu at 200% text', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final state = ValueNotifier<SgRepairState>(
      _repairing(SgRepairStep.verifyBackup, 0.35),
    );
    addTearDown(state.dispose);
    await tester.pumpWidget(
      _repairApp(
        state: state,
        locale: const Locale('ur'),
        textScaler: const TextScaler.linear(2.0),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('ڈیٹا بیس کی مرمت'), findsOneWidget);
    expect(_anyText('35% مکمل'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('ڈیٹا بیس کی مرمت')),
      findsWidgets,
    );
    expect(
      tester.getSemantics(find.byKey(const Key('sg-repair-progress'))),
      isNotNull,
    );
    handle.dispose();
  });

  testWidgets('failed repair offers Try again and idle state shows no progress running', (
    tester,
  ) async {
    final state = ValueNotifier<SgRepairState>(const SgRepairState.failed());
    addTearDown(state.dispose);
    await tester.pumpWidget(_repairApp(state: state));
    expect(_anyText('The database could not be opened'), findsOneWidget);
    expect(_anyText('Try again'), findsOneWidget);
    state.value = const SgRepairState.idle();
    await tester.pump();
    expect(_anyText('No database check is running'), findsOneWidget);
    expect(_anyText('Done'), findsOneWidget);
  });

  testWidgets('/repair route opens SCR-185 through the named route', (
    tester,
  ) async {
    final state = ValueNotifier<SgRepairState>(
      _repairing(SgRepairStep.detect, 0.1),
    );
    addTearDown(state.dispose);
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      _repairApp(
        state: state,
        navigatorKey: navigatorKey,
        home: const Scaffold(body: Text('shell')),
      ),
    );
    navigatorKey.currentState!.pushNamed('/repair');
    await tester.pumpAndSettle();
    expect(find.byType(SgRepairScreen), findsOneWidget);
    expect(_anyText('Database repair'), findsOneWidget);
  });

  testWidgets('ALR-25 sheet shows warning, reveals what changed and runs a backup check', (
    tester,
  ) async {
    final runtime = _SheetRuntime();
    addTearDown(runtime.dispose);
    const alert = SgDatabaseAlert(
      id: 1,
      alertId: 'ALR-25',
      severity: 'warning',
      titleKey: 'alr25Title',
      bodyKey: 'alr25Body',
      createdAtMs: 1700000000000,
      detail: SgRepairDetail(
        source: SgRepairSource.backup,
        completedAtMs: 1700000000000,
        snapshotAtMs: 1699999990000,
        chats: 1,
        messages: 5,
        outbox: 0,
      ),
    );
    final state = ValueNotifier<SgRepairState>(const SgRepairState.healthy());
    addTearDown(state.dispose);
    await tester.pumpWidget(
      _repairApp(
        state: state,
        runtime: runtime,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showSgDatabaseAlertSheet(context, alert),
                child: const Text('open alert'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open alert'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-database-alert-sheet')), findsOneWidget);
    expect(_anyText('Database repaired or check failed'), findsOneWidget);
    expect(_anyText('See what changed'), findsOneWidget);
    expect(_anyText('Run backup check'), findsOneWidget);
    await tester.tap(find.byType(SgTonalButton).last);
    await tester.pumpAndSettle();
    expect(
      _anyText('1 chats, 5 messages and 0 queued messages were restored.'),
      findsOneWidget,
    );
    await tester.tap(find.byType(SgPrimaryButton).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byKey(const Key('sg-database-alert-backup-result')),
      findsOneWidget,
    );
    expect(_anyText('Backup check passed.'), findsOneWidget);
    await tester.tap(find.byType(SgGhostButton).last);
    await tester.pumpAndSettle();
    expect(runtime.acknowledged, isTrue);
  });

  testWidgets('app shows the pending ALR-25 sheet on next open after a repair', (
    tester,
  ) async {
    final runtime = _SheetRuntime();
    runtime.pendingAlert.value = const SgDatabaseAlert(
      id: 1,
      alertId: 'ALR-25',
      severity: 'warning',
      titleKey: 'alr25Title',
      bodyKey: 'alr25Body',
      createdAtMs: 1700000000000,
      detail: SgRepairDetail(
        source: SgRepairSource.backup,
        completedAtMs: 1700000000000,
        chats: 1,
        messages: 1,
        outbox: 1,
      ),
    );
    addTearDown(runtime.dispose);
    await tester.pumpWidget(
      sgTestScope(child: SargoshiApp(databaseRuntime: runtime)),
    );
    await tester.pump();
    await tester.pumpAndSettle();
    expect(runtime.pendingAlert.value, isNotNull);
    expect(runtime.pendingAlert.value!.alertId, 'ALR-25');
    expect(find.byKey(const Key('sg-database-alert-sheet')), findsOneWidget);
  });
}
