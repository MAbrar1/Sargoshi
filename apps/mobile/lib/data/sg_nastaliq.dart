// @summary Pure Nastaliq message style helpers for EXP-09: style choices, wire values, Arabic-script detection, small-size Naskh fallback and line heights.
// SG:EXP-09 — Nastaliq style Off, Urdu only or Everywhere with Naskh fallback below the small-size threshold.
// SG:STE-39 — Nastaliq message style setting metadata (scope G, C, default Off).

/// STE-39 global and per-chat setting: Nastaliq message style.
/// SG:EXP-09 SG:STE-39
abstract final class SgNastaliqSetting {
  static const String id = 'STE-39';
  static const String key = 'nastaliq_style';
  static const String scope = 'global_chat';
  static const List<String> options = <String>['off', 'urdu', 'everywhere'];
  static const String defaultValue = 'off';
}

/// Nastaliq display choices for STE-39. SG:EXP-09
enum SgNastaliqStyle { off, urdu, everywhere }

/// Parses the stored STE-39 wire value. SG:EXP-09
SgNastaliqStyle sgNastaliqStyleFromWire(String? value) => switch (value) {
  'urdu' => SgNastaliqStyle.urdu,
  'everywhere' => SgNastaliqStyle.everywhere,
  _ => SgNastaliqStyle.off,
};

/// Wire value for a Nastaliq choice. SG:EXP-09
String sgNastaliqStyleToWire(SgNastaliqStyle style) => switch (style) {
  SgNastaliqStyle.off => 'off',
  SgNastaliqStyle.urdu => 'urdu',
  SgNastaliqStyle.everywhere => 'everywhere',
};

/// Below this logical pixel size Nastaliq glyphs lose detail, so the Naskh
/// fallback is used instead. SG:EXP-09
const double sgNastaliqMinSize = 18;

/// Line height needed for Nastaliq stacks without clipping descenders.
/// SG:EXP-09
const double sgNastaliqLineHeight = 1.75;

/// Line height of the Naskh fallback. SG:EXP-09
const double sgNaskhLineHeight = 1.45;

/// True when [text] holds any Arabic-script letter, including Urdu. SG:EXP-09
bool sgContainsArabicScript(String text) {
  for (final rune in text.runes) {
    if ((rune >= 0x0600 && rune <= 0x06FF) ||
        (rune >= 0x0750 && rune <= 0x077F) ||
        (rune >= 0x08A0 && rune <= 0x08FF) ||
        (rune >= 0xFB50 && rune <= 0xFDFF) ||
        (rune >= 0xFE70 && rune <= 0xFEFF)) {
      return true;
    }
  }
  return false;
}

/// True when a run of Arabic-script [text] at [fontSize] uses Nastaliq.
/// Latin text never uses Nastaliq, and small sizes fall back to Naskh.
/// SG:EXP-09
bool sgUsesNastaliq({
  required SgNastaliqStyle style,
  required String text,
  required double fontSize,
}) {
  if (style == SgNastaliqStyle.off) return false;
  if (fontSize < sgNastaliqMinSize) return false;
  return sgContainsArabicScript(text);
}

/// True when [fontSize] is below the Nastaliq threshold, so the caller shows
/// the Naskh fallback. SG:EXP-09
bool sgNastaliqSmallSizeFallback({
  required SgNastaliqStyle style,
  required double fontSize,
}) => style != SgNastaliqStyle.off && fontSize < sgNastaliqMinSize;
