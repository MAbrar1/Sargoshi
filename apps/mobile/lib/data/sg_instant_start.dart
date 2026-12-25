// @summary Instant start engine PRF-03: cached shell snapshot, deferred post-first-frame hydration of platform facts, settings, database bootstrap and non-critical services, first-frame trace and release warm-up.
// SG:PRF-03 — cached shell paints the first frame without waiting for platform channels or the database; heavy services hydrate after first paint and release warm-up runs after the first frame.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/theme/sg_theme.dart';
import '../platform/sg_platform_bridge.dart';
import '../shared/generated/sargoshi_icons.g.dart';
import 'generated/sg_settings_catalog.g.dart';
import 'sg_app_lock.dart';
import 'sg_database_check_setting.dart';
import 'sg_database_runtime.dart';
import 'sg_safe_mode.dart';

/// File name of the cached shell snapshot in the app support directory.
const String sgStartupCacheFileName = 'startup_cache.json';

/// Snapshot painted on the first frame and updated after hydration.
@immutable
class SgStartupSnapshot {
  const SgStartupSnapshot({
    required this.settings,
    required this.facts,
    required this.safeMode,
    this.fromCache = false,
  });

  final SgInitialSettings settings;
  final SgDeviceFacts facts;
  final SgSafeModeSnapshot safeMode;
  final bool fromCache;

  SgStartupSnapshot copyWith({
    SgInitialSettings? settings,
    SgDeviceFacts? facts,
    SgSafeModeSnapshot? safeMode,
    bool? fromCache,
  }) => SgStartupSnapshot(
    settings: settings ?? this.settings,
    facts: facts ?? this.facts,
    safeMode: safeMode ?? this.safeMode,
    fromCache: fromCache ?? this.fromCache,
  );
}

/// Reads the persisted setting values from the platform bridge.
Future<SgInitialSettings> sgReadStartupSettings(SgPlatformBridge bridge) async {
  final liteUiMode = await bridge.readSetting(SgSettingKeys.liteUiMode);
  final tierOverride = await bridge.readSetting(SgSettingKeys.tierOverride);
  final appLanguage = await bridge.readSetting(SgSettingKeys.appLanguage);
  final numberStyle = await bridge.readSetting(SgSettingKeys.numberStyle);
  final databaseCheckMode = await bridge.readSetting(
    SgSettingKeys.databaseCheckMode,
  );
  final appLockMode = await bridge.readSetting(SgSettingKeys.appLockMode);
  final lockAfter = await bridge.readSetting(SgSettingKeys.appLockAfter);
  return SgInitialSettings(
    liteUiMode: liteUiMode ?? 'auto',
    tierOverride: tierOverride ?? '',
    appLanguage: appLanguage ?? 'system',
    numberStyle: numberStyle ?? 'western',
    databaseCheckMode: databaseCheckMode ?? 'daily',
    appLockMode: appLockMode ?? 'off',
    lockAfter: lockAfter ?? '1m',
  );
}

/// Persists and reads the small cached shell snapshot. It holds only settings,
/// non-identifying device facts and Safe mode state; never tokens or messages.
class SgStartupCache {
  SgStartupCache(this.supportDirectory);

  final Directory supportDirectory;

  File get file => File(
    '${supportDirectory.path}${Platform.pathSeparator}$sgStartupCacheFileName',
  );

  /// Reads the cached snapshot, or null when absent or corrupt.
  Future<SgStartupSnapshot?> read() async {
    try {
      final source = await file.readAsString();
      final decoded = jsonDecode(source);
      if (decoded is! Map<String, dynamic> || decoded['v'] != 1) return null;
      final settingsRaw = decoded['settings'];
      final factsRaw = decoded['facts'];
      final safeRaw = decoded['safe_mode'];
      if (settingsRaw is! Map || factsRaw is! Map || safeRaw is! Map) {
        return null;
      }
      final settings = SgInitialSettings(
        liteUiMode: settingsRaw['lite_ui_mode'] as String? ?? 'auto',
        tierOverride: settingsRaw['tier_override'] as String? ?? '',
        appLanguage: settingsRaw['app_language'] as String? ?? 'system',
        numberStyle: settingsRaw['number_style'] as String? ?? 'western',
        databaseCheckMode:
            settingsRaw['database_check_mode'] as String? ?? 'daily',
        appLockMode: settingsRaw['app_lock_mode'] as String? ?? 'off',
        lockAfter: settingsRaw['lock_after'] as String? ?? '1m',
      );
      // Fail early on unknown setting values.
      SgDatabaseCheckModeWire.fromWire(settings.databaseCheckMode);
      SgAppLockModeWire.fromWire(settings.appLockMode);
      SgLockAfterWire.fromWire(settings.lockAfter);
      final facts = SgDeviceFacts.fromMap(factsRaw);
      final safeMode = SgSafeModeSnapshot(
        active: safeRaw['active'] as bool? ?? false,
        recentCrashes: safeRaw['recent_crashes'] as int? ?? 0,
        databaseFailed: safeRaw['database_failed'] as bool? ?? false,
      );
      return SgStartupSnapshot(
        settings: settings,
        facts: facts,
        safeMode: safeMode,
        fromCache: true,
      );
    } on Object {
      return null;
    }
  }

  /// Writes the cached snapshot atomically with a temp-then-rename.
  Future<void> write(
    SgStartupSnapshot snapshot, {
    int? lastFirstFrameMs,
  }) async {
    await supportDirectory.create(recursive: true);
    final payload = <String, Object?>{
      'v': 1,
      'saved_at_ms': DateTime.now().millisecondsSinceEpoch,
      'last_first_frame_ms': lastFirstFrameMs,
      'settings': <String, String>{
        'lite_ui_mode': snapshot.settings.liteUiMode,
        'tier_override': snapshot.settings.tierOverride,
        'app_language': snapshot.settings.appLanguage,
        'number_style': snapshot.settings.numberStyle,
        'database_check_mode': snapshot.settings.databaseCheckMode,
        'app_lock_mode': snapshot.settings.appLockMode,
        'lock_after': snapshot.settings.lockAfter,
      },
      'facts': snapshot.facts.toMap(),
      'safe_mode': <String, Object>{
        'active': snapshot.safeMode.active,
        'recent_crashes': snapshot.safeMode.recentCrashes,
        'database_failed': snapshot.safeMode.databaseFailed,
      },
    };
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(jsonEncode(payload), flush: true);
    await temp.rename(file.path);
  }
}

/// Measures time to the first painted frame from the point where the shell is
/// handed to Flutter.
class SgFirstFrameTrace {
  final Stopwatch _watch = Stopwatch();
  int? _firstFrameMs;

  void start() => _watch.start();

  /// Marks the first frame and returns its duration in milliseconds.
  int markFirstFrame() {
    if (_firstFrameMs != null) return _firstFrameMs!;
    _watch.stop();
    _firstFrameMs = _watch.elapsedMilliseconds;
    return _firstFrameMs!;
  }

  int? get firstFrameMs => _firstFrameMs;
}

/// AOT/release warm-up executed after the first frame. It pre-resolves the
/// theme, icon entry, settings catalogue lookup and a small parse so release
/// code paths are exercised before the user opens a screen. Never runs before
/// the first frame and is a no-op in debug/test builds unless [releaseMode] is
/// forced by a test.
abstract final class SgAotWarmup {
  static bool get ranInRelease => _ranInRelease;
  static bool _ranInRelease = false;

  static void resetForTest() => _ranInRelease = false;

  static void run({required bool releaseMode}) {
    if (!releaseMode) return;
    SgThemeData.resolve(themeId: 'dusk', accentId: 'dawn');
    SgIcons.byName['gear'];
    SgSettingsCatalog.search('safe mode');
    jsonDecode('{"v":1}');
    _ranInRelease = true;
  }
}

/// Result of post-first-frame hydration.
class SgHydrationResult {
  const SgHydrationResult({
    required this.snapshot,
    required this.outcome,
    required this.hydratedInMs,
  });

  final SgStartupSnapshot snapshot;
  final SgStartupOutcome outcome;
  final int hydratedInMs;
}

/// Runs everything that must not block the first frame: fresh device facts and
/// settings, the native crash counter and database bootstrap through
/// [SgStartupGate], cache refresh and release warm-up.
class SgInstantStartController {
  SgInstantStartController({
    required this.bridge,
    required this.runtime,
    required this.cache,
    required this.snapshotNotifier,
    required this.safeModeNotifier,
    bool Function()? isReleaseMode,
    void Function()? runWarmup,
  }) : isReleaseMode = isReleaseMode ?? (() => kReleaseMode),
       runWarmup = runWarmup ?? (() => SgAotWarmup.run(releaseMode: kReleaseMode));

  final SgPlatformBridge bridge;
  final SgDatabaseRuntime runtime;
  final SgStartupCache cache;
  final ValueNotifier<SgStartupSnapshot> snapshotNotifier;
  final ValueNotifier<SgSafeModeSnapshot> safeModeNotifier;
  final bool Function() isReleaseMode;
  final void Function() runWarmup;

  bool _hydrated = false;

  /// Runs after the first frame. Safe mode and the cache update even when the
  /// database bootstrap fails; the failure is kept in the snapshot.
  Future<SgHydrationResult> hydrate({int? firstFrameMs}) async {
    if (_hydrated) {
      throw StateError('Startup hydration already ran');
    }
    _hydrated = true;
    final started = Stopwatch()..start();
    var facts = snapshotNotifier.value.facts;
    var settings = snapshotNotifier.value.settings;
    try {
      facts = await bridge.readDeviceFacts();
      settings = await sgReadStartupSettings(bridge);
    } on Object {
      // Keep the cached shell values; the crash-loop gate still runs so the
      // database and Safe mode are bootstrapped after the first paint.
    }
    runtime.mode = SgDatabaseCheckModeWire.fromWire(
      settings.databaseCheckMode,
    );
    final outcome = await SgStartupGate(
      bridge: bridge,
      runtime: runtime,
    ).bootstrap();
    final safeMode = SgSafeModeSnapshot(
      active: outcome.safeMode,
      recentCrashes: outcome.recentCrashes,
      databaseFailed: outcome.databaseFailure != null,
    );
    final snapshot = SgStartupSnapshot(
      settings: settings,
      facts: facts,
      safeMode: safeMode,
      fromCache: false,
    );
    safeModeNotifier.value = safeMode;
    snapshotNotifier.value = snapshot;
    await cache.write(snapshot, lastFirstFrameMs: firstFrameMs);
    // Release warm-up runs after the first frame and after hydration so it
    // never delays the cached shell.
    runWarmup();
    started.stop();
    return SgHydrationResult(
      snapshot: snapshot,
      outcome: outcome,
      hydratedInMs: started.elapsedMilliseconds,
    );
  }
}
