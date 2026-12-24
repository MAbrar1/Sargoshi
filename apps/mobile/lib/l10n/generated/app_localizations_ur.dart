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

  @override
  String get groupAdvancedAndAbout => 'ایڈوانسڈ اور بارے میں';

  @override
  String get databaseCheckSettingLabel => 'ڈیٹا بیس کی جانچ';

  @override
  String get databaseCheckOptionRunNow => 'ابھی چلائیں';

  @override
  String get databaseCheckOptionDaily => 'روزانہ';

  @override
  String get repairScreenTitle => 'ڈیٹا بیس کی مرمت';

  @override
  String get repairIdle => 'کوئی ڈیٹا بیس جانچ نہیں چل رہی';

  @override
  String get repairChecking => 'ڈیٹا بیس کی جانچ ہو رہی ہے';

  @override
  String get repairHealthy => 'ڈیٹا بیس صحیح ہے';

  @override
  String get repairFailed => 'ڈیٹا بیس کھولا نہیں جا سکا';

  @override
  String get repairStepDetect => 'ڈیٹا بیس کی جانچ ہو رہی ہے';

  @override
  String get repairStepFindBackup => 'تازہ ترین بیک اپ تلاش کیا جا رہا ہے';

  @override
  String get repairStepVerifyBackup => 'بیک اپ کی تصدیق کی جا رہی ہے';

  @override
  String get repairStepRestoreBackup => 'بیک اپ سے بحالی ہو رہی ہے';

  @override
  String get repairStepRebuild => 'ڈیٹا بیس دوبارہ بنایا جا رہا ہے';

  @override
  String get repairStepVerify => 'بحال شدہ ڈیٹا بیس کی تصدیق';

  @override
  String get repairStepRecord => 'مرمت کی رپورٹ محفوظ کی جا رہی ہے';

  @override
  String get repairStepDone => 'مرمت مکمل ہو گئی';

  @override
  String repairPercent(int percent) {
    return '$percent% مکمل';
  }

  @override
  String get repairDoneButton => 'ہو گیا';

  @override
  String get repairRetryButton => 'دوبارہ کوشش کریں';

  @override
  String get repairRepairedFromBackup => 'تازہ ترین بیک اپ سے بحال کیا گیا';

  @override
  String get repairRebuiltEmpty =>
      'کوئی قابل استعمال بیک اپ نہیں ملا۔ نیا خالی ڈیٹا بیس بنایا گیا۔';

  @override
  String repairDetailCounts(int chats, int messages, int outbox) {
    return '$chats چیٹس، $messages پیغامات اور $outbox قطار میں پیغامات بحال ہوئے۔';
  }

  @override
  String repairDetailSnapshot(String time) {
    return 'بیک اپ $time پر محفوظ ہوا';
  }

  @override
  String repairDetailQuarantine(String name) {
    return 'خراب فائل $name کے طور پر رکھی گئی';
  }

  @override
  String get alr25Title => 'ڈیٹا بیس کی مرمت ہوئی یا جانچ ناکام';

  @override
  String get alr25Body =>
      'سرگوشی نے مقامی ڈیٹا بیس کی مرمت کی۔ آپ کا دیگر ڈیٹا محفوظ ہے۔ دیکھیں کیا بدلا اور بیک اپ جانچیں۔';

  @override
  String get alr25SeeWhatChanged => 'دیکھیں کیا بدلا';

  @override
  String get alr25RunBackupCheck => 'بیک اپ جانچ چلائیں';

  @override
  String get alr25Dismiss => 'بند کریں';

  @override
  String get alr25BackupCheckOk => 'بیک اپ جانچ کامیاب رہی۔';

  @override
  String get alr25BackupCheckFailed => 'کوئی قابل استعمال بیک اپ نہیں ملا۔';

  @override
  String get securityCentreTitle => 'سیکیورٹی سینٹر';

  @override
  String get securityCentreEmpty => 'کوئی سیکیورٹی الرٹ نہیں';

  @override
  String get securityCentreLoading => 'سیکیورٹی الرٹس لوڈ ہو رہے ہیں';

  @override
  String get securityCentreLoadFailed => 'سیکیورٹی الرٹس لوڈ نہیں ہو سکے۔';

  @override
  String securityCentreGenericAlertTitle(String alertId) {
    return '$alertId الرٹ';
  }

  @override
  String get securityCentreGenericAlertBody =>
      'سرگوشی نے اس ڈیوائس کے لیے ایک سیکیورٹی واقعہ درج کیا۔';

  @override
  String securityAlertTime(String time) {
    return '$time پر درج ہوا';
  }

  @override
  String get alr24Title => 'بار بار کریش کے بعد سیف موڈ شروع ہوا';

  @override
  String get alr24Body =>
      'سرگوشی اضافی فیچرز بند کر کے سیف موڈ میں شروع ہوئی۔ آپ کے پیغامات اب بھی پڑھنے کے قابل ہیں۔ تشخیص ایکسپورٹ کریں یا عام طور پر دوبارہ شروع کریں۔';

  @override
  String get alr24ExportDiagnostics => 'تشخیص ایکسپورٹ کریں';

  @override
  String get alr24RestartNormally => 'عام طور پر دوبارہ شروع کریں';

  @override
  String get safeModeScreenTitle => 'سیف موڈ';

  @override
  String get safeModeDescription =>
      'سرگوشی نے بار بار کریش محسوس کیے۔ آپ کی چیٹس پڑھنے کے قابل رہنے کے لیے اضافی فیچرز بند ہیں۔';

  @override
  String safeModeCrashes(int count) {
    return 'حالیہ کریش: $count';
  }

  @override
  String get safeModeDatabaseOk => 'ڈیٹا بیس جانچ: صحیح';

  @override
  String get safeModeDatabaseFailed => 'ڈیٹا بیس جانچ: ناکام';

  @override
  String safeModeDiagnosticsReady(int bytes) {
    return 'تشخیصی بنڈل تیار ہے ($bytes بائٹس)۔';
  }

  @override
  String get safeModeDiagnosticsFailed => 'تشخیص ایکسپورٹ نہیں ہو سکی۔';

  @override
  String get safeModeRestartDone =>
      'کریش ہسٹری صاف ہو گئی۔ سرگوشی اگلی بار عام طور پر شروع ہوگی۔';

  @override
  String get stn14Label => 'سیف موڈ';

  @override
  String get stn14RestartInSafeMode => 'سیف موڈ میں دوبارہ شروع کریں';
}
