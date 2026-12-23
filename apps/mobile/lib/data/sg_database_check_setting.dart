// @summary STN-15 database check setting: Run now or Daily options, default Daily, scope G, persisted through the platform bridge.
// SG:STN-15 — setting STN-15 "Database check" options Run now and Daily, default Daily, scope G, feature PRF-05.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../platform/sg_platform_bridge.dart';

/// Values for STN-15. `daily` runs an integrity check at most once in 24 hours.
enum SgDatabaseCheckMode { runNow, daily }

extension SgDatabaseCheckModeWire on SgDatabaseCheckMode {
  String get wireValue => switch (this) {
    SgDatabaseCheckMode.runNow => 'run_now',
    SgDatabaseCheckMode.daily => 'daily',
  };

  static SgDatabaseCheckMode fromWire(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return SgDatabaseCheckSetting.defaultMode;
    for (final mode in SgDatabaseCheckMode.values) {
      if (mode.wireValue == text) return mode;
    }
    throw FormatException('Unknown database check mode: "$value"');
  }
}

/// STN-15 metadata from docs/spec-data/settings.csv. Labels live in the ARB files.
abstract final class SgDatabaseCheckSetting {
  static const String id = 'STN-15';
  static const String groupLetter = 'N';
  static const String groupKey = 'groupAdvancedAndAbout';
  static const String labelKey = 'databaseCheckSettingLabel';
  static const String optionRunNowKey = 'databaseCheckOptionRunNow';
  static const String optionDailyKey = 'databaseCheckOptionDaily';
  static const SgDatabaseCheckMode defaultMode = SgDatabaseCheckMode.daily;
  static const String scope = 'G';
  static const String featureId = 'PRF-05';
  static const List<SgDatabaseCheckMode> options = <SgDatabaseCheckMode>[
    SgDatabaseCheckMode.runNow,
    SgDatabaseCheckMode.daily,
  ];
}

class SgDatabaseCheckModeNotifier extends Notifier<SgDatabaseCheckMode> {
  @override
  SgDatabaseCheckMode build() => SgDatabaseCheckModeWire.fromWire(
    ref.watch(sgInitialSettingsProvider).databaseCheckMode,
  );

  Future<void> setMode(SgDatabaseCheckMode mode) async {
    if (state == mode) return;
    await ref
        .read(sgPlatformBridgeProvider)
        .writeSetting(SgSettingKeys.databaseCheckMode, mode.wireValue);
    state = mode;
  }
}

final sgDatabaseCheckModeProvider =
    NotifierProvider<SgDatabaseCheckModeNotifier, SgDatabaseCheckMode>(
      SgDatabaseCheckModeNotifier.new,
    );
