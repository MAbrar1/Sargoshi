// @summary STN-14 Advanced and About Safe mode action: metadata from settings.csv and the real "Restart in Safe mode" action that starts Safe mode and records ALR-24.
// SG:STN-14 — setting STN-14 "Safe mode" option "Restart in Safe mode", default n/a, scope G, feature PRF-07.
// SG:PRF-07 — the manual Safe mode action uses the same Safe mode state as the crash-loop breaker.
// SG:ALR-24 — starting Safe mode manually records the persisted Safe mode Notice alert.
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'sg_database_runtime.dart';
import 'sg_safe_mode.dart';

/// STN-14 metadata from docs/spec-data/settings.csv. Labels live in the ARB files.
abstract final class SgSafeModeSetting {
  static const String id = 'STN-14';
  static const String groupLetter = 'N';
  static const String groupKey = 'groupAdvancedAndAbout';
  static const String labelKey = 'stn14Label';
  static const String actionKey = 'stn14RestartInSafeMode';
  static const String settingText = 'Safe mode';
  static const String optionsText = 'Restart in Safe mode';
  static const String defaultValue = 'n/a';
  static const String scope = 'G';
  static const String featureId = 'PRF-07';
}

/// Starts Safe mode now: records ALR-24 in the encrypted database when the
/// runtime is available and turns Safe mode on for this session.
Future<void> sgRestartInSafeMode({
  required SgDatabaseRuntime? runtime,
  required ValueNotifier<SgSafeModeSnapshot> notifier,
  int Function()? clockMs,
}) async {
  final now = clockMs == null ? DateTime.now().millisecondsSinceEpoch : clockMs();
  final current = notifier.value;
  if (runtime != null) {
    final db = await runtime.database();
    await db.insertSecurityAlert(
      alertId: 'ALR-24',
      severity: 'notice',
      titleKey: 'alr24Title',
      bodyKey: 'alr24Body',
      detailJson: jsonEncode(<String, Object?>{
        'recentCrashes': current.recentCrashes,
        'manual': true,
        'atMs': now,
      }),
      createdAtMs: now,
    );
  }
  notifier.value = SgSafeModeSnapshot(
    active: true,
    recentCrashes: current.recentCrashes,
    databaseFailed: current.databaseFailed,
  );
}
