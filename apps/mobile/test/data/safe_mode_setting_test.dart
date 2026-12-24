// @summary Tests for STN-14 Safe mode setting metadata and the real Restart in Safe mode action with ALR-24.
// SG:STN-14 — setting STN-14 "Safe mode" option "Restart in Safe mode", default n/a, scope G, feature PRF-07.
// SG:ALR-24 — starting Safe mode records the persisted Notice alert.
// SG:PRF-07 — manual Safe mode shares the crash-loop Safe mode state.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/app/sargoshi_app.dart';
import 'package:sargoshi/core/tiers/sg_device_tier.dart';
import 'package:sargoshi/data/sg_database_providers.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_safe_mode.dart';
import 'package:sargoshi/data/sg_safe_mode_setting.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../support/sg_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('STN-14 metadata matches the settings catalogue row', () {
    final line = File(
      '../../docs/spec-data/settings.csv',
    ).readAsLinesSync().firstWhere((line) => line.startsWith('STN-14,'));
    expect(line, contains('Advanced and About'));
    expect(line, contains('Safe mode'));
    expect(line, contains('Restart in Safe mode'));
    expect(line, contains(',n/a,G,PRF-07'));
    expect(SgSafeModeSetting.id, 'STN-14');
    expect(SgSafeModeSetting.groupLetter, 'N');
    expect(SgSafeModeSetting.settingText, 'Safe mode');
    expect(SgSafeModeSetting.optionsText, 'Restart in Safe mode');
    expect(SgSafeModeSetting.defaultValue, 'n/a');
    expect(SgSafeModeSetting.scope, 'G');
    expect(SgSafeModeSetting.featureId, 'PRF-07');
  });

  test('STN-14 Restart in Safe mode turns Safe mode on and records ALR-24', () async {
    final dir = Directory.systemTemp.createTempSync('sg_stn14');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = FileSgDatabaseKeyStore(dir);
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: store,
    );
    addTearDown(() async {
      await runtime.dispose();
      final key = await store.loadOrCreateKey();
      key.zeroize();
    });
    await runtime.database();
    final notifier = ValueNotifier<SgSafeModeSnapshot>(
      const SgSafeModeSnapshot.normal(),
    );
    addTearDown(notifier.dispose);
    await sgRestartInSafeMode(
      runtime: runtime,
      notifier: notifier,
      clockMs: () => 1700000000000,
    );
    expect(notifier.value.active, isTrue);
    final db = await runtime.database();
    final rows = await db.allSecurityAlerts();
    expect(rows.single.alertId, 'ALR-24');
    expect(rows.single.severity, 'notice');
    expect(rows.single.detailJson, contains('"manual":true'));
  });

  testWidgets('STN-14 overflow action Restart in Safe mode starts Safe mode in the shell', (tester) async {
    final dir = Directory.systemTemp.createTempSync('sg_stn14_ui');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = FileSgDatabaseKeyStore(dir);
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: store,
    );
    addTearDown(() async {
      await tester.runAsync(runtime.dispose);
    });
    await tester.runAsync(runtime.start);
    final notifier = ValueNotifier<SgSafeModeSnapshot>(
      const SgSafeModeSnapshot.normal(),
    );
    addTearDown(notifier.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sgDatabaseRuntimeProvider.overrideWithValue(runtime),
          sgSafeModeProvider.overrideWithValue(notifier),
          sgPlatformBridgeProvider.overrideWithValue(RecordingPlatformBridge()),
          sgDeviceFactsProvider.overrideWithValue(testT2Facts),
          sgInitialSettingsProvider.overrideWithValue(const SgInitialSettings()),
        ],
        child: SargoshiApp(databaseRuntime: runtime),
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Upgrade'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-shell-overflow')));
    await tester.pumpAndSettle();
    expect(find.text('Restart in Safe mode'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sg-stn14-restart-safe-mode')));
    await tester.pumpAndSettle();
    for (var i = 0; i < 20 && !notifier.value.active; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(notifier.value.active, isTrue);
    expect(find.byKey(const Key('sg-shell-safe-mode-card')), findsOneWidget);
    expect(find.text('Upgrade'), findsNothing);
    expect(find.text('Safe mode started after repeated crashes'), findsOneWidget);
    late List<String> alerts;
    await tester.runAsync(() async {
      final db = await runtime.database();
      alerts = (await db.allSecurityAlerts()).map((a) => a.alertId).toList();
    });
    expect(alerts, contains('ALR-24'));
  });
}
