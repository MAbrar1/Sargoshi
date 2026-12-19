// @summary Bidirectional text helpers: first-strong direction, bidi isolation for numbers, usernames and links, RTL mirroring helpers and the non-mirrored icon list.
// SG:ENG-07 — bidirectional text isolation, direction detection and RTL mirroring helpers.
// SG:LOC-01 — RTL mirroring helpers cover gestures, progress bars, charts and swipe-back; directional icons mirror, listed icons never mirror.
import 'package:flutter/widgets.dart' show Alignment, Locale, TextDirection;

import '../../shared/generated/sargoshi_icons.g.dart';

class SgBidiRun {
  const SgBidiRun(this.text, {required this.isArabic});

  final String text;
  final bool isArabic;
}

abstract final class SgBidi {
  static const String fsi = '\u2068';
  static const String pdi = '\u2069';

  /// Icons that keep their shape in right-to-left layouts (blueprint 6.15).
  static const Set<String> nonMirroredIcons = {
    'phone',
    'shield-check',
    'cloud-check',
    'clock-counter-clockwise',
    'clock-countdown',
    'list-checks',
    'seal-check',
    'heartbeat',
  };

  static final RegExp _isolatedToken = RegExp(
    r"[\w.+-]+@[\w-]+(?:\.[\w-]+)+|https?://[^\s]+|www\.[^\s]+|@[A-Za-z0-9_]+|\d+(?:[.,:/\-]\d+)*",
    unicode: true,
  );

  static bool isRtlLocale(Locale locale) {
    return const {
      'ur',
      'ar',
      'fa',
      'he',
      'ps',
      'sd',
    }.contains(locale.languageCode);
  }

  static bool _isRtlStrong(int rune) {
    return (rune >= 0x0590 && rune <= 0x08FF) ||
        (rune >= 0xFB1D && rune <= 0xFDFF) ||
        (rune >= 0xFE70 && rune <= 0xFEFF);
  }

  static bool _isLtrStrong(int rune) {
    return (rune >= 0x0041 && rune <= 0x005A) ||
        (rune >= 0x0061 && rune <= 0x007A) ||
        (rune >= 0x00C0 && rune <= 0x02B8) ||
        (rune >= 0x0370 && rune <= 0x058F);
  }

  /// Direction follows the first strong character; empty or neutral text uses [fallback].
  static TextDirection directionForText(
    String text, {
    TextDirection fallback = TextDirection.ltr,
  }) {
    for (final rune in text.runes) {
      if (_isRtlStrong(rune)) return TextDirection.rtl;
      if (_isLtrStrong(rune)) return TextDirection.ltr;
    }
    return fallback;
  }

  /// Isolates numbers, usernames, emails and links with FSI/PDI so punctuation does not jump.
  /// Existing isolated spans are kept unchanged and the rest of the text is still processed.
  static String isolate(String text) {
    if (!text.contains(fsi) && !text.contains(pdi)) {
      return _isolateSegment(text);
    }
    final out = StringBuffer();
    var index = 0;
    while (index < text.length) {
      final start = text.indexOf(fsi, index);
      if (start < 0) {
        out.write(_isolateSegment(text.substring(index)));
        break;
      }
      out.write(_isolateSegment(text.substring(index, start)));
      final end = text.indexOf(pdi, start + 1);
      if (end < 0) {
        out.write(_isolateSegment(text.substring(start)));
        break;
      }
      out.write(text.substring(start, end + 1));
      index = end + 1;
    }
    return out.toString();
  }

  static String _isolateSegment(String text) {
    return text.replaceAllMapped(
      _isolatedToken,
      (match) => '$fsi${match[0]}$pdi',
    );
  }

  static bool isArabicRune(int rune) {
    return (rune >= 0x0600 && rune <= 0x06FF) ||
        (rune >= 0x0750 && rune <= 0x077F) ||
        (rune >= 0x08A0 && rune <= 0x08FF) ||
        (rune >= 0xFB50 && rune <= 0xFDFF) ||
        (rune >= 0xFE70 && rune <= 0xFEFF);
  }

  /// Splits text into Arabic-script and other runs so each run can use its own font.
  static List<SgBidiRun> scriptRuns(String text) {
    if (text.isEmpty) return const [];
    final runs = <SgBidiRun>[];
    final buffer = StringBuffer();
    bool? currentArabic;
    void flush() {
      if (buffer.isEmpty || currentArabic == null) return;
      runs.add(SgBidiRun(buffer.toString(), isArabic: currentArabic));
      buffer.clear();
    }

    for (final rune in text.runes) {
      final arabic = isArabicRune(rune);
      if (currentArabic != null && arabic != currentArabic) flush();
      currentArabic = arabic;
      buffer.writeCharCode(rune);
    }
    flush();
    return runs;
  }

  static bool shouldMirrorIcon(String name, TextDirection direction) {
    return direction == TextDirection.rtl &&
        SgIcons.mirrored.contains(name) &&
        !nonMirroredIcons.contains(name);
  }

  /// Progress bars and charts fill from the start edge: right in RTL, left in LTR.
  static double mirrorProgress(double value, TextDirection direction) {
    if (!value.isFinite || value < 0 || value > 1) {
      throw ArgumentError.value(
        value,
        'value',
        'Progress must be between 0 and 1',
      );
    }
    return direction == TextDirection.rtl ? 1 - value : value;
  }

  /// Swipe-back and horizontal drag deltas follow the reading direction.
  static double mirrorDragDelta(double dx, TextDirection direction) {
    return direction == TextDirection.rtl ? -dx : dx;
  }

  static double mirroredOffset(
    double offset,
    double extent,
    TextDirection direction,
  ) {
    return direction == TextDirection.rtl ? extent - offset : offset;
  }

  static Alignment mirroredAlignment(
    Alignment alignment,
    TextDirection direction,
  ) {
    return direction == TextDirection.rtl
        ? Alignment(-alignment.x, alignment.y)
        : alignment;
  }
}
