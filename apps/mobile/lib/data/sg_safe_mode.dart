// @summary Crash-loop Safe mode: startup gate over the encrypted database bootstrap, ALR-24 alert record and redacted diagnostics bundle.
// SG:PRF-07 — three crashes in five minutes start Safe mode with extras off while chats stay readable and a redacted diagnostics bundle is offered.
// SG:ALR-24 — Safe mode writes a persisted Notice alert for the chat list and Settings > Advanced.
// SG:ENG-27 — the gate uses the database bootstrap so startup failures are counted and surfaced.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logging/sg_log.dart';
import '../platform/sg_platform_bridge.dart';
import 'sg_database_runtime.dart';

/// Window in which crashes count toward the crash-loop breaker.
const int sgCrashWindowMs = 5 * 60 * 1000;

/// Number of recent crashes that triggers Safe mode.
const int sgCrashThreshold = 3;

/// True when [crashes] contains at least three crash times inside the last
/// five minutes relative to [nowMs].
bool sgIsCrashLoop(List<int> crashes, int nowMs) {
  var recent = 0;
  for (final stamp in crashes) {
    final age = nowMs - stamp;
    if (age >= 0 && age < sgCrashWindowMs) recent++;
  }
  return recent >= sgCrashThreshold;
}

/// Safe mode state exposed to the shell and the `/safe-mode` screen.
@immutable
class SgSafeModeSnapshot {
  const SgSafeModeSnapshot({
    required this.active,
    required this.recentCrashes,
    this.databaseFailed = false,
  });

  const SgSafeModeSnapshot.normal()
    : active = false,
      recentCrashes = 0,
      databaseFailed = false;

  final bool active;
  final int recentCrashes;
  final bool databaseFailed;
}

/// Result of the startup gate.
class SgStartupOutcome {
  const SgStartupOutcome({
    required this.safeMode,
    required this.recentCrashes,
    this.databaseFailure,
  });

  final bool safeMode;
  final int recentCrashes;

  /// Non-null when the database bootstrap threw; the crash marker stays for
  /// the next start so repeated failures enter Safe mode.
  final String? databaseFailure;
}

/// Runs the crash-loop check and the database bootstrap before the shell opens.
class SgStartupGate {
  SgStartupGate({
    required this.bridge,
    required this.runtime,
    int Function()? clockMs,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final SgPlatformBridge bridge;
  final SgDatabaseRuntime runtime;
  final int Function() clockMs;

  Future<SgStartupOutcome> bootstrap() async {
    final startup = await bridge.beginStartup();
    try {
      await runtime.start();
      if (startup.safeMode) {
        final db = await runtime.database();
        await db.insertSecurityAlert(
          alertId: 'ALR-24',
          severity: 'notice',
          titleKey: 'alr24Title',
          bodyKey: 'alr24Body',
          detailJson: jsonEncode(<String, Object?>{
            'recentCrashes': startup.recentCrashes,
            'atMs': clockMs(),
          }),
          createdAtMs: clockMs(),
        );
      }
      await bridge.markStartupHealthy();
      return SgStartupOutcome(
        safeMode: startup.safeMode,
        recentCrashes: startup.recentCrashes,
      );
    } on Object catch (error) {
      return SgStartupOutcome(
        safeMode: startup.safeMode,
        recentCrashes: startup.recentCrashes,
        databaseFailure: error.runtimeType.toString(),
      );
    }
  }
}

/// Builds the redacted diagnostics bundle. It contains only version, mode,
/// crash count, database phase and already-redacted log entries; it never
/// includes message content, addresses, tokens or keys.
String sgBuildDiagnosticsBundle({
  required SgSafeModeSnapshot state,
  required SgRepairState repairState,
  required List<SgLogEntry> logs,
  required String appVersion,
  required int nowMs,
}) {
  final bundle = <String, Object?>{
    'v': 1,
    'app_version': appVersion,
    'generated_at_ms': nowMs,
    'safe_mode': state.active,
    'recent_crashes': state.recentCrashes,
    'database_failed': state.databaseFailed,
    'database_phase': repairState.phase.name,
    'database_detail': repairState.detail,
    'log_count': logs.length,
    'logs': logs.map((entry) => entry.toJson()).toList(growable: false),
  };
  return jsonEncode(bundle);
}

final ValueNotifier<SgSafeModeSnapshot> _normalSafeMode =
    ValueNotifier<SgSafeModeSnapshot>(const SgSafeModeSnapshot.normal());

/// Safe mode notifier supplied by main.dart and overridden in tests.
final sgSafeModeProvider =
    Provider<ValueNotifier<SgSafeModeSnapshot>>((ref) => _normalSafeMode);
