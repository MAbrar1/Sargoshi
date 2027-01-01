// @summary Pakistani format helpers: CNIC masking, local mobile number formatting, rupee amounts in Urdu words and local date styles, gated by STL-07.
// SG:LOC-13 — CNIC mask, local mobile number format, rupee words and local date styles for Pakistan.
// SG:STL-07 — Pakistani formats setting Read/write through the platform bridge (`on`/`off`, default On, scope G).
import '../../platform/sg_platform_bridge.dart';

/// STL-07 global setting: Pakistani formats. SG:LOC-13
abstract final class SgPakistaniFormatsSetting {
  static const String id = 'STL-07';
  static const String key = 'pakistani_formats';
  static const String label = 'Pakistani formats';
  static const String optionsText = 'CNIC mask, phone format, rupee words';
  static const bool defaultValue = true;
  static const String scope = 'G';
}

Future<bool> sgReadPakistaniFormats(SgPlatformBridge? bridge) async {
  if (bridge == null) return SgPakistaniFormatsSetting.defaultValue;
  try {
    final raw = await bridge.readSetting(SgPakistaniFormatsSetting.key);
    if (raw == 'on') return true;
    if (raw == 'off') return false;
  } on Object {
    // A missing platform binding keeps the documented default.
  }
  return SgPakistaniFormatsSetting.defaultValue;
}

Future<void> sgWritePakistaniFormats(
  SgPlatformBridge bridge,
  bool value,
) => bridge.writeSetting(
  SgPakistaniFormatsSetting.key,
  value ? 'on' : 'off',
);

final RegExp _cnicDigits = RegExp(r'^(\d{5})-?(\d{7})-?(\d)$');

/// Masks a CNIC as `35202-*******-8`. Non-CNIC text stays unchanged.
/// SG:LOC-13
String sgMaskCnic(String input) {
  final trimmed = input.trim();
  final compact = trimmed.replaceAll(RegExp(r'[\s-]+'), '');
  final match = _cnicDigits.firstMatch(compact);
  if (match == null) return trimmed;
  return '${match.group(1)}-*******-${match.group(3)}';
}

final RegExp _pakMobile = RegExp(
  r'^(?:\+?92|0)?(3\d{9})$',
);

/// Formats a Pakistani mobile number as `03xx-xxxxxxx`. Other text stays
/// unchanged. SG:LOC-13
String sgFormatPakMobile(String input) {
  final trimmed = input.trim();
  final compact = trimmed.replaceAll(RegExp(r'[\s()\-]+'), '');
  if (compact.startsWith('+')) {
    final match = _pakMobile.firstMatch(compact);
    if (match == null) return trimmed;
    return _mobileDisplay(match.group(1)!);
  }
  final match = _pakMobile.firstMatch(compact);
  if (match == null) return trimmed;
  // Accept only the local, national or country-code forms for mobile numbers.
  final localOrCountry = compact.length == 10 ||
      compact.length == 11 && compact.startsWith('0') ||
      compact.length == 12 && compact.startsWith('92');
  if (!localOrCountry) return trimmed;
  return _mobileDisplay(match.group(1)!);
}

String _mobileDisplay(String tenDigits) =>
    '0${tenDigits.substring(0, 3)}-${tenDigits.substring(3)}';

const List<String> _urduOnes = <String>[
  'صفر',
  'ایک',
  'دو',
  'تین',
  'چار',
  'پانچ',
  'چھ',
  'سات',
  'آٹھ',
  'نو',
  'دس',
  'گیارہ',
  'بارہ',
  'تیرہ',
  'چودہ',
  'پندرہ',
  'سولہ',
  'سترہ',
  'اٹھارہ',
  'انیس',
];

const List<String> _urduTens = <String>[
  '',
  '',
  'بیس',
  'تیس',
  'چالیس',
  'پچاس',
  'ساٹھ',
  'ستر',
  'اسی',
  'نوے',
];

const Map<int, String> _urduCompoundUnderHundred = <int, String>{
  21: 'اکیس',
  22: 'بائیس',
  23: 'تئیس',
  24: 'چوبیس',
  25: 'پچیس',
  26: 'چھبیس',
  27: 'ستائیس',
  28: 'اٹھائیس',
  29: 'انتیس',
  31: 'اکتیس',
  32: 'بتیس',
  33: 'تینتیس',
  34: 'چونتیس',
  35: 'پینتیس',
  36: 'چھتیس',
  37: 'سینتیس',
  38: 'اڑتیس',
  39: 'انتالیس',
  41: 'اکتالیس',
  42: 'بیالیس',
  43: 'تینتالیس',
  44: 'چوالیس',
  45: 'پینتالیس',
  46: 'چھیالیس',
  47: 'سینتالیس',
  48: 'اڑتالیس',
  49: 'انچاس',
  51: 'اکاون',
  52: 'باون',
  53: 'ترپن',
  54: 'چون',
  55: 'پچپن',
  56: 'چھپن',
  57: 'ستاون',
  58: 'اٹھاون',
  59: 'انسٹھ',
  61: 'اکسٹھ',
  62: 'باسٹھ',
  63: 'ترسٹھ',
  64: 'چونسٹھ',
  65: 'پینسٹھ',
  66: 'چھیاسٹھ',
  67: 'سڑسٹھ',
  68: 'اڑسٹھ',
  69: 'انہتر',
  71: 'اکہتر',
  72: 'بہتر',
  73: 'تہتر',
  74: 'چوہتر',
  75: 'پچہتر',
  76: 'چھہتر',
  77: 'ستتر',
  78: 'اٹھہتر',
  79: 'اناسی',
  81: 'اکیاسی',
  82: 'بیاسی',
  83: 'تراسی',
  84: 'چوراسی',
  85: 'پچاسی',
  86: 'چھیاسی',
  87: 'ستاسی',
  88: 'اٹھاسی',
  89: 'انانوے',
  91: 'اکانوے',
  92: 'بانوے',
  93: 'ترانوے',
  94: 'چورانوے',
  95: 'پچانوے',
  96: 'چھیانوے',
  97: 'ستانوے',
  98: 'اٹھانوے',
  99: 'ننانوے',
};

String _urduUnderHundred(int value) {
  if (value < 20) return _urduOnes[value];
  final compound = _urduCompoundUnderHundred[value];
  if (compound != null) return compound;
  final tens = _urduTens[value ~/ 10];
  final ones = value % 10;
  if (ones == 0) return tens;
  return '$tens ${_urduOnes[ones]}';
}

String _urduUnderThousand(int value) {
  if (value < 100) return _urduUnderHundred(value);
  final hundreds = value ~/ 100;
  final rest = value % 100;
  final head = '${_urduOnes[hundreds]} سو';
  if (rest == 0) return head;
  return '$head ${_urduUnderHundred(rest)}';
}

/// Converts a whole rupee amount into Urdu words: 1234 becomes
/// `ایک ہزار دو سو چونتیس روپے`. SG:LOC-13
String sgRupeesInUrduWords(int amount) {
  if (amount == 0) return 'صفر روپے';
  final negative = amount < 0;
  var remaining = negative ? -amount : amount;
  final parts = <String>[];
  final crore = remaining ~/ 10000000;
  remaining %= 10000000;
  final lakh = remaining ~/ 100000;
  remaining %= 100000;
  final thousand = remaining ~/ 1000;
  remaining %= 1000;
  if (crore > 0) parts.add('${_urduUnderThousand(crore)} کروڑ');
  if (lakh > 0) parts.add('${_urduUnderThousand(lakh)} لاکھ');
  if (thousand > 0) parts.add('${_urduUnderThousand(thousand)} ہزار');
  if (remaining > 0) parts.add(_urduUnderThousand(remaining));
  final unit = amount == 1 || amount == -1 ? 'روپیہ' : 'روپے';
  final words = '${parts.join(' ')} $unit';
  return negative ? 'منفی $words' : words;
}

const List<String> sgUrduMonthNames = <String>[
  'جنوری',
  'فروری',
  'مارچ',
  'اپریل',
  'مئی',
  'جون',
  'جولائی',
  'اگست',
  'ستمبر',
  'اکتوبر',
  'نومبر',
  'دسمبر',
];

const List<String> _englishMonthNames = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Local date style: `5 جنوری 2027` in Urdu and `5 January 2027` in English.
/// SG:LOC-13
String sgFormatLocalDate(DateTime date, {required bool urdu}) {
  final local = date.toLocal();
  final months = urdu ? sgUrduMonthNames : _englishMonthNames;
  return '${local.day} ${months[local.month - 1]} ${local.year}';
}

/// Short numeric Pakistani date style `dd/MM/yyyy`. SG:LOC-13
String sgFormatLocalShortDate(DateTime date) {
  final local = date.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  return '$day/$month/${local.year}';
}
