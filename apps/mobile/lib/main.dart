// @summary Sargoshi app entry point: loads real device facts and settings from the Android host, then starts the token-driven shell under one ProviderScope.
// SG:ENG-03
// SG:ENG-06 — device facts and the persisted tier override are loaded once before the first frame.
// SG:STG-06 — the persisted Lite UI mode is loaded here and applied through providers.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/sargoshi_app.dart';
import 'core/tiers/sg_device_tier.dart';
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
          ),
        ),
      ],
      child: const SargoshiApp(),
    ),
  );
}
