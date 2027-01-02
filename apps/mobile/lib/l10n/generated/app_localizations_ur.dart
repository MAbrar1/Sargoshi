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

  @override
  String get commonRetry => 'دوبارہ کوشش';

  @override
  String get commonCancel => 'منسوخ';

  @override
  String get commonEveryone => 'سب';

  @override
  String get commonContacts => 'رابطے';

  @override
  String get commonNobody => 'کوئی نہیں';

  @override
  String get homeWelcomeTitle => 'سرگوشی میں خوش آمدید';

  @override
  String get homeWelcomeBody =>
      'نجی بات چیت شروع کرنے کے لیے اپنا اکاؤنٹ بنائیں۔';

  @override
  String get homeCreateAccount => 'اکاؤنٹ بنائیں';

  @override
  String get homeAccountTitle => 'آپ کا اکاؤنٹ';

  @override
  String get homeProfileEntry => 'پروفائل';

  @override
  String get homeUsernameEntry => 'صارف نام';

  @override
  String get homeCardEntry => 'پروفائل کارڈ';

  @override
  String get homeStatusSet => 'اسٹیٹس لگائیں';

  @override
  String get homeAccountError => 'آپ کا اکاؤنٹ لوڈ نہیں ہو سکا۔';

  @override
  String get profileTitle => 'پروفائل';

  @override
  String get profilePhotoPick => 'تصویر چنیں';

  @override
  String get profilePhotoRemove => 'تصویر ہٹائیں';

  @override
  String get profilePhotoTooLarge =>
      'یہ تصویر بہت بڑی ہے۔ 2 ایم بی سے چھوٹی تصویر چنیں۔';

  @override
  String get profileDisplayName => 'ظاہری نام';

  @override
  String get profileBio => 'تعارف';

  @override
  String get profileBioHint => 'اپنے بارے میں کچھ بتائیں';

  @override
  String get profilePhotoVisibility => 'آپ کی تصویر کون دیکھ سکتا ہے';

  @override
  String get profileNameVisibility => 'آپ کا نام کون دیکھ سکتا ہے';

  @override
  String get profileBioVisibility => 'آپ کا تعارف کون دیکھ سکتا ہے';

  @override
  String get profileAudioVisibility => 'آپ کا نام کون سن سکتا ہے';

  @override
  String get profileAudioTitle => 'نام کا تلفظ';

  @override
  String get profileAudioRecord => 'تلفظ ریکارڈ کریں';

  @override
  String get profileAudioStop => 'ریکارڈنگ روکیں';

  @override
  String get profileAudioPlay => 'تلفظ سنیں';

  @override
  String get profileAudioStopPlay => 'آڈیو روکیں';

  @override
  String get profileAudioDelete => 'تلفظ حذف کریں';

  @override
  String get profileAudioRecorded => 'تلفظ اس ڈیوائس پر محفوظ ہے۔';

  @override
  String get profileAudioPermission =>
      'نام ریکارڈ کرنے کے لیے مائیکروفون کی اجازت چاہیے۔';

  @override
  String get profilePreview => 'اس طرح دیکھیں';

  @override
  String get profilePreviewTitle => 'دوسرے کیا دیکھتے ہیں';

  @override
  String get profilePreviewHidden => 'اس سامعین کے لیے چھپا ہے';

  @override
  String get profileSave => 'پروفائل محفوظ کریں';

  @override
  String get profileSaved => 'پروفائل محفوظ ہو گیا۔';

  @override
  String get profileNameError => '64 حروف تک کا نام درج کریں۔';

  @override
  String get profileBioError => 'تعارف 160 حروف سے کم رکھیں۔';

  @override
  String get profileCardLink => 'پروفائل کارڈ اور لنکس';

  @override
  String get profileUsernameLink => 'صارف نام بدلیں';

  @override
  String get profileEmptyTitle => 'ابھی کوئی اکاؤنٹ نہیں';

  @override
  String get profileEmptyBody => 'پروفائل بدلنے کے لیے پہلے اکاؤنٹ بنائیں۔';

  @override
  String get profilePermissionDenied =>
      'پروفائل بدلنے کے لیے اکاؤنٹ تک رسائی دیں۔';

  @override
  String get usernameTitle => 'صارف نام بدلیں';

  @override
  String get usernameCurrent => 'موجودہ صارف نام';

  @override
  String get usernameNew => 'نیا صارف نام';

  @override
  String get usernameHint => '3 سے 32 حروف، ہندسے یا انڈر اسکور';

  @override
  String get usernameCheck => 'دستیابی چیک کریں';

  @override
  String get usernameAvailable => 'یہ صارف نام دستیاب ہے۔';

  @override
  String get usernameReclaimable =>
      'یہ آپ کا پرانا صارف نام ہے اور اب بھی آپ کے لیے مخصوص ہے۔';

  @override
  String get usernameTaken => 'یہ صارف نام لیا جا چکا ہے۔ دوسرا آزمائیں۔';

  @override
  String get usernameReserved => 'یہ صارف نام مخصوص ہے۔ دوسرا آزمائیں۔';

  @override
  String get usernameBurner =>
      'یہ صارف نام استعمال نہیں ہو سکتا۔ دوسرا آزمائیں۔';

  @override
  String get usernameSame => 'یہ پہلے سے آپ کا صارف نام ہے۔';

  @override
  String get usernameInvalid =>
      'حروف، ہندسوں یا انڈر اسکور کے ساتھ 3 سے 32 چھوٹے حروف استعمال کریں، پہلا حرف ہو۔ مخصوص نام منع ہیں۔';

  @override
  String usernameCooldown(String date) {
    return 'آپ $date کو دوبارہ صارف نام بدل سکتے ہیں۔';
  }

  @override
  String get usernameCooldownActive => 'صارف نام کی تبدیلی پر وقفہ ہے۔';

  @override
  String usernameOldReserved(String username, String date) {
    return 'آپ کا پرانا صارف نام @$username $date تک آپ کے لیے مخصوص ہے۔';
  }

  @override
  String get usernameChange => 'صارف نام بدلیں';

  @override
  String get usernameChanged => 'صارف نام بدل گیا۔';

  @override
  String get usernameLookalikeTitle => 'یہ دوسرے نام جیسا لگتا ہے';

  @override
  String usernameLookalikeCurrent(String username) {
    return 'یہ آپ کے موجودہ صارف نام @$username جیسا لگتا ہے۔';
  }

  @override
  String usernameLookalikeReserved(String username) {
    return 'یہ آپ کے مخصوص صارف نام @$username جیسا لگتا ہے۔';
  }

  @override
  String usernameLookalikeDisplay(String name) {
    return 'یہ آپ کے ظاہری نام $name جیسا لگتا ہے۔';
  }

  @override
  String usernameCooldownError(String days) {
    return 'صارف نام کی تبدیلی $days دن کے لیے مقفل ہے۔';
  }

  @override
  String get usernameError => 'صارف نام چیک نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get usernameEmptyTitle => 'ابھی کوئی اکاؤنٹ نہیں';

  @override
  String get usernameEmptyBody => 'صارف نام چننے کے لیے پہلے اکاؤنٹ بنائیں۔';

  @override
  String get statusTitle => 'اسٹیٹس';

  @override
  String get statusEmpty => 'کوئی اسٹیٹس نہیں لگا۔';

  @override
  String get statusEmoji => 'ایموجی';

  @override
  String get statusText => 'اسٹیٹس متن';

  @override
  String get statusTextError => 'پہلے مختصر اسٹیٹس لکھیں۔';

  @override
  String get statusDuration => 'کب تک';

  @override
  String get statusDuration30m => '30 منٹ';

  @override
  String get statusDuration1h => '1 گھنٹہ';

  @override
  String get statusDuration4h => '4 گھنٹے';

  @override
  String get statusDuration8h => '8 گھنٹے';

  @override
  String get statusDurationNone => 'بغیر اختتام';

  @override
  String get statusAudience => 'آپ کا اسٹیٹس کون دیکھ سکتا ہے';

  @override
  String get statusPresetWork => 'کام';

  @override
  String get statusPresetPraying => 'نماز';

  @override
  String get statusPresetDriving => 'گاڑی چلا رہے ہیں';

  @override
  String get statusPresetAway => 'دور';

  @override
  String get statusSave => 'اسٹیٹس محفوظ کریں';

  @override
  String get statusSaved => 'اسٹیٹس محفوظ ہو گیا۔';

  @override
  String get statusClear => 'اسٹیٹس ہٹائیں';

  @override
  String get statusCleared => 'اسٹیٹس ہٹا دیا گیا۔';

  @override
  String get statusError => 'اسٹیٹس محفوظ نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String statusEndsAt(String date) {
    return '$date کو ختم';
  }

  @override
  String get cardTitle => 'پروفائل کارڈ';

  @override
  String get cardStyle => 'کارڈ انداز';

  @override
  String get cardStyleLight => 'روشن';

  @override
  String get cardStyleDark => 'تاریک';

  @override
  String get cardStylePrint => 'پرنٹ';

  @override
  String get cardBanner => 'بینر';

  @override
  String get cardBannerDawn => 'صبح';

  @override
  String get cardBannerVault => 'وولٹ';

  @override
  String get cardBannerSubtle => 'ہلکا';

  @override
  String get cardBannerSolid => 'ٹھوس';

  @override
  String get cardAccent => 'رنگ';

  @override
  String get cardLinksTitle => 'لنکس';

  @override
  String get cardAddLink => 'لنک شامل کریں';

  @override
  String get cardLinkLabel => 'لیبل';

  @override
  String get cardLinkUrl => 'لنک پتہ';

  @override
  String get cardRemoveLink => 'لنک ہٹائیں';

  @override
  String get cardLinksError =>
      'ہر لنک کے لیے لیبل اور http یا https پتہ درکار ہے۔ زیادہ سے زیادہ 5 لنکس۔';

  @override
  String get cardAudience => 'اس طرح دیکھیں';

  @override
  String get cardSave => 'پروفائل کارڈ محفوظ کریں';

  @override
  String get cardSaved => 'پروفائل کارڈ محفوظ ہو گیا۔';

  @override
  String get cardSaveImage => 'تصویر محفوظ کریں';

  @override
  String get cardShare => 'شیئر کریں';

  @override
  String get cardPrint => 'پرنٹ کریں';

  @override
  String get cardImageSaved => 'شیئر کارڈ تصویر محفوظ ہو گئی۔';

  @override
  String get cardShareUnavailable => 'اس ڈیوائس پر شیئرنگ دستیاب نہیں۔';

  @override
  String get cardPrintStarted => 'پرنٹ ڈائیلاگ کھل گیا۔';

  @override
  String get cardShareError => 'کارڈ شیئر نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get cardPermissionDenied =>
      'کارڈ محفوظ، شیئر یا پرنٹ کرنے کے لیے اجازت چاہیے۔';

  @override
  String get cardEmptyTitle => 'ابھی کوئی اکاؤنٹ نہیں';

  @override
  String get cardEmptyBody => 'پروفائل کارڈ بنانے کے لیے پہلے اکاؤنٹ بنائیں۔';

  @override
  String get cardSoundPronounce => 'نام کا تلفظ';

  @override
  String get cardWorking => 'کارڈ تیار ہو رہا ہے...';

  @override
  String get cardFindMe => 'مجھے سرگوشی پر تلاش کریں';

  @override
  String get cardQrLabel => 'آپ کے پروفائل کا کیو آر کوڈ';

  @override
  String get cardPhotoAlt => 'پروفائل تصویر';

  @override
  String get cardShared => 'شیئر شیٹ کھل گئی۔';

  @override
  String get appLockTitle => 'ایپ لاک';

  @override
  String get appLockSetupSubtitle =>
      'سرگوشی کو پن یا بائیو میٹرکس سے لاک کریں۔ یہ وولٹ لاک سے الگ ہے۔';

  @override
  String get appLockModeLabel => 'ایپ لاک';

  @override
  String get appLockModeOff => 'بند';

  @override
  String get appLockModePin => 'پن';

  @override
  String get appLockModeBiometrics => 'بائیو میٹرکس';

  @override
  String get appLockAfterLabel => 'اس کے بعد لاک کریں';

  @override
  String get appLockAfterImmediately => 'فوراً';

  @override
  String get appLockAfter1m => '1 منٹ';

  @override
  String get appLockAfter5m => '5 منٹ';

  @override
  String get appLockAfter30m => '30 منٹ';

  @override
  String get appLockPinLabel => '6 ہندسی پن';

  @override
  String get appLockPinHint => '6 ہندسے استعمال کریں';

  @override
  String get appLockPinConfirmLabel => 'پن کی تصدیق کریں';

  @override
  String get appLockPinLengthError => 'بالکل 6 ہندسوں کا پن استعمال کریں۔';

  @override
  String get appLockPinMismatch => 'دونوں پن ایک جیسے نہیں ہیں۔';

  @override
  String get appLockBiometricFallbackNote =>
      'بائیو میٹرکس ایپ کھولتے ہیں۔ آپ کا پن متبادل ہے۔';

  @override
  String get appLockSave => 'ایپ لاک محفوظ کریں';

  @override
  String get appLockSaved => 'ایپ لاک محفوظ ہو گیا۔';

  @override
  String get appLockSaveError => 'ایپ لاک محفوظ نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get appLockBiometricUnavailable =>
      'اس ڈیوائس پر بائیو میٹرکس دستیاب نہیں۔ اس کے بجائے پن لگائیں۔';

  @override
  String get appLockBiometricReason => 'سرگوشی کھولیں';

  @override
  String get appLockBiometricUsePin => 'پن استعمال کریں';

  @override
  String get appLockWorking => 'ایپ لاک محفوظ ہو رہا ہے...';

  @override
  String get appLockOfflineHint =>
      'ایپ لاک آف لائن کام کرتا ہے۔ کچھ بھی اس ڈیوائس سے باہر نہیں جاتا۔';

  @override
  String get appLockGateTitle => 'سرگوشی لاک ہے';

  @override
  String get appLockGatePinPrompt => 'اپنا 6 ہندسی پن درج کریں';

  @override
  String get appLockGateBiometricPrompt =>
      'بائیو میٹرکس یا اپنا پن استعمال کریں';

  @override
  String get appLockGateBackspace => 'ہندسہ مٹائیں';

  @override
  String appLockGateWrongPin(String remaining) {
    return 'غلط پن۔ تاخیر سے پہلے $remaining کوششیں باقی ہیں۔';
  }

  @override
  String appLockGateDelay(String seconds) {
    return 'بہت زیادہ غلط پن۔ $seconds سیکنڈ بعد دوبارہ کوشش کریں۔';
  }

  @override
  String get appLockGateDelayOnly =>
      'بہت زیادہ غلط پن۔ کچھ دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get appLockGateLoading => 'آپ کا لاک چیک ہو رہا ہے...';

  @override
  String get appLockGateChecking => 'پن چیک ہو رہا ہے...';

  @override
  String get appLockGateErrorTitle => 'ایپ لاک لوڈ نہیں ہو سکا';

  @override
  String get appLockGateErrorBody =>
      'محفوظ لاک ڈیٹا خراب ہے۔ دوبارہ کوشش کریں۔';

  @override
  String get appLockGateRetry => 'دوبارہ کوشش کریں';

  @override
  String get appLockPinPadLabel => 'پن پیڈ';

  @override
  String get appLockGateBiometricFailed =>
      'بائیو میٹرکس کام نہیں کیا۔ اپنا پن استعمال کریں۔';

  @override
  String get reglockTitle => 'رجسٹریشن لاک پن';

  @override
  String get reglockLoading => 'رجسٹریشن لاک لوڈ ہو رہا ہے...';

  @override
  String get reglockEmptyTitle => 'ابھی کوئی اکاؤنٹ نہیں';

  @override
  String get reglockEmptyBody =>
      'رجسٹریشن لاک پن لگانے کے لیے پہلے اکاؤنٹ بنائیں۔';

  @override
  String get reglockIntro =>
      'رجسٹریشن لاک پن کسی کو یہ نہیں دیتا کہ وہ آپ کا فون نمبر یا ای میل نئے اکاؤنٹ پر رجسٹر کرے۔';

  @override
  String get reglockHintFreeTitle => 'اس پن کا کوئی اشارہ نہیں';

  @override
  String get reglockHintFreeNote =>
      'کوئی اشارہ اور کوئی ریکوری کوڈ محفوظ نہیں ہوتا۔ بھول جانے پر ہم یہ پن نہیں دکھا یا ری سیٹ کر سکتے۔';

  @override
  String get reglockOnTitle => 'رجسٹریشن لاک آن ہے';

  @override
  String get reglockOnBody =>
      'آپ کا فون نمبر اور ای میل نئی رجسٹریشن سے محفوظ ہیں۔';

  @override
  String reglockLastConfirmed(String date) {
    return 'آخری تصدیق $date';
  }

  @override
  String get reglockNeverConfirmed => 'ابھی تصدیق نہیں ہوئی';

  @override
  String get reglockReminderTitle => 'اپنا پن دوبارہ درج کریں';

  @override
  String get reglockReminderBody =>
      '14 دن ہو گئے ہیں۔ ابھی اپنا پن دوبارہ درج کریں تاکہ آپ اسے نہ بھولیں۔';

  @override
  String get reglockPinLabel => 'رجسٹریشن لاک پن';

  @override
  String get reglockPinHint => '6 ہندسے استعمال کریں';

  @override
  String get reglockPinConfirmLabel => 'پن کی تصدیق کریں';

  @override
  String get reglockPinLengthError => 'بالکل 6 ہندسوں کا پن استعمال کریں۔';

  @override
  String get reglockPinMismatch => 'دونوں پن ایک جیسے نہیں ہیں۔';

  @override
  String get reglockSetAction => 'پن لگائیں';

  @override
  String get reglockChangeAction => 'پن بدلیں';

  @override
  String get reglockReenterAction => 'پن دوبارہ درج کریں';

  @override
  String get reglockRemoveAction => 'رجسٹریشن لاک ہٹائیں';

  @override
  String get reglockRemoveTitle => 'رجسٹریشن لاک ہٹائیں؟';

  @override
  String get reglockRemoveBody =>
      'تب کوئی بھی جو آپ کا نمبر یا ای میل جانتا ہے نیا اکاؤنٹ رجسٹر کر سکتا ہے۔';

  @override
  String get reglockRemoveConfirm => 'ہٹائیں';

  @override
  String get reglockCancel => 'منسوخ کریں';

  @override
  String get reglockSaved => 'رجسٹریشن لاک پن محفوظ ہو گیا۔';

  @override
  String get reglockReentered => 'رجسٹریشن لاک پن کی تصدیق ہو گئی۔';

  @override
  String get reglockRemoved => 'رجسٹریشن لاک ہٹا دیا گیا۔';

  @override
  String get reglockError =>
      'رجسٹریشن لاک پن محفوظ نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String reglockRateLimited(String seconds) {
    return 'بہت زیادہ کوششیں۔ $seconds سیکنڈ بعد دوبارہ کوشش کریں۔';
  }

  @override
  String get reglockPermissionDenied =>
      'آپ کا سیشن رجسٹریشن لاک نہیں بدل سکتا۔ دوبارہ سائن ان کریں۔';

  @override
  String get reglockOffline =>
      'آپ آف لائن ہیں۔ رجسٹریشن لاک بدلنے کے لیے جڑیں۔';

  @override
  String get reglockWorking => 'کام جاری ہے...';

  @override
  String get reglockRetry => 'دوبارہ کوشش کریں';

  @override
  String get reglockErrorTitle => 'کچھ غلط ہو گیا';

  @override
  String get reglockOfflineTitle => 'آپ آف لائن ہیں';

  @override
  String get reglockPermissionTitle => 'اجازت نہیں';

  @override
  String get securityAppLockEntry => 'ایپ لاک';

  @override
  String get securityReglockEntry => 'رجسٹریشن لاک پن';

  @override
  String get reglockCurrentPinLabel => 'موجودہ پن';

  @override
  String get reglockCurrentPinHint => 'وہ پن لکھیں جو آپ ابھی استعمال کرتے ہیں';

  @override
  String get reglockCurrentPinLengthError =>
      'اپنا موجودہ 6 ہندسوں کا پن لکھیں۔';

  @override
  String get reglockCurrentPinWrong => 'موجودہ پن غلط ہے۔';

  @override
  String get reglockNewPinLabel => 'نیا پن';

  @override
  String get securityPasskeysEntry => 'پاس کی اور سیکیورٹی کی';

  @override
  String get securityRecoveryEntry => 'ریکوری کی';

  @override
  String get recoveryTitle => 'ریکوری کی';

  @override
  String get recoveryEmptyTitle => 'ابھی کوئی اکاؤنٹ نہیں';

  @override
  String get recoveryEmptyBody => 'ریکوری کٹ بنانے کے لیے پہلے اکاؤنٹ بنائیں۔';

  @override
  String get recoveryWarningTitle => 'یہ الفاظ کاغذ پر لکھیں';

  @override
  String get recoveryWarningBody =>
      'یہ 24 الفاظ بغیر کوڈ کے آپ کا اکاؤنٹ کھولتے ہیں۔ سرگوشی سپورٹ انہیں کبھی نہیں مانگے گی۔';

  @override
  String get recoveryKitTitle => 'ریکوری کٹ';

  @override
  String get recoveryKitNote =>
      'یہ کاغذ محفوظ جگہ رکھیں۔ ان الفاظ والا کوئی بھی شخص سائن ان کر سکتا ہے۔';

  @override
  String get recoverySaveKit => 'کٹ محفوظ کریں';

  @override
  String get recoveryPrintKit => 'کٹ پرنٹ کریں';

  @override
  String get recoveryKitSaved => 'ریکوری کٹ محفوظ ہو گئی۔';

  @override
  String get recoveryKitPrinted => 'ریکوری کٹ پرنٹ کے لیے بھیج دی گئی۔';

  @override
  String get recoveryOffline =>
      'آپ آف لائن ہیں۔ ریکوری کی رجسٹر کرنے کے لیے کنیکٹ کریں۔';

  @override
  String get recoveryPermissionDenied =>
      'آپ کا سیشن ریکوری کی محفوظ نہیں کر سکتا۔ دوبارہ سائن ان کریں۔';

  @override
  String get recoveryError => 'ریکوری کٹ محفوظ نہیں ہو سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get recoveryQuizTitle => 'ریکوری کٹ کوئز';

  @override
  String get recoveryQuizBody =>
      'اپنی کٹ سے تین الفاظ لکھیں تاکہ ثابت ہو کہ آپ نے انہیں لکھ لیا ہے۔';

  @override
  String get recoveryQuizStart => 'کوئز شروع کریں';

  @override
  String get recoveryQuizDone => 'کوئز پاس ہو گیا۔';

  @override
  String recoveryQuizPrompt(String number) {
    return 'لفظ $number';
  }

  @override
  String get recoveryQuizWrong =>
      'یہ لفظ میل نہیں کھاتا۔ کاغذ دیکھ کر دوبارہ کوشش کریں۔';

  @override
  String get recoveryQuizSubmit => 'جواب چیک کریں';

  @override
  String get recoveryQuizPassed => 'کوئز پاس ہو گیا۔ اپنی کٹ محفوظ رکھیں۔';

  @override
  String get recoverySignInSetting => 'ریکوری کی سے سائن ان';

  @override
  String get recoverySignInSettingBody =>
      'اس ڈیوائس کو کوڈ کے بجائے ریکوری کی سے سائن ان کرنے دیں۔';

  @override
  String get recoverySignInAllow => 'اجازت دیں';

  @override
  String get recoverySignInDisallow => 'منع کریں';

  @override
  String get recoverySignInAction => 'ریکوری کی سے سائن ان کریں';

  @override
  String get recoverySigninTitle => 'ریکوری کی سے سائن ان';

  @override
  String get recoverySigninChecksumWrong =>
      'چیک سم غلط لگ رہا ہے۔ الفاظ دیکھیں۔';

  @override
  String recoverySigninWordUnknown(String number) {
    return 'لفظ $number فہرست میں نہیں ہے۔';
  }

  @override
  String get recoverySigninChecksumOk => 'چیک سم درست لگ رہا ہے۔';

  @override
  String get recoverySigninQrInvalid =>
      'یہ کیو آر کوڈ سرگوشی ریکوری کٹ کا نہیں ہے۔';

  @override
  String get recoverySigninIdentifierError => 'اپنا ای میل یا فون نمبر لکھیں۔';

  @override
  String get recoverySigninInvalidPhrase => 'ریکوری کی درست نہیں ہے۔';

  @override
  String get recoverySigninSuccessTitle => 'ریکوری کی قبول ہو گئی';

  @override
  String get recoverySigninSuccessBody =>
      'اب آپ بھروسے والی ڈیوائس سے اس ڈیوائس کی منظوری جاری رکھ سکتے ہیں۔';

  @override
  String get recoverySigninFallbackTitle => 'اس کے بجائے کوڈ استعمال کریں';

  @override
  String get recoverySigninFallbackBody =>
      'ریکوری کی نہ ہو تو آپ ہمیشہ ایک بار کے کوڈ سے سائن ان کر سکتے ہیں۔';

  @override
  String get recoverySigninIdentifierLabel => 'ای میل یا فون نمبر';

  @override
  String get recoverySigninIdentifierHint => 'آپ کے اکاؤنٹ کا نمبر یا ای میل';

  @override
  String get recoverySigninPhraseLabel => 'ریکوری کی';

  @override
  String get recoverySigninPhraseHint =>
      '24 الفاظ لکھیں یا ریکوری کٹ کا کیو آر اسکین کریں';

  @override
  String get recoverySigninSuggestions => 'لفظ کے مشورے';

  @override
  String get recoverySigninUnknownWords => 'کچھ الفاظ فہرست میں نہیں ہیں۔';

  @override
  String get recoverySigninScan => 'ریکوری کٹ کیو آر اسکین کریں';

  @override
  String get recoverySigninBlockedTitle => 'ریکوری کی سے سائن ان بند ہے';

  @override
  String get recoverySigninBlockedBody =>
      'پہلے ریکوری کی سیٹنگ میں “ریکوری کی سے سائن ان” آن کریں۔';

  @override
  String get recoverySigninPermissionDenied => 'اسکینر کی اجازت چاہیے۔';

  @override
  String get recoverySigninSubmit => 'سائن ان کریں';

  @override
  String get recoverySigninUseCode => 'ایک بار کا کوڈ استعمال کریں';

  @override
  String get passkeysTitle => 'پاس کی اور سیکیورٹی کی';

  @override
  String get passkeysEmptyTitle => 'ابھی کوئی اکاؤنٹ نہیں';

  @override
  String get passkeysEmptyBody => 'پاس کی شامل کرنے کے لیے پہلے اکاؤنٹ بنائیں۔';

  @override
  String get passkeysWhatIsTitle => 'پاس کی کیا ہے؟';

  @override
  String get passkeysWhatIsBody =>
      'پاس کی آپ کو فنگر پرنٹ، چہرے یا اسکرین لاک سے سائن ان کرنے دیتی ہے۔ یہ کوڈ کی جگہ لیتی ہے۔';

  @override
  String get securityKeysWhatIsBody =>
      'سیکیورٹی کی ایک چھوٹی USB-C یا NFC کی ہے۔ سائن ان کے لیے اسے ٹچ کریں۔ کھو جائے تو ریکوری کی سنبھال کر رکھیں۔';

  @override
  String get passkeysWhatIsOk => 'جاری رکھیں';

  @override
  String get passkeysAdded => 'شامل ہو گئی۔';

  @override
  String get passkeysTested => 'کی ٹیسٹ پاس ہو گئی۔';

  @override
  String get passkeysSignInAccepted => 'پاس کی سائن ان قبول ہو گئی۔';

  @override
  String get passkeysRemoveTitle => 'یہ کی ہٹائیں؟';

  @override
  String get passkeysRemoveBody =>
      'دوبارہ شامل کرنے تک آپ اس کی سے سائن ان نہیں کر سکیں گے۔';

  @override
  String get passkeysRemoveConfirm => 'ہٹائیں';

  @override
  String get passkeysRemoved => 'کی ہٹا دی گئی۔';

  @override
  String get passkeysRecoveryPathTitle => 'آپ ہمیشہ واپس آ سکتے ہیں';

  @override
  String get passkeysRecoveryPathBody =>
      'پاس کی یا سیکیورٹی کی کھو جائے تو ریکوری کی یا ایک بار کا کوڈ استعمال کریں۔ سپورٹ آپ کی بحال نہیں کر سکتی۔';

  @override
  String get passkeysSignInAction => 'پاس کی سے سائن ان کریں';

  @override
  String get passkeysUseRecoveryKey => 'ریکوری کی استعمال کریں';

  @override
  String get passkeysUseCode => 'ایک بار کا کوڈ استعمال کریں';

  @override
  String get passkeysUnavailableTitle => 'پاس کی دستیاب نہیں';

  @override
  String get passkeysUnavailableBody =>
      'اس ڈیوائس میں پاس کی پرووائیڈر نہیں ہے۔ ریکوری کی یا کوڈ استعمال کریں۔';

  @override
  String get passkeysPermissionDenied =>
      'پاس کی استعمال کرنے کے لیے کریڈینشل کی اجازت چاہیے۔';

  @override
  String get passkeysError => 'پاس کی کا عمل ناکام ہو گیا۔ دوبارہ کوشش کریں۔';

  @override
  String get passkeysListTitle => 'آپ کی پاس کی اور سیکیورٹی کی';

  @override
  String get passkeysNone => 'ابھی کوئی پاس کی یا سیکیورٹی کی نہیں۔';

  @override
  String get passkeysKindPasskey => 'پاس کی';

  @override
  String get passkeysKindSecurityKey => 'سیکیورٹی کی';

  @override
  String get passkeysLastUseNever => 'کبھی استعمال نہیں ہوئی';

  @override
  String passkeysLastUse(String date) {
    return 'آخری استعمال $date';
  }

  @override
  String passkeysTestedAt(String date) {
    return 'ٹیسٹ $date';
  }

  @override
  String get passkeysTestAction => 'کی ٹیسٹ کریں';

  @override
  String get passkeysAddTitle => 'پاس کی یا سیکیورٹی کی شامل کریں';

  @override
  String get passkeysNameHint => 'اس کی کا نام لکھیں';

  @override
  String get passkeysNameError => 'اس کی کا نام لکھیں۔';

  @override
  String get passkeysAddAction => 'کی شامل کریں';

  @override
  String get passkeysWhatIsButton => 'یہ کیا ہے؟';

  @override
  String get linkWaitingTitle => 'منظوری کا انتظار';

  @override
  String linkWaitingBody(String code) {
    return 'بھروسے والی ڈیوائس پر سارگوشی کھولیں، نیا ڈیوائس منظور کریں منتخب کریں اور دیکھیں کہ میچ کوڈ $code ہے۔';
  }

  @override
  String get linkCheckAction => 'منظوری دیکھیں';

  @override
  String get linkApprovedTitle => 'ڈیوائس منظور ہو گیا';

  @override
  String get linkApprovedBody => 'یہ ڈیوائس آپ کے اکاؤنٹ سے منسلک ہو گیا ہے۔';

  @override
  String get linkDeniedTitle => 'درخواست مسترد ہو گئی';

  @override
  String get linkDeniedBody =>
      'بھروسے والی ڈیوائس پر درخواست مسترد کر دی گئی۔ دوبارہ کوشش کریں یا ایک بار کا کوڈ استعمال کریں۔';

  @override
  String get linkExpiredTitle => 'درخواست کی مدت ختم';

  @override
  String get linkExpiredBody =>
      'اس لنک درخواست کی مدت ختم ہو گئی۔ دوبارہ شروع کریں یا ایک بار کا کوڈ استعمال کریں۔';

  @override
  String get linkFailed => 'ڈیوائس لنکنگ شروع نہیں ہو سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get linkUnavailable => 'منظوری چیک نہیں ہو سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get linkCodeFallback => 'ایک بار کا کوڈ استعمال کریں';

  @override
  String get devicesTitle => 'ڈیوائسز';

  @override
  String get devicesApproveAction => 'نیا ڈیوائس منظور کریں';

  @override
  String get devicesEmpty => 'منظوری کا انتظار کرنے والا کوئی ڈیوائس نہیں ہے۔';

  @override
  String get devicesRefresh => 'تازہ کریں';

  @override
  String get devicesApprove => 'منظور کریں';

  @override
  String get devicesDeny => 'مسترد کریں';

  @override
  String get devicesApproved => 'ڈیوائس منظور ہو گیا۔';

  @override
  String get devicesDenied => 'ڈیوائس مسترد ہو گیا۔';

  @override
  String devicesMatchCode(String code) {
    return 'میچ کوڈ: $code';
  }

  @override
  String get devicesLoadError =>
      'ڈیوائس درخواستیں لوڈ نہیں ہو سکیں۔ دوبارہ کوشش کریں۔';

  @override
  String get devicesActionError => 'فیصلہ بھیجا نہیں جا سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get securityDevicesEntry => 'ڈیوائسز';

  @override
  String get devicesLinkedTitle => 'منسلک ڈیوائسز';

  @override
  String get devicesPendingTitle => 'منظوری کا انتظار';

  @override
  String get devicesLinkAction => 'نئی ڈیوائس منسلک کریں';

  @override
  String get devicesCurrentBadge => 'یہ فون';

  @override
  String get devicesHealthCurrent => 'ابھی فعال';

  @override
  String get devicesHealthHealthy => 'درست';

  @override
  String get devicesHealthDormant => '14 دن سے نظر نہیں آئی';

  @override
  String devicesLastActive(Object time) {
    return 'آخری فعالیت: $time';
  }

  @override
  String devicesPlatform(Object platform) {
    return 'پلیٹ فارم: $platform';
  }

  @override
  String devicesAppVersion(Object version) {
    return 'ایپ ورژن: $version';
  }

  @override
  String devicesLocationClass(Object place) {
    return 'مقام کی قسم: $place';
  }

  @override
  String devicesIpClass(Object ipClass) {
    return 'نیٹ ورک کی قسم: $ipClass';
  }

  @override
  String get devicesRenameTitle => 'ڈیوائس کا نام بدلیں';

  @override
  String get devicesRenameHint => 'ڈیوائس کا نام';

  @override
  String get devicesRenameSave => 'نام محفوظ کریں';

  @override
  String get devicesRenamed => 'ڈیوائس کا نام بدل گیا۔';

  @override
  String get devicesRevokeAction => 'اس ڈیوائس کو سائن آؤٹ کریں';

  @override
  String devicesRevokeConfirmTitle(Object name) {
    return '$name کو سائن آؤٹ کریں؟';
  }

  @override
  String get devicesRevokeConfirmBody =>
      'اس ڈیوائس کی رسائی ابھی ختم ہو جائے گی اور واپس آنے کے لیے دوبارہ منظوری ضروری ہے۔';

  @override
  String get devicesRevoked => 'ڈیوائس سائن آؤٹ ہو گئی۔';

  @override
  String get devicesWipeAction => 'ریموٹ وائپ';

  @override
  String devicesWipeConfirmTitle(Object name) {
    return '$name کو وائپ کریں؟';
  }

  @override
  String get devicesWipeConfirmBody =>
      'اس ڈیوائس سے سرگوشی کا ڈیٹا مٹا دیں۔ آپ کے پاس 15 منٹ میں واپس کرنے کا اختیار ہے۔';

  @override
  String get devicesWipeSent => 'ریموٹ وائپ قطار میں ہے۔';

  @override
  String get devicesNotMeAction => 'یہ میں نہیں تھا';

  @override
  String get devicesNotMeNotice =>
      'ڈیوائس سائن آؤٹ ہو گئی اور وائپ قطار میں ہے۔ اپنا سیکیورٹی سینٹر دیکھیں۔';

  @override
  String get devicesSecurityAlwaysOn =>
      'نئی ڈیوائس کی منظوری اور دھوکے کی انتباہیں ہمیشہ فعال رہتی ہیں۔';

  @override
  String get devicesScamTitle => 'اس درخواست کو جانچیں';

  @override
  String get devicesReviewAction => 'جائزہ لیں';

  @override
  String get devicesSignalRecentCode =>
      'اس لنک درخواست سے فوراً پہلے سائن ان کوڈ مانگا گیا تھا۔';

  @override
  String get devicesSignalUnfamiliar =>
      'یہ درخواست آپ کے آخری سائن ان سے مختلف نیٹ ورک سے آئی ہے۔';

  @override
  String get devicesSignalActiveCall => 'یہ درخواست کال کے دوران آئی ہے۔';

  @override
  String get devicesSignalOther => 'اس درخواست میں کوئی غیر معمولی علامت ہے۔';

  @override
  String get devicesLinkTitle => 'نئی ڈیوائس منسلک کریں';

  @override
  String get devicesLinkInstructions =>
      'نئی ڈیوائس پر ریکوری کی یا پاس کی سے سائن ان کریں، پھر اس کا QR کوڈ دکھائیں۔ منظوری کے لیے اسے یہاں اسکین کریں۔';

  @override
  String get devicesLinkScanAction => 'QR کوڈ اسکین کریں';

  @override
  String get devicesLinkScanning => 'درخواست چیک ہو رہی ہے…';

  @override
  String get devicesLinkNotFound =>
      'کوئی مماثل درخواست منتظر نہیں۔ دیکھیں کہ نئی ڈیوائس وہی کوڈ دکھاتی ہے۔';

  @override
  String get devicesLinkInvalid => 'یہ QR کوڈ سرگوشی ڈیوائس لنک نہیں ہے۔';

  @override
  String get devicesLinkPermission =>
      'QR کوڈ اسکین کرنے کے لیے کیمرہ اجازت درکار ہے۔';

  @override
  String get devicesLinkPendingHint => 'یا نیچے سے منتظر درخواست منتخب کریں۔';

  @override
  String get devicesLinkQrHint =>
      'نئی ڈیوائس پر یہ QR کوڈ دکھائیں، پھر قابل اعتماد ڈیوائس پر اسکین کریں۔';

  @override
  String get devicesApprovalSheetTitle => 'نئی ڈیوائس منظور کریں؟';

  @override
  String devicesApprovalPlace(Object place) {
    return 'تقریبی مقام کی قسم: $place';
  }

  @override
  String get devicesBiometricReason => 'نئی ڈیوائس منظور کریں';

  @override
  String get devicesBiometricFallback => 'ڈیوائس پن استعمال کریں';

  @override
  String get devicesBiometricFailed =>
      'بایومیٹرک جانچ پوری نہیں ہوئی۔ درخواست منظور نہیں ہوئی۔';

  @override
  String get devicesDetailTitle => 'ڈیوائس کی تفصیل';

  @override
  String get devicesDetailMissing => 'یہ ڈیوائس اب منسلک فہرست میں نہیں ہے۔';

  @override
  String devicesHealthDotLabel(Object health) {
    return 'ڈیوائس صحت: $health';
  }

  @override
  String get devicesPlatformAndroid => 'اینڈرائیڈ';

  @override
  String get devicesPlatformIos => 'آئی او ایس';

  @override
  String get devicesPlatformDesktop => 'ڈیسک ٹاپ';

  @override
  String get devicesPlatformWeb => 'ویب';

  @override
  String get devicesPlatformOther => 'ڈیوائس';

  @override
  String get linkCountdownTitle => 'ابھی کسی دوسری ڈیوائس نے منظوری نہیں دی';

  @override
  String linkCountdownBody(String remaining) {
    return 'آپ 24 گھنٹے کے انتظار کے بعد لنک مکمل کر سکتے ہیں: $remaining۔ یہ اسکرین کھلی رکھیں یا بعد میں واپس آئیں۔';
  }

  @override
  String get linkRemainingNone => 'ایک منٹ سے کم';

  @override
  String linkRemainingHoursMinutes(String hours, String minutes) {
    return '$hours گھنٹے $minutes منٹ';
  }

  @override
  String get contactsAddTitle => 'دوست شامل کریں';

  @override
  String get contactsAddInstructions =>
      'صارف نام لکھیں، لنک چسپاں کریں یا QR کوڈ اسکین کریں۔ کوئی ایڈریس بک اپ لوڈ نہیں ہوتی۔';

  @override
  String get contactsAddFieldHint => 'صارف نام یا لنک';

  @override
  String get contactsAddLookupAction => 'چیک کریں';

  @override
  String get contactsAddScanAction => 'QR کوڈ اسکین کریں';

  @override
  String get contactsAddPasteAction => 'لنک چسپاں کریں';

  @override
  String get contactsAddShowQrAction => 'میرا QR دکھائیں';

  @override
  String get contactsAddShowQrTitle => 'شامل کرنے کے لیے اسکین کریں';

  @override
  String get contactsAddCloseAction => 'بند کریں';

  @override
  String get contactsAddPreviewTitle => 'یہ رابطہ شامل کریں؟';

  @override
  String get contactsAddConfirmAction => 'رابطہ شامل کریں';

  @override
  String get contactsAddCancelAction => 'منسوخ';

  @override
  String get contactsAddAdded => 'رابطہ شامل ہو گیا۔';

  @override
  String get contactsAddInvalid => 'یہ سرگوشی صارف نام یا لنک نہیں ہے۔';

  @override
  String get contactsAddNotFound => 'اس صارف نام کا کوئی اکاؤنٹ نہیں۔';

  @override
  String get contactsAddExpiredTitle => 'یہ لنک کی میعاد ختم ہو گئی ہے';

  @override
  String get contactsAddExpiredBody =>
      'اپنے دوست سے نیا رابطہ لنک یا QR کوڈ مانگیں۔';

  @override
  String get contactsAddScanPermission =>
      'QR کوڈ اسکین کرنے کے لیے کیمرہ اجازت درکار ہے۔';

  @override
  String get contactsAddLoadError =>
      'یہ رابطہ چیک نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get contactsAddClipboardBanner => 'آپ کے کلپ بورڈ پر رابطہ لنک ہے۔';

  @override
  String get contactsSavedTitle => 'محفوظ روابط';

  @override
  String get contactsSavedEmpty => 'ابھی کوئی محفوظ رابطہ نہیں۔';

  @override
  String get contactsRemoveAction => 'رابطہ ہٹائیں';

  @override
  String get contactsRemoved => 'رابطہ ہٹ گیا۔';

  @override
  String get contactsProfileTitle => 'پروفائل پیش نظارہ';

  @override
  String get contactsProfilePreviewNote =>
      'یہ محفوظ پیش نظارہ شامل کرنے تک صرف نام اور صارف نام دکھاتا ہے۔';

  @override
  String get contactsProfileAddAction => 'رابطہ شامل کریں';

  @override
  String get contactsProfileLoadError =>
      'یہ پروفائل لوڈ نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get contactsProfileNotFound => 'یہ پروفائل دستیاب نہیں۔';

  @override
  String get contactsLinksTitle => 'رابطہ لنک اور QR';

  @override
  String get contactsLinksActive => 'آپ کا لنک فعال ہے۔';

  @override
  String get contactsLinksInactive => 'آپ کا لنک بند ہے۔';

  @override
  String get contactsLinksScheduleLabel => 'تبدیلی کا شیڈول';

  @override
  String get contactsLinksScheduleWeekly => 'ہفتہ وار';

  @override
  String get contactsLinksScheduleMonthly => 'ماہانہ';

  @override
  String get contactsLinksScheduleManual => 'دستی';

  @override
  String get contactsLinksRotateAction => 'لنک ابھی بدلیں';

  @override
  String get contactsLinksRevokeAction => 'ابھی منسوخ کریں';

  @override
  String get contactsLinksRevoked =>
      'لنک منسوخ ہو گیا۔ پرانے QR کوڈ کام نہیں کریں گے۔';

  @override
  String get contactsLinksRotated => 'نیا لنک اور QR بن گیا۔';

  @override
  String contactsLinksExpires(String time) {
    return 'میعاد: $time';
  }

  @override
  String contactsLinksLastRotated(String time) {
    return 'آخری تبدیلی: $time';
  }

  @override
  String get contactsLinksError =>
      'آپ کا لنک اپ ڈیٹ نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get contactsLinksQrHint =>
      'دوست آپ کو شامل کرنے کے لیے یہ QR اسکین کر سکتے ہیں۔';

  @override
  String get contactsLinksInviteTitle => 'دعوتی کارڈ';

  @override
  String get contactsLinksInviteBody =>
      'QR والی تصویر شیئر کریں جو انسٹال کے بعد صحیح چیٹ کھولتی ہے۔';

  @override
  String get contactsLinksShareAction => 'دعوتی کارڈ شیئر کریں';

  @override
  String get contactsLinksShared => 'دعوتی کارڈ شیئر ہو گیا۔';

  @override
  String get contactsLinksShareFailed => 'دعوتی کارڈ شیئر نہیں ہو سکا۔';

  @override
  String get contactsLinksNoUpload =>
      'آپ کا لنک صرف صارف نام اور نام شیئر کرتا ہے۔ کوئی ایڈریس بک اپ لوڈ نہیں ہوتی۔';

  @override
  String get contactsLinksShowInviteAction => 'دعوتی کارڈ دکھائیں';

  @override
  String get devicesWipeEraseTitle => 'اس ڈیوائس پر یہ سب مٹ جائے گا:';

  @override
  String get devicesWipeEraseChats => 'سرگوشی کی تمام چیٹس اور پیغامات';

  @override
  String get devicesWipeEraseKeys => 'پیغام اور ڈیوائس کی چابیاں';

  @override
  String get devicesWipeEraseVault => 'والٹ کی چابیاں اور مقامی ترتیبات';

  @override
  String get devicesWipeBiometricReason => 'ریموٹ وائپ کی تصدیق کریں';

  @override
  String get devicesWipeBiometricFailed =>
      'بایومیٹرک جانچ پاس نہیں ہوئی۔ وائپ قطار میں نہیں لگایا گیا۔';

  @override
  String devicesRevokeWipeAskTitle(String name) {
    return '$name کو سائن آؤٹ کریں؟';
  }

  @override
  String get devicesRevokeWipeAskBody =>
      'کیا آپ اس ڈیوائس سے سرگوشی کا ڈیٹا بھی مٹانا چاہتے ہیں؟';

  @override
  String get devicesRevokeOnlyAction => 'صرف سائن آؤٹ کریں';

  @override
  String get devicesRevokeAndWipeAction => 'سائن آؤٹ اور وائپ کریں';

  @override
  String get stc11Label => 'سائن آؤٹ پر ریموٹ وائپ';

  @override
  String get stc11Help =>
      'سائن آؤٹ کی گئی ڈیوائس کو وائپ کرنے سے پہلے پوچھیں، یا ہمیشہ یا کبھی وائپ نہ کریں۔';

  @override
  String get stc11Ask => 'پوچھیں';

  @override
  String get stc11Always => 'ہمیشہ';

  @override
  String get stc11Never => 'کبھی نہیں';

  @override
  String get alr20Title => 'یہ ڈیوائس آپ کے کہنے پر سائن آؤٹ اور وائپ ہو گئی';

  @override
  String get alr20Body =>
      'ریموٹ وائپ کی درخواست کے بعد اس ڈیوائس سے سرگوشی کا ڈیٹا مٹا دیا گیا۔ آپ کا اکاؤنٹ اور دیگر ڈیوائسز محفوظ ہیں۔';

  @override
  String get alr20SignInAgain => 'دوبارہ سائن ان کریں';

  @override
  String get alr20LearnMore => 'مزید جانیں';

  @override
  String get alr20LearnMoreTitle => 'ریموٹ وائپ کے بارے میں';

  @override
  String get alr20LearnMoreBody =>
      'ریموٹ وائپ منتخب ڈیوائس کی اگلی کنکشن پر اس کی چیٹس، چابیاں اور والٹ کیز مٹا دیتا ہے۔ ڈیوائس سائن آؤٹ ہو جاتی ہے اور اگلی بار کھلنے پر یہ اطلاع دکھائی دیتی ہے۔ اس ڈیوائس پر سرگوشی دوبارہ استعمال کرنے کے لیے سائن ان کریں۔';

  @override
  String get accountSwitcherTitle => 'اکاؤنٹس';

  @override
  String get accountSwitcherHint =>
      'اکاؤنٹس بدلنے کے لیے اوتار کو دیر تک دبائیں';

  @override
  String get accountSwitcherEmpty => 'اس ڈیوائس پر کوئی اکاؤنٹ نہیں';

  @override
  String get accountSwitcherAdd => 'دوسرا اکاؤنٹ شامل کریں';

  @override
  String get accountSwitcherCurrent => 'موجودہ اکاؤنٹ';

  @override
  String get accountSwitcherLocked => 'لاک آن';

  @override
  String get accountSwitcherLoadError => 'اکاؤنٹس لوڈ نہیں ہو سکے۔';

  @override
  String accountSwitcherSelected(String name) {
    return '$name، موجودہ اکاؤنٹ';
  }

  @override
  String get contactsNotesAction => 'نک نیم اور نوٹ میں تبدیلی';

  @override
  String get contactsNotesSheetTitle => 'نک نیم اور نجی نوٹ';

  @override
  String get contactsNotesDescription =>
      'صرف آپ کی ڈیوائسز پر محفوظ۔ سنک آپ کی ریکوری کٹ کی چابی استعمال کرتا ہے۔';

  @override
  String get contactsNicknameLabel => 'نک نیم';

  @override
  String get contactsNicknameHint => 'آپ کی رابطہ فہرست میں دکھایا جائے';

  @override
  String get contactsPrivateNoteLabel => 'نجی نوٹ';

  @override
  String get contactsPrivateNoteHint => 'صرف آپ یہ دیکھ سکتے ہیں';

  @override
  String get contactsNotesSave => 'نوٹ محفوظ کریں';

  @override
  String get contactsNotesSaved => 'رابطے کے نوٹ محفوظ ہو گئے۔';

  @override
  String get contactsNotesFieldLabel => 'رابطے کا نک نیم اور نجی نوٹ';

  @override
  String get contactsSearchHint => 'محفوظ رابطے تلاش کریں';

  @override
  String get contactsSearchEmpty => 'کوئی محفوظ رابطہ نہیں ملا۔';

  @override
  String get contactsNotesSyncAction => 'نوٹ سنک کریں';

  @override
  String get contactsNotesSynced => 'مرموز رابطہ نوٹ سنک ہو گئے۔';

  @override
  String get contactsNotesSyncNoKey =>
      'اپنی ڈیوائسز کے درمیان نوٹ سنک کرنے کے لیے پہلے ریکوری کٹ بنائیں۔';

  @override
  String get contactsNotesSyncError =>
      'نوٹ ابھی سنک نہیں ہو سکے۔ دوبارہ کوشش کریں۔';

  @override
  String get contactsNotesSaveError =>
      'نوٹ محفوظ نہیں ہو سکے۔ دوبارہ کوشش کریں۔';

  @override
  String get notificationChannelDescription =>
      'اس اکاؤنٹ کے لیے سرگوشی اطلاعات';

  @override
  String contactsPublicName(String name) {
    return 'عوامی نام: $name';
  }

  @override
  String get commonClose => 'بند کریں';

  @override
  String get alr01Title => 'ایک نئی ڈیوائس منسلک ہوئی';

  @override
  String get alr01Body =>
      'نئی ڈیوائس ابھی دیکھیں۔ اگر یہ آپ نہیں تھے تو اسے بند کر دیں۔';

  @override
  String get alr03Title => 'سائن ان کوڈ طلب کیا گیا';

  @override
  String get alr03Body => 'بتائیں کہ یہ کوڈ آپ نے مانگا تھا۔';

  @override
  String get alr04Title => 'والٹ یا ایپ پن تین بار غلط';

  @override
  String get alr04Body => 'بعد میں کوشش کریں یا پن دوبارہ بنائیں۔';

  @override
  String get alr07Title => 'رجسٹریشن لاک یا ریکوری کٹ تبدیل ہوئی';

  @override
  String get alr07Body =>
      'تبدیلی ابھی دیکھیں۔ اگر یہ آپ نہیں تھے تو اسے بند کر دیں۔';

  @override
  String get alr12Title => 'دعوت یا کال لنک ختم ہونے والا ہے';

  @override
  String get alr12Body => 'نیا لنک بنائیں تاکہ آپ کا رابطہ شامل ہو سکے۔';

  @override
  String get alrActionReviewDevice => 'ڈیوائس دیکھیں';

  @override
  String get alrActionThisWasntMe => 'یہ میں نہیں تھا';

  @override
  String get alrActionThisWasMe => 'یہ میں تھا';

  @override
  String get alrActionTryLater => 'بعد میں کوشش کریں';

  @override
  String get alrActionReset => 'دوبارہ بنائیں';

  @override
  String get alrActionReview => 'دیکھیں';

  @override
  String get alrActionMakeNewLink => 'نیا لنک بنائیں';

  @override
  String get alrThisWasMeDone => 'متوقع طور پر نشان زد ہو گیا۔';

  @override
  String get alrThisWasntMeDone =>
      'اپنی ڈیوائسز دیکھیں اور نامعلوم ڈیوائس بند کریں۔';

  @override
  String get alrActionClosed => 'الرٹ بند ہو گیا۔';

  @override
  String get welcomeTitle => 'آپ کے لیے نجی چیٹس';

  @override
  String get welcomeBody => 'سرگوشی آپ کی چیٹس، کالز اور والٹ کو نجی رکھتی ہے۔';

  @override
  String get welcomePage2Title => 'چابیاں صرف آپ کی ڈیوائسز میں';

  @override
  String get welcomePage2Body =>
      'آپ کے پیغام آپ کی ڈیوائس پر محفوظ ہوتے ہیں۔ آپ طے کرتے ہیں کہ پروفائل کون دیکھے۔';

  @override
  String get welcomePage3Title => 'فون گم ہونے پر بھی محفوظ';

  @override
  String get welcomePage3Body =>
      'دوسری ڈیوائس سے گمشدہ فون سائن آؤٹ یا مٹا دیں۔';

  @override
  String get welcomeNext => 'آگے';

  @override
  String get welcomeBack => 'پیچھے';

  @override
  String get welcomeSkip => 'چھوڑیں';

  @override
  String get welcomeCreateAccount => 'اکاؤنٹ بنائیں';

  @override
  String get welcomeSignIn => 'سائن ان';

  @override
  String get setupTitle => 'محفوظ سیٹ اپ';

  @override
  String get setupSubtitle => 'تین مختصر مراحل آپ کا اکاؤنٹ محفوظ کرتے ہیں۔';

  @override
  String get setupStepLockTitle => 'ایپ لاک';

  @override
  String get setupStepLockBody =>
      'پن یا بائیو میٹرک لگائیں تاکہ صرف آپ سرگوشی کھولیں۔';

  @override
  String get setupStepRecoveryTitle => 'ریکوری کٹ';

  @override
  String get setupStepRecoveryBody =>
      '۲۴ الفاظ کی چابی محفوظ کریں تاکہ نئی ڈیوائس پر سائن ان کر سکیں۔';

  @override
  String get setupStepVaultTitle => 'والٹ';

  @override
  String get setupStepVaultBody =>
      'اختیاری۔ اہم چیٹس اضافی لاک والی جگہ میں رکھیں۔';

  @override
  String get setupOpenLock => 'ایپ لاک لگائیں';

  @override
  String get setupOpenRecovery => 'ریکوری کٹ دکھائیں';

  @override
  String get setupOpenVault => 'والٹ کھولیں';

  @override
  String get setupSkip => 'ابھی چھوڑیں';

  @override
  String get setupDone => 'سیٹ اپ مکمل کریں';

  @override
  String get setupReminder =>
      'محفوظ سیٹ اپ بعد میں سیکیورٹی سینٹر سے مکمل کر سکتے ہیں۔';

  @override
  String get inactiveTitle => 'غیر فعال اکاؤنٹ';

  @override
  String get inactiveBody =>
      '۶، ۱۲ یا ۲۴ ماہ بغیر استعمال کے بعد اکاؤنٹ حذف کریں۔ یاد دہانی ۳۰، ۷ اور ۱ دن پہلے ملتی ہے۔';

  @override
  String get inactiveOff => 'بند';

  @override
  String inactiveMonths(int months) {
    return '$months ماہ';
  }

  @override
  String get inactiveSave => 'ٹائمر محفوظ کریں';

  @override
  String get inactiveSaved => 'غیر فعال اکاؤنٹ ٹائمر محفوظ ہو گیا۔';

  @override
  String get inactiveStillHere => 'میں ابھی یہیں ہوں';

  @override
  String get inactiveCheckedIn =>
      'ٹائمر دوبارہ شروع۔ ہمیں معلوم ہے آپ یہیں ہیں۔';

  @override
  String inactiveDaysLeft(int days) {
    return 'حذف ہونے میں $days دن باقی';
  }

  @override
  String get inactiveReminder30 => 'یاد دہانی: حذف ہونے سے ۳۰ دن پہلے';

  @override
  String get inactiveReminder7 => 'یاد دہانی: حذف ہونے سے ۷ دن پہلے';

  @override
  String get inactiveReminder1 => 'یاد دہانی: حذف ہونے سے ۱ دن پہلے';

  @override
  String get inactiveError => 'غیر فعال اکاؤنٹ ٹائمر لوڈ نہیں ہو سکا۔';

  @override
  String get inactiveOffline =>
      'آپ آف لائن ہیں۔ ٹائمر بدلنے کے لیے کنیکٹ کریں۔';

  @override
  String get inactivePermissionDenied => 'یہ ڈیوائس ٹائمر نہیں بدل سکتی۔';

  @override
  String get inactiveLoading => 'غیر فعال اکاؤنٹ ٹائمر لوڈ ہو رہا ہے';

  @override
  String get inactiveEmpty => 'ٹائمر بند ہے۔';

  @override
  String get dataRequestTitle => 'میرا ڈیٹا طلب کریں';

  @override
  String get dataRequestBody =>
      'ہمارے سرورز پر آپ کا ڈیٹا ایک مرموز فائل میں حاصل کریں۔';

  @override
  String get dataRequestProgress => 'آپ کی مرموز کاپی بن رہی ہے';

  @override
  String get dataRequestNeedPhrase =>
      'پہلے ریکوری کٹ بنائیں۔ کاپی آپ کی ریکوری چابی سے مرموز ہوتی ہے۔';

  @override
  String get dataRequestPhraseLabel => 'ریکوری کٹ کا جملہ';

  @override
  String get dataRequestPhraseHint => 'اپنے ۲۴ الفاظ لکھیں';

  @override
  String get dataRequestAction => 'میرا ڈیٹا طلب کریں';

  @override
  String get dataRequestDoneTitle => 'آپ کی کاپی تیار ہے';

  @override
  String dataRequestSummaryDevices(int count) {
    return 'ڈیوائسز: $count';
  }

  @override
  String dataRequestSummaryBackups(int count) {
    return 'بیک اپ فائلیں: $count';
  }

  @override
  String dataRequestSummaryReports(int count) {
    return 'آپ کی بھیجی رپورٹیں: $count';
  }

  @override
  String get dataRequestFileNotice =>
      'اس ایپ میں مرموز فائل کے طور پر محفوظ۔ صرف آپ کی ریکوری چابی کھولتی ہے۔';

  @override
  String get dataRequestError => 'آپ کی کاپی نہیں بن سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get dataRequestOffline =>
      'آپ آف لائن ہیں۔ کنیکٹ کر کے دوبارہ کوشش کریں۔';

  @override
  String get dataRequestPermissionDenied =>
      'کاپی محفوظ کرنے کے لیے اسٹوریج اجازت چاہیے۔';

  @override
  String get dataRequestLoading => 'ڈیٹا کی درخواست لوڈ ہو رہی ہے';

  @override
  String get dataRequestEmpty => 'ابھی کوئی سرور ڈیٹا تیار نہیں۔';

  @override
  String get deleteTitle => 'اکاؤنٹ حذف کریں';

  @override
  String get deleteBody => 'حذف کرنے سے پہلے دیکھیں کہ کیا ختم ہوگا۔';

  @override
  String get deleteDisappearsServer => 'ہمارے سرورز پر اکاؤنٹ ڈیٹا';

  @override
  String get deleteDisappearsBackups => 'ہمارے سرورز پر مرموز بیک اپ فائلیں';

  @override
  String get deleteDisappearsVault => 'والٹ چابیاں اور والٹ اشیاء';

  @override
  String get deleteExportFirst => 'پہلے کاپی لیں';

  @override
  String get deleteConfirmTitle => 'یہ اکاؤنٹ حذف کریں؟';

  @override
  String get deleteConfirmBody =>
      '۷ دن کی واپسی کا وقت ملتا ہے۔ ۷ دن بعد حذف حتمی ہے۔';

  @override
  String get deleteConfirmAction => 'اکاؤنٹ حذف کریں';

  @override
  String get deleteScheduled => 'حذف مقرر ہو گیا۔ واپس لینے کے لیے ۷ دن ہیں۔';

  @override
  String get deleteUndoAction => 'حذف واپس لیں';

  @override
  String get deleteUndone => 'حذف منسوخ۔ آپ کا اکاؤنٹ رہتا ہے۔';

  @override
  String get deleteError => 'حذف کی حالت نہیں بدلی۔ دوبارہ کوشش کریں۔';

  @override
  String get deleteOffline => 'آپ آف لائن ہیں۔ کنیکٹ کر کے دوبارہ کوشش کریں۔';

  @override
  String get deletePermissionDenied => 'یہ ڈیوائس اکاؤنٹ حذف نہیں کر سکتی۔';

  @override
  String get deleteLoading => 'حذف کی حالت لوڈ ہو رہی ہے';

  @override
  String get deleteEmpty => 'کوئی حذف مقرر نہیں۔';

  @override
  String get deletePending =>
      'حذف زیر التوا۔ ۷ دن کا وقت ختم ہونے سے پہلے واپس لیں۔';

  @override
  String get profileRequestData => 'میرا ڈیٹا طلب کریں';

  @override
  String get profileDeleteAccount => 'اکاؤنٹ حذف کریں';

  @override
  String get securityInactiveEntry => 'غیر فعال اکاؤنٹ';

  @override
  String get ste04Label => 'بھیجنے سے واپسی';

  @override
  String get stg07Label => 'بھیجنے کے انتظار کی فہرست';

  @override
  String get stg07Action => 'دیکھیں';

  @override
  String get reactionPickerTitle => 'ایک ردعمل منتخب کریں';

  @override
  String get reactionClose => 'بند کریں';

  @override
  String get reactionQuickFavourites => 'فوری ردعمل';

  @override
  String get reactionRecents => 'حالیہ';

  @override
  String get reactionSearchHint => 'مطلب سے تلاش کریں';

  @override
  String get reactionSearchEmpty => 'اس مطلب سے کوئی ردعمل نہیں ملا۔';

  @override
  String get reactionError => 'ردعمل لوڈ نہیں ہوئے۔ دوبارہ کوشش کریں۔';

  @override
  String get reactionRetry => 'دوبارہ کوشش';

  @override
  String get queueTitle => 'بھیجنے کے انتظار کی فہرست';

  @override
  String get queueError => 'فہرست لوڈ نہیں ہوئی۔ دوبارہ کوشش کریں۔';

  @override
  String get queueRetry => 'دوبارہ کوشش';

  @override
  String get queuePermissionDenied =>
      'انتظار والے پیغامات بھیجنے کے لیے دوبارہ سائن ان کریں۔';

  @override
  String get queueOffline =>
      'آپ آف لائن ہیں۔ پیغامات فہرست میں انتظار کرتے ہیں اور خود دوبارہ کوشش کرتے ہیں۔';

  @override
  String get queueEmptyTitle => 'کوئی پیغام منتظر نہیں';

  @override
  String get queueEmptyBody =>
      'آف لائن بھیجے گئے پیغامات یہاں نظر آتے ہیں جب تک پہنچ نہ جائیں۔';

  @override
  String queueWaitingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count پیغامات منتظر ہیں',
      one: 'ایک پیغام منتظر ہے',
    );
    return '$_temp0';
  }

  @override
  String queueStatusRetrying(int seconds) {
    return '$seconds سیکنڈ میں دوبارہ کوشش';
  }

  @override
  String get queueStatusWaiting => 'بھیجنے کا انتظار';

  @override
  String get queueStatusNotSent => 'نہیں بھیجا گیا';

  @override
  String get queueWaitingForWifi => 'وائی فائی کا انتظار';

  @override
  String get queueWifiOnlyHint => 'بڑی چیزیں وائی فائی کا انتظار کرتی ہیں۔';

  @override
  String get queueSendLaterWifi => 'وائی فائی پر بعد میں بھیجیں';

  @override
  String get queueMoveUp => 'اوپر لے جائیں';

  @override
  String get queueMoveDown => 'نیچے لے جائیں';

  @override
  String get queueSendNow => 'ابھی بھیجیں';

  @override
  String get queueCancel => 'منسوخ کریں';

  @override
  String get queueKindEdit => 'تبدیلی';

  @override
  String get queueKindDelete => 'حذف';

  @override
  String get queueKindReaction => 'ردعمل';

  @override
  String get chatPermissionDenied =>
      'یہ ڈیوائس پیغام نہیں بھیج سکتی۔ دوبارہ سائن ان کریں۔';

  @override
  String get chatError => 'پیغامات لوڈ نہیں ہوئے۔ دوبارہ کوشش کریں۔';

  @override
  String get chatRetry => 'دوبارہ کوشش';

  @override
  String get chatSettingsAction => 'چیٹ کی ترتیبات';

  @override
  String get chatSettingsTitle => 'چیٹ کی ترتیبات';

  @override
  String get chatMenuClose => 'بند کریں';

  @override
  String get chatMenuTitle => 'پیغام کے اقدامات';

  @override
  String get chatMenuReply => 'جواب دیں';

  @override
  String get chatMenuEdit => 'تبدیلی کریں';

  @override
  String get chatMenuReact => 'ردعمل دیں';

  @override
  String get chatMenuDelete => 'سب کے لیے حذف کریں';

  @override
  String get chatMentionLabel => 'ذکر کی تجاویز';

  @override
  String get chatOffline => 'آپ آف لائن ہیں۔ پیغامات خود دوبارہ کوشش کریں گے۔';

  @override
  String get chatEmptyTitle => 'سلام کہیں';

  @override
  String get chatEmptyBody => 'اس چیٹ میں پہلا پیغام بھیجیں۔';

  @override
  String get chatInputHint => 'پیغام لکھیں';

  @override
  String get chatSendLabel => 'بھیجیں';

  @override
  String get chatUndoLabel => 'بھیجنے سے واپس';

  @override
  String get chatEditLabel => 'پیغام میں تبدیلی';

  @override
  String get chatReplyLabel => 'جواب';

  @override
  String get chatCancelLabel => 'منسوخ کریں';

  @override
  String get chatMessageEdited => 'تبدیل شدہ';

  @override
  String get chatMessageDeleted => 'یہ پیغام حذف ہو گیا';

  @override
  String get chatHideTombstone => 'چھپائیں';

  @override
  String get chatStatusUndo => 'واپسی ممکن ہے';

  @override
  String get chatStatusPending => 'بھیجنے کا انتظار';

  @override
  String get chatStatusSent => 'بھیج دیا';

  @override
  String get chatStatusDelivered => 'پہنچ گیا';

  @override
  String get chatStatusRead => 'پڑھ لیا';

  @override
  String get chatStatusFailed => 'نہیں بھیجا گیا';

  @override
  String get chatStatusCancelled => 'نہیں بھیجا گیا';

  @override
  String get chatsTitle => 'چیٹس';

  @override
  String get chatsError => 'چیٹس لوڈ نہیں ہوئیں۔ دوبارہ کوشش کریں۔';

  @override
  String get chatsRetry => 'دوبارہ کوشش';

  @override
  String get chatsOffline =>
      'آپ آف لائن ہیں۔ چیٹس وہی دکھاتی ہیں جو اس ڈیوائس پر محفوظ ہے۔';

  @override
  String get chatsPermissionDenied =>
      'اپنی چیٹس دیکھنے کے لیے دوبارہ سائن ان کریں۔';

  @override
  String get chatsEmptyTitle => 'ابھی کوئی چیٹ نہیں';

  @override
  String get chatsEmptyBody =>
      'کسی رابطے سے چیٹ شروع کریں تاکہ وہ یہاں نظر آئے۔';

  @override
  String get chatsAll => 'سب';

  @override
  String get chatsUnreadOnly => 'صرف نہ پڑھی ہوئی';

  @override
  String get chatsUnreadEmptyTitle => 'کوئی نہ پڑھی ہوئی چیٹ نہیں';

  @override
  String get chatsUnreadEmptyBody => 'آپ نے سب پڑھ لیا ہے۔';

  @override
  String get chatsArchivedTitle => 'محفوظ شدہ چیٹس';

  @override
  String get chatsArchivedEmptyTitle => 'کوئی محفوظ شدہ چیٹ نہیں';

  @override
  String get chatsArchivedEmptyBody =>
      'آپ کی محفوظ کی گئی چیٹس یہاں نظر آتی ہیں۔';

  @override
  String get chatsFoldersTitle => 'فولڈرز';

  @override
  String get chatsFoldersAction => 'فولڈرز';

  @override
  String get chatsArchivedAction => 'محفوظ شدہ چیٹس';

  @override
  String get chatListOptions => 'چیٹ فہرست کے اختیارات';

  @override
  String get densityLabel => 'چیٹ فہرست کی کثافت';

  @override
  String get densityCompact => 'مختصر';

  @override
  String get densityComfortable => 'آرام دہ';

  @override
  String get densityCards => 'کارڈز';

  @override
  String get densityLivePreview => 'زندہ نمونہ';

  @override
  String get ste30Label => 'چیٹ فہرست کی کثافت';

  @override
  String get ste12Label => 'محفوظ شدہ چیٹس';

  @override
  String get ste13Label => 'چیٹ فولڈرز';

  @override
  String get stf03Label => 'خاموش کریں';

  @override
  String get archiveStay => 'محفوظ رہیں';

  @override
  String get archiveUnarchiveOnMessage => 'نئے پیغام پر بحال کریں';

  @override
  String get chatMuteOff => 'بند';

  @override
  String get chatMuteOneHour => '1 گھنٹہ';

  @override
  String get chatMuteEightHours => '8 گھنٹے';

  @override
  String get chatMuteOneWeek => '1 ہفتہ';

  @override
  String get chatMuteAlways => 'ہمیشہ';

  @override
  String get chatMuteUntilRead => 'جب تک میں پڑھوں';

  @override
  String get chatMuteTitle => 'اطلاعات خاموش کریں';

  @override
  String get chatPin => 'پن کریں';

  @override
  String get chatUnpin => 'پن ہٹائیں';

  @override
  String get chatArchive => 'محفوظ کریں';

  @override
  String get chatUnarchive => 'بحال کریں';

  @override
  String get chatMarkUnread => 'نہ پڑھی ہوئی نشان زد کریں';

  @override
  String get chatMarkRead => 'پڑھی ہوئی نشان زد کریں';

  @override
  String get chatMoveToFolder => 'فولڈر میں منتقل کریں';

  @override
  String get chatLabelColor => 'لیبل کا رنگ';

  @override
  String get chatActionsTitle => 'چیٹ کے اقدامات';

  @override
  String get chatPinnedLabel => 'پن شدہ';

  @override
  String get pinLimitReached => 'آپ 5 چیٹس تک پن کر سکتے ہیں۔';

  @override
  String get folderNameLabel => 'فولڈر کا نام';

  @override
  String get folderNameHint => 'فولڈر کا نام';

  @override
  String get folderIconLabel => 'آئیکن';

  @override
  String get folderColorLabel => 'رنگ';

  @override
  String get folderRuleLabel => 'اصول';

  @override
  String get folderRuleManual => 'دستی';

  @override
  String get folderRuleUnread => 'نہ پڑھی ہوئی';

  @override
  String get folderRuleMuted => 'خاموش';

  @override
  String get folderRulePinned => 'پن شدہ';

  @override
  String get folderCreate => 'نیا فولڈر';

  @override
  String get folderEdit => 'فولڈر میں تبدیلی';

  @override
  String get folderSave => 'محفوظ کریں';

  @override
  String get folderCancel => 'منسوخ کریں';

  @override
  String get folderDelete => 'حذف کریں';

  @override
  String get folderDeleteTitle => 'فولڈر حذف کریں؟';

  @override
  String get folderDeleteBody => 'اس فولڈر کی چیٹس آپ کی فہرست میں رہتی ہیں۔';

  @override
  String get foldersEmptyTitle => 'ابھی کوئی فولڈر نہیں';

  @override
  String get foldersEmptyBody =>
      'موضوع یا اصول کے مطابق چیٹس گروپ کرنے کے لیے فولڈر بنائیں۔';

  @override
  String get foldersError => 'فولڈرز لوڈ نہیں ہوئے۔ دوبارہ کوشش کریں۔';

  @override
  String foldersUnreadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نہ پڑھی',
      one: 'ایک نہ پڑھی',
    );
    return '$_temp0';
  }

  @override
  String get folderMoveUp => 'اوپر لے جائیں';

  @override
  String get folderMoveDown => 'نیچے لے جائیں';

  @override
  String get swipeSettingsTitle => 'سوائپ کے اقدامات';

  @override
  String get swipeRightLabel => 'دائیں سوائپ';

  @override
  String get swipeLeftLabel => 'بائیں سوائپ';

  @override
  String get swipeArchive => 'محفوظ کریں';

  @override
  String get swipePin => 'پن کریں';

  @override
  String get swipeMute => 'خاموش کریں';

  @override
  String get swipeMarkUnread => 'نہ پڑھی ہوئی نشان زد کریں';

  @override
  String get swipeNone => 'کچھ نہیں';

  @override
  String get swipePreviewTitle => 'سوائپ کے اقدامات';

  @override
  String swipePreviewBody(String right, String left) {
    return 'دائیں سوائپ: $right۔ بائیں سوائپ: $left۔ آپ اسے بعد میں بدل سکتے ہیں۔';
  }

  @override
  String get swipePreviewOk => 'سمجھ گیا';

  @override
  String get labelColorNone => 'بغیر رنگ';

  @override
  String get labelColorAccent => 'تاکید';

  @override
  String get labelColorInfo => 'آسمانی';

  @override
  String get labelColorSuccess => 'سبز';

  @override
  String get labelColorWarning => 'عنبری';

  @override
  String get labelColorDanger => 'سرخ';

  @override
  String get labelColorVault => 'والٹ';

  @override
  String get stb06Label => 'پڑھنے کی اطلاع';

  @override
  String get stb07Label => 'ٹائپنگ کا اشارہ';

  @override
  String get stb08Label => 'لنک کا پیش منظر';

  @override
  String get stb25Label => 'سرگرمی کے اشارے';

  @override
  String get stb25Typing => 'ٹائپنگ';

  @override
  String get stb25Recording => 'وائس نوٹ ریکارڈ کرنا';

  @override
  String get stb25Media => 'میڈیا چننا';

  @override
  String get ste42Label => 'ان کا مقامی وقت دکھائیں';

  @override
  String get ste06Label => 'رچ ٹیکسٹ';

  @override
  String get chatContactCard => 'رابطہ کارڈ';

  @override
  String get chatDraftBadge => 'مسودہ';

  @override
  String chatDraftPreview(String text) {
    return 'مسودہ: $text';
  }

  @override
  String get chatDraftDiscard => 'مسودہ حذف کریں';

  @override
  String get chatDeliveryTimelineTitle => 'ترسیل کی تفصیل';

  @override
  String get chatReceiptSent => 'بھیجا گیا';

  @override
  String get chatReceiptDelivered => 'پہنچ گیا';

  @override
  String get chatReceiptRead => 'پڑھا گیا';

  @override
  String get chatReceiptNotShown => 'آپ کی ترتیب سے چھپا ہے';

  @override
  String get chatSendDeliveredLabel => 'ترسیل کی اطلاع';

  @override
  String get chatSendReadLabel => 'پڑھنے کی اطلاع';

  @override
  String get chatReceiptsResetDefault => 'رابطے کی طے شدہ ترتیب استعمال کریں';

  @override
  String get chatReceiptsSaveContact => 'رابطے کی طے شدہ ترتیب بنائیں';

  @override
  String get chatTheirTimeLabel => 'ان کا مقامی وقت';

  @override
  String get chatTheirTimeQuiet => 'ابھی پرسکون اوقات ہیں';

  @override
  String get chatShareLocalTime => 'میرا مقامی وقت شیئر کریں';

  @override
  String get chatForwardBlockLabel => 'آگے بھیجنا بند کریں';

  @override
  String chatTypingOne(String name) {
    return '$name ٹائپ کر رہے ہیں';
  }

  @override
  String chatTypingTwo(String first, String second) {
    return '$first اور $second ٹائپ کر رہے ہیں';
  }

  @override
  String chatTypingMany(String first, String second, int count) {
    return '$first، $second اور $count دیگر ٹائپ کر رہے ہیں';
  }

  @override
  String chatRecordingOne(String name) {
    return '$name وائس نوٹ ریکارڈ کر رہے ہیں';
  }

  @override
  String chatRecordingTwo(String first, String second) {
    return '$first اور $second وائس نوٹ ریکارڈ کر رہے ہیں';
  }

  @override
  String chatRecordingMany(String first, String second, int count) {
    return '$first، $second اور $count دیگر وائس نوٹ ریکارڈ کر رہے ہیں';
  }

  @override
  String chatChoosingOne(String name) {
    return '$name تصویر یا ویڈیو چن رہے ہیں';
  }

  @override
  String chatChoosingTwo(String first, String second) {
    return '$first اور $second تصویر یا ویڈیو چن رہے ہیں';
  }

  @override
  String chatChoosingMany(String first, String second, int count) {
    return '$first، $second اور $count دیگر تصویر یا ویڈیو چن رہے ہیں';
  }

  @override
  String get chatLinkPreviewUnsafe =>
      'یہ لنک غیر محفوظ لگتا ہے۔ پتہ دیکھنے کے لیے ٹیپ کریں۔';

  @override
  String get chatLinkPreviewLoading => 'لنک کا پیش منظر لوڈ ہو رہا ہے';

  @override
  String get chatLinkPreviewShow => 'لنک دکھائیں';

  @override
  String get chatMenuForward => 'آگے بھیجیں';

  @override
  String get chatMenuQuote => 'حصہ نقل کریں';

  @override
  String get chatMenuCopy => 'متن کاپی کریں';

  @override
  String get chatMenuShareContact => 'رابطہ شیئر کریں';

  @override
  String get chatMenuSilent => 'خاموشی سے بھیجیں';

  @override
  String get chatCopied => 'کاپی ہو گیا';

  @override
  String get chatSearchAction => 'چیٹ میں تلاش کریں';

  @override
  String get chatSearchTitle => 'چیٹ میں تلاش';

  @override
  String get chatForwardedLabel => 'آگے بھیجا گیا';

  @override
  String get chatQuoteLabel => 'نقل شدہ';

  @override
  String get chatQuoteSelectionTitle => 'نقل کرنے کے لیے متن چنیں';

  @override
  String get chatQuoteSelectionHint =>
      'حصہ چننے کے لیے دبا کر رکھیں اور ہینڈل کھینچیں۔';

  @override
  String get chatQuoteAction => 'نقل کریں';

  @override
  String get chatQuoteCancel => 'منسوخ';

  @override
  String get chatQuoteLinkLabel => 'اصل پیغام';

  @override
  String get richTextLabel => 'رچ ٹیکسٹ';

  @override
  String get richBold => 'موٹا';

  @override
  String get richItalic => 'ترچھا';

  @override
  String get richMonospace => 'یکساں چوڑائی';

  @override
  String get richStrikethrough => 'قلم زد';

  @override
  String get richQuote => 'اقتباس';

  @override
  String get richSpoiler => 'چھپا متن';

  @override
  String get richSpoilerReveal => 'چھپا متن دیکھنے کے لیے ٹیپ کریں';

  @override
  String get richSpoilerHide => 'چھپا متن چھپانے کے لیے ٹیپ کریں';

  @override
  String get silentSendTitle => 'خاموش ترسیل';

  @override
  String get silentSendLabel => 'اطلاع کے بغیر بھیجیں';

  @override
  String get silentSendRemember => 'اس چیٹ کے لیے یاد رکھیں';

  @override
  String get silentSendBadge => 'خاموش';

  @override
  String get forwardPickerTitle => 'یہاں بھیجیں';

  @override
  String get forwardPickerSearch => 'چیٹس تلاش کریں';

  @override
  String get forwardPreviewTitle => 'انہیں کیا نظر آئے گا';

  @override
  String get forwardNoTargets => 'کم از کم ایک چیٹ چنیں۔';

  @override
  String forwardBlockedTarget(String names) {
    return 'کچھ چیٹس آگے بھیجنا روکتی ہیں: $names';
  }

  @override
  String forwardTooMany(int count) {
    return 'آپ زیادہ سے زیادہ $count چیٹس میں آگے بھیج سکتے ہیں۔';
  }

  @override
  String get forwardSend => 'آگے بھیجیں';

  @override
  String get forwardEmptyTitle => 'ابھی کوئی چیٹ نہیں';

  @override
  String get forwardEmptyBody => 'پیغام آگے بھیجنے کے لیے چیٹ شروع کریں۔';

  @override
  String get forwardError => 'چیٹس لوڈ نہیں ہوئیں۔';

  @override
  String get forwardBlockedChat => 'آگے بھیجنا بند ہے';

  @override
  String forwardRecipientCount(int count) {
    return '$count منتخب';
  }

  @override
  String get forwardPreviewLabel => 'آگے بھیجا پیغام';

  @override
  String get contactShareTitle => 'رابطہ شیئر کریں';

  @override
  String get contactShareEmpty => 'ابھی کوئی محفوظ رابطہ نہیں۔';

  @override
  String get contactShareFields => 'دکھانے کے خانے';

  @override
  String get contactShareName => 'ظاہری نام';

  @override
  String get contactShareUsername => 'صارف نام';

  @override
  String get contactShareBio => 'تعارف';

  @override
  String get contactShareSend => 'کارڈ بھیجیں';

  @override
  String get contactCardScan => 'پروفائل کھولنے کے لیے اسکین کریں';

  @override
  String get searchGlobalTitle => 'پیغامات تلاش کریں';

  @override
  String get searchHint => 'پیغامات تلاش کریں';

  @override
  String get searchRecentTitle => 'حالیہ تلاش';

  @override
  String get searchRecentClear => 'صاف کریں';

  @override
  String get searchEmptyTitle => 'کوئی پیغام نہیں ملا';

  @override
  String get searchEmptyBody => 'چھوٹا لفظ یا دوسری ہجے آزمائیں۔';

  @override
  String get searchStartTitle => 'تلاش کے لیے لکھیں';

  @override
  String get searchStartBody => 'پہلے حرف سے نتائج دکھتے ہیں۔';

  @override
  String get searchError => 'تلاش ناکام ہوئی۔ دوبارہ کوشش کریں۔';

  @override
  String get searchOffline =>
      'آپ آف لائن ہیں۔ مقامی تلاش کے لیے ڈیٹا بیس درکار ہے۔';

  @override
  String get searchPermissionDenied => 'تلاش مقفل ہے۔ تلاش کے لیے ایپ کھولیں۔';

  @override
  String get searchRetry => 'دوبارہ کوشش کریں';

  @override
  String searchResultCount(int count) {
    return '$count نتائج';
  }

  @override
  String get searchLoading => 'تلاش جاری ہے';

  @override
  String get searchOpenChat => 'چیٹ کھولیں';

  @override
  String get chatScheduleAction => 'پیغام شیڈول کریں';

  @override
  String get scheduleSheetTitle => 'پیغام شیڈول کریں';

  @override
  String get schedulePresetTonight => 'آج رات، 8:00 بجے';

  @override
  String get schedulePresetTomorrowMorning => 'کل صبح، 8:00 بجے';

  @override
  String get schedulePresetAfterFajr => 'فجر کے بعد، 5:00 بجے';

  @override
  String get schedulePresetCustom => 'تاریخ اور وقت چنیں';

  @override
  String scheduleAtLabel(String dateTime) {
    return '$dateTime کو بھیجا جائے گا';
  }

  @override
  String get scheduleCapsuleToggle => 'ٹائم کیپسول';

  @override
  String get scheduleCapsuleHint =>
      'ابھی پہنچے گا اور آپ کی چنی ہوئی تاریخ کو کھلے گا۔';

  @override
  String scheduleCapsuleCover(String date) {
    return 'ٹائم کیپسول۔ $date کو کھلے گا';
  }

  @override
  String get scheduleConfirm => 'شیڈول کریں';

  @override
  String get scheduleMessageHint => 'شیڈول کرنے کے لیے پیغام لکھیں';

  @override
  String get scheduleSending => 'شیڈول ہو رہا ہے';

  @override
  String scheduleTimeZoneNote(String offset) {
    return 'اوقات اس فون کے ٹائم زون ($offset) کے مطابق ہیں۔';
  }

  @override
  String get scheduleErrorOffline =>
      'آپ آف لائن ہیں۔ شیڈول کرنے کے لیے انٹرنیٹ جوڑیں۔';

  @override
  String get scheduleErrorPermission => 'آپ کو پیغام شیڈول کرنے کی اجازت نہیں۔';

  @override
  String get scheduleErrorGeneric =>
      'پیغام شیڈول نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get scheduleUpcomingNone => 'اس چیٹ میں کوئی شیڈول شدہ پیغام نہیں۔';

  @override
  String get scheduleCancel => 'شیڈول منسوخ کریں';

  @override
  String get scheduleClose => 'بند کریں';

  @override
  String get chatMenuRemind => 'مجھے یاد دلائیں';

  @override
  String get reminderSheetTitle => 'مجھے یاد دلائیں';

  @override
  String get reminderPresetHour => '1 گھنٹے بعد';

  @override
  String get reminderPresetTonight => 'آج رات، 8:00 بجے';

  @override
  String get reminderPresetTomorrow => 'کل صبح، 8:00 بجے';

  @override
  String get reminderPresetCustom => 'تاریخ اور وقت چنیں';

  @override
  String reminderAtLabel(String dateTime) {
    return '$dateTime کو یاد دلایا جائے گا';
  }

  @override
  String reminderActiveNote(String dateTime) {
    return 'یاد دہانی $dateTime کے لیے مقرر ہے';
  }

  @override
  String get reminderSave => 'یاد دہانی محفوظ کریں';

  @override
  String get reminderCancel => 'یاد دہانی ہٹائیں';

  @override
  String get reminderSnooze => '10 منٹ کے لیے روکیں';

  @override
  String get reminderEmpty => 'اس پیغام پر ابھی کوئی یاد دہانی نہیں۔';

  @override
  String get reminderErrorOffline =>
      'آپ آف لائن ہیں۔ یاد دہانی محفوظ ہے اور دوبارہ کوشش کرے گی۔';

  @override
  String get reminderErrorGeneric => 'یاد دہانی محفوظ نہیں ہو سکی۔';

  @override
  String get chatMenuInfo => 'پیغام کی معلومات';

  @override
  String get ste15Label => 'پیغام کی معلومات';

  @override
  String get msgInfoTitle => 'پیغام کی معلومات';

  @override
  String get msgInfoTimelineTitle => 'ٹائم لائن';

  @override
  String msgInfoCounts(int delivered, int total, int read) {
    return '$total میں سے $delivered کو پہنچا۔ $read نے پڑھا۔';
  }

  @override
  String msgInfoCountsOnly(int total) {
    return 'اس گروپ میں $total ارکان ہیں۔ 50 سے زیادہ پر صرف گنتا دکھتا ہے۔';
  }

  @override
  String get msgInfoMembersTitle => 'ارکان';

  @override
  String msgInfoMemberDelivered(String time) {
    return '$time کو پہنچا';
  }

  @override
  String msgInfoMemberRead(String time) {
    return '$time کو پڑھا';
  }

  @override
  String get msgInfoMemberPending => 'ابھی نہیں پہنچا';

  @override
  String get msgInfoEmpty => 'ابھی ترسیل کی تفصیل نہیں۔';

  @override
  String get msgInfoLoading => 'پیغام کی معلومات لوڈ ہو رہی ہے';

  @override
  String get msgInfoRetry => 'دوبارہ کوشش کریں';

  @override
  String get msgInfoError => 'پیغام کی معلومات لوڈ نہیں ہو سکیں۔';

  @override
  String get msgInfoOffline =>
      'آپ آف لائن ہیں۔ پیغام کی معلومات کے لیے نیٹ ورک درکار ہے۔';

  @override
  String get msgInfoPermission => 'پیغام کی معلومات ابھی اجازت شدہ نہیں۔';

  @override
  String get msgInfoDisabled =>
      'پیغام کی معلومات بند ہے۔ چیٹ سیٹنگز میں آن کریں۔';

  @override
  String get msgInfoClose => 'بند کریں';

  @override
  String get ste14Label => 'وال پیپر اور رنگ';

  @override
  String get appearanceTitle => 'وال پیپر اور رنگ';

  @override
  String get appearancePerChat => 'ہر چیٹ کا اپنا وال پیپر اور رنگ';

  @override
  String get appearancePerChatHint =>
      'بند ہو تو اس چیٹ کے لیے تھیم ڈیفالٹ لاگو ہوتا ہے۔';

  @override
  String get appearanceWallpaperTitle => 'وال پیپر';

  @override
  String get appearanceAccentTitle => 'رنگ';

  @override
  String get appearanceReset => 'تھیم ڈیفالٹ پر واپس';

  @override
  String get appearanceDefault => 'تھیم ڈیفالٹ';

  @override
  String get appearanceStaticNote =>
      'وال پیپر ساکن ہیں اور اردو متن کی وضاحت کے لیے بنے ہیں۔';

  @override
  String get appearanceClose => 'بند کریں';

  @override
  String get wallpaperDuskBlur => 'ڈسک دھندلا';

  @override
  String get wallpaperHarborBlur => 'ہاربر دھندلا';

  @override
  String get wallpaperParchmentGrain => 'پارچمنٹ دانہ';

  @override
  String get wallpaperSabzMotif => 'سبز نقش';

  @override
  String get wallpaperAmoledDim => 'AMOLED مدھم';

  @override
  String get appearanceAccentDawn => 'صبح';

  @override
  String get appearanceAccentEmber => 'انگارہ';

  @override
  String get appearanceAccentSaffron => 'زعفران';

  @override
  String get appearanceAccentRose => 'گلاب';

  @override
  String get appearanceAccentOrchid => 'اورکڈ';

  @override
  String get appearanceAccentIndigo => 'نیل';

  @override
  String get appearanceAccentOcean => 'سمندر';

  @override
  String get appearanceAccentTeal => 'ہرے نیلے';

  @override
  String get appearanceAccentEmerald => 'زمرد';

  @override
  String get appearanceAccentForest => 'جنگل';

  @override
  String get appearanceAccentSlate => 'سلیٹ';

  @override
  String get appearanceAccentMono => 'مونو';

  @override
  String get sta05Label => 'عارضی صارف نام';

  @override
  String get sta06Label => 'شخصیتیں';

  @override
  String get chatInfoTitle => 'چیٹ کی معلومات';

  @override
  String get chatInfoError => 'چیٹ کی معلومات لوڈ نہیں ہوئیں';

  @override
  String get chatInfoPersona => 'بولنے والی شخصیت';

  @override
  String chatInfoStarredCount(int count) {
    return 'ستارہ زدہ پیغامات: $count';
  }

  @override
  String get chatMenuStar => 'ستارہ لگائیں';

  @override
  String get chatMenuUnstar => 'ستارہ ہٹائیں';

  @override
  String get chatMenuPin => 'پن کریں';

  @override
  String get chatMenuUnpin => 'پن ہٹائیں';

  @override
  String get chatMenuSave => 'محفوظ پیغامات میں محفوظ کریں';

  @override
  String get savedCaptured => 'محفوظ ہو گیا';

  @override
  String get savedCaptureFailed => 'محفوظ نہیں ہو سکا';

  @override
  String pinnedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count پن شدہ پیغامات',
      one: '1 پن شدہ پیغام',
    );
    return '$_temp0';
  }

  @override
  String get pinnedOpenList => 'پن شدہ پیغامات';

  @override
  String get pinnedEmpty => 'کوئی پن شدہ پیغام نہیں';

  @override
  String get pinnedUnpin => 'پن ہٹائیں';

  @override
  String personaSpeakingAs(String name) {
    return '$name کے طور پر بول رہے ہیں';
  }

  @override
  String get personaSpeakingAsSelf => 'اپنے طور پر بول رہے ہیں';

  @override
  String get personaSelf => 'میں';

  @override
  String get labelsTitle => 'لیبل';

  @override
  String get labelsEmpty => 'ابھی کوئی لیبل نہیں';

  @override
  String get labelsNone => 'کوئی لیبل نہیں';

  @override
  String get labelsManage => 'لیبل کا انتظام';

  @override
  String get labelCreate => 'لیبل بنائیں';

  @override
  String get labelNameHint => 'لیبل کا نام';

  @override
  String get labelNameError => 'لیبل کا نام لکھیں';

  @override
  String get mediaKindImage => 'تصاویر';

  @override
  String get mediaKindVideo => 'ویڈیوز';

  @override
  String get mediaKindVoice => 'آواز';

  @override
  String get mediaKindFile => 'فائلیں';

  @override
  String get starredTitle => 'ستارہ زدہ پیغامات';

  @override
  String get starredError => 'ستارہ زدہ پیغامات لوڈ نہیں ہوئے';

  @override
  String get starredPermission => 'اجازت نہیں ہے';

  @override
  String get starredEmptyTitle => 'کوئی ستارہ زدہ پیغام نہیں';

  @override
  String get starredEmptyBody =>
      'پیغام کے مینو سے ستارہ لگائیں تاکہ وہ یہاں ملے۔';

  @override
  String get starredSearchHint => 'ستارہ زدہ پیغامات میں تلاش کریں';

  @override
  String get starredNoResults => 'کوئی نتیجہ نہیں';

  @override
  String get starredSelectAction => 'پیغامات منتخب کریں';

  @override
  String get starredSelectAll => 'سب منتخب کریں';

  @override
  String get starredToggleSelect => 'انتخاب بدلیں';

  @override
  String starredUnstarSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ستارے ہٹائیں',
      one: '1 ستارہ ہٹائیں',
    );
    return '$_temp0';
  }

  @override
  String starredBulkDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count پیغامات کے ستارے ہٹے',
      one: '1 پیغام کا ستارہ ہٹا',
    );
    return '$_temp0';
  }

  @override
  String get savedTitle => 'محفوظ پیغامات';

  @override
  String get savedError => 'محفوظ پیغامات لوڈ نہیں ہوئے';

  @override
  String get savedPermission => 'اجازت نہیں ہے';

  @override
  String get savedCaptureHint => 'نوٹ محفوظ کریں';

  @override
  String get savedCaptureSend => 'نوٹ محفوظ کریں';

  @override
  String get savedVoiceStart => 'آوازی نوٹ ریکارڈ کریں';

  @override
  String get savedVoiceStop => 'ریکارڈنگ بند کریں';

  @override
  String get savedVoiceLabel => 'آوازی نوٹ';

  @override
  String get savedFileLabel => 'فائل';

  @override
  String get savedEmptyTitle => 'ابھی کچھ محفوظ نہیں';

  @override
  String get savedEmptyBody =>
      'اوپر نوٹ لکھیں یا متن اور فائلیں سرگوشی میں شیئر کریں۔';

  @override
  String get savedNoResults => 'کوئی محفوظ آئٹم نہیں ملا';

  @override
  String get savedTagAdd => 'ٹیگ شامل کریں';

  @override
  String get savedTagHint => 'ٹیگ کا نام';

  @override
  String get savedDelete => 'محفوظ آئٹم حذف کریں';

  @override
  String get personasTitle => 'شخصیتیں اور عارضی نام';

  @override
  String get personasError => 'شخصیتیں لوڈ نہیں ہوئیں';

  @override
  String get personasPermission => 'اجازت نہیں ہے';

  @override
  String get personasEmpty => 'ابھی کوئی شخصیت نہیں';

  @override
  String get personaCreate => 'نئی شخصیت';

  @override
  String get personaEdit => 'شخصیت بدلیں';

  @override
  String get personaSave => 'شخصیت محفوظ کریں';

  @override
  String get personaDelete => 'شخصیت حذف کریں';

  @override
  String get personaDeleteTitle => 'یہ شخصیت حذف کریں؟';

  @override
  String get personaDeleteBody =>
      'اسے استعمال کرنے والی چیٹیں آپ کے اپنے نام پر واپس آ جائیں گی۔';

  @override
  String get personaNameHint => 'شخصیت کا نام';

  @override
  String get personaNameError => 'شخصیت کا نام لکھیں';

  @override
  String get personaBioHint => 'مختصر تعارف';

  @override
  String get personaRingLabel => 'رنگین حلقہ';

  @override
  String get personaPhotoPick => 'تصویر چنیں';

  @override
  String get personaPhotoRemove => 'تصویر ہٹائیں';

  @override
  String get burnersEmpty => 'کوئی عارضی صارف نام نہیں';

  @override
  String burnerCountdownLabel(String countdown) {
    return 'باقی وقت: $countdown';
  }

  @override
  String get burnerRevoked => 'منسوخ';

  @override
  String get burnerExpired => 'میعاد ختم';

  @override
  String get burnerExtend => 'ایک بار بڑھائیں';

  @override
  String get burnerRevoke => 'منسوخ کریں';

  @override
  String get burnerUsernameHint => 'عارضی صارف نام';

  @override
  String get burnerUsernameError =>
      '3 سے 30 چھوٹے حروف، ہندسے یا _ استعمال کریں';

  @override
  String get burnerCreate => 'عارضی نام بنائیں';

  @override
  String get burnerAutoExtendNote =>
      'عارضی نام اپنی آخری گھنٹی میں ایک بار خود بڑھ جاتا ہے۔ میعاد ختم ہونے پر اس کی چیٹیں محفوظ خانے میں چلی جاتی ہیں۔';

  @override
  String burnerTtlMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count منٹ',
      one: '1 منٹ',
    );
    return '$_temp0';
  }

  @override
  String burnerTtlHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count گھنٹے',
      one: '1 گھنٹہ',
    );
    return '$_temp0';
  }

  @override
  String burnerTtlDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دن',
      one: '1 دن',
    );
    return '$_temp0';
  }

  @override
  String burnerCountdown(int days, int hours, int minutes) {
    return '$days دن $hours گھنٹے $minutes منٹ';
  }

  @override
  String get mediaTitle => 'میڈیا گیلری';

  @override
  String get mediaError => 'میڈیا لوڈ نہیں ہوا';

  @override
  String get mediaEmptyTitle => 'ابھی کوئی میڈیا نہیں';

  @override
  String get mediaEmptyBody =>
      'اس چیٹ میں شیئر کردہ تصاویر، آوازی نوٹ اور فائلیں یہاں آتی ہیں۔';

  @override
  String get mediaNoResults => 'اس قسم کا کوئی میڈیا نہیں';

  @override
  String mediaGalleryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count میڈیا آئٹمز',
      one: '1 میڈیا آئٹم',
    );
    return '$_temp0';
  }

  @override
  String get homePersonasEntry => 'شخصیتیں اور عارضی نام';

  @override
  String get burnerAutoExtend => 'ایک بار بڑھائیں';

  @override
  String burnerCountdownDays(int days, int hours) {
    return '$days دن $hours گھنٹے باقی';
  }

  @override
  String burnerCountdownHours(int hours, int minutes) {
    return '$hours گھنٹے $minutes منٹ باقی';
  }

  @override
  String burnerCountdownMinutes(int minutes) {
    return '$minutes منٹ باقی';
  }

  @override
  String get burnerCreateAction => 'عارضی صارف نام بنائیں';

  @override
  String get burnerCreateError =>
      'عارضی صارف نام نہیں بن سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get burnerCreateTitle => 'نیا عارضی صارف نام';

  @override
  String burnerDays(int days) {
    return '$days دن';
  }

  @override
  String get burnerDurationLabel => 'اتنے عرصے بعد ختم';

  @override
  String get burnerExtendedOnce => 'ایک بار بڑھایا گیا';

  @override
  String get burnerUsernameTaken =>
      'یہ صارف نام پہلے سے لیا ہوا ہے۔ دوسرا آزمائیں۔';

  @override
  String get burnersEmptyBody =>
      'ایک عارضی صارف نام بنائیں جو آپ کی چنی ہوئی تاریخ پر ختم ہو۔';

  @override
  String get burnersEmptyTitle => 'کوئی عارضی صارف نام نہیں';

  @override
  String get burnersSection => 'عارضی صارف نام';

  @override
  String chatInfoBurner(String username) {
    return 'عارضی @$username سے شروع';
  }

  @override
  String get chatInfoLabelsSection => 'رنگین لیبل';

  @override
  String get chatInfoMessages => 'پیغامات';

  @override
  String get chatInfoNoLabels =>
      'ابھی کوئی لیبل نہیں۔ سمارٹ فولڈرز کے لیے لیبل بنائیں۔';

  @override
  String get chatInfoNotFound => 'چیٹ نہیں ملی';

  @override
  String get chatInfoNotFoundBody => 'یہ چیٹ اس ڈیوائس پر نہیں ہے۔';

  @override
  String get chatInfoPersonaSection => 'بولنے والا پرسونا';

  @override
  String get chatInfoPinned => 'پن شدہ';

  @override
  String get chatInfoStarred => 'ستارہ زدہ';

  @override
  String get chatMediaEmptyBody =>
      'اس چیٹ کے لنک کی تصویریں اور میڈیا یہاں آئیں گے۔';

  @override
  String get chatMediaEmptyTitle => 'ابھی کوئی میڈیا نہیں';

  @override
  String get chatMediaTitle => 'میڈیا گیلری';

  @override
  String get linkPreviewShow => 'دکھائیں';

  @override
  String get orgError => 'یہ اسکرین لوڈ نہیں ہو سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get orgOffline =>
      'آپ آف لائن ہیں۔ محفوظ چیزیں اسی ڈیوائس سے دکھائی جاتی ہیں۔';

  @override
  String personaAssignedCount(int count) {
    return '$count چیٹس میں مقرر';
  }

  @override
  String get personaCreateTitle => 'نیا پرسونا';

  @override
  String get personaEditTitle => 'پرسونا میں ترمیم';

  @override
  String get personaNone => 'کوئی پرسونا نہیں';

  @override
  String get personasEmptyBody =>
      'ایک چیٹ میں مختلف نام اور تعارف سے بات کرنے کے لیے پرسونا بنائیں۔';

  @override
  String get personasEmptyTitle => 'ابھی کوئی پرسونا نہیں';

  @override
  String get personasSection => 'پرسونا';

  @override
  String get pinnedListTitle => 'پن شدہ پیغامات';

  @override
  String get savedAdd => 'نوٹ محفوظ کریں';

  @override
  String get savedInputHint => 'اپنے لیے ایک نوٹ لکھیں';

  @override
  String get savedNoteRequired => 'محفوظ کرنے سے پہلے کچھ لکھیں۔';

  @override
  String get savedTagsHint => 'ٹیگز، کوما سے الگ کریں';

  @override
  String get starredBulkUnstar => 'ستارہ ہٹائیں';

  @override
  String starredCount(int count) {
    return '$count ستارہ زدہ';
  }

  @override
  String starredFromChat(String chat) {
    return '$chat سے';
  }

  @override
  String get starredFromYou => 'آپ';

  @override
  String get starredSelect => 'پیغام منتخب کریں';

  @override
  String starredSelectedCount(int count) {
    return '$count منتخب';
  }

  @override
  String get starredUnstar => 'ستارہ ہٹائیں';

  @override
  String get rulesTitle => 'پیغام کے قواعد';

  @override
  String get rulesChatSection => 'چیٹ کے قواعد';

  @override
  String get rulesMessageSection => 'پیغام کے قواعد';

  @override
  String get rulesTemplatesSection => 'قاعدے کے سانچے';

  @override
  String get rulesDefaultTemplate => 'نئی چیٹس کا ڈیفالٹ سانچہ';

  @override
  String get rulesDefaultTemplateNone => 'کوئی نہیں';

  @override
  String rulesPinChipCount(int count) {
    return '$count قواعد';
  }

  @override
  String get rulesMutualAgreement => 'دونوں طرفین کی رضامندی ضروری ہے';

  @override
  String get rulesMutualAgreementHint =>
      'نئی پابندیاں دوسری طرف کی رضامندی کا انتظار کرتی ہیں۔';

  @override
  String get rulesMutualAgreementNeeded =>
      'اس قاعدے کو سخت کرنے سے پہلے دونوں طرفین کو راضی ہونا چاہیے۔';

  @override
  String get rulesAgreedByOther => 'دوسری طرف راضی ہو گئی';

  @override
  String get rulesHonestyTitle => 'یہ کیا روکتا ہے اور کیا نہیں روکتا';

  @override
  String get rulesHonestyButton => 'یہ کیا روکتا ہے اور کیا نہیں روکتا';

  @override
  String get rulesHonestyStops => 'روکتا ہے';

  @override
  String get rulesHonestyDoesNotStop => 'نہیں روکتا';

  @override
  String get rulesHonestyExample => 'مثال';

  @override
  String get rulesPresets => 'تیز ترتیبات';

  @override
  String get rulesAllowForward => 'آگے بھیجنے کی اجازت';

  @override
  String get rulesAllowCopy => 'کاپی کرنے کی اجازت';

  @override
  String get rulesHideFromSearch => 'تلاش سے چھپائیں';

  @override
  String get rulesHideFromAi => 'اے آئی سے چھپائیں';

  @override
  String get rulesExpireAfter => 'کے بعد ختم ہو';

  @override
  String get rulesExpireOff => 'بند';

  @override
  String get ruleExpiry30s => '30 سیکنڈ';

  @override
  String get ruleExpiry5m => '5 منٹ';

  @override
  String get ruleExpiry1h => '1 گھنٹہ';

  @override
  String get ruleExpiry1d => '1 دن';

  @override
  String get ruleExpiry1w => '1 ہفتہ';

  @override
  String get ruleExpiry4w => '4 ہفتے';

  @override
  String get rulesDeleteAfterRead => 'پڑھنے کے بعد مٹائیں';

  @override
  String get rulesRequireUnlock => 'کھولنے کے لیے ان لاک ضروری';

  @override
  String get rulesBlockExport => 'ایکسپورٹ بلاک کریں';

  @override
  String get rulesBlockAutoDownload => 'خودکار ڈاؤن لوڈ بلاک کریں';

  @override
  String get rulesBlockAi => 'اے آئی پروسیسنگ بلاک کریں';

  @override
  String get rulesBlockForwarding => 'آگے بھیجنا بلاک کریں';

  @override
  String get ruleStopForward =>
      'سرگوشی میں آگے بھیجنا روکتا ہے۔ اسکرین شاٹ یا کیمرہ نہیں روکتا۔';

  @override
  String get ruleStopCopy =>
      'سرگوشی میں متن کاپی کرنا روکتا ہے۔ اسکرین شاٹ یا کیمرہ نہیں روکتا۔';

  @override
  String get ruleStopSearch =>
      'سرگوشی میں تلاش سے چھپاتا ہے۔ اسکرین شاٹ نہیں روکتا۔';

  @override
  String get ruleStopAi =>
      'سرگوشی میں اے آئی سے چھپاتا ہے۔ اسکرین شاٹ نہیں روکتا۔';

  @override
  String get ruleStopExpiry =>
      'وقت کے بعد اس فون پر چھپاتا ہے۔ اس سے پہلے اسکرین شاٹ نہیں روکتا۔';

  @override
  String get ruleStopDeleteAfterRead =>
      'پڑھنے کے بعد چھپاتا ہے۔ پڑھنے سے پہلے اسکرین شاٹ نہیں روکتا۔';

  @override
  String get ruleStopUnlock =>
      'کھولنے کے لیے ان لاک مانگتا ہے۔ ان لاک کے بعد اسکرین شاٹ نہیں روکتا۔';

  @override
  String get ruleStopExport =>
      'چیٹ ایکسپورٹ روکتا ہے۔ اسکرین شاٹ یا کیمرہ نہیں روکتا۔';

  @override
  String get ruleStopAutoDownload =>
      'خودکار ڈاؤن لوڈ روکتا ہے۔ ہاتھ سے محفوظ کرنا یا اسکرین شاٹ نہیں روکتا۔';

  @override
  String get ruleStopAiChat =>
      'اس چیٹ کی اے آئی پروسیسنگ روکتا ہے۔ اسکرین شاٹ نہیں روکتا۔';

  @override
  String get ruleStopForwardChat =>
      'اس چیٹ سے آگے بھیجنا روکتا ہے۔ اسکرین شاٹ یا کیمرہ نہیں روکتا۔';

  @override
  String get rulesTemplatesEdit => 'سانچہ میں تبدیلی';

  @override
  String get rulesTemplatesName => 'سانچے کا نام';

  @override
  String get rulesTemplatesSave => 'سانچہ محفوظ کریں';

  @override
  String get rulesTemplatesShare => 'سانچہ فائل شیئر کریں';

  @override
  String get rulesTemplatesImport => 'سانچہ فائل درآمد کریں';

  @override
  String get rulesTemplatesImportHint => 'سانچہ فائل یہاں چسپاں کریں';

  @override
  String get rulesTemplatesInvalid => 'یہ درست سانچہ فائل نہیں ہے۔';

  @override
  String get rulesTemplatesAssignSpace => 'اسپیس کو دیں';

  @override
  String get rulesTemplatesSpaceNone => 'کوئی اسپیس نہیں';

  @override
  String get rulesTemplatesApply => 'سانچہ لگائیں';

  @override
  String get rulesTemplatesApplied => 'سانچہ لگ گیا';

  @override
  String get rulesTemplatesDelete => 'سانچہ حذف کریں';

  @override
  String get rulesTemplateSaved => 'سانچہ محفوظ ہو گیا';

  @override
  String get rulesUnlock => 'ان لاک';

  @override
  String get rulesUnlockTitle => 'پیغام مقفل ہے';

  @override
  String get rulesUnlockBody => 'یہ پیغام کھولنے کے لیے ان لاک دبائیں۔';

  @override
  String get rulesLockedMessage => 'مقفل پیغام';

  @override
  String get rulesBadge => 'قاعدہ';

  @override
  String get rulesBadgeNew => 'نیا قاعدہ';

  @override
  String rulesBadgeCount(int count) {
    return '$count قواعد';
  }

  @override
  String get rulesEmptyTitle => 'اس چیٹ پر کوئی قاعدہ نہیں';

  @override
  String get rulesEmptyBody => 'سانچہ چنیں یا کوئی قاعدہ آن کریں۔';

  @override
  String get rulesError => 'قواعد لوڈ نہیں ہو سکے۔ دوبارہ کوشش کریں۔';

  @override
  String get rulesOffline => 'آپ آف لائن ہیں۔ قواعد اس فون پر رہتے ہیں۔';

  @override
  String get rulesPermissionDenied => 'قواعد بدلنے کے لیے دوبارہ سائن ان کریں۔';

  @override
  String get chatMenuRules => 'قواعد';

  @override
  String get ruleHonestyForwardStops =>
      'سرگوشی کے اندر اس پیغام کا آگے بھیجنا روکتا ہے۔';

  @override
  String get ruleHonestyForwardDoesNotStop =>
      'اسکرین شاٹ، اسکرین ریکارڈنگ، کیمرہ یا دوسرا فون۔';

  @override
  String get ruleHonestyForwardExample =>
      'خفیہ نوٹ کسی اور چیٹ میں آگے نہیں بھیجا جا سکتا۔';

  @override
  String get ruleHonestyCopyStops => 'سرگوشی کے اندر متن کاپی کرنا روکتا ہے۔';

  @override
  String get ruleHonestyCopyDoesNotStop =>
      'اسکرین شاٹ، اسکرین ریکارڈنگ یا ہاتھ سے لکھنا۔';

  @override
  String get ruleHonestyCopyExample => 'اس پیغام کا کاپی بٹن چھپ جاتا ہے۔';

  @override
  String get ruleHonestySearchAiStops =>
      'سرگوشی کے اندر سرچ اور اے آئی اوزاروں میں پیغام کو روکتا ہے۔ اے آئی اوزار بعد کے ورژن میں آئیں گے، اس لیے اے آئی حصہ دروازے کے طور پر محفوظ رہتا ہے۔';

  @override
  String get ruleHonestySearchAiDoesNotStop =>
      'جو دوسرے نے پہلے پڑھ یا محفوظ کر لیا۔';

  @override
  String get ruleHonestySearchAiExample =>
      'اس چیٹ میں تلاش سے چھپا پیغام نہیں ملے گا۔';

  @override
  String get ruleHonestyExpiryStops =>
      'مقرر وقت کے بعد اس فون پر پیغام چھپاتا ہے۔';

  @override
  String get ruleHonestyExpiryDoesNotStop =>
      'وقت ختم ہونے سے پہلے لیا گیا اسکرین شاٹ۔';

  @override
  String get ruleHonestyExpiryExample =>
      '30 سیکنڈ والا پیغام 30 سیکنڈ بعد غائب ہو جاتا ہے۔';

  @override
  String get ruleHonestyUnlockStops =>
      'سرگوشی میں ان لاک تک پیغام مقفل رکھتا ہے۔';

  @override
  String get ruleHonestyUnlockDoesNotStop =>
      'جو آپ کا ان لاک پن جانتا ہو یا آپ کا کھلا فون رکھتا ہو۔';

  @override
  String get ruleHonestyUnlockExample =>
      'مقفل پیغام دبا کر ان لاک کریں پھر پڑھیں۔';

  @override
  String get ruleHonestyScreenshotStops =>
      'جہاں فون اسکرین شاٹ روکتا ہے، سرگوشی درخواست کر سکتی ہے؛ ہر فون پر روک کا وعدہ نہیں۔';

  @override
  String get ruleHonestyScreenshotDoesNotStop =>
      'ہر فون پر ہر اسکرین شاٹ یا اسکرین ریکارڈنگ۔';

  @override
  String get ruleHonestyScreenshotExample =>
      'قاعدہ کہتا ہے \"آگے بھیجنا روکے\"۔ یہ اسکرین شاٹ روکنے کا وعدہ نہیں کرتا۔';

  @override
  String get ruleHonestyCameraStops =>
      'سرگوشی آپ کی اسکرین کی طرف رکھے دوسرے کیمرے کو نہیں روک سکتی۔';

  @override
  String get ruleHonestyCameraDoesNotStop =>
      'دوسرا فون، کیمرہ یا ایپ کے باہر اسکرین ریکارڈر۔';

  @override
  String get ruleHonestyCameraExample =>
      'دیانتداری کا شیٹ یہ حد ہمیشہ دکھاتا ہے۔';

  @override
  String get ruleTemplateWhisper => 'سرگوشی';

  @override
  String get ruleTemplateConfidential => 'خفیہ';

  @override
  String get ruleTemplateEphemeral => 'عارضی';

  @override
  String get ruleTemplateCustom => 'اپنی مرضی';

  @override
  String get ruleBadgeSeen => 'دیکھا';

  @override
  String get whisperSendArmed => 'سرگوشی کے طور پر بھیجنے کے لیے چھوڑیں';

  @override
  String get whisperSendHint =>
      'سرگوشی کے لیے بھیجنے کا بٹن دبائے رکھیں اور اوپر سلائیڈ کریں';

  @override
  String get whisperPreviewLabel => 'سرگوشی کا پیش منظر';

  @override
  String get whisperDefaultAction =>
      'اس چیٹ کے لیے سرگوشی کو میرا معمول بنائیں';

  @override
  String get whisperDefaultSetAction => 'ڈیفالٹ بنائیں';

  @override
  String get whisperDefaultOn => 'اس چیٹ میں سرگوشی معمول ہے';

  @override
  String get whisperDefaultOff => 'سرگوشی کا معمول ہٹا دیا گیا';

  @override
  String get whisperBadge => 'سرگوشی';

  @override
  String get forwardedLabel => 'فارورڈ شدہ';

  @override
  String get forwardedManyTimes => 'کئی بار فارورڈ شدہ';

  @override
  String get forwardAsNew => 'نئے کے طور پر فارورڈ کریں (اصل مخفی رکھیں)';

  @override
  String get forwardManyPauseBody =>
      'یہ پیغام کئی بار فارورڈ ہو چکا ہے۔ بھیجنے سے پہلے ایک لمحہ سوچیں۔';

  @override
  String get forwardManyPauseWait => 'براہ کرم ایک لمحہ انتظار کریں۔';

  @override
  String get peekTitle => 'جھانک';

  @override
  String get peekNoReceipt =>
      'جھانک پڑھنے کی اطلاع نہیں بھیجتی۔ جب تک آپ چیٹ نہ کھولیں پیغام ان پڑھا رہتا ہے۔';

  @override
  String get peekEmpty => 'ابھی جھانکنے کے لیے کوئی پیغام نہیں۔';

  @override
  String get peekOpen => 'چیٹ کھولیں';

  @override
  String get peekLabel => 'چیٹ میں جھانکیں';

  @override
  String get peekDisabled => 'جھانک سیٹنگز میں بند ہے۔';

  @override
  String get quickToolsSection => 'فوری اوزار';

  @override
  String get stb24Label => 'پڑھنے کی اطلاع کے بغیر جھانک';

  @override
  String get ste41Label => 'کئی بار فارورڈ شدہ پیغام میں وقفہ';

  @override
  String get voiceHoldToRecord => 'وائس نوٹ کے جواب کے لیے مائیک دبائے رکھیں';

  @override
  String get voiceRecording => 'ریکارڈنگ… بھیجنے کے لیے چھوڑیں';

  @override
  String get voiceNoteLabel => 'وائس نوٹ';

  @override
  String get voicePlay => 'وائس نوٹ چلائیں';

  @override
  String get voiceFailed => 'وائس نوٹ ریکارڈ نہیں ہو سکا۔';

  @override
  String get voiceTooLarge => 'یہ وائس نوٹ بہت طویل ہے۔';

  @override
  String get ruleHonestyExportStops =>
      'سرگوشی کے اندر چیٹ ایکسپورٹ اوزار روکتا ہے۔ اس ورژن میں چیٹ ایکسپورٹ اوزار ابھی نہیں، اس لیے یہ اصول دروازے کے طور پر محفوظ رہتا ہے۔';

  @override
  String get ruleHonestyExportDoesNotStop =>
      'سرور سے اکاؤنٹ ایکسپورٹ، اسکرین شاٹ، اسکرین ریکارڈنگ یا ہاتھ سے کاپی کرنا۔';

  @override
  String get ruleHonestyExportExample =>
      'چیٹ اصول ایکسپورٹ ٹول آنے سے پہلے ایکسپورٹ روکتا ہے۔';

  @override
  String get ruleHonestyAutoDownloadStops =>
      'سرگوشی کے اندر میڈیا خودکار ڈاؤن لوڈ روکتا ہے۔ اس ورژن میں میڈیا خودکار ڈاؤن لوڈ انجن ابھی نہیں، اس لیے یہ اصول دروازے کے طور پر محفوظ رہتا ہے۔';

  @override
  String get ruleHonestyAutoDownloadDoesNotStop =>
      'ہاتھ سے فائل محفوظ کرنا، اسکرین شاٹ یا کوئی دوسری ایپ۔';

  @override
  String get ruleHonestyAutoDownloadExample =>
      'اس چیٹ میں تصویریں خودبخود ڈاؤن لوڈ نہیں ہوتیں۔';

  @override
  String get advancedSearchTitle => 'جدید تلاش';

  @override
  String get advancedSearchOpen => 'جدید تلاش کے فلٹرز';

  @override
  String get advancedSearchClose => 'بند کریں';

  @override
  String get advancedSearchPhraseLabel => 'عام الفاظ';

  @override
  String get advancedSearchPhraseHint => 'عائشہ کی گزشتہ عید کی تصویریں';

  @override
  String get advancedSearchPhraseApply => 'جملہ لاگو کریں';

  @override
  String get advancedSearchPersonLabel => 'کس شخص سے';

  @override
  String get advancedSearchPersonHint => 'نام یا @صارف نام';

  @override
  String get advancedSearchChatLabel => 'چیٹ';

  @override
  String get advancedSearchChatAll => 'تمام چیٹس';

  @override
  String get advancedSearchDatesLabel => 'تاریخوں کی حد';

  @override
  String get advancedSearchAnyDate => 'کوئی بھی تاریخ';

  @override
  String advancedSearchFromDate(String date) {
    return 'سے $date';
  }

  @override
  String advancedSearchToDate(String date) {
    return 'تک $date';
  }

  @override
  String get advancedSearchPickFrom => 'آغاز کی تاریخ چنیں';

  @override
  String get advancedSearchPickTo => 'اختتام کی تاریخ چنیں';

  @override
  String get advancedSearchJumpLabel => 'تاریخ پر جائیں';

  @override
  String get advancedSearchJumpAction => 'دن چنیں';

  @override
  String get advancedSearchTypeLabel => 'پیغام کی قسم';

  @override
  String get advancedSearchTypeAny => 'کوئی بھی';

  @override
  String get advancedSearchTypeText => 'متن';

  @override
  String get advancedSearchTypeVoice => 'وائس';

  @override
  String get advancedSearchTypePhoto => 'تصویر';

  @override
  String get advancedSearchTypeFile => 'فائل';

  @override
  String get advancedSearchHasLink => 'لنک ہے';

  @override
  String get advancedSearchHasFile => 'فائل ہے';

  @override
  String get advancedSearchApply => 'فلٹرز لاگو کریں';

  @override
  String get advancedSearchReset => 'دوبارہ ترتیب';

  @override
  String get advancedSearchSaveNameHint => 'اس تلاش کا نام';

  @override
  String get advancedSearchSave => 'تلاش محفوظ کریں';

  @override
  String get advancedSearchSavedTitle => 'محفوظ شدہ تلاشیں';

  @override
  String get advancedSearchSavedEmpty => 'ابھی کوئی محفوظ تلاش نہیں۔';

  @override
  String get advancedSearchPinToday => 'آج میں لگائیں';

  @override
  String get advancedSearchUnpinToday => 'آج سے ہٹائیں';

  @override
  String get advancedSearchPinnedBadge => 'آج میں لگی ہے';

  @override
  String get advancedSearchDelete => 'محفوظ تلاش مٹائیں';

  @override
  String get advancedSearchResultsEmptyTitle => 'کوئی پیغام نہیں ملا';

  @override
  String get advancedSearchResultsEmptyBody =>
      'فلٹرز یا جملہ بدلیں اور پھر کوشش کریں۔';

  @override
  String get advancedSearchFilterOnlyHint =>
      'بغیر لکھے تلاش کے لیے فلٹرز چنیں۔';

  @override
  String get advancedSearchTagPhoto => 'تصویریں';

  @override
  String get advancedSearchTagVoice => 'وائس نوٹ';

  @override
  String get advancedSearchTagFile => 'فائلیں';

  @override
  String get advancedSearchTagLink => 'لنک';

  @override
  String get advancedSearchTagPerson => 'شخص';

  @override
  String get advancedSearchTagToday => 'آج';

  @override
  String get advancedSearchTagYesterday => 'کل';

  @override
  String get advancedSearchTagLastWeek => 'گزشتہ ہفتہ';

  @override
  String get advancedSearchTagLastMonth => 'گزشتہ مہینہ';

  @override
  String get advancedSearchTagLastEid => 'گزشتہ عید';

  @override
  String get stickerSection => 'اسٹیکرز';

  @override
  String get stickerEmpty =>
      'ابھی کوئی اسٹیکر پیک نہیں۔ اسٹیکرز اگلی اپ ڈیٹ میں آئیں گے۔';

  @override
  String get stickerSearchHint => 'معنی سے ایموجی اور اسٹیکر تلاش کریں';

  @override
  String get skinToneLabel => 'جلد کا رنگ';

  @override
  String get skinToneDefault => 'عام';

  @override
  String get skinToneLight => 'ہلکا';

  @override
  String get skinToneMediumLight => 'درمیانہ ہلکا';

  @override
  String get skinToneMedium => 'درمیانہ';

  @override
  String get skinToneMediumDark => 'درمیانہ گہرا';

  @override
  String get skinToneDark => 'گہرا';

  @override
  String get stl07Label => 'پاکستانی طرز';

  @override
  String get stl07Body =>
      'شناختی کارڈ ماسک، فون نمبر کی طرز اور روپے الفاظ میں۔';

  @override
  String get ste16Label => 'ترمیم کی تاریخ';

  @override
  String get ste16Body =>
      'اس چیٹ میں ہر ایک کو ترمیم شدہ پیغام کے پرانے ورژن دکھاتا ہے۔';

  @override
  String get ste17Label => 'یہ پیغام رکھیں';

  @override
  String get ste17Body =>
      'غائب ہونے والی چیٹ میں کوئی شخص بھیجنے والے سے پیغام رکھنے کی درخواست کر سکتا ہے۔ بھیجنے والا منظوری دیتا ہے۔';

  @override
  String get ste18Label => 'تھریڈز';

  @override
  String get ste18Body => 'ٹائم لائن بھرے بغیر الگ تھریڈ میں جواب دیں۔';

  @override
  String get chatMenuThread => 'تھریڈ میں جواب دیں';

  @override
  String get chatMenuEditHistory => 'ترمیم کی تاریخ';

  @override
  String get chatMenuKeep => 'یہ پیغام رکھیں';

  @override
  String get chatMenuLink => 'پیغام کا لنک';

  @override
  String get threadTitle => 'تھریڈ';

  @override
  String get threadRootLabel => 'اصل پیغام';

  @override
  String get threadReplyHint => 'تھریڈ میں جواب لکھیں';

  @override
  String get threadSend => 'جواب بھیجیں';

  @override
  String get threadEmpty => 'ابھی کوئی جواب نہیں۔ تھریڈ شروع کریں۔';

  @override
  String get threadError => 'یہ تھریڈ لوڈ نہیں ہو سکا۔';

  @override
  String get threadOffline => 'آپ آف لائن ہیں۔ کنکشن آنے پر تھریڈ لوڈ ہو گا۔';

  @override
  String get threadNotFound => 'یہ تھریڈ دستیاب نہیں ہے۔';

  @override
  String get threadFollow => 'تھریڈ فالو کریں';

  @override
  String get threadUnfollow => 'تھریڈ فالو بند کریں';

  @override
  String get threadFollowed => 'فالو کر رہے ہیں';

  @override
  String get threadUnread => 'نئے جوابات';

  @override
  String get threadSelfLabel => 'آپ';

  @override
  String get threadOtherLabel => 'دوسرا شخص';

  @override
  String threadParticipants(String participants) {
    return '$participants کے ساتھ';
  }

  @override
  String threadReplyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count جوابات',
      one: '1 جواب',
      zero: 'کوئی جواب نہیں',
    );
    return '$_temp0';
  }

  @override
  String get threadsInboxTitle => 'تھریڈز';

  @override
  String get threadsInboxEmpty =>
      'ابھی کوئی تھریڈ نہیں۔ سائیڈ تھریڈ کے جوابات یہاں آئیں گے۔';

  @override
  String get threadsInboxError => 'تھریڈز لوڈ نہیں ہو سکے۔';

  @override
  String get threadsInboxOffline =>
      'آپ آف لائن ہیں۔ کنکشن آنے پر تھریڈز لوڈ ہوں گے۔';

  @override
  String get threadsOpenInbox => 'تھریڈز کھولیں';

  @override
  String get editHistoryTitle => 'ترمیم کی تاریخ';

  @override
  String get editHistoryOff =>
      'اس چیٹ میں ترمیم کی تاریخ بند ہے۔ چیٹ سیٹنگز میں اسے آن کریں۔';

  @override
  String get editHistoryEmpty => 'ابھی کوئی پرانا ورژن نہیں۔';

  @override
  String get editHistoryError => 'ترمیم کی تاریخ لوڈ نہیں ہو سکی۔';

  @override
  String get editHistoryLocked =>
      'یہ پیغام میسج رولز سے مقفل ہے۔ تاریخ دیکھنے کے لیے اسے کھولیں۔';

  @override
  String editHistoryVersion(int version) {
    return 'ورژن $version';
  }

  @override
  String get editHistoryCurrent => 'موجودہ';

  @override
  String get editHistoryBefore => 'پہلے';

  @override
  String get editHistoryAfter => 'بعد';

  @override
  String get editHistoryRulesNote =>
      'میسج رولز کا احترام: چھپے پیغامات کی تاریخ نہیں دکھتی۔';

  @override
  String get editHistoryOffline =>
      'آپ آف لائن ہیں۔ کنکشن آنے پر تاریخ لوڈ ہو گی۔';

  @override
  String get editHistoryRetry => 'دوبارہ کوشش کریں';

  @override
  String get keepTitle => 'یہ پیغام رکھیں';

  @override
  String get keepIntro =>
      'غائب ہونے والی چیٹ میں بھیجنے والے سے یہ پیغام رکھنے کی درخواست کریں۔ بھیجنے والا منظوری دیتا ہے۔';

  @override
  String get keepDuration7d => '7 دن';

  @override
  String get keepDuration30d => '30 دن';

  @override
  String get keepDurationForever => 'ہمیشہ';

  @override
  String get keepAskButton => 'رکھنے کی درخواست کریں';

  @override
  String keepAskedBySelf(String duration) {
    return 'آپ نے یہ پیغام $duration کے لیے رکھنے کی درخواست کی۔ بھیجنے والے کی منظوری کا انتظار ہے۔';
  }

  @override
  String keepAskedByOther(String who, String duration) {
    return '$who نے یہ پیغام $duration کے لیے رکھنے کی درخواست کی۔';
  }

  @override
  String get keepApprove => 'منظور کریں';

  @override
  String get keepDecline => 'انکار کریں';

  @override
  String get keepApproved => 'محفوظ';

  @override
  String get keepDeclined =>
      'رکھنے کی درخواست مسترد ہو گئی۔ پیغام ویسا ہی رہے گا۔';

  @override
  String get keepDisabled =>
      'اس چیٹ میں رکھنے کی درخواستیں بند ہیں۔ آپ چیٹ سیٹنگز میں اجازت دے سکتے ہیں۔';

  @override
  String get keepApprovedNote =>
      'محفوظ نقل دونوں طرف نشان زد ہوتی ہے اور وقت پورا ہونے پر بھی رہتی ہے۔';

  @override
  String get keepError => 'رکھنے کی درخواست محفوظ نہیں ہو سکی۔';

  @override
  String get keepOffline => 'آپ آف لائن ہیں۔ کنکشن آنے پر دوبارہ کوشش کریں۔';

  @override
  String get keepRequestLabel => 'رکھنے کی درخواست';

  @override
  String get keepWaitingShort => 'منظوری کا انتظار';

  @override
  String get linkTitle => 'پیغام کا لنک';

  @override
  String get linkBody =>
      'اس چیٹ میں ہر کوئی یہ لنک کھول سکتا ہے۔ رسائی نہ رکھنے والے کو سادہ اطلاع دکھتی ہے۔';

  @override
  String get linkCreateButton => 'لنک بنائیں';

  @override
  String get linkCopied => 'لنک کاپی ہو گیا';

  @override
  String get linkCopy => 'لنک کاپی کریں';

  @override
  String get linkError => 'لنک نہیں بن سکا۔';

  @override
  String get linkOffline => 'آپ آف لائن ہیں۔ کنکشن آنے پر دوبارہ کوشش کریں۔';

  @override
  String get linkNoAccessTitle => 'یہ لنک دستیاب نہیں';

  @override
  String get linkNoAccessBody =>
      'یہ لنک صرف اسی چیٹ کے لوگوں کے لیے نجی پیغامات کھولتا ہے۔ دیکھیں کہ آپ درست اکاؤنٹ میں سائن ان ہیں۔';

  @override
  String get linkOpenChats => 'چیٹس پر جائیں';

  @override
  String get linkOpening => 'لنک کھل رہا ہے…';

  @override
  String get linkLoadError => 'لنک چیک نہیں ہو سکا۔';

  @override
  String get linkRetry => 'دوبارہ کوشش کریں';

  @override
  String get linkReadyNote => 'رسائی نہ رکھنے والے کو سادہ اطلاع دکھتی ہے۔';

  @override
  String get keptBadge => 'محفوظ';

  @override
  String peekVoiceDuration(int seconds) {
    return 'وائس نوٹ، $seconds سیکنڈ';
  }

  @override
  String get collectionsTitle => 'محفوظ مجموعے';

  @override
  String get collectionsCreate => 'نیا مجموعہ';

  @override
  String get collectionsNameHint => 'مجموعے کا نام';

  @override
  String get collectionsCreateAction => 'بنائیں';

  @override
  String get collectionsEmpty =>
      'ابھی کوئی مجموعہ نہیں۔ اسٹار کردہ پیغامات اور محفوظ آئٹمز کے لیے ایک بنائیں۔';

  @override
  String get collectionsError => 'مجموعے لوڈ نہیں ہو سکے۔ دوبارہ کوشش کریں۔';

  @override
  String get collectionsOffline =>
      'آپ آف لائن ہیں۔ کنکشن آنے پر مجموعے دوبارہ لوڈ ہوں گے۔';

  @override
  String get collectionsRetry => 'دوبارہ کوشش کریں';

  @override
  String get collectionsReadOnly => 'شیئرڈ مجموعہ · صرف پڑھنے کے لیے';

  @override
  String get collectionsReadOnlyDenied =>
      'یہ شیئرڈ مجموعہ صرف پڑھنے کے لیے ہے۔';

  @override
  String get collectionsShare => 'چیٹ میں شیئر کریں';

  @override
  String get collectionsShareHint => 'چیٹ کا یوزر نیم';

  @override
  String get collectionsShared => 'صرف پڑھنے کا لنک چیٹ میں بھیج دیا گیا۔';

  @override
  String get collectionsEmptyShareError =>
      'شیئر کرنے سے پہلے کوئی آئٹم شامل کریں۔';

  @override
  String get collectionsExport => 'آف لائن ایکسپورٹ';

  @override
  String collectionsExported(String path) {
    return '$path پر ایکسپورٹ ہو گیا';
  }

  @override
  String get collectionsDelete => 'مجموعہ حذف کریں';

  @override
  String get collectionsRename => 'نام بدلیں';

  @override
  String get collectionsColor => 'رنگ';

  @override
  String get collectionsItemsEmpty =>
      'ابھی کوئی آئٹم نہیں۔ اسٹار کردہ پیغامات یا محفوظ آئٹمز شامل کریں۔';

  @override
  String get collectionsAddStarred => 'اسٹار کردہ پیغام شامل کریں';

  @override
  String get collectionsAddSaved => 'محفوظ آئٹم شامل کریں';

  @override
  String get collectionsItemUnavailable => 'دستیاب نہیں';

  @override
  String get collectionsReorderHint =>
      'ترتیب بدلنے کے لیے اوپر اور نیچے لے جائیں۔';

  @override
  String get collectionsMoveUp => 'اوپر لے جائیں';

  @override
  String get collectionsMoveDown => 'نیچے لے جائیں';

  @override
  String get collectionsRemoveItem => 'مجموعے سے ہٹائیں';

  @override
  String get collectionsNameRequired => 'مجموعے کا نام درج کریں۔';

  @override
  String collectionsItemCount(int count) {
    return 'آئٹمز: $count';
  }

  @override
  String get collectionsPermissionDenied => 'مجموعے اس وقت دستیاب نہیں۔';

  @override
  String get scheduledTitle => 'شیڈول اور بار بار';

  @override
  String get scheduledRepeatingSection => 'بار بار بھیجے جانے والے پیغامات';

  @override
  String get scheduledUpcomingSection => 'شیڈول شدہ پیغامات';

  @override
  String get scheduledEmpty => 'ابھی کوئی بار بار بھیجا جانے والا پیغام نہیں۔';

  @override
  String get scheduledError =>
      'بار بار والے پیغامات لوڈ نہیں ہو سکے۔ دوبارہ کوشش کریں۔';

  @override
  String get scheduledOffline =>
      'آپ آف لائن ہیں۔ کنکشن آنے پر پیغامات لوڈ ہوں گے۔';

  @override
  String get scheduledPermissionDenied =>
      'اس چیٹ کے لیے بار بار والے پیغامات دستیاب نہیں۔';

  @override
  String get scheduledRetry => 'دوبارہ کوشش کریں';

  @override
  String get scheduledNew => 'نیا بار بار والا پیغام';

  @override
  String get scheduledBodyHint => 'پیغام کا متن';

  @override
  String get scheduledDaily => 'روزانہ';

  @override
  String get scheduledWeekly => 'ہفتہ وار';

  @override
  String get scheduledMonthly => 'ماہانہ';

  @override
  String get scheduledEndNone => 'کوئی آخری تاریخ نہیں';

  @override
  String get scheduledEnd7Days => '7 دن جاری رکھیں';

  @override
  String get scheduledNextTimes => 'اگلے 3 بھیجنے کے اوقات';

  @override
  String get scheduledSkipNext => 'اگلا چھوڑ دیں';

  @override
  String get scheduledPause => 'روکیں';

  @override
  String get scheduledResume => 'جاری رکھیں';

  @override
  String get scheduledPausedBadge => 'رکا ہوا';

  @override
  String get scheduledEndedBadge => 'ختم شدہ';

  @override
  String get scheduledDelete => 'حذف کریں';

  @override
  String get scheduledSave => 'بار بار والا محفوظ کریں';

  @override
  String get scheduledBodyRequired => 'پیغام کا متن درج کریں۔';

  @override
  String get scheduledWeekday => 'ہفتے کا دن';

  @override
  String get scheduledDayOfMonth => 'مہینے کا دن';

  @override
  String get scheduledTime => 'وقت';

  @override
  String get scheduledEdit => 'تبدیل کریں';

  @override
  String get expressionsSheetTitle => 'ٹیکسٹ اسٹیکر اور ری ایکشنز';

  @override
  String get expressionsStickerSection => 'ٹیکسٹ اسٹیکر';

  @override
  String get expressionsStickerPhraseHint => 'مختصر جملہ';

  @override
  String get expressionsStickerPreview => 'لائیو پیش نظارہ';

  @override
  String get expressionsStickerSave => 'اسٹیکر محفوظ کریں';

  @override
  String get expressionsStickerSaved => 'اسٹیکر محفوظ ہو گیا۔';

  @override
  String get expressionsStickerSend => 'چیٹ میں بھیجیں';

  @override
  String get expressionsStickerFavourite => 'پسندیدہ میں شامل کریں';

  @override
  String get expressionsStickerUnfavourite => 'پسندیدہ سے ہٹائیں';

  @override
  String get expressionsStickerDelete => 'اسٹیکر حذف کریں';

  @override
  String get expressionsStickerStyle => 'انداز';

  @override
  String get expressionsStickerFavourites => 'پسندیدہ اسٹیکرز';

  @override
  String get expressionsStickerEmpty => 'ابھی کوئی محفوظ اسٹیکر نہیں۔';

  @override
  String get expressionsStickerPhraseRequired => 'مختصر جملہ درج کریں۔';

  @override
  String get expressionsError => 'اظہار لوڈ نہیں ہو سکے۔ دوبارہ کوشش کریں۔';

  @override
  String get expressionsRetry => 'دوبارہ کوشش کریں';

  @override
  String get expressionsReactionsSection => 'اپنی مرضی کے ری ایکشنز';

  @override
  String get expressionsReactionsHint =>
      'پسندیدہ میں شامل یا ہٹانے کے لیے ایموجی دبائیں۔';

  @override
  String get expressionsReactionFavourites => 'پسندیدہ ری ایکشنز';

  @override
  String get expressionsReactionAllowed => 'اس چیٹ میں اجازت شدہ';

  @override
  String get expressionsReactionAllowedDefault => 'ڈیفالٹ سیٹ استعمال کریں';

  @override
  String get expressionsReactionAllowedClear => 'تمام ری ایکشنز کی اجازت دیں';

  @override
  String get expressionsReactionSaved => 'پسندیدہ محفوظ ہو گئے۔';

  @override
  String expressionsReactionSticker(String phrase) {
    return 'اسٹیکر: $phrase';
  }

  @override
  String get expressionsOffline =>
      'آپ آف لائن ہیں۔ کنکشن آنے پر اسٹیکرز اور ری ایکشنز لوڈ ہوں گے۔';

  @override
  String get expressionsClose => 'بند کریں';

  @override
  String get sharedThemeTitle => 'شیئرڈ چیٹ تھیم';

  @override
  String get sharedThemeIntro =>
      'دونوں کو وہی وال پیپر، رنگ اور ببل انداز نظر آتا ہے جس پر رضامندی ہو۔ کوئی بھی اسے بند کر سکتا ہے۔';

  @override
  String get sharedThemeWallpaper => 'وال پیپر';

  @override
  String get sharedThemeAccent => 'رنگ';

  @override
  String get sharedThemeBubbleStyle => 'ببل کا انداز';

  @override
  String get sharedThemeBubbleRounded => 'گول';

  @override
  String get sharedThemeBubbleCompact => 'تنگ';

  @override
  String get sharedThemeBubblePill => 'گولی نما';

  @override
  String get sharedThemePropose => 'تھیم تجویز کریں';

  @override
  String get sharedThemePending => 'ان کے جواب کا انتظار';

  @override
  String get sharedThemeIncoming => 'انہوں نے تھیم تجویز کی';

  @override
  String get sharedThemeAccept => 'قبول کریں';

  @override
  String get sharedThemeDecline => 'مسترد کریں';

  @override
  String get sharedThemeSwitchOff => 'شیئرڈ تھیم بند کریں';

  @override
  String get sharedThemeSwitchedOff =>
      'شیئرڈ تھیم بند ہے۔ یہ چیٹ ڈیفالٹ تھیم استعمال کرتی ہے۔';

  @override
  String get sharedThemeOffMode => 'اس چیٹ کے لیے شیئرڈ تھیم تجاویز بند ہیں۔';

  @override
  String get sharedThemeMode => 'جب وہ تھیم تجویز کریں';

  @override
  String get sharedThemeModeAsk => 'مجھ سے پوچھیں';

  @override
  String get sharedThemeModeAuto => 'رابطوں سے خودکار قبول';

  @override
  String get sharedThemeModeOff => 'بند';

  @override
  String get sharedThemeError =>
      'شیئرڈ تھیم لوڈ نہیں ہو سکا۔ دوبارہ کوشش کریں۔';

  @override
  String get sharedThemeNotDecider =>
      'تھیم تجویز کرنے والا اسے قبول نہیں کر سکتا۔';

  @override
  String get sharedThemeSaved => 'تھیم لاگو ہو گئی۔';

  @override
  String get sharedThemeDeclinedMsg => 'تھیم مسترد ہو گئی۔';

  @override
  String get sharedThemeRetry => 'دوبارہ کوشش کریں';

  @override
  String get sharedThemeClose => 'بند کریں';

  @override
  String get chatFontNastaliq => 'نستعلیق پیغام انداز';

  @override
  String get chatFontScopeChat => 'یہ چیٹ';

  @override
  String get chatFontScopeGlobal => 'تمام چیٹس';

  @override
  String get nastaliqOff => 'بند';

  @override
  String get nastaliqUrdu => 'صرف اردو';

  @override
  String get nastaliqEverywhere => 'ہر جگہ';

  @override
  String get nastaliqFallbackNote =>
      'چھوٹا متن نستعلیق کے بجائے نسخ میں دکھتا ہے۔';

  @override
  String get reactionCustomFavourites => 'آپ کے پسندیدہ';

  @override
  String get chatMenuRepeating => 'بار بار والے پیغامات';

  @override
  String get chatMenuExpressions => 'ٹیکسٹ اسٹیکر اور ری ایکشنز';

  @override
  String get chatMenuSharedTheme => 'شیئرڈ چیٹ تھیم';

  @override
  String get chatListCollections => 'محفوظ مجموعے';

  @override
  String get collectionsSaveName => 'محفوظ کریں';

  @override
  String get collectionsEmptyTitle => 'ابھی کوئی مجموعہ نہیں';

  @override
  String get collectionsEmptyBody =>
      'ستارہ زدہ پیغامات اور محفوظ اشیاء کے لیے مجموعہ بنائیں۔';

  @override
  String get collectionsEdit => 'مجموعہ میں تبدیلی';

  @override
  String get collectionsNameLabel => 'نام';

  @override
  String get collectionsColorLabel => 'رنگ';

  @override
  String get collectionsSave => 'محفوظ کریں';

  @override
  String get collectionsNoItems => 'ابھی کوئی چیز نہیں';

  @override
  String get collectionsNoItemsBody =>
      'اس مجموعے میں ستارہ زدہ پیغامات اور محفوظ اشیاء شامل کریں۔';

  @override
  String get collectionsShareChat => 'چیٹ کا صارف نام';

  @override
  String get collectionsShareChatHint => 'چیٹ کا صارف نام لکھیں';

  @override
  String get collectionsShareDone => 'صرف پڑھنے کا لنک اس چیٹ کے لیے تیار ہے';

  @override
  String get scheduledEmptyTitle => 'کچھ شیڈول نہیں';

  @override
  String get scheduledEmptyBody =>
      'یہاں شامل کیے گئے بار بار بھیجنے والے پیغام اگلے اوقات کے ساتھ دکھتے ہیں۔';

  @override
  String get scheduledRepeatNone => 'بار بار نہیں';

  @override
  String get scheduledRepeatDaily => 'روزانہ';

  @override
  String get scheduledRepeatWeekly => 'ہفتہ وار';

  @override
  String get scheduledRepeatMonthly => 'ماہانہ';

  @override
  String get scheduledPaused => 'وقفے پر';

  @override
  String get scheduledBodyLabel => 'پیغام';

  @override
  String get scheduledNoEnd => 'کوئی آخری تاریخ نہیں';

  @override
  String get scheduledCreate => 'بار بار بھیجنے والا پیغام شامل کریں';

  @override
  String get expressionSheetTitle => 'متن اسٹیکرز اور ری ایکشنز';

  @override
  String get expressionError => 'اسٹیکرز اور ری ایکشنز لوڈ نہیں ہو سکے۔';

  @override
  String get expressionOffline =>
      'آپ آف لائن ہیں۔ کنکشن آنے پر دوبارہ کوشش کریں۔';

  @override
  String get stickerMakerTitle => 'متن اسٹیکر بنائیں';

  @override
  String get stickerPhraseLabel => 'جملہ';

  @override
  String get stickerPhraseHint => 'مختصر جملہ';

  @override
  String get stickerLivePreview => 'فوری جھلک';

  @override
  String get stickerStyleLabel => 'انداز';

  @override
  String get stickerSave => 'اسٹیکر محفوظ کریں';

  @override
  String get stickerFavourite => 'پسندیدہ';

  @override
  String get stickerFavourites => 'محفوظ پسندیدہ';

  @override
  String get reactionsTitle => 'اپنے ری ایکشنز';

  @override
  String get reactionAddLabel => 'ایموجی یا اسٹیکر';

  @override
  String get reactionAddHint => 'ایموجی لکھیں';

  @override
  String get reactionAddButton => 'ری ایکشن شامل کریں';

  @override
  String get reactionEmpty => 'ابھی کوئی اپنا ری ایکشن نہیں۔';

  @override
  String get reactionAllowedAll => 'اس چیٹ میں ہر ری ایکشن کی اجازت ہے';

  @override
  String get ste39Label => 'نستعلیق پیغام انداز';

  @override
  String get ste39Body =>
      'اردو متن نستعلیق میں دکھائیں۔ چھوٹا متن پڑھنے میں آسانی کے لیے نسخ میں رہتا ہے۔';

  @override
  String get nastaliqUrduOnly => 'صرف اردو';

  @override
  String get ste40Label => 'مشترکہ چیٹ تھیم';

  @override
  String get ste40Body =>
      'دونوں لوگ ایک ہی وال پیپر، رنگ اور ببل انداز دیکھتے ہیں۔ آپ میں سے کوئی بھی اسے بند کر سکتا ہے۔';

  @override
  String get sharedThemeBody =>
      'دونوں لوگ ایک ہی وال پیپر، رنگ اور ببل انداز دیکھتے ہیں۔ آپ میں سے کوئی بھی اسے بند کر سکتا ہے۔';

  @override
  String get sharedThemeConsentLabel => 'کون تجویز کر سکتا ہے';

  @override
  String get sharedThemeConsentAsk => 'پوچھیں';

  @override
  String get sharedThemeConsentAuto => 'رابطوں سے خود بخود قبول کریں';

  @override
  String get sharedThemeConsentOff => 'بند';

  @override
  String get sharedThemeWallpaperLabel => 'وال پیپر';

  @override
  String get sharedThemeAccentLabel => 'رنگ';

  @override
  String get sharedThemeBubbleLabel => 'ببل';

  @override
  String get sharedThemeWaitingOther => 'دوسرے شخص کا انتظار';

  @override
  String get sharedThemeAskedYou => 'دوسرے شخص نے مشترکہ تھیم تجویز کی';

  @override
  String get sharedThemeAccepted => 'تھیم قبول ہو گئی';

  @override
  String get sharedThemeDeclined => 'تھیم مسترد ہو گئی';

  @override
  String get sharedThemeOff => 'کوئی مشترکہ تھیم فعال نہیں';

  @override
  String get sharedThemeOffline =>
      'آپ آف لائن ہیں۔ کنکشن آنے پر دوبارہ کوشش کریں۔';

  @override
  String get chatMenuScheduled => 'شیڈول اور بار بار بھیجنے والے';

  @override
  String get chatMenuExpression => 'متن اسٹیکرز اور ری ایکشنز';

  @override
  String get chatMenuCollections => 'محفوظ مجموعے';

  @override
  String get stickerStyleClean => 'صاف';

  @override
  String get stickerStyleBold => 'موٹا';

  @override
  String get stickerStyleLight => 'ہلکا';

  @override
  String get stickerStyleItalic => 'ترچھا';

  @override
  String get stickerStyleCaps => 'بڑے حروف';

  @override
  String get stickerStyleWide => 'کشادہ';

  @override
  String get stickerStyleUnder => 'زیر خط';

  @override
  String get stickerStyleBoxed => 'ڈبے میں';

  @override
  String get stickerStyleBadge => 'بیج';

  @override
  String get stickerStyleMono => 'مونو';

  @override
  String get stickerStyleSerif => 'سیریف';

  @override
  String get stickerStyleHeavy => 'بھاری';

  @override
  String get stickerStyleNastaliq => 'نستعلیق';

  @override
  String get stickerStyleNastaliqBold => 'نستعلیق موٹا';

  @override
  String get stickerStyleNastaliqBoxed => 'نستعلیق ڈبہ';

  @override
  String get stickerStyleNastaliqBadge => 'نستعلیق بیج';

  @override
  String get stickerStyleNaskh => 'نسخ';

  @override
  String get stickerStyleNaskhBold => 'نسخ موٹا';

  @override
  String get stickerStyleNaskhBoxed => 'نسخ ڈبہ';

  @override
  String get stickerStyleNaskhBadge => 'نسخ بیج';

  @override
  String get stickerStyleUrduWide => 'اردو کشادہ';

  @override
  String get stickerStyleUrduUnder => 'اردو زیر خط';

  @override
  String get stickerStyleAir => 'ہوائی';

  @override
  String get stickerStylePunch => 'گھونسہ';

  @override
  String scheduledEndDays(int days) {
    return '$days دن میں ختم';
  }

  @override
  String sharedThemeActive(String wallpaper, String accent, String bubble) {
    return 'وال پیپر $wallpaper · رنگ $accent · بلبلے $bubble';
  }

  @override
  String reactionAllowed(String list) {
    return 'اس چیٹ میں اجازت: $list';
  }

  @override
  String get ste22Label => 'چیٹ لاک (ہلکا)';

  @override
  String get ste24Label => 'ذکر اور جوابات کا فلٹر';

  @override
  String get ste25Label => 'جواب درکار نشانات';

  @override
  String get ste43Label => 'غیر فعال چیٹس کو خودکار محفوظ کریں';

  @override
  String get chatCleanupTitle => 'صفائی کے اصول';

  @override
  String get chatCleanupOpen => 'صفائی کے اصول کھولیں';

  @override
  String get smartFoldersTitle => 'ہوشیار فولڈرز';

  @override
  String get smartFoldersCreate => 'نیا ہوشیار فولڈر';

  @override
  String get smartFoldersEmptyTitle => 'ابھی کوئی ہوشیار فولڈر نہیں';

  @override
  String get smartFoldersEmptyBody =>
      'ایسا فولڈر بنائیں جو اصولوں سے خود بھر جائے۔';

  @override
  String get smartFoldersError => 'ہوشیار فولڈرز لوڈ نہیں ہو سکے۔';

  @override
  String get smartFoldersDelete => 'ہوشیار فولڈر حذف کریں';

  @override
  String get smartFolderNameLabel => 'فولڈر کا نام';

  @override
  String get smartFolderNameHint => 'مثلاً خاندان سے نہ پڑھی';

  @override
  String get smartFolderSave => 'فولڈر محفوظ کریں';

  @override
  String get smartFolderCancel => 'منسوخ کریں';

  @override
  String get smartFolderMatchLabel => 'چیٹس کا موازنہ';

  @override
  String get smartFolderMatchAll => 'تمام اصول (اور)';

  @override
  String get smartFolderMatchAny => 'کوئی بھی اصول (یا)';

  @override
  String get smartFolderRuleLabel => 'اصول';

  @override
  String get smartFolderRulesEmpty => 'کم از کم ایک اصول منتخب کریں۔';

  @override
  String get smartFolderFieldUnread => 'نہ پڑھی';

  @override
  String get smartFolderFieldMentions => 'ذکر';

  @override
  String get smartFolderFieldGroups => 'گروپس';

  @override
  String get smartFolderFieldPeople => 'لوگ';

  @override
  String get smartFolderFieldLabels => 'لیبلز';

  @override
  String get smartFolderPinToday => 'آج میں لگائیں';

  @override
  String get smartFolderUnpinToday => 'آج سے ہٹائیں';

  @override
  String get smartFolderEdit => 'ہوشیار فولڈر میں ترمیم';

  @override
  String get smartFolderDelete => 'حذف کریں';

  @override
  String get cleanupAutoArchiveLabel => 'غیر فعال چیٹس خودکار محفوظ کریں';

  @override
  String get cleanupOff => 'بند';

  @override
  String get cleanupArchiveNow => 'غیر فعال چیٹس محفوظ کریں';

  @override
  String get cleanupMediaTitle => 'بڑا میڈیا';

  @override
  String get cleanupMediaBody => '25 ایم بی سے بڑے میڈیا صاف کرنے کی تجاویز۔';

  @override
  String get cleanupMediaClear => 'منتخب میڈیا صاف کریں';

  @override
  String get cleanupSuggestionsEmpty => 'صفائی کے لیے کچھ نہیں۔';

  @override
  String get cleanupUndo => 'واپس کریں';

  @override
  String get cleanupError => 'صفائی کے اصول لوڈ نہیں ہو سکے۔';

  @override
  String get cleanupInactiveChat => 'غیر فعال چیٹ';

  @override
  String get cleanupLargeMedia => 'بڑی فائل';

  @override
  String get mentionsRepliesTitle => 'ذکر اور جوابات';

  @override
  String get mentionsClear => 'پڑھا ہوا نشان زد کریں';

  @override
  String get mentionLabel => 'ذکر';

  @override
  String get replyLabel => 'جواب';

  @override
  String get mentionsEmpty => 'کوئی ذکر یا جواب منتظر نہیں۔';

  @override
  String get needsReplyTitle => 'جواب درکار';

  @override
  String get needsReplyMarker => 'جواب درکار';

  @override
  String get needsReplyQuick => 'فوری جواب';

  @override
  String get needsReplyQuickHint => 'فوری جواب لکھیں';

  @override
  String get needsReplySend => 'بھیجیں';

  @override
  String get needsReplyDue => 'آپ کے جواب کا انتظار';

  @override
  String get needsReplyToday => 'آج میں';

  @override
  String get needsReplyEmpty => 'کسی چیٹ کو جواب کی ضرورت نہیں۔';

  @override
  String get bulkSelectChats => 'چیٹس منتخب کریں';

  @override
  String get bulkDone => 'ہو گیا';

  @override
  String get bulkArchive => 'محفوظ کریں';

  @override
  String get bulkMute => 'خاموش کریں';

  @override
  String get bulkMarkRead => 'پڑھا ہوا نشان زد کریں';

  @override
  String get bulkMoveFolder => 'فولڈر میں منتقل کریں';

  @override
  String get bulkUndo => 'واپس کریں';

  @override
  String get bulkArchived => 'چیٹس محفوظ ہو گئیں';

  @override
  String get bulkUndone => 'عمل واپس ہو گیا';

  @override
  String get bulkLabel => 'لیبل';

  @override
  String get chatLockTitle => 'چیٹ لاک (ہلکا)';

  @override
  String get chatLockOff => 'بند';

  @override
  String get chatLockOn => 'چیٹ لاک کریں';

  @override
  String get chatLockIdleLabel => 'بایومیٹرکس کب پوچھیں';

  @override
  String get chatLockIdleNever => 'ہر بار کھولنے پر';

  @override
  String get chatLockNeutral => 'غیر جانبدار قطار دکھائیں';

  @override
  String get chatLockedRow => 'مقفل چیٹ';

  @override
  String get chatLockedBody => 'یہ چیٹ دیکھنے کے لیے کھولیں';

  @override
  String get chatLockUnlock => 'کھولیں';

  @override
  String smartFolderPreview(int count) {
    return '$count چیٹس ملتی ہیں';
  }

  @override
  String cleanupDays(int days) {
    return '$days دن';
  }

  @override
  String cleanupArchivedCount(int count) {
    return '$count چیٹس محفوظ کی گئیں';
  }

  @override
  String cleanupMediaCleared(int count) {
    return '$count اشیاء صاف کی گئیں';
  }

  @override
  String mentionsJump(int count) {
    return '$count منتظر';
  }

  @override
  String bulkBarTitle(int count) {
    return '$count منتخب';
  }

  @override
  String chatLockIdle(int minutes) {
    return '$minutes منٹ';
  }
}
