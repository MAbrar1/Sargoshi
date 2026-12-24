import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ur.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of SgLocalizations
/// returned by `SgLocalizations.of(context)`.
///
/// Applications need to include `SgLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: SgLocalizations.localizationsDelegates,
///   supportedLocales: SgLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the SgLocalizations.supportedLocales
/// property.
abstract class SgLocalizations {
  SgLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static SgLocalizations of(BuildContext context) {
    return Localizations.of<SgLocalizations>(context, SgLocalizations)!;
  }

  static const LocalizationsDelegate<SgLocalizations> delegate =
      _SgLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ur'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Sargoshi'**
  String get appTitle;

  /// No description provided for @contrastGuardAccentUnreachable.
  ///
  /// In en, this message translates to:
  /// **'The selected accent cannot reach 4.5:1 on this theme. Choose another accent.'**
  String get contrastGuardAccentUnreachable;

  /// No description provided for @contrastGuardAccentWhiteUnreachable.
  ///
  /// In en, this message translates to:
  /// **'The selected accent {accentId} cannot reach 4.5:1 with white text.'**
  String contrastGuardAccentWhiteUnreachable(String accentId);

  /// No description provided for @contrastGuardPairRefused.
  ///
  /// In en, this message translates to:
  /// **'Contrast {ratio}:1 is below the required {requiredRatio}:1. This colour pair is refused.'**
  String contrastGuardPairRefused(String ratio, String requiredRatio);

  /// No description provided for @contrastGuardThemeFails.
  ///
  /// In en, this message translates to:
  /// **'Theme {themeId} with accent {accentId} fails contrast. Choose another accent.'**
  String contrastGuardThemeFails(String themeId, String accentId);

  /// Message count with ICU plural forms.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No messages} =1{1 message} other{{count} messages}}'**
  String messageCount(int count);

  /// No description provided for @liteUiSettingLabel.
  ///
  /// In en, this message translates to:
  /// **'Lite UI'**
  String get liteUiSettingLabel;

  /// No description provided for @languageSettingLabel.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get languageSettingLabel;

  /// No description provided for @languageOptionSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageOptionSystem;

  /// No description provided for @languageOptionEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageOptionEnglish;

  /// No description provided for @languageOptionUrdu.
  ///
  /// In en, this message translates to:
  /// **'Urdu'**
  String get languageOptionUrdu;

  /// No description provided for @numberSettingLabel.
  ///
  /// In en, this message translates to:
  /// **'Numbers'**
  String get numberSettingLabel;

  /// No description provided for @numberOptionWestern.
  ///
  /// In en, this message translates to:
  /// **'Western'**
  String get numberOptionWestern;

  /// No description provided for @numberOptionEasternArabic.
  ///
  /// In en, this message translates to:
  /// **'Eastern Arabic'**
  String get numberOptionEasternArabic;

  /// No description provided for @groupLanguageAndRegion.
  ///
  /// In en, this message translates to:
  /// **'Language and region'**
  String get groupLanguageAndRegion;

  /// No description provided for @groupMediaAndStorage.
  ///
  /// In en, this message translates to:
  /// **'Media and storage'**
  String get groupMediaAndStorage;

  /// No description provided for @upgradeButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Upgrade'**
  String get upgradeButtonLabel;

  /// No description provided for @actionRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get actionRetry;

  /// No description provided for @actionReport.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get actionReport;

  /// No description provided for @errorBoundaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorBoundaryTitle;

  /// No description provided for @errorBoundaryMessage.
  ///
  /// In en, this message translates to:
  /// **'This part could not load. Your other data is safe. Try again or report the problem.'**
  String get errorBoundaryMessage;

  /// No description provided for @groupAdvancedAndAbout.
  ///
  /// In en, this message translates to:
  /// **'Advanced and About'**
  String get groupAdvancedAndAbout;

  /// No description provided for @databaseCheckSettingLabel.
  ///
  /// In en, this message translates to:
  /// **'Database check'**
  String get databaseCheckSettingLabel;

  /// No description provided for @databaseCheckOptionRunNow.
  ///
  /// In en, this message translates to:
  /// **'Run now'**
  String get databaseCheckOptionRunNow;

  /// No description provided for @databaseCheckOptionDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get databaseCheckOptionDaily;

  /// No description provided for @repairScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Database repair'**
  String get repairScreenTitle;

  /// No description provided for @repairIdle.
  ///
  /// In en, this message translates to:
  /// **'No database check is running'**
  String get repairIdle;

  /// No description provided for @repairChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the database'**
  String get repairChecking;

  /// No description provided for @repairHealthy.
  ///
  /// In en, this message translates to:
  /// **'The database is healthy'**
  String get repairHealthy;

  /// No description provided for @repairFailed.
  ///
  /// In en, this message translates to:
  /// **'The database could not be opened'**
  String get repairFailed;

  /// No description provided for @repairStepDetect.
  ///
  /// In en, this message translates to:
  /// **'Checking the database'**
  String get repairStepDetect;

  /// No description provided for @repairStepFindBackup.
  ///
  /// In en, this message translates to:
  /// **'Looking for the latest backup'**
  String get repairStepFindBackup;

  /// No description provided for @repairStepVerifyBackup.
  ///
  /// In en, this message translates to:
  /// **'Verifying the backup'**
  String get repairStepVerifyBackup;

  /// No description provided for @repairStepRestoreBackup.
  ///
  /// In en, this message translates to:
  /// **'Restoring from backup'**
  String get repairStepRestoreBackup;

  /// No description provided for @repairStepRebuild.
  ///
  /// In en, this message translates to:
  /// **'Rebuilding the database'**
  String get repairStepRebuild;

  /// No description provided for @repairStepVerify.
  ///
  /// In en, this message translates to:
  /// **'Verifying the restored database'**
  String get repairStepVerify;

  /// No description provided for @repairStepRecord.
  ///
  /// In en, this message translates to:
  /// **'Saving the repair report'**
  String get repairStepRecord;

  /// No description provided for @repairStepDone.
  ///
  /// In en, this message translates to:
  /// **'Repair finished'**
  String get repairStepDone;

  /// No description provided for @repairPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}% complete'**
  String repairPercent(int percent);

  /// No description provided for @repairDoneButton.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get repairDoneButton;

  /// No description provided for @repairRetryButton.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get repairRetryButton;

  /// No description provided for @repairRepairedFromBackup.
  ///
  /// In en, this message translates to:
  /// **'Restored from the latest backup'**
  String get repairRepairedFromBackup;

  /// No description provided for @repairRebuiltEmpty.
  ///
  /// In en, this message translates to:
  /// **'No usable backup was found. A new empty database was created.'**
  String get repairRebuiltEmpty;

  /// No description provided for @repairDetailCounts.
  ///
  /// In en, this message translates to:
  /// **'{chats} chats, {messages} messages and {outbox} queued messages were restored.'**
  String repairDetailCounts(int chats, int messages, int outbox);

  /// No description provided for @repairDetailSnapshot.
  ///
  /// In en, this message translates to:
  /// **'Backup saved {time}'**
  String repairDetailSnapshot(String time);

  /// No description provided for @repairDetailQuarantine.
  ///
  /// In en, this message translates to:
  /// **'The damaged file was kept as {name}'**
  String repairDetailQuarantine(String name);

  /// No description provided for @alr25Title.
  ///
  /// In en, this message translates to:
  /// **'Database repaired or check failed'**
  String get alr25Title;

  /// No description provided for @alr25Body.
  ///
  /// In en, this message translates to:
  /// **'Sargoshi repaired the local database. Your other data is safe. Review what changed and check the backup.'**
  String get alr25Body;

  /// No description provided for @alr25SeeWhatChanged.
  ///
  /// In en, this message translates to:
  /// **'See what changed'**
  String get alr25SeeWhatChanged;

  /// No description provided for @alr25RunBackupCheck.
  ///
  /// In en, this message translates to:
  /// **'Run backup check'**
  String get alr25RunBackupCheck;

  /// No description provided for @alr25Dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get alr25Dismiss;

  /// No description provided for @alr25BackupCheckOk.
  ///
  /// In en, this message translates to:
  /// **'Backup check passed.'**
  String get alr25BackupCheckOk;

  /// No description provided for @alr25BackupCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'No usable backup was found.'**
  String get alr25BackupCheckFailed;

  /// No description provided for @securityCentreTitle.
  ///
  /// In en, this message translates to:
  /// **'Security centre'**
  String get securityCentreTitle;

  /// No description provided for @securityCentreEmpty.
  ///
  /// In en, this message translates to:
  /// **'No security alerts'**
  String get securityCentreEmpty;

  /// No description provided for @securityCentreLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading security alerts'**
  String get securityCentreLoading;

  /// No description provided for @securityCentreLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Security alerts could not be loaded.'**
  String get securityCentreLoadFailed;

  /// No description provided for @securityCentreGenericAlertTitle.
  ///
  /// In en, this message translates to:
  /// **'{alertId} alert'**
  String securityCentreGenericAlertTitle(String alertId);

  /// No description provided for @securityCentreGenericAlertBody.
  ///
  /// In en, this message translates to:
  /// **'Sargoshi recorded a security event for this device.'**
  String get securityCentreGenericAlertBody;

  /// No description provided for @securityAlertTime.
  ///
  /// In en, this message translates to:
  /// **'Recorded {time}'**
  String securityAlertTime(String time);

  /// No description provided for @alr24Title.
  ///
  /// In en, this message translates to:
  /// **'Safe mode started after repeated crashes'**
  String get alr24Title;

  /// No description provided for @alr24Body.
  ///
  /// In en, this message translates to:
  /// **'Sargoshi started in Safe mode with extras off. Your messages are still readable. Export diagnostics or restart normally.'**
  String get alr24Body;

  /// No description provided for @alr24ExportDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Export diagnostics'**
  String get alr24ExportDiagnostics;

  /// No description provided for @alr24RestartNormally.
  ///
  /// In en, this message translates to:
  /// **'Restart normally'**
  String get alr24RestartNormally;

  /// No description provided for @safeModeScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Safe mode'**
  String get safeModeScreenTitle;

  /// No description provided for @safeModeDescription.
  ///
  /// In en, this message translates to:
  /// **'Sargoshi detected repeated crashes. Extras stay off so your chats remain readable.'**
  String get safeModeDescription;

  /// No description provided for @safeModeCrashes.
  ///
  /// In en, this message translates to:
  /// **'Recent crashes: {count}'**
  String safeModeCrashes(int count);

  /// No description provided for @safeModeDatabaseOk.
  ///
  /// In en, this message translates to:
  /// **'Database check: healthy'**
  String get safeModeDatabaseOk;

  /// No description provided for @safeModeDatabaseFailed.
  ///
  /// In en, this message translates to:
  /// **'Database check: failed'**
  String get safeModeDatabaseFailed;

  /// No description provided for @safeModeDiagnosticsReady.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics bundle ready ({bytes} bytes).'**
  String safeModeDiagnosticsReady(int bytes);

  /// No description provided for @safeModeDiagnosticsFailed.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics could not be exported.'**
  String get safeModeDiagnosticsFailed;

  /// No description provided for @safeModeRestartDone.
  ///
  /// In en, this message translates to:
  /// **'Crash history cleared. Sargoshi will start normally next time.'**
  String get safeModeRestartDone;

  /// No description provided for @stn14Label.
  ///
  /// In en, this message translates to:
  /// **'Safe mode'**
  String get stn14Label;

  /// No description provided for @stn14RestartInSafeMode.
  ///
  /// In en, this message translates to:
  /// **'Restart in Safe mode'**
  String get stn14RestartInSafeMode;
}

class _SgLocalizationsDelegate extends LocalizationsDelegate<SgLocalizations> {
  const _SgLocalizationsDelegate();

  @override
  Future<SgLocalizations> load(Locale locale) {
    return SynchronousFuture<SgLocalizations>(lookupSgLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ur'].contains(locale.languageCode);

  @override
  bool shouldReload(_SgLocalizationsDelegate old) => false;
}

SgLocalizations lookupSgLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return SgLocalizationsEn();
    case 'ur':
      return SgLocalizationsUr();
  }

  throw FlutterError(
    'SgLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
