// @summary Widget tests for the Security centre alert list and Safe mode screen: stored ALR-25 and ALR-24 alerts, states, actions, RTL, tokens, 200% text and semantics.
// SG:SCR-155 — Security centre alert list reads persisted alerts with loading, empty, error and retry states.
// SG:ALR-25 — ALR-25 card shows what changed and runs a backup check.
// SG:ALR-24 — Safe mode notice card and its Export diagnostics and Restart normally actions.
// SG:SCR-184 — Safe mode screen exports a redacted bundle and clears crash history.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/app/sargoshi_app.dart';
import 'package:sargoshi/core/logging/sg_log.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';
import 'package:sargoshi/data/sg_database_health.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_providers.dart';
import 'package:sargoshi/core/tiers/sg_device_tier.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_safe_mode.dart';
import 'package:sargoshi/features/safe_mode/safe_mode_screen.dart';
import 'package:sargoshi/features/security/security_centre_screen.dart';
import 'package:sargoshi/l10n/generated/app_localizations.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';
import 'package:sargoshi/shared/sg_bidi_text.dart';

import '../support/sg_test_support.dart';

Widget _screenApp({
  required Widget home,
  required SgDatabaseRuntime runtime,
  required ValueNotifier<SgSafeModeSnapshot> safeMode,
  required RecordingPlatformBridge bridge,
  Locale locale = const Locale('en'),
  TextScaler textScaler = TextScaler.noScaling,
}) {
  final resolved = SgThemeData.resolve(themeId: 'dusk', accentId: 'dawn');
  return ProviderScope(
    overrides: [
      sgDatabaseRuntimeProvider.overrideWithValue(runtime),
      sgSafeModeProvider.overrideWithValue(safeMode),
      sgPlatformBridgeProvider.overrideWithValue(bridge),
      sgInitialSettingsProvider.overrideWithValue(const SgInitialSettings()),
    ],
    child: SgThemeScope(
      controller: SgThemeController(themeId: 'dusk', accentId: 'dawn'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: locale,
        supportedLocales: SgLocalizations.supportedLocales,
        localizationsDelegates: SgLocalizations.localizationsDelegates,
        theme: resolved.themeData,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: child ?? const SizedBox.shrink(),
        ),
        routes: <String, WidgetBuilder>{
          '/safe-mode': (_) => const SgSafeModeScreen(),
        },
        home: home,
      ),
    ),
  );
}

Finder _anyText(String fragment) => find.byWidgetPredicate(
  (widget) =>
      (widget is SgBidiText && widget.text.contains(fragment)) ||
      (widget is Text && (widget.data ?? '').contains(fragment)),
);

Future<SgDatabaseRuntime> _runtimeWithAlerts(
  Directory dir,
  List<({String id, String severity, String? detail})> alerts,
) async {
  final runtime = SgDatabaseRuntime(
    supportDirectory: dir,
    keyStore: FileSgDatabaseKeyStore(dir),
    clockMs: () => 1700000000000,
  );
  await runtime.start();
  final db = await runtime.database();
  for (final alert in alerts) {
    await db.insertSecurityAlert(
      alertId: alert.id,
      severity: alert.severity,
      titleKey: alert.id == 'ALR-25' ? 'alr25Title' : 'alr24Title',
      bodyKey: alert.id == 'ALR-25' ? 'alr25Body' : 'alr24Body',
      detailJson: alert.detail,
      createdAtMs: 1700000000000,
    );
  }
  return runtime;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SgLog.clear();

  testWidgets('Security centre reads stored ALR-25 and ALR-24 alerts and runs backup check', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final dir = Directory.systemTemp.createTempSync('sg_security');
    addTearDown(() => dir.deleteSync(recursive: true));
    late SgDatabaseRuntime runtime;
    late List<SgDatabaseAlert> storedAlerts;
    await tester.runAsync(() async {
      runtime = await _runtimeWithAlerts(dir, <({String id, String severity, String? detail})>[
        (
          id: 'ALR-25',
          severity: 'warning',
          detail:
              '{"source":"backup","completedAtMs":1700000000000,"chats":1,"messages":5,"outbox":0}',
        ),
        (id: 'ALR-24', severity: 'notice', detail: null),
      ]);
      storedAlerts = await runtime.allAlerts();
    });
    addTearDown(() async {
      await tester.runAsync(runtime.dispose);
    });
    final notifier = ValueNotifier<SgSafeModeSnapshot>(const SgSafeModeSnapshot.normal());
    addTearDown(notifier.dispose);
    final bridge = RecordingPlatformBridge();
    await tester.pumpWidget(
      _screenApp(
        runtime: runtime,
        safeMode: notifier,
        bridge: bridge,
        home: SgSecurityCentreScreen(loader: () async => storedAlerts),
      ),
    );
    await tester.pumpAndSettle();
    expect(_anyText('Security centre'), findsOneWidget);
    expect(find.byKey(const Key('sg-security-alert-ALR-25')), findsOneWidget);
    expect(find.byKey(const Key('sg-security-alert-ALR-24')), findsOneWidget);
    expect(_anyText('Database repaired or check failed'), findsOneWidget);
    expect(_anyText('Safe mode started after repeated crashes'), findsOneWidget);
    await tester.tap(find.text('See what changed'));
    await tester.pumpAndSettle();
    expect(_anyText('chats, 5 messages and 0 queued messages were restored.'), findsOneWidget);
    expect(_anyText('1 chats, 5 messages and 0 queued messages were restored.'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('Run backup check'));
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pump();
    expect(find.byKey(const Key('sg-security-backup-result')), findsOneWidget);
  });

  testWidgets('Security centre shows empty, loading and error states with retry', (tester) async {
    final dir = Directory.systemTemp.createTempSync('sg_security_states');
    addTearDown(() => dir.deleteSync(recursive: true));
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: FileSgDatabaseKeyStore(dir),
    );
    addTearDown(runtime.dispose);
    final notifier = ValueNotifier<SgSafeModeSnapshot>(const SgSafeModeSnapshot.normal());
    addTearDown(notifier.dispose);
    final bridge = RecordingPlatformBridge();
    await tester.pumpWidget(
      _screenApp(
        runtime: runtime,
        safeMode: notifier,
        bridge: bridge,
        home: SgSecurityCentreScreen(loader: () async => const <SgDatabaseAlert>[]),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-security-empty')), findsOneWidget);
    expect(_anyText('No security alerts'), findsOneWidget);

    var calls = 0;
    await tester.pumpWidget(
      _screenApp(
        runtime: runtime,
        safeMode: notifier,
        bridge: bridge,
        home: SgSecurityCentreScreen(
          key: const ValueKey('sg-security-error-screen'),
          loader: () async {
            calls++;
            if (calls == 1) throw StateError('disk');
            return const <SgDatabaseAlert>[
              SgDatabaseAlert(
                id: 9,
                alertId: 'ALR-99',
                severity: 'info',
                titleKey: 'x',
                bodyKey: 'y',
                createdAtMs: 1700000000000,
              ),
            ];
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-security-error')), findsOneWidget);
    expect(_anyText('Security alerts could not be loaded.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-security-alert-ALR-99')), findsOneWidget);
    expect(_anyText('ALR-99 alert'), findsOneWidget);
  });

  testWidgets('Security centre supports RTL Urdu at 200% text with semantics', (tester) async {
    final dir = Directory.systemTemp.createTempSync('sg_security_rtl');
    addTearDown(() => dir.deleteSync(recursive: true));
    late SgDatabaseRuntime runtime;
    late List<SgDatabaseAlert> storedAlerts;
    await tester.runAsync(() async {
      runtime = await _runtimeWithAlerts(dir, <({String id, String severity, String? detail})>[
        (id: 'ALR-25', severity: 'warning', detail: null),
      ]);
      storedAlerts = await runtime.allAlerts();
    });
    addTearDown(() async {
      await tester.runAsync(runtime.dispose);
    });
    final notifier = ValueNotifier<SgSafeModeSnapshot>(const SgSafeModeSnapshot.normal());
    addTearDown(notifier.dispose);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _screenApp(
        runtime: runtime,
        safeMode: notifier,
        bridge: RecordingPlatformBridge(),
        locale: const Locale('ur'),
        textScaler: const TextScaler.linear(2.0),
        home: SgSecurityCentreScreen(loader: () async => storedAlerts),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('سیکیورٹی سینٹر'), findsOneWidget);
    expect(_anyText('ڈیٹا بیس کی مرمت ہوئی یا جانچ ناکام'), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('سیکیورٹی سینٹر')), findsWidgets);
    handle.dispose();
  });

  testWidgets('Safe mode screen exports redacted diagnostics and clears crash history', (
    tester,
  ) async {
    final dir = Directory.systemTemp.createTempSync('sg_safe_screen');
    addTearDown(() => dir.deleteSync(recursive: true));
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: FileSgDatabaseKeyStore(dir),
    );
    addTearDown(() async {
      await tester.runAsync(runtime.dispose);
    });
    final notifier = ValueNotifier<SgSafeModeSnapshot>(
      const SgSafeModeSnapshot(active: true, recentCrashes: 3),
    );
    addTearDown(notifier.dispose);
    final bridge = RecordingPlatformBridge();
    await tester.pumpWidget(
      _screenApp(
        runtime: runtime,
        safeMode: notifier,
        bridge: bridge,
        locale: const Locale('ur'),
        textScaler: const TextScaler.linear(2.0),
        home: const SgSafeModeScreen(),
      ),
    );
    await tester.pump();
    expect(find.text('سیف موڈ'), findsWidgets);
    expect(_anyText('حالیہ کریش: 3'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-safe-mode-export')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('sg-safe-mode-diagnostics')), findsOneWidget);
    final bundle = tester.widget<SelectableText>(find.descendant(of: find.byKey(const Key('sg-safe-mode-diagnostics')), matching: find.byType(SelectableText))).data ?? '';
    expect(bundle, contains('"safe_mode":true'));
    expect(bundle, isNot(contains('@')));
    await tester.tap(find.byKey(const Key('sg-safe-mode-restart')));
    await tester.pumpAndSettle();
    expect(bridge.crashHistoryClears, 1);
    expect(notifier.value.active, isFalse);
    expect(find.byKey(const Key('sg-safe-mode-restarted')), findsOneWidget);
  });

  testWidgets('shell shows the ALR-24 card, hides extras and opens the Safe mode screen', (tester) async {
    final dir = Directory.systemTemp.createTempSync('sg_safe_shell');
    addTearDown(() => dir.deleteSync(recursive: true));
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: FileSgDatabaseKeyStore(dir),
    );
    addTearDown(() async {
      await tester.runAsync(runtime.dispose);
    });
    await tester.runAsync(runtime.start);
    final notifier = ValueNotifier<SgSafeModeSnapshot>(
      const SgSafeModeSnapshot(active: true, recentCrashes: 3),
    );
    addTearDown(notifier.dispose);
    final bridge = RecordingPlatformBridge();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sgDatabaseRuntimeProvider.overrideWithValue(runtime),
          sgSafeModeProvider.overrideWithValue(notifier),
          sgPlatformBridgeProvider.overrideWithValue(bridge),
          sgDeviceFactsProvider.overrideWithValue(testT2Facts),
          sgInitialSettingsProvider.overrideWithValue(const SgInitialSettings()),
        ],
        child: SargoshiApp(databaseRuntime: runtime),
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sg-shell-safe-mode-card')), findsOneWidget);
    expect(_anyText('Safe mode started after repeated crashes'), findsOneWidget);
    expect(find.text('Upgrade'), findsNothing);
    expect(find.byKey(const Key('sg-shell-security-entry')), findsOneWidget);
    await tester.tap(find.text('Export diagnostics'));
    await tester.pumpAndSettle();
    expect(find.byType(SgSafeModeScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(SgSafeModeScreen))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restart normally'));
    await tester.pumpAndSettle();
    expect(bridge.crashHistoryClears, 1);
    expect(find.byKey(const Key('sg-shell-safe-mode-card')), findsNothing);
  });
}
