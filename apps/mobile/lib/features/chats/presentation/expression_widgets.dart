// @summary Shared expression widgets for P07B-S05: token-only text sticker rendering, collection colour dots and the Nastaliq style segmented picker.
// SG:MSG-28 — token-only text sticker renderer used by live preview, saved stickers and chat bubbles.
// SG:MSG-26 — collection colour dots painted from theme tokens only.
// SG:EXP-09 — Nastaliq message style picker with Off, Urdu only and Everywhere.
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_expressions.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_chips.dart';

/// Renders a phrase in one of the 24 text sticker styles. Colours come from
/// theme tokens only and Arabic script keeps proper line height. SG:MSG-28
class SgStickerText extends StatelessWidget {
  const SgStickerText({
    super.key,
    required this.phrase,
    required this.styleId,
    this.fontSize = 28,
    this.color,
    this.textAlign = TextAlign.center,
  });

  final String phrase;
  final String styleId;
  final double fontSize;
  final Color? color;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final style = sgTextStickerStyleById(styleId);
    final arabic = sgContainsArabicScript(phrase);
    final isNastaliq = style.fontFamily == 'NotoNastaliqUrdu';
    final isNaskh = style.fontFamily == 'NotoNaskhArabic';
    final family = arabic && !(isNastaliq || isNaskh)
        ? 'NotoNaskhArabic'
        : style.fontFamily;
    final base = TextStyle(
      fontFamily: family,
      fontFamilyFallback: const [
        'NotoNaskhArabic',
        'NotoNastaliqUrdu',
        'Inter',
        'PlusJakartaSans',
      ],
      fontSize: fontSize,
      fontWeight: FontWeight.values[(style.weight ~/ 100 - 1).clamp(0, 8).toInt()],
      fontStyle: style.italic ? FontStyle.italic : FontStyle.normal,
      letterSpacing: style.letterSpacing,
      height: isNastaliq
          ? sgNastaliqLineHeight
          : (arabic ? sgNaskhLineHeight : 1.2),
      color: color ?? theme.text,
      shadows: style.shadow
          ? <Shadow>[
              Shadow(color: theme.scrim, blurRadius: 6, offset: const Offset(0, 2)),
            ]
          : null,
    );
    final shown = style.uppercase ? phrase.toUpperCase() : phrase;
    return SgBidiText(
      shown,
      style: base,
      textAlign: textAlign,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      nastaliq: isNastaliq && fontSize >= sgNastaliqMinSize
          ? SgNastaliqStyle.everywhere
          : SgNastaliqStyle.off,
    );
  }
}

/// Token-only colour dot for a collection. SG:MSG-26
class SgCollectionColorDot extends StatelessWidget {
  const SgCollectionColorDot({super.key, required this.colorId, this.size = 14});

  final String colorId;
  final double size;

  static Color colorFor(SgTokenTheme theme, String id) => switch (id) {
    'rose' => theme.danger,
    'amber' => theme.warning,
    'emerald' => theme.success,
    'ocean' => theme.accentFill,
    'violet' => theme.vault,
    _ => theme.text2,
  };

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colorFor(theme, sgCollectionColorOr(colorId)),
        shape: BoxShape.circle,
        border: Border.all(color: theme.line),
      ),
    );
  }
}

/// Three-way Nastaliq picker used for the global setting and per-chat
/// override. SG:EXP-09 SG:STE-39
class SgNastaliqPicker extends StatelessWidget {
  const SgNastaliqPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final SgNastaliqStyle value;
  final ValueChanged<SgNastaliqStyle>? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return SgSegmentedControl<SgNastaliqStyle>(
      value: value,
      enabled: enabled,
      semanticLabel: l10n.chatFontNastaliq,
      onChanged: onChanged,
      options: <SgSegment<SgNastaliqStyle>>[
        SgSegment(value: SgNastaliqStyle.off, label: l10n.nastaliqOff),
        SgSegment(value: SgNastaliqStyle.urdu, label: l10n.nastaliqUrdu),
        SgSegment(
          value: SgNastaliqStyle.everywhere,
          label: l10n.nastaliqEverywhere,
        ),
      ],
    );
  }
}

/// Token-only spacing helper for expression screens. SG:SCR-043 SG:SCR-045
EdgeInsets sgExpressionPadding() => EdgeInsets.all(SgTokens.space[3]);
