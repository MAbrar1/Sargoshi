// @summary Sargoshi app entry point: configures Superwall, paints the cached shell from the startup cache on the first frame, then hydrates platform facts, settings, the crash-loop gate and the encrypted database bootstrap after first paint.
// SG:ENG-03
// SG:ENG-06 — device facts are hydrated after the cached first frame and update providers.
// SG:STG-06 — persisted settings come from the startup cache first and refresh after paint.
// SG:PRF-03 — first frame comes from the cached shell; database, crash gate and non-critical services start after first paint.
// SG:PRF-07 — the native crash counter and database bootstrap hydrate after first paint and turn Safe mode on when repeated crashes are found.
import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app/sg_boot_host.dart';
import 'core/errors/sg_error.dart';
import 'core/logging/sg_log.dart';
import 'data/sg_database_check_setting.dart';
import 'data/sg_database_key_file.dart';
import 'data/sg_database_runtime.dart';
import 'data/sg_instant_start.dart';
import 'data/sg_safe_mode.dart';
import 'platform/sg_database_key.dart';
import 'platform/sg_platform_bridge.dart';
import 'superwall_setup.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureSuperwall();
  const bridge = MethodChannelSgPlatformBridge();
  final supportDirectory = await getApplicationSupportDirectory();
  final cache = SgStartupCache(supportDirectory);
  var snapshot = await cache.read();
  if (snapshot == null) {
    // First launch has no cache yet: read facts and settings once, then paint.
    final facts = await bridge.readDeviceFacts();
    final settings = await sgReadStartupSettings(bridge);
    snapshot = SgStartupSnapshot(
      settings: settings,
      facts: facts,
      safeMode: const SgSafeModeSnapshot.normal(),
    );
  }
  final databaseRuntime = SgDatabaseRuntime(
    supportDirectory: supportDirectory,
    keyStore: Platform.isAndroid
        ? const MethodChannelSgDatabaseKeyStore()
        : FileSgDatabaseKeyStore(supportDirectory),
    mode: SgDatabaseCheckModeWire.fromWire(snapshot.settings.databaseCheckMode),
  );
  final safeMode = ValueNotifier<SgSafeModeSnapshot>(snapshot.safeMode);
  final snapshotNotifier = ValueNotifier<SgStartupSnapshot>(snapshot);
  final trace = SgFirstFrameTrace()..start();
  runApp(
    SargoshiBootHost(
      bridge: bridge,
      snapshot: snapshotNotifier,
      safeMode: safeMode,
      runtime: databaseRuntime,
    ),
  );
  WidgetsBinding.instance.addPostFrameCallback((_) {
    trace.markFirstFrame();
    final controller = SgInstantStartController(
      bridge: bridge,
      runtime: databaseRuntime,
      cache: cache,
      snapshotNotifier: snapshotNotifier,
      safeModeNotifier: safeMode,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_hydrateStartup(controller, trace.firstFrameMs));
    });
  });
}

Future<void> _hydrateStartup(
  SgInstantStartController controller,
  int? firstFrameMs,
) async {
  try {
    await controller.hydrate(firstFrameMs: firstFrameMs);
  } on Object catch (error) {
    SgLog.error(
      'ui.startup',
      SgAppError(
        kind: SgErrorKind.ui,
        code: 'startup.hydrate',
        summary: error.runtimeType.toString(),
      ),
    );
  }
}
