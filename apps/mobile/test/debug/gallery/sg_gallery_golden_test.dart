// @summary Golden tests for the ENG-08 debug gallery at 360, 412, 600, 840 and 1280 dp in LTR and RTL at 200% text, plus Parchment, AMOLED and High-contrast Dark.
// SG:ENG-08
import 'package:sargoshi/debug/gallery/sg_gallery.dart';

import '../../support/sg_golden_harness.dart';

void main() {
  sgGoldenMatrix(
    name: 'gallery',
    childBuilder: (rtl) => const SgGalleryContent(),
    themes: const ['dusk'],
    textScale: 2,
    goldenDirectory: 'goldens',
  );
  for (final themeId in const ['parchment', 'amoled', 'hc-dark']) {
    sgGoldenMatrix(
      name: 'gallery',
      childBuilder: (rtl) => const SgGalleryContent(),
      widths: const [412],
      directions: const [false],
      themes: [themeId],
      textScale: 2,
      goldenDirectory: 'goldens',
    );
  }
}
