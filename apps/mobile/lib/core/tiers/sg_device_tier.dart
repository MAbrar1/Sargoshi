// @summary Device tier detection T1 to T3 from real device facts, with a persisted manual override and one Riverpod provider every feature reads.
// SG:ENG-06 — tier detection uses RAM, the Android low-RAM flag, SDK level and thermal status; manual override is stored on the device.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/sg_platform_bridge.dart';

enum SgDeviceTier { t1, t2, t3 }

enum SgSocClass { entry, mid, flagship }

const int _kib = 1024;
const int _gib = 1024 * 1024 * 1024;

/// T1 has about 3 GB RAM; Android reports a little less than the marketed size.
const int sgLowRamCeilingBytes = 3584 * _kib * _kib; // 3.5 GiB
const int sgFlagshipRamFloorBytes = 7 * _gib; // about 8 GB marketed RAM
const int sgAndroid15Sdk = 35;

extension SgDeviceTierWire on SgDeviceTier {
  static SgDeviceTier? fromWire(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    for (final tier in SgDeviceTier.values) {
      if (tier.name == text) return tier;
    }
    throw FormatException('Unknown device tier override: "$value"');
  }

  SgDeviceTier get lowered => switch (this) {
    SgDeviceTier.t3 => SgDeviceTier.t2,
    SgDeviceTier.t2 => SgDeviceTier.t1,
    SgDeviceTier.t1 => SgDeviceTier.t1,
  };
}

/// Result of tier detection, kept explicit so tests and diagnostics can see why a tier was chosen.
class SgTierAssessment {
  const SgTierAssessment({
    required this.tier,
    required this.baseTier,
    required this.socClass,
    required this.thermalThrottled,
  });

  final SgDeviceTier tier;
  final SgDeviceTier baseTier;
  final SgSocClass socClass;
  final bool thermalThrottled;
}

/// Detects the tier from device facts. Android has no public SoC performance class, so the low-RAM flag,
/// total RAM and SDK level act as the SoC class proxy, and a hot thermal state lowers the tier by one.
SgTierAssessment assessDeviceTier(SgDeviceFacts facts) {
  final SgDeviceTier base;
  if (facts.isLowRamDevice || facts.totalRamBytes <= sgLowRamCeilingBytes) {
    base = SgDeviceTier.t1;
  } else if (facts.totalRamBytes >= sgFlagshipRamFloorBytes &&
      facts.androidSdkInt >= sgAndroid15Sdk) {
    base = SgDeviceTier.t3;
  } else {
    base = SgDeviceTier.t2;
  }
  final socClass = switch (base) {
    SgDeviceTier.t1 => SgSocClass.entry,
    SgDeviceTier.t2 => SgSocClass.mid,
    SgDeviceTier.t3 => SgSocClass.flagship,
  };
  final throttled = facts.thermalStatus.index >= SgThermalStatus.severe.index;
  return SgTierAssessment(
    tier: throttled ? base.lowered : base,
    baseTier: base,
    socClass: socClass,
    thermalThrottled: throttled,
  );
}

SgDeviceTier detectDeviceTier(SgDeviceFacts facts) =>
    assessDeviceTier(facts).tier;

/// Real device facts are loaded once in main() and injected here; there is no silent fallback tier.
final sgDeviceFactsProvider = Provider<SgDeviceFacts>(
  (ref) => throw StateError(
    'sgDeviceFactsProvider must be overridden with facts from the Android host',
  ),
);

final sgDetectedTierProvider = Provider<SgDeviceTier>(
  (ref) => detectDeviceTier(ref.watch(sgDeviceFactsProvider)),
);

/// Persisted manual override (scope G, D). Null means use the detected tier.
class SgTierOverrideNotifier extends Notifier<SgDeviceTier?> {
  @override
  SgDeviceTier? build() => SgDeviceTierWire.fromWire(
    ref.watch(sgInitialSettingsProvider).tierOverride,
  );

  Future<void> setOverride(SgDeviceTier? tier) async {
    if (state == tier) return;
    await ref
        .read(sgPlatformBridgeProvider)
        .writeSetting(SgSettingKeys.tierOverride, tier?.name ?? '');
    state = tier;
  }
}

final sgTierOverrideProvider =
    NotifierProvider<SgTierOverrideNotifier, SgDeviceTier?>(
      SgTierOverrideNotifier.new,
    );

/// The single tier provider every feature reads.
final sgDeviceTierProvider = Provider<SgDeviceTier>((ref) {
  final override = ref.watch(sgTierOverrideProvider);
  if (override != null) return override;
  return ref.watch(sgDetectedTierProvider);
});
