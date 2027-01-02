// @summary SgBidiText: mixed Urdu and English text with first-strong direction, bidi isolation for numbers, usernames and links, and per-run Inter or Naskh fonts.
// SG:ENG-07 — bidirectional text isolation and per-run font fallback in one text widget.
// SG:LOC-01 — RTL text direction follows the first strong character in mixed messages.
// SG:EXP-09 — Urdu runs switch to Nastaliq with the Nastaliq line height above the small-size threshold and fall back to Naskh below it.
import 'package:material_ui/material_ui.dart';

import '../core/bidi/sg_bidi.dart';
import '../data/sg_nastaliq.dart';

class SgBidiText extends StatelessWidget {
  const SgBidiText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow = TextOverflow.clip,
    this.semanticLabel,
    this.direction,
    this.nastaliq = SgNastaliqStyle.off,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow overflow;
  final String? semanticLabel;
  final TextDirection? direction;

  /// Nastaliq message style resolved from STE-39. SG:EXP-09
  final SgNastaliqStyle nastaliq;

  @override
  Widget build(BuildContext context) {
    final base = style ?? DefaultTextStyle.of(context).style;
    final resolvedDirection = direction ?? SgBidi.directionForText(text);
    final isolated = SgBidi.isolate(text);
    final runs = SgBidi.scriptRuns(isolated);
    final fontSize = base.fontSize ?? 16;
    final spans = <InlineSpan>[
      for (final run in runs)
        TextSpan(
          text: run.text,
          style: _runStyle(base, run, fontSize),
        ),
    ];
    return Text.rich(
      TextSpan(style: base, children: spans),
      textDirection: resolvedDirection,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      semanticsLabel: semanticLabel ?? text,
    );
  }

  TextStyle _runStyle(TextStyle base, SgBidiRun run, double fontSize) {
    if (!run.isArabic) {
      return base.copyWith(
        fontFamily: 'Inter',
        fontFamilyFallback: const ['NotoNaskhArabic', 'PlusJakartaSans'],
      );
    }
    final useNastaliq = sgUsesNastaliq(
      style: nastaliq,
      text: run.text,
      fontSize: fontSize,
    );
    final fallback = sgNastaliqSmallSizeFallback(
      style: nastaliq,
      fontSize: fontSize,
    );
    return base.copyWith(
      fontFamily: useNastaliq ? 'NotoNastaliqUrdu' : 'NotoNaskhArabic',
      fontFamilyFallback: useNastaliq
          ? const ['NotoNaskhArabic', 'Inter']
          : const ['Inter', 'PlusJakartaSans'],
      height: useNastaliq
          ? sgNastaliqLineHeight
          : (nastaliq == SgNastaliqStyle.off && !fallback
                ? base.height
                : sgNaskhLineHeight),
    );
  }
}
