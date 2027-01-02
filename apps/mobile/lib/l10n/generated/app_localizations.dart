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

  /// No description provided for @signupTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get signupTitle;

  /// No description provided for @signupWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Sargoshi'**
  String get signupWelcomeTitle;

  /// No description provided for @signupWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Private chats, made for slow networks.'**
  String get signupWelcomeBody;

  /// No description provided for @signupMethodPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get signupMethodPhone;

  /// No description provided for @signupMethodEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get signupMethodEmail;

  /// No description provided for @signupPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get signupPhoneLabel;

  /// No description provided for @signupPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'+923001234567'**
  String get signupPhoneHint;

  /// No description provided for @signupEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get signupEmailLabel;

  /// No description provided for @signupEmailHint.
  ///
  /// In en, this message translates to:
  /// **'name@example.com'**
  String get signupEmailHint;

  /// No description provided for @signupIdentifierInvalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a phone number in international format, for example +923001234567.'**
  String get signupIdentifierInvalidPhone;

  /// No description provided for @signupIdentifierInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get signupIdentifierInvalidEmail;

  /// No description provided for @signupIdentifierEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number or email to start'**
  String get signupIdentifierEmptyTitle;

  /// No description provided for @signupIdentifierEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'We will send you a 6-digit code.'**
  String get signupIdentifierEmptyBody;

  /// No description provided for @signupSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get signupSendCode;

  /// No description provided for @signupSendCodeEmail.
  ///
  /// In en, this message translates to:
  /// **'Email me the code'**
  String get signupSendCodeEmail;

  /// No description provided for @signupSendCodeVoice.
  ///
  /// In en, this message translates to:
  /// **'Call me with the code'**
  String get signupSendCodeVoice;

  /// No description provided for @signupVoiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice calls are not available right now. Try SMS instead.'**
  String get signupVoiceUnavailable;

  /// No description provided for @signupLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get signupLoading;

  /// No description provided for @signupErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get signupErrorTitle;

  /// No description provided for @signupErrorSend.
  ///
  /// In en, this message translates to:
  /// **'The code could not be sent.'**
  String get signupErrorSend;

  /// No description provided for @signupErrorVerify.
  ///
  /// In en, this message translates to:
  /// **'The code could not be checked.'**
  String get signupErrorVerify;

  /// No description provided for @signupErrorRegister.
  ///
  /// In en, this message translates to:
  /// **'The account could not be created.'**
  String get signupErrorRegister;

  /// No description provided for @signupErrorAge.
  ///
  /// In en, this message translates to:
  /// **'Your age band could not be saved.'**
  String get signupErrorAge;

  /// No description provided for @signupRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait a little and try again.'**
  String get signupRateLimited;

  /// No description provided for @signupServerError.
  ///
  /// In en, this message translates to:
  /// **'The server is busy. Try again.'**
  String get signupServerError;

  /// No description provided for @signupOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'You are offline'**
  String get signupOfflineTitle;

  /// No description provided for @signupOffline.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get signupOffline;

  /// No description provided for @signupPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Permission denied'**
  String get signupPermissionTitle;

  /// No description provided for @signupPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Check network access for Sargoshi and try again.'**
  String get signupPermissionDenied;

  /// No description provided for @signupRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get signupRetry;

  /// No description provided for @signupContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get signupContinue;

  /// No description provided for @signupCodeSentSms.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code by SMS to {contact}.'**
  String signupCodeSentSms(String contact);

  /// No description provided for @signupCodeSentEmail.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code by email to {contact}.'**
  String signupCodeSentEmail(String contact);

  /// No description provided for @signupCodeSentVoice.
  ///
  /// In en, this message translates to:
  /// **'We are calling {contact} with your 6-digit code.'**
  String signupCodeSentVoice(String contact);

  /// No description provided for @signupVerifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your code'**
  String get signupVerifyTitle;

  /// No description provided for @signupVerifyLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get signupVerifyLabel;

  /// No description provided for @signupVerifyHint.
  ///
  /// In en, this message translates to:
  /// **'123456'**
  String get signupVerifyHint;

  /// No description provided for @signupVerifyButton.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get signupVerifyButton;

  /// No description provided for @signupCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'That code is not correct or has expired. Check the code and try again.'**
  String get signupCodeInvalid;

  /// No description provided for @signupResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds} s'**
  String signupResendIn(int seconds);

  /// No description provided for @signupResendCode.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get signupResendCode;

  /// No description provided for @signupCodeAutofilled.
  ///
  /// In en, this message translates to:
  /// **'Code filled from the SMS.'**
  String get signupCodeAutofilled;

  /// No description provided for @signupChangeIdentifier.
  ///
  /// In en, this message translates to:
  /// **'Use another phone or email'**
  String get signupChangeIdentifier;

  /// No description provided for @signupCodeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'The code has not arrived yet'**
  String get signupCodeEmptyTitle;

  /// No description provided for @signupCodeEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Check your connection, then resend the code.'**
  String get signupCodeEmptyBody;

  /// No description provided for @signupUsernameTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a username'**
  String get signupUsernameTitle;

  /// No description provided for @signupUsernameBody.
  ///
  /// In en, this message translates to:
  /// **'Usernames are lowercase, 3 to 32 characters, using letters, numbers and underscores.'**
  String get signupUsernameBody;

  /// No description provided for @signupUsernameEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a username to continue'**
  String get signupUsernameEmptyTitle;

  /// No description provided for @signupUsernameLabel.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get signupUsernameLabel;

  /// No description provided for @signupUsernameHint.
  ///
  /// In en, this message translates to:
  /// **'your_name'**
  String get signupUsernameHint;

  /// No description provided for @signupUsernameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use 3 to 32 lowercase letters, numbers or underscores, starting with a letter.'**
  String get signupUsernameInvalid;

  /// No description provided for @signupUsernameReserved.
  ///
  /// In en, this message translates to:
  /// **'That username is reserved. Try another.'**
  String get signupUsernameReserved;

  /// No description provided for @signupUsernameTaken.
  ///
  /// In en, this message translates to:
  /// **'That username is taken. Try another.'**
  String get signupUsernameTaken;

  /// No description provided for @signupRegisterButton.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get signupRegisterButton;

  /// No description provided for @signupIdentifierInUse.
  ///
  /// In en, this message translates to:
  /// **'This phone or email already has an account on this server.'**
  String get signupIdentifierInUse;

  /// No description provided for @signupAgeTitle.
  ///
  /// In en, this message translates to:
  /// **'Your age'**
  String get signupAgeTitle;

  /// No description provided for @signupAgeBody.
  ///
  /// In en, this message translates to:
  /// **'Choose your date of birth. We do not ask for an ID and we do not upload your date of birth.'**
  String get signupAgeBody;

  /// No description provided for @signupAgeDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get signupAgeDay;

  /// No description provided for @signupAgeMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get signupAgeMonth;

  /// No description provided for @signupAgeYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get signupAgeYear;

  /// No description provided for @signupMonth1.
  ///
  /// In en, this message translates to:
  /// **'January'**
  String get signupMonth1;

  /// No description provided for @signupMonth2.
  ///
  /// In en, this message translates to:
  /// **'February'**
  String get signupMonth2;

  /// No description provided for @signupMonth3.
  ///
  /// In en, this message translates to:
  /// **'March'**
  String get signupMonth3;

  /// No description provided for @signupMonth4.
  ///
  /// In en, this message translates to:
  /// **'April'**
  String get signupMonth4;

  /// No description provided for @signupMonth5.
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get signupMonth5;

  /// No description provided for @signupMonth6.
  ///
  /// In en, this message translates to:
  /// **'June'**
  String get signupMonth6;

  /// No description provided for @signupMonth7.
  ///
  /// In en, this message translates to:
  /// **'July'**
  String get signupMonth7;

  /// No description provided for @signupMonth8.
  ///
  /// In en, this message translates to:
  /// **'August'**
  String get signupMonth8;

  /// No description provided for @signupMonth9.
  ///
  /// In en, this message translates to:
  /// **'September'**
  String get signupMonth9;

  /// No description provided for @signupMonth10.
  ///
  /// In en, this message translates to:
  /// **'October'**
  String get signupMonth10;

  /// No description provided for @signupMonth11.
  ///
  /// In en, this message translates to:
  /// **'November'**
  String get signupMonth11;

  /// No description provided for @signupMonth12.
  ///
  /// In en, this message translates to:
  /// **'December'**
  String get signupMonth12;

  /// No description provided for @signupAgeBandUnder13.
  ///
  /// In en, this message translates to:
  /// **'Under 13'**
  String get signupAgeBandUnder13;

  /// No description provided for @signupAgeBand13to15.
  ///
  /// In en, this message translates to:
  /// **'13 to 15'**
  String get signupAgeBand13to15;

  /// No description provided for @signupAgeBand16over.
  ///
  /// In en, this message translates to:
  /// **'16 or older'**
  String get signupAgeBand16over;

  /// No description provided for @signupAgeSelected.
  ///
  /// In en, this message translates to:
  /// **'Date of birth: {day} {month} {year}'**
  String signupAgeSelected(int day, String month, int year);

  /// No description provided for @signupAgeDefaultsTitle.
  ///
  /// In en, this message translates to:
  /// **'Defaults for {band}'**
  String signupAgeDefaultsTitle(String band);

  /// No description provided for @signupAgeDefaultsUnder13.
  ///
  /// In en, this message translates to:
  /// **'A parent manages this account. Messages from contacts only. Group invites from contacts only. The child sees these rules. Parents cannot read messages.'**
  String get signupAgeDefaultsUnder13;

  /// No description provided for @signupAgeDefaults13to15.
  ///
  /// In en, this message translates to:
  /// **'Messages from contacts only. Group invites from contacts only. Username discovery is off.'**
  String get signupAgeDefaults13to15;

  /// No description provided for @signupAgeDefaults16over.
  ///
  /// In en, this message translates to:
  /// **'Standard privacy defaults. You can change them later in Settings.'**
  String get signupAgeDefaults16over;

  /// No description provided for @signupParentRouteTitle.
  ///
  /// In en, this message translates to:
  /// **'Parent-managed accounts'**
  String get signupParentRouteTitle;

  /// No description provided for @signupParentRouteBody.
  ///
  /// In en, this message translates to:
  /// **'A parent-managed account is set up with a parent\'s account. Parents control who can contact the child and which groups the child can join. The child sees these rules, there is no hidden mode, and parents cannot read messages.'**
  String get signupParentRouteBody;

  /// No description provided for @signupAgeSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save age band'**
  String get signupAgeSaveButton;

  /// No description provided for @signupAgeSaved.
  ///
  /// In en, this message translates to:
  /// **'Age band saved.'**
  String get signupAgeSaved;

  /// No description provided for @signupAgeLocked.
  ///
  /// In en, this message translates to:
  /// **'Your age band is already saved and cannot be changed.'**
  String get signupAgeLocked;

  /// No description provided for @signupInvalidAgeBand.
  ///
  /// In en, this message translates to:
  /// **'That age band is not valid.'**
  String get signupInvalidAgeBand;

  /// No description provided for @stc15Label.
  ///
  /// In en, this message translates to:
  /// **'Date of birth and age settings'**
  String get stc15Label;

  /// No description provided for @signupAgeProfileRow.
  ///
  /// In en, this message translates to:
  /// **'Date of birth: {date}, age band: {band}'**
  String signupAgeProfileRow(String date, String band);

  /// No description provided for @signupAgeDone.
  ///
  /// In en, this message translates to:
  /// **'Continue to Sargoshi'**
  String get signupAgeDone;

  /// No description provided for @signupAgePickerDay.
  ///
  /// In en, this message translates to:
  /// **'Choose the day of birth'**
  String get signupAgePickerDay;

  /// No description provided for @signupAgePickerMonth.
  ///
  /// In en, this message translates to:
  /// **'Choose the month of birth'**
  String get signupAgePickerMonth;

  /// No description provided for @signupAgePickerYear.
  ///
  /// In en, this message translates to:
  /// **'Choose the year of birth'**
  String get signupAgePickerYear;

  /// No description provided for @signupAgeNoId.
  ///
  /// In en, this message translates to:
  /// **'We do not ask for an ID or any document.'**
  String get signupAgeNoId;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonRetry;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get commonEveryone;

  /// No description provided for @commonContacts.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get commonContacts;

  /// No description provided for @commonNobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody'**
  String get commonNobody;

  /// No description provided for @homeWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Sargoshi'**
  String get homeWelcomeTitle;

  /// No description provided for @homeWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Create your account to start a private conversation.'**
  String get homeWelcomeBody;

  /// No description provided for @homeCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get homeCreateAccount;

  /// No description provided for @homeAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Your account'**
  String get homeAccountTitle;

  /// No description provided for @homeProfileEntry.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get homeProfileEntry;

  /// No description provided for @homeUsernameEntry.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get homeUsernameEntry;

  /// No description provided for @homeCardEntry.
  ///
  /// In en, this message translates to:
  /// **'Profile card'**
  String get homeCardEntry;

  /// No description provided for @homeStatusSet.
  ///
  /// In en, this message translates to:
  /// **'Set status'**
  String get homeStatusSet;

  /// No description provided for @homeAccountError.
  ///
  /// In en, this message translates to:
  /// **'Could not load your account.'**
  String get homeAccountError;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profilePhotoPick.
  ///
  /// In en, this message translates to:
  /// **'Choose photo'**
  String get profilePhotoPick;

  /// No description provided for @profilePhotoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get profilePhotoRemove;

  /// No description provided for @profilePhotoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That photo is too large. Choose one under 2 MB.'**
  String get profilePhotoTooLarge;

  /// No description provided for @profileDisplayName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get profileDisplayName;

  /// No description provided for @profileBio.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get profileBio;

  /// No description provided for @profileBioHint.
  ///
  /// In en, this message translates to:
  /// **'Tell people a little about yourself'**
  String get profileBioHint;

  /// No description provided for @profilePhotoVisibility.
  ///
  /// In en, this message translates to:
  /// **'Who can see your photo'**
  String get profilePhotoVisibility;

  /// No description provided for @profileNameVisibility.
  ///
  /// In en, this message translates to:
  /// **'Who can see your name'**
  String get profileNameVisibility;

  /// No description provided for @profileBioVisibility.
  ///
  /// In en, this message translates to:
  /// **'Who can see your bio'**
  String get profileBioVisibility;

  /// No description provided for @profileAudioVisibility.
  ///
  /// In en, this message translates to:
  /// **'Who can hear your name'**
  String get profileAudioVisibility;

  /// No description provided for @profileAudioTitle.
  ///
  /// In en, this message translates to:
  /// **'Name pronunciation'**
  String get profileAudioTitle;

  /// No description provided for @profileAudioRecord.
  ///
  /// In en, this message translates to:
  /// **'Record pronunciation'**
  String get profileAudioRecord;

  /// No description provided for @profileAudioStop.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get profileAudioStop;

  /// No description provided for @profileAudioPlay.
  ///
  /// In en, this message translates to:
  /// **'Play pronunciation'**
  String get profileAudioPlay;

  /// No description provided for @profileAudioStopPlay.
  ///
  /// In en, this message translates to:
  /// **'Stop audio'**
  String get profileAudioStopPlay;

  /// No description provided for @profileAudioDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete pronunciation'**
  String get profileAudioDelete;

  /// No description provided for @profileAudioRecorded.
  ///
  /// In en, this message translates to:
  /// **'Pronunciation saved on this device.'**
  String get profileAudioRecorded;

  /// No description provided for @profileAudioPermission.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission is needed to record your name.'**
  String get profileAudioPermission;

  /// No description provided for @profilePreview.
  ///
  /// In en, this message translates to:
  /// **'Preview as'**
  String get profilePreview;

  /// No description provided for @profilePreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'What others see'**
  String get profilePreviewTitle;

  /// No description provided for @profilePreviewHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden for this audience'**
  String get profilePreviewHidden;

  /// No description provided for @profileSave.
  ///
  /// In en, this message translates to:
  /// **'Save profile'**
  String get profileSave;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved.'**
  String get profileSaved;

  /// No description provided for @profileNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter a name up to 64 characters.'**
  String get profileNameError;

  /// No description provided for @profileBioError.
  ///
  /// In en, this message translates to:
  /// **'Keep your bio under 160 characters.'**
  String get profileBioError;

  /// No description provided for @profileCardLink.
  ///
  /// In en, this message translates to:
  /// **'Profile card and links'**
  String get profileCardLink;

  /// No description provided for @profileUsernameLink.
  ///
  /// In en, this message translates to:
  /// **'Change username'**
  String get profileUsernameLink;

  /// No description provided for @profileEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No account yet'**
  String get profileEmptyTitle;

  /// No description provided for @profileEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create an account first to edit your profile.'**
  String get profileEmptyBody;

  /// No description provided for @profilePermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow access to your account to edit this profile.'**
  String get profilePermissionDenied;

  /// No description provided for @usernameTitle.
  ///
  /// In en, this message translates to:
  /// **'Change username'**
  String get usernameTitle;

  /// No description provided for @usernameCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current username'**
  String get usernameCurrent;

  /// No description provided for @usernameNew.
  ///
  /// In en, this message translates to:
  /// **'New username'**
  String get usernameNew;

  /// No description provided for @usernameHint.
  ///
  /// In en, this message translates to:
  /// **'3 to 32 letters, numbers or underscores'**
  String get usernameHint;

  /// No description provided for @usernameCheck.
  ///
  /// In en, this message translates to:
  /// **'Check availability'**
  String get usernameCheck;

  /// No description provided for @usernameAvailable.
  ///
  /// In en, this message translates to:
  /// **'That username is available.'**
  String get usernameAvailable;

  /// No description provided for @usernameReclaimable.
  ///
  /// In en, this message translates to:
  /// **'This was your old username and is still reserved for you.'**
  String get usernameReclaimable;

  /// No description provided for @usernameTaken.
  ///
  /// In en, this message translates to:
  /// **'That username is taken. Try another.'**
  String get usernameTaken;

  /// No description provided for @usernameReserved.
  ///
  /// In en, this message translates to:
  /// **'That username is reserved. Try another.'**
  String get usernameReserved;

  /// No description provided for @usernameBurner.
  ///
  /// In en, this message translates to:
  /// **'That username cannot be used. Try another.'**
  String get usernameBurner;

  /// No description provided for @usernameSame.
  ///
  /// In en, this message translates to:
  /// **'That is already your username.'**
  String get usernameSame;

  /// No description provided for @usernameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use 3 to 32 lowercase letters, numbers or underscores, starting with a letter. Reserved names are blocked.'**
  String get usernameInvalid;

  /// No description provided for @usernameCooldown.
  ///
  /// In en, this message translates to:
  /// **'You can change your username again on {date}.'**
  String usernameCooldown(String date);

  /// No description provided for @usernameCooldownActive.
  ///
  /// In en, this message translates to:
  /// **'Username change is on cooldown.'**
  String get usernameCooldownActive;

  /// No description provided for @usernameOldReserved.
  ///
  /// In en, this message translates to:
  /// **'Your old username @{username} is reserved for you until {date}.'**
  String usernameOldReserved(String username, String date);

  /// No description provided for @usernameChange.
  ///
  /// In en, this message translates to:
  /// **'Change username'**
  String get usernameChange;

  /// No description provided for @usernameChanged.
  ///
  /// In en, this message translates to:
  /// **'Username changed.'**
  String get usernameChanged;

  /// No description provided for @usernameLookalikeTitle.
  ///
  /// In en, this message translates to:
  /// **'This looks like another name'**
  String get usernameLookalikeTitle;

  /// No description provided for @usernameLookalikeCurrent.
  ///
  /// In en, this message translates to:
  /// **'Looks like your current username @{username}.'**
  String usernameLookalikeCurrent(String username);

  /// No description provided for @usernameLookalikeReserved.
  ///
  /// In en, this message translates to:
  /// **'Looks like your reserved username @{username}.'**
  String usernameLookalikeReserved(String username);

  /// No description provided for @usernameLookalikeDisplay.
  ///
  /// In en, this message translates to:
  /// **'Looks like your display name {name}.'**
  String usernameLookalikeDisplay(String name);

  /// No description provided for @usernameCooldownError.
  ///
  /// In en, this message translates to:
  /// **'Username change is locked for {days} days.'**
  String usernameCooldownError(String days);

  /// No description provided for @usernameError.
  ///
  /// In en, this message translates to:
  /// **'Could not check the username. Try again.'**
  String get usernameError;

  /// No description provided for @usernameEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No account yet'**
  String get usernameEmptyTitle;

  /// No description provided for @usernameEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create an account first to choose a username.'**
  String get usernameEmptyBody;

  /// No description provided for @statusTitle.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get statusTitle;

  /// No description provided for @statusEmpty.
  ///
  /// In en, this message translates to:
  /// **'No status set.'**
  String get statusEmpty;

  /// No description provided for @statusEmoji.
  ///
  /// In en, this message translates to:
  /// **'Emoji'**
  String get statusEmoji;

  /// No description provided for @statusText.
  ///
  /// In en, this message translates to:
  /// **'Status text'**
  String get statusText;

  /// No description provided for @statusTextError.
  ///
  /// In en, this message translates to:
  /// **'Write a short status first.'**
  String get statusTextError;

  /// No description provided for @statusDuration.
  ///
  /// In en, this message translates to:
  /// **'Clear after'**
  String get statusDuration;

  /// No description provided for @statusDuration30m.
  ///
  /// In en, this message translates to:
  /// **'30 minutes'**
  String get statusDuration30m;

  /// No description provided for @statusDuration1h.
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get statusDuration1h;

  /// No description provided for @statusDuration4h.
  ///
  /// In en, this message translates to:
  /// **'4 hours'**
  String get statusDuration4h;

  /// No description provided for @statusDuration8h.
  ///
  /// In en, this message translates to:
  /// **'8 hours'**
  String get statusDuration8h;

  /// No description provided for @statusDurationNone.
  ///
  /// In en, this message translates to:
  /// **'No end'**
  String get statusDurationNone;

  /// No description provided for @statusAudience.
  ///
  /// In en, this message translates to:
  /// **'Who can see your status'**
  String get statusAudience;

  /// No description provided for @statusPresetWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get statusPresetWork;

  /// No description provided for @statusPresetPraying.
  ///
  /// In en, this message translates to:
  /// **'Praying'**
  String get statusPresetPraying;

  /// No description provided for @statusPresetDriving.
  ///
  /// In en, this message translates to:
  /// **'Driving'**
  String get statusPresetDriving;

  /// No description provided for @statusPresetAway.
  ///
  /// In en, this message translates to:
  /// **'Away'**
  String get statusPresetAway;

  /// No description provided for @statusSave.
  ///
  /// In en, this message translates to:
  /// **'Save status'**
  String get statusSave;

  /// No description provided for @statusSaved.
  ///
  /// In en, this message translates to:
  /// **'Status saved.'**
  String get statusSaved;

  /// No description provided for @statusClear.
  ///
  /// In en, this message translates to:
  /// **'Clear status'**
  String get statusClear;

  /// No description provided for @statusCleared.
  ///
  /// In en, this message translates to:
  /// **'Status cleared.'**
  String get statusCleared;

  /// No description provided for @statusError.
  ///
  /// In en, this message translates to:
  /// **'Could not save the status. Try again.'**
  String get statusError;

  /// No description provided for @statusEndsAt.
  ///
  /// In en, this message translates to:
  /// **'Ends {date}'**
  String statusEndsAt(String date);

  /// No description provided for @cardTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile card'**
  String get cardTitle;

  /// No description provided for @cardStyle.
  ///
  /// In en, this message translates to:
  /// **'Card style'**
  String get cardStyle;

  /// No description provided for @cardStyleLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get cardStyleLight;

  /// No description provided for @cardStyleDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get cardStyleDark;

  /// No description provided for @cardStylePrint.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get cardStylePrint;

  /// No description provided for @cardBanner.
  ///
  /// In en, this message translates to:
  /// **'Banner'**
  String get cardBanner;

  /// No description provided for @cardBannerDawn.
  ///
  /// In en, this message translates to:
  /// **'Dawn'**
  String get cardBannerDawn;

  /// No description provided for @cardBannerVault.
  ///
  /// In en, this message translates to:
  /// **'Vault'**
  String get cardBannerVault;

  /// No description provided for @cardBannerSubtle.
  ///
  /// In en, this message translates to:
  /// **'Subtle'**
  String get cardBannerSubtle;

  /// No description provided for @cardBannerSolid.
  ///
  /// In en, this message translates to:
  /// **'Solid'**
  String get cardBannerSolid;

  /// No description provided for @cardAccent.
  ///
  /// In en, this message translates to:
  /// **'Accent'**
  String get cardAccent;

  /// No description provided for @cardLinksTitle.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get cardLinksTitle;

  /// No description provided for @cardAddLink.
  ///
  /// In en, this message translates to:
  /// **'Add link'**
  String get cardAddLink;

  /// No description provided for @cardLinkLabel.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get cardLinkLabel;

  /// No description provided for @cardLinkUrl.
  ///
  /// In en, this message translates to:
  /// **'Link address'**
  String get cardLinkUrl;

  /// No description provided for @cardRemoveLink.
  ///
  /// In en, this message translates to:
  /// **'Remove link'**
  String get cardRemoveLink;

  /// No description provided for @cardLinksError.
  ///
  /// In en, this message translates to:
  /// **'Each link needs a label and an http or https address. Up to 5 links.'**
  String get cardLinksError;

  /// No description provided for @cardAudience.
  ///
  /// In en, this message translates to:
  /// **'Preview as'**
  String get cardAudience;

  /// No description provided for @cardSave.
  ///
  /// In en, this message translates to:
  /// **'Save profile card'**
  String get cardSave;

  /// No description provided for @cardSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile card saved.'**
  String get cardSaved;

  /// No description provided for @cardSaveImage.
  ///
  /// In en, this message translates to:
  /// **'Save image'**
  String get cardSaveImage;

  /// No description provided for @cardShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get cardShare;

  /// No description provided for @cardPrint.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get cardPrint;

  /// No description provided for @cardImageSaved.
  ///
  /// In en, this message translates to:
  /// **'Share card image saved.'**
  String get cardImageSaved;

  /// No description provided for @cardShareUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Sharing is not available on this device.'**
  String get cardShareUnavailable;

  /// No description provided for @cardPrintStarted.
  ///
  /// In en, this message translates to:
  /// **'Print dialog opened.'**
  String get cardPrintStarted;

  /// No description provided for @cardShareError.
  ///
  /// In en, this message translates to:
  /// **'Could not share the card. Try again.'**
  String get cardShareError;

  /// No description provided for @cardPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Permission is needed to save, share or print the card.'**
  String get cardPermissionDenied;

  /// No description provided for @cardEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No account yet'**
  String get cardEmptyTitle;

  /// No description provided for @cardEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create an account first to design your profile card.'**
  String get cardEmptyBody;

  /// No description provided for @cardSoundPronounce.
  ///
  /// In en, this message translates to:
  /// **'Name pronunciation'**
  String get cardSoundPronounce;

  /// No description provided for @cardWorking.
  ///
  /// In en, this message translates to:
  /// **'Preparing card...'**
  String get cardWorking;

  /// No description provided for @cardFindMe.
  ///
  /// In en, this message translates to:
  /// **'Find me on Sargoshi'**
  String get cardFindMe;

  /// No description provided for @cardQrLabel.
  ///
  /// In en, this message translates to:
  /// **'QR code for your profile'**
  String get cardQrLabel;

  /// No description provided for @cardPhotoAlt.
  ///
  /// In en, this message translates to:
  /// **'Profile photo'**
  String get cardPhotoAlt;

  /// No description provided for @cardShared.
  ///
  /// In en, this message translates to:
  /// **'Share sheet opened.'**
  String get cardShared;

  /// No description provided for @appLockTitle.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get appLockTitle;

  /// No description provided for @appLockSetupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Lock Sargoshi with a PIN or biometrics. This is separate from the Vault lock.'**
  String get appLockSetupSubtitle;

  /// No description provided for @appLockModeLabel.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get appLockModeLabel;

  /// No description provided for @appLockModeOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get appLockModeOff;

  /// No description provided for @appLockModePin.
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get appLockModePin;

  /// No description provided for @appLockModeBiometrics.
  ///
  /// In en, this message translates to:
  /// **'Biometrics'**
  String get appLockModeBiometrics;

  /// No description provided for @appLockAfterLabel.
  ///
  /// In en, this message translates to:
  /// **'Lock after'**
  String get appLockAfterLabel;

  /// No description provided for @appLockAfterImmediately.
  ///
  /// In en, this message translates to:
  /// **'Immediately'**
  String get appLockAfterImmediately;

  /// No description provided for @appLockAfter1m.
  ///
  /// In en, this message translates to:
  /// **'1 min'**
  String get appLockAfter1m;

  /// No description provided for @appLockAfter5m.
  ///
  /// In en, this message translates to:
  /// **'5 min'**
  String get appLockAfter5m;

  /// No description provided for @appLockAfter30m.
  ///
  /// In en, this message translates to:
  /// **'30 min'**
  String get appLockAfter30m;

  /// No description provided for @appLockPinLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit PIN'**
  String get appLockPinLabel;

  /// No description provided for @appLockPinHint.
  ///
  /// In en, this message translates to:
  /// **'Use 6 digits'**
  String get appLockPinHint;

  /// No description provided for @appLockPinConfirmLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm PIN'**
  String get appLockPinConfirmLabel;

  /// No description provided for @appLockPinLengthError.
  ///
  /// In en, this message translates to:
  /// **'Use a PIN of exactly 6 digits.'**
  String get appLockPinLengthError;

  /// No description provided for @appLockPinMismatch.
  ///
  /// In en, this message translates to:
  /// **'The two PINs do not match.'**
  String get appLockPinMismatch;

  /// No description provided for @appLockBiometricFallbackNote.
  ///
  /// In en, this message translates to:
  /// **'Biometrics unlock the app. Your PIN is the fallback.'**
  String get appLockBiometricFallbackNote;

  /// No description provided for @appLockSave.
  ///
  /// In en, this message translates to:
  /// **'Save app lock'**
  String get appLockSave;

  /// No description provided for @appLockSaved.
  ///
  /// In en, this message translates to:
  /// **'App lock saved.'**
  String get appLockSaved;

  /// No description provided for @appLockSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save the app lock. Try again.'**
  String get appLockSaveError;

  /// No description provided for @appLockBiometricUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Biometrics are not available on this device. Set a PIN instead.'**
  String get appLockBiometricUnavailable;

  /// No description provided for @appLockBiometricReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock Sargoshi'**
  String get appLockBiometricReason;

  /// No description provided for @appLockBiometricUsePin.
  ///
  /// In en, this message translates to:
  /// **'Use PIN'**
  String get appLockBiometricUsePin;

  /// No description provided for @appLockWorking.
  ///
  /// In en, this message translates to:
  /// **'Saving app lock...'**
  String get appLockWorking;

  /// No description provided for @appLockOfflineHint.
  ///
  /// In en, this message translates to:
  /// **'App lock works offline. Nothing leaves this device.'**
  String get appLockOfflineHint;

  /// No description provided for @appLockGateTitle.
  ///
  /// In en, this message translates to:
  /// **'Sargoshi is locked'**
  String get appLockGateTitle;

  /// No description provided for @appLockGatePinPrompt.
  ///
  /// In en, this message translates to:
  /// **'Enter your 6-digit PIN'**
  String get appLockGatePinPrompt;

  /// No description provided for @appLockGateBiometricPrompt.
  ///
  /// In en, this message translates to:
  /// **'Use biometrics or your PIN'**
  String get appLockGateBiometricPrompt;

  /// No description provided for @appLockGateBackspace.
  ///
  /// In en, this message translates to:
  /// **'Delete digit'**
  String get appLockGateBackspace;

  /// No description provided for @appLockGateWrongPin.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN. {remaining} tries left before a delay.'**
  String appLockGateWrongPin(String remaining);

  /// No description provided for @appLockGateDelay.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong PINs. Try again in {seconds} s.'**
  String appLockGateDelay(String seconds);

  /// No description provided for @appLockGateDelayOnly.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong PINs. Try again later.'**
  String get appLockGateDelayOnly;

  /// No description provided for @appLockGateLoading.
  ///
  /// In en, this message translates to:
  /// **'Checking your lock...'**
  String get appLockGateLoading;

  /// No description provided for @appLockGateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking PIN...'**
  String get appLockGateChecking;

  /// No description provided for @appLockGateErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'App lock could not load'**
  String get appLockGateErrorTitle;

  /// No description provided for @appLockGateErrorBody.
  ///
  /// In en, this message translates to:
  /// **'The stored lock data is damaged. Try again.'**
  String get appLockGateErrorBody;

  /// No description provided for @appLockGateRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get appLockGateRetry;

  /// No description provided for @appLockPinPadLabel.
  ///
  /// In en, this message translates to:
  /// **'PIN pad'**
  String get appLockPinPadLabel;

  /// No description provided for @appLockGateBiometricFailed.
  ///
  /// In en, this message translates to:
  /// **'Biometrics did not work. Use your PIN.'**
  String get appLockGateBiometricFailed;

  /// No description provided for @reglockTitle.
  ///
  /// In en, this message translates to:
  /// **'Registration lock PIN'**
  String get reglockTitle;

  /// No description provided for @reglockLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading registration lock...'**
  String get reglockLoading;

  /// No description provided for @reglockEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No account yet'**
  String get reglockEmptyTitle;

  /// No description provided for @reglockEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create an account first to set a registration lock PIN.'**
  String get reglockEmptyBody;

  /// No description provided for @reglockIntro.
  ///
  /// In en, this message translates to:
  /// **'A registration lock PIN stops anyone from registering your phone number or email on a new account.'**
  String get reglockIntro;

  /// No description provided for @reglockHintFreeTitle.
  ///
  /// In en, this message translates to:
  /// **'This PIN has no hint'**
  String get reglockHintFreeTitle;

  /// No description provided for @reglockHintFreeNote.
  ///
  /// In en, this message translates to:
  /// **'No hint and no recovery code are stored. We cannot show or reset this PIN for you if you forget it.'**
  String get reglockHintFreeNote;

  /// No description provided for @reglockOnTitle.
  ///
  /// In en, this message translates to:
  /// **'Registration lock is on'**
  String get reglockOnTitle;

  /// No description provided for @reglockOnBody.
  ///
  /// In en, this message translates to:
  /// **'Your phone number and email are protected from new registrations.'**
  String get reglockOnBody;

  /// No description provided for @reglockLastConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Last confirmed {date}'**
  String reglockLastConfirmed(String date);

  /// No description provided for @reglockNeverConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed yet'**
  String get reglockNeverConfirmed;

  /// No description provided for @reglockReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Re-enter your PIN'**
  String get reglockReminderTitle;

  /// No description provided for @reglockReminderBody.
  ///
  /// In en, this message translates to:
  /// **'It has been 14 days. Re-enter your PIN now so you do not forget it.'**
  String get reglockReminderBody;

  /// No description provided for @reglockPinLabel.
  ///
  /// In en, this message translates to:
  /// **'Registration lock PIN'**
  String get reglockPinLabel;

  /// No description provided for @reglockPinHint.
  ///
  /// In en, this message translates to:
  /// **'Use 6 digits'**
  String get reglockPinHint;

  /// No description provided for @reglockPinConfirmLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm PIN'**
  String get reglockPinConfirmLabel;

  /// No description provided for @reglockPinLengthError.
  ///
  /// In en, this message translates to:
  /// **'Use a PIN of exactly 6 digits.'**
  String get reglockPinLengthError;

  /// No description provided for @reglockPinMismatch.
  ///
  /// In en, this message translates to:
  /// **'The two PINs do not match.'**
  String get reglockPinMismatch;

  /// No description provided for @reglockSetAction.
  ///
  /// In en, this message translates to:
  /// **'Set PIN'**
  String get reglockSetAction;

  /// No description provided for @reglockChangeAction.
  ///
  /// In en, this message translates to:
  /// **'Change PIN'**
  String get reglockChangeAction;

  /// No description provided for @reglockReenterAction.
  ///
  /// In en, this message translates to:
  /// **'Re-enter PIN'**
  String get reglockReenterAction;

  /// No description provided for @reglockRemoveAction.
  ///
  /// In en, this message translates to:
  /// **'Remove registration lock'**
  String get reglockRemoveAction;

  /// No description provided for @reglockRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove registration lock?'**
  String get reglockRemoveTitle;

  /// No description provided for @reglockRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Anyone who knows your number or email could then register a new account.'**
  String get reglockRemoveBody;

  /// No description provided for @reglockRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get reglockRemoveConfirm;

  /// No description provided for @reglockCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get reglockCancel;

  /// No description provided for @reglockSaved.
  ///
  /// In en, this message translates to:
  /// **'Registration lock PIN saved.'**
  String get reglockSaved;

  /// No description provided for @reglockReentered.
  ///
  /// In en, this message translates to:
  /// **'Registration lock PIN confirmed.'**
  String get reglockReentered;

  /// No description provided for @reglockRemoved.
  ///
  /// In en, this message translates to:
  /// **'Registration lock removed.'**
  String get reglockRemoved;

  /// No description provided for @reglockError.
  ///
  /// In en, this message translates to:
  /// **'Could not save the registration lock PIN. Try again.'**
  String get reglockError;

  /// No description provided for @reglockRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in {seconds} s.'**
  String reglockRateLimited(String seconds);

  /// No description provided for @reglockPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Your session cannot change the registration lock. Sign in again.'**
  String get reglockPermissionDenied;

  /// No description provided for @reglockOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Connect to change the registration lock.'**
  String get reglockOffline;

  /// No description provided for @reglockWorking.
  ///
  /// In en, this message translates to:
  /// **'Working...'**
  String get reglockWorking;

  /// No description provided for @reglockRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get reglockRetry;

  /// No description provided for @reglockErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get reglockErrorTitle;

  /// No description provided for @reglockOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'You are offline'**
  String get reglockOfflineTitle;

  /// No description provided for @reglockPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Permission denied'**
  String get reglockPermissionTitle;

  /// No description provided for @securityAppLockEntry.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get securityAppLockEntry;

  /// No description provided for @securityReglockEntry.
  ///
  /// In en, this message translates to:
  /// **'Registration lock PIN'**
  String get securityReglockEntry;

  /// No description provided for @reglockCurrentPinLabel.
  ///
  /// In en, this message translates to:
  /// **'Current PIN'**
  String get reglockCurrentPinLabel;

  /// No description provided for @reglockCurrentPinHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the PIN you use now'**
  String get reglockCurrentPinHint;

  /// No description provided for @reglockCurrentPinLengthError.
  ///
  /// In en, this message translates to:
  /// **'Enter your current 6-digit PIN.'**
  String get reglockCurrentPinLengthError;

  /// No description provided for @reglockCurrentPinWrong.
  ///
  /// In en, this message translates to:
  /// **'The current PIN is wrong.'**
  String get reglockCurrentPinWrong;

  /// No description provided for @reglockNewPinLabel.
  ///
  /// In en, this message translates to:
  /// **'New PIN'**
  String get reglockNewPinLabel;

  /// No description provided for @securityPasskeysEntry.
  ///
  /// In en, this message translates to:
  /// **'Passkeys and security keys'**
  String get securityPasskeysEntry;

  /// No description provided for @securityRecoveryEntry.
  ///
  /// In en, this message translates to:
  /// **'Recovery key'**
  String get securityRecoveryEntry;

  /// No description provided for @recoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Recovery key'**
  String get recoveryTitle;

  /// No description provided for @recoveryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No account yet'**
  String get recoveryEmptyTitle;

  /// No description provided for @recoveryEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create an account first to make your Recovery Kit.'**
  String get recoveryEmptyBody;

  /// No description provided for @recoveryWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Write these words on paper'**
  String get recoveryWarningTitle;

  /// No description provided for @recoveryWarningBody.
  ///
  /// In en, this message translates to:
  /// **'These 24 words unlock your account without a code. Sargoshi support will never ask for them.'**
  String get recoveryWarningBody;

  /// No description provided for @recoveryKitTitle.
  ///
  /// In en, this message translates to:
  /// **'Recovery Kit'**
  String get recoveryKitTitle;

  /// No description provided for @recoveryKitNote.
  ///
  /// In en, this message translates to:
  /// **'Keep this paper in a safe place. Anyone with these words can sign in.'**
  String get recoveryKitNote;

  /// No description provided for @recoverySaveKit.
  ///
  /// In en, this message translates to:
  /// **'Save kit'**
  String get recoverySaveKit;

  /// No description provided for @recoveryPrintKit.
  ///
  /// In en, this message translates to:
  /// **'Print kit'**
  String get recoveryPrintKit;

  /// No description provided for @recoveryKitSaved.
  ///
  /// In en, this message translates to:
  /// **'Recovery Kit saved.'**
  String get recoveryKitSaved;

  /// No description provided for @recoveryKitPrinted.
  ///
  /// In en, this message translates to:
  /// **'Recovery Kit sent to print.'**
  String get recoveryKitPrinted;

  /// No description provided for @recoveryOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Connect to register your recovery key.'**
  String get recoveryOffline;

  /// No description provided for @recoveryPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Your session cannot save a recovery key. Sign in again.'**
  String get recoveryPermissionDenied;

  /// No description provided for @recoveryError.
  ///
  /// In en, this message translates to:
  /// **'Could not save the Recovery Kit. Try again.'**
  String get recoveryError;

  /// No description provided for @recoveryQuizTitle.
  ///
  /// In en, this message translates to:
  /// **'Recovery Kit quiz'**
  String get recoveryQuizTitle;

  /// No description provided for @recoveryQuizBody.
  ///
  /// In en, this message translates to:
  /// **'Enter three words from your kit to prove you wrote them down.'**
  String get recoveryQuizBody;

  /// No description provided for @recoveryQuizStart.
  ///
  /// In en, this message translates to:
  /// **'Start quiz'**
  String get recoveryQuizStart;

  /// No description provided for @recoveryQuizDone.
  ///
  /// In en, this message translates to:
  /// **'Quiz passed.'**
  String get recoveryQuizDone;

  /// No description provided for @recoveryQuizPrompt.
  ///
  /// In en, this message translates to:
  /// **'Word {number}'**
  String recoveryQuizPrompt(String number);

  /// No description provided for @recoveryQuizWrong.
  ///
  /// In en, this message translates to:
  /// **'That word does not match. Check your paper and try again.'**
  String get recoveryQuizWrong;

  /// No description provided for @recoveryQuizSubmit.
  ///
  /// In en, this message translates to:
  /// **'Check answers'**
  String get recoveryQuizSubmit;

  /// No description provided for @recoveryQuizPassed.
  ///
  /// In en, this message translates to:
  /// **'Quiz passed. Keep your kit safe.'**
  String get recoveryQuizPassed;

  /// No description provided for @recoverySignInSetting.
  ///
  /// In en, this message translates to:
  /// **'Sign in with recovery key'**
  String get recoverySignInSetting;

  /// No description provided for @recoverySignInSettingBody.
  ///
  /// In en, this message translates to:
  /// **'Allow this device to sign in with the recovery key instead of a code.'**
  String get recoverySignInSettingBody;

  /// No description provided for @recoverySignInAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get recoverySignInAllow;

  /// No description provided for @recoverySignInDisallow.
  ///
  /// In en, this message translates to:
  /// **'Disallow'**
  String get recoverySignInDisallow;

  /// No description provided for @recoverySignInAction.
  ///
  /// In en, this message translates to:
  /// **'Sign in with recovery key'**
  String get recoverySignInAction;

  /// No description provided for @recoverySigninTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with recovery key'**
  String get recoverySigninTitle;

  /// No description provided for @recoverySigninChecksumWrong.
  ///
  /// In en, this message translates to:
  /// **'Checksum looks wrong. Check the words.'**
  String get recoverySigninChecksumWrong;

  /// No description provided for @recoverySigninWordUnknown.
  ///
  /// In en, this message translates to:
  /// **'Word {number} is not in the word list.'**
  String recoverySigninWordUnknown(String number);

  /// No description provided for @recoverySigninChecksumOk.
  ///
  /// In en, this message translates to:
  /// **'Checksum looks right.'**
  String get recoverySigninChecksumOk;

  /// No description provided for @recoverySigninQrInvalid.
  ///
  /// In en, this message translates to:
  /// **'That QR code is not a Sargoshi Recovery Kit.'**
  String get recoverySigninQrInvalid;

  /// No description provided for @recoverySigninIdentifierError.
  ///
  /// In en, this message translates to:
  /// **'Enter your email or phone number.'**
  String get recoverySigninIdentifierError;

  /// No description provided for @recoverySigninInvalidPhrase.
  ///
  /// In en, this message translates to:
  /// **'The recovery key is not valid.'**
  String get recoverySigninInvalidPhrase;

  /// No description provided for @recoverySigninSuccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Recovery key accepted'**
  String get recoverySigninSuccessTitle;

  /// No description provided for @recoverySigninSuccessBody.
  ///
  /// In en, this message translates to:
  /// **'You can now continue to approve this device on a trusted device.'**
  String get recoverySigninSuccessBody;

  /// No description provided for @recoverySigninFallbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Use a code instead'**
  String get recoverySigninFallbackTitle;

  /// No description provided for @recoverySigninFallbackBody.
  ///
  /// In en, this message translates to:
  /// **'You can always sign in with a one-time code if you do not have your recovery key.'**
  String get recoverySigninFallbackBody;

  /// No description provided for @recoverySigninIdentifierLabel.
  ///
  /// In en, this message translates to:
  /// **'Email or phone number'**
  String get recoverySigninIdentifierLabel;

  /// No description provided for @recoverySigninIdentifierHint.
  ///
  /// In en, this message translates to:
  /// **'The number or email of your account'**
  String get recoverySigninIdentifierHint;

  /// No description provided for @recoverySigninPhraseLabel.
  ///
  /// In en, this message translates to:
  /// **'Recovery key'**
  String get recoverySigninPhraseLabel;

  /// No description provided for @recoverySigninPhraseHint.
  ///
  /// In en, this message translates to:
  /// **'Type all 24 words or scan your Recovery Kit QR'**
  String get recoverySigninPhraseHint;

  /// No description provided for @recoverySigninSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Word suggestions'**
  String get recoverySigninSuggestions;

  /// No description provided for @recoverySigninUnknownWords.
  ///
  /// In en, this message translates to:
  /// **'Some words are not in the word list.'**
  String get recoverySigninUnknownWords;

  /// No description provided for @recoverySigninScan.
  ///
  /// In en, this message translates to:
  /// **'Scan Recovery Kit QR'**
  String get recoverySigninScan;

  /// No description provided for @recoverySigninBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Recovery-key sign-in is off'**
  String get recoverySigninBlockedTitle;

  /// No description provided for @recoverySigninBlockedBody.
  ///
  /// In en, this message translates to:
  /// **'Turn on “Sign in with recovery key” in Recovery key settings first.'**
  String get recoverySigninBlockedBody;

  /// No description provided for @recoverySigninPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Scanner permission is needed to use this sign-in.'**
  String get recoverySigninPermissionDenied;

  /// No description provided for @recoverySigninSubmit.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get recoverySigninSubmit;

  /// No description provided for @recoverySigninUseCode.
  ///
  /// In en, this message translates to:
  /// **'Use a one-time code'**
  String get recoverySigninUseCode;

  /// No description provided for @passkeysTitle.
  ///
  /// In en, this message translates to:
  /// **'Passkeys and security keys'**
  String get passkeysTitle;

  /// No description provided for @passkeysEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No account yet'**
  String get passkeysEmptyTitle;

  /// No description provided for @passkeysEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create an account first to add a passkey.'**
  String get passkeysEmptyBody;

  /// No description provided for @passkeysWhatIsTitle.
  ///
  /// In en, this message translates to:
  /// **'What is a passkey?'**
  String get passkeysWhatIsTitle;

  /// No description provided for @passkeysWhatIsBody.
  ///
  /// In en, this message translates to:
  /// **'A passkey lets you sign in with your fingerprint, face or screen lock. It replaces a code and works across your devices.'**
  String get passkeysWhatIsBody;

  /// No description provided for @securityKeysWhatIsBody.
  ///
  /// In en, this message translates to:
  /// **'A security key is a small USB-C or NFC key. Tap it to sign in. Keep your recovery key in case you lose it.'**
  String get securityKeysWhatIsBody;

  /// No description provided for @passkeysWhatIsOk.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get passkeysWhatIsOk;

  /// No description provided for @passkeysAdded.
  ///
  /// In en, this message translates to:
  /// **'Added.'**
  String get passkeysAdded;

  /// No description provided for @passkeysTested.
  ///
  /// In en, this message translates to:
  /// **'Key test passed.'**
  String get passkeysTested;

  /// No description provided for @passkeysSignInAccepted.
  ///
  /// In en, this message translates to:
  /// **'Passkey sign-in accepted.'**
  String get passkeysSignInAccepted;

  /// No description provided for @passkeysRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this key?'**
  String get passkeysRemoveTitle;

  /// No description provided for @passkeysRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'You will not be able to use this key to sign in again until you add it again.'**
  String get passkeysRemoveBody;

  /// No description provided for @passkeysRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get passkeysRemoveConfirm;

  /// No description provided for @passkeysRemoved.
  ///
  /// In en, this message translates to:
  /// **'Key removed.'**
  String get passkeysRemoved;

  /// No description provided for @passkeysRecoveryPathTitle.
  ///
  /// In en, this message translates to:
  /// **'You can always get back in'**
  String get passkeysRecoveryPathTitle;

  /// No description provided for @passkeysRecoveryPathBody.
  ///
  /// In en, this message translates to:
  /// **'If you lose a passkey or security key, use your recovery key or a one-time code. Support cannot recover your key.'**
  String get passkeysRecoveryPathBody;

  /// No description provided for @passkeysSignInAction.
  ///
  /// In en, this message translates to:
  /// **'Sign in with passkey'**
  String get passkeysSignInAction;

  /// No description provided for @passkeysUseRecoveryKey.
  ///
  /// In en, this message translates to:
  /// **'Use recovery key'**
  String get passkeysUseRecoveryKey;

  /// No description provided for @passkeysUseCode.
  ///
  /// In en, this message translates to:
  /// **'Use a one-time code'**
  String get passkeysUseCode;

  /// No description provided for @passkeysUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Passkeys are not available'**
  String get passkeysUnavailableTitle;

  /// No description provided for @passkeysUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'This device has no passkey provider. Use your recovery key or a one-time code.'**
  String get passkeysUnavailableBody;

  /// No description provided for @passkeysPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Credential permission is needed to use passkeys.'**
  String get passkeysPermissionDenied;

  /// No description provided for @passkeysError.
  ///
  /// In en, this message translates to:
  /// **'The passkey action failed. Try again.'**
  String get passkeysError;

  /// No description provided for @passkeysListTitle.
  ///
  /// In en, this message translates to:
  /// **'Your passkeys and security keys'**
  String get passkeysListTitle;

  /// No description provided for @passkeysNone.
  ///
  /// In en, this message translates to:
  /// **'No passkeys or security keys yet.'**
  String get passkeysNone;

  /// No description provided for @passkeysKindPasskey.
  ///
  /// In en, this message translates to:
  /// **'Passkey'**
  String get passkeysKindPasskey;

  /// No description provided for @passkeysKindSecurityKey.
  ///
  /// In en, this message translates to:
  /// **'Security key'**
  String get passkeysKindSecurityKey;

  /// No description provided for @passkeysLastUseNever.
  ///
  /// In en, this message translates to:
  /// **'Never used'**
  String get passkeysLastUseNever;

  /// No description provided for @passkeysLastUse.
  ///
  /// In en, this message translates to:
  /// **'Last used {date}'**
  String passkeysLastUse(String date);

  /// No description provided for @passkeysTestedAt.
  ///
  /// In en, this message translates to:
  /// **'Tested {date}'**
  String passkeysTestedAt(String date);

  /// No description provided for @passkeysTestAction.
  ///
  /// In en, this message translates to:
  /// **'Test key'**
  String get passkeysTestAction;

  /// No description provided for @passkeysAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a passkey or security key'**
  String get passkeysAddTitle;

  /// No description provided for @passkeysNameHint.
  ///
  /// In en, this message translates to:
  /// **'Name this key'**
  String get passkeysNameHint;

  /// No description provided for @passkeysNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for this key.'**
  String get passkeysNameError;

  /// No description provided for @passkeysAddAction.
  ///
  /// In en, this message translates to:
  /// **'Add key'**
  String get passkeysAddAction;

  /// No description provided for @passkeysWhatIsButton.
  ///
  /// In en, this message translates to:
  /// **'What is this?'**
  String get passkeysWhatIsButton;

  /// No description provided for @linkWaitingTitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get linkWaitingTitle;

  /// No description provided for @linkWaitingBody.
  ///
  /// In en, this message translates to:
  /// **'Open Sargoshi on a trusted device, choose Approve a new device, and check that the match code is {code}.'**
  String linkWaitingBody(String code);

  /// No description provided for @linkCheckAction.
  ///
  /// In en, this message translates to:
  /// **'Check approval'**
  String get linkCheckAction;

  /// No description provided for @linkApprovedTitle.
  ///
  /// In en, this message translates to:
  /// **'Device approved'**
  String get linkApprovedTitle;

  /// No description provided for @linkApprovedBody.
  ///
  /// In en, this message translates to:
  /// **'This device is linked to your account.'**
  String get linkApprovedBody;

  /// No description provided for @linkDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Request denied'**
  String get linkDeniedTitle;

  /// No description provided for @linkDeniedBody.
  ///
  /// In en, this message translates to:
  /// **'The request was denied on the trusted device. Try again or use a one-time code.'**
  String get linkDeniedBody;

  /// No description provided for @linkExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Request expired'**
  String get linkExpiredTitle;

  /// No description provided for @linkExpiredBody.
  ///
  /// In en, this message translates to:
  /// **'This link request expired. Start again or use a one-time code.'**
  String get linkExpiredBody;

  /// No description provided for @linkFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start device linking. Try again.'**
  String get linkFailed;

  /// No description provided for @linkUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not check the approval. Try again.'**
  String get linkUnavailable;

  /// No description provided for @linkCodeFallback.
  ///
  /// In en, this message translates to:
  /// **'Use a one-time code'**
  String get linkCodeFallback;

  /// No description provided for @devicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get devicesTitle;

  /// No description provided for @devicesApproveAction.
  ///
  /// In en, this message translates to:
  /// **'Approve a new device'**
  String get devicesApproveAction;

  /// No description provided for @devicesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No devices are waiting for approval.'**
  String get devicesEmpty;

  /// No description provided for @devicesRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get devicesRefresh;

  /// No description provided for @devicesApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get devicesApprove;

  /// No description provided for @devicesDeny.
  ///
  /// In en, this message translates to:
  /// **'Deny'**
  String get devicesDeny;

  /// No description provided for @devicesApproved.
  ///
  /// In en, this message translates to:
  /// **'Device approved.'**
  String get devicesApproved;

  /// No description provided for @devicesDenied.
  ///
  /// In en, this message translates to:
  /// **'Device denied.'**
  String get devicesDenied;

  /// No description provided for @devicesMatchCode.
  ///
  /// In en, this message translates to:
  /// **'Match code: {code}'**
  String devicesMatchCode(String code);

  /// No description provided for @devicesLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load device requests. Try again.'**
  String get devicesLoadError;

  /// No description provided for @devicesActionError.
  ///
  /// In en, this message translates to:
  /// **'Could not send the decision. Try again.'**
  String get devicesActionError;

  /// No description provided for @securityDevicesEntry.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get securityDevicesEntry;

  /// No description provided for @devicesLinkedTitle.
  ///
  /// In en, this message translates to:
  /// **'Linked devices'**
  String get devicesLinkedTitle;

  /// No description provided for @devicesPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get devicesPendingTitle;

  /// No description provided for @devicesLinkAction.
  ///
  /// In en, this message translates to:
  /// **'Link a new device'**
  String get devicesLinkAction;

  /// No description provided for @devicesCurrentBadge.
  ///
  /// In en, this message translates to:
  /// **'This phone'**
  String get devicesCurrentBadge;

  /// No description provided for @devicesHealthCurrent.
  ///
  /// In en, this message translates to:
  /// **'Active now'**
  String get devicesHealthCurrent;

  /// No description provided for @devicesHealthHealthy.
  ///
  /// In en, this message translates to:
  /// **'Healthy'**
  String get devicesHealthHealthy;

  /// No description provided for @devicesHealthDormant.
  ///
  /// In en, this message translates to:
  /// **'Not seen for 14 days'**
  String get devicesHealthDormant;

  /// No description provided for @devicesLastActive.
  ///
  /// In en, this message translates to:
  /// **'Last active: {time}'**
  String devicesLastActive(Object time);

  /// No description provided for @devicesPlatform.
  ///
  /// In en, this message translates to:
  /// **'Platform: {platform}'**
  String devicesPlatform(Object platform);

  /// No description provided for @devicesAppVersion.
  ///
  /// In en, this message translates to:
  /// **'App version: {version}'**
  String devicesAppVersion(Object version);

  /// No description provided for @devicesLocationClass.
  ///
  /// In en, this message translates to:
  /// **'Place class: {place}'**
  String devicesLocationClass(Object place);

  /// No description provided for @devicesIpClass.
  ///
  /// In en, this message translates to:
  /// **'Network class: {ipClass}'**
  String devicesIpClass(Object ipClass);

  /// No description provided for @devicesRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename device'**
  String get devicesRenameTitle;

  /// No description provided for @devicesRenameHint.
  ///
  /// In en, this message translates to:
  /// **'Device name'**
  String get devicesRenameHint;

  /// No description provided for @devicesRenameSave.
  ///
  /// In en, this message translates to:
  /// **'Save name'**
  String get devicesRenameSave;

  /// No description provided for @devicesRenamed.
  ///
  /// In en, this message translates to:
  /// **'Device renamed.'**
  String get devicesRenamed;

  /// No description provided for @devicesRevokeAction.
  ///
  /// In en, this message translates to:
  /// **'Sign out this device'**
  String get devicesRevokeAction;

  /// No description provided for @devicesRevokeConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out {name}?'**
  String devicesRevokeConfirmTitle(Object name);

  /// No description provided for @devicesRevokeConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This device loses access now and must be approved again to return.'**
  String get devicesRevokeConfirmBody;

  /// No description provided for @devicesRevoked.
  ///
  /// In en, this message translates to:
  /// **'Device signed out.'**
  String get devicesRevoked;

  /// No description provided for @devicesWipeAction.
  ///
  /// In en, this message translates to:
  /// **'Remote wipe'**
  String get devicesWipeAction;

  /// No description provided for @devicesWipeConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Wipe {name}?'**
  String devicesWipeConfirmTitle(Object name);

  /// No description provided for @devicesWipeConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Erase Sargoshi data on that device. You have 15 minutes to undo.'**
  String get devicesWipeConfirmBody;

  /// No description provided for @devicesWipeSent.
  ///
  /// In en, this message translates to:
  /// **'Remote wipe queued.'**
  String get devicesWipeSent;

  /// No description provided for @devicesNotMeAction.
  ///
  /// In en, this message translates to:
  /// **'This was not me'**
  String get devicesNotMeAction;

  /// No description provided for @devicesNotMeNotice.
  ///
  /// In en, this message translates to:
  /// **'Device signed out and a wipe was queued. Review your security centre.'**
  String get devicesNotMeNotice;

  /// No description provided for @devicesSecurityAlwaysOn.
  ///
  /// In en, this message translates to:
  /// **'New-device approval and scam warnings are always on.'**
  String get devicesSecurityAlwaysOn;

  /// No description provided for @devicesScamTitle.
  ///
  /// In en, this message translates to:
  /// **'Check this request'**
  String get devicesScamTitle;

  /// No description provided for @devicesReviewAction.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get devicesReviewAction;

  /// No description provided for @devicesSignalRecentCode.
  ///
  /// In en, this message translates to:
  /// **'A sign-in code was requested right before this link request.'**
  String get devicesSignalRecentCode;

  /// No description provided for @devicesSignalUnfamiliar.
  ///
  /// In en, this message translates to:
  /// **'This request came from a different network than your last sign-in.'**
  String get devicesSignalUnfamiliar;

  /// No description provided for @devicesSignalActiveCall.
  ///
  /// In en, this message translates to:
  /// **'This request arrived during a call.'**
  String get devicesSignalActiveCall;

  /// No description provided for @devicesSignalOther.
  ///
  /// In en, this message translates to:
  /// **'This request has an unusual sign.'**
  String get devicesSignalOther;

  /// No description provided for @devicesLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Link a new device'**
  String get devicesLinkTitle;

  /// No description provided for @devicesLinkInstructions.
  ///
  /// In en, this message translates to:
  /// **'On the new device, sign in with your recovery key or passkey, then show its QR code. Scan it here to approve.'**
  String get devicesLinkInstructions;

  /// No description provided for @devicesLinkScanAction.
  ///
  /// In en, this message translates to:
  /// **'Scan QR code'**
  String get devicesLinkScanAction;

  /// No description provided for @devicesLinkScanning.
  ///
  /// In en, this message translates to:
  /// **'Checking the request…'**
  String get devicesLinkScanning;

  /// No description provided for @devicesLinkNotFound.
  ///
  /// In en, this message translates to:
  /// **'No matching request is waiting. Check that the new device shows the same code.'**
  String get devicesLinkNotFound;

  /// No description provided for @devicesLinkInvalid.
  ///
  /// In en, this message translates to:
  /// **'This QR code is not a Sargoshi device link.'**
  String get devicesLinkInvalid;

  /// No description provided for @devicesLinkPermission.
  ///
  /// In en, this message translates to:
  /// **'Camera permission is needed to scan the QR code.'**
  String get devicesLinkPermission;

  /// No description provided for @devicesLinkPendingHint.
  ///
  /// In en, this message translates to:
  /// **'Or choose a waiting request below.'**
  String get devicesLinkPendingHint;

  /// No description provided for @devicesLinkQrHint.
  ///
  /// In en, this message translates to:
  /// **'Show this QR code on the new device, then scan it on a trusted device.'**
  String get devicesLinkQrHint;

  /// No description provided for @devicesApprovalSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Approve new device?'**
  String get devicesApprovalSheetTitle;

  /// No description provided for @devicesApprovalPlace.
  ///
  /// In en, this message translates to:
  /// **'Approximate place class: {place}'**
  String devicesApprovalPlace(Object place);

  /// No description provided for @devicesBiometricReason.
  ///
  /// In en, this message translates to:
  /// **'Approve the new device'**
  String get devicesBiometricReason;

  /// No description provided for @devicesBiometricFallback.
  ///
  /// In en, this message translates to:
  /// **'Use device PIN'**
  String get devicesBiometricFallback;

  /// No description provided for @devicesBiometricFailed.
  ///
  /// In en, this message translates to:
  /// **'Biometric check did not pass. The request was not approved.'**
  String get devicesBiometricFailed;

  /// No description provided for @devicesDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Device details'**
  String get devicesDetailTitle;

  /// No description provided for @devicesDetailMissing.
  ///
  /// In en, this message translates to:
  /// **'This device is no longer in your linked list.'**
  String get devicesDetailMissing;

  /// No description provided for @devicesHealthDotLabel.
  ///
  /// In en, this message translates to:
  /// **'Device health: {health}'**
  String devicesHealthDotLabel(Object health);

  /// No description provided for @devicesPlatformAndroid.
  ///
  /// In en, this message translates to:
  /// **'Android'**
  String get devicesPlatformAndroid;

  /// No description provided for @devicesPlatformIos.
  ///
  /// In en, this message translates to:
  /// **'iOS'**
  String get devicesPlatformIos;

  /// No description provided for @devicesPlatformDesktop.
  ///
  /// In en, this message translates to:
  /// **'Desktop'**
  String get devicesPlatformDesktop;

  /// No description provided for @devicesPlatformWeb.
  ///
  /// In en, this message translates to:
  /// **'Web'**
  String get devicesPlatformWeb;

  /// No description provided for @devicesPlatformOther.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get devicesPlatformOther;

  /// No description provided for @linkCountdownTitle.
  ///
  /// In en, this message translates to:
  /// **'No other device approved yet'**
  String get linkCountdownTitle;

  /// No description provided for @linkCountdownBody.
  ///
  /// In en, this message translates to:
  /// **'You can finish linking after the 24-hour wait: {remaining}. Keep this screen open or return later.'**
  String linkCountdownBody(String remaining);

  /// Countdown label when under one minute remains.
  ///
  /// In en, this message translates to:
  /// **'less than a minute'**
  String get linkRemainingNone;

  /// No description provided for @linkRemainingHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String linkRemainingHoursMinutes(String hours, String minutes);

  /// No description provided for @contactsAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a friend'**
  String get contactsAddTitle;

  /// No description provided for @contactsAddInstructions.
  ///
  /// In en, this message translates to:
  /// **'Type a username, paste a link, or scan a QR code. No address book is uploaded.'**
  String get contactsAddInstructions;

  /// No description provided for @contactsAddFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Username or link'**
  String get contactsAddFieldHint;

  /// No description provided for @contactsAddLookupAction.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get contactsAddLookupAction;

  /// No description provided for @contactsAddScanAction.
  ///
  /// In en, this message translates to:
  /// **'Scan QR code'**
  String get contactsAddScanAction;

  /// No description provided for @contactsAddPasteAction.
  ///
  /// In en, this message translates to:
  /// **'Paste link'**
  String get contactsAddPasteAction;

  /// No description provided for @contactsAddShowQrAction.
  ///
  /// In en, this message translates to:
  /// **'Show my QR'**
  String get contactsAddShowQrAction;

  /// No description provided for @contactsAddShowQrTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan to add me'**
  String get contactsAddShowQrTitle;

  /// No description provided for @contactsAddCloseAction.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get contactsAddCloseAction;

  /// No description provided for @contactsAddPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Add this contact?'**
  String get contactsAddPreviewTitle;

  /// No description provided for @contactsAddConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Add contact'**
  String get contactsAddConfirmAction;

  /// No description provided for @contactsAddCancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get contactsAddCancelAction;

  /// No description provided for @contactsAddAdded.
  ///
  /// In en, this message translates to:
  /// **'Contact added.'**
  String get contactsAddAdded;

  /// No description provided for @contactsAddInvalid.
  ///
  /// In en, this message translates to:
  /// **'That is not a Sargoshi username or link.'**
  String get contactsAddInvalid;

  /// No description provided for @contactsAddNotFound.
  ///
  /// In en, this message translates to:
  /// **'No account has that username.'**
  String get contactsAddNotFound;

  /// No description provided for @contactsAddExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'This link has expired'**
  String get contactsAddExpiredTitle;

  /// No description provided for @contactsAddExpiredBody.
  ///
  /// In en, this message translates to:
  /// **'Ask your friend for a fresh contact link or QR code.'**
  String get contactsAddExpiredBody;

  /// No description provided for @contactsAddScanPermission.
  ///
  /// In en, this message translates to:
  /// **'Camera permission is needed to scan the QR code.'**
  String get contactsAddScanPermission;

  /// No description provided for @contactsAddLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not check this contact. Try again.'**
  String get contactsAddLoadError;

  /// No description provided for @contactsAddClipboardBanner.
  ///
  /// In en, this message translates to:
  /// **'A contact link is on your clipboard.'**
  String get contactsAddClipboardBanner;

  /// No description provided for @contactsSavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved contacts'**
  String get contactsSavedTitle;

  /// No description provided for @contactsSavedEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved contacts yet.'**
  String get contactsSavedEmpty;

  /// No description provided for @contactsRemoveAction.
  ///
  /// In en, this message translates to:
  /// **'Remove contact'**
  String get contactsRemoveAction;

  /// No description provided for @contactsRemoved.
  ///
  /// In en, this message translates to:
  /// **'Contact removed.'**
  String get contactsRemoved;

  /// No description provided for @contactsProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile preview'**
  String get contactsProfileTitle;

  /// No description provided for @contactsProfilePreviewNote.
  ///
  /// In en, this message translates to:
  /// **'This safe preview shows only the name and username until you add them.'**
  String get contactsProfilePreviewNote;

  /// No description provided for @contactsProfileAddAction.
  ///
  /// In en, this message translates to:
  /// **'Add contact'**
  String get contactsProfileAddAction;

  /// No description provided for @contactsProfileLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load this profile. Try again.'**
  String get contactsProfileLoadError;

  /// No description provided for @contactsProfileNotFound.
  ///
  /// In en, this message translates to:
  /// **'This profile is not available.'**
  String get contactsProfileNotFound;

  /// No description provided for @contactsLinksTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact link and QR'**
  String get contactsLinksTitle;

  /// No description provided for @contactsLinksActive.
  ///
  /// In en, this message translates to:
  /// **'Your link is active.'**
  String get contactsLinksActive;

  /// No description provided for @contactsLinksInactive.
  ///
  /// In en, this message translates to:
  /// **'Your link is off.'**
  String get contactsLinksInactive;

  /// No description provided for @contactsLinksScheduleLabel.
  ///
  /// In en, this message translates to:
  /// **'Rotation schedule'**
  String get contactsLinksScheduleLabel;

  /// No description provided for @contactsLinksScheduleWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get contactsLinksScheduleWeekly;

  /// No description provided for @contactsLinksScheduleMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get contactsLinksScheduleMonthly;

  /// No description provided for @contactsLinksScheduleManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get contactsLinksScheduleManual;

  /// No description provided for @contactsLinksRotateAction.
  ///
  /// In en, this message translates to:
  /// **'Rotate link now'**
  String get contactsLinksRotateAction;

  /// No description provided for @contactsLinksRevokeAction.
  ///
  /// In en, this message translates to:
  /// **'Revoke now'**
  String get contactsLinksRevokeAction;

  /// No description provided for @contactsLinksRevoked.
  ///
  /// In en, this message translates to:
  /// **'Link revoked. Old QR codes no longer work.'**
  String get contactsLinksRevoked;

  /// No description provided for @contactsLinksRotated.
  ///
  /// In en, this message translates to:
  /// **'New link and QR created.'**
  String get contactsLinksRotated;

  /// No description provided for @contactsLinksExpires.
  ///
  /// In en, this message translates to:
  /// **'Expires: {time}'**
  String contactsLinksExpires(String time);

  /// No description provided for @contactsLinksLastRotated.
  ///
  /// In en, this message translates to:
  /// **'Last rotated: {time}'**
  String contactsLinksLastRotated(String time);

  /// No description provided for @contactsLinksError.
  ///
  /// In en, this message translates to:
  /// **'Could not update your link. Try again.'**
  String get contactsLinksError;

  /// No description provided for @contactsLinksQrHint.
  ///
  /// In en, this message translates to:
  /// **'Friends can scan this QR to add you.'**
  String get contactsLinksQrHint;

  /// No description provided for @contactsLinksInviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite card'**
  String get contactsLinksInviteTitle;

  /// No description provided for @contactsLinksInviteBody.
  ///
  /// In en, this message translates to:
  /// **'Share an image with a QR that opens the right chat after install.'**
  String get contactsLinksInviteBody;

  /// No description provided for @contactsLinksShareAction.
  ///
  /// In en, this message translates to:
  /// **'Share invite card'**
  String get contactsLinksShareAction;

  /// No description provided for @contactsLinksShared.
  ///
  /// In en, this message translates to:
  /// **'Invite card shared.'**
  String get contactsLinksShared;

  /// No description provided for @contactsLinksShareFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not share the invite card.'**
  String get contactsLinksShareFailed;

  /// No description provided for @contactsLinksNoUpload.
  ///
  /// In en, this message translates to:
  /// **'Your link only shares your username and display name. No address book upload.'**
  String get contactsLinksNoUpload;

  /// No description provided for @contactsLinksShowInviteAction.
  ///
  /// In en, this message translates to:
  /// **'Show invite card'**
  String get contactsLinksShowInviteAction;

  /// No description provided for @devicesWipeEraseTitle.
  ///
  /// In en, this message translates to:
  /// **'This will erase on that device:'**
  String get devicesWipeEraseTitle;

  /// No description provided for @devicesWipeEraseChats.
  ///
  /// In en, this message translates to:
  /// **'All Sargoshi chats and messages'**
  String get devicesWipeEraseChats;

  /// No description provided for @devicesWipeEraseKeys.
  ///
  /// In en, this message translates to:
  /// **'Message keys and device keys'**
  String get devicesWipeEraseKeys;

  /// No description provided for @devicesWipeEraseVault.
  ///
  /// In en, this message translates to:
  /// **'Vault keys and local settings'**
  String get devicesWipeEraseVault;

  /// No description provided for @devicesWipeBiometricReason.
  ///
  /// In en, this message translates to:
  /// **'Confirm remote wipe'**
  String get devicesWipeBiometricReason;

  /// No description provided for @devicesWipeBiometricFailed.
  ///
  /// In en, this message translates to:
  /// **'Biometric check did not pass. The wipe was not queued.'**
  String get devicesWipeBiometricFailed;

  /// No description provided for @devicesRevokeWipeAskTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out {name}?'**
  String devicesRevokeWipeAskTitle(String name);

  /// No description provided for @devicesRevokeWipeAskBody.
  ///
  /// In en, this message translates to:
  /// **'Do you also want to erase Sargoshi data on that device?'**
  String get devicesRevokeWipeAskBody;

  /// No description provided for @devicesRevokeOnlyAction.
  ///
  /// In en, this message translates to:
  /// **'Sign out only'**
  String get devicesRevokeOnlyAction;

  /// No description provided for @devicesRevokeAndWipeAction.
  ///
  /// In en, this message translates to:
  /// **'Sign out and wipe'**
  String get devicesRevokeAndWipeAction;

  /// No description provided for @stc11Label.
  ///
  /// In en, this message translates to:
  /// **'Remote wipe on sign-out'**
  String get stc11Label;

  /// No description provided for @stc11Help.
  ///
  /// In en, this message translates to:
  /// **'Ask before wiping a device you sign out, or always or never wipe.'**
  String get stc11Help;

  /// No description provided for @stc11Ask.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get stc11Ask;

  /// No description provided for @stc11Always.
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get stc11Always;

  /// No description provided for @stc11Never.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get stc11Never;

  /// No description provided for @alr20Title.
  ///
  /// In en, this message translates to:
  /// **'This device was signed out and wiped by you'**
  String get alr20Title;

  /// No description provided for @alr20Body.
  ///
  /// In en, this message translates to:
  /// **'Sargoshi data on this device was erased after you asked for a remote wipe. Your account and other devices are safe.'**
  String get alr20Body;

  /// No description provided for @alr20SignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get alr20SignInAgain;

  /// No description provided for @alr20LearnMore.
  ///
  /// In en, this message translates to:
  /// **'Learn more'**
  String get alr20LearnMore;

  /// No description provided for @alr20LearnMoreTitle.
  ///
  /// In en, this message translates to:
  /// **'About remote wipe'**
  String get alr20LearnMoreTitle;

  /// No description provided for @alr20LearnMoreBody.
  ///
  /// In en, this message translates to:
  /// **'Remote wipe erases chats, keys and Vault keys on the selected device on its next connection. The device is signed out and you see this notice on the next open. Sign in again to use Sargoshi on this device.'**
  String get alr20LearnMoreBody;

  /// No description provided for @accountSwitcherTitle.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get accountSwitcherTitle;

  /// No description provided for @accountSwitcherHint.
  ///
  /// In en, this message translates to:
  /// **'Long press the avatar to switch accounts'**
  String get accountSwitcherHint;

  /// No description provided for @accountSwitcherEmpty.
  ///
  /// In en, this message translates to:
  /// **'No accounts on this device'**
  String get accountSwitcherEmpty;

  /// No description provided for @accountSwitcherAdd.
  ///
  /// In en, this message translates to:
  /// **'Add another account'**
  String get accountSwitcherAdd;

  /// No description provided for @accountSwitcherCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current account'**
  String get accountSwitcherCurrent;

  /// No description provided for @accountSwitcherLocked.
  ///
  /// In en, this message translates to:
  /// **'Lock on'**
  String get accountSwitcherLocked;

  /// No description provided for @accountSwitcherLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load accounts.'**
  String get accountSwitcherLoadError;

  /// No description provided for @accountSwitcherSelected.
  ///
  /// In en, this message translates to:
  /// **'{name}, current account'**
  String accountSwitcherSelected(String name);

  /// No description provided for @contactsNotesAction.
  ///
  /// In en, this message translates to:
  /// **'Edit nickname and note'**
  String get contactsNotesAction;

  /// No description provided for @contactsNotesSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Nickname and private note'**
  String get contactsNotesSheetTitle;

  /// No description provided for @contactsNotesDescription.
  ///
  /// In en, this message translates to:
  /// **'Stored only on your devices. Sync uses your Recovery Kit key.'**
  String get contactsNotesDescription;

  /// No description provided for @contactsNicknameLabel.
  ///
  /// In en, this message translates to:
  /// **'Nickname'**
  String get contactsNicknameLabel;

  /// No description provided for @contactsNicknameHint.
  ///
  /// In en, this message translates to:
  /// **'Shown in your contact list'**
  String get contactsNicknameHint;

  /// No description provided for @contactsPrivateNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Private note'**
  String get contactsPrivateNoteLabel;

  /// No description provided for @contactsPrivateNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Only you can see this'**
  String get contactsPrivateNoteHint;

  /// No description provided for @contactsNotesSave.
  ///
  /// In en, this message translates to:
  /// **'Save notes'**
  String get contactsNotesSave;

  /// No description provided for @contactsNotesSaved.
  ///
  /// In en, this message translates to:
  /// **'Contact notes saved.'**
  String get contactsNotesSaved;

  /// No description provided for @contactsNotesFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Contact nickname and private note'**
  String get contactsNotesFieldLabel;

  /// No description provided for @contactsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search saved contacts'**
  String get contactsSearchHint;

  /// No description provided for @contactsSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved contacts match.'**
  String get contactsSearchEmpty;

  /// No description provided for @contactsNotesSyncAction.
  ///
  /// In en, this message translates to:
  /// **'Sync notes'**
  String get contactsNotesSyncAction;

  /// No description provided for @contactsNotesSynced.
  ///
  /// In en, this message translates to:
  /// **'Encrypted contact notes synced.'**
  String get contactsNotesSynced;

  /// No description provided for @contactsNotesSyncNoKey.
  ///
  /// In en, this message translates to:
  /// **'Create a Recovery Kit first to sync notes between your devices.'**
  String get contactsNotesSyncNoKey;

  /// No description provided for @contactsNotesSyncError.
  ///
  /// In en, this message translates to:
  /// **'Notes could not sync now. Try again.'**
  String get contactsNotesSyncError;

  /// No description provided for @contactsNotesSaveError.
  ///
  /// In en, this message translates to:
  /// **'Notes could not be saved. Try again.'**
  String get contactsNotesSaveError;

  /// No description provided for @notificationChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Sargoshi notifications for this account'**
  String get notificationChannelDescription;

  /// No description provided for @contactsPublicName.
  ///
  /// In en, this message translates to:
  /// **'Public name: {name}'**
  String contactsPublicName(String name);

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @alr01Title.
  ///
  /// In en, this message translates to:
  /// **'A new device was linked'**
  String get alr01Title;

  /// No description provided for @alr01Body.
  ///
  /// In en, this message translates to:
  /// **'Check the new device now. If it was not you, lock it out.'**
  String get alr01Body;

  /// No description provided for @alr03Title.
  ///
  /// In en, this message translates to:
  /// **'A sign-in code was requested'**
  String get alr03Title;

  /// No description provided for @alr03Body.
  ///
  /// In en, this message translates to:
  /// **'Tell us if you asked for this code.'**
  String get alr03Body;

  /// No description provided for @alr04Title.
  ///
  /// In en, this message translates to:
  /// **'Wrong Vault or app PIN 3 times'**
  String get alr04Title;

  /// No description provided for @alr04Body.
  ///
  /// In en, this message translates to:
  /// **'Try later or reset your PIN.'**
  String get alr04Body;

  /// No description provided for @alr07Title.
  ///
  /// In en, this message translates to:
  /// **'Registration lock or recovery key changed'**
  String get alr07Title;

  /// No description provided for @alr07Body.
  ///
  /// In en, this message translates to:
  /// **'Review the change now. If it was not you, lock it out.'**
  String get alr07Body;

  /// No description provided for @alr12Title.
  ///
  /// In en, this message translates to:
  /// **'Invite or call link about to expire'**
  String get alr12Title;

  /// No description provided for @alr12Body.
  ///
  /// In en, this message translates to:
  /// **'Make a new link so your contact can still join.'**
  String get alr12Body;

  /// No description provided for @alrActionReviewDevice.
  ///
  /// In en, this message translates to:
  /// **'Review device'**
  String get alrActionReviewDevice;

  /// No description provided for @alrActionThisWasntMe.
  ///
  /// In en, this message translates to:
  /// **'This wasn\'t me'**
  String get alrActionThisWasntMe;

  /// No description provided for @alrActionThisWasMe.
  ///
  /// In en, this message translates to:
  /// **'This was me'**
  String get alrActionThisWasMe;

  /// No description provided for @alrActionTryLater.
  ///
  /// In en, this message translates to:
  /// **'Try later'**
  String get alrActionTryLater;

  /// No description provided for @alrActionReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get alrActionReset;

  /// No description provided for @alrActionReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get alrActionReview;

  /// No description provided for @alrActionMakeNewLink.
  ///
  /// In en, this message translates to:
  /// **'Make a new link'**
  String get alrActionMakeNewLink;

  /// No description provided for @alrThisWasMeDone.
  ///
  /// In en, this message translates to:
  /// **'Marked as expected.'**
  String get alrThisWasMeDone;

  /// No description provided for @alrThisWasntMeDone.
  ///
  /// In en, this message translates to:
  /// **'Review your devices and lock out anything you do not know.'**
  String get alrThisWasntMeDone;

  /// No description provided for @alrActionClosed.
  ///
  /// In en, this message translates to:
  /// **'Alert closed.'**
  String get alrActionClosed;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Private chats, made for you'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Sargoshi keeps your chats, calls and Vault private.'**
  String get welcomeBody;

  /// No description provided for @welcomePage2Title.
  ///
  /// In en, this message translates to:
  /// **'Only your devices hold the keys'**
  String get welcomePage2Title;

  /// No description provided for @welcomePage2Body.
  ///
  /// In en, this message translates to:
  /// **'Your messages are sealed on your device. You choose who sees your profile.'**
  String get welcomePage2Body;

  /// No description provided for @welcomePage3Title.
  ///
  /// In en, this message translates to:
  /// **'Safe when a phone is lost'**
  String get welcomePage3Title;

  /// No description provided for @welcomePage3Body.
  ///
  /// In en, this message translates to:
  /// **'Sign out or wipe a lost phone from another device.'**
  String get welcomePage3Body;

  /// No description provided for @welcomeNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get welcomeNext;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get welcomeBack;

  /// No description provided for @welcomeSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get welcomeSkip;

  /// No description provided for @welcomeCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get welcomeCreateAccount;

  /// No description provided for @welcomeSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get welcomeSignIn;

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Secure setup'**
  String get setupTitle;

  /// No description provided for @setupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Three short steps protect your account.'**
  String get setupSubtitle;

  /// No description provided for @setupStepLockTitle.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get setupStepLockTitle;

  /// No description provided for @setupStepLockBody.
  ///
  /// In en, this message translates to:
  /// **'Add a PIN or biometrics so only you open Sargoshi.'**
  String get setupStepLockBody;

  /// No description provided for @setupStepRecoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Recovery key'**
  String get setupStepRecoveryTitle;

  /// No description provided for @setupStepRecoveryBody.
  ///
  /// In en, this message translates to:
  /// **'Save the 24-word key so you can sign in on a new device.'**
  String get setupStepRecoveryBody;

  /// No description provided for @setupStepVaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Vault'**
  String get setupStepVaultTitle;

  /// No description provided for @setupStepVaultBody.
  ///
  /// In en, this message translates to:
  /// **'Optional. Move important chats into an extra locked space.'**
  String get setupStepVaultBody;

  /// No description provided for @setupOpenLock.
  ///
  /// In en, this message translates to:
  /// **'Set up app lock'**
  String get setupOpenLock;

  /// No description provided for @setupOpenRecovery.
  ///
  /// In en, this message translates to:
  /// **'Show recovery key'**
  String get setupOpenRecovery;

  /// No description provided for @setupOpenVault.
  ///
  /// In en, this message translates to:
  /// **'Open Vault'**
  String get setupOpenVault;

  /// No description provided for @setupSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get setupSkip;

  /// No description provided for @setupDone.
  ///
  /// In en, this message translates to:
  /// **'Finish setup'**
  String get setupDone;

  /// No description provided for @setupReminder.
  ///
  /// In en, this message translates to:
  /// **'You can finish Secure setup later in Security centre.'**
  String get setupReminder;

  /// No description provided for @inactiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Inactive account'**
  String get inactiveTitle;

  /// No description provided for @inactiveBody.
  ///
  /// In en, this message translates to:
  /// **'Delete this account after 6, 12 or 24 months without use. We remind you at 30, 7 and 1 day.'**
  String get inactiveBody;

  /// No description provided for @inactiveOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get inactiveOff;

  /// No description provided for @inactiveMonths.
  ///
  /// In en, this message translates to:
  /// **'{months} months'**
  String inactiveMonths(int months);

  /// No description provided for @inactiveSave.
  ///
  /// In en, this message translates to:
  /// **'Save timer'**
  String get inactiveSave;

  /// No description provided for @inactiveSaved.
  ///
  /// In en, this message translates to:
  /// **'Inactive account timer saved.'**
  String get inactiveSaved;

  /// No description provided for @inactiveStillHere.
  ///
  /// In en, this message translates to:
  /// **'I am still here'**
  String get inactiveStillHere;

  /// No description provided for @inactiveCheckedIn.
  ///
  /// In en, this message translates to:
  /// **'Timer reset. We know you are still here.'**
  String get inactiveCheckedIn;

  /// No description provided for @inactiveDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{days} days left before deletion'**
  String inactiveDaysLeft(int days);

  /// No description provided for @inactiveReminder30.
  ///
  /// In en, this message translates to:
  /// **'Reminder: 30 days before deletion'**
  String get inactiveReminder30;

  /// No description provided for @inactiveReminder7.
  ///
  /// In en, this message translates to:
  /// **'Reminder: 7 days before deletion'**
  String get inactiveReminder7;

  /// No description provided for @inactiveReminder1.
  ///
  /// In en, this message translates to:
  /// **'Reminder: 1 day before deletion'**
  String get inactiveReminder1;

  /// No description provided for @inactiveError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the inactive account timer.'**
  String get inactiveError;

  /// No description provided for @inactiveOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Connect to change the timer.'**
  String get inactiveOffline;

  /// No description provided for @inactivePermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'This device cannot change the timer.'**
  String get inactivePermissionDenied;

  /// No description provided for @inactiveLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading inactive account timer'**
  String get inactiveLoading;

  /// No description provided for @inactiveEmpty.
  ///
  /// In en, this message translates to:
  /// **'The timer is off.'**
  String get inactiveEmpty;

  /// No description provided for @dataRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Request my data'**
  String get dataRequestTitle;

  /// No description provided for @dataRequestBody.
  ///
  /// In en, this message translates to:
  /// **'Get a copy of the data our servers hold about you as an encrypted file.'**
  String get dataRequestBody;

  /// No description provided for @dataRequestProgress.
  ///
  /// In en, this message translates to:
  /// **'Building your encrypted copy'**
  String get dataRequestProgress;

  /// No description provided for @dataRequestNeedPhrase.
  ///
  /// In en, this message translates to:
  /// **'Create a Recovery Kit first. The copy is encrypted with your recovery key.'**
  String get dataRequestNeedPhrase;

  /// No description provided for @dataRequestPhraseLabel.
  ///
  /// In en, this message translates to:
  /// **'Recovery Kit phrase'**
  String get dataRequestPhraseLabel;

  /// No description provided for @dataRequestPhraseHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your 24 words'**
  String get dataRequestPhraseHint;

  /// No description provided for @dataRequestAction.
  ///
  /// In en, this message translates to:
  /// **'Request my data'**
  String get dataRequestAction;

  /// No description provided for @dataRequestDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Your copy is ready'**
  String get dataRequestDoneTitle;

  /// No description provided for @dataRequestSummaryDevices.
  ///
  /// In en, this message translates to:
  /// **'Devices: {count}'**
  String dataRequestSummaryDevices(int count);

  /// No description provided for @dataRequestSummaryBackups.
  ///
  /// In en, this message translates to:
  /// **'Backup files: {count}'**
  String dataRequestSummaryBackups(int count);

  /// No description provided for @dataRequestSummaryReports.
  ///
  /// In en, this message translates to:
  /// **'Reports you sent: {count}'**
  String dataRequestSummaryReports(int count);

  /// No description provided for @dataRequestFileNotice.
  ///
  /// In en, this message translates to:
  /// **'Saved as an encrypted file in this app. Only your recovery key opens it.'**
  String get dataRequestFileNotice;

  /// No description provided for @dataRequestError.
  ///
  /// In en, this message translates to:
  /// **'Could not build your copy. Try again.'**
  String get dataRequestError;

  /// No description provided for @dataRequestOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Connect and try again.'**
  String get dataRequestOffline;

  /// No description provided for @dataRequestPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Storage permission is needed to save the copy.'**
  String get dataRequestPermissionDenied;

  /// No description provided for @dataRequestLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading data request'**
  String get dataRequestLoading;

  /// No description provided for @dataRequestEmpty.
  ///
  /// In en, this message translates to:
  /// **'No server data is ready yet.'**
  String get dataRequestEmpty;

  /// No description provided for @deleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteTitle;

  /// No description provided for @deleteBody.
  ///
  /// In en, this message translates to:
  /// **'Review what disappears before you delete this account.'**
  String get deleteBody;

  /// No description provided for @deleteDisappearsServer.
  ///
  /// In en, this message translates to:
  /// **'Account data on our servers'**
  String get deleteDisappearsServer;

  /// No description provided for @deleteDisappearsBackups.
  ///
  /// In en, this message translates to:
  /// **'Encrypted backup files on our servers'**
  String get deleteDisappearsBackups;

  /// No description provided for @deleteDisappearsVault.
  ///
  /// In en, this message translates to:
  /// **'Vault keys and Vault items'**
  String get deleteDisappearsVault;

  /// No description provided for @deleteExportFirst.
  ///
  /// In en, this message translates to:
  /// **'Get a copy first'**
  String get deleteExportFirst;

  /// No description provided for @deleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this account?'**
  String get deleteConfirmTitle;

  /// No description provided for @deleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'We keep a 7-day undo window. After 7 days, deletion is final.'**
  String get deleteConfirmBody;

  /// No description provided for @deleteConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteConfirmAction;

  /// No description provided for @deleteScheduled.
  ///
  /// In en, this message translates to:
  /// **'Deletion is scheduled. You have 7 days to undo.'**
  String get deleteScheduled;

  /// No description provided for @deleteUndoAction.
  ///
  /// In en, this message translates to:
  /// **'Undo deletion'**
  String get deleteUndoAction;

  /// No description provided for @deleteUndone.
  ///
  /// In en, this message translates to:
  /// **'Deletion cancelled. Your account stays.'**
  String get deleteUndone;

  /// No description provided for @deleteError.
  ///
  /// In en, this message translates to:
  /// **'Could not change deletion. Try again.'**
  String get deleteError;

  /// No description provided for @deleteOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Connect and try again.'**
  String get deleteOffline;

  /// No description provided for @deletePermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'This device cannot delete the account.'**
  String get deletePermissionDenied;

  /// No description provided for @deleteLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading deletion state'**
  String get deleteLoading;

  /// No description provided for @deleteEmpty.
  ///
  /// In en, this message translates to:
  /// **'No deletion is scheduled.'**
  String get deleteEmpty;

  /// No description provided for @deletePending.
  ///
  /// In en, this message translates to:
  /// **'Deletion pending. Undo before the 7-day window ends.'**
  String get deletePending;

  /// No description provided for @profileRequestData.
  ///
  /// In en, this message translates to:
  /// **'Request my data'**
  String get profileRequestData;

  /// No description provided for @profileDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get profileDeleteAccount;

  /// No description provided for @securityInactiveEntry.
  ///
  /// In en, this message translates to:
  /// **'Inactive account'**
  String get securityInactiveEntry;

  /// No description provided for @ste04Label.
  ///
  /// In en, this message translates to:
  /// **'Undo send'**
  String get ste04Label;

  /// No description provided for @stg07Label.
  ///
  /// In en, this message translates to:
  /// **'Waiting-to-send queue'**
  String get stg07Label;

  /// No description provided for @stg07Action.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get stg07Action;

  /// No description provided for @reactionPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a reaction'**
  String get reactionPickerTitle;

  /// No description provided for @reactionClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get reactionClose;

  /// No description provided for @reactionQuickFavourites.
  ///
  /// In en, this message translates to:
  /// **'Quick reactions'**
  String get reactionQuickFavourites;

  /// No description provided for @reactionRecents.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get reactionRecents;

  /// No description provided for @reactionSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by meaning'**
  String get reactionSearchHint;

  /// No description provided for @reactionSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No reactions match that meaning.'**
  String get reactionSearchEmpty;

  /// No description provided for @reactionError.
  ///
  /// In en, this message translates to:
  /// **'Could not load reactions. Try again.'**
  String get reactionError;

  /// No description provided for @reactionRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get reactionRetry;

  /// No description provided for @queueTitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting-to-send queue'**
  String get queueTitle;

  /// No description provided for @queueError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the queue. Try again.'**
  String get queueError;

  /// No description provided for @queueRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get queueRetry;

  /// No description provided for @queuePermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to send waiting messages.'**
  String get queuePermissionDenied;

  /// No description provided for @queueOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Messages wait in the queue and retry automatically.'**
  String get queueOffline;

  /// No description provided for @queueEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing is waiting'**
  String get queueEmptyTitle;

  /// No description provided for @queueEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Messages you send offline appear here until they are delivered.'**
  String get queueEmptyBody;

  /// No description provided for @queueWaitingCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 message waiting} other{{count} messages waiting}}'**
  String queueWaitingCount(int count);

  /// No description provided for @queueStatusRetrying.
  ///
  /// In en, this message translates to:
  /// **'Retrying in {seconds}s'**
  String queueStatusRetrying(int seconds);

  /// No description provided for @queueStatusWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting to send'**
  String get queueStatusWaiting;

  /// No description provided for @queueStatusNotSent.
  ///
  /// In en, this message translates to:
  /// **'Not sent'**
  String get queueStatusNotSent;

  /// No description provided for @queueWaitingForWifi.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Wi-Fi'**
  String get queueWaitingForWifi;

  /// No description provided for @queueWifiOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Large items wait for Wi-Fi.'**
  String get queueWifiOnlyHint;

  /// No description provided for @queueSendLaterWifi.
  ///
  /// In en, this message translates to:
  /// **'Send later on Wi-Fi'**
  String get queueSendLaterWifi;

  /// No description provided for @queueMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get queueMoveUp;

  /// No description provided for @queueMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get queueMoveDown;

  /// No description provided for @queueSendNow.
  ///
  /// In en, this message translates to:
  /// **'Send now'**
  String get queueSendNow;

  /// No description provided for @queueCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get queueCancel;

  /// No description provided for @queueKindEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get queueKindEdit;

  /// No description provided for @queueKindDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get queueKindDelete;

  /// No description provided for @queueKindReaction.
  ///
  /// In en, this message translates to:
  /// **'Reaction'**
  String get queueKindReaction;

  /// No description provided for @chatPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'This device cannot send messages. Sign in again.'**
  String get chatPermissionDenied;

  /// No description provided for @chatError.
  ///
  /// In en, this message translates to:
  /// **'Could not load messages. Try again.'**
  String get chatError;

  /// No description provided for @chatRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get chatRetry;

  /// No description provided for @chatSettingsAction.
  ///
  /// In en, this message translates to:
  /// **'Chat settings'**
  String get chatSettingsAction;

  /// No description provided for @chatSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Chat settings'**
  String get chatSettingsTitle;

  /// No description provided for @chatMenuClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get chatMenuClose;

  /// No description provided for @chatMenuTitle.
  ///
  /// In en, this message translates to:
  /// **'Message actions'**
  String get chatMenuTitle;

  /// No description provided for @chatMenuReply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get chatMenuReply;

  /// No description provided for @chatMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get chatMenuEdit;

  /// No description provided for @chatMenuReact.
  ///
  /// In en, this message translates to:
  /// **'React'**
  String get chatMenuReact;

  /// No description provided for @chatMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete for everyone'**
  String get chatMenuDelete;

  /// No description provided for @chatMentionLabel.
  ///
  /// In en, this message translates to:
  /// **'Mention suggestions'**
  String get chatMentionLabel;

  /// No description provided for @chatOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Messages will retry automatically.'**
  String get chatOffline;

  /// No description provided for @chatEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Say salam'**
  String get chatEmptyTitle;

  /// No description provided for @chatEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Send the first message in this chat.'**
  String get chatEmptyBody;

  /// No description provided for @chatInputHint.
  ///
  /// In en, this message translates to:
  /// **'Type a message'**
  String get chatInputHint;

  /// No description provided for @chatSendLabel.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSendLabel;

  /// No description provided for @chatUndoLabel.
  ///
  /// In en, this message translates to:
  /// **'Undo send'**
  String get chatUndoLabel;

  /// No description provided for @chatEditLabel.
  ///
  /// In en, this message translates to:
  /// **'Editing message'**
  String get chatEditLabel;

  /// No description provided for @chatReplyLabel.
  ///
  /// In en, this message translates to:
  /// **'Replying to'**
  String get chatReplyLabel;

  /// No description provided for @chatCancelLabel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get chatCancelLabel;

  /// No description provided for @chatMessageEdited.
  ///
  /// In en, this message translates to:
  /// **'edited'**
  String get chatMessageEdited;

  /// No description provided for @chatMessageDeleted.
  ///
  /// In en, this message translates to:
  /// **'This message was deleted'**
  String get chatMessageDeleted;

  /// No description provided for @chatHideTombstone.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get chatHideTombstone;

  /// No description provided for @chatStatusUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo available'**
  String get chatStatusUndo;

  /// No description provided for @chatStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting to send'**
  String get chatStatusPending;

  /// No description provided for @chatStatusSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get chatStatusSent;

  /// No description provided for @chatStatusDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get chatStatusDelivered;

  /// No description provided for @chatStatusRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get chatStatusRead;

  /// No description provided for @chatStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Not sent'**
  String get chatStatusFailed;

  /// No description provided for @chatStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Not sent'**
  String get chatStatusCancelled;

  /// No description provided for @chatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get chatsTitle;

  /// No description provided for @chatsError.
  ///
  /// In en, this message translates to:
  /// **'Could not load chats. Try again.'**
  String get chatsError;

  /// No description provided for @chatsRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get chatsRetry;

  /// No description provided for @chatsOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Chats show what is saved on this device.'**
  String get chatsOffline;

  /// No description provided for @chatsPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to see your chats.'**
  String get chatsPermissionDenied;

  /// No description provided for @chatsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No chats yet'**
  String get chatsEmptyTitle;

  /// No description provided for @chatsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Start a chat from a contact to see it here.'**
  String get chatsEmptyBody;

  /// No description provided for @chatsAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get chatsAll;

  /// No description provided for @chatsUnreadOnly.
  ///
  /// In en, this message translates to:
  /// **'Unread only'**
  String get chatsUnreadOnly;

  /// No description provided for @chatsUnreadEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No unread chats'**
  String get chatsUnreadEmptyTitle;

  /// No description provided for @chatsUnreadEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'You are all caught up.'**
  String get chatsUnreadEmptyBody;

  /// No description provided for @chatsArchivedTitle.
  ///
  /// In en, this message translates to:
  /// **'Archived chats'**
  String get chatsArchivedTitle;

  /// No description provided for @chatsArchivedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No archived chats'**
  String get chatsArchivedEmptyTitle;

  /// No description provided for @chatsArchivedEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Chats you archive appear here.'**
  String get chatsArchivedEmptyBody;

  /// No description provided for @chatsFoldersTitle.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get chatsFoldersTitle;

  /// No description provided for @chatsFoldersAction.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get chatsFoldersAction;

  /// No description provided for @chatsArchivedAction.
  ///
  /// In en, this message translates to:
  /// **'Archived chats'**
  String get chatsArchivedAction;

  /// No description provided for @chatListOptions.
  ///
  /// In en, this message translates to:
  /// **'Chat list options'**
  String get chatListOptions;

  /// No description provided for @densityLabel.
  ///
  /// In en, this message translates to:
  /// **'Chat list density'**
  String get densityLabel;

  /// No description provided for @densityCompact.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get densityCompact;

  /// No description provided for @densityComfortable.
  ///
  /// In en, this message translates to:
  /// **'Comfortable'**
  String get densityComfortable;

  /// No description provided for @densityCards.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get densityCards;

  /// No description provided for @densityLivePreview.
  ///
  /// In en, this message translates to:
  /// **'Live preview'**
  String get densityLivePreview;

  /// No description provided for @ste30Label.
  ///
  /// In en, this message translates to:
  /// **'Chat list density'**
  String get ste30Label;

  /// No description provided for @ste12Label.
  ///
  /// In en, this message translates to:
  /// **'Archived chats'**
  String get ste12Label;

  /// No description provided for @ste13Label.
  ///
  /// In en, this message translates to:
  /// **'Chat folders'**
  String get ste13Label;

  /// No description provided for @stf03Label.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get stf03Label;

  /// No description provided for @archiveStay.
  ///
  /// In en, this message translates to:
  /// **'Stay archived'**
  String get archiveStay;

  /// No description provided for @archiveUnarchiveOnMessage.
  ///
  /// In en, this message translates to:
  /// **'Unarchive on new message'**
  String get archiveUnarchiveOnMessage;

  /// No description provided for @chatMuteOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get chatMuteOff;

  /// No description provided for @chatMuteOneHour.
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get chatMuteOneHour;

  /// No description provided for @chatMuteEightHours.
  ///
  /// In en, this message translates to:
  /// **'8 hours'**
  String get chatMuteEightHours;

  /// No description provided for @chatMuteOneWeek.
  ///
  /// In en, this message translates to:
  /// **'1 week'**
  String get chatMuteOneWeek;

  /// No description provided for @chatMuteAlways.
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get chatMuteAlways;

  /// No description provided for @chatMuteUntilRead.
  ///
  /// In en, this message translates to:
  /// **'Until I read'**
  String get chatMuteUntilRead;

  /// No description provided for @chatMuteTitle.
  ///
  /// In en, this message translates to:
  /// **'Mute notifications'**
  String get chatMuteTitle;

  /// No description provided for @chatPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get chatPin;

  /// No description provided for @chatUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get chatUnpin;

  /// No description provided for @chatArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get chatArchive;

  /// No description provided for @chatUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get chatUnarchive;

  /// No description provided for @chatMarkUnread.
  ///
  /// In en, this message translates to:
  /// **'Mark as unread'**
  String get chatMarkUnread;

  /// No description provided for @chatMarkRead.
  ///
  /// In en, this message translates to:
  /// **'Mark as read'**
  String get chatMarkRead;

  /// No description provided for @chatMoveToFolder.
  ///
  /// In en, this message translates to:
  /// **'Move to folder'**
  String get chatMoveToFolder;

  /// No description provided for @chatLabelColor.
  ///
  /// In en, this message translates to:
  /// **'Label colour'**
  String get chatLabelColor;

  /// No description provided for @chatActionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Chat actions'**
  String get chatActionsTitle;

  /// No description provided for @chatPinnedLabel.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get chatPinnedLabel;

  /// No description provided for @pinLimitReached.
  ///
  /// In en, this message translates to:
  /// **'You can pin up to 5 chats.'**
  String get pinLimitReached;

  /// No description provided for @folderNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get folderNameLabel;

  /// No description provided for @folderNameHint.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get folderNameHint;

  /// No description provided for @folderIconLabel.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get folderIconLabel;

  /// No description provided for @folderColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get folderColorLabel;

  /// No description provided for @folderRuleLabel.
  ///
  /// In en, this message translates to:
  /// **'Rule'**
  String get folderRuleLabel;

  /// No description provided for @folderRuleManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get folderRuleManual;

  /// No description provided for @folderRuleUnread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get folderRuleUnread;

  /// No description provided for @folderRuleMuted.
  ///
  /// In en, this message translates to:
  /// **'Muted'**
  String get folderRuleMuted;

  /// No description provided for @folderRulePinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get folderRulePinned;

  /// No description provided for @folderCreate.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get folderCreate;

  /// No description provided for @folderEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit folder'**
  String get folderEdit;

  /// No description provided for @folderSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get folderSave;

  /// No description provided for @folderCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get folderCancel;

  /// No description provided for @folderDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get folderDelete;

  /// No description provided for @folderDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete folder?'**
  String get folderDeleteTitle;

  /// No description provided for @folderDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Chats in this folder stay in your chat list.'**
  String get folderDeleteBody;

  /// No description provided for @foldersEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No folders yet'**
  String get foldersEmptyTitle;

  /// No description provided for @foldersEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create a folder to group chats by topic or rule.'**
  String get foldersEmptyBody;

  /// No description provided for @foldersError.
  ///
  /// In en, this message translates to:
  /// **'Could not load folders. Try again.'**
  String get foldersError;

  /// No description provided for @foldersUnreadCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unread} other{{count} unread}}'**
  String foldersUnreadCount(int count);

  /// No description provided for @folderMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get folderMoveUp;

  /// No description provided for @folderMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get folderMoveDown;

  /// No description provided for @swipeSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Swipe actions'**
  String get swipeSettingsTitle;

  /// No description provided for @swipeRightLabel.
  ///
  /// In en, this message translates to:
  /// **'Swipe right'**
  String get swipeRightLabel;

  /// No description provided for @swipeLeftLabel.
  ///
  /// In en, this message translates to:
  /// **'Swipe left'**
  String get swipeLeftLabel;

  /// No description provided for @swipeArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get swipeArchive;

  /// No description provided for @swipePin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get swipePin;

  /// No description provided for @swipeMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get swipeMute;

  /// No description provided for @swipeMarkUnread.
  ///
  /// In en, this message translates to:
  /// **'Mark as unread'**
  String get swipeMarkUnread;

  /// No description provided for @swipeNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get swipeNone;

  /// No description provided for @swipePreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Swipe actions'**
  String get swipePreviewTitle;

  /// No description provided for @swipePreviewBody.
  ///
  /// In en, this message translates to:
  /// **'Swipe right to {right}. Swipe left to {left}. You can change this later.'**
  String swipePreviewBody(String right, String left);

  /// No description provided for @swipePreviewOk.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get swipePreviewOk;

  /// No description provided for @labelColorNone.
  ///
  /// In en, this message translates to:
  /// **'No colour'**
  String get labelColorNone;

  /// No description provided for @labelColorAccent.
  ///
  /// In en, this message translates to:
  /// **'Accent'**
  String get labelColorAccent;

  /// No description provided for @labelColorInfo.
  ///
  /// In en, this message translates to:
  /// **'Sky'**
  String get labelColorInfo;

  /// No description provided for @labelColorSuccess.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get labelColorSuccess;

  /// No description provided for @labelColorWarning.
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get labelColorWarning;

  /// No description provided for @labelColorDanger.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get labelColorDanger;

  /// No description provided for @labelColorVault.
  ///
  /// In en, this message translates to:
  /// **'Vault'**
  String get labelColorVault;

  /// No description provided for @stb06Label.
  ///
  /// In en, this message translates to:
  /// **'Read receipts'**
  String get stb06Label;

  /// No description provided for @stb07Label.
  ///
  /// In en, this message translates to:
  /// **'Typing indicator'**
  String get stb07Label;

  /// No description provided for @stb08Label.
  ///
  /// In en, this message translates to:
  /// **'Link previews'**
  String get stb08Label;

  /// No description provided for @stb25Label.
  ///
  /// In en, this message translates to:
  /// **'Activity indicators'**
  String get stb25Label;

  /// No description provided for @stb25Typing.
  ///
  /// In en, this message translates to:
  /// **'Typing'**
  String get stb25Typing;

  /// No description provided for @stb25Recording.
  ///
  /// In en, this message translates to:
  /// **'Recording a voice note'**
  String get stb25Recording;

  /// No description provided for @stb25Media.
  ///
  /// In en, this message translates to:
  /// **'Choosing media'**
  String get stb25Media;

  /// No description provided for @ste42Label.
  ///
  /// In en, this message translates to:
  /// **'Show their local time'**
  String get ste42Label;

  /// No description provided for @ste06Label.
  ///
  /// In en, this message translates to:
  /// **'Rich text'**
  String get ste06Label;

  /// No description provided for @chatContactCard.
  ///
  /// In en, this message translates to:
  /// **'Contact card'**
  String get chatContactCard;

  /// No description provided for @chatDraftBadge.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get chatDraftBadge;

  /// No description provided for @chatDraftPreview.
  ///
  /// In en, this message translates to:
  /// **'Draft: {text}'**
  String chatDraftPreview(String text);

  /// No description provided for @chatDraftDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard draft'**
  String get chatDraftDiscard;

  /// No description provided for @chatDeliveryTimelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Delivery details'**
  String get chatDeliveryTimelineTitle;

  /// No description provided for @chatReceiptSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get chatReceiptSent;

  /// No description provided for @chatReceiptDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get chatReceiptDelivered;

  /// No description provided for @chatReceiptRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get chatReceiptRead;

  /// No description provided for @chatReceiptNotShown.
  ///
  /// In en, this message translates to:
  /// **'Hidden by your receipt settings'**
  String get chatReceiptNotShown;

  /// No description provided for @chatSendDeliveredLabel.
  ///
  /// In en, this message translates to:
  /// **'Delivered receipts'**
  String get chatSendDeliveredLabel;

  /// No description provided for @chatSendReadLabel.
  ///
  /// In en, this message translates to:
  /// **'Read receipts'**
  String get chatSendReadLabel;

  /// No description provided for @chatReceiptsResetDefault.
  ///
  /// In en, this message translates to:
  /// **'Use contact default'**
  String get chatReceiptsResetDefault;

  /// No description provided for @chatReceiptsSaveContact.
  ///
  /// In en, this message translates to:
  /// **'Save as contact default'**
  String get chatReceiptsSaveContact;

  /// No description provided for @chatTheirTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Their local time'**
  String get chatTheirTimeLabel;

  /// No description provided for @chatTheirTimeQuiet.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours now'**
  String get chatTheirTimeQuiet;

  /// No description provided for @chatShareLocalTime.
  ///
  /// In en, this message translates to:
  /// **'Share my local time'**
  String get chatShareLocalTime;

  /// No description provided for @chatForwardBlockLabel.
  ///
  /// In en, this message translates to:
  /// **'Block forwarding'**
  String get chatForwardBlockLabel;

  /// No description provided for @chatTypingOne.
  ///
  /// In en, this message translates to:
  /// **'{name} is typing'**
  String chatTypingOne(String name);

  /// No description provided for @chatTypingTwo.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second} are typing'**
  String chatTypingTwo(String first, String second);

  /// No description provided for @chatTypingMany.
  ///
  /// In en, this message translates to:
  /// **'{first}, {second} and {count} more are typing'**
  String chatTypingMany(String first, String second, int count);

  /// No description provided for @chatRecordingOne.
  ///
  /// In en, this message translates to:
  /// **'{name} is recording a voice note'**
  String chatRecordingOne(String name);

  /// No description provided for @chatRecordingTwo.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second} are recording a voice note'**
  String chatRecordingTwo(String first, String second);

  /// No description provided for @chatRecordingMany.
  ///
  /// In en, this message translates to:
  /// **'{first}, {second} and {count} more are recording a voice note'**
  String chatRecordingMany(String first, String second, int count);

  /// No description provided for @chatChoosingOne.
  ///
  /// In en, this message translates to:
  /// **'{name} is choosing a photo or video'**
  String chatChoosingOne(String name);

  /// No description provided for @chatChoosingTwo.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second} are choosing a photo or video'**
  String chatChoosingTwo(String first, String second);

  /// No description provided for @chatChoosingMany.
  ///
  /// In en, this message translates to:
  /// **'{first}, {second} and {count} more are choosing a photo or video'**
  String chatChoosingMany(String first, String second, int count);

  /// No description provided for @chatLinkPreviewUnsafe.
  ///
  /// In en, this message translates to:
  /// **'This link looks unsafe. Tap to show the address.'**
  String get chatLinkPreviewUnsafe;

  /// No description provided for @chatLinkPreviewLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading link preview'**
  String get chatLinkPreviewLoading;

  /// No description provided for @chatLinkPreviewShow.
  ///
  /// In en, this message translates to:
  /// **'Show link'**
  String get chatLinkPreviewShow;

  /// No description provided for @chatMenuForward.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get chatMenuForward;

  /// No description provided for @chatMenuQuote.
  ///
  /// In en, this message translates to:
  /// **'Quote part'**
  String get chatMenuQuote;

  /// No description provided for @chatMenuCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get chatMenuCopy;

  /// No description provided for @chatMenuShareContact.
  ///
  /// In en, this message translates to:
  /// **'Share a contact'**
  String get chatMenuShareContact;

  /// No description provided for @chatMenuSilent.
  ///
  /// In en, this message translates to:
  /// **'Send silently'**
  String get chatMenuSilent;

  /// No description provided for @chatCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get chatCopied;

  /// No description provided for @chatSearchAction.
  ///
  /// In en, this message translates to:
  /// **'Search in chat'**
  String get chatSearchAction;

  /// No description provided for @chatSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search in chat'**
  String get chatSearchTitle;

  /// No description provided for @chatForwardedLabel.
  ///
  /// In en, this message translates to:
  /// **'Forwarded'**
  String get chatForwardedLabel;

  /// No description provided for @chatQuoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Quoted'**
  String get chatQuoteLabel;

  /// No description provided for @chatQuoteSelectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Select text to quote'**
  String get chatQuoteSelectionTitle;

  /// No description provided for @chatQuoteSelectionHint.
  ///
  /// In en, this message translates to:
  /// **'Long-press and drag the handles to choose the part.'**
  String get chatQuoteSelectionHint;

  /// No description provided for @chatQuoteAction.
  ///
  /// In en, this message translates to:
  /// **'Quote'**
  String get chatQuoteAction;

  /// No description provided for @chatQuoteCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get chatQuoteCancel;

  /// No description provided for @chatQuoteLinkLabel.
  ///
  /// In en, this message translates to:
  /// **'Original message'**
  String get chatQuoteLinkLabel;

  /// No description provided for @richTextLabel.
  ///
  /// In en, this message translates to:
  /// **'Rich text'**
  String get richTextLabel;

  /// No description provided for @richBold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get richBold;

  /// No description provided for @richItalic.
  ///
  /// In en, this message translates to:
  /// **'Italic'**
  String get richItalic;

  /// No description provided for @richMonospace.
  ///
  /// In en, this message translates to:
  /// **'Monospace'**
  String get richMonospace;

  /// No description provided for @richStrikethrough.
  ///
  /// In en, this message translates to:
  /// **'Strikethrough'**
  String get richStrikethrough;

  /// No description provided for @richQuote.
  ///
  /// In en, this message translates to:
  /// **'Quote block'**
  String get richQuote;

  /// No description provided for @richSpoiler.
  ///
  /// In en, this message translates to:
  /// **'Spoiler'**
  String get richSpoiler;

  /// No description provided for @richSpoilerReveal.
  ///
  /// In en, this message translates to:
  /// **'Tap to show spoiler'**
  String get richSpoilerReveal;

  /// No description provided for @richSpoilerHide.
  ///
  /// In en, this message translates to:
  /// **'Tap to hide spoiler'**
  String get richSpoilerHide;

  /// No description provided for @silentSendTitle.
  ///
  /// In en, this message translates to:
  /// **'Silent send'**
  String get silentSendTitle;

  /// No description provided for @silentSendLabel.
  ///
  /// In en, this message translates to:
  /// **'Send without a notification'**
  String get silentSendLabel;

  /// No description provided for @silentSendRemember.
  ///
  /// In en, this message translates to:
  /// **'Remember for this chat'**
  String get silentSendRemember;

  /// No description provided for @silentSendBadge.
  ///
  /// In en, this message translates to:
  /// **'Silent'**
  String get silentSendBadge;

  /// No description provided for @forwardPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Forward to'**
  String get forwardPickerTitle;

  /// No description provided for @forwardPickerSearch.
  ///
  /// In en, this message translates to:
  /// **'Search chats'**
  String get forwardPickerSearch;

  /// No description provided for @forwardPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'What they will see'**
  String get forwardPreviewTitle;

  /// No description provided for @forwardNoTargets.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one chat.'**
  String get forwardNoTargets;

  /// No description provided for @forwardBlockedTarget.
  ///
  /// In en, this message translates to:
  /// **'Some chats block forwarding: {names}'**
  String forwardBlockedTarget(String names);

  /// No description provided for @forwardTooMany.
  ///
  /// In en, this message translates to:
  /// **'You can forward to up to {count} chats.'**
  String forwardTooMany(int count);

  /// No description provided for @forwardSend.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get forwardSend;

  /// No description provided for @forwardEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No chats yet'**
  String get forwardEmptyTitle;

  /// No description provided for @forwardEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Start a chat to forward messages.'**
  String get forwardEmptyBody;

  /// No description provided for @forwardError.
  ///
  /// In en, this message translates to:
  /// **'Could not load chats.'**
  String get forwardError;

  /// No description provided for @forwardBlockedChat.
  ///
  /// In en, this message translates to:
  /// **'Forwarding blocked'**
  String get forwardBlockedChat;

  /// No description provided for @forwardRecipientCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String forwardRecipientCount(int count);

  /// No description provided for @forwardPreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Forwarded message'**
  String get forwardPreviewLabel;

  /// No description provided for @contactShareTitle.
  ///
  /// In en, this message translates to:
  /// **'Share a contact'**
  String get contactShareTitle;

  /// No description provided for @contactShareEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved contacts yet.'**
  String get contactShareEmpty;

  /// No description provided for @contactShareFields.
  ///
  /// In en, this message translates to:
  /// **'Fields to show'**
  String get contactShareFields;

  /// No description provided for @contactShareName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get contactShareName;

  /// No description provided for @contactShareUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get contactShareUsername;

  /// No description provided for @contactShareBio.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get contactShareBio;

  /// No description provided for @contactShareSend.
  ///
  /// In en, this message translates to:
  /// **'Send card'**
  String get contactShareSend;

  /// No description provided for @contactCardScan.
  ///
  /// In en, this message translates to:
  /// **'Scan to open profile'**
  String get contactCardScan;

  /// No description provided for @searchGlobalTitle.
  ///
  /// In en, this message translates to:
  /// **'Search messages'**
  String get searchGlobalTitle;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search messages'**
  String get searchHint;

  /// No description provided for @searchRecentTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get searchRecentTitle;

  /// No description provided for @searchRecentClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get searchRecentClear;

  /// No description provided for @searchEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No messages found'**
  String get searchEmptyTitle;

  /// No description provided for @searchEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Try a shorter word or another spelling.'**
  String get searchEmptyBody;

  /// No description provided for @searchStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Type to search'**
  String get searchStartTitle;

  /// No description provided for @searchStartBody.
  ///
  /// In en, this message translates to:
  /// **'Results show from the first letter.'**
  String get searchStartBody;

  /// No description provided for @searchError.
  ///
  /// In en, this message translates to:
  /// **'Search failed. Try again.'**
  String get searchError;

  /// No description provided for @searchOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Local search needs the database.'**
  String get searchOffline;

  /// No description provided for @searchPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Search is locked. Unlock the app to search.'**
  String get searchPermissionDenied;

  /// No description provided for @searchRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get searchRetry;

  /// No description provided for @searchResultCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 result} other{{count} results}}'**
  String searchResultCount(int count);

  /// No description provided for @searchLoading.
  ///
  /// In en, this message translates to:
  /// **'Searching'**
  String get searchLoading;

  /// No description provided for @searchOpenChat.
  ///
  /// In en, this message translates to:
  /// **'Open chat'**
  String get searchOpenChat;

  /// No description provided for @chatScheduleAction.
  ///
  /// In en, this message translates to:
  /// **'Schedule message'**
  String get chatScheduleAction;

  /// No description provided for @scheduleSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Schedule message'**
  String get scheduleSheetTitle;

  /// No description provided for @schedulePresetTonight.
  ///
  /// In en, this message translates to:
  /// **'Tonight, 8:00 PM'**
  String get schedulePresetTonight;

  /// No description provided for @schedulePresetTomorrowMorning.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow morning, 8:00 AM'**
  String get schedulePresetTomorrowMorning;

  /// No description provided for @schedulePresetAfterFajr.
  ///
  /// In en, this message translates to:
  /// **'After Fajr, 5:00 AM'**
  String get schedulePresetAfterFajr;

  /// No description provided for @schedulePresetCustom.
  ///
  /// In en, this message translates to:
  /// **'Pick date and time'**
  String get schedulePresetCustom;

  /// No description provided for @scheduleAtLabel.
  ///
  /// In en, this message translates to:
  /// **'Sends on {dateTime}'**
  String scheduleAtLabel(String dateTime);

  /// No description provided for @scheduleCapsuleToggle.
  ///
  /// In en, this message translates to:
  /// **'Time capsule'**
  String get scheduleCapsuleToggle;

  /// No description provided for @scheduleCapsuleHint.
  ///
  /// In en, this message translates to:
  /// **'Delivers now and opens on the date you choose.'**
  String get scheduleCapsuleHint;

  /// No description provided for @scheduleCapsuleCover.
  ///
  /// In en, this message translates to:
  /// **'Time capsule. Opens on {date}'**
  String scheduleCapsuleCover(String date);

  /// No description provided for @scheduleConfirm.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get scheduleConfirm;

  /// No description provided for @scheduleMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Type a message to schedule'**
  String get scheduleMessageHint;

  /// No description provided for @scheduleSending.
  ///
  /// In en, this message translates to:
  /// **'Scheduling'**
  String get scheduleSending;

  /// No description provided for @scheduleTimeZoneNote.
  ///
  /// In en, this message translates to:
  /// **'Times use this phone time zone ({offset}).'**
  String scheduleTimeZoneNote(String offset);

  /// No description provided for @scheduleErrorOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Connect to schedule this message.'**
  String get scheduleErrorOffline;

  /// No description provided for @scheduleErrorPermission.
  ///
  /// In en, this message translates to:
  /// **'You are not allowed to schedule messages.'**
  String get scheduleErrorPermission;

  /// No description provided for @scheduleErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'The message could not be scheduled. Try again.'**
  String get scheduleErrorGeneric;

  /// No description provided for @scheduleUpcomingNone.
  ///
  /// In en, this message translates to:
  /// **'No scheduled messages in this chat.'**
  String get scheduleUpcomingNone;

  /// No description provided for @scheduleCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel schedule'**
  String get scheduleCancel;

  /// No description provided for @scheduleClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get scheduleClose;

  /// No description provided for @chatMenuRemind.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get chatMenuRemind;

  /// No description provided for @reminderSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get reminderSheetTitle;

  /// No description provided for @reminderPresetHour.
  ///
  /// In en, this message translates to:
  /// **'In 1 hour'**
  String get reminderPresetHour;

  /// No description provided for @reminderPresetTonight.
  ///
  /// In en, this message translates to:
  /// **'Tonight, 8:00 PM'**
  String get reminderPresetTonight;

  /// No description provided for @reminderPresetTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow morning, 8:00 AM'**
  String get reminderPresetTomorrow;

  /// No description provided for @reminderPresetCustom.
  ///
  /// In en, this message translates to:
  /// **'Pick date and time'**
  String get reminderPresetCustom;

  /// No description provided for @reminderAtLabel.
  ///
  /// In en, this message translates to:
  /// **'Reminds you on {dateTime}'**
  String reminderAtLabel(String dateTime);

  /// No description provided for @reminderActiveNote.
  ///
  /// In en, this message translates to:
  /// **'Reminder set for {dateTime}'**
  String reminderActiveNote(String dateTime);

  /// No description provided for @reminderSave.
  ///
  /// In en, this message translates to:
  /// **'Save reminder'**
  String get reminderSave;

  /// No description provided for @reminderCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel reminder'**
  String get reminderCancel;

  /// No description provided for @reminderSnooze.
  ///
  /// In en, this message translates to:
  /// **'Snooze 10 minutes'**
  String get reminderSnooze;

  /// No description provided for @reminderEmpty.
  ///
  /// In en, this message translates to:
  /// **'No reminders on this message yet.'**
  String get reminderEmpty;

  /// No description provided for @reminderErrorOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. The reminder is stored and will retry.'**
  String get reminderErrorOffline;

  /// No description provided for @reminderErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'The reminder could not be saved.'**
  String get reminderErrorGeneric;

  /// No description provided for @chatMenuInfo.
  ///
  /// In en, this message translates to:
  /// **'Message info'**
  String get chatMenuInfo;

  /// No description provided for @ste15Label.
  ///
  /// In en, this message translates to:
  /// **'Message info'**
  String get ste15Label;

  /// No description provided for @msgInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Message info'**
  String get msgInfoTitle;

  /// No description provided for @msgInfoTimelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get msgInfoTimelineTitle;

  /// No description provided for @msgInfoCounts.
  ///
  /// In en, this message translates to:
  /// **'Delivered to {delivered} of {total}. Read by {read}.'**
  String msgInfoCounts(int delivered, int total, int read);

  /// No description provided for @msgInfoCountsOnly.
  ///
  /// In en, this message translates to:
  /// **'This group has {total} members. Above 50 members, only counts show.'**
  String msgInfoCountsOnly(int total);

  /// No description provided for @msgInfoMembersTitle.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get msgInfoMembersTitle;

  /// No description provided for @msgInfoMemberDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered {time}'**
  String msgInfoMemberDelivered(String time);

  /// No description provided for @msgInfoMemberRead.
  ///
  /// In en, this message translates to:
  /// **'Read {time}'**
  String msgInfoMemberRead(String time);

  /// No description provided for @msgInfoMemberPending.
  ///
  /// In en, this message translates to:
  /// **'Not delivered yet'**
  String get msgInfoMemberPending;

  /// No description provided for @msgInfoEmpty.
  ///
  /// In en, this message translates to:
  /// **'No delivery details yet.'**
  String get msgInfoEmpty;

  /// No description provided for @msgInfoLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading message info'**
  String get msgInfoLoading;

  /// No description provided for @msgInfoRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get msgInfoRetry;

  /// No description provided for @msgInfoError.
  ///
  /// In en, this message translates to:
  /// **'Message info could not load.'**
  String get msgInfoError;

  /// No description provided for @msgInfoOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Message info needs the network.'**
  String get msgInfoOffline;

  /// No description provided for @msgInfoPermission.
  ///
  /// In en, this message translates to:
  /// **'Message info is not allowed right now.'**
  String get msgInfoPermission;

  /// No description provided for @msgInfoDisabled.
  ///
  /// In en, this message translates to:
  /// **'Message info is off. Turn it on in Chat settings.'**
  String get msgInfoDisabled;

  /// No description provided for @msgInfoClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get msgInfoClose;

  /// No description provided for @ste14Label.
  ///
  /// In en, this message translates to:
  /// **'Wallpaper and accent'**
  String get ste14Label;

  /// No description provided for @appearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Wallpaper and accent'**
  String get appearanceTitle;

  /// No description provided for @appearancePerChat.
  ///
  /// In en, this message translates to:
  /// **'Per-chat wallpaper and accent'**
  String get appearancePerChat;

  /// No description provided for @appearancePerChatHint.
  ///
  /// In en, this message translates to:
  /// **'Off uses the theme default for this chat.'**
  String get appearancePerChatHint;

  /// No description provided for @appearanceWallpaperTitle.
  ///
  /// In en, this message translates to:
  /// **'Wallpaper'**
  String get appearanceWallpaperTitle;

  /// No description provided for @appearanceAccentTitle.
  ///
  /// In en, this message translates to:
  /// **'Accent colour'**
  String get appearanceAccentTitle;

  /// No description provided for @appearanceReset.
  ///
  /// In en, this message translates to:
  /// **'Reset to theme default'**
  String get appearanceReset;

  /// No description provided for @appearanceDefault.
  ///
  /// In en, this message translates to:
  /// **'Theme default'**
  String get appearanceDefault;

  /// No description provided for @appearanceStaticNote.
  ///
  /// In en, this message translates to:
  /// **'Wallpapers are static and tuned for Urdu text legibility.'**
  String get appearanceStaticNote;

  /// No description provided for @appearanceClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get appearanceClose;

  /// No description provided for @wallpaperDuskBlur.
  ///
  /// In en, this message translates to:
  /// **'Dusk blur'**
  String get wallpaperDuskBlur;

  /// No description provided for @wallpaperHarborBlur.
  ///
  /// In en, this message translates to:
  /// **'Harbor blur'**
  String get wallpaperHarborBlur;

  /// No description provided for @wallpaperParchmentGrain.
  ///
  /// In en, this message translates to:
  /// **'Parchment grain'**
  String get wallpaperParchmentGrain;

  /// No description provided for @wallpaperSabzMotif.
  ///
  /// In en, this message translates to:
  /// **'Sabz motif'**
  String get wallpaperSabzMotif;

  /// No description provided for @wallpaperAmoledDim.
  ///
  /// In en, this message translates to:
  /// **'AMOLED dim'**
  String get wallpaperAmoledDim;

  /// No description provided for @appearanceAccentDawn.
  ///
  /// In en, this message translates to:
  /// **'Dawn'**
  String get appearanceAccentDawn;

  /// No description provided for @appearanceAccentEmber.
  ///
  /// In en, this message translates to:
  /// **'Ember'**
  String get appearanceAccentEmber;

  /// No description provided for @appearanceAccentSaffron.
  ///
  /// In en, this message translates to:
  /// **'Saffron'**
  String get appearanceAccentSaffron;

  /// No description provided for @appearanceAccentRose.
  ///
  /// In en, this message translates to:
  /// **'Rose'**
  String get appearanceAccentRose;

  /// No description provided for @appearanceAccentOrchid.
  ///
  /// In en, this message translates to:
  /// **'Orchid'**
  String get appearanceAccentOrchid;

  /// No description provided for @appearanceAccentIndigo.
  ///
  /// In en, this message translates to:
  /// **'Indigo'**
  String get appearanceAccentIndigo;

  /// No description provided for @appearanceAccentOcean.
  ///
  /// In en, this message translates to:
  /// **'Ocean'**
  String get appearanceAccentOcean;

  /// No description provided for @appearanceAccentTeal.
  ///
  /// In en, this message translates to:
  /// **'Teal'**
  String get appearanceAccentTeal;

  /// No description provided for @appearanceAccentEmerald.
  ///
  /// In en, this message translates to:
  /// **'Emerald'**
  String get appearanceAccentEmerald;

  /// No description provided for @appearanceAccentForest.
  ///
  /// In en, this message translates to:
  /// **'Forest'**
  String get appearanceAccentForest;

  /// No description provided for @appearanceAccentSlate.
  ///
  /// In en, this message translates to:
  /// **'Slate'**
  String get appearanceAccentSlate;

  /// No description provided for @appearanceAccentMono.
  ///
  /// In en, this message translates to:
  /// **'Mono'**
  String get appearanceAccentMono;

  /// No description provided for @sta05Label.
  ///
  /// In en, this message translates to:
  /// **'Burner usernames'**
  String get sta05Label;

  /// No description provided for @sta06Label.
  ///
  /// In en, this message translates to:
  /// **'Personas'**
  String get sta06Label;

  /// No description provided for @chatInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Chat info'**
  String get chatInfoTitle;

  /// No description provided for @chatInfoError.
  ///
  /// In en, this message translates to:
  /// **'Chat info could not load'**
  String get chatInfoError;

  /// No description provided for @chatInfoPersona.
  ///
  /// In en, this message translates to:
  /// **'Speaking as'**
  String get chatInfoPersona;

  /// No description provided for @chatInfoStarredCount.
  ///
  /// In en, this message translates to:
  /// **'Starred messages: {count}'**
  String chatInfoStarredCount(int count);

  /// No description provided for @chatMenuStar.
  ///
  /// In en, this message translates to:
  /// **'Star'**
  String get chatMenuStar;

  /// No description provided for @chatMenuUnstar.
  ///
  /// In en, this message translates to:
  /// **'Remove star'**
  String get chatMenuUnstar;

  /// No description provided for @chatMenuPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get chatMenuPin;

  /// No description provided for @chatMenuUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get chatMenuUnpin;

  /// No description provided for @chatMenuSave.
  ///
  /// In en, this message translates to:
  /// **'Save to Saved Messages'**
  String get chatMenuSave;

  /// No description provided for @savedCaptured.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedCaptured;

  /// No description provided for @savedCaptureFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save'**
  String get savedCaptureFailed;

  /// No description provided for @pinnedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 pinned message} other{{count} pinned messages}}'**
  String pinnedCount(int count);

  /// No description provided for @pinnedOpenList.
  ///
  /// In en, this message translates to:
  /// **'Pinned messages'**
  String get pinnedOpenList;

  /// No description provided for @pinnedEmpty.
  ///
  /// In en, this message translates to:
  /// **'No pinned messages'**
  String get pinnedEmpty;

  /// No description provided for @pinnedUnpin.
  ///
  /// In en, this message translates to:
  /// **'Remove pin'**
  String get pinnedUnpin;

  /// No description provided for @personaSpeakingAs.
  ///
  /// In en, this message translates to:
  /// **'Speaking as {name}'**
  String personaSpeakingAs(String name);

  /// No description provided for @personaSpeakingAsSelf.
  ///
  /// In en, this message translates to:
  /// **'Speaking as yourself'**
  String get personaSpeakingAsSelf;

  /// No description provided for @personaSelf.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get personaSelf;

  /// No description provided for @labelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Labels'**
  String get labelsTitle;

  /// No description provided for @labelsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No labels yet'**
  String get labelsEmpty;

  /// No description provided for @labelsNone.
  ///
  /// In en, this message translates to:
  /// **'No labels'**
  String get labelsNone;

  /// No description provided for @labelsManage.
  ///
  /// In en, this message translates to:
  /// **'Manage labels'**
  String get labelsManage;

  /// No description provided for @labelCreate.
  ///
  /// In en, this message translates to:
  /// **'Create label'**
  String get labelCreate;

  /// No description provided for @labelNameHint.
  ///
  /// In en, this message translates to:
  /// **'Label name'**
  String get labelNameHint;

  /// No description provided for @labelNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter a label name'**
  String get labelNameError;

  /// No description provided for @mediaKindImage.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get mediaKindImage;

  /// No description provided for @mediaKindVideo.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get mediaKindVideo;

  /// No description provided for @mediaKindVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get mediaKindVoice;

  /// No description provided for @mediaKindFile.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get mediaKindFile;

  /// No description provided for @starredTitle.
  ///
  /// In en, this message translates to:
  /// **'Starred messages'**
  String get starredTitle;

  /// No description provided for @starredError.
  ///
  /// In en, this message translates to:
  /// **'Starred messages could not load'**
  String get starredError;

  /// No description provided for @starredPermission.
  ///
  /// In en, this message translates to:
  /// **'Permission denied'**
  String get starredPermission;

  /// No description provided for @starredEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No starred messages'**
  String get starredEmptyTitle;

  /// No description provided for @starredEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Star a message from its menu to find it here.'**
  String get starredEmptyBody;

  /// No description provided for @starredSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search starred messages'**
  String get starredSearchHint;

  /// No description provided for @starredNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get starredNoResults;

  /// No description provided for @starredSelectAction.
  ///
  /// In en, this message translates to:
  /// **'Select messages'**
  String get starredSelectAction;

  /// No description provided for @starredSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get starredSelectAll;

  /// No description provided for @starredToggleSelect.
  ///
  /// In en, this message translates to:
  /// **'Toggle selection'**
  String get starredToggleSelect;

  /// No description provided for @starredUnstarSelected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Remove 1 star} other{Remove {count} stars}}'**
  String starredUnstarSelected(int count);

  /// No description provided for @starredBulkDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 message unstared} other{{count} messages unstared}}'**
  String starredBulkDone(int count);

  /// No description provided for @savedTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved Messages'**
  String get savedTitle;

  /// No description provided for @savedError.
  ///
  /// In en, this message translates to:
  /// **'Saved Messages could not load'**
  String get savedError;

  /// No description provided for @savedPermission.
  ///
  /// In en, this message translates to:
  /// **'Permission denied'**
  String get savedPermission;

  /// No description provided for @savedCaptureHint.
  ///
  /// In en, this message translates to:
  /// **'Save a note'**
  String get savedCaptureHint;

  /// No description provided for @savedCaptureSend.
  ///
  /// In en, this message translates to:
  /// **'Save note'**
  String get savedCaptureSend;

  /// No description provided for @savedVoiceStart.
  ///
  /// In en, this message translates to:
  /// **'Record voice note'**
  String get savedVoiceStart;

  /// No description provided for @savedVoiceStop.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get savedVoiceStop;

  /// No description provided for @savedVoiceLabel.
  ///
  /// In en, this message translates to:
  /// **'Voice note'**
  String get savedVoiceLabel;

  /// No description provided for @savedFileLabel.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get savedFileLabel;

  /// No description provided for @savedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing saved yet'**
  String get savedEmptyTitle;

  /// No description provided for @savedEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Write a note above or share text and files into Sargoshi.'**
  String get savedEmptyBody;

  /// No description provided for @savedNoResults.
  ///
  /// In en, this message translates to:
  /// **'No saved items match'**
  String get savedNoResults;

  /// No description provided for @savedTagAdd.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get savedTagAdd;

  /// No description provided for @savedTagHint.
  ///
  /// In en, this message translates to:
  /// **'Tag name'**
  String get savedTagHint;

  /// No description provided for @savedDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete saved item'**
  String get savedDelete;

  /// No description provided for @personasTitle.
  ///
  /// In en, this message translates to:
  /// **'Personas and burners'**
  String get personasTitle;

  /// No description provided for @personasError.
  ///
  /// In en, this message translates to:
  /// **'Personas could not load'**
  String get personasError;

  /// No description provided for @personasPermission.
  ///
  /// In en, this message translates to:
  /// **'Permission denied'**
  String get personasPermission;

  /// No description provided for @personasEmpty.
  ///
  /// In en, this message translates to:
  /// **'No personas yet'**
  String get personasEmpty;

  /// No description provided for @personaCreate.
  ///
  /// In en, this message translates to:
  /// **'New persona'**
  String get personaCreate;

  /// No description provided for @personaEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit persona'**
  String get personaEdit;

  /// No description provided for @personaSave.
  ///
  /// In en, this message translates to:
  /// **'Save persona'**
  String get personaSave;

  /// No description provided for @personaDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete persona'**
  String get personaDelete;

  /// No description provided for @personaDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this persona?'**
  String get personaDeleteTitle;

  /// No description provided for @personaDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Chats using it return to your own name.'**
  String get personaDeleteBody;

  /// No description provided for @personaNameHint.
  ///
  /// In en, this message translates to:
  /// **'Persona name'**
  String get personaNameHint;

  /// No description provided for @personaNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter a persona name'**
  String get personaNameError;

  /// No description provided for @personaBioHint.
  ///
  /// In en, this message translates to:
  /// **'Short bio'**
  String get personaBioHint;

  /// No description provided for @personaRingLabel.
  ///
  /// In en, this message translates to:
  /// **'Colour ring'**
  String get personaRingLabel;

  /// No description provided for @personaPhotoPick.
  ///
  /// In en, this message translates to:
  /// **'Choose photo'**
  String get personaPhotoPick;

  /// No description provided for @personaPhotoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get personaPhotoRemove;

  /// No description provided for @burnersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No burner usernames'**
  String get burnersEmpty;

  /// No description provided for @burnerCountdownLabel.
  ///
  /// In en, this message translates to:
  /// **'Time left: {countdown}'**
  String burnerCountdownLabel(String countdown);

  /// No description provided for @burnerRevoked.
  ///
  /// In en, this message translates to:
  /// **'Revoked'**
  String get burnerRevoked;

  /// No description provided for @burnerExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get burnerExpired;

  /// No description provided for @burnerExtend.
  ///
  /// In en, this message translates to:
  /// **'Extend once'**
  String get burnerExtend;

  /// No description provided for @burnerRevoke.
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get burnerRevoke;

  /// No description provided for @burnerUsernameHint.
  ///
  /// In en, this message translates to:
  /// **'Burner username'**
  String get burnerUsernameHint;

  /// No description provided for @burnerUsernameError.
  ///
  /// In en, this message translates to:
  /// **'Use 3 to 30 lowercase letters, digits or _'**
  String get burnerUsernameError;

  /// No description provided for @burnerCreate.
  ///
  /// In en, this message translates to:
  /// **'Create burner'**
  String get burnerCreate;

  /// No description provided for @burnerAutoExtendNote.
  ///
  /// In en, this message translates to:
  /// **'A burner extends itself once in its last hour. When it expires, its chats are archived.'**
  String get burnerAutoExtendNote;

  /// No description provided for @burnerTtlMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{count} minutes}}'**
  String burnerTtlMinutes(int count);

  /// No description provided for @burnerTtlHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour} other{{count} hours}}'**
  String burnerTtlHours(int count);

  /// No description provided for @burnerTtlDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String burnerTtlDays(int count);

  /// No description provided for @burnerCountdown.
  ///
  /// In en, this message translates to:
  /// **'{days}d {hours}h {minutes}m'**
  String burnerCountdown(int days, int hours, int minutes);

  /// No description provided for @mediaTitle.
  ///
  /// In en, this message translates to:
  /// **'Media gallery'**
  String get mediaTitle;

  /// No description provided for @mediaError.
  ///
  /// In en, this message translates to:
  /// **'Media could not load'**
  String get mediaError;

  /// No description provided for @mediaEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No media yet'**
  String get mediaEmptyTitle;

  /// No description provided for @mediaEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Photos, voice notes and files shared in this chat appear here.'**
  String get mediaEmptyBody;

  /// No description provided for @mediaNoResults.
  ///
  /// In en, this message translates to:
  /// **'No media of this kind'**
  String get mediaNoResults;

  /// No description provided for @mediaGalleryCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 media item} other{{count} media items}}'**
  String mediaGalleryCount(int count);

  /// No description provided for @homePersonasEntry.
  ///
  /// In en, this message translates to:
  /// **'Personas and burners'**
  String get homePersonasEntry;

  /// No description provided for @burnerAutoExtend.
  ///
  /// In en, this message translates to:
  /// **'Extend once'**
  String get burnerAutoExtend;

  /// No description provided for @burnerCountdownDays.
  ///
  /// In en, this message translates to:
  /// **'{days}d {hours}h left'**
  String burnerCountdownDays(int days, int hours);

  /// No description provided for @burnerCountdownHours.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m left'**
  String burnerCountdownHours(int hours, int minutes);

  /// No description provided for @burnerCountdownMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m left'**
  String burnerCountdownMinutes(int minutes);

  /// No description provided for @burnerCreateAction.
  ///
  /// In en, this message translates to:
  /// **'Create burner username'**
  String get burnerCreateAction;

  /// No description provided for @burnerCreateError.
  ///
  /// In en, this message translates to:
  /// **'Could not create the burner username. Try again.'**
  String get burnerCreateError;

  /// No description provided for @burnerCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'New burner username'**
  String get burnerCreateTitle;

  /// No description provided for @burnerDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String burnerDays(int days);

  /// No description provided for @burnerDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'Ends after'**
  String get burnerDurationLabel;

  /// No description provided for @burnerExtendedOnce.
  ///
  /// In en, this message translates to:
  /// **'Extended once'**
  String get burnerExtendedOnce;

  /// No description provided for @burnerUsernameTaken.
  ///
  /// In en, this message translates to:
  /// **'That username is taken. Try another.'**
  String get burnerUsernameTaken;

  /// No description provided for @burnersEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create a temporary username that ends on a date you choose.'**
  String get burnersEmptyBody;

  /// No description provided for @burnersEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No burner usernames'**
  String get burnersEmptyTitle;

  /// No description provided for @burnersSection.
  ///
  /// In en, this message translates to:
  /// **'Burner usernames'**
  String get burnersSection;

  /// No description provided for @chatInfoBurner.
  ///
  /// In en, this message translates to:
  /// **'Started with burner @{username}'**
  String chatInfoBurner(String username);

  /// No description provided for @chatInfoLabelsSection.
  ///
  /// In en, this message translates to:
  /// **'Colour labels'**
  String get chatInfoLabelsSection;

  /// No description provided for @chatInfoMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get chatInfoMessages;

  /// No description provided for @chatInfoNoLabels.
  ///
  /// In en, this message translates to:
  /// **'No labels yet. Create labels to group chats in smart folders.'**
  String get chatInfoNoLabels;

  /// No description provided for @chatInfoNotFound.
  ///
  /// In en, this message translates to:
  /// **'Chat not found'**
  String get chatInfoNotFound;

  /// No description provided for @chatInfoNotFoundBody.
  ///
  /// In en, this message translates to:
  /// **'This chat is not on this device.'**
  String get chatInfoNotFoundBody;

  /// No description provided for @chatInfoPersonaSection.
  ///
  /// In en, this message translates to:
  /// **'Speaking as'**
  String get chatInfoPersonaSection;

  /// No description provided for @chatInfoPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get chatInfoPinned;

  /// No description provided for @chatInfoStarred.
  ///
  /// In en, this message translates to:
  /// **'Starred'**
  String get chatInfoStarred;

  /// No description provided for @chatMediaEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Link images and media from this chat appear here.'**
  String get chatMediaEmptyBody;

  /// No description provided for @chatMediaEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No media yet'**
  String get chatMediaEmptyTitle;

  /// No description provided for @chatMediaTitle.
  ///
  /// In en, this message translates to:
  /// **'Media gallery'**
  String get chatMediaTitle;

  /// No description provided for @linkPreviewShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get linkPreviewShow;

  /// No description provided for @orgError.
  ///
  /// In en, this message translates to:
  /// **'Could not load this screen. Try again.'**
  String get orgError;

  /// No description provided for @orgOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Saved items show from this device.'**
  String get orgOffline;

  /// No description provided for @personaAssignedCount.
  ///
  /// In en, this message translates to:
  /// **'Assigned to {count} chats'**
  String personaAssignedCount(int count);

  /// No description provided for @personaCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'New persona'**
  String get personaCreateTitle;

  /// No description provided for @personaEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit persona'**
  String get personaEditTitle;

  /// No description provided for @personaNone.
  ///
  /// In en, this message translates to:
  /// **'No persona'**
  String get personaNone;

  /// No description provided for @personasEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create a persona to speak with a different name and bio in one chat.'**
  String get personasEmptyBody;

  /// No description provided for @personasEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No personas yet'**
  String get personasEmptyTitle;

  /// No description provided for @personasSection.
  ///
  /// In en, this message translates to:
  /// **'Personas'**
  String get personasSection;

  /// No description provided for @pinnedListTitle.
  ///
  /// In en, this message translates to:
  /// **'Pinned messages'**
  String get pinnedListTitle;

  /// No description provided for @savedAdd.
  ///
  /// In en, this message translates to:
  /// **'Save note'**
  String get savedAdd;

  /// No description provided for @savedInputHint.
  ///
  /// In en, this message translates to:
  /// **'Write a note to yourself'**
  String get savedInputHint;

  /// No description provided for @savedNoteRequired.
  ///
  /// In en, this message translates to:
  /// **'Write something before saving.'**
  String get savedNoteRequired;

  /// No description provided for @savedTagsHint.
  ///
  /// In en, this message translates to:
  /// **'Tags, separated by commas'**
  String get savedTagsHint;

  /// No description provided for @starredBulkUnstar.
  ///
  /// In en, this message translates to:
  /// **'Unstar'**
  String get starredBulkUnstar;

  /// No description provided for @starredCount.
  ///
  /// In en, this message translates to:
  /// **'{count} starred'**
  String starredCount(int count);

  /// No description provided for @starredFromChat.
  ///
  /// In en, this message translates to:
  /// **'From {chat}'**
  String starredFromChat(String chat);

  /// No description provided for @starredFromYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get starredFromYou;

  /// No description provided for @starredSelect.
  ///
  /// In en, this message translates to:
  /// **'Select message'**
  String get starredSelect;

  /// No description provided for @starredSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String starredSelectedCount(int count);

  /// No description provided for @starredUnstar.
  ///
  /// In en, this message translates to:
  /// **'Unstar message'**
  String get starredUnstar;

  /// No description provided for @rulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Message rules'**
  String get rulesTitle;

  /// No description provided for @rulesChatSection.
  ///
  /// In en, this message translates to:
  /// **'Chat rules'**
  String get rulesChatSection;

  /// No description provided for @rulesMessageSection.
  ///
  /// In en, this message translates to:
  /// **'Message rules'**
  String get rulesMessageSection;

  /// No description provided for @rulesTemplatesSection.
  ///
  /// In en, this message translates to:
  /// **'Rule templates'**
  String get rulesTemplatesSection;

  /// No description provided for @rulesDefaultTemplate.
  ///
  /// In en, this message translates to:
  /// **'Default rule template for new chats'**
  String get rulesDefaultTemplate;

  /// No description provided for @rulesDefaultTemplateNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get rulesDefaultTemplateNone;

  /// No description provided for @rulesPinChipCount.
  ///
  /// In en, this message translates to:
  /// **'{count} rules'**
  String rulesPinChipCount(int count);

  /// No description provided for @rulesMutualAgreement.
  ///
  /// In en, this message translates to:
  /// **'Require both sides to agree'**
  String get rulesMutualAgreement;

  /// No description provided for @rulesMutualAgreementHint.
  ///
  /// In en, this message translates to:
  /// **'New restrictions wait for the other side to agree.'**
  String get rulesMutualAgreementHint;

  /// No description provided for @rulesMutualAgreementNeeded.
  ///
  /// In en, this message translates to:
  /// **'Both sides must agree before tightening this rule.'**
  String get rulesMutualAgreementNeeded;

  /// No description provided for @rulesAgreedByOther.
  ///
  /// In en, this message translates to:
  /// **'Other side agreed'**
  String get rulesAgreedByOther;

  /// No description provided for @rulesHonestyTitle.
  ///
  /// In en, this message translates to:
  /// **'What this does and does not stop'**
  String get rulesHonestyTitle;

  /// No description provided for @rulesHonestyButton.
  ///
  /// In en, this message translates to:
  /// **'What this does and does not stop'**
  String get rulesHonestyButton;

  /// No description provided for @rulesHonestyStops.
  ///
  /// In en, this message translates to:
  /// **'Stops'**
  String get rulesHonestyStops;

  /// No description provided for @rulesHonestyDoesNotStop.
  ///
  /// In en, this message translates to:
  /// **'Does not stop'**
  String get rulesHonestyDoesNotStop;

  /// No description provided for @rulesHonestyExample.
  ///
  /// In en, this message translates to:
  /// **'Example'**
  String get rulesHonestyExample;

  /// No description provided for @rulesPresets.
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get rulesPresets;

  /// No description provided for @rulesAllowForward.
  ///
  /// In en, this message translates to:
  /// **'Allow forwarding'**
  String get rulesAllowForward;

  /// No description provided for @rulesAllowCopy.
  ///
  /// In en, this message translates to:
  /// **'Allow copying'**
  String get rulesAllowCopy;

  /// No description provided for @rulesHideFromSearch.
  ///
  /// In en, this message translates to:
  /// **'Hide from search'**
  String get rulesHideFromSearch;

  /// No description provided for @rulesHideFromAi.
  ///
  /// In en, this message translates to:
  /// **'Hide from AI'**
  String get rulesHideFromAi;

  /// No description provided for @rulesExpireAfter.
  ///
  /// In en, this message translates to:
  /// **'Expire after'**
  String get rulesExpireAfter;

  /// No description provided for @rulesExpireOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get rulesExpireOff;

  /// No description provided for @ruleExpiry30s.
  ///
  /// In en, this message translates to:
  /// **'30 seconds'**
  String get ruleExpiry30s;

  /// No description provided for @ruleExpiry5m.
  ///
  /// In en, this message translates to:
  /// **'5 minutes'**
  String get ruleExpiry5m;

  /// No description provided for @ruleExpiry1h.
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get ruleExpiry1h;

  /// No description provided for @ruleExpiry1d.
  ///
  /// In en, this message translates to:
  /// **'1 day'**
  String get ruleExpiry1d;

  /// No description provided for @ruleExpiry1w.
  ///
  /// In en, this message translates to:
  /// **'1 week'**
  String get ruleExpiry1w;

  /// No description provided for @ruleExpiry4w.
  ///
  /// In en, this message translates to:
  /// **'4 weeks'**
  String get ruleExpiry4w;

  /// No description provided for @rulesDeleteAfterRead.
  ///
  /// In en, this message translates to:
  /// **'Delete after read'**
  String get rulesDeleteAfterRead;

  /// No description provided for @rulesRequireUnlock.
  ///
  /// In en, this message translates to:
  /// **'Require unlock to open'**
  String get rulesRequireUnlock;

  /// No description provided for @rulesBlockExport.
  ///
  /// In en, this message translates to:
  /// **'Block export'**
  String get rulesBlockExport;

  /// No description provided for @rulesBlockAutoDownload.
  ///
  /// In en, this message translates to:
  /// **'Block auto-download'**
  String get rulesBlockAutoDownload;

  /// No description provided for @rulesBlockAi.
  ///
  /// In en, this message translates to:
  /// **'Block AI processing'**
  String get rulesBlockAi;

  /// No description provided for @rulesBlockForwarding.
  ///
  /// In en, this message translates to:
  /// **'Block forwarding'**
  String get rulesBlockForwarding;

  /// No description provided for @ruleStopForward.
  ///
  /// In en, this message translates to:
  /// **'Stops forwarding in Sargoshi. Does not stop screenshots or a camera.'**
  String get ruleStopForward;

  /// No description provided for @ruleStopCopy.
  ///
  /// In en, this message translates to:
  /// **'Stops copying text in Sargoshi. Does not stop screenshots or a camera.'**
  String get ruleStopCopy;

  /// No description provided for @ruleStopSearch.
  ///
  /// In en, this message translates to:
  /// **'Hides it from search in Sargoshi. Does not stop a screenshot.'**
  String get ruleStopSearch;

  /// No description provided for @ruleStopAi.
  ///
  /// In en, this message translates to:
  /// **'Hides it from AI in Sargoshi. Does not stop a screenshot.'**
  String get ruleStopAi;

  /// No description provided for @ruleStopExpiry.
  ///
  /// In en, this message translates to:
  /// **'Hides it on this device after the time. Does not stop a screenshot before then.'**
  String get ruleStopExpiry;

  /// No description provided for @ruleStopDeleteAfterRead.
  ///
  /// In en, this message translates to:
  /// **'Hides it after it is read. Does not stop a screenshot before reading.'**
  String get ruleStopDeleteAfterRead;

  /// No description provided for @ruleStopUnlock.
  ///
  /// In en, this message translates to:
  /// **'Asks for unlock to open. Does not stop a screenshot after unlock.'**
  String get ruleStopUnlock;

  /// No description provided for @ruleStopExport.
  ///
  /// In en, this message translates to:
  /// **'Stops chat export. Does not stop screenshots or a camera.'**
  String get ruleStopExport;

  /// No description provided for @ruleStopAutoDownload.
  ///
  /// In en, this message translates to:
  /// **'Stops auto-download. Does not stop a manual save or screenshot.'**
  String get ruleStopAutoDownload;

  /// No description provided for @ruleStopAiChat.
  ///
  /// In en, this message translates to:
  /// **'Stops AI processing for this chat. Does not stop a screenshot.'**
  String get ruleStopAiChat;

  /// No description provided for @ruleStopForwardChat.
  ///
  /// In en, this message translates to:
  /// **'Stops forwarding from this chat. Does not stop a screenshot or camera.'**
  String get ruleStopForwardChat;

  /// No description provided for @rulesTemplatesEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit template'**
  String get rulesTemplatesEdit;

  /// No description provided for @rulesTemplatesName.
  ///
  /// In en, this message translates to:
  /// **'Template name'**
  String get rulesTemplatesName;

  /// No description provided for @rulesTemplatesSave.
  ///
  /// In en, this message translates to:
  /// **'Save template'**
  String get rulesTemplatesSave;

  /// No description provided for @rulesTemplatesShare.
  ///
  /// In en, this message translates to:
  /// **'Share template file'**
  String get rulesTemplatesShare;

  /// No description provided for @rulesTemplatesImport.
  ///
  /// In en, this message translates to:
  /// **'Import template file'**
  String get rulesTemplatesImport;

  /// No description provided for @rulesTemplatesImportHint.
  ///
  /// In en, this message translates to:
  /// **'Paste a template file'**
  String get rulesTemplatesImportHint;

  /// No description provided for @rulesTemplatesInvalid.
  ///
  /// In en, this message translates to:
  /// **'This is not a valid template file.'**
  String get rulesTemplatesInvalid;

  /// No description provided for @rulesTemplatesAssignSpace.
  ///
  /// In en, this message translates to:
  /// **'Assign to Space'**
  String get rulesTemplatesAssignSpace;

  /// No description provided for @rulesTemplatesSpaceNone.
  ///
  /// In en, this message translates to:
  /// **'No Space'**
  String get rulesTemplatesSpaceNone;

  /// No description provided for @rulesTemplatesApply.
  ///
  /// In en, this message translates to:
  /// **'Apply template'**
  String get rulesTemplatesApply;

  /// No description provided for @rulesTemplatesApplied.
  ///
  /// In en, this message translates to:
  /// **'Template applied'**
  String get rulesTemplatesApplied;

  /// No description provided for @rulesTemplatesDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete template'**
  String get rulesTemplatesDelete;

  /// No description provided for @rulesTemplateSaved.
  ///
  /// In en, this message translates to:
  /// **'Template saved'**
  String get rulesTemplateSaved;

  /// No description provided for @rulesUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get rulesUnlock;

  /// No description provided for @rulesUnlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Message locked'**
  String get rulesUnlockTitle;

  /// No description provided for @rulesUnlockBody.
  ///
  /// In en, this message translates to:
  /// **'Tap Unlock to open this message.'**
  String get rulesUnlockBody;

  /// No description provided for @rulesLockedMessage.
  ///
  /// In en, this message translates to:
  /// **'Locked message'**
  String get rulesLockedMessage;

  /// No description provided for @rulesBadge.
  ///
  /// In en, this message translates to:
  /// **'Rule'**
  String get rulesBadge;

  /// No description provided for @rulesBadgeNew.
  ///
  /// In en, this message translates to:
  /// **'New rule'**
  String get rulesBadgeNew;

  /// No description provided for @rulesBadgeCount.
  ///
  /// In en, this message translates to:
  /// **'{count} rules'**
  String rulesBadgeCount(int count);

  /// No description provided for @rulesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No rules on this chat'**
  String get rulesEmptyTitle;

  /// No description provided for @rulesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a template or turn on a rule.'**
  String get rulesEmptyBody;

  /// No description provided for @rulesError.
  ///
  /// In en, this message translates to:
  /// **'Could not load rules. Try again.'**
  String get rulesError;

  /// No description provided for @rulesOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Rules stay on this device.'**
  String get rulesOffline;

  /// No description provided for @rulesPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to change rules.'**
  String get rulesPermissionDenied;

  /// No description provided for @chatMenuRules.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get chatMenuRules;

  /// No description provided for @ruleHonestyForwardStops.
  ///
  /// In en, this message translates to:
  /// **'Stops the Forward action for this message inside Sargoshi.'**
  String get ruleHonestyForwardStops;

  /// No description provided for @ruleHonestyForwardDoesNotStop.
  ///
  /// In en, this message translates to:
  /// **'Screenshots, screen recording, a camera or a second phone.'**
  String get ruleHonestyForwardDoesNotStop;

  /// No description provided for @ruleHonestyForwardExample.
  ///
  /// In en, this message translates to:
  /// **'A secret note cannot be forwarded to another chat.'**
  String get ruleHonestyForwardExample;

  /// No description provided for @ruleHonestyCopyStops.
  ///
  /// In en, this message translates to:
  /// **'Stops copying the message text inside Sargoshi.'**
  String get ruleHonestyCopyStops;

  /// No description provided for @ruleHonestyCopyDoesNotStop.
  ///
  /// In en, this message translates to:
  /// **'Screenshots, screen recording or typing it by hand.'**
  String get ruleHonestyCopyDoesNotStop;

  /// No description provided for @ruleHonestyCopyExample.
  ///
  /// In en, this message translates to:
  /// **'The Copy action is hidden for this message.'**
  String get ruleHonestyCopyExample;

  /// No description provided for @ruleHonestySearchAiStops.
  ///
  /// In en, this message translates to:
  /// **'Stops the message appearing in search and AI tools inside Sargoshi. AI tools arrive in a later version, so the AI part waits as a gate.'**
  String get ruleHonestySearchAiStops;

  /// No description provided for @ruleHonestySearchAiDoesNotStop.
  ///
  /// In en, this message translates to:
  /// **'What the other person already read or saved.'**
  String get ruleHonestySearchAiDoesNotStop;

  /// No description provided for @ruleHonestySearchAiExample.
  ///
  /// In en, this message translates to:
  /// **'Searching this chat will not find the hidden message.'**
  String get ruleHonestySearchAiExample;

  /// No description provided for @ruleHonestyExpiryStops.
  ///
  /// In en, this message translates to:
  /// **'Hides the message after the chosen time on this device.'**
  String get ruleHonestyExpiryStops;

  /// No description provided for @ruleHonestyExpiryDoesNotStop.
  ///
  /// In en, this message translates to:
  /// **'A screenshot taken before the time ends.'**
  String get ruleHonestyExpiryDoesNotStop;

  /// No description provided for @ruleHonestyExpiryExample.
  ///
  /// In en, this message translates to:
  /// **'A 30-second message disappears after 30 seconds.'**
  String get ruleHonestyExpiryExample;

  /// No description provided for @ruleHonestyUnlockStops.
  ///
  /// In en, this message translates to:
  /// **'Locks the message until you unlock it in Sargoshi.'**
  String get ruleHonestyUnlockStops;

  /// No description provided for @ruleHonestyUnlockDoesNotStop.
  ///
  /// In en, this message translates to:
  /// **'Someone who knows your unlock PIN or has your open phone.'**
  String get ruleHonestyUnlockDoesNotStop;

  /// No description provided for @ruleHonestyUnlockExample.
  ///
  /// In en, this message translates to:
  /// **'Tap the locked message and unlock to read it.'**
  String get ruleHonestyUnlockExample;

  /// No description provided for @ruleHonestyScreenshotStops.
  ///
  /// In en, this message translates to:
  /// **'Where the phone blocks screenshots, Sargoshi can ask; it cannot promise a block on all devices.'**
  String get ruleHonestyScreenshotStops;

  /// No description provided for @ruleHonestyScreenshotDoesNotStop.
  ///
  /// In en, this message translates to:
  /// **'Every screenshot or screen recording on every phone.'**
  String get ruleHonestyScreenshotDoesNotStop;

  /// No description provided for @ruleHonestyScreenshotExample.
  ///
  /// In en, this message translates to:
  /// **'A rule says \"Stops forward\". It never promises to stop screenshots.'**
  String get ruleHonestyScreenshotExample;

  /// No description provided for @ruleHonestyCameraStops.
  ///
  /// In en, this message translates to:
  /// **'Nothing in Sargoshi stops another camera pointed at your screen.'**
  String get ruleHonestyCameraStops;

  /// No description provided for @ruleHonestyCameraDoesNotStop.
  ///
  /// In en, this message translates to:
  /// **'A second phone, a camera or a screen recorder outside the app.'**
  String get ruleHonestyCameraDoesNotStop;

  /// No description provided for @ruleHonestyCameraExample.
  ///
  /// In en, this message translates to:
  /// **'The honesty sheet always shows this limit.'**
  String get ruleHonestyCameraExample;

  /// No description provided for @ruleTemplateWhisper.
  ///
  /// In en, this message translates to:
  /// **'Whisper'**
  String get ruleTemplateWhisper;

  /// No description provided for @ruleTemplateConfidential.
  ///
  /// In en, this message translates to:
  /// **'Confidential'**
  String get ruleTemplateConfidential;

  /// No description provided for @ruleTemplateEphemeral.
  ///
  /// In en, this message translates to:
  /// **'Ephemeral'**
  String get ruleTemplateEphemeral;

  /// No description provided for @ruleTemplateCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get ruleTemplateCustom;

  /// No description provided for @ruleBadgeSeen.
  ///
  /// In en, this message translates to:
  /// **'Seen'**
  String get ruleBadgeSeen;

  /// No description provided for @whisperSendArmed.
  ///
  /// In en, this message translates to:
  /// **'Release to send as Whisper'**
  String get whisperSendArmed;

  /// No description provided for @whisperSendHint.
  ///
  /// In en, this message translates to:
  /// **'Hold send and slide up for Whisper'**
  String get whisperSendHint;

  /// No description provided for @whisperPreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Whisper preview'**
  String get whisperPreviewLabel;

  /// No description provided for @whisperDefaultAction.
  ///
  /// In en, this message translates to:
  /// **'Make Whisper my default for this chat'**
  String get whisperDefaultAction;

  /// No description provided for @whisperDefaultSetAction.
  ///
  /// In en, this message translates to:
  /// **'Set default'**
  String get whisperDefaultSetAction;

  /// No description provided for @whisperDefaultOn.
  ///
  /// In en, this message translates to:
  /// **'Whisper is the default for this chat'**
  String get whisperDefaultOn;

  /// No description provided for @whisperDefaultOff.
  ///
  /// In en, this message translates to:
  /// **'Whisper default removed'**
  String get whisperDefaultOff;

  /// No description provided for @whisperBadge.
  ///
  /// In en, this message translates to:
  /// **'Whisper'**
  String get whisperBadge;

  /// No description provided for @forwardedLabel.
  ///
  /// In en, this message translates to:
  /// **'Forwarded'**
  String get forwardedLabel;

  /// No description provided for @forwardedManyTimes.
  ///
  /// In en, this message translates to:
  /// **'Forwarded many times'**
  String get forwardedManyTimes;

  /// No description provided for @forwardAsNew.
  ///
  /// In en, this message translates to:
  /// **'Forward as new (hide origin)'**
  String get forwardAsNew;

  /// No description provided for @forwardManyPauseBody.
  ///
  /// In en, this message translates to:
  /// **'This message was forwarded many times. Take a moment before sending.'**
  String get forwardManyPauseBody;

  /// No description provided for @forwardManyPauseWait.
  ///
  /// In en, this message translates to:
  /// **'Please wait a moment.'**
  String get forwardManyPauseWait;

  /// No description provided for @peekTitle.
  ///
  /// In en, this message translates to:
  /// **'Peek'**
  String get peekTitle;

  /// No description provided for @peekNoReceipt.
  ///
  /// In en, this message translates to:
  /// **'Peek does not send a read receipt. The message stays unread until you open the chat.'**
  String get peekNoReceipt;

  /// No description provided for @peekEmpty.
  ///
  /// In en, this message translates to:
  /// **'No messages to peek at yet.'**
  String get peekEmpty;

  /// No description provided for @peekOpen.
  ///
  /// In en, this message translates to:
  /// **'Open chat'**
  String get peekOpen;

  /// No description provided for @peekLabel.
  ///
  /// In en, this message translates to:
  /// **'Peek at chat'**
  String get peekLabel;

  /// No description provided for @peekDisabled.
  ///
  /// In en, this message translates to:
  /// **'Peek is off in settings.'**
  String get peekDisabled;

  /// No description provided for @quickToolsSection.
  ///
  /// In en, this message translates to:
  /// **'Quick tools'**
  String get quickToolsSection;

  /// No description provided for @stb24Label.
  ///
  /// In en, this message translates to:
  /// **'Peek without read receipt'**
  String get stb24Label;

  /// No description provided for @ste41Label.
  ///
  /// In en, this message translates to:
  /// **'Forwarded many times pause'**
  String get ste41Label;

  /// No description provided for @voiceHoldToRecord.
  ///
  /// In en, this message translates to:
  /// **'Hold the mic to reply with a voice note'**
  String get voiceHoldToRecord;

  /// No description provided for @voiceRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording… release to send'**
  String get voiceRecording;

  /// No description provided for @voiceNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Voice note'**
  String get voiceNoteLabel;

  /// No description provided for @voicePlay.
  ///
  /// In en, this message translates to:
  /// **'Play voice note'**
  String get voicePlay;

  /// No description provided for @voiceFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not record a voice note.'**
  String get voiceFailed;

  /// No description provided for @voiceTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This voice note is too long.'**
  String get voiceTooLarge;

  /// No description provided for @ruleHonestyExportStops.
  ///
  /// In en, this message translates to:
  /// **'Stops chat export tools inside Sargoshi. This version has no chat export tool yet, so the rule waits as a gate.'**
  String get ruleHonestyExportStops;

  /// No description provided for @ruleHonestyExportDoesNotStop.
  ///
  /// In en, this message translates to:
  /// **'Server account export, screenshots, screen recording or copying by hand.'**
  String get ruleHonestyExportDoesNotStop;

  /// No description provided for @ruleHonestyExportExample.
  ///
  /// In en, this message translates to:
  /// **'The chat rule says block export before an export tool exists.'**
  String get ruleHonestyExportExample;

  /// No description provided for @ruleHonestyAutoDownloadStops.
  ///
  /// In en, this message translates to:
  /// **'Stops automatic media downloads inside Sargoshi. This version has no media auto-download engine yet, so the rule waits as a gate.'**
  String get ruleHonestyAutoDownloadStops;

  /// No description provided for @ruleHonestyAutoDownloadDoesNotStop.
  ///
  /// In en, this message translates to:
  /// **'Saving a file by hand, screenshots or another app.'**
  String get ruleHonestyAutoDownloadDoesNotStop;

  /// No description provided for @ruleHonestyAutoDownloadExample.
  ///
  /// In en, this message translates to:
  /// **'Photos never download by themselves in this chat.'**
  String get ruleHonestyAutoDownloadExample;

  /// No description provided for @advancedSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Advanced search'**
  String get advancedSearchTitle;

  /// No description provided for @advancedSearchOpen.
  ///
  /// In en, this message translates to:
  /// **'Advanced search filters'**
  String get advancedSearchOpen;

  /// No description provided for @advancedSearchClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get advancedSearchClose;

  /// No description provided for @advancedSearchPhraseLabel.
  ///
  /// In en, this message translates to:
  /// **'Natural phrase'**
  String get advancedSearchPhraseLabel;

  /// No description provided for @advancedSearchPhraseHint.
  ///
  /// In en, this message translates to:
  /// **'photos from Ayesha last Eid'**
  String get advancedSearchPhraseHint;

  /// No description provided for @advancedSearchPhraseApply.
  ///
  /// In en, this message translates to:
  /// **'Apply phrase'**
  String get advancedSearchPhraseApply;

  /// No description provided for @advancedSearchPersonLabel.
  ///
  /// In en, this message translates to:
  /// **'From person'**
  String get advancedSearchPersonLabel;

  /// No description provided for @advancedSearchPersonHint.
  ///
  /// In en, this message translates to:
  /// **'Name or @username'**
  String get advancedSearchPersonHint;

  /// No description provided for @advancedSearchChatLabel.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get advancedSearchChatLabel;

  /// No description provided for @advancedSearchChatAll.
  ///
  /// In en, this message translates to:
  /// **'All chats'**
  String get advancedSearchChatAll;

  /// No description provided for @advancedSearchDatesLabel.
  ///
  /// In en, this message translates to:
  /// **'Date range'**
  String get advancedSearchDatesLabel;

  /// No description provided for @advancedSearchAnyDate.
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get advancedSearchAnyDate;

  /// No description provided for @advancedSearchFromDate.
  ///
  /// In en, this message translates to:
  /// **'From {date}'**
  String advancedSearchFromDate(String date);

  /// No description provided for @advancedSearchToDate.
  ///
  /// In en, this message translates to:
  /// **'To {date}'**
  String advancedSearchToDate(String date);

  /// No description provided for @advancedSearchPickFrom.
  ///
  /// In en, this message translates to:
  /// **'Choose start date'**
  String get advancedSearchPickFrom;

  /// No description provided for @advancedSearchPickTo.
  ///
  /// In en, this message translates to:
  /// **'Choose end date'**
  String get advancedSearchPickTo;

  /// No description provided for @advancedSearchJumpLabel.
  ///
  /// In en, this message translates to:
  /// **'Jump to date'**
  String get advancedSearchJumpLabel;

  /// No description provided for @advancedSearchJumpAction.
  ///
  /// In en, this message translates to:
  /// **'Pick a day'**
  String get advancedSearchJumpAction;

  /// No description provided for @advancedSearchTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Message type'**
  String get advancedSearchTypeLabel;

  /// No description provided for @advancedSearchTypeAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get advancedSearchTypeAny;

  /// No description provided for @advancedSearchTypeText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get advancedSearchTypeText;

  /// No description provided for @advancedSearchTypeVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get advancedSearchTypeVoice;

  /// No description provided for @advancedSearchTypePhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get advancedSearchTypePhoto;

  /// No description provided for @advancedSearchTypeFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get advancedSearchTypeFile;

  /// No description provided for @advancedSearchHasLink.
  ///
  /// In en, this message translates to:
  /// **'Has link'**
  String get advancedSearchHasLink;

  /// No description provided for @advancedSearchHasFile.
  ///
  /// In en, this message translates to:
  /// **'Has file'**
  String get advancedSearchHasFile;

  /// No description provided for @advancedSearchApply.
  ///
  /// In en, this message translates to:
  /// **'Apply filters'**
  String get advancedSearchApply;

  /// No description provided for @advancedSearchReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get advancedSearchReset;

  /// No description provided for @advancedSearchSaveNameHint.
  ///
  /// In en, this message translates to:
  /// **'Name this search'**
  String get advancedSearchSaveNameHint;

  /// No description provided for @advancedSearchSave.
  ///
  /// In en, this message translates to:
  /// **'Save search'**
  String get advancedSearchSave;

  /// No description provided for @advancedSearchSavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved searches'**
  String get advancedSearchSavedTitle;

  /// No description provided for @advancedSearchSavedEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved searches yet.'**
  String get advancedSearchSavedEmpty;

  /// No description provided for @advancedSearchPinToday.
  ///
  /// In en, this message translates to:
  /// **'Pin to Today'**
  String get advancedSearchPinToday;

  /// No description provided for @advancedSearchUnpinToday.
  ///
  /// In en, this message translates to:
  /// **'Unpin from Today'**
  String get advancedSearchUnpinToday;

  /// No description provided for @advancedSearchPinnedBadge.
  ///
  /// In en, this message translates to:
  /// **'Pinned to Today'**
  String get advancedSearchPinnedBadge;

  /// No description provided for @advancedSearchDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete saved search'**
  String get advancedSearchDelete;

  /// No description provided for @advancedSearchResultsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No messages match'**
  String get advancedSearchResultsEmptyTitle;

  /// No description provided for @advancedSearchResultsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Change the filters or the phrase and try again.'**
  String get advancedSearchResultsEmptyBody;

  /// No description provided for @advancedSearchFilterOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Pick filters to search without typing.'**
  String get advancedSearchFilterOnlyHint;

  /// No description provided for @advancedSearchTagPhoto.
  ///
  /// In en, this message translates to:
  /// **'photos'**
  String get advancedSearchTagPhoto;

  /// No description provided for @advancedSearchTagVoice.
  ///
  /// In en, this message translates to:
  /// **'voice notes'**
  String get advancedSearchTagVoice;

  /// No description provided for @advancedSearchTagFile.
  ///
  /// In en, this message translates to:
  /// **'files'**
  String get advancedSearchTagFile;

  /// No description provided for @advancedSearchTagLink.
  ///
  /// In en, this message translates to:
  /// **'links'**
  String get advancedSearchTagLink;

  /// No description provided for @advancedSearchTagPerson.
  ///
  /// In en, this message translates to:
  /// **'person'**
  String get advancedSearchTagPerson;

  /// No description provided for @advancedSearchTagToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get advancedSearchTagToday;

  /// No description provided for @advancedSearchTagYesterday.
  ///
  /// In en, this message translates to:
  /// **'yesterday'**
  String get advancedSearchTagYesterday;

  /// No description provided for @advancedSearchTagLastWeek.
  ///
  /// In en, this message translates to:
  /// **'last week'**
  String get advancedSearchTagLastWeek;

  /// No description provided for @advancedSearchTagLastMonth.
  ///
  /// In en, this message translates to:
  /// **'last month'**
  String get advancedSearchTagLastMonth;

  /// No description provided for @advancedSearchTagLastEid.
  ///
  /// In en, this message translates to:
  /// **'last Eid'**
  String get advancedSearchTagLastEid;

  /// No description provided for @stickerSection.
  ///
  /// In en, this message translates to:
  /// **'Stickers'**
  String get stickerSection;

  /// No description provided for @stickerEmpty.
  ///
  /// In en, this message translates to:
  /// **'No sticker packs yet. Stickers arrive in a later update.'**
  String get stickerEmpty;

  /// No description provided for @stickerSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search emojis and stickers by meaning'**
  String get stickerSearchHint;

  /// No description provided for @skinToneLabel.
  ///
  /// In en, this message translates to:
  /// **'Skin tone'**
  String get skinToneLabel;

  /// No description provided for @skinToneDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get skinToneDefault;

  /// No description provided for @skinToneLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get skinToneLight;

  /// No description provided for @skinToneMediumLight.
  ///
  /// In en, this message translates to:
  /// **'Medium light'**
  String get skinToneMediumLight;

  /// No description provided for @skinToneMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get skinToneMedium;

  /// No description provided for @skinToneMediumDark.
  ///
  /// In en, this message translates to:
  /// **'Medium dark'**
  String get skinToneMediumDark;

  /// No description provided for @skinToneDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get skinToneDark;

  /// No description provided for @stl07Label.
  ///
  /// In en, this message translates to:
  /// **'Pakistani formats'**
  String get stl07Label;

  /// No description provided for @stl07Body.
  ///
  /// In en, this message translates to:
  /// **'CNIC mask, phone format and rupee words in Urdu.'**
  String get stl07Body;

  /// No description provided for @ste16Label.
  ///
  /// In en, this message translates to:
  /// **'Edit history'**
  String get ste16Label;

  /// No description provided for @ste16Body.
  ///
  /// In en, this message translates to:
  /// **'Shows earlier versions of an edited message to everyone in this chat.'**
  String get ste16Body;

  /// No description provided for @ste17Label.
  ///
  /// In en, this message translates to:
  /// **'Keep this message'**
  String get ste17Label;

  /// No description provided for @ste17Body.
  ///
  /// In en, this message translates to:
  /// **'In a disappearing chat, a person can ask the sender to keep a message. The sender approves.'**
  String get ste17Body;

  /// No description provided for @ste18Label.
  ///
  /// In en, this message translates to:
  /// **'Threads'**
  String get ste18Label;

  /// No description provided for @ste18Body.
  ///
  /// In en, this message translates to:
  /// **'Reply in a side thread without flooding the timeline.'**
  String get ste18Body;

  /// No description provided for @chatMenuThread.
  ///
  /// In en, this message translates to:
  /// **'Reply in thread'**
  String get chatMenuThread;

  /// No description provided for @chatMenuEditHistory.
  ///
  /// In en, this message translates to:
  /// **'Edit history'**
  String get chatMenuEditHistory;

  /// No description provided for @chatMenuKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep this message'**
  String get chatMenuKeep;

  /// No description provided for @chatMenuLink.
  ///
  /// In en, this message translates to:
  /// **'Link to message'**
  String get chatMenuLink;

  /// No description provided for @threadTitle.
  ///
  /// In en, this message translates to:
  /// **'Thread'**
  String get threadTitle;

  /// No description provided for @threadRootLabel.
  ///
  /// In en, this message translates to:
  /// **'Original message'**
  String get threadRootLabel;

  /// No description provided for @threadReplyHint.
  ///
  /// In en, this message translates to:
  /// **'Reply in thread'**
  String get threadReplyHint;

  /// No description provided for @threadSend.
  ///
  /// In en, this message translates to:
  /// **'Send reply'**
  String get threadSend;

  /// No description provided for @threadEmpty.
  ///
  /// In en, this message translates to:
  /// **'No replies yet. Start the thread.'**
  String get threadEmpty;

  /// No description provided for @threadError.
  ///
  /// In en, this message translates to:
  /// **'This thread could not load.'**
  String get threadError;

  /// No description provided for @threadOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. The thread will load when the connection returns.'**
  String get threadOffline;

  /// No description provided for @threadNotFound.
  ///
  /// In en, this message translates to:
  /// **'This thread is not available.'**
  String get threadNotFound;

  /// No description provided for @threadFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow thread'**
  String get threadFollow;

  /// No description provided for @threadUnfollow.
  ///
  /// In en, this message translates to:
  /// **'Unfollow thread'**
  String get threadUnfollow;

  /// No description provided for @threadFollowed.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get threadFollowed;

  /// No description provided for @threadUnread.
  ///
  /// In en, this message translates to:
  /// **'New replies'**
  String get threadUnread;

  /// No description provided for @threadSelfLabel.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get threadSelfLabel;

  /// No description provided for @threadOtherLabel.
  ///
  /// In en, this message translates to:
  /// **'The other person'**
  String get threadOtherLabel;

  /// No description provided for @threadParticipants.
  ///
  /// In en, this message translates to:
  /// **'With {participants}'**
  String threadParticipants(String participants);

  /// No description provided for @threadReplyCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No replies} =1{1 reply} other{{count} replies}}'**
  String threadReplyCount(int count);

  /// No description provided for @threadsInboxTitle.
  ///
  /// In en, this message translates to:
  /// **'Threads'**
  String get threadsInboxTitle;

  /// No description provided for @threadsInboxEmpty.
  ///
  /// In en, this message translates to:
  /// **'No threads yet. Replies in side threads appear here.'**
  String get threadsInboxEmpty;

  /// No description provided for @threadsInboxError.
  ///
  /// In en, this message translates to:
  /// **'Threads could not load.'**
  String get threadsInboxError;

  /// No description provided for @threadsInboxOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Threads will load when the connection returns.'**
  String get threadsInboxOffline;

  /// No description provided for @threadsOpenInbox.
  ///
  /// In en, this message translates to:
  /// **'Open threads'**
  String get threadsOpenInbox;

  /// No description provided for @editHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit history'**
  String get editHistoryTitle;

  /// No description provided for @editHistoryOff.
  ///
  /// In en, this message translates to:
  /// **'Edit history is off for this chat. Turn it on in chat settings.'**
  String get editHistoryOff;

  /// No description provided for @editHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No earlier versions yet.'**
  String get editHistoryEmpty;

  /// No description provided for @editHistoryError.
  ///
  /// In en, this message translates to:
  /// **'Edit history could not load.'**
  String get editHistoryError;

  /// No description provided for @editHistoryLocked.
  ///
  /// In en, this message translates to:
  /// **'This message is locked by Message Rules. Unlock it to read the edit history.'**
  String get editHistoryLocked;

  /// No description provided for @editHistoryVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String editHistoryVersion(int version);

  /// No description provided for @editHistoryCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get editHistoryCurrent;

  /// No description provided for @editHistoryBefore.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get editHistoryBefore;

  /// No description provided for @editHistoryAfter.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get editHistoryAfter;

  /// No description provided for @editHistoryRulesNote.
  ///
  /// In en, this message translates to:
  /// **'Respects Message Rules: hidden messages show no history.'**
  String get editHistoryRulesNote;

  /// No description provided for @editHistoryOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Edit history will load when the connection returns.'**
  String get editHistoryOffline;

  /// No description provided for @editHistoryRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get editHistoryRetry;

  /// No description provided for @keepTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep this message'**
  String get keepTitle;

  /// No description provided for @keepIntro.
  ///
  /// In en, this message translates to:
  /// **'In a disappearing chat, ask the sender to keep this message. The sender approves.'**
  String get keepIntro;

  /// No description provided for @keepDuration7d.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get keepDuration7d;

  /// No description provided for @keepDuration30d.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get keepDuration30d;

  /// No description provided for @keepDurationForever.
  ///
  /// In en, this message translates to:
  /// **'Forever'**
  String get keepDurationForever;

  /// No description provided for @keepAskButton.
  ///
  /// In en, this message translates to:
  /// **'Ask to keep'**
  String get keepAskButton;

  /// No description provided for @keepAskedBySelf.
  ///
  /// In en, this message translates to:
  /// **'You asked to keep this message for {duration}. Waiting for the sender to approve.'**
  String keepAskedBySelf(String duration);

  /// No description provided for @keepAskedByOther.
  ///
  /// In en, this message translates to:
  /// **'{who} asked to keep this message for {duration}.'**
  String keepAskedByOther(String who, String duration);

  /// No description provided for @keepApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get keepApprove;

  /// No description provided for @keepDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get keepDecline;

  /// No description provided for @keepApproved.
  ///
  /// In en, this message translates to:
  /// **'Kept'**
  String get keepApproved;

  /// No description provided for @keepDeclined.
  ///
  /// In en, this message translates to:
  /// **'Keep request declined. The message stays as it was.'**
  String get keepDeclined;

  /// No description provided for @keepDisabled.
  ///
  /// In en, this message translates to:
  /// **'Keep requests are off for this chat. You can allow them in chat settings.'**
  String get keepDisabled;

  /// No description provided for @keepApprovedNote.
  ///
  /// In en, this message translates to:
  /// **'The kept copy is marked on both sides and stays after the timer.'**
  String get keepApprovedNote;

  /// No description provided for @keepError.
  ///
  /// In en, this message translates to:
  /// **'The keep request could not be saved.'**
  String get keepError;

  /// No description provided for @keepOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Try the keep request again when the connection returns.'**
  String get keepOffline;

  /// No description provided for @keepRequestLabel.
  ///
  /// In en, this message translates to:
  /// **'Keep request'**
  String get keepRequestLabel;

  /// No description provided for @keepWaitingShort.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get keepWaitingShort;

  /// No description provided for @linkTitle.
  ///
  /// In en, this message translates to:
  /// **'Link to message'**
  String get linkTitle;

  /// No description provided for @linkBody.
  ///
  /// In en, this message translates to:
  /// **'Anyone in this chat can open this link. People without access see a simple notice.'**
  String get linkBody;

  /// No description provided for @linkCreateButton.
  ///
  /// In en, this message translates to:
  /// **'Create link'**
  String get linkCreateButton;

  /// No description provided for @linkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get linkCopied;

  /// No description provided for @linkCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get linkCopy;

  /// No description provided for @linkError.
  ///
  /// In en, this message translates to:
  /// **'The link could not be created.'**
  String get linkError;

  /// No description provided for @linkOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Try again when the connection returns.'**
  String get linkOffline;

  /// No description provided for @linkNoAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'This link is not available'**
  String get linkNoAccessTitle;

  /// No description provided for @linkNoAccessBody.
  ///
  /// In en, this message translates to:
  /// **'It opens private messages only for people in that chat. Check that you are signed in to the right account.'**
  String get linkNoAccessBody;

  /// No description provided for @linkOpenChats.
  ///
  /// In en, this message translates to:
  /// **'Go to chats'**
  String get linkOpenChats;

  /// No description provided for @linkOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening link…'**
  String get linkOpening;

  /// No description provided for @linkLoadError.
  ///
  /// In en, this message translates to:
  /// **'The link could not be checked.'**
  String get linkLoadError;

  /// No description provided for @linkRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get linkRetry;

  /// No description provided for @linkReadyNote.
  ///
  /// In en, this message translates to:
  /// **'Anyone without access sees a simple notice.'**
  String get linkReadyNote;

  /// No description provided for @keptBadge.
  ///
  /// In en, this message translates to:
  /// **'Kept'**
  String get keptBadge;

  /// No description provided for @peekVoiceDuration.
  ///
  /// In en, this message translates to:
  /// **'Voice note, {seconds} s'**
  String peekVoiceDuration(int seconds);

  /// No description provided for @collectionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved collections'**
  String get collectionsTitle;

  /// No description provided for @collectionsCreate.
  ///
  /// In en, this message translates to:
  /// **'New collection'**
  String get collectionsCreate;

  /// No description provided for @collectionsNameHint.
  ///
  /// In en, this message translates to:
  /// **'Collection name'**
  String get collectionsNameHint;

  /// No description provided for @collectionsCreateAction.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get collectionsCreateAction;

  /// No description provided for @collectionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No collections yet. Create one to group starred messages and saved items.'**
  String get collectionsEmpty;

  /// No description provided for @collectionsError.
  ///
  /// In en, this message translates to:
  /// **'Could not load collections. Try again.'**
  String get collectionsError;

  /// No description provided for @collectionsOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Collections load again when the connection is back.'**
  String get collectionsOffline;

  /// No description provided for @collectionsRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get collectionsRetry;

  /// No description provided for @collectionsReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Shared collection · read only'**
  String get collectionsReadOnly;

  /// No description provided for @collectionsReadOnlyDenied.
  ///
  /// In en, this message translates to:
  /// **'This shared collection is read only.'**
  String get collectionsReadOnlyDenied;

  /// No description provided for @collectionsShare.
  ///
  /// In en, this message translates to:
  /// **'Share in chat'**
  String get collectionsShare;

  /// No description provided for @collectionsShareHint.
  ///
  /// In en, this message translates to:
  /// **'Chat username'**
  String get collectionsShareHint;

  /// No description provided for @collectionsShared.
  ///
  /// In en, this message translates to:
  /// **'Read-only link sent to chat.'**
  String get collectionsShared;

  /// No description provided for @collectionsEmptyShareError.
  ///
  /// In en, this message translates to:
  /// **'Add an item before sharing.'**
  String get collectionsEmptyShareError;

  /// No description provided for @collectionsExport.
  ///
  /// In en, this message translates to:
  /// **'Export offline'**
  String get collectionsExport;

  /// No description provided for @collectionsExported.
  ///
  /// In en, this message translates to:
  /// **'Exported to {path}'**
  String collectionsExported(String path);

  /// No description provided for @collectionsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete collection'**
  String get collectionsDelete;

  /// No description provided for @collectionsRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get collectionsRename;

  /// No description provided for @collectionsColor.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get collectionsColor;

  /// No description provided for @collectionsItemsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No items yet. Add starred messages or saved items.'**
  String get collectionsItemsEmpty;

  /// No description provided for @collectionsAddStarred.
  ///
  /// In en, this message translates to:
  /// **'Add starred message'**
  String get collectionsAddStarred;

  /// No description provided for @collectionsAddSaved.
  ///
  /// In en, this message translates to:
  /// **'Add saved item'**
  String get collectionsAddSaved;

  /// No description provided for @collectionsItemUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get collectionsItemUnavailable;

  /// No description provided for @collectionsReorderHint.
  ///
  /// In en, this message translates to:
  /// **'Use move up and move down to change the order.'**
  String get collectionsReorderHint;

  /// No description provided for @collectionsMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get collectionsMoveUp;

  /// No description provided for @collectionsMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get collectionsMoveDown;

  /// No description provided for @collectionsRemoveItem.
  ///
  /// In en, this message translates to:
  /// **'Remove from collection'**
  String get collectionsRemoveItem;

  /// No description provided for @collectionsNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a collection name.'**
  String get collectionsNameRequired;

  /// No description provided for @collectionsItemCount.
  ///
  /// In en, this message translates to:
  /// **'Items: {count}'**
  String collectionsItemCount(int count);

  /// No description provided for @collectionsPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Collections are not available right now.'**
  String get collectionsPermissionDenied;

  /// No description provided for @scheduledTitle.
  ///
  /// In en, this message translates to:
  /// **'Scheduled and repeating'**
  String get scheduledTitle;

  /// No description provided for @scheduledRepeatingSection.
  ///
  /// In en, this message translates to:
  /// **'Repeating messages'**
  String get scheduledRepeatingSection;

  /// No description provided for @scheduledUpcomingSection.
  ///
  /// In en, this message translates to:
  /// **'Scheduled messages'**
  String get scheduledUpcomingSection;

  /// No description provided for @scheduledEmpty.
  ///
  /// In en, this message translates to:
  /// **'No repeating messages yet.'**
  String get scheduledEmpty;

  /// No description provided for @scheduledError.
  ///
  /// In en, this message translates to:
  /// **'Could not load repeating messages. Try again.'**
  String get scheduledError;

  /// No description provided for @scheduledOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Repeating messages load when the connection is back.'**
  String get scheduledOffline;

  /// No description provided for @scheduledPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Repeating messages are not available for this chat.'**
  String get scheduledPermissionDenied;

  /// No description provided for @scheduledRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get scheduledRetry;

  /// No description provided for @scheduledNew.
  ///
  /// In en, this message translates to:
  /// **'New repeating message'**
  String get scheduledNew;

  /// No description provided for @scheduledBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Message text'**
  String get scheduledBodyHint;

  /// No description provided for @scheduledDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get scheduledDaily;

  /// No description provided for @scheduledWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get scheduledWeekly;

  /// No description provided for @scheduledMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get scheduledMonthly;

  /// No description provided for @scheduledEndNone.
  ///
  /// In en, this message translates to:
  /// **'No end date'**
  String get scheduledEndNone;

  /// No description provided for @scheduledEnd7Days.
  ///
  /// In en, this message translates to:
  /// **'Continue for 7 days'**
  String get scheduledEnd7Days;

  /// No description provided for @scheduledNextTimes.
  ///
  /// In en, this message translates to:
  /// **'Next 3 send times'**
  String get scheduledNextTimes;

  /// No description provided for @scheduledSkipNext.
  ///
  /// In en, this message translates to:
  /// **'Skip next'**
  String get scheduledSkipNext;

  /// No description provided for @scheduledPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get scheduledPause;

  /// No description provided for @scheduledResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get scheduledResume;

  /// No description provided for @scheduledPausedBadge.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get scheduledPausedBadge;

  /// No description provided for @scheduledEndedBadge.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get scheduledEndedBadge;

  /// No description provided for @scheduledDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get scheduledDelete;

  /// No description provided for @scheduledSave.
  ///
  /// In en, this message translates to:
  /// **'Save repeat'**
  String get scheduledSave;

  /// No description provided for @scheduledBodyRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the message text.'**
  String get scheduledBodyRequired;

  /// No description provided for @scheduledWeekday.
  ///
  /// In en, this message translates to:
  /// **'Day of week'**
  String get scheduledWeekday;

  /// No description provided for @scheduledDayOfMonth.
  ///
  /// In en, this message translates to:
  /// **'Day of month'**
  String get scheduledDayOfMonth;

  /// No description provided for @scheduledTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get scheduledTime;

  /// No description provided for @scheduledEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get scheduledEdit;

  /// No description provided for @expressionsSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Text stickers and reactions'**
  String get expressionsSheetTitle;

  /// No description provided for @expressionsStickerSection.
  ///
  /// In en, this message translates to:
  /// **'Text sticker'**
  String get expressionsStickerSection;

  /// No description provided for @expressionsStickerPhraseHint.
  ///
  /// In en, this message translates to:
  /// **'Short phrase'**
  String get expressionsStickerPhraseHint;

  /// No description provided for @expressionsStickerPreview.
  ///
  /// In en, this message translates to:
  /// **'Live preview'**
  String get expressionsStickerPreview;

  /// No description provided for @expressionsStickerSave.
  ///
  /// In en, this message translates to:
  /// **'Save sticker'**
  String get expressionsStickerSave;

  /// No description provided for @expressionsStickerSaved.
  ///
  /// In en, this message translates to:
  /// **'Sticker saved.'**
  String get expressionsStickerSaved;

  /// No description provided for @expressionsStickerSend.
  ///
  /// In en, this message translates to:
  /// **'Send to chat'**
  String get expressionsStickerSend;

  /// No description provided for @expressionsStickerFavourite.
  ///
  /// In en, this message translates to:
  /// **'Add to favourites'**
  String get expressionsStickerFavourite;

  /// No description provided for @expressionsStickerUnfavourite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favourites'**
  String get expressionsStickerUnfavourite;

  /// No description provided for @expressionsStickerDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete sticker'**
  String get expressionsStickerDelete;

  /// No description provided for @expressionsStickerStyle.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get expressionsStickerStyle;

  /// No description provided for @expressionsStickerFavourites.
  ///
  /// In en, this message translates to:
  /// **'Favourite stickers'**
  String get expressionsStickerFavourites;

  /// No description provided for @expressionsStickerEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved stickers yet.'**
  String get expressionsStickerEmpty;

  /// No description provided for @expressionsStickerPhraseRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a short phrase.'**
  String get expressionsStickerPhraseRequired;

  /// No description provided for @expressionsError.
  ///
  /// In en, this message translates to:
  /// **'Could not load expressions. Try again.'**
  String get expressionsError;

  /// No description provided for @expressionsRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get expressionsRetry;

  /// No description provided for @expressionsReactionsSection.
  ///
  /// In en, this message translates to:
  /// **'Custom reactions'**
  String get expressionsReactionsSection;

  /// No description provided for @expressionsReactionsHint.
  ///
  /// In en, this message translates to:
  /// **'Tap an emoji to add or remove it from your favourites.'**
  String get expressionsReactionsHint;

  /// No description provided for @expressionsReactionFavourites.
  ///
  /// In en, this message translates to:
  /// **'Reaction favourites'**
  String get expressionsReactionFavourites;

  /// No description provided for @expressionsReactionAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed in this chat'**
  String get expressionsReactionAllowed;

  /// No description provided for @expressionsReactionAllowedDefault.
  ///
  /// In en, this message translates to:
  /// **'Use default set'**
  String get expressionsReactionAllowedDefault;

  /// No description provided for @expressionsReactionAllowedClear.
  ///
  /// In en, this message translates to:
  /// **'Allow all reactions'**
  String get expressionsReactionAllowedClear;

  /// No description provided for @expressionsReactionSaved.
  ///
  /// In en, this message translates to:
  /// **'Favourites saved.'**
  String get expressionsReactionSaved;

  /// No description provided for @expressionsReactionSticker.
  ///
  /// In en, this message translates to:
  /// **'Sticker: {phrase}'**
  String expressionsReactionSticker(String phrase);

  /// No description provided for @expressionsOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Stickers and reactions load when the connection is back.'**
  String get expressionsOffline;

  /// No description provided for @expressionsClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get expressionsClose;

  /// No description provided for @sharedThemeTitle.
  ///
  /// In en, this message translates to:
  /// **'Shared chat theme'**
  String get sharedThemeTitle;

  /// No description provided for @sharedThemeIntro.
  ///
  /// In en, this message translates to:
  /// **'Both people see the wallpaper, accent and bubble style you agree on. Either person can switch it off.'**
  String get sharedThemeIntro;

  /// No description provided for @sharedThemeWallpaper.
  ///
  /// In en, this message translates to:
  /// **'Wallpaper'**
  String get sharedThemeWallpaper;

  /// No description provided for @sharedThemeAccent.
  ///
  /// In en, this message translates to:
  /// **'Accent'**
  String get sharedThemeAccent;

  /// No description provided for @sharedThemeBubbleStyle.
  ///
  /// In en, this message translates to:
  /// **'Bubble style'**
  String get sharedThemeBubbleStyle;

  /// No description provided for @sharedThemeBubbleRounded.
  ///
  /// In en, this message translates to:
  /// **'Rounded'**
  String get sharedThemeBubbleRounded;

  /// No description provided for @sharedThemeBubbleCompact.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get sharedThemeBubbleCompact;

  /// No description provided for @sharedThemeBubblePill.
  ///
  /// In en, this message translates to:
  /// **'Pill'**
  String get sharedThemeBubblePill;

  /// No description provided for @sharedThemePropose.
  ///
  /// In en, this message translates to:
  /// **'Propose theme'**
  String get sharedThemePropose;

  /// No description provided for @sharedThemePending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for their answer'**
  String get sharedThemePending;

  /// No description provided for @sharedThemeIncoming.
  ///
  /// In en, this message translates to:
  /// **'They proposed a theme'**
  String get sharedThemeIncoming;

  /// No description provided for @sharedThemeAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get sharedThemeAccept;

  /// No description provided for @sharedThemeDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get sharedThemeDecline;

  /// No description provided for @sharedThemeSwitchOff.
  ///
  /// In en, this message translates to:
  /// **'Switch off shared theme'**
  String get sharedThemeSwitchOff;

  /// No description provided for @sharedThemeSwitchedOff.
  ///
  /// In en, this message translates to:
  /// **'Shared theme is off. This chat uses the theme default.'**
  String get sharedThemeSwitchedOff;

  /// No description provided for @sharedThemeOffMode.
  ///
  /// In en, this message translates to:
  /// **'Shared theme proposals are off for this chat.'**
  String get sharedThemeOffMode;

  /// No description provided for @sharedThemeMode.
  ///
  /// In en, this message translates to:
  /// **'When they propose a theme'**
  String get sharedThemeMode;

  /// No description provided for @sharedThemeModeAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask me'**
  String get sharedThemeModeAsk;

  /// No description provided for @sharedThemeModeAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto-accept from contacts'**
  String get sharedThemeModeAuto;

  /// No description provided for @sharedThemeModeOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get sharedThemeModeOff;

  /// No description provided for @sharedThemeError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the shared theme. Try again.'**
  String get sharedThemeError;

  /// No description provided for @sharedThemeNotDecider.
  ///
  /// In en, this message translates to:
  /// **'The person who proposed the theme cannot accept it.'**
  String get sharedThemeNotDecider;

  /// No description provided for @sharedThemeSaved.
  ///
  /// In en, this message translates to:
  /// **'Theme applied.'**
  String get sharedThemeSaved;

  /// No description provided for @sharedThemeDeclinedMsg.
  ///
  /// In en, this message translates to:
  /// **'Theme declined.'**
  String get sharedThemeDeclinedMsg;

  /// No description provided for @sharedThemeRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get sharedThemeRetry;

  /// No description provided for @sharedThemeClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get sharedThemeClose;

  /// No description provided for @chatFontNastaliq.
  ///
  /// In en, this message translates to:
  /// **'Nastaliq message style'**
  String get chatFontNastaliq;

  /// No description provided for @chatFontScopeChat.
  ///
  /// In en, this message translates to:
  /// **'This chat'**
  String get chatFontScopeChat;

  /// No description provided for @chatFontScopeGlobal.
  ///
  /// In en, this message translates to:
  /// **'All chats'**
  String get chatFontScopeGlobal;

  /// No description provided for @nastaliqOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get nastaliqOff;

  /// No description provided for @nastaliqUrdu.
  ///
  /// In en, this message translates to:
  /// **'Urdu only'**
  String get nastaliqUrdu;

  /// No description provided for @nastaliqEverywhere.
  ///
  /// In en, this message translates to:
  /// **'Everywhere'**
  String get nastaliqEverywhere;

  /// No description provided for @nastaliqFallbackNote.
  ///
  /// In en, this message translates to:
  /// **'Small text uses Naskh for legibility.'**
  String get nastaliqFallbackNote;

  /// No description provided for @reactionCustomFavourites.
  ///
  /// In en, this message translates to:
  /// **'Your favourites'**
  String get reactionCustomFavourites;

  /// No description provided for @chatMenuRepeating.
  ///
  /// In en, this message translates to:
  /// **'Repeating messages'**
  String get chatMenuRepeating;

  /// No description provided for @chatMenuExpressions.
  ///
  /// In en, this message translates to:
  /// **'Text stickers and reactions'**
  String get chatMenuExpressions;

  /// No description provided for @chatMenuSharedTheme.
  ///
  /// In en, this message translates to:
  /// **'Shared chat theme'**
  String get chatMenuSharedTheme;

  /// No description provided for @chatListCollections.
  ///
  /// In en, this message translates to:
  /// **'Saved collections'**
  String get chatListCollections;

  /// No description provided for @collectionsSaveName.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get collectionsSaveName;

  /// No description provided for @collectionsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No collections yet'**
  String get collectionsEmptyTitle;

  /// No description provided for @collectionsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create a collection for starred messages and saved items.'**
  String get collectionsEmptyBody;

  /// No description provided for @collectionsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit collection'**
  String get collectionsEdit;

  /// No description provided for @collectionsNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get collectionsNameLabel;

  /// No description provided for @collectionsColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get collectionsColorLabel;

  /// No description provided for @collectionsSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get collectionsSave;

  /// No description provided for @collectionsNoItems.
  ///
  /// In en, this message translates to:
  /// **'No items yet'**
  String get collectionsNoItems;

  /// No description provided for @collectionsNoItemsBody.
  ///
  /// In en, this message translates to:
  /// **'Add starred messages and saved items to this collection.'**
  String get collectionsNoItemsBody;

  /// No description provided for @collectionsShareChat.
  ///
  /// In en, this message translates to:
  /// **'Chat username'**
  String get collectionsShareChat;

  /// No description provided for @collectionsShareChatHint.
  ///
  /// In en, this message translates to:
  /// **'Type a chat username'**
  String get collectionsShareChatHint;

  /// No description provided for @collectionsShareDone.
  ///
  /// In en, this message translates to:
  /// **'Read-only link ready for that chat'**
  String get collectionsShareDone;

  /// No description provided for @scheduledEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled'**
  String get scheduledEmptyTitle;

  /// No description provided for @scheduledEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Repeating messages you add here appear with their next send times.'**
  String get scheduledEmptyBody;

  /// No description provided for @scheduledRepeatNone.
  ///
  /// In en, this message translates to:
  /// **'Does not repeat'**
  String get scheduledRepeatNone;

  /// No description provided for @scheduledRepeatDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get scheduledRepeatDaily;

  /// No description provided for @scheduledRepeatWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get scheduledRepeatWeekly;

  /// No description provided for @scheduledRepeatMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get scheduledRepeatMonthly;

  /// No description provided for @scheduledPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get scheduledPaused;

  /// No description provided for @scheduledBodyLabel.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get scheduledBodyLabel;

  /// No description provided for @scheduledNoEnd.
  ///
  /// In en, this message translates to:
  /// **'No end date'**
  String get scheduledNoEnd;

  /// No description provided for @scheduledCreate.
  ///
  /// In en, this message translates to:
  /// **'Add repeating message'**
  String get scheduledCreate;

  /// No description provided for @expressionSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Text stickers and reactions'**
  String get expressionSheetTitle;

  /// No description provided for @expressionError.
  ///
  /// In en, this message translates to:
  /// **'Stickers and reactions could not be loaded.'**
  String get expressionError;

  /// No description provided for @expressionOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Try again when the connection returns.'**
  String get expressionOffline;

  /// No description provided for @stickerMakerTitle.
  ///
  /// In en, this message translates to:
  /// **'Text sticker maker'**
  String get stickerMakerTitle;

  /// No description provided for @stickerPhraseLabel.
  ///
  /// In en, this message translates to:
  /// **'Phrase'**
  String get stickerPhraseLabel;

  /// No description provided for @stickerPhraseHint.
  ///
  /// In en, this message translates to:
  /// **'Short phrase'**
  String get stickerPhraseHint;

  /// No description provided for @stickerLivePreview.
  ///
  /// In en, this message translates to:
  /// **'Live preview'**
  String get stickerLivePreview;

  /// No description provided for @stickerStyleLabel.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get stickerStyleLabel;

  /// No description provided for @stickerSave.
  ///
  /// In en, this message translates to:
  /// **'Save sticker'**
  String get stickerSave;

  /// No description provided for @stickerFavourite.
  ///
  /// In en, this message translates to:
  /// **'Favourite'**
  String get stickerFavourite;

  /// No description provided for @stickerFavourites.
  ///
  /// In en, this message translates to:
  /// **'Saved favourites'**
  String get stickerFavourites;

  /// No description provided for @reactionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom reactions'**
  String get reactionsTitle;

  /// No description provided for @reactionAddLabel.
  ///
  /// In en, this message translates to:
  /// **'Emoji or sticker'**
  String get reactionAddLabel;

  /// No description provided for @reactionAddHint.
  ///
  /// In en, this message translates to:
  /// **'Type an emoji'**
  String get reactionAddHint;

  /// No description provided for @reactionAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add reaction'**
  String get reactionAddButton;

  /// No description provided for @reactionEmpty.
  ///
  /// In en, this message translates to:
  /// **'No custom reactions yet.'**
  String get reactionEmpty;

  /// No description provided for @reactionAllowedAll.
  ///
  /// In en, this message translates to:
  /// **'All reactions allowed in this chat'**
  String get reactionAllowedAll;

  /// No description provided for @ste39Label.
  ///
  /// In en, this message translates to:
  /// **'Nastaliq message style'**
  String get ste39Label;

  /// No description provided for @ste39Body.
  ///
  /// In en, this message translates to:
  /// **'Show Urdu text in Nastaliq. Small text uses Naskh for legibility.'**
  String get ste39Body;

  /// No description provided for @nastaliqUrduOnly.
  ///
  /// In en, this message translates to:
  /// **'Urdu only'**
  String get nastaliqUrduOnly;

  /// No description provided for @ste40Label.
  ///
  /// In en, this message translates to:
  /// **'Shared chat theme'**
  String get ste40Label;

  /// No description provided for @ste40Body.
  ///
  /// In en, this message translates to:
  /// **'Both people see the same wallpaper, accent and bubble style. Either of you can switch it off.'**
  String get ste40Body;

  /// No description provided for @sharedThemeBody.
  ///
  /// In en, this message translates to:
  /// **'Both people see the same wallpaper, accent and bubble style. Either of you can switch it off.'**
  String get sharedThemeBody;

  /// No description provided for @sharedThemeConsentLabel.
  ///
  /// In en, this message translates to:
  /// **'Who can propose'**
  String get sharedThemeConsentLabel;

  /// No description provided for @sharedThemeConsentAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get sharedThemeConsentAsk;

  /// No description provided for @sharedThemeConsentAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto-accept from contacts'**
  String get sharedThemeConsentAuto;

  /// No description provided for @sharedThemeConsentOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get sharedThemeConsentOff;

  /// No description provided for @sharedThemeWallpaperLabel.
  ///
  /// In en, this message translates to:
  /// **'Wallpaper'**
  String get sharedThemeWallpaperLabel;

  /// No description provided for @sharedThemeAccentLabel.
  ///
  /// In en, this message translates to:
  /// **'Accent'**
  String get sharedThemeAccentLabel;

  /// No description provided for @sharedThemeBubbleLabel.
  ///
  /// In en, this message translates to:
  /// **'Bubbles'**
  String get sharedThemeBubbleLabel;

  /// No description provided for @sharedThemeWaitingOther.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the other person'**
  String get sharedThemeWaitingOther;

  /// No description provided for @sharedThemeAskedYou.
  ///
  /// In en, this message translates to:
  /// **'The other person proposed a shared theme'**
  String get sharedThemeAskedYou;

  /// No description provided for @sharedThemeAccepted.
  ///
  /// In en, this message translates to:
  /// **'Theme accepted'**
  String get sharedThemeAccepted;

  /// No description provided for @sharedThemeDeclined.
  ///
  /// In en, this message translates to:
  /// **'Theme declined'**
  String get sharedThemeDeclined;

  /// No description provided for @sharedThemeOff.
  ///
  /// In en, this message translates to:
  /// **'No shared theme is active'**
  String get sharedThemeOff;

  /// No description provided for @sharedThemeOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Try again when the connection returns.'**
  String get sharedThemeOffline;

  /// No description provided for @chatMenuScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled and repeating'**
  String get chatMenuScheduled;

  /// No description provided for @chatMenuExpression.
  ///
  /// In en, this message translates to:
  /// **'Text stickers and reactions'**
  String get chatMenuExpression;

  /// No description provided for @chatMenuCollections.
  ///
  /// In en, this message translates to:
  /// **'Saved collections'**
  String get chatMenuCollections;

  /// No description provided for @stickerStyleClean.
  ///
  /// In en, this message translates to:
  /// **'Clean'**
  String get stickerStyleClean;

  /// No description provided for @stickerStyleBold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get stickerStyleBold;

  /// No description provided for @stickerStyleLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get stickerStyleLight;

  /// No description provided for @stickerStyleItalic.
  ///
  /// In en, this message translates to:
  /// **'Italic'**
  String get stickerStyleItalic;

  /// No description provided for @stickerStyleCaps.
  ///
  /// In en, this message translates to:
  /// **'Caps'**
  String get stickerStyleCaps;

  /// No description provided for @stickerStyleWide.
  ///
  /// In en, this message translates to:
  /// **'Wide'**
  String get stickerStyleWide;

  /// No description provided for @stickerStyleUnder.
  ///
  /// In en, this message translates to:
  /// **'Underline'**
  String get stickerStyleUnder;

  /// No description provided for @stickerStyleBoxed.
  ///
  /// In en, this message translates to:
  /// **'Boxed'**
  String get stickerStyleBoxed;

  /// No description provided for @stickerStyleBadge.
  ///
  /// In en, this message translates to:
  /// **'Badge'**
  String get stickerStyleBadge;

  /// No description provided for @stickerStyleMono.
  ///
  /// In en, this message translates to:
  /// **'Mono'**
  String get stickerStyleMono;

  /// No description provided for @stickerStyleSerif.
  ///
  /// In en, this message translates to:
  /// **'Serif'**
  String get stickerStyleSerif;

  /// No description provided for @stickerStyleHeavy.
  ///
  /// In en, this message translates to:
  /// **'Heavy'**
  String get stickerStyleHeavy;

  /// No description provided for @stickerStyleNastaliq.
  ///
  /// In en, this message translates to:
  /// **'Nastaliq'**
  String get stickerStyleNastaliq;

  /// No description provided for @stickerStyleNastaliqBold.
  ///
  /// In en, this message translates to:
  /// **'Nastaliq bold'**
  String get stickerStyleNastaliqBold;

  /// No description provided for @stickerStyleNastaliqBoxed.
  ///
  /// In en, this message translates to:
  /// **'Nastaliq boxed'**
  String get stickerStyleNastaliqBoxed;

  /// No description provided for @stickerStyleNastaliqBadge.
  ///
  /// In en, this message translates to:
  /// **'Nastaliq badge'**
  String get stickerStyleNastaliqBadge;

  /// No description provided for @stickerStyleNaskh.
  ///
  /// In en, this message translates to:
  /// **'Naskh'**
  String get stickerStyleNaskh;

  /// No description provided for @stickerStyleNaskhBold.
  ///
  /// In en, this message translates to:
  /// **'Naskh bold'**
  String get stickerStyleNaskhBold;

  /// No description provided for @stickerStyleNaskhBoxed.
  ///
  /// In en, this message translates to:
  /// **'Naskh boxed'**
  String get stickerStyleNaskhBoxed;

  /// No description provided for @stickerStyleNaskhBadge.
  ///
  /// In en, this message translates to:
  /// **'Naskh badge'**
  String get stickerStyleNaskhBadge;

  /// No description provided for @stickerStyleUrduWide.
  ///
  /// In en, this message translates to:
  /// **'Urdu wide'**
  String get stickerStyleUrduWide;

  /// No description provided for @stickerStyleUrduUnder.
  ///
  /// In en, this message translates to:
  /// **'Urdu underline'**
  String get stickerStyleUrduUnder;

  /// No description provided for @stickerStyleAir.
  ///
  /// In en, this message translates to:
  /// **'Air'**
  String get stickerStyleAir;

  /// No description provided for @stickerStylePunch.
  ///
  /// In en, this message translates to:
  /// **'Punch'**
  String get stickerStylePunch;

  /// No description provided for @scheduledEndDays.
  ///
  /// In en, this message translates to:
  /// **'Ends in {days} days'**
  String scheduledEndDays(int days);

  /// No description provided for @sharedThemeActive.
  ///
  /// In en, this message translates to:
  /// **'{wallpaper} wallpaper · {accent} accent · {bubble} bubbles'**
  String sharedThemeActive(String wallpaper, String accent, String bubble);

  /// No description provided for @reactionAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed in this chat: {list}'**
  String reactionAllowed(String list);

  /// No description provided for @ste22Label.
  ///
  /// In en, this message translates to:
  /// **'Chat lock (light)'**
  String get ste22Label;

  /// No description provided for @ste24Label.
  ///
  /// In en, this message translates to:
  /// **'Mentions and replies filter'**
  String get ste24Label;

  /// No description provided for @ste25Label.
  ///
  /// In en, this message translates to:
  /// **'Needs-reply markers'**
  String get ste25Label;

  /// No description provided for @ste43Label.
  ///
  /// In en, this message translates to:
  /// **'Auto-archive inactive chats'**
  String get ste43Label;

  /// No description provided for @chatCleanupTitle.
  ///
  /// In en, this message translates to:
  /// **'Clean-up rules'**
  String get chatCleanupTitle;

  /// No description provided for @chatCleanupOpen.
  ///
  /// In en, this message translates to:
  /// **'Open clean-up rules'**
  String get chatCleanupOpen;

  /// No description provided for @smartFoldersTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart folders'**
  String get smartFoldersTitle;

  /// No description provided for @smartFoldersCreate.
  ///
  /// In en, this message translates to:
  /// **'New smart folder'**
  String get smartFoldersCreate;

  /// No description provided for @smartFoldersEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No smart folders yet'**
  String get smartFoldersEmptyTitle;

  /// No description provided for @smartFoldersEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create a folder that fills itself with rules.'**
  String get smartFoldersEmptyBody;

  /// No description provided for @smartFoldersError.
  ///
  /// In en, this message translates to:
  /// **'Smart folders could not be loaded.'**
  String get smartFoldersError;

  /// No description provided for @smartFoldersDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete smart folder'**
  String get smartFoldersDelete;

  /// No description provided for @smartFolderNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get smartFolderNameLabel;

  /// No description provided for @smartFolderNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Unread from family'**
  String get smartFolderNameHint;

  /// No description provided for @smartFolderSave.
  ///
  /// In en, this message translates to:
  /// **'Save folder'**
  String get smartFolderSave;

  /// No description provided for @smartFolderCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get smartFolderCancel;

  /// No description provided for @smartFolderMatchLabel.
  ///
  /// In en, this message translates to:
  /// **'Match chats'**
  String get smartFolderMatchLabel;

  /// No description provided for @smartFolderMatchAll.
  ///
  /// In en, this message translates to:
  /// **'All rules (AND)'**
  String get smartFolderMatchAll;

  /// No description provided for @smartFolderMatchAny.
  ///
  /// In en, this message translates to:
  /// **'Any rule (OR)'**
  String get smartFolderMatchAny;

  /// No description provided for @smartFolderRuleLabel.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get smartFolderRuleLabel;

  /// No description provided for @smartFolderRulesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one rule.'**
  String get smartFolderRulesEmpty;

  /// No description provided for @smartFolderFieldUnread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get smartFolderFieldUnread;

  /// No description provided for @smartFolderFieldMentions.
  ///
  /// In en, this message translates to:
  /// **'Mentions'**
  String get smartFolderFieldMentions;

  /// No description provided for @smartFolderFieldGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get smartFolderFieldGroups;

  /// No description provided for @smartFolderFieldPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get smartFolderFieldPeople;

  /// No description provided for @smartFolderFieldLabels.
  ///
  /// In en, this message translates to:
  /// **'Labels'**
  String get smartFolderFieldLabels;

  /// No description provided for @smartFolderPinToday.
  ///
  /// In en, this message translates to:
  /// **'Pin to Today'**
  String get smartFolderPinToday;

  /// No description provided for @smartFolderUnpinToday.
  ///
  /// In en, this message translates to:
  /// **'Unpin from Today'**
  String get smartFolderUnpinToday;

  /// No description provided for @smartFolderEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit smart folder'**
  String get smartFolderEdit;

  /// No description provided for @smartFolderDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get smartFolderDelete;

  /// No description provided for @cleanupAutoArchiveLabel.
  ///
  /// In en, this message translates to:
  /// **'Auto-archive inactive chats'**
  String get cleanupAutoArchiveLabel;

  /// No description provided for @cleanupOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get cleanupOff;

  /// No description provided for @cleanupArchiveNow.
  ///
  /// In en, this message translates to:
  /// **'Archive inactive chats'**
  String get cleanupArchiveNow;

  /// No description provided for @cleanupMediaTitle.
  ///
  /// In en, this message translates to:
  /// **'Large media'**
  String get cleanupMediaTitle;

  /// No description provided for @cleanupMediaBody.
  ///
  /// In en, this message translates to:
  /// **'Suggestions to clear media over 25 MB.'**
  String get cleanupMediaBody;

  /// No description provided for @cleanupMediaClear.
  ///
  /// In en, this message translates to:
  /// **'Clear selected media'**
  String get cleanupMediaClear;

  /// No description provided for @cleanupSuggestionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to clean up.'**
  String get cleanupSuggestionsEmpty;

  /// No description provided for @cleanupUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get cleanupUndo;

  /// No description provided for @cleanupError.
  ///
  /// In en, this message translates to:
  /// **'Clean-up rules could not be loaded.'**
  String get cleanupError;

  /// No description provided for @cleanupInactiveChat.
  ///
  /// In en, this message translates to:
  /// **'Inactive chat'**
  String get cleanupInactiveChat;

  /// No description provided for @cleanupLargeMedia.
  ///
  /// In en, this message translates to:
  /// **'Large file'**
  String get cleanupLargeMedia;

  /// No description provided for @mentionsRepliesTitle.
  ///
  /// In en, this message translates to:
  /// **'Mentions and replies'**
  String get mentionsRepliesTitle;

  /// No description provided for @mentionsClear.
  ///
  /// In en, this message translates to:
  /// **'Mark read'**
  String get mentionsClear;

  /// No description provided for @mentionLabel.
  ///
  /// In en, this message translates to:
  /// **'Mention'**
  String get mentionLabel;

  /// No description provided for @replyLabel.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get replyLabel;

  /// No description provided for @mentionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No mentions or replies waiting.'**
  String get mentionsEmpty;

  /// No description provided for @needsReplyTitle.
  ///
  /// In en, this message translates to:
  /// **'Needs reply'**
  String get needsReplyTitle;

  /// No description provided for @needsReplyMarker.
  ///
  /// In en, this message translates to:
  /// **'Needs reply'**
  String get needsReplyMarker;

  /// No description provided for @needsReplyQuick.
  ///
  /// In en, this message translates to:
  /// **'Quick reply'**
  String get needsReplyQuick;

  /// No description provided for @needsReplyQuickHint.
  ///
  /// In en, this message translates to:
  /// **'Write a quick reply'**
  String get needsReplyQuickHint;

  /// No description provided for @needsReplySend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get needsReplySend;

  /// No description provided for @needsReplyDue.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your reply'**
  String get needsReplyDue;

  /// No description provided for @needsReplyToday.
  ///
  /// In en, this message translates to:
  /// **'In Today'**
  String get needsReplyToday;

  /// No description provided for @needsReplyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No chats need a reply.'**
  String get needsReplyEmpty;

  /// No description provided for @bulkSelectChats.
  ///
  /// In en, this message translates to:
  /// **'Select chats'**
  String get bulkSelectChats;

  /// No description provided for @bulkDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get bulkDone;

  /// No description provided for @bulkArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get bulkArchive;

  /// No description provided for @bulkMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get bulkMute;

  /// No description provided for @bulkMarkRead.
  ///
  /// In en, this message translates to:
  /// **'Mark read'**
  String get bulkMarkRead;

  /// No description provided for @bulkMoveFolder.
  ///
  /// In en, this message translates to:
  /// **'Move to folder'**
  String get bulkMoveFolder;

  /// No description provided for @bulkUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get bulkUndo;

  /// No description provided for @bulkArchived.
  ///
  /// In en, this message translates to:
  /// **'Chats archived'**
  String get bulkArchived;

  /// No description provided for @bulkUndone.
  ///
  /// In en, this message translates to:
  /// **'Action undone'**
  String get bulkUndone;

  /// No description provided for @bulkLabel.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get bulkLabel;

  /// No description provided for @chatLockTitle.
  ///
  /// In en, this message translates to:
  /// **'Chat lock (light)'**
  String get chatLockTitle;

  /// No description provided for @chatLockOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get chatLockOff;

  /// No description provided for @chatLockOn.
  ///
  /// In en, this message translates to:
  /// **'Lock chat'**
  String get chatLockOn;

  /// No description provided for @chatLockIdleLabel.
  ///
  /// In en, this message translates to:
  /// **'Ask biometrics after'**
  String get chatLockIdleLabel;

  /// No description provided for @chatLockIdleNever.
  ///
  /// In en, this message translates to:
  /// **'Every open'**
  String get chatLockIdleNever;

  /// No description provided for @chatLockNeutral.
  ///
  /// In en, this message translates to:
  /// **'Show as neutral row'**
  String get chatLockNeutral;

  /// No description provided for @chatLockedRow.
  ///
  /// In en, this message translates to:
  /// **'Locked chat'**
  String get chatLockedRow;

  /// No description provided for @chatLockedBody.
  ///
  /// In en, this message translates to:
  /// **'Unlock to see this chat'**
  String get chatLockedBody;

  /// No description provided for @chatLockUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get chatLockUnlock;

  /// No description provided for @smartFolderPreview.
  ///
  /// In en, this message translates to:
  /// **'Matches {count} chats'**
  String smartFolderPreview(int count);

  /// No description provided for @cleanupDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String cleanupDays(int days);

  /// No description provided for @cleanupArchivedCount.
  ///
  /// In en, this message translates to:
  /// **'Archived {count} chats'**
  String cleanupArchivedCount(int count);

  /// No description provided for @cleanupMediaCleared.
  ///
  /// In en, this message translates to:
  /// **'Cleared {count} items'**
  String cleanupMediaCleared(int count);

  /// No description provided for @mentionsJump.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting'**
  String mentionsJump(int count);

  /// No description provided for @bulkBarTitle.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String bulkBarTitle(int count);

  /// No description provided for @chatLockIdle.
  ///
  /// In en, this message translates to:
  /// **'{minutes} minutes'**
  String chatLockIdle(int minutes);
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
