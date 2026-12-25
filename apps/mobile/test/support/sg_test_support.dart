// @summary Shared test support for provider scopes: a recording platform bridge, concrete device facts and a scope builder.
// SG:ENG-06 SG:STG-06 SG:CMP-01
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/l10n/sg_language.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';
import 'package:sargoshi/core/tiers/sg_device_tier.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

const SgDeviceFacts testT1Facts = SgDeviceFacts(
  totalRamBytes: 3 * 1024 * 1024 * 1024,
  isLowRamDevice: true,
  socManufacturer: 'Test',
  socModel: 'Entry',
  androidSdkInt: 30,
  thermalStatus: SgThermalStatus.none,
);

const SgDeviceFacts testT2Facts = SgDeviceFacts(
  totalRamBytes: 4 * 1024 * 1024 * 1024,
  isLowRamDevice: false,
  socManufacturer: 'Test',
  socModel: 'Mid',
  androidSdkInt: 33,
  thermalStatus: SgThermalStatus.none,
);

const SgDeviceFacts testT3Facts = SgDeviceFacts(
  totalRamBytes: 12 * 1024 * 1024 * 1024,
  isLowRamDevice: false,
  socManufacturer: 'Test',
  socModel: 'Flagship',
  androidSdkInt: 36,
  thermalStatus: SgThermalStatus.none,
);

class RecordingPlatformBridge implements SgPlatformBridge {
  RecordingPlatformBridge({
    Map<String, String?>? settings,
    this.failWrites = false,
    this.startupState = const SgStartupState(recentCrashes: 0, safeMode: false),
  }) : settings = {...?settings};

  final Map<String, String?> settings;
  bool failWrites;
  int failNextReads = 0;
  final SgStartupState startupState;
  final Map<String, String> writes = <String, String>{};
  int healthyMarks = 0;
  int crashHistoryClears = 0;

  @override
  Future<SgStartupState> beginStartup() async => startupState;

  @override
  Future<void> markStartupHealthy() async {
    healthyMarks++;
  }

  @override
  Future<void> clearCrashHistory() async {
    crashHistoryClears++;
  }

  @override
  Future<SgDeviceFacts> readDeviceFacts() async => testT2Facts;

  @override
  Future<String?> readSetting(String key) async {
    if (failNextReads > 0) {
      failNextReads--;
      throw StateError('Platform read failed');
    }
    return settings[key];
  }

  @override
  Future<void> writeSetting(String key, String value) async {
    if (failWrites) throw StateError('Platform write failed');
    writes[key] = value;
    settings[key] = value;
  }
}

Widget sgTestScope({
  required Widget child,
  SgDeviceFacts facts = testT2Facts,
  String liteUiMode = 'auto',
  String tierOverride = '',
  String appLanguage = 'system',
  String numberStyle = 'western',
  Locale? systemLocale,
  RecordingPlatformBridge? bridge,
  List<Override> overrides = const <Override>[],
}) {
  final platformBridge = bridge ?? RecordingPlatformBridge();
  return ProviderScope(
    overrides: [
      ...overrides,
      sgPlatformBridgeProvider.overrideWithValue(platformBridge),
      sgDeviceFactsProvider.overrideWithValue(facts),
      sgInitialSettingsProvider.overrideWithValue(
        SgInitialSettings(
          liteUiMode: liteUiMode,
          tierOverride: tierOverride,
          appLanguage: appLanguage,
          numberStyle: numberStyle,
        ),
      ),
      if (systemLocale != null)
        sgSystemLocaleProvider.overrideWithValue(systemLocale),
    ],
    child: child,
  );
}

/// Wraps one control preview in a resolved Sargoshi theme for widget and golden tests.
Widget sgControlTestApp({
  required Widget child,
  String themeId = 'dusk',
  String accentId = 'dawn',
  TextDirection direction = TextDirection.ltr,
  TextScaler textScaler = TextScaler.noScaling,
}) {
  final resolved = SgThemeData.resolve(themeId: themeId, accentId: accentId);
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: resolved.themeData,
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: textScaler),
      child: app ?? const SizedBox.shrink(),
    ),
    home: Scaffold(
      backgroundColor: resolved.tokenTheme.bg,
      body: Directionality(
        textDirection: direction,
        child: Center(child: child),
      ),
    ),
  );
}
