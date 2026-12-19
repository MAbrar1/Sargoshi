// @summary Lite UI (NET-01) and setting STG-06: Auto/On/Off mode, the resolved lite profile (no blur, no shadows, 150 ms transitions, small caches) and its Riverpod providers.
// SG:NET-01 — Lite UI removes blur and shadows, shortens transitions to 150 ms, shrinks caches and enables the list fast path.
// SG:STG-06 — setting STG-06 "Lite UI" options Auto, On, Off with default Auto, scope G and D, persisted on the device.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../platform/sg_platform_bridge.dart';
import '../theme/generated/sargoshi_tokens.g.dart';
import '../tiers/sg_device_tier.dart';

enum SgLiteUiMode { auto, on, off }

extension SgLiteUiModeWire on SgLiteUiMode {
  static SgLiteUiMode fromWire(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return SgLiteUiMode.auto;
    for (final mode in SgLiteUiMode.values) {
      if (mode.name == text) return mode;
    }
    throw FormatException('Unknown Lite UI mode: "$value"');
  }
}

/// STG-06 metadata from docs/spec-data/settings.csv.
abstract final class SgLiteUiSetting {
  static const String id = 'STG-06';
  static const String featureId = 'NET-01';
  static const String group = 'Media and storage';
  static const String label = 'Lite UI';
  static const List<SgLiteUiMode> options = [
    SgLiteUiMode.auto,
    SgLiteUiMode.on,
    SgLiteUiMode.off,
  ];
  static const SgLiteUiMode defaultMode = SgLiteUiMode.auto;
  static const String scope = 'G, D';
}

const Duration sgLiteTransitionDuration = Duration(milliseconds: 150);
const int sgLiteImageCacheBytes = 16 * 1024 * 1024;
const int sgStandardImageCacheBytes = 64 * 1024 * 1024;
const double sgStandardListCacheExtent = 250;

/// Resolved Lite UI behaviour for the current tier and setting.
class SgLiteProfile {
  const SgLiteProfile({
    required this.enabled,
    required this.blurEnabled,
    required this.shadowsEnabled,
    required this.transitionDuration,
    required this.imageCacheMaxBytes,
    required this.listCacheExtent,
    required this.glassEnabled,
  });

  final bool enabled;
  final bool blurEnabled;
  final bool shadowsEnabled;
  final Duration transitionDuration;
  final int imageCacheMaxBytes;
  final double listCacheExtent;
  final bool glassEnabled;

  bool get fastListPath => enabled;

  factory SgLiteProfile.fromEnabled(bool enabled) {
    if (enabled) {
      return const SgLiteProfile(
        enabled: true,
        blurEnabled: false,
        shadowsEnabled: false,
        transitionDuration: sgLiteTransitionDuration,
        imageCacheMaxBytes: sgLiteImageCacheBytes,
        listCacheExtent: 0,
        glassEnabled: false,
      );
    }
    return SgLiteProfile(
      enabled: false,
      blurEnabled: true,
      shadowsEnabled: true,
      transitionDuration: SgTokens.motion.standard,
      imageCacheMaxBytes: sgStandardImageCacheBytes,
      listCacheExtent: sgStandardListCacheExtent,
      glassEnabled: true,
    );
  }
}

class SgLiteUiModeNotifier extends Notifier<SgLiteUiMode> {
  @override
  SgLiteUiMode build() => SgLiteUiModeWire.fromWire(
    ref.watch(sgInitialSettingsProvider).liteUiMode,
  );

  Future<void> setMode(SgLiteUiMode mode) async {
    if (state == mode) return;
    state = mode;
    await ref
        .read(sgPlatformBridgeProvider)
        .writeSetting(SgSettingKeys.liteUiMode, mode.name);
  }
}

final sgLiteUiModeProvider =
    NotifierProvider<SgLiteUiModeNotifier, SgLiteUiMode>(
      SgLiteUiModeNotifier.new,
    );

/// Auto turns Lite UI on for T1 phones; On forces it on; Off forces it off.
final sgLiteUiProfileProvider = Provider<SgLiteProfile>((ref) {
  final mode = ref.watch(sgLiteUiModeProvider);
  final tier = ref.watch(sgDeviceTierProvider);
  final enabled = switch (mode) {
    SgLiteUiMode.on => true,
    SgLiteUiMode.off => false,
    SgLiteUiMode.auto => tier == SgDeviceTier.t1,
  };
  return SgLiteProfile.fromEnabled(enabled);
});

/// Applies cache limits for the resolved profile and restores the previous limit when removed.
class SgLiteProfileBinder extends ConsumerStatefulWidget {
  const SgLiteProfileBinder({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<SgLiteProfileBinder> createState() =>
      _SgLiteProfileBinderState();
}

class _SgLiteProfileBinderState extends ConsumerState<SgLiteProfileBinder> {
  int? _previousBytes;

  @override
  void initState() {
    super.initState();
    _previousBytes = PaintingBinding.instance.imageCache.maximumSizeBytes;
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(sgLiteUiProfileProvider);
    final cache = PaintingBinding.instance.imageCache;
    if (cache.maximumSizeBytes != profile.imageCacheMaxBytes) {
      cache.maximumSizeBytes = profile.imageCacheMaxBytes;
    }
    return widget.child;
  }

  @override
  void dispose() {
    final previous = _previousBytes;
    if (previous != null) {
      PaintingBinding.instance.imageCache.maximumSizeBytes = previous;
    }
    super.dispose();
  }
}
