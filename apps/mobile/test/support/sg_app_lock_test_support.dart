// @summary Test doubles and app builders for the app lock and registration lock tests: cheap PIN deriver, biometric platform, registration lock API and store.
// SG:PRV-14 SG:STC-01 SG:STC-02 SG:ACC-09 SG:STC-03 SG:SCR-007 SG:SCR-017
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';
import 'package:sargoshi/core/tiers/sg_device_tier.dart';
import 'package:sargoshi/data/sg_app_lock.dart';
import 'package:sargoshi/data/sg_identity_store.dart';
import 'package:sargoshi/data/sg_registration_lock.dart';
import 'package:sargoshi/features/security/application/sg_registration_lock_providers.dart';
import 'package:sargoshi/features/profile/application/sg_profile_providers.dart';
import 'package:sargoshi/l10n/generated/app_localizations.dart';
import 'package:sargoshi/platform/sg_app_lock_platform.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';
import 'package:sargoshi/shared/sg_bidi_text.dart';

import 'sg_test_support.dart';

/// Deterministic cheap verifier for widget and controller tests. The real
/// Argon2id derivation is tested separately through the Rust core.
Future<Uint8List> testAppLockPinDeriver(Uint8List pin, Uint8List blob) async {
  final out = Uint8List(32);
  for (var i = 0; i < out.length; i++) {
    out[i] = (pin[i % pin.length] ^ blob[i % blob.length] ^ i) & 0xff;
  }
  return out;
}

class FakeAppLockPlatform implements SgAppLockPlatform {
  bool available = true;
  bool authenticateResult = true;
  int availableCalls = 0;
  int authenticateCalls = 0;
  String? lastReason;
  String? lastFallbackLabel;

  @override
  Future<bool> isBiometricAvailable() async {
    availableCalls++;
    return available;
  }

  @override
  Future<bool> authenticateBiometric({
    required String reason,
    required String fallbackLabel,
  }) async {
    authenticateCalls++;
    lastReason = reason;
    lastFallbackLabel = fallbackLabel;
    return authenticateResult;
  }
}

class FakeRegistrationLockApi implements SgRegistrationLockApi {
  final List<String> setPins = <String>[];
  final List<String?> setCurrentPins = <String?>[];
  final List<String> setTokens = <String>[];
  final List<String> removedTokens = <String>[];
  final List<String> removeCurrentPins = <String>[];
  final List<String> statusTokens = <String>[];
  bool status = false;
  Object? statusError;
  Object? setError;
  Object? removeError;
  Completer<void>? setGate;
  Completer<void>? removeGate;
  bool closed = false;

  @override
  Future<bool> getStatus({required String accessToken}) async {
    statusTokens.add(accessToken);
    final gate = setGate;
    if (gate != null) await gate.future;
    final error = statusError;
    if (error != null) throw error;
    return status;
  }

  @override
  Future<void> setPin({
    required String accessToken,
    required String pin,
    String? currentPin,
  }) async {
    setPins.add(pin);
    setCurrentPins.add(currentPin);
    setTokens.add(accessToken);
    final gate = setGate;
    if (gate != null) await gate.future;
    final error = setError;
    if (error != null) throw error;
    status = true;
  }

  @override
  Future<void> removePin({
    required String accessToken,
    required String currentPin,
  }) async {
    removedTokens.add(accessToken);
    removeCurrentPins.add(currentPin);
    final gate = removeGate;
    if (gate != null) await gate.future;
    final error = removeError;
    if (error != null) throw error;
    status = false;
  }

  @override
  void close() {
    closed = true;
  }
}

class FakeRegistrationLockStore implements SgRegistrationLockStore {
  FakeRegistrationLockStore({this.state = const SgRegistrationLockState.off()});

  SgRegistrationLockState state;
  Object? loadError;
  Object? saveError;
  int saveCalls = 0;

  @override
  Future<SgRegistrationLockState> load() async {
    final error = loadError;
    if (error != null) throw error;
    return state;
  }

  @override
  Future<void> save(SgRegistrationLockState next) async {
    saveCalls++;
    final error = saveError;
    if (error != null) throw error;
    state = next;
  }
}

/// Builds a controller with the cheap test deriver.
SgAppLockController testAppLockController({
  required RecordingPlatformBridge bridge,
  required FakeAppLockPlatform platform,
  SgAppLockMode initialMode = SgAppLockMode.off,
  SgLockAfter initialLockAfter = SgLockAfter.oneMinute,
  int Function()? clockMs,
  SgAppLockPinDeriver? deriver,
}) {
  return SgAppLockController(
    bridge: bridge,
    platform: platform,
    initialMode: initialMode,
    initialLockAfter: initialLockAfter,
    deriver: deriver ?? testAppLockPinDeriver,
    clockMs: clockMs,
  );
}

/// Stores a lock credential in [bridge] through the real controller path.
Future<void> prepareAppLock(
  RecordingPlatformBridge bridge, {
  required SgAppLockMode mode,
  String pin = '482913',
  SgLockAfter lockAfter = SgLockAfter.oneMinute,
}) async {
  final controller = testAppLockController(
    bridge: bridge,
    platform: FakeAppLockPlatform(),
  );
  await controller.configure(mode: mode, lockAfter: lockAfter, pin: pin);
  controller.dispose();
}

List<Override> sgLockOverrides({
  RecordingPlatformBridge? bridge,
  FakeAppLockPlatform? platform,
  SgAppLockPinDeriver? deriver,
}) {
  return <Override>[
    sgPlatformBridgeProvider.overrideWithValue(
      bridge ?? RecordingPlatformBridge(),
    ),
    sgAppLockPlatformProvider.overrideWithValue(
      platform ?? FakeAppLockPlatform(),
    ),
    if (deriver != null) sgAppLockPinDeriverProvider.overrideWithValue(deriver),
  ];
}

List<Override> sgReglockOverrides({
  SgRegistrationLockApi? api,
  SgRegistrationLockStore? store,
  Future<SgLocalIdentity?> Function()? accountLoader,
}) {
  return <Override>[
    sgRegistrationLockApiProvider.overrideWithValue(
      api ?? FakeRegistrationLockApi(),
    ),
    sgRegistrationLockStoreProvider.overrideWithValue(
      store ?? FakeRegistrationLockStore(),
    ),
    sgLocalAccountProvider.overrideWith(
      (ref) => accountLoader == null ? null : accountLoader(),
    ),
  ];
}

Widget sgLockTestApp({
  required Widget home,
  Locale locale = const Locale('en'),
  TextScaler textScaler = TextScaler.noScaling,
  String themeId = 'dusk',
  List<Override> overrides = const <Override>[],
  List<RouteSettings>? pushedRoutes,
  Map<String, WidgetBuilder>? routes,
  GlobalKey<NavigatorState>? navigatorKey,
  FakeAppLockPlatform? appLockPlatform,
  RecordingPlatformBridge? bridge,
  SgInitialSettings initialSettings = const SgInitialSettings(),
}) {
  final resolved = SgThemeData.resolve(themeId: themeId, accentId: 'dawn');
  return ProviderScope(
    key: UniqueKey(),
    overrides: <Override>[
      ...sgLockOverrides(platform: appLockPlatform, bridge: bridge),
      sgDeviceFactsProvider.overrideWithValue(testT2Facts),
      sgInitialSettingsProvider.overrideWithValue(initialSettings),
      ...overrides,
    ],
    child: SgThemeScope(
      controller: SgThemeController(themeId: themeId, accentId: 'dawn'),
      child: MaterialApp(
        key: UniqueKey(),
        debugShowCheckedModeBanner: false,
        navigatorKey: navigatorKey,
        locale: locale,
        supportedLocales: SgLocalizations.supportedLocales,
        localizationsDelegates: SgLocalizations.localizationsDelegates,
        theme: resolved.themeData,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: child ?? const SizedBox.shrink(),
        ),
        routes: routes ?? const <String, WidgetBuilder>{},
        onGenerateRoute: (settings) {
          pushedRoutes?.add(settings);
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) =>
                Scaffold(body: Center(child: Text('route:${settings.name}'))),
          );
        },
        home: KeyedSubtree(key: UniqueKey(), child: home),
      ),
    ),
  );
}

Finder sgLockText(String fragment) => find.byWidgetPredicate(
  (widget) =>
      (widget is SgBidiText && widget.text.contains(fragment)) ||
      (widget is Text && (widget.data ?? '').contains(fragment)),
);
