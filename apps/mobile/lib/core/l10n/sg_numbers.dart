// @summary Number style setting STL-02 and number formatting: Western digits by default, optional Eastern Arabic digits.
// SG:ENG-07 — number formatting with Western and Eastern Arabic digits.
// SG:STL-01 — language and region settings share the group and persistence path.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../platform/sg_platform_bridge.dart';

enum SgNumberStyle { western, easternArabic }

extension SgNumberStyleWire on SgNumberStyle {
  static SgNumberStyle fromWire(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return SgNumberStyle.western;
    for (final style in SgNumberStyle.values) {
      if (style.name == text) return style;
    }
    throw FormatException('Unknown number style: "$value"');
  }
}

/// STL-02 metadata from docs/spec-data/settings.csv (row controlled by SET-09 later).
abstract final class SgNumberSetting {
  static const String id = 'STL-02';
  static const String featureId = 'SET-09';
  static const String groupKey = 'groupLanguageAndRegion';
  static const String labelKey = 'numberSettingLabel';
  static const List<SgNumberStyle> options = [
    SgNumberStyle.western,
    SgNumberStyle.easternArabic,
  ];
  static const SgNumberStyle defaultStyle = SgNumberStyle.western;
  static const String scope = 'G';
}

const List<String> _easternArabicDigits = [
  '٠',
  '١',
  '٢',
  '٣',
  '٤',
  '٥',
  '٦',
  '٧',
  '٨',
  '٩',
];

abstract final class SgNumbers {
  static String formatInt(
    int value, {
    SgNumberStyle style = SgNumberStyle.western,
  }) {
    return formatDecimal(value, style: style);
  }

  static String formatDecimal(
    num value, {
    SgNumberStyle style = SgNumberStyle.western,
    int? fractionDigits,
  }) {
    if (!value.isFinite) {
      throw ArgumentError.value(value, 'value', 'Number must be finite');
    }
    if (fractionDigits != null && fractionDigits < 0) {
      throw ArgumentError.value(
        fractionDigits,
        'fractionDigits',
        'Must be zero or more',
      );
    }
    final format = NumberFormat.decimalPattern('en');
    if (fractionDigits != null) {
      format.minimumFractionDigits = fractionDigits;
      format.maximumFractionDigits = fractionDigits;
    }
    final text = format.format(value);
    if (style == SgNumberStyle.western) return text;
    final buffer = StringBuffer();
    for (final rune in text.runes) {
      if (rune >= 0x30 && rune <= 0x39) {
        buffer.write(_easternArabicDigits[rune - 0x30]);
      } else if (rune == 0x2C) {
        buffer.writeCharCode(0x066C);
      } else if (rune == 0x2E) {
        buffer.writeCharCode(0x066B);
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }
}

class SgNumberStyleNotifier extends Notifier<SgNumberStyle> {
  @override
  SgNumberStyle build() => SgNumberStyleWire.fromWire(
    ref.watch(sgInitialSettingsProvider).numberStyle,
  );

  Future<void> setStyle(SgNumberStyle style) async {
    if (state == style) return;
    await ref
        .read(sgPlatformBridgeProvider)
        .writeSetting(SgSettingKeys.numberStyle, style.name);
    state = style;
  }
}

final sgNumberStyleProvider =
    NotifierProvider<SgNumberStyleNotifier, SgNumberStyle>(
      SgNumberStyleNotifier.new,
    );
