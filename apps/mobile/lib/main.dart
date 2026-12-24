// @summary Sargoshi app entry point: loads real device facts and settings from the Android host, runs the crash-loop startup gate over the database bootstrap, then starts the token-driven shell under one ProviderScope.
// SG:ENG-03
// SG:ENG-06 — device facts and the persisted tier override are loaded once before the first frame.
// SG:STG-06 — the persisted Lite UI mode is loaded here and applied through providers.
// SG:PRF-07 — the native crash counter and database bootstrap run before the shell; repeated crashes start Safe mode.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app/sargoshi_app.dart';
import 'core/tiers/sg_device_tier.dart';
import 'data/sg_database_check_setting.dart';
import 'data/sg_database_key_file.dart';
import 'data/sg_database_providers.dart';
import 'data/sg_database_runtime.dart';
import 'data/sg_safe_mode.dart';
import 'platform/sg_database_key.dart';
import 'platform/sg_platform_bridge.dart';
import 'superwall_setup.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureSuperwall();
  const bridge = MethodChannelSgPlatformBridge();
  final facts = await bridge.readDeviceFacts();
  final liteUiMode = await bridge.readSetting(SgSettingKeys.liteUiMode);
  final tierOverride = await bridge.readSetting(SgSettingKeys.tierOverride);
  final appLanguage = await bridge.readSetting(SgSettingKeys.appLanguage);
  final numberStyle = await bridge.readSetting(SgSettingKeys.numberStyle);
  final databaseCheckMode = await bridge.readSetting(
    SgSettingKeys.databaseCheckMode,
  );
  final supportDirectory = await getApplicationSupportDirectory();
  final databaseRuntime = SgDatabaseRuntime(
    supportDirectory: supportDirectory,
    keyStore: Platform.isAndroid
        ? const MethodChannelSgDatabaseKeyStore()
        : FileSgDatabaseKeyStore(supportDirectory),
    mode: SgDatabaseCheckModeWire.fromWire(databaseCheckMode),
  );
  final startup = await SgStartupGate(
    bridge: bridge,
    runtime: databaseRuntime,
  ).bootstrap();
  final safeMode = ValueNotifier<SgSafeModeSnapshot>(
    SgSafeModeSnapshot(
      active: startup.safeMode,
      recentCrashes: startup.recentCrashes,
      databaseFailed: startup.databaseFailure != null,
    ),
  );
  runApp(
    ProviderScope(
      overrides: [
        sgPlatformBridgeProvider.overrideWithValue(bridge),
        sgDeviceFactsProvider.overrideWithValue(facts),
        sgInitialSettingsProvider.overrideWithValue(
          SgInitialSettings(
            liteUiMode: liteUiMode ?? 'auto',
            tierOverride: tierOverride ?? '',
            appLanguage: appLanguage ?? 'system',
            numberStyle: numberStyle ?? 'western',
            databaseCheckMode: databaseCheckMode ?? 'daily',
          ),
        ),
        sgDatabaseRuntimeProvider.overrideWithValue(databaseRuntime),
        sgSafeModeProvider.overrideWithValue(safeMode),
      ],
      child: SargoshiApp(databaseRuntime: databaseRuntime),
    ),
  );
}
