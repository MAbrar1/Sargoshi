// @summary Tests for the STL-02 number style setting and Western or Eastern Arabic digit formatting.
// SG:ENG-07
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/core/l10n/sg_numbers.dart';
import 'package:sargoshi/core/tiers/sg_device_tier.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../../support/sg_test_support.dart';

void main() {
  test('STL-02 metadata matches the settings spec', () {
    expect(SgNumberSetting.id, 'STL-02');
    expect(SgNumberSetting.featureId, 'SET-09');
    expect(SgNumberSetting.options, [
      SgNumberStyle.western,
      SgNumberStyle.easternArabic,
    ]);
    expect(SgNumberSetting.defaultStyle, SgNumberStyle.western);
    expect(SgNumberSetting.scope, 'G');
    expect(SgNumberStyleWire.fromWire(null), SgNumberStyle.western);
    expect(
      SgNumberStyleWire.fromWire('easternArabic'),
      SgNumberStyle.easternArabic,
    );
    expect(() => SgNumberStyleWire.fromWire('roman'), throwsFormatException);
  });

  test('numbers use Western digits by default and Eastern Arabic digits when selected', () {
    expect(SgNumbers.formatInt(0), '0');
    expect(SgNumbers.formatInt(1234567), '1,234,567');
    expect(
      SgNumbers.formatInt(1234567, style: SgNumberStyle.easternArabic),
      '١,٢٣٤,٥٦٧',
    );
    expect(SgNumbers.formatDecimal(12.5, fractionDigits: 2), '12.50');
    expect(
      SgNumbers.formatDecimal(
        -3.25,
        style: SgNumberStyle.easternArabic,
        fractionDigits: 2,
      ),
      '-٣.٢٥',
    );
    expect(() => SgNumbers.formatDecimal(double.nan), throwsArgumentError);
    expect(
      () => SgNumbers.formatDecimal(1, fractionDigits: -1),
      throwsArgumentError,
    );
  });

  test(
    'number style is persisted and a failed write leaves it unchanged',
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
      expect(container.read(sgNumberStyleProvider), SgNumberStyle.western);
      await container
          .read(sgNumberStyleProvider.notifier)
          .setStyle(SgNumberStyle.easternArabic);
      expect(
        container.read(sgNumberStyleProvider),
        SgNumberStyle.easternArabic,
      );
      expect(bridge.writes[SgSettingKeys.numberStyle], 'easternArabic');

      final failing = ProviderContainer.test(
        overrides: [
          sgPlatformBridgeProvider.overrideWithValue(
            RecordingPlatformBridge(failWrites: true),
          ),
          sgDeviceFactsProvider.overrideWithValue(testT2Facts),
          sgInitialSettingsProvider.overrideWithValue(
            const SgInitialSettings(),
          ),
        ],
      );
      await expectLater(
        failing
            .read(sgNumberStyleProvider.notifier)
            .setStyle(SgNumberStyle.easternArabic),
        throwsStateError,
      );
      expect(failing.read(sgNumberStyleProvider), SgNumberStyle.western);
    },
  );
}
