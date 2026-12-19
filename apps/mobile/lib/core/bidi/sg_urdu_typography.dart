// @summary Urdu type roles from the generated tokens: Naskh body and message, Nastaliq display, with per-run Inter and Naskh fallbacks.
// SG:ENG-07 — Urdu type roles keep Naskh body and Nastaliq display line heights from blueprint 6.3 and 6.15.
import 'package:material_ui/material_ui.dart';

import '../theme/generated/sargoshi_tokens.g.dart';

abstract final class SgUrduTypography {
  static const List<String> roles = ['urduBody', 'urduMessage', 'urduDisplay'];

  static TextStyle style(String role, {Color? color}) {
    if (!roles.contains(role)) {
      throw ArgumentError.value(
        role,
        'role',
        'Not an Urdu type role; use urduBody, urduMessage or urduDisplay',
      );
    }
    final type = SgTokens.type[role]!;
    final fallback = type.fontFamily == 'NotoNaskhArabic'
        ? const ['Inter', 'PlusJakartaSans']
        : const ['NotoNaskhArabic', 'Inter', 'PlusJakartaSans'];
    return TextStyle(
      fontFamily: type.fontFamily,
      fontWeight: FontWeight.values[(type.fontWeight ~/ 100) - 1],
      fontSize: type.fontSize,
      height: type.lineHeight / type.fontSize,
      fontFamilyFallback: fallback,
      color: color,
    );
  }

  static TextStyle urduBody({Color? color}) => style('urduBody', color: color);

  static TextStyle urduMessage({Color? color}) =>
      style('urduMessage', color: color);

  static TextStyle urduDisplay({Color? color}) =>
      style('urduDisplay', color: color);
}
