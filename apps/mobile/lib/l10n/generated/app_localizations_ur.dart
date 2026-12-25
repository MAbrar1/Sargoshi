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

  @override
  String get signupTitle => 'سائن اپ';

  @override
  String get signupWelcomeTitle => 'سرگوشی میں خوش آمدید';

  @override
  String get signupWelcomeBody => 'نجی چیٹس، سست نیٹ ورک کے لیے بنی ہیں۔';

  @override
  String get signupMethodPhone => 'فون';

  @override
  String get signupMethodEmail => 'ای میل';

  @override
  String get signupPhoneLabel => 'فون نمبر';

  @override
  String get signupPhoneHint => 'مثال +923001234567';

  @override
  String get signupEmailLabel => 'ای میل پتہ';

  @override
  String get signupEmailHint => 'مثال name@example.com';

  @override
  String get signupIdentifierInvalidPhone =>
      'بین الاقوامی فارمیٹ میں فون نمبر لکھیں، مثال +923001234567۔';

  @override
  String get signupIdentifierInvalidEmail => 'درست ای میل پتہ لکھیں۔';

  @override
  String get signupIdentifierEmptyTitle =>
      'شروع کرنے کے لیے اپنا فون نمبر یا ای میل لکھیں';

  @override
  String get signupIdentifierEmptyBody => 'ہم آپ کو 6 ہندسوں کا کوڈ بھیجیں گے۔';

  @override
  String get signupSendCode => 'کوڈ بھیجیں';

  @override
  String get signupSendCodeEmail => 'ای میل پر کوڈ بھیجیں';

  @override
  String get signupSendCodeVoice => 'کال پر کوڈ سنائیں';

  @override
  String get signupVoiceUnavailable =>
      'کال کی سہولت ابھی دستیاب نہیں۔ اس کے بجائے ایس ایم ایس آزمائیں۔';

  @override
  String get signupLoading => 'لوڈ ہو رہا ہے';

  @override
  String get signupErrorTitle => 'کچھ غلط ہو گیا';

  @override
  String get signupErrorSend => 'کوڈ نہیں بھیجا جا سکا۔';

  @override
  String get signupErrorVerify => 'کوڈ چیک نہیں ہو سکا۔';

  @override
  String get signupErrorRegister => 'اکاؤنٹ نہیں بنایا جا سکا۔';

  @override
  String get signupErrorAge => 'عمر کا گروپ محفوظ نہیں ہو سکا۔';

  @override
  String get signupRateLimited =>
      'بہت زیادہ کوششیں۔ تھوڑا انتظار کریں اور پھر آزمائیں۔';

  @override
  String get signupServerError => 'سرور مصروف ہے۔ دوبارہ آزمائیں۔';

  @override
  String get signupOfflineTitle => 'آپ آف لائن ہیں';

  @override
  String get signupOffline => 'اپنا کنکشن چیک کریں اور دوبارہ آزمائیں۔';

  @override
  String get signupPermissionTitle => 'اجازت نہیں ملی';

  @override
  String get signupPermissionDenied =>
      'سرگوشی کے نیٹ ورک رسائی چیک کریں اور دوبارہ آزمائیں۔';

  @override
  String get signupRetry => 'دوبارہ کوشش';

  @override
  String get signupContinue => 'جاری رکھیں';

  @override
  String signupCodeSentSms(String contact) {
    return 'ہم نے $contact پر ایس ایم ایس سے 6 ہندسوں کا کوڈ بھیجا ہے۔';
  }

  @override
  String signupCodeSentEmail(String contact) {
    return 'ہم نے $contact پر ای میل سے 6 ہندسوں کا کوڈ بھیجا ہے۔';
  }

  @override
  String signupCodeSentVoice(String contact) {
    return 'ہم $contact پر کال کر کے 6 ہندسوں کا کوڈ سنا رہے ہیں۔';
  }

  @override
  String get signupVerifyTitle => 'اپنا کوڈ لکھیں';

  @override
  String get signupVerifyLabel => '6 ہندسوں کا کوڈ';

  @override
  String get signupVerifyHint => 'مثال 123456';

  @override
  String get signupVerifyButton => 'تصدیق کریں';

  @override
  String get signupCodeInvalid =>
      'یہ کوڈ درست نہیں یا ختم ہو گیا ہے۔ کوڈ چیک کر کے دوبارہ آزمائیں۔';

  @override
  String signupResendIn(int seconds) {
    return '$seconds سیکنڈ میں دوبارہ بھیجیں';
  }

  @override
  String get signupResendCode => 'کوڈ دوبارہ بھیجیں';

  @override
  String get signupCodeAutofilled => 'کوڈ ایس ایم ایس سے بھر دیا گیا۔';

  @override
  String get signupChangeIdentifier => 'دوسرا فون یا ای میل استعمال کریں';

  @override
  String get signupCodeEmptyTitle => 'کوڈ ابھی نہیں آیا';

  @override
  String get signupCodeEmptyBody => 'کنکشن چیک کریں، پھر کوڈ دوبارہ بھیجیں۔';

  @override
  String get signupUsernameTitle => 'اپنا یوزر نیم چنیں';

  @override
  String get signupUsernameBody =>
      'یوزر نیم چھوٹے حروف، 3 سے 32 حروف، صرف حروف، ہندسے اور انڈر سکور۔';

  @override
  String get signupUsernameEmptyTitle => 'جاری رکھنے کے لیے یوزر نیم چنیں';

  @override
  String get signupUsernameLabel => 'یوزر نیم';

  @override
  String get signupUsernameHint => 'مثال your_name';

  @override
  String get signupUsernameInvalid =>
      '3 سے 32 چھوٹے حروف، ہندسے یا انڈر سکور استعمال کریں، پہلا حرف چھوٹا ہو۔';

  @override
  String get signupUsernameReserved => 'یہ یوزر نیم محفوظ ہے۔ دوسرا آزمائیں۔';

  @override
  String get signupUsernameTaken => 'یہ یوزر نیم لیا جا چکا ہے۔ دوسرا آزمائیں۔';

  @override
  String get signupRegisterButton => 'اکاؤنٹ بنائیں';

  @override
  String get signupIdentifierInUse =>
      'اس فون یا ای میل پر اس سرور پر اکاؤنٹ موجود ہے۔';

  @override
  String get signupAgeTitle => 'آپ کی عمر';

  @override
  String get signupAgeBody =>
      'اپنی تاریخ پیدائش چنیں۔ ہم شناختی کارڈ نہیں مانگتے اور تاریخ پیدائش اپ لوڈ نہیں کرتے۔';

  @override
  String get signupAgeDay => 'دن';

  @override
  String get signupAgeMonth => 'مہینہ';

  @override
  String get signupAgeYear => 'سال';

  @override
  String get signupMonth1 => 'جنوری';

  @override
  String get signupMonth2 => 'فروری';

  @override
  String get signupMonth3 => 'مارچ';

  @override
  String get signupMonth4 => 'اپریل';

  @override
  String get signupMonth5 => 'مئی';

  @override
  String get signupMonth6 => 'جون';

  @override
  String get signupMonth7 => 'جولائی';

  @override
  String get signupMonth8 => 'اگست';

  @override
  String get signupMonth9 => 'ستمبر';

  @override
  String get signupMonth10 => 'اکتوبر';

  @override
  String get signupMonth11 => 'نومبر';

  @override
  String get signupMonth12 => 'دسمبر';

  @override
  String get signupAgeBandUnder13 => '13 سے کم';

  @override
  String get signupAgeBand13to15 => '13 سے 15';

  @override
  String get signupAgeBand16over => '16 یا زیادہ';

  @override
  String signupAgeSelected(int day, String month, int year) {
    return 'تاریخ پیدائش: $day $month $year';
  }

  @override
  String signupAgeDefaultsTitle(String band) {
    return '$band کے لیے طے شدہ ترتیبات';
  }

  @override
  String get signupAgeDefaultsUnder13 =>
      'اکاؤنٹ والدین کے زیر انتظام ہے۔ پیغامات صرف رابطوں سے۔ گروپ دعوتیں صرف رابطوں سے۔ قواعد بچے کو نظر آتے ہیں۔ والدین پیغامات نہیں پڑھ سکتے۔';

  @override
  String get signupAgeDefaults13to15 =>
      'پیغامات صرف رابطوں سے۔ گروپ دعوتیں صرف رابطوں سے۔ یوزر نیم سے تلاش بند۔';

  @override
  String get signupAgeDefaults16over =>
      'عام پرائیویسی ترتیبات۔ آپ بعد میں سیٹنگز سے بدل سکتے ہیں۔';

  @override
  String get signupParentRouteTitle => 'والدین کے زیر انتظام اکاؤنٹس';

  @override
  String get signupParentRouteBody =>
      'والدین کے زیر انتظام اکاؤنٹ والدین کے اکاؤنٹ کے ساتھ بنتا ہے۔ والدین طے کرتے ہیں کہ کون بچے سے رابطہ کر سکتا ہے اور بچہ کن گروپس میں شامل ہو سکتا ہے۔ بچہ یہ قواعد دیکھتا ہے، کوئی خفیہ موڈ نہیں، اور والدین پیغامات نہیں پڑھ سکتے۔';

  @override
  String get signupAgeSaveButton => 'عمر کا گروپ محفوظ کریں';

  @override
  String get signupAgeSaved => 'عمر کا گروپ محفوظ ہو گیا۔';

  @override
  String get signupAgeLocked =>
      'آپ کا عمر کا گروپ پہلے ہی محفوظ ہے اور بدلا نہیں جا سکتا۔';

  @override
  String get signupInvalidAgeBand => 'یہ عمر کا گروپ درست نہیں۔';

  @override
  String get stc15Label => 'تاریخ پیدائش اور عمر کی ترتیبات';

  @override
  String signupAgeProfileRow(String date, String band) {
    return 'تاریخ پیدائش: $date، عمر کا گروپ: $band';
  }

  @override
  String get signupAgeDone => 'سرگوشی میں جاری رکھیں';

  @override
  String get signupAgePickerDay => 'پیدائش کا دن چنیں';

  @override
  String get signupAgePickerMonth => 'پیدائش کا مہینہ چنیں';

  @override
  String get signupAgePickerYear => 'پیدائش کا سال چنیں';

  @override
  String get signupAgeNoId => 'ہم شناختی کارڈ یا کوئی دستاویز نہیں مانگتے۔';
}
