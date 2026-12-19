// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Urdu (`ur`).
class SgLocalizationsUr extends SgLocalizations {
  SgLocalizationsUr([String locale = 'ur']) : super(locale);

  @override
  String get appTitle => 'سرگوشی';

  @override
  String get contrastGuardAccentUnreachable =>
      'منتخب رنگ اس تھیم پر 4.5:1 تک نہیں پہنچ سکتا۔ دوسرا رنگ منتخب کریں۔';

  @override
  String contrastGuardAccentWhiteUnreachable(String accentId) {
    return 'منتخب رنگ $accentId سفید متن کے ساتھ 4.5:1 تک نہیں پہنچ سکتا۔';
  }

  @override
  String contrastGuardPairRefused(String ratio, String requiredRatio) {
    return 'کنٹراسٹ $ratio:1 مطلوبہ $requiredRatio:1 سے کم ہے۔ یہ رنگ جوڑا مسترد ہے۔';
  }

  @override
  String contrastGuardThemeFails(String themeId, String accentId) {
    return 'تھیم $themeId رنگ $accentId کے ساتھ کنٹراسٹ میں ناکام ہے۔ دوسرا رنگ منتخب کریں۔';
  }

  @override
  String messageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count پیغامات',
      one: '1 پیغام',
      zero: 'کوئی پیغام نہیں',
    );
    return '$_temp0';
  }

  @override
  String get liteUiSettingLabel => 'لائٹ یو آئی';

  @override
  String get languageSettingLabel => 'ایپ کی زبان';

  @override
  String get languageOptionSystem => 'سسٹم';

  @override
  String get languageOptionEnglish => 'انگریزی';

  @override
  String get languageOptionUrdu => 'اردو';

  @override
  String get numberSettingLabel => 'اعداد';

  @override
  String get numberOptionWestern => 'مغربی';

  @override
  String get numberOptionEasternArabic => 'مشرقی عربی';

  @override
  String get groupLanguageAndRegion => 'زبان اور خطہ';

  @override
  String get groupMediaAndStorage => 'میڈیا اور اسٹوریج';

  @override
  String get upgradeButtonLabel => 'اپ گریڈ';

  @override
  String get actionRetry => 'دوبارہ کوشش کریں';

  @override
  String get actionReport => 'رپورٹ کریں';

  @override
  String get errorBoundaryTitle => 'کچھ غلط ہو گیا';

  @override
  String get errorBoundaryMessage =>
      'یہ حصہ لوڈ نہیں ہو سکا۔ آپ کا باقی ڈیٹا محفوظ ہے۔ دوبارہ کوشش کریں یا مسئلہ رپورٹ کریں۔';
}
