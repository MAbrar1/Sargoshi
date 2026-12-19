// @summary SgLogo: draws the Sargoshi brand mark from the SVG kit, using the small optical variant below 28 dp.
// SG:ENG-05 — brand marks from docs/blueprint/logo bundled as assets; no network or runtime font loading.
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/generated/sargoshi_tokens.g.dart';

enum SgLogoVariant { gradient, ink, white, vault }

class SgLogo extends StatelessWidget {
  const SgLogo({super.key, this.size, this.variant = SgLogoVariant.gradient, this.semanticLabel});

  final double? size;
  final SgLogoVariant variant;
  final String? semanticLabel;

  static const double smallVariantThreshold = 28;

  static String assetForSize(double size, SgLogoVariant variant) {
    switch (variant) {
      case SgLogoVariant.gradient:
        return size < smallVariantThreshold
            ? 'assets/brand/sargoshi-mark-small.svg'
            : 'assets/brand/sargoshi-mark-gradient.svg';
      case SgLogoVariant.ink:
        return 'assets/brand/sargoshi-mark-ink.svg';
      case SgLogoVariant.white:
        return 'assets/brand/sargoshi-mark-white.svg';
      case SgLogoVariant.vault:
        return 'assets/brand/sargoshi-vault-mark.svg';
    }
  }

  @override
  Widget build(BuildContext context) {
    final resolvedSize = size ?? SgTokens.space[6];
    if (resolvedSize < 16) {
      throw ArgumentError.value(resolvedSize, 'size', 'The brand mark must be at least 16 dp');
    }
    final asset = assetForSize(resolvedSize, variant);
    return SizedBox.square(
      dimension: resolvedSize,
      child: SvgPicture.asset(
        asset,
        fit: BoxFit.contain,
        semanticsLabel: semanticLabel,
        excludeFromSemantics: semanticLabel == null,
      ),
    );
  }
}
