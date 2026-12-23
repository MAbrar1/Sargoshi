// @summary Tests for the STN-15 Database check setting: metadata from settings.csv, model defaults, wire parsing and persisted Run now/Daily changes.
// SG:STN-15 — settings row STN-15 Database check options Run now and Daily, default Daily, scope G.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/core/l10n/sg_language.dart';
import 'package:sargoshi/data/sg_database_check_setting.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../support/sg_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('STN-15 metadata matches the settings catalogue row', () {
    final row = File(
      '../../docs/spec-data/settings.csv',
    ).readAsLinesSync().firstWhere((line) => line.startsWith('STN-15,'));
    final columns = row.split(',');
    expect(columns[0], SgDatabaseCheckSetting.id);
    expect(columns[1], SgDatabaseCheckSetting.groupLetter);
    expect(columns[2], 'Advanced and About');
    expect(columns[3], 'Database check');
    expect(SgDatabaseCheckSetting.options.map((m) => m.wireValue), <String>[
      'run_now',
      'daily',
    ]);
    expect(SgDatabaseCheckSetting.defaultMode, SgDatabaseCheckMode.daily);
    expect(SgDatabaseCheckSetting.scope, 'G');
    expect(SgDatabaseCheckSetting.featureId, 'PRF-05');
    expect(columns[6], 'Daily');
    expect(columns[7], SgDatabaseCheckSetting.scope);
    expect(columns[8], SgDatabaseCheckSetting.featureId);
    expect(row, contains('"Run now, Daily"'));
  });

  test('wire parsing defaults to Daily and rejects unknown values', () {
    expect(SgDatabaseCheckModeWire.fromWire(null), SgDatabaseCheckMode.daily);
    expect(SgDatabaseCheckModeWire.fromWire(''), SgDatabaseCheckMode.daily);
    expect(SgDatabaseCheckModeWire.fromWire('daily'), SgDatabaseCheckMode.daily);
    expect(
      SgDatabaseCheckModeWire.fromWire('run_now'),
      SgDatabaseCheckMode.runNow,
    );
    expect(
      () => SgDatabaseCheckModeWire.fromWire('hourly'),
      throwsFormatException,
    );
  });

  test('changing Database check persists run_now or daily through the platform bridge', () async {
    final bridge = RecordingPlatformBridge(
      settings: <String, String?>{SgSettingKeys.databaseCheckMode: 'daily'},
    );
    final container = ProviderContainer(
      overrides: [
        sgPlatformBridgeProvider.overrideWithValue(bridge),
        sgInitialSettingsProvider.overrideWithValue(
          const SgInitialSettings(databaseCheckMode: 'daily'),
        ),
      ],
    );
    addTearDown(container.dispose);
    final notifier = container.read(sgDatabaseCheckModeProvider.notifier);
    expect(
      container.read(sgDatabaseCheckModeProvider),
      SgDatabaseCheckMode.daily,
    );
    await notifier.setMode(SgDatabaseCheckMode.runNow);
    expect(
      container.read(sgDatabaseCheckModeProvider),
      SgDatabaseCheckMode.runNow,
    );
    expect(bridge.writes[SgSettingKeys.databaseCheckMode], 'run_now');
    await notifier.setMode(SgDatabaseCheckMode.daily);
    expect(bridge.writes[SgSettingKeys.databaseCheckMode], 'daily');
    expect(container.read(sgAppLanguageProvider), SgAppLanguage.system);
  });
}
