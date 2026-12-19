// @summary SgBidiText: mixed Urdu and English text with first-strong direction, bidi isolation for numbers, usernames and links, and per-run Inter or Naskh fonts.
// SG:ENG-07 — bidirectional text isolation and per-run font fallback in one text widget.
// SG:LOC-01 — RTL text direction follows the first strong character in mixed messages.
import 'package:material_ui/material_ui.dart';

import '../core/bidi/sg_bidi.dart';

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
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow overflow;
  final String? semanticLabel;
  final TextDirection? direction;

  @override
  Widget build(BuildContext context) {
    final base = style ?? DefaultTextStyle.of(context).style;
    final resolvedDirection = direction ?? SgBidi.directionForText(text);
    final isolated = SgBidi.isolate(text);
    final runs = SgBidi.scriptRuns(isolated);
    final spans = <InlineSpan>[
      for (final run in runs)
        TextSpan(
          text: run.text,
          style: base.copyWith(
            fontFamily: run.isArabic ? 'NotoNaskhArabic' : 'Inter',
            fontFamilyFallback: run.isArabic
                ? const ['Inter', 'PlusJakartaSans']
                : const ['NotoNaskhArabic', 'PlusJakartaSans'],
          ),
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
}
