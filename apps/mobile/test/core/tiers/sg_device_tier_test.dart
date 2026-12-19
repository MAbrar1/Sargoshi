// @summary Tests for device tier detection, thermal downgrade and the persisted manual override provider.
// SG:ENG-06
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/core/tiers/sg_device_tier.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../../support/sg_test_support.dart';

SgDeviceFacts _facts({
  required int ramGiB,
  bool lowRam = false,
  int sdk = 33,
  SgThermalStatus thermal = SgThermalStatus.none,
}) {
  return SgDeviceFacts(
    totalRamBytes: ramGiB * 1024 * 1024 * 1024,
    isLowRamDevice: lowRam,
    socManufacturer: 'Test',
    socModel: 'Test',
    androidSdkInt: sdk,
    thermalStatus: thermal,
  );
}

void main() {
  test('T1 is detected from the low-RAM flag or 3 GB class RAM', () {
    expect(assessDeviceTier(_facts(ramGiB: 3)).tier, SgDeviceTier.t1);
    expect(assessDeviceTier(_facts(ramGiB: 3)).socClass, SgSocClass.entry);
    expect(
      assessDeviceTier(_facts(ramGiB: 6, lowRam: true)).tier,
      SgDeviceTier.t1,
    );
    expect(assessDeviceTier(_facts(ramGiB: 3, sdk: 36)).tier, SgDeviceTier.t1);
  });

  test('T2 is the typical 4 GB entry phone', () {
    final assessment = assessDeviceTier(_facts(ramGiB: 4, sdk: 33));
    expect(assessment.tier, SgDeviceTier.t2);
    expect(assessment.socClass, SgSocClass.mid);
    expect(assessment.thermalThrottled, isFalse);
  });

  test('T3 needs flagship RAM and Android 15 or newer', () {
    expect(assessDeviceTier(_facts(ramGiB: 12, sdk: 36)).tier, SgDeviceTier.t3);
    expect(
      assessDeviceTier(_facts(ramGiB: 12, sdk: 36)).socClass,
      SgSocClass.flagship,
    );
    expect(assessDeviceTier(_facts(ramGiB: 12, sdk: 34)).tier, SgDeviceTier.t2);
    expect(assessDeviceTier(_facts(ramGiB: 6, sdk: 36)).tier, SgDeviceTier.t2);
  });

  test('severe thermal status lowers the tier by one and marks throttling', () {
    final hotT3 = assessDeviceTier(
      _facts(ramGiB: 12, sdk: 36, thermal: SgThermalStatus.severe),
    );
    expect(hotT3.tier, SgDeviceTier.t2);
    expect(hotT3.baseTier, SgDeviceTier.t3);
    expect(hotT3.thermalThrottled, isTrue);

    final hotT2 = assessDeviceTier(
      _facts(ramGiB: 4, sdk: 33, thermal: SgThermalStatus.critical),
    );
    expect(hotT2.tier, SgDeviceTier.t1);
    expect(hotT2.thermalThrottled, isTrue);

    final warmT2 = assessDeviceTier(
      _facts(ramGiB: 4, sdk: 33, thermal: SgThermalStatus.moderate),
    );
    expect(warmT2.tier, SgDeviceTier.t2);
    expect(warmT2.thermalThrottled, isFalse);

    final hotT1 = assessDeviceTier(
      _facts(ramGiB: 3, thermal: SgThermalStatus.emergency),
    );
    expect(hotT1.tier, SgDeviceTier.t1);
  });

  test(
    'manual override changes the single tier provider and persists the choice',
    () async {
      final bridge = RecordingPlatformBridge();
      final container = ProviderContainer.test(
        overrides: [
          sgPlatformBridgeProvider.overrideWithValue(bridge),
          sgDeviceFactsProvider.overrideWithValue(testT2Facts),
          sgInitialSettingsProvider.overrideWithValue(
            const SgInitialSettings(),
          ),
        ],
      );
      expect(container.read(sgDeviceTierProvider), SgDeviceTier.t2);
      expect(container.read(sgDetectedTierProvider), SgDeviceTier.t2);

      await container
          .read(sgTierOverrideProvider.notifier)
          .setOverride(SgDeviceTier.t1);
      expect(container.read(sgDeviceTierProvider), SgDeviceTier.t1);
      expect(container.read(sgDetectedTierProvider), SgDeviceTier.t2);
      expect(bridge.writes[SgSettingKeys.tierOverride], 't1');

      await container
          .read(sgTierOverrideProvider.notifier)
          .setOverride(SgDeviceTier.t3);
      expect(container.read(sgDeviceTierProvider), SgDeviceTier.t3);
      expect(bridge.writes[SgSettingKeys.tierOverride], 't3');

      await container.read(sgTierOverrideProvider.notifier).setOverride(null);
      expect(container.read(sgDeviceTierProvider), SgDeviceTier.t2);
      expect(bridge.writes[SgSettingKeys.tierOverride], '');
    },
  );

  test('a failed platform write leaves the tier override unchanged', () async {
    final container = ProviderContainer.test(
      overrides: [
        sgPlatformBridgeProvider.overrideWithValue(
          RecordingPlatformBridge(failWrites: true),
        ),
        sgDeviceFactsProvider.overrideWithValue(testT2Facts),
        sgInitialSettingsProvider.overrideWithValue(const SgInitialSettings()),
      ],
    );
    await expectLater(
      container
          .read(sgTierOverrideProvider.notifier)
          .setOverride(SgDeviceTier.t1),
      throwsStateError,
    );
    expect(container.read(sgTierOverrideProvider), isNull);
    expect(container.read(sgDeviceTierProvider), SgDeviceTier.t2);
  });

  test('a saved override is loaded at startup and invalid wire values are rejected', () {
    final container = ProviderContainer.test(
      overrides: [
        sgPlatformBridgeProvider.overrideWithValue(RecordingPlatformBridge()),
        sgDeviceFactsProvider.overrideWithValue(testT1Facts),
        sgInitialSettingsProvider.overrideWithValue(
          const SgInitialSettings(tierOverride: 't3'),
        ),
      ],
    );
    expect(container.read(sgDetectedTierProvider), SgDeviceTier.t1);
    expect(container.read(sgDeviceTierProvider), SgDeviceTier.t3);

    expect(() => SgDeviceTierWire.fromWire('t9'), throwsFormatException);
    expect(SgDeviceTierWire.fromWire(''), isNull);
  });

  test('device facts parser validates every native field', () {
    final good = <Object?, Object?>{
      'totalRamBytes': 4 * 1024 * 1024 * 1024,
      'isLowRamDevice': false,
      'socManufacturer': 'QTI',
      'socModel': 'SM',
      'androidSdkInt': 33,
      'thermalStatus': SgThermalStatus.severe.index,
    };
    final parsed = SgDeviceFacts.fromMap(good);
    expect(parsed.thermalStatus, SgThermalStatus.severe);
    expect(
      () => SgDeviceFacts.fromMap({...good, 'totalRamBytes': 0}),
      throwsFormatException,
    );
    expect(
      () => SgDeviceFacts.fromMap({...good, 'thermalStatus': 9}),
      throwsFormatException,
    );
    expect(
      () => SgDeviceFacts.fromMap({...good, 'isLowRamDevice': 'no'}),
      throwsFormatException,
    );
  });
}
