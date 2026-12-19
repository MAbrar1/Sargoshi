// @summary Golden tests for SgLogo at 16, 24, 48 and 96 dp and tests for variant selection.
// SG:ENG-05
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';
import 'package:sargoshi/shared/sg_logo.dart';

Widget harness(double size, {SgLogoVariant variant = SgLogoVariant.gradient}) {
  final theme = SgThemeData.resolve(themeId: 'dusk', accentId: 'dawn').themeData;
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: theme,
    home: Scaffold(
      body: Center(
        child: RepaintBoundary(
          key: const ValueKey('sg-logo-golden'),
          child: SgLogo(size: size, variant: variant),
        ),
      ),
    ),
  );
}

void main() {
  test('small optical variant is used below 28 dp and the full mark at 28 dp and above', () {
    expect(SgLogo.assetForSize(16, SgLogoVariant.gradient), 'assets/brand/sargoshi-mark-small.svg');
    expect(SgLogo.assetForSize(24, SgLogoVariant.gradient), 'assets/brand/sargoshi-mark-small.svg');
    expect(SgLogo.assetForSize(28, SgLogoVariant.gradient), 'assets/brand/sargoshi-mark-gradient.svg');
    expect(SgLogo.assetForSize(48, SgLogoVariant.gradient), 'assets/brand/sargoshi-mark-gradient.svg');
    expect(SgLogo.assetForSize(96, SgLogoVariant.gradient), 'assets/brand/sargoshi-mark-gradient.svg');
    expect(SgLogo.assetForSize(24, SgLogoVariant.ink), 'assets/brand/sargoshi-mark-ink.svg');
    expect(SgLogo.assetForSize(24, SgLogoVariant.white), 'assets/brand/sargoshi-mark-white.svg');
    expect(SgLogo.assetForSize(24, SgLogoVariant.vault), 'assets/brand/sargoshi-vault-mark.svg');
  });

  for (final dp in [16.0, 24.0, 48.0, 96.0]) {
    testWidgets('logo golden at ${dp.toInt()} dp', (tester) async {
      tester.view.physicalSize = const Size(128, 128);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(harness(dp));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(const ValueKey('sg-logo-golden')),
        matchesGoldenFile('goldens/sg_logo_${dp.toInt()}.png'),
      );
    });
  }
}
