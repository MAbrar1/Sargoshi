// @summary Tests for PRF-03 instant start: cached shell snapshot, first frame before slow hydration, post-frame hydration with Safe mode and cache refresh, release warm-up, first-frame trace and progressive chat hydration.
// SG:PRF-03 — cached shell paints first, heavy services hydrate after first paint and the chat list hydrates page by page.
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show SizedBox;
import 'package:sargoshi/app/sg_boot_host.dart';
import 'package:sargoshi/data/generated/sg_settings_catalog.g.dart';
import 'package:sargoshi/data/sg_database_check_setting.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_instant_start.dart';
import 'package:sargoshi/data/sg_progressive_hydration.dart';
import 'package:sargoshi/data/sg_safe_mode.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../support/sg_test_support.dart';

class _SlowHydrationBridge extends RecordingPlatformBridge {
  _SlowHydrationBridge()
    : super(
        settings: const <String, String?>{
          SgSettingKeys.liteUiMode: 'off',
          SgSettingKeys.appLanguage: 'en',
        },
      );

  final Completer<void> _gate = Completer<void>();
  int factCalls = 0;
  int settingCalls = 0;

  void release() => _gate.complete();

  @override
  Future<SgDeviceFacts> readDeviceFacts() async {
    factCalls++;
    await _gate.future;
    return super.readDeviceFacts();
  }

  @override
  Future<String?> readSetting(String key) async {
    settingCalls++;
    await _gate.future;
    return super.readSetting(key);
  }
}

SgStartupSnapshot _cachedSnapshot() => SgStartupSnapshot(
  settings: const SgInitialSettings(
    liteUiMode: 'on',
    appLanguage: 'ur',
    numberStyle: 'eastern',
    databaseCheckMode: 'run_now',
  ),
  facts: testT2Facts,
  safeMode: const SgSafeModeSnapshot.normal(),
  fromCache: true,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('PRF-03 startup cache writes and reads the shell snapshot, corrupt cache is ignored', () async {
    final dir = Directory.systemTemp.createTempSync('sg_startup_cache');
    addTearDown(() => dir.deleteSync(recursive: true));
    final cache = SgStartupCache(dir);
    expect(await cache.read(), isNull);
    final snapshot = _cachedSnapshot();
    await cache.write(snapshot, lastFirstFrameMs: 42);
    final restored = await cache.read();
    expect(restored, isNotNull);
    expect(restored!.fromCache, isTrue);
    expect(restored.settings.liteUiMode, 'on');
    expect(restored.settings.appLanguage, 'ur');
    expect(restored.settings.numberStyle, 'eastern');
    expect(restored.settings.databaseCheckMode, 'run_now');
    expect(restored.facts.totalRamBytes, testT2Facts.totalRamBytes);
    expect(restored.facts.thermalStatus, testT2Facts.thermalStatus);
    expect(restored.safeMode.active, isFalse);

    await cache.file.writeAsString('{not json');
    expect(await cache.read(), isNull);
    await cache.file.writeAsString('{"v":1,"settings":{},"facts":{},"safe_mode":{}}');
    expect(await cache.read(), isNull);
  });

  test('PRF-03 startup cache parser tolerates truncated and mutated snapshots', () async {
    final dir = Directory.systemTemp.createTempSync('sg_startup_fuzz');
    addTearDown(() => dir.deleteSync(recursive: true));
    final cache = SgStartupCache(dir);
    await cache.write(_cachedSnapshot(), lastFirstFrameMs: 42);
    final valid = await cache.file.readAsString();
    // Every truncation and single-byte mutation must either parse to a valid
    // snapshot or be rejected with null; none may throw.
    for (var cut = 0; cut < valid.length; cut += 7) {
      await cache.file.writeAsString(valid.substring(0, cut));
      final parsed = await cache.read();
      expect(parsed == null || parsed.fromCache, isTrue);
    }
    for (var i = 0; i < 120; i++) {
      final bytes = valid.codeUnits.toList();
      final pos = (i * 37) % bytes.length;
      bytes[pos] = (bytes[pos] + 1 + i % 9) % 256;
      await cache.file.writeAsString(String.fromCharCodes(bytes));
      final parsed = await cache.read();
      if (parsed != null) {
        expect(parsed.settings.liteUiMode, isA<String>());
        expect(parsed.facts.totalRamBytes, greaterThan(0));
      }
    }
    await cache.file.writeAsString(valid);
    expect((await cache.read())!.fromCache, isTrue);
  });

  testWidgets('PRF-03 cached shell paints before slow platform reads and does not start heavy services', (tester) async {
    final dir = Directory.systemTemp.createTempSync('sg_instant_start');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = FileSgDatabaseKeyStore(dir);
    final runtime = SgDatabaseRuntime(supportDirectory: dir, keyStore: store);
    addTearDown(() async {
      await tester.runAsync(runtime.dispose);
      final key = await store.loadOrCreateKey();
      key.zeroize();
    });
    final bridge = _SlowHydrationBridge();
    final snapshot = ValueNotifier<SgStartupSnapshot>(_cachedSnapshot());
    final safeMode = ValueNotifier<SgSafeModeSnapshot>(
      const SgSafeModeSnapshot.normal(),
    );
    addTearDown(snapshot.dispose);
    addTearDown(safeMode.dispose);
    SgAotWarmup.resetForTest();
    final watch = Stopwatch()..start();
    await tester.pumpWidget(
      SargoshiBootHost(
        bridge: bridge,
        snapshot: snapshot,
        safeMode: safeMode,
        runtime: runtime,
      ),
    );
    await tester.pump();
    watch.stop();
    // ignore: avoid_print
    print('instant_start_first_frame_ms=${watch.elapsedMilliseconds}');
    // Host debug widget-test pump time only (includes framework warm-up in the
    // test VM); the release T2 phone trace lives in PERFORMANCE.md.
    expect(watch.elapsedMilliseconds, lessThan(5000));
    expect(find.byKey(const Key('sg-shell-scaffold')), findsOneWidget);
    expect(bridge.factCalls, 0);
    expect(bridge.settingCalls, 0);
    expect(runtime.repairState.value.phase.name, 'idle');
    expect(SgAotWarmup.ranInRelease, isFalse);

    // Hydration updates the notifier after first paint; the host rebuilds.
    snapshot.value = _cachedSnapshot().copyWith(
      settings: const SgInitialSettings(
        liteUiMode: 'off',
        appLanguage: 'en',
        numberStyle: 'western',
        databaseCheckMode: 'daily',
      ),
      fromCache: false,
    );
    await tester.pump();
    expect(snapshot.value.fromCache, isFalse);
    expect(find.byKey(const Key('sg-shell-card')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('PRF-03 hydration refreshes facts, settings, Safe mode and cache after the first frame', () async {
    final dir = Directory.systemTemp.createTempSync('sg_hydrate');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = FileSgDatabaseKeyStore(dir);
    final runtime = SgDatabaseRuntime(supportDirectory: dir, keyStore: store);
    addTearDown(() async {
      await runtime.dispose();
      final key = await store.loadOrCreateKey();
      key.zeroize();
    });
    final bridge = RecordingPlatformBridge(
      settings: const <String, String?>{
        SgSettingKeys.liteUiMode: 'off',
        SgSettingKeys.appLanguage: 'en',
        SgSettingKeys.numberStyle: 'western',
        SgSettingKeys.databaseCheckMode: 'daily',
        SgSettingKeys.tierOverride: '',
      },
      startupState: const SgStartupState(recentCrashes: 3, safeMode: true),
    );
    final snapshot = ValueNotifier<SgStartupSnapshot>(_cachedSnapshot());
    final safeMode = ValueNotifier<SgSafeModeSnapshot>(
      const SgSafeModeSnapshot.normal(),
    );
    addTearDown(snapshot.dispose);
    addTearDown(safeMode.dispose);
    SgAotWarmup.resetForTest();
    final cache = SgStartupCache(dir);
    final controller = SgInstantStartController(
      bridge: bridge,
      runtime: runtime,
      cache: cache,
      snapshotNotifier: snapshot,
      safeModeNotifier: safeMode,
      runWarmup: () => SgAotWarmup.run(releaseMode: true),
    );
    final result = await controller.hydrate(firstFrameMs: 37);
    expect(result.outcome.safeMode, isTrue);
    expect(safeMode.value.active, isTrue);
    expect(safeMode.value.recentCrashes, 3);
    expect(snapshot.value.fromCache, isFalse);
    expect(snapshot.value.settings.liteUiMode, 'off');
    expect(snapshot.value.settings.appLanguage, 'en');
    expect(runtime.mode, SgDatabaseCheckMode.daily);
    expect(runtime.mode.wireValue, 'daily');
    expect(bridge.healthyMarks, 1);
    final db = await runtime.database();
    expect((await db.allSecurityAlerts()).single.alertId, 'ALR-24');
    expect(SgAotWarmup.ranInRelease, isTrue);
    final saved = await cache.read();
    expect(saved, isNotNull);
    expect(saved!.safeMode.active, isTrue);
    expect(saved.settings.appLanguage, 'en');
    expect(
      await controller.hydrate().then<Object?>((_) => null, onError: (Object e) => e),
      isA<StateError>(),
    );
  });

  test('PRF-03 first-frame trace records the first mark once', () {
    final trace = SgFirstFrameTrace()..start();
    expect(trace.firstFrameMs, isNull);
    final first = trace.markFirstFrame();
    expect(first, greaterThanOrEqualTo(0));
    final second = trace.markFirstFrame();
    expect(second, first);
    expect(trace.firstFrameMs, first);
  });

  test('PRF-03 AOT warm-up is a no-op in debug and runs real warm-up in release', () {
    SgAotWarmup.resetForTest();
    SgAotWarmup.run(releaseMode: false);
    expect(SgAotWarmup.ranInRelease, isFalse);
    SgAotWarmup.run(releaseMode: true);
    expect(SgAotWarmup.ranInRelease, isTrue);
    expect(SgSettingsCatalog.findById('STN-14')!.id, 'STN-14');
  });

  test('PRF-03 chat list hydrates page by page from the encrypted database', () async {
    final dir = Directory.systemTemp.createTempSync('sg_chat_hydrate');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = FileSgDatabaseKeyStore(dir);
    final runtime = SgDatabaseRuntime(supportDirectory: dir, keyStore: store);
    addTearDown(() async {
      await runtime.dispose();
      final key = await store.loadOrCreateKey();
      key.zeroize();
    });
    final db = await runtime.database();
    for (var i = 0; i < 5; i++) {
      await db.writeOutgoingMessage(
        id: 'm$i',
        chatId: 'chat-$i',
        payload: Uint8List.fromList(<int>[i]),
        nowMs: 1700000000000 + i,
      );
    }
    final pages = await SgProgressiveChatHydrator(
      runtime: runtime,
      pageSize: 2,
    ).hydrate().toList();
    expect(pages.map((p) => p.length).toList(), <int>[2, 2, 1]);
    expect(pages.first.first.id, 'chat-4');
    expect(pages.last.single.id, 'chat-0');
    expect(
      pages.expand((p) => p).map((c) => c.id).toSet().length,
      5,
    );
  });
}
