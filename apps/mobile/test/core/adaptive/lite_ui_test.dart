// @summary Tests for Lite UI (NET-01), setting STG-06, Auto/On/Off resolution, transitions, cache limits and no disk or crypto imports.
// SG:NET-01 SG:STG-06
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/app/sargoshi_app.dart';
import 'package:sargoshi/core/adaptive/sg_lite_ui.dart';
import 'package:sargoshi/core/tiers/sg_device_tier.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../../support/sg_test_support.dart';

void main() {
  test('STG-06 metadata matches the settings spec', () {
    expect(SgLiteUiSetting.id, 'STG-06');
    expect(SgLiteUiSetting.featureId, 'NET-01');
    expect(SgLiteUiSetting.options, [
      SgLiteUiMode.auto,
      SgLiteUiMode.on,
      SgLiteUiMode.off,
    ]);
    expect(SgLiteUiSetting.defaultMode, SgLiteUiMode.auto);
    expect(SgLiteUiSetting.scope, 'G, D');
    expect(SgLiteUiModeWire.fromWire(null), SgLiteUiMode.auto);
    expect(SgLiteUiModeWire.fromWire(''), SgLiteUiMode.auto);
    expect(SgLiteUiModeWire.fromWire('on'), SgLiteUiMode.on);
    expect(() => SgLiteUiModeWire.fromWire('maybe'), throwsFormatException);
  });

  test('lite profile removes blur and shadows, uses 150 ms transitions and small caches', () {
    final lite = SgLiteProfile.fromEnabled(true);
    expect(lite.enabled, isTrue);
    expect(lite.blurEnabled, isFalse);
    expect(lite.shadowsEnabled, isFalse);
    expect(lite.fastListPath, isTrue);
    expect(lite.transitionDuration, const Duration(milliseconds: 150));
    expect(lite.imageCacheMaxBytes, 16 * 1024 * 1024);
    expect(lite.listCacheExtent, 0);

    final normal = SgLiteProfile.fromEnabled(false);
    expect(normal.enabled, isFalse);
    expect(normal.blurEnabled, isTrue);
    expect(normal.shadowsEnabled, isTrue);
    expect(normal.fastListPath, isFalse);
    expect(normal.transitionDuration, const Duration(milliseconds: 200));
    expect(normal.imageCacheMaxBytes, 64 * 1024 * 1024);
    expect(normal.listCacheExtent, greaterThan(0));
  });

  test('Auto enables Lite UI only on T1; On and Off force the choice', () {
    ProviderContainer containerWith(
      SgDeviceFacts facts, {
      String mode = 'auto',
    }) {
      return ProviderContainer.test(
        overrides: [
          sgPlatformBridgeProvider.overrideWithValue(RecordingPlatformBridge()),
          sgDeviceFactsProvider.overrideWithValue(facts),
          sgInitialSettingsProvider.overrideWithValue(
            SgInitialSettings(liteUiMode: mode),
          ),
        ],
      );
    }

    expect(
      containerWith(testT1Facts).read(sgLiteUiProfileProvider).enabled,
      isTrue,
    );
    expect(
      containerWith(testT2Facts).read(sgLiteUiProfileProvider).enabled,
      isFalse,
    );
    expect(
      containerWith(testT3Facts).read(sgLiteUiProfileProvider).enabled,
      isFalse,
    );
    expect(
      containerWith(
        testT2Facts,
        mode: 'on',
      ).read(sgLiteUiProfileProvider).enabled,
      isTrue,
    );
    expect(
      containerWith(
        testT1Facts,
        mode: 'off',
      ).read(sgLiteUiProfileProvider).enabled,
      isFalse,
    );
  });

  test(
    'changing STG-06 persists the choice and resolves the profile again',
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
      expect(container.read(sgLiteUiProfileProvider).enabled, isFalse);
      await container
          .read(sgLiteUiModeProvider.notifier)
          .setMode(SgLiteUiMode.on);
      expect(container.read(sgLiteUiModeProvider), SgLiteUiMode.on);
      expect(container.read(sgLiteUiProfileProvider).enabled, isTrue);
      expect(bridge.writes[SgSettingKeys.liteUiMode], 'on');
      await container
          .read(sgLiteUiModeProvider.notifier)
          .setMode(SgLiteUiMode.auto);
      expect(container.read(sgLiteUiProfileProvider).enabled, isFalse);
      expect(bridge.writes[SgSettingKeys.liteUiMode], 'auto');
    },
  );

  test('a failed platform write leaves the Lite UI mode unchanged', () async {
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
      container.read(sgLiteUiModeProvider.notifier).setMode(SgLiteUiMode.on),
      throwsStateError,
    );
    expect(container.read(sgLiteUiModeProvider), SgLiteUiMode.auto);
    expect(container.read(sgLiteUiProfileProvider).enabled, isFalse);
  });

  test('manual tier override changes Auto Lite UI resolution', () async {
    final container = ProviderContainer.test(
      overrides: [
        sgPlatformBridgeProvider.overrideWithValue(RecordingPlatformBridge()),
        sgDeviceFactsProvider.overrideWithValue(testT2Facts),
        sgInitialSettingsProvider.overrideWithValue(const SgInitialSettings()),
      ],
    );
    expect(container.read(sgLiteUiProfileProvider).enabled, isFalse);
    await container
        .read(sgTierOverrideProvider.notifier)
        .setOverride(SgDeviceTier.t1);
    expect(container.read(sgLiteUiProfileProvider).enabled, isTrue);
  });

  testWidgets('theme transition uses 150 ms in Lite UI and 200 ms otherwise', (
    tester,
  ) async {
    await tester.pumpWidget(
      sgTestScope(facts: testT1Facts, child: const SargoshiApp()),
    );
    var animation = tester.widget<AnimatedTheme>(
      find.byKey(const ValueKey('sg-theme-animation')),
    );
    expect(animation.duration, const Duration(milliseconds: 150));

    await tester.pumpWidget(
      sgTestScope(facts: testT2Facts, child: const SargoshiApp()),
    );
    await tester.pump();
    animation = tester.widget<AnimatedTheme>(
      find.byKey(const ValueKey('sg-theme-animation')),
    );
    expect(animation.duration, const Duration(milliseconds: 200));
  });

  testWidgets(
    'app applies the small Lite UI image cache limit and restores it',
    (tester) async {
      final cache = PaintingBinding.instance.imageCache;
      final original = cache.maximumSizeBytes;
      addTearDown(() => cache.maximumSizeBytes = original);
      await tester.pumpWidget(
        sgTestScope(facts: testT1Facts, child: const SargoshiApp()),
      );
      expect(cache.maximumSizeBytes, sgLiteImageCacheBytes);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(cache.maximumSizeBytes, original);
    },
  );

  test('adaptive, tier and platform code do no disk or crypto work on the UI isolate', () {
    final offenders = <String>[];
    for (final dir in ['lib/core/adaptive', 'lib/core/tiers', 'lib/platform']) {
      for (final entity in Directory(
        dir,
      ).listSync(recursive: true).whereType<File>()) {
        if (!entity.path.endsWith('.dart')) continue;
        // SG:ENG-15: the FFI bridge must import dart:ffi/io/isolate. Its public
        // methods all await Isolate.run, checked directly below instead.
        if (entity.path.endsWith('platform/sg_crypto_bridge.dart')) continue;
        final source = entity.readAsStringSync();
        if (RegExp(r"import\s+'(dart:(io|isolate)|package:crypto/)")
            .hasMatch(source)) {
          offenders.add(entity.path);
        }
        if (RegExp(r'\b(File|Directory|Process|Isolate)\s*[.(]')
            .hasMatch(source)) {
          offenders.add(entity.path);
        }
      }
    }
    expect(offenders, isEmpty);
    final bridge = File('lib/platform/sg_crypto_bridge.dart').readAsStringSync();
    final publicFutures = RegExp(r'Future<[^>]+>\s+\w+\(')
        .allMatches(bridge)
        .length;
    final workerRuns = RegExp(r'\bIsolate\.run\b').allMatches(bridge).length;
    expect(workerRuns, greaterThanOrEqualTo(publicFutures));
  });
}
