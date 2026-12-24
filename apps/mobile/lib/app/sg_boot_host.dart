// @summary Instant start app host: paints the cached shell from a startup snapshot and rebuilds its providers when post-first-frame hydration updates facts, settings or Safe mode.
// SG:PRF-03 — the shell is mounted from the cached snapshot without waiting for platform reads or database bootstrap.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/tiers/sg_device_tier.dart';
import '../data/sg_database_providers.dart';
import '../data/sg_database_runtime.dart';
import '../data/sg_instant_start.dart';
import '../data/sg_safe_mode.dart';
import '../platform/sg_platform_bridge.dart';
import 'sargoshi_app.dart';

class SargoshiBootHost extends StatelessWidget {
  const SargoshiBootHost({
    super.key,
    required this.bridge,
    required this.snapshot,
    required this.safeMode,
    required this.runtime,
  });

  final SgPlatformBridge bridge;
  final ValueNotifier<SgStartupSnapshot> snapshot;
  final ValueNotifier<SgSafeModeSnapshot> safeMode;
  final SgDatabaseRuntime runtime;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<SgStartupSnapshot>(
      valueListenable: snapshot,
      builder: (context, current, _) => ProviderScope(
        overrides: [
          sgPlatformBridgeProvider.overrideWithValue(bridge),
          sgDeviceFactsProvider.overrideWithValue(current.facts),
          sgInitialSettingsProvider.overrideWithValue(current.settings),
          sgDatabaseRuntimeProvider.overrideWithValue(runtime),
          sgSafeModeProvider.overrideWithValue(safeMode),
        ],
        child: SargoshiApp(
          databaseRuntime: runtime,
          initialSafeMode: current.safeMode,
          deferDatabaseStart: true,
        ),
      ),
    );
  }
}
