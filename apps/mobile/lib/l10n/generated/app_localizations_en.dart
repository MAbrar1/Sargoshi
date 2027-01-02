// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class SgLocalizationsEn extends SgLocalizations {
  SgLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Sargoshi';

  @override
  String get contrastGuardAccentUnreachable =>
      'The selected accent cannot reach 4.5:1 on this theme. Choose another accent.';

  @override
  String contrastGuardAccentWhiteUnreachable(String accentId) {
    return 'The selected accent $accentId cannot reach 4.5:1 with white text.';
  }

  @override
  String contrastGuardPairRefused(String ratio, String requiredRatio) {
    return 'Contrast $ratio:1 is below the required $requiredRatio:1. This colour pair is refused.';
  }

  @override
  String contrastGuardThemeFails(String themeId, String accentId) {
    return 'Theme $themeId with accent $accentId fails contrast. Choose another accent.';
  }

  @override
  String messageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages',
      one: '1 message',
      zero: 'No messages',
    );
    return '$_temp0';
  }

  @override
  String get liteUiSettingLabel => 'Lite UI';

  @override
  String get languageSettingLabel => 'App language';

  @override
  String get languageOptionSystem => 'System';

  @override
  String get languageOptionEnglish => 'English';

  @override
  String get languageOptionUrdu => 'Urdu';

  @override
  String get numberSettingLabel => 'Numbers';

  @override
  String get numberOptionWestern => 'Western';

  @override
  String get numberOptionEasternArabic => 'Eastern Arabic';

  @override
  String get groupLanguageAndRegion => 'Language and region';

  @override
  String get groupMediaAndStorage => 'Media and storage';

  @override
  String get upgradeButtonLabel => 'Upgrade';

  @override
  String get actionRetry => 'Retry';

  @override
  String get actionReport => 'Report';

  @override
  String get errorBoundaryTitle => 'Something went wrong';

  @override
  String get errorBoundaryMessage =>
      'This part could not load. Your other data is safe. Try again or report the problem.';

  @override
  String get groupAdvancedAndAbout => 'Advanced and About';

  @override
  String get databaseCheckSettingLabel => 'Database check';

  @override
  String get databaseCheckOptionRunNow => 'Run now';

  @override
  String get databaseCheckOptionDaily => 'Daily';

  @override
  String get repairScreenTitle => 'Database repair';

  @override
  String get repairIdle => 'No database check is running';

  @override
  String get repairChecking => 'Checking the database';

  @override
  String get repairHealthy => 'The database is healthy';

  @override
  String get repairFailed => 'The database could not be opened';

  @override
  String get repairStepDetect => 'Checking the database';

  @override
  String get repairStepFindBackup => 'Looking for the latest backup';

  @override
  String get repairStepVerifyBackup => 'Verifying the backup';

  @override
  String get repairStepRestoreBackup => 'Restoring from backup';

  @override
  String get repairStepRebuild => 'Rebuilding the database';

  @override
  String get repairStepVerify => 'Verifying the restored database';

  @override
  String get repairStepRecord => 'Saving the repair report';

  @override
  String get repairStepDone => 'Repair finished';

  @override
  String repairPercent(int percent) {
    return '$percent% complete';
  }

  @override
  String get repairDoneButton => 'Done';

  @override
  String get repairRetryButton => 'Try again';

  @override
  String get repairRepairedFromBackup => 'Restored from the latest backup';

  @override
  String get repairRebuiltEmpty =>
      'No usable backup was found. A new empty database was created.';

  @override
  String repairDetailCounts(int chats, int messages, int outbox) {
    return '$chats chats, $messages messages and $outbox queued messages were restored.';
  }

  @override
  String repairDetailSnapshot(String time) {
    return 'Backup saved $time';
  }

  @override
  String repairDetailQuarantine(String name) {
    return 'The damaged file was kept as $name';
  }

  @override
  String get alr25Title => 'Database repaired or check failed';

  @override
  String get alr25Body =>
      'Sargoshi repaired the local database. Your other data is safe. Review what changed and check the backup.';

  @override
  String get alr25SeeWhatChanged => 'See what changed';

  @override
  String get alr25RunBackupCheck => 'Run backup check';

  @override
  String get alr25Dismiss => 'Dismiss';

  @override
  String get alr25BackupCheckOk => 'Backup check passed.';

  @override
  String get alr25BackupCheckFailed => 'No usable backup was found.';

  @override
  String get securityCentreTitle => 'Security centre';

  @override
  String get securityCentreEmpty => 'No security alerts';

  @override
  String get securityCentreLoading => 'Loading security alerts';

  @override
  String get securityCentreLoadFailed => 'Security alerts could not be loaded.';

  @override
  String securityCentreGenericAlertTitle(String alertId) {
    return '$alertId alert';
  }

  @override
  String get securityCentreGenericAlertBody =>
      'Sargoshi recorded a security event for this device.';

  @override
  String securityAlertTime(String time) {
    return 'Recorded $time';
  }

  @override
  String get alr24Title => 'Safe mode started after repeated crashes';

  @override
  String get alr24Body =>
      'Sargoshi started in Safe mode with extras off. Your messages are still readable. Export diagnostics or restart normally.';

  @override
  String get alr24ExportDiagnostics => 'Export diagnostics';

  @override
  String get alr24RestartNormally => 'Restart normally';

  @override
  String get safeModeScreenTitle => 'Safe mode';

  @override
  String get safeModeDescription =>
      'Sargoshi detected repeated crashes. Extras stay off so your chats remain readable.';

  @override
  String safeModeCrashes(int count) {
    return 'Recent crashes: $count';
  }

  @override
  String get safeModeDatabaseOk => 'Database check: healthy';

  @override
  String get safeModeDatabaseFailed => 'Database check: failed';

  @override
  String safeModeDiagnosticsReady(int bytes) {
    return 'Diagnostics bundle ready ($bytes bytes).';
  }

  @override
  String get safeModeDiagnosticsFailed => 'Diagnostics could not be exported.';

  @override
  String get safeModeRestartDone =>
      'Crash history cleared. Sargoshi will start normally next time.';

  @override
  String get stn14Label => 'Safe mode';

  @override
  String get stn14RestartInSafeMode => 'Restart in Safe mode';

  @override
  String get signupTitle => 'Sign up';

  @override
  String get signupWelcomeTitle => 'Welcome to Sargoshi';

  @override
  String get signupWelcomeBody => 'Private chats, made for slow networks.';

  @override
  String get signupMethodPhone => 'Phone';

  @override
  String get signupMethodEmail => 'Email';

  @override
  String get signupPhoneLabel => 'Phone number';

  @override
  String get signupPhoneHint => '+923001234567';

  @override
  String get signupEmailLabel => 'Email address';

  @override
  String get signupEmailHint => 'name@example.com';

  @override
  String get signupIdentifierInvalidPhone =>
      'Enter a phone number in international format, for example +923001234567.';

  @override
  String get signupIdentifierInvalidEmail => 'Enter a valid email address.';

  @override
  String get signupIdentifierEmptyTitle =>
      'Enter your phone number or email to start';

  @override
  String get signupIdentifierEmptyBody => 'We will send you a 6-digit code.';

  @override
  String get signupSendCode => 'Send code';

  @override
  String get signupSendCodeEmail => 'Email me the code';

  @override
  String get signupSendCodeVoice => 'Call me with the code';

  @override
  String get signupVoiceUnavailable =>
      'Voice calls are not available right now. Try SMS instead.';

  @override
  String get signupLoading => 'Loading';

  @override
  String get signupErrorTitle => 'Something went wrong';

  @override
  String get signupErrorSend => 'The code could not be sent.';

  @override
  String get signupErrorVerify => 'The code could not be checked.';

  @override
  String get signupErrorRegister => 'The account could not be created.';

  @override
  String get signupErrorAge => 'Your age band could not be saved.';

  @override
  String get signupRateLimited =>
      'Too many tries. Wait a little and try again.';

  @override
  String get signupServerError => 'The server is busy. Try again.';

  @override
  String get signupOfflineTitle => 'You are offline';

  @override
  String get signupOffline => 'Check your connection and try again.';

  @override
  String get signupPermissionTitle => 'Permission denied';

  @override
  String get signupPermissionDenied =>
      'Check network access for Sargoshi and try again.';

  @override
  String get signupRetry => 'Try again';

  @override
  String get signupContinue => 'Continue';

  @override
  String signupCodeSentSms(String contact) {
    return 'We sent a 6-digit code by SMS to $contact.';
  }

  @override
  String signupCodeSentEmail(String contact) {
    return 'We sent a 6-digit code by email to $contact.';
  }

  @override
  String signupCodeSentVoice(String contact) {
    return 'We are calling $contact with your 6-digit code.';
  }

  @override
  String get signupVerifyTitle => 'Enter your code';

  @override
  String get signupVerifyLabel => '6-digit code';

  @override
  String get signupVerifyHint => '123456';

  @override
  String get signupVerifyButton => 'Verify';

  @override
  String get signupCodeInvalid =>
      'That code is not correct or has expired. Check the code and try again.';

  @override
  String signupResendIn(int seconds) {
    return 'Resend in $seconds s';
  }

  @override
  String get signupResendCode => 'Resend code';

  @override
  String get signupCodeAutofilled => 'Code filled from the SMS.';

  @override
  String get signupChangeIdentifier => 'Use another phone or email';

  @override
  String get signupCodeEmptyTitle => 'The code has not arrived yet';

  @override
  String get signupCodeEmptyBody =>
      'Check your connection, then resend the code.';

  @override
  String get signupUsernameTitle => 'Choose a username';

  @override
  String get signupUsernameBody =>
      'Usernames are lowercase, 3 to 32 characters, using letters, numbers and underscores.';

  @override
  String get signupUsernameEmptyTitle => 'Pick a username to continue';

  @override
  String get signupUsernameLabel => 'Username';

  @override
  String get signupUsernameHint => 'your_name';

  @override
  String get signupUsernameInvalid =>
      'Use 3 to 32 lowercase letters, numbers or underscores, starting with a letter.';

  @override
  String get signupUsernameReserved =>
      'That username is reserved. Try another.';

  @override
  String get signupUsernameTaken => 'That username is taken. Try another.';

  @override
  String get signupRegisterButton => 'Create account';

  @override
  String get signupIdentifierInUse =>
      'This phone or email already has an account on this server.';

  @override
  String get signupAgeTitle => 'Your age';

  @override
  String get signupAgeBody =>
      'Choose your date of birth. We do not ask for an ID and we do not upload your date of birth.';

  @override
  String get signupAgeDay => 'Day';

  @override
  String get signupAgeMonth => 'Month';

  @override
  String get signupAgeYear => 'Year';

  @override
  String get signupMonth1 => 'January';

  @override
  String get signupMonth2 => 'February';

  @override
  String get signupMonth3 => 'March';

  @override
  String get signupMonth4 => 'April';

  @override
  String get signupMonth5 => 'May';

  @override
  String get signupMonth6 => 'June';

  @override
  String get signupMonth7 => 'July';

  @override
  String get signupMonth8 => 'August';

  @override
  String get signupMonth9 => 'September';

  @override
  String get signupMonth10 => 'October';

  @override
  String get signupMonth11 => 'November';

  @override
  String get signupMonth12 => 'December';

  @override
  String get signupAgeBandUnder13 => 'Under 13';

  @override
  String get signupAgeBand13to15 => '13 to 15';

  @override
  String get signupAgeBand16over => '16 or older';

  @override
  String signupAgeSelected(int day, String month, int year) {
    return 'Date of birth: $day $month $year';
  }

  @override
  String signupAgeDefaultsTitle(String band) {
    return 'Defaults for $band';
  }

  @override
  String get signupAgeDefaultsUnder13 =>
      'A parent manages this account. Messages from contacts only. Group invites from contacts only. The child sees these rules. Parents cannot read messages.';

  @override
  String get signupAgeDefaults13to15 =>
      'Messages from contacts only. Group invites from contacts only. Username discovery is off.';

  @override
  String get signupAgeDefaults16over =>
      'Standard privacy defaults. You can change them later in Settings.';

  @override
  String get signupParentRouteTitle => 'Parent-managed accounts';

  @override
  String get signupParentRouteBody =>
      'A parent-managed account is set up with a parent\'s account. Parents control who can contact the child and which groups the child can join. The child sees these rules, there is no hidden mode, and parents cannot read messages.';

  @override
  String get signupAgeSaveButton => 'Save age band';

  @override
  String get signupAgeSaved => 'Age band saved.';

  @override
  String get signupAgeLocked =>
      'Your age band is already saved and cannot be changed.';

  @override
  String get signupInvalidAgeBand => 'That age band is not valid.';

  @override
  String get stc15Label => 'Date of birth and age settings';

  @override
  String signupAgeProfileRow(String date, String band) {
    return 'Date of birth: $date, age band: $band';
  }

  @override
  String get signupAgeDone => 'Continue to Sargoshi';

  @override
  String get signupAgePickerDay => 'Choose the day of birth';

  @override
  String get signupAgePickerMonth => 'Choose the month of birth';

  @override
  String get signupAgePickerYear => 'Choose the year of birth';

  @override
  String get signupAgeNoId => 'We do not ask for an ID or any document.';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonEveryone => 'Everyone';

  @override
  String get commonContacts => 'Contacts';

  @override
  String get commonNobody => 'Nobody';

  @override
  String get homeWelcomeTitle => 'Welcome to Sargoshi';

  @override
  String get homeWelcomeBody =>
      'Create your account to start a private conversation.';

  @override
  String get homeCreateAccount => 'Create account';

  @override
  String get homeAccountTitle => 'Your account';

  @override
  String get homeProfileEntry => 'Profile';

  @override
  String get homeUsernameEntry => 'Username';

  @override
  String get homeCardEntry => 'Profile card';

  @override
  String get homeStatusSet => 'Set status';

  @override
  String get homeAccountError => 'Could not load your account.';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profilePhotoPick => 'Choose photo';

  @override
  String get profilePhotoRemove => 'Remove photo';

  @override
  String get profilePhotoTooLarge =>
      'That photo is too large. Choose one under 2 MB.';

  @override
  String get profileDisplayName => 'Display name';

  @override
  String get profileBio => 'Bio';

  @override
  String get profileBioHint => 'Tell people a little about yourself';

  @override
  String get profilePhotoVisibility => 'Who can see your photo';

  @override
  String get profileNameVisibility => 'Who can see your name';

  @override
  String get profileBioVisibility => 'Who can see your bio';

  @override
  String get profileAudioVisibility => 'Who can hear your name';

  @override
  String get profileAudioTitle => 'Name pronunciation';

  @override
  String get profileAudioRecord => 'Record pronunciation';

  @override
  String get profileAudioStop => 'Stop recording';

  @override
  String get profileAudioPlay => 'Play pronunciation';

  @override
  String get profileAudioStopPlay => 'Stop audio';

  @override
  String get profileAudioDelete => 'Delete pronunciation';

  @override
  String get profileAudioRecorded => 'Pronunciation saved on this device.';

  @override
  String get profileAudioPermission =>
      'Microphone permission is needed to record your name.';

  @override
  String get profilePreview => 'Preview as';

  @override
  String get profilePreviewTitle => 'What others see';

  @override
  String get profilePreviewHidden => 'Hidden for this audience';

  @override
  String get profileSave => 'Save profile';

  @override
  String get profileSaved => 'Profile saved.';

  @override
  String get profileNameError => 'Enter a name up to 64 characters.';

  @override
  String get profileBioError => 'Keep your bio under 160 characters.';

  @override
  String get profileCardLink => 'Profile card and links';

  @override
  String get profileUsernameLink => 'Change username';

  @override
  String get profileEmptyTitle => 'No account yet';

  @override
  String get profileEmptyBody =>
      'Create an account first to edit your profile.';

  @override
  String get profilePermissionDenied =>
      'Allow access to your account to edit this profile.';

  @override
  String get usernameTitle => 'Change username';

  @override
  String get usernameCurrent => 'Current username';

  @override
  String get usernameNew => 'New username';

  @override
  String get usernameHint => '3 to 32 letters, numbers or underscores';

  @override
  String get usernameCheck => 'Check availability';

  @override
  String get usernameAvailable => 'That username is available.';

  @override
  String get usernameReclaimable =>
      'This was your old username and is still reserved for you.';

  @override
  String get usernameTaken => 'That username is taken. Try another.';

  @override
  String get usernameReserved => 'That username is reserved. Try another.';

  @override
  String get usernameBurner => 'That username cannot be used. Try another.';

  @override
  String get usernameSame => 'That is already your username.';

  @override
  String get usernameInvalid =>
      'Use 3 to 32 lowercase letters, numbers or underscores, starting with a letter. Reserved names are blocked.';

  @override
  String usernameCooldown(String date) {
    return 'You can change your username again on $date.';
  }

  @override
  String get usernameCooldownActive => 'Username change is on cooldown.';

  @override
  String usernameOldReserved(String username, String date) {
    return 'Your old username @$username is reserved for you until $date.';
  }

  @override
  String get usernameChange => 'Change username';

  @override
  String get usernameChanged => 'Username changed.';

  @override
  String get usernameLookalikeTitle => 'This looks like another name';

  @override
  String usernameLookalikeCurrent(String username) {
    return 'Looks like your current username @$username.';
  }

  @override
  String usernameLookalikeReserved(String username) {
    return 'Looks like your reserved username @$username.';
  }

  @override
  String usernameLookalikeDisplay(String name) {
    return 'Looks like your display name $name.';
  }

  @override
  String usernameCooldownError(String days) {
    return 'Username change is locked for $days days.';
  }

  @override
  String get usernameError => 'Could not check the username. Try again.';

  @override
  String get usernameEmptyTitle => 'No account yet';

  @override
  String get usernameEmptyBody =>
      'Create an account first to choose a username.';

  @override
  String get statusTitle => 'Status';

  @override
  String get statusEmpty => 'No status set.';

  @override
  String get statusEmoji => 'Emoji';

  @override
  String get statusText => 'Status text';

  @override
  String get statusTextError => 'Write a short status first.';

  @override
  String get statusDuration => 'Clear after';

  @override
  String get statusDuration30m => '30 minutes';

  @override
  String get statusDuration1h => '1 hour';

  @override
  String get statusDuration4h => '4 hours';

  @override
  String get statusDuration8h => '8 hours';

  @override
  String get statusDurationNone => 'No end';

  @override
  String get statusAudience => 'Who can see your status';

  @override
  String get statusPresetWork => 'Work';

  @override
  String get statusPresetPraying => 'Praying';

  @override
  String get statusPresetDriving => 'Driving';

  @override
  String get statusPresetAway => 'Away';

  @override
  String get statusSave => 'Save status';

  @override
  String get statusSaved => 'Status saved.';

  @override
  String get statusClear => 'Clear status';

  @override
  String get statusCleared => 'Status cleared.';

  @override
  String get statusError => 'Could not save the status. Try again.';

  @override
  String statusEndsAt(String date) {
    return 'Ends $date';
  }

  @override
  String get cardTitle => 'Profile card';

  @override
  String get cardStyle => 'Card style';

  @override
  String get cardStyleLight => 'Light';

  @override
  String get cardStyleDark => 'Dark';

  @override
  String get cardStylePrint => 'Print';

  @override
  String get cardBanner => 'Banner';

  @override
  String get cardBannerDawn => 'Dawn';

  @override
  String get cardBannerVault => 'Vault';

  @override
  String get cardBannerSubtle => 'Subtle';

  @override
  String get cardBannerSolid => 'Solid';

  @override
  String get cardAccent => 'Accent';

  @override
  String get cardLinksTitle => 'Links';

  @override
  String get cardAddLink => 'Add link';

  @override
  String get cardLinkLabel => 'Label';

  @override
  String get cardLinkUrl => 'Link address';

  @override
  String get cardRemoveLink => 'Remove link';

  @override
  String get cardLinksError =>
      'Each link needs a label and an http or https address. Up to 5 links.';

  @override
  String get cardAudience => 'Preview as';

  @override
  String get cardSave => 'Save profile card';

  @override
  String get cardSaved => 'Profile card saved.';

  @override
  String get cardSaveImage => 'Save image';

  @override
  String get cardShare => 'Share';

  @override
  String get cardPrint => 'Print';

  @override
  String get cardImageSaved => 'Share card image saved.';

  @override
  String get cardShareUnavailable => 'Sharing is not available on this device.';

  @override
  String get cardPrintStarted => 'Print dialog opened.';

  @override
  String get cardShareError => 'Could not share the card. Try again.';

  @override
  String get cardPermissionDenied =>
      'Permission is needed to save, share or print the card.';

  @override
  String get cardEmptyTitle => 'No account yet';

  @override
  String get cardEmptyBody =>
      'Create an account first to design your profile card.';

  @override
  String get cardSoundPronounce => 'Name pronunciation';

  @override
  String get cardWorking => 'Preparing card...';

  @override
  String get cardFindMe => 'Find me on Sargoshi';

  @override
  String get cardQrLabel => 'QR code for your profile';

  @override
  String get cardPhotoAlt => 'Profile photo';

  @override
  String get cardShared => 'Share sheet opened.';

  @override
  String get appLockTitle => 'App lock';

  @override
  String get appLockSetupSubtitle =>
      'Lock Sargoshi with a PIN or biometrics. This is separate from the Vault lock.';

  @override
  String get appLockModeLabel => 'App lock';

  @override
  String get appLockModeOff => 'Off';

  @override
  String get appLockModePin => 'PIN';

  @override
  String get appLockModeBiometrics => 'Biometrics';

  @override
  String get appLockAfterLabel => 'Lock after';

  @override
  String get appLockAfterImmediately => 'Immediately';

  @override
  String get appLockAfter1m => '1 min';

  @override
  String get appLockAfter5m => '5 min';

  @override
  String get appLockAfter30m => '30 min';

  @override
  String get appLockPinLabel => '6-digit PIN';

  @override
  String get appLockPinHint => 'Use 6 digits';

  @override
  String get appLockPinConfirmLabel => 'Confirm PIN';

  @override
  String get appLockPinLengthError => 'Use a PIN of exactly 6 digits.';

  @override
  String get appLockPinMismatch => 'The two PINs do not match.';

  @override
  String get appLockBiometricFallbackNote =>
      'Biometrics unlock the app. Your PIN is the fallback.';

  @override
  String get appLockSave => 'Save app lock';

  @override
  String get appLockSaved => 'App lock saved.';

  @override
  String get appLockSaveError => 'Could not save the app lock. Try again.';

  @override
  String get appLockBiometricUnavailable =>
      'Biometrics are not available on this device. Set a PIN instead.';

  @override
  String get appLockBiometricReason => 'Unlock Sargoshi';

  @override
  String get appLockBiometricUsePin => 'Use PIN';

  @override
  String get appLockWorking => 'Saving app lock...';

  @override
  String get appLockOfflineHint =>
      'App lock works offline. Nothing leaves this device.';

  @override
  String get appLockGateTitle => 'Sargoshi is locked';

  @override
  String get appLockGatePinPrompt => 'Enter your 6-digit PIN';

  @override
  String get appLockGateBiometricPrompt => 'Use biometrics or your PIN';

  @override
  String get appLockGateBackspace => 'Delete digit';

  @override
  String appLockGateWrongPin(String remaining) {
    return 'Wrong PIN. $remaining tries left before a delay.';
  }

  @override
  String appLockGateDelay(String seconds) {
    return 'Too many wrong PINs. Try again in $seconds s.';
  }

  @override
  String get appLockGateDelayOnly => 'Too many wrong PINs. Try again later.';

  @override
  String get appLockGateLoading => 'Checking your lock...';

  @override
  String get appLockGateChecking => 'Checking PIN...';

  @override
  String get appLockGateErrorTitle => 'App lock could not load';

  @override
  String get appLockGateErrorBody =>
      'The stored lock data is damaged. Try again.';

  @override
  String get appLockGateRetry => 'Try again';

  @override
  String get appLockPinPadLabel => 'PIN pad';

  @override
  String get appLockGateBiometricFailed =>
      'Biometrics did not work. Use your PIN.';

  @override
  String get reglockTitle => 'Registration lock PIN';

  @override
  String get reglockLoading => 'Loading registration lock...';

  @override
  String get reglockEmptyTitle => 'No account yet';

  @override
  String get reglockEmptyBody =>
      'Create an account first to set a registration lock PIN.';

  @override
  String get reglockIntro =>
      'A registration lock PIN stops anyone from registering your phone number or email on a new account.';

  @override
  String get reglockHintFreeTitle => 'This PIN has no hint';

  @override
  String get reglockHintFreeNote =>
      'No hint and no recovery code are stored. We cannot show or reset this PIN for you if you forget it.';

  @override
  String get reglockOnTitle => 'Registration lock is on';

  @override
  String get reglockOnBody =>
      'Your phone number and email are protected from new registrations.';

  @override
  String reglockLastConfirmed(String date) {
    return 'Last confirmed $date';
  }

  @override
  String get reglockNeverConfirmed => 'Not confirmed yet';

  @override
  String get reglockReminderTitle => 'Re-enter your PIN';

  @override
  String get reglockReminderBody =>
      'It has been 14 days. Re-enter your PIN now so you do not forget it.';

  @override
  String get reglockPinLabel => 'Registration lock PIN';

  @override
  String get reglockPinHint => 'Use 6 digits';

  @override
  String get reglockPinConfirmLabel => 'Confirm PIN';

  @override
  String get reglockPinLengthError => 'Use a PIN of exactly 6 digits.';

  @override
  String get reglockPinMismatch => 'The two PINs do not match.';

  @override
  String get reglockSetAction => 'Set PIN';

  @override
  String get reglockChangeAction => 'Change PIN';

  @override
  String get reglockReenterAction => 'Re-enter PIN';

  @override
  String get reglockRemoveAction => 'Remove registration lock';

  @override
  String get reglockRemoveTitle => 'Remove registration lock?';

  @override
  String get reglockRemoveBody =>
      'Anyone who knows your number or email could then register a new account.';

  @override
  String get reglockRemoveConfirm => 'Remove';

  @override
  String get reglockCancel => 'Cancel';

  @override
  String get reglockSaved => 'Registration lock PIN saved.';

  @override
  String get reglockReentered => 'Registration lock PIN confirmed.';

  @override
  String get reglockRemoved => 'Registration lock removed.';

  @override
  String get reglockError =>
      'Could not save the registration lock PIN. Try again.';

  @override
  String reglockRateLimited(String seconds) {
    return 'Too many attempts. Try again in $seconds s.';
  }

  @override
  String get reglockPermissionDenied =>
      'Your session cannot change the registration lock. Sign in again.';

  @override
  String get reglockOffline =>
      'You are offline. Connect to change the registration lock.';

  @override
  String get reglockWorking => 'Working...';

  @override
  String get reglockRetry => 'Try again';

  @override
  String get reglockErrorTitle => 'Something went wrong';

  @override
  String get reglockOfflineTitle => 'You are offline';

  @override
  String get reglockPermissionTitle => 'Permission denied';

  @override
  String get securityAppLockEntry => 'App lock';

  @override
  String get securityReglockEntry => 'Registration lock PIN';

  @override
  String get reglockCurrentPinLabel => 'Current PIN';

  @override
  String get reglockCurrentPinHint => 'Enter the PIN you use now';

  @override
  String get reglockCurrentPinLengthError => 'Enter your current 6-digit PIN.';

  @override
  String get reglockCurrentPinWrong => 'The current PIN is wrong.';

  @override
  String get reglockNewPinLabel => 'New PIN';

  @override
  String get securityPasskeysEntry => 'Passkeys and security keys';

  @override
  String get securityRecoveryEntry => 'Recovery key';

  @override
  String get recoveryTitle => 'Recovery key';

  @override
  String get recoveryEmptyTitle => 'No account yet';

  @override
  String get recoveryEmptyBody =>
      'Create an account first to make your Recovery Kit.';

  @override
  String get recoveryWarningTitle => 'Write these words on paper';

  @override
  String get recoveryWarningBody =>
      'These 24 words unlock your account without a code. Sargoshi support will never ask for them.';

  @override
  String get recoveryKitTitle => 'Recovery Kit';

  @override
  String get recoveryKitNote =>
      'Keep this paper in a safe place. Anyone with these words can sign in.';

  @override
  String get recoverySaveKit => 'Save kit';

  @override
  String get recoveryPrintKit => 'Print kit';

  @override
  String get recoveryKitSaved => 'Recovery Kit saved.';

  @override
  String get recoveryKitPrinted => 'Recovery Kit sent to print.';

  @override
  String get recoveryOffline =>
      'You are offline. Connect to register your recovery key.';

  @override
  String get recoveryPermissionDenied =>
      'Your session cannot save a recovery key. Sign in again.';

  @override
  String get recoveryError => 'Could not save the Recovery Kit. Try again.';

  @override
  String get recoveryQuizTitle => 'Recovery Kit quiz';

  @override
  String get recoveryQuizBody =>
      'Enter three words from your kit to prove you wrote them down.';

  @override
  String get recoveryQuizStart => 'Start quiz';

  @override
  String get recoveryQuizDone => 'Quiz passed.';

  @override
  String recoveryQuizPrompt(String number) {
    return 'Word $number';
  }

  @override
  String get recoveryQuizWrong =>
      'That word does not match. Check your paper and try again.';

  @override
  String get recoveryQuizSubmit => 'Check answers';

  @override
  String get recoveryQuizPassed => 'Quiz passed. Keep your kit safe.';

  @override
  String get recoverySignInSetting => 'Sign in with recovery key';

  @override
  String get recoverySignInSettingBody =>
      'Allow this device to sign in with the recovery key instead of a code.';

  @override
  String get recoverySignInAllow => 'Allow';

  @override
  String get recoverySignInDisallow => 'Disallow';

  @override
  String get recoverySignInAction => 'Sign in with recovery key';

  @override
  String get recoverySigninTitle => 'Sign in with recovery key';

  @override
  String get recoverySigninChecksumWrong =>
      'Checksum looks wrong. Check the words.';

  @override
  String recoverySigninWordUnknown(String number) {
    return 'Word $number is not in the word list.';
  }

  @override
  String get recoverySigninChecksumOk => 'Checksum looks right.';

  @override
  String get recoverySigninQrInvalid =>
      'That QR code is not a Sargoshi Recovery Kit.';

  @override
  String get recoverySigninIdentifierError =>
      'Enter your email or phone number.';

  @override
  String get recoverySigninInvalidPhrase => 'The recovery key is not valid.';

  @override
  String get recoverySigninSuccessTitle => 'Recovery key accepted';

  @override
  String get recoverySigninSuccessBody =>
      'You can now continue to approve this device on a trusted device.';

  @override
  String get recoverySigninFallbackTitle => 'Use a code instead';

  @override
  String get recoverySigninFallbackBody =>
      'You can always sign in with a one-time code if you do not have your recovery key.';

  @override
  String get recoverySigninIdentifierLabel => 'Email or phone number';

  @override
  String get recoverySigninIdentifierHint =>
      'The number or email of your account';

  @override
  String get recoverySigninPhraseLabel => 'Recovery key';

  @override
  String get recoverySigninPhraseHint =>
      'Type all 24 words or scan your Recovery Kit QR';

  @override
  String get recoverySigninSuggestions => 'Word suggestions';

  @override
  String get recoverySigninUnknownWords =>
      'Some words are not in the word list.';

  @override
  String get recoverySigninScan => 'Scan Recovery Kit QR';

  @override
  String get recoverySigninBlockedTitle => 'Recovery-key sign-in is off';

  @override
  String get recoverySigninBlockedBody =>
      'Turn on “Sign in with recovery key” in Recovery key settings first.';

  @override
  String get recoverySigninPermissionDenied =>
      'Scanner permission is needed to use this sign-in.';

  @override
  String get recoverySigninSubmit => 'Sign in';

  @override
  String get recoverySigninUseCode => 'Use a one-time code';

  @override
  String get passkeysTitle => 'Passkeys and security keys';

  @override
  String get passkeysEmptyTitle => 'No account yet';

  @override
  String get passkeysEmptyBody => 'Create an account first to add a passkey.';

  @override
  String get passkeysWhatIsTitle => 'What is a passkey?';

  @override
  String get passkeysWhatIsBody =>
      'A passkey lets you sign in with your fingerprint, face or screen lock. It replaces a code and works across your devices.';

  @override
  String get securityKeysWhatIsBody =>
      'A security key is a small USB-C or NFC key. Tap it to sign in. Keep your recovery key in case you lose it.';

  @override
  String get passkeysWhatIsOk => 'Continue';

  @override
  String get passkeysAdded => 'Added.';

  @override
  String get passkeysTested => 'Key test passed.';

  @override
  String get passkeysSignInAccepted => 'Passkey sign-in accepted.';

  @override
  String get passkeysRemoveTitle => 'Remove this key?';

  @override
  String get passkeysRemoveBody =>
      'You will not be able to use this key to sign in again until you add it again.';

  @override
  String get passkeysRemoveConfirm => 'Remove';

  @override
  String get passkeysRemoved => 'Key removed.';

  @override
  String get passkeysRecoveryPathTitle => 'You can always get back in';

  @override
  String get passkeysRecoveryPathBody =>
      'If you lose a passkey or security key, use your recovery key or a one-time code. Support cannot recover your key.';

  @override
  String get passkeysSignInAction => 'Sign in with passkey';

  @override
  String get passkeysUseRecoveryKey => 'Use recovery key';

  @override
  String get passkeysUseCode => 'Use a one-time code';

  @override
  String get passkeysUnavailableTitle => 'Passkeys are not available';

  @override
  String get passkeysUnavailableBody =>
      'This device has no passkey provider. Use your recovery key or a one-time code.';

  @override
  String get passkeysPermissionDenied =>
      'Credential permission is needed to use passkeys.';

  @override
  String get passkeysError => 'The passkey action failed. Try again.';

  @override
  String get passkeysListTitle => 'Your passkeys and security keys';

  @override
  String get passkeysNone => 'No passkeys or security keys yet.';

  @override
  String get passkeysKindPasskey => 'Passkey';

  @override
  String get passkeysKindSecurityKey => 'Security key';

  @override
  String get passkeysLastUseNever => 'Never used';

  @override
  String passkeysLastUse(String date) {
    return 'Last used $date';
  }

  @override
  String passkeysTestedAt(String date) {
    return 'Tested $date';
  }

  @override
  String get passkeysTestAction => 'Test key';

  @override
  String get passkeysAddTitle => 'Add a passkey or security key';

  @override
  String get passkeysNameHint => 'Name this key';

  @override
  String get passkeysNameError => 'Enter a name for this key.';

  @override
  String get passkeysAddAction => 'Add key';

  @override
  String get passkeysWhatIsButton => 'What is this?';

  @override
  String get linkWaitingTitle => 'Waiting for approval';

  @override
  String linkWaitingBody(String code) {
    return 'Open Sargoshi on a trusted device, choose Approve a new device, and check that the match code is $code.';
  }

  @override
  String get linkCheckAction => 'Check approval';

  @override
  String get linkApprovedTitle => 'Device approved';

  @override
  String get linkApprovedBody => 'This device is linked to your account.';

  @override
  String get linkDeniedTitle => 'Request denied';

  @override
  String get linkDeniedBody =>
      'The request was denied on the trusted device. Try again or use a one-time code.';

  @override
  String get linkExpiredTitle => 'Request expired';

  @override
  String get linkExpiredBody =>
      'This link request expired. Start again or use a one-time code.';

  @override
  String get linkFailed => 'Could not start device linking. Try again.';

  @override
  String get linkUnavailable => 'Could not check the approval. Try again.';

  @override
  String get linkCodeFallback => 'Use a one-time code';

  @override
  String get devicesTitle => 'Devices';

  @override
  String get devicesApproveAction => 'Approve a new device';

  @override
  String get devicesEmpty => 'No devices are waiting for approval.';

  @override
  String get devicesRefresh => 'Refresh';

  @override
  String get devicesApprove => 'Approve';

  @override
  String get devicesDeny => 'Deny';

  @override
  String get devicesApproved => 'Device approved.';

  @override
  String get devicesDenied => 'Device denied.';

  @override
  String devicesMatchCode(String code) {
    return 'Match code: $code';
  }

  @override
  String get devicesLoadError => 'Could not load device requests. Try again.';

  @override
  String get devicesActionError => 'Could not send the decision. Try again.';

  @override
  String get securityDevicesEntry => 'Devices';

  @override
  String get devicesLinkedTitle => 'Linked devices';

  @override
  String get devicesPendingTitle => 'Waiting for approval';

  @override
  String get devicesLinkAction => 'Link a new device';

  @override
  String get devicesCurrentBadge => 'This phone';

  @override
  String get devicesHealthCurrent => 'Active now';

  @override
  String get devicesHealthHealthy => 'Healthy';

  @override
  String get devicesHealthDormant => 'Not seen for 14 days';

  @override
  String devicesLastActive(Object time) {
    return 'Last active: $time';
  }

  @override
  String devicesPlatform(Object platform) {
    return 'Platform: $platform';
  }

  @override
  String devicesAppVersion(Object version) {
    return 'App version: $version';
  }

  @override
  String devicesLocationClass(Object place) {
    return 'Place class: $place';
  }

  @override
  String devicesIpClass(Object ipClass) {
    return 'Network class: $ipClass';
  }

  @override
  String get devicesRenameTitle => 'Rename device';

  @override
  String get devicesRenameHint => 'Device name';

  @override
  String get devicesRenameSave => 'Save name';

  @override
  String get devicesRenamed => 'Device renamed.';

  @override
  String get devicesRevokeAction => 'Sign out this device';

  @override
  String devicesRevokeConfirmTitle(Object name) {
    return 'Sign out $name?';
  }

  @override
  String get devicesRevokeConfirmBody =>
      'This device loses access now and must be approved again to return.';

  @override
  String get devicesRevoked => 'Device signed out.';

  @override
  String get devicesWipeAction => 'Remote wipe';

  @override
  String devicesWipeConfirmTitle(Object name) {
    return 'Wipe $name?';
  }

  @override
  String get devicesWipeConfirmBody =>
      'Erase Sargoshi data on that device. You have 15 minutes to undo.';

  @override
  String get devicesWipeSent => 'Remote wipe queued.';

  @override
  String get devicesNotMeAction => 'This was not me';

  @override
  String get devicesNotMeNotice =>
      'Device signed out and a wipe was queued. Review your security centre.';

  @override
  String get devicesSecurityAlwaysOn =>
      'New-device approval and scam warnings are always on.';

  @override
  String get devicesScamTitle => 'Check this request';

  @override
  String get devicesReviewAction => 'Review';

  @override
  String get devicesSignalRecentCode =>
      'A sign-in code was requested right before this link request.';

  @override
  String get devicesSignalUnfamiliar =>
      'This request came from a different network than your last sign-in.';

  @override
  String get devicesSignalActiveCall => 'This request arrived during a call.';

  @override
  String get devicesSignalOther => 'This request has an unusual sign.';

  @override
  String get devicesLinkTitle => 'Link a new device';

  @override
  String get devicesLinkInstructions =>
      'On the new device, sign in with your recovery key or passkey, then show its QR code. Scan it here to approve.';

  @override
  String get devicesLinkScanAction => 'Scan QR code';

  @override
  String get devicesLinkScanning => 'Checking the request…';

  @override
  String get devicesLinkNotFound =>
      'No matching request is waiting. Check that the new device shows the same code.';

  @override
  String get devicesLinkInvalid =>
      'This QR code is not a Sargoshi device link.';

  @override
  String get devicesLinkPermission =>
      'Camera permission is needed to scan the QR code.';

  @override
  String get devicesLinkPendingHint => 'Or choose a waiting request below.';

  @override
  String get devicesLinkQrHint =>
      'Show this QR code on the new device, then scan it on a trusted device.';

  @override
  String get devicesApprovalSheetTitle => 'Approve new device?';

  @override
  String devicesApprovalPlace(Object place) {
    return 'Approximate place class: $place';
  }

  @override
  String get devicesBiometricReason => 'Approve the new device';

  @override
  String get devicesBiometricFallback => 'Use device PIN';

  @override
  String get devicesBiometricFailed =>
      'Biometric check did not pass. The request was not approved.';

  @override
  String get devicesDetailTitle => 'Device details';

  @override
  String get devicesDetailMissing =>
      'This device is no longer in your linked list.';

  @override
  String devicesHealthDotLabel(Object health) {
    return 'Device health: $health';
  }

  @override
  String get devicesPlatformAndroid => 'Android';

  @override
  String get devicesPlatformIos => 'iOS';

  @override
  String get devicesPlatformDesktop => 'Desktop';

  @override
  String get devicesPlatformWeb => 'Web';

  @override
  String get devicesPlatformOther => 'Device';

  @override
  String get linkCountdownTitle => 'No other device approved yet';

  @override
  String linkCountdownBody(String remaining) {
    return 'You can finish linking after the 24-hour wait: $remaining. Keep this screen open or return later.';
  }

  @override
  String get linkRemainingNone => 'less than a minute';

  @override
  String linkRemainingHoursMinutes(String hours, String minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get contactsAddTitle => 'Add a friend';

  @override
  String get contactsAddInstructions =>
      'Type a username, paste a link, or scan a QR code. No address book is uploaded.';

  @override
  String get contactsAddFieldHint => 'Username or link';

  @override
  String get contactsAddLookupAction => 'Check';

  @override
  String get contactsAddScanAction => 'Scan QR code';

  @override
  String get contactsAddPasteAction => 'Paste link';

  @override
  String get contactsAddShowQrAction => 'Show my QR';

  @override
  String get contactsAddShowQrTitle => 'Scan to add me';

  @override
  String get contactsAddCloseAction => 'Close';

  @override
  String get contactsAddPreviewTitle => 'Add this contact?';

  @override
  String get contactsAddConfirmAction => 'Add contact';

  @override
  String get contactsAddCancelAction => 'Cancel';

  @override
  String get contactsAddAdded => 'Contact added.';

  @override
  String get contactsAddInvalid => 'That is not a Sargoshi username or link.';

  @override
  String get contactsAddNotFound => 'No account has that username.';

  @override
  String get contactsAddExpiredTitle => 'This link has expired';

  @override
  String get contactsAddExpiredBody =>
      'Ask your friend for a fresh contact link or QR code.';

  @override
  String get contactsAddScanPermission =>
      'Camera permission is needed to scan the QR code.';

  @override
  String get contactsAddLoadError => 'Could not check this contact. Try again.';

  @override
  String get contactsAddClipboardBanner =>
      'A contact link is on your clipboard.';

  @override
  String get contactsSavedTitle => 'Saved contacts';

  @override
  String get contactsSavedEmpty => 'No saved contacts yet.';

  @override
  String get contactsRemoveAction => 'Remove contact';

  @override
  String get contactsRemoved => 'Contact removed.';

  @override
  String get contactsProfileTitle => 'Profile preview';

  @override
  String get contactsProfilePreviewNote =>
      'This safe preview shows only the name and username until you add them.';

  @override
  String get contactsProfileAddAction => 'Add contact';

  @override
  String get contactsProfileLoadError =>
      'Could not load this profile. Try again.';

  @override
  String get contactsProfileNotFound => 'This profile is not available.';

  @override
  String get contactsLinksTitle => 'Contact link and QR';

  @override
  String get contactsLinksActive => 'Your link is active.';

  @override
  String get contactsLinksInactive => 'Your link is off.';

  @override
  String get contactsLinksScheduleLabel => 'Rotation schedule';

  @override
  String get contactsLinksScheduleWeekly => 'Weekly';

  @override
  String get contactsLinksScheduleMonthly => 'Monthly';

  @override
  String get contactsLinksScheduleManual => 'Manual';

  @override
  String get contactsLinksRotateAction => 'Rotate link now';

  @override
  String get contactsLinksRevokeAction => 'Revoke now';

  @override
  String get contactsLinksRevoked =>
      'Link revoked. Old QR codes no longer work.';

  @override
  String get contactsLinksRotated => 'New link and QR created.';

  @override
  String contactsLinksExpires(String time) {
    return 'Expires: $time';
  }

  @override
  String contactsLinksLastRotated(String time) {
    return 'Last rotated: $time';
  }

  @override
  String get contactsLinksError => 'Could not update your link. Try again.';

  @override
  String get contactsLinksQrHint => 'Friends can scan this QR to add you.';

  @override
  String get contactsLinksInviteTitle => 'Invite card';

  @override
  String get contactsLinksInviteBody =>
      'Share an image with a QR that opens the right chat after install.';

  @override
  String get contactsLinksShareAction => 'Share invite card';

  @override
  String get contactsLinksShared => 'Invite card shared.';

  @override
  String get contactsLinksShareFailed => 'Could not share the invite card.';

  @override
  String get contactsLinksNoUpload =>
      'Your link only shares your username and display name. No address book upload.';

  @override
  String get contactsLinksShowInviteAction => 'Show invite card';

  @override
  String get devicesWipeEraseTitle => 'This will erase on that device:';

  @override
  String get devicesWipeEraseChats => 'All Sargoshi chats and messages';

  @override
  String get devicesWipeEraseKeys => 'Message keys and device keys';

  @override
  String get devicesWipeEraseVault => 'Vault keys and local settings';

  @override
  String get devicesWipeBiometricReason => 'Confirm remote wipe';

  @override
  String get devicesWipeBiometricFailed =>
      'Biometric check did not pass. The wipe was not queued.';

  @override
  String devicesRevokeWipeAskTitle(String name) {
    return 'Sign out $name?';
  }

  @override
  String get devicesRevokeWipeAskBody =>
      'Do you also want to erase Sargoshi data on that device?';

  @override
  String get devicesRevokeOnlyAction => 'Sign out only';

  @override
  String get devicesRevokeAndWipeAction => 'Sign out and wipe';

  @override
  String get stc11Label => 'Remote wipe on sign-out';

  @override
  String get stc11Help =>
      'Ask before wiping a device you sign out, or always or never wipe.';

  @override
  String get stc11Ask => 'Ask';

  @override
  String get stc11Always => 'Always';

  @override
  String get stc11Never => 'Never';

  @override
  String get alr20Title => 'This device was signed out and wiped by you';

  @override
  String get alr20Body =>
      'Sargoshi data on this device was erased after you asked for a remote wipe. Your account and other devices are safe.';

  @override
  String get alr20SignInAgain => 'Sign in again';

  @override
  String get alr20LearnMore => 'Learn more';

  @override
  String get alr20LearnMoreTitle => 'About remote wipe';

  @override
  String get alr20LearnMoreBody =>
      'Remote wipe erases chats, keys and Vault keys on the selected device on its next connection. The device is signed out and you see this notice on the next open. Sign in again to use Sargoshi on this device.';

  @override
  String get accountSwitcherTitle => 'Accounts';

  @override
  String get accountSwitcherHint => 'Long press the avatar to switch accounts';

  @override
  String get accountSwitcherEmpty => 'No accounts on this device';

  @override
  String get accountSwitcherAdd => 'Add another account';

  @override
  String get accountSwitcherCurrent => 'Current account';

  @override
  String get accountSwitcherLocked => 'Lock on';

  @override
  String get accountSwitcherLoadError => 'Could not load accounts.';

  @override
  String accountSwitcherSelected(String name) {
    return '$name, current account';
  }

  @override
  String get contactsNotesAction => 'Edit nickname and note';

  @override
  String get contactsNotesSheetTitle => 'Nickname and private note';

  @override
  String get contactsNotesDescription =>
      'Stored only on your devices. Sync uses your Recovery Kit key.';

  @override
  String get contactsNicknameLabel => 'Nickname';

  @override
  String get contactsNicknameHint => 'Shown in your contact list';

  @override
  String get contactsPrivateNoteLabel => 'Private note';

  @override
  String get contactsPrivateNoteHint => 'Only you can see this';

  @override
  String get contactsNotesSave => 'Save notes';

  @override
  String get contactsNotesSaved => 'Contact notes saved.';

  @override
  String get contactsNotesFieldLabel => 'Contact nickname and private note';

  @override
  String get contactsSearchHint => 'Search saved contacts';

  @override
  String get contactsSearchEmpty => 'No saved contacts match.';

  @override
  String get contactsNotesSyncAction => 'Sync notes';

  @override
  String get contactsNotesSynced => 'Encrypted contact notes synced.';

  @override
  String get contactsNotesSyncNoKey =>
      'Create a Recovery Kit first to sync notes between your devices.';

  @override
  String get contactsNotesSyncError => 'Notes could not sync now. Try again.';

  @override
  String get contactsNotesSaveError => 'Notes could not be saved. Try again.';

  @override
  String get notificationChannelDescription =>
      'Sargoshi notifications for this account';

  @override
  String contactsPublicName(String name) {
    return 'Public name: $name';
  }

  @override
  String get commonClose => 'Close';

  @override
  String get alr01Title => 'A new device was linked';

  @override
  String get alr01Body =>
      'Check the new device now. If it was not you, lock it out.';

  @override
  String get alr03Title => 'A sign-in code was requested';

  @override
  String get alr03Body => 'Tell us if you asked for this code.';

  @override
  String get alr04Title => 'Wrong Vault or app PIN 3 times';

  @override
  String get alr04Body => 'Try later or reset your PIN.';

  @override
  String get alr07Title => 'Registration lock or recovery key changed';

  @override
  String get alr07Body =>
      'Review the change now. If it was not you, lock it out.';

  @override
  String get alr12Title => 'Invite or call link about to expire';

  @override
  String get alr12Body => 'Make a new link so your contact can still join.';

  @override
  String get alrActionReviewDevice => 'Review device';

  @override
  String get alrActionThisWasntMe => 'This wasn\'t me';

  @override
  String get alrActionThisWasMe => 'This was me';

  @override
  String get alrActionTryLater => 'Try later';

  @override
  String get alrActionReset => 'Reset';

  @override
  String get alrActionReview => 'Review';

  @override
  String get alrActionMakeNewLink => 'Make a new link';

  @override
  String get alrThisWasMeDone => 'Marked as expected.';

  @override
  String get alrThisWasntMeDone =>
      'Review your devices and lock out anything you do not know.';

  @override
  String get alrActionClosed => 'Alert closed.';

  @override
  String get welcomeTitle => 'Private chats, made for you';

  @override
  String get welcomeBody =>
      'Sargoshi keeps your chats, calls and Vault private.';

  @override
  String get welcomePage2Title => 'Only your devices hold the keys';

  @override
  String get welcomePage2Body =>
      'Your messages are sealed on your device. You choose who sees your profile.';

  @override
  String get welcomePage3Title => 'Safe when a phone is lost';

  @override
  String get welcomePage3Body =>
      'Sign out or wipe a lost phone from another device.';

  @override
  String get welcomeNext => 'Next';

  @override
  String get welcomeBack => 'Back';

  @override
  String get welcomeSkip => 'Skip';

  @override
  String get welcomeCreateAccount => 'Create account';

  @override
  String get welcomeSignIn => 'Sign in';

  @override
  String get setupTitle => 'Secure setup';

  @override
  String get setupSubtitle => 'Three short steps protect your account.';

  @override
  String get setupStepLockTitle => 'App lock';

  @override
  String get setupStepLockBody =>
      'Add a PIN or biometrics so only you open Sargoshi.';

  @override
  String get setupStepRecoveryTitle => 'Recovery key';

  @override
  String get setupStepRecoveryBody =>
      'Save the 24-word key so you can sign in on a new device.';

  @override
  String get setupStepVaultTitle => 'Vault';

  @override
  String get setupStepVaultBody =>
      'Optional. Move important chats into an extra locked space.';

  @override
  String get setupOpenLock => 'Set up app lock';

  @override
  String get setupOpenRecovery => 'Show recovery key';

  @override
  String get setupOpenVault => 'Open Vault';

  @override
  String get setupSkip => 'Skip for now';

  @override
  String get setupDone => 'Finish setup';

  @override
  String get setupReminder =>
      'You can finish Secure setup later in Security centre.';

  @override
  String get inactiveTitle => 'Inactive account';

  @override
  String get inactiveBody =>
      'Delete this account after 6, 12 or 24 months without use. We remind you at 30, 7 and 1 day.';

  @override
  String get inactiveOff => 'Off';

  @override
  String inactiveMonths(int months) {
    return '$months months';
  }

  @override
  String get inactiveSave => 'Save timer';

  @override
  String get inactiveSaved => 'Inactive account timer saved.';

  @override
  String get inactiveStillHere => 'I am still here';

  @override
  String get inactiveCheckedIn => 'Timer reset. We know you are still here.';

  @override
  String inactiveDaysLeft(int days) {
    return '$days days left before deletion';
  }

  @override
  String get inactiveReminder30 => 'Reminder: 30 days before deletion';

  @override
  String get inactiveReminder7 => 'Reminder: 7 days before deletion';

  @override
  String get inactiveReminder1 => 'Reminder: 1 day before deletion';

  @override
  String get inactiveError => 'Could not load the inactive account timer.';

  @override
  String get inactiveOffline => 'You are offline. Connect to change the timer.';

  @override
  String get inactivePermissionDenied => 'This device cannot change the timer.';

  @override
  String get inactiveLoading => 'Loading inactive account timer';

  @override
  String get inactiveEmpty => 'The timer is off.';

  @override
  String get dataRequestTitle => 'Request my data';

  @override
  String get dataRequestBody =>
      'Get a copy of the data our servers hold about you as an encrypted file.';

  @override
  String get dataRequestProgress => 'Building your encrypted copy';

  @override
  String get dataRequestNeedPhrase =>
      'Create a Recovery Kit first. The copy is encrypted with your recovery key.';

  @override
  String get dataRequestPhraseLabel => 'Recovery Kit phrase';

  @override
  String get dataRequestPhraseHint => 'Enter your 24 words';

  @override
  String get dataRequestAction => 'Request my data';

  @override
  String get dataRequestDoneTitle => 'Your copy is ready';

  @override
  String dataRequestSummaryDevices(int count) {
    return 'Devices: $count';
  }

  @override
  String dataRequestSummaryBackups(int count) {
    return 'Backup files: $count';
  }

  @override
  String dataRequestSummaryReports(int count) {
    return 'Reports you sent: $count';
  }

  @override
  String get dataRequestFileNotice =>
      'Saved as an encrypted file in this app. Only your recovery key opens it.';

  @override
  String get dataRequestError => 'Could not build your copy. Try again.';

  @override
  String get dataRequestOffline => 'You are offline. Connect and try again.';

  @override
  String get dataRequestPermissionDenied =>
      'Storage permission is needed to save the copy.';

  @override
  String get dataRequestLoading => 'Loading data request';

  @override
  String get dataRequestEmpty => 'No server data is ready yet.';

  @override
  String get deleteTitle => 'Delete account';

  @override
  String get deleteBody =>
      'Review what disappears before you delete this account.';

  @override
  String get deleteDisappearsServer => 'Account data on our servers';

  @override
  String get deleteDisappearsBackups => 'Encrypted backup files on our servers';

  @override
  String get deleteDisappearsVault => 'Vault keys and Vault items';

  @override
  String get deleteExportFirst => 'Get a copy first';

  @override
  String get deleteConfirmTitle => 'Delete this account?';

  @override
  String get deleteConfirmBody =>
      'We keep a 7-day undo window. After 7 days, deletion is final.';

  @override
  String get deleteConfirmAction => 'Delete account';

  @override
  String get deleteScheduled =>
      'Deletion is scheduled. You have 7 days to undo.';

  @override
  String get deleteUndoAction => 'Undo deletion';

  @override
  String get deleteUndone => 'Deletion cancelled. Your account stays.';

  @override
  String get deleteError => 'Could not change deletion. Try again.';

  @override
  String get deleteOffline => 'You are offline. Connect and try again.';

  @override
  String get deletePermissionDenied => 'This device cannot delete the account.';

  @override
  String get deleteLoading => 'Loading deletion state';

  @override
  String get deleteEmpty => 'No deletion is scheduled.';

  @override
  String get deletePending =>
      'Deletion pending. Undo before the 7-day window ends.';

  @override
  String get profileRequestData => 'Request my data';

  @override
  String get profileDeleteAccount => 'Delete account';

  @override
  String get securityInactiveEntry => 'Inactive account';

  @override
  String get ste04Label => 'Undo send';

  @override
  String get stg07Label => 'Waiting-to-send queue';

  @override
  String get stg07Action => 'View';

  @override
  String get reactionPickerTitle => 'Pick a reaction';

  @override
  String get reactionClose => 'Close';

  @override
  String get reactionQuickFavourites => 'Quick reactions';

  @override
  String get reactionRecents => 'Recent';

  @override
  String get reactionSearchHint => 'Search by meaning';

  @override
  String get reactionSearchEmpty => 'No reactions match that meaning.';

  @override
  String get reactionError => 'Could not load reactions. Try again.';

  @override
  String get reactionRetry => 'Retry';

  @override
  String get queueTitle => 'Waiting-to-send queue';

  @override
  String get queueError => 'Could not load the queue. Try again.';

  @override
  String get queueRetry => 'Retry';

  @override
  String get queuePermissionDenied => 'Sign in again to send waiting messages.';

  @override
  String get queueOffline =>
      'You are offline. Messages wait in the queue and retry automatically.';

  @override
  String get queueEmptyTitle => 'Nothing is waiting';

  @override
  String get queueEmptyBody =>
      'Messages you send offline appear here until they are delivered.';

  @override
  String queueWaitingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages waiting',
      one: '1 message waiting',
    );
    return '$_temp0';
  }

  @override
  String queueStatusRetrying(int seconds) {
    return 'Retrying in ${seconds}s';
  }

  @override
  String get queueStatusWaiting => 'Waiting to send';

  @override
  String get queueStatusNotSent => 'Not sent';

  @override
  String get queueWaitingForWifi => 'Waiting for Wi-Fi';

  @override
  String get queueWifiOnlyHint => 'Large items wait for Wi-Fi.';

  @override
  String get queueSendLaterWifi => 'Send later on Wi-Fi';

  @override
  String get queueMoveUp => 'Move up';

  @override
  String get queueMoveDown => 'Move down';

  @override
  String get queueSendNow => 'Send now';

  @override
  String get queueCancel => 'Cancel';

  @override
  String get queueKindEdit => 'Edit';

  @override
  String get queueKindDelete => 'Delete';

  @override
  String get queueKindReaction => 'Reaction';

  @override
  String get chatPermissionDenied =>
      'This device cannot send messages. Sign in again.';

  @override
  String get chatError => 'Could not load messages. Try again.';

  @override
  String get chatRetry => 'Retry';

  @override
  String get chatSettingsAction => 'Chat settings';

  @override
  String get chatSettingsTitle => 'Chat settings';

  @override
  String get chatMenuClose => 'Close';

  @override
  String get chatMenuTitle => 'Message actions';

  @override
  String get chatMenuReply => 'Reply';

  @override
  String get chatMenuEdit => 'Edit';

  @override
  String get chatMenuReact => 'React';

  @override
  String get chatMenuDelete => 'Delete for everyone';

  @override
  String get chatMentionLabel => 'Mention suggestions';

  @override
  String get chatOffline =>
      'You are offline. Messages will retry automatically.';

  @override
  String get chatEmptyTitle => 'Say salam';

  @override
  String get chatEmptyBody => 'Send the first message in this chat.';

  @override
  String get chatInputHint => 'Type a message';

  @override
  String get chatSendLabel => 'Send';

  @override
  String get chatUndoLabel => 'Undo send';

  @override
  String get chatEditLabel => 'Editing message';

  @override
  String get chatReplyLabel => 'Replying to';

  @override
  String get chatCancelLabel => 'Cancel';

  @override
  String get chatMessageEdited => 'edited';

  @override
  String get chatMessageDeleted => 'This message was deleted';

  @override
  String get chatHideTombstone => 'Hide';

  @override
  String get chatStatusUndo => 'Undo available';

  @override
  String get chatStatusPending => 'Waiting to send';

  @override
  String get chatStatusSent => 'Sent';

  @override
  String get chatStatusDelivered => 'Delivered';

  @override
  String get chatStatusRead => 'Read';

  @override
  String get chatStatusFailed => 'Not sent';

  @override
  String get chatStatusCancelled => 'Not sent';

  @override
  String get chatsTitle => 'Chats';

  @override
  String get chatsError => 'Could not load chats. Try again.';

  @override
  String get chatsRetry => 'Retry';

  @override
  String get chatsOffline =>
      'You are offline. Chats show what is saved on this device.';

  @override
  String get chatsPermissionDenied => 'Sign in again to see your chats.';

  @override
  String get chatsEmptyTitle => 'No chats yet';

  @override
  String get chatsEmptyBody => 'Start a chat from a contact to see it here.';

  @override
  String get chatsAll => 'All';

  @override
  String get chatsUnreadOnly => 'Unread only';

  @override
  String get chatsUnreadEmptyTitle => 'No unread chats';

  @override
  String get chatsUnreadEmptyBody => 'You are all caught up.';

  @override
  String get chatsArchivedTitle => 'Archived chats';

  @override
  String get chatsArchivedEmptyTitle => 'No archived chats';

  @override
  String get chatsArchivedEmptyBody => 'Chats you archive appear here.';

  @override
  String get chatsFoldersTitle => 'Folders';

  @override
  String get chatsFoldersAction => 'Folders';

  @override
  String get chatsArchivedAction => 'Archived chats';

  @override
  String get chatListOptions => 'Chat list options';

  @override
  String get densityLabel => 'Chat list density';

  @override
  String get densityCompact => 'Compact';

  @override
  String get densityComfortable => 'Comfortable';

  @override
  String get densityCards => 'Cards';

  @override
  String get densityLivePreview => 'Live preview';

  @override
  String get ste30Label => 'Chat list density';

  @override
  String get ste12Label => 'Archived chats';

  @override
  String get ste13Label => 'Chat folders';

  @override
  String get stf03Label => 'Mute';

  @override
  String get archiveStay => 'Stay archived';

  @override
  String get archiveUnarchiveOnMessage => 'Unarchive on new message';

  @override
  String get chatMuteOff => 'Off';

  @override
  String get chatMuteOneHour => '1 hour';

  @override
  String get chatMuteEightHours => '8 hours';

  @override
  String get chatMuteOneWeek => '1 week';

  @override
  String get chatMuteAlways => 'Always';

  @override
  String get chatMuteUntilRead => 'Until I read';

  @override
  String get chatMuteTitle => 'Mute notifications';

  @override
  String get chatPin => 'Pin';

  @override
  String get chatUnpin => 'Unpin';

  @override
  String get chatArchive => 'Archive';

  @override
  String get chatUnarchive => 'Unarchive';

  @override
  String get chatMarkUnread => 'Mark as unread';

  @override
  String get chatMarkRead => 'Mark as read';

  @override
  String get chatMoveToFolder => 'Move to folder';

  @override
  String get chatLabelColor => 'Label colour';

  @override
  String get chatActionsTitle => 'Chat actions';

  @override
  String get chatPinnedLabel => 'Pinned';

  @override
  String get pinLimitReached => 'You can pin up to 5 chats.';

  @override
  String get folderNameLabel => 'Folder name';

  @override
  String get folderNameHint => 'Folder name';

  @override
  String get folderIconLabel => 'Icon';

  @override
  String get folderColorLabel => 'Colour';

  @override
  String get folderRuleLabel => 'Rule';

  @override
  String get folderRuleManual => 'Manual';

  @override
  String get folderRuleUnread => 'Unread';

  @override
  String get folderRuleMuted => 'Muted';

  @override
  String get folderRulePinned => 'Pinned';

  @override
  String get folderCreate => 'New folder';

  @override
  String get folderEdit => 'Edit folder';

  @override
  String get folderSave => 'Save';

  @override
  String get folderCancel => 'Cancel';

  @override
  String get folderDelete => 'Delete';

  @override
  String get folderDeleteTitle => 'Delete folder?';

  @override
  String get folderDeleteBody => 'Chats in this folder stay in your chat list.';

  @override
  String get foldersEmptyTitle => 'No folders yet';

  @override
  String get foldersEmptyBody =>
      'Create a folder to group chats by topic or rule.';

  @override
  String get foldersError => 'Could not load folders. Try again.';

  @override
  String foldersUnreadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread',
      one: '1 unread',
    );
    return '$_temp0';
  }

  @override
  String get folderMoveUp => 'Move up';

  @override
  String get folderMoveDown => 'Move down';

  @override
  String get swipeSettingsTitle => 'Swipe actions';

  @override
  String get swipeRightLabel => 'Swipe right';

  @override
  String get swipeLeftLabel => 'Swipe left';

  @override
  String get swipeArchive => 'Archive';

  @override
  String get swipePin => 'Pin';

  @override
  String get swipeMute => 'Mute';

  @override
  String get swipeMarkUnread => 'Mark as unread';

  @override
  String get swipeNone => 'None';

  @override
  String get swipePreviewTitle => 'Swipe actions';

  @override
  String swipePreviewBody(String right, String left) {
    return 'Swipe right to $right. Swipe left to $left. You can change this later.';
  }

  @override
  String get swipePreviewOk => 'Got it';

  @override
  String get labelColorNone => 'No colour';

  @override
  String get labelColorAccent => 'Accent';

  @override
  String get labelColorInfo => 'Sky';

  @override
  String get labelColorSuccess => 'Green';

  @override
  String get labelColorWarning => 'Amber';

  @override
  String get labelColorDanger => 'Red';

  @override
  String get labelColorVault => 'Vault';

  @override
  String get stb06Label => 'Read receipts';

  @override
  String get stb07Label => 'Typing indicator';

  @override
  String get stb08Label => 'Link previews';

  @override
  String get stb25Label => 'Activity indicators';

  @override
  String get stb25Typing => 'Typing';

  @override
  String get stb25Recording => 'Recording a voice note';

  @override
  String get stb25Media => 'Choosing media';

  @override
  String get ste42Label => 'Show their local time';

  @override
  String get ste06Label => 'Rich text';

  @override
  String get chatContactCard => 'Contact card';

  @override
  String get chatDraftBadge => 'Draft';

  @override
  String chatDraftPreview(String text) {
    return 'Draft: $text';
  }

  @override
  String get chatDraftDiscard => 'Discard draft';

  @override
  String get chatDeliveryTimelineTitle => 'Delivery details';

  @override
  String get chatReceiptSent => 'Sent';

  @override
  String get chatReceiptDelivered => 'Delivered';

  @override
  String get chatReceiptRead => 'Read';

  @override
  String get chatReceiptNotShown => 'Hidden by your receipt settings';

  @override
  String get chatSendDeliveredLabel => 'Delivered receipts';

  @override
  String get chatSendReadLabel => 'Read receipts';

  @override
  String get chatReceiptsResetDefault => 'Use contact default';

  @override
  String get chatReceiptsSaveContact => 'Save as contact default';

  @override
  String get chatTheirTimeLabel => 'Their local time';

  @override
  String get chatTheirTimeQuiet => 'Quiet hours now';

  @override
  String get chatShareLocalTime => 'Share my local time';

  @override
  String get chatForwardBlockLabel => 'Block forwarding';

  @override
  String chatTypingOne(String name) {
    return '$name is typing';
  }

  @override
  String chatTypingTwo(String first, String second) {
    return '$first and $second are typing';
  }

  @override
  String chatTypingMany(String first, String second, int count) {
    return '$first, $second and $count more are typing';
  }

  @override
  String chatRecordingOne(String name) {
    return '$name is recording a voice note';
  }

  @override
  String chatRecordingTwo(String first, String second) {
    return '$first and $second are recording a voice note';
  }

  @override
  String chatRecordingMany(String first, String second, int count) {
    return '$first, $second and $count more are recording a voice note';
  }

  @override
  String chatChoosingOne(String name) {
    return '$name is choosing a photo or video';
  }

  @override
  String chatChoosingTwo(String first, String second) {
    return '$first and $second are choosing a photo or video';
  }

  @override
  String chatChoosingMany(String first, String second, int count) {
    return '$first, $second and $count more are choosing a photo or video';
  }

  @override
  String get chatLinkPreviewUnsafe =>
      'This link looks unsafe. Tap to show the address.';

  @override
  String get chatLinkPreviewLoading => 'Loading link preview';

  @override
  String get chatLinkPreviewShow => 'Show link';

  @override
  String get chatMenuForward => 'Forward';

  @override
  String get chatMenuQuote => 'Quote part';

  @override
  String get chatMenuCopy => 'Copy text';

  @override
  String get chatMenuShareContact => 'Share a contact';

  @override
  String get chatMenuSilent => 'Send silently';

  @override
  String get chatCopied => 'Copied';

  @override
  String get chatSearchAction => 'Search in chat';

  @override
  String get chatSearchTitle => 'Search in chat';

  @override
  String get chatForwardedLabel => 'Forwarded';

  @override
  String get chatQuoteLabel => 'Quoted';

  @override
  String get chatQuoteSelectionTitle => 'Select text to quote';

  @override
  String get chatQuoteSelectionHint =>
      'Long-press and drag the handles to choose the part.';

  @override
  String get chatQuoteAction => 'Quote';

  @override
  String get chatQuoteCancel => 'Cancel';

  @override
  String get chatQuoteLinkLabel => 'Original message';

  @override
  String get richTextLabel => 'Rich text';

  @override
  String get richBold => 'Bold';

  @override
  String get richItalic => 'Italic';

  @override
  String get richMonospace => 'Monospace';

  @override
  String get richStrikethrough => 'Strikethrough';

  @override
  String get richQuote => 'Quote block';

  @override
  String get richSpoiler => 'Spoiler';

  @override
  String get richSpoilerReveal => 'Tap to show spoiler';

  @override
  String get richSpoilerHide => 'Tap to hide spoiler';

  @override
  String get silentSendTitle => 'Silent send';

  @override
  String get silentSendLabel => 'Send without a notification';

  @override
  String get silentSendRemember => 'Remember for this chat';

  @override
  String get silentSendBadge => 'Silent';

  @override
  String get forwardPickerTitle => 'Forward to';

  @override
  String get forwardPickerSearch => 'Search chats';

  @override
  String get forwardPreviewTitle => 'What they will see';

  @override
  String get forwardNoTargets => 'Choose at least one chat.';

  @override
  String forwardBlockedTarget(String names) {
    return 'Some chats block forwarding: $names';
  }

  @override
  String forwardTooMany(int count) {
    return 'You can forward to up to $count chats.';
  }

  @override
  String get forwardSend => 'Forward';

  @override
  String get forwardEmptyTitle => 'No chats yet';

  @override
  String get forwardEmptyBody => 'Start a chat to forward messages.';

  @override
  String get forwardError => 'Could not load chats.';

  @override
  String get forwardBlockedChat => 'Forwarding blocked';

  @override
  String forwardRecipientCount(int count) {
    return '$count selected';
  }

  @override
  String get forwardPreviewLabel => 'Forwarded message';

  @override
  String get contactShareTitle => 'Share a contact';

  @override
  String get contactShareEmpty => 'No saved contacts yet.';

  @override
  String get contactShareFields => 'Fields to show';

  @override
  String get contactShareName => 'Display name';

  @override
  String get contactShareUsername => 'Username';

  @override
  String get contactShareBio => 'Bio';

  @override
  String get contactShareSend => 'Send card';

  @override
  String get contactCardScan => 'Scan to open profile';

  @override
  String get searchGlobalTitle => 'Search messages';

  @override
  String get searchHint => 'Search messages';

  @override
  String get searchRecentTitle => 'Recent searches';

  @override
  String get searchRecentClear => 'Clear';

  @override
  String get searchEmptyTitle => 'No messages found';

  @override
  String get searchEmptyBody => 'Try a shorter word or another spelling.';

  @override
  String get searchStartTitle => 'Type to search';

  @override
  String get searchStartBody => 'Results show from the first letter.';

  @override
  String get searchError => 'Search failed. Try again.';

  @override
  String get searchOffline =>
      'You are offline. Local search needs the database.';

  @override
  String get searchPermissionDenied =>
      'Search is locked. Unlock the app to search.';

  @override
  String get searchRetry => 'Try again';

  @override
  String searchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '1 result',
    );
    return '$_temp0';
  }

  @override
  String get searchLoading => 'Searching';

  @override
  String get searchOpenChat => 'Open chat';

  @override
  String get chatScheduleAction => 'Schedule message';

  @override
  String get scheduleSheetTitle => 'Schedule message';

  @override
  String get schedulePresetTonight => 'Tonight, 8:00 PM';

  @override
  String get schedulePresetTomorrowMorning => 'Tomorrow morning, 8:00 AM';

  @override
  String get schedulePresetAfterFajr => 'After Fajr, 5:00 AM';

  @override
  String get schedulePresetCustom => 'Pick date and time';

  @override
  String scheduleAtLabel(String dateTime) {
    return 'Sends on $dateTime';
  }

  @override
  String get scheduleCapsuleToggle => 'Time capsule';

  @override
  String get scheduleCapsuleHint =>
      'Delivers now and opens on the date you choose.';

  @override
  String scheduleCapsuleCover(String date) {
    return 'Time capsule. Opens on $date';
  }

  @override
  String get scheduleConfirm => 'Schedule';

  @override
  String get scheduleMessageHint => 'Type a message to schedule';

  @override
  String get scheduleSending => 'Scheduling';

  @override
  String scheduleTimeZoneNote(String offset) {
    return 'Times use this phone time zone ($offset).';
  }

  @override
  String get scheduleErrorOffline =>
      'You are offline. Connect to schedule this message.';

  @override
  String get scheduleErrorPermission =>
      'You are not allowed to schedule messages.';

  @override
  String get scheduleErrorGeneric =>
      'The message could not be scheduled. Try again.';

  @override
  String get scheduleUpcomingNone => 'No scheduled messages in this chat.';

  @override
  String get scheduleCancel => 'Cancel schedule';

  @override
  String get scheduleClose => 'Close';

  @override
  String get chatMenuRemind => 'Remind me';

  @override
  String get reminderSheetTitle => 'Remind me';

  @override
  String get reminderPresetHour => 'In 1 hour';

  @override
  String get reminderPresetTonight => 'Tonight, 8:00 PM';

  @override
  String get reminderPresetTomorrow => 'Tomorrow morning, 8:00 AM';

  @override
  String get reminderPresetCustom => 'Pick date and time';

  @override
  String reminderAtLabel(String dateTime) {
    return 'Reminds you on $dateTime';
  }

  @override
  String reminderActiveNote(String dateTime) {
    return 'Reminder set for $dateTime';
  }

  @override
  String get reminderSave => 'Save reminder';

  @override
  String get reminderCancel => 'Cancel reminder';

  @override
  String get reminderSnooze => 'Snooze 10 minutes';

  @override
  String get reminderEmpty => 'No reminders on this message yet.';

  @override
  String get reminderErrorOffline =>
      'You are offline. The reminder is stored and will retry.';

  @override
  String get reminderErrorGeneric => 'The reminder could not be saved.';

  @override
  String get chatMenuInfo => 'Message info';

  @override
  String get ste15Label => 'Message info';

  @override
  String get msgInfoTitle => 'Message info';

  @override
  String get msgInfoTimelineTitle => 'Timeline';

  @override
  String msgInfoCounts(int delivered, int total, int read) {
    return 'Delivered to $delivered of $total. Read by $read.';
  }

  @override
  String msgInfoCountsOnly(int total) {
    return 'This group has $total members. Above 50 members, only counts show.';
  }

  @override
  String get msgInfoMembersTitle => 'Members';

  @override
  String msgInfoMemberDelivered(String time) {
    return 'Delivered $time';
  }

  @override
  String msgInfoMemberRead(String time) {
    return 'Read $time';
  }

  @override
  String get msgInfoMemberPending => 'Not delivered yet';

  @override
  String get msgInfoEmpty => 'No delivery details yet.';

  @override
  String get msgInfoLoading => 'Loading message info';

  @override
  String get msgInfoRetry => 'Try again';

  @override
  String get msgInfoError => 'Message info could not load.';

  @override
  String get msgInfoOffline =>
      'You are offline. Message info needs the network.';

  @override
  String get msgInfoPermission => 'Message info is not allowed right now.';

  @override
  String get msgInfoDisabled =>
      'Message info is off. Turn it on in Chat settings.';

  @override
  String get msgInfoClose => 'Close';

  @override
  String get ste14Label => 'Wallpaper and accent';

  @override
  String get appearanceTitle => 'Wallpaper and accent';

  @override
  String get appearancePerChat => 'Per-chat wallpaper and accent';

  @override
  String get appearancePerChatHint =>
      'Off uses the theme default for this chat.';

  @override
  String get appearanceWallpaperTitle => 'Wallpaper';

  @override
  String get appearanceAccentTitle => 'Accent colour';

  @override
  String get appearanceReset => 'Reset to theme default';

  @override
  String get appearanceDefault => 'Theme default';

  @override
  String get appearanceStaticNote =>
      'Wallpapers are static and tuned for Urdu text legibility.';

  @override
  String get appearanceClose => 'Close';

  @override
  String get wallpaperDuskBlur => 'Dusk blur';

  @override
  String get wallpaperHarborBlur => 'Harbor blur';

  @override
  String get wallpaperParchmentGrain => 'Parchment grain';

  @override
  String get wallpaperSabzMotif => 'Sabz motif';

  @override
  String get wallpaperAmoledDim => 'AMOLED dim';

  @override
  String get appearanceAccentDawn => 'Dawn';

  @override
  String get appearanceAccentEmber => 'Ember';

  @override
  String get appearanceAccentSaffron => 'Saffron';

  @override
  String get appearanceAccentRose => 'Rose';

  @override
  String get appearanceAccentOrchid => 'Orchid';

  @override
  String get appearanceAccentIndigo => 'Indigo';

  @override
  String get appearanceAccentOcean => 'Ocean';

  @override
  String get appearanceAccentTeal => 'Teal';

  @override
  String get appearanceAccentEmerald => 'Emerald';

  @override
  String get appearanceAccentForest => 'Forest';

  @override
  String get appearanceAccentSlate => 'Slate';

  @override
  String get appearanceAccentMono => 'Mono';

  @override
  String get sta05Label => 'Burner usernames';

  @override
  String get sta06Label => 'Personas';

  @override
  String get chatInfoTitle => 'Chat info';

  @override
  String get chatInfoError => 'Chat info could not load';

  @override
  String get chatInfoPersona => 'Speaking as';

  @override
  String chatInfoStarredCount(int count) {
    return 'Starred messages: $count';
  }

  @override
  String get chatMenuStar => 'Star';

  @override
  String get chatMenuUnstar => 'Remove star';

  @override
  String get chatMenuPin => 'Pin';

  @override
  String get chatMenuUnpin => 'Unpin';

  @override
  String get chatMenuSave => 'Save to Saved Messages';

  @override
  String get savedCaptured => 'Saved';

  @override
  String get savedCaptureFailed => 'Could not save';

  @override
  String pinnedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pinned messages',
      one: '1 pinned message',
    );
    return '$_temp0';
  }

  @override
  String get pinnedOpenList => 'Pinned messages';

  @override
  String get pinnedEmpty => 'No pinned messages';

  @override
  String get pinnedUnpin => 'Remove pin';

  @override
  String personaSpeakingAs(String name) {
    return 'Speaking as $name';
  }

  @override
  String get personaSpeakingAsSelf => 'Speaking as yourself';

  @override
  String get personaSelf => 'Me';

  @override
  String get labelsTitle => 'Labels';

  @override
  String get labelsEmpty => 'No labels yet';

  @override
  String get labelsNone => 'No labels';

  @override
  String get labelsManage => 'Manage labels';

  @override
  String get labelCreate => 'Create label';

  @override
  String get labelNameHint => 'Label name';

  @override
  String get labelNameError => 'Enter a label name';

  @override
  String get mediaKindImage => 'Photos';

  @override
  String get mediaKindVideo => 'Videos';

  @override
  String get mediaKindVoice => 'Voice';

  @override
  String get mediaKindFile => 'Files';

  @override
  String get starredTitle => 'Starred messages';

  @override
  String get starredError => 'Starred messages could not load';

  @override
  String get starredPermission => 'Permission denied';

  @override
  String get starredEmptyTitle => 'No starred messages';

  @override
  String get starredEmptyBody =>
      'Star a message from its menu to find it here.';

  @override
  String get starredSearchHint => 'Search starred messages';

  @override
  String get starredNoResults => 'No matches';

  @override
  String get starredSelectAction => 'Select messages';

  @override
  String get starredSelectAll => 'Select all';

  @override
  String get starredToggleSelect => 'Toggle selection';

  @override
  String starredUnstarSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remove $count stars',
      one: 'Remove 1 star',
    );
    return '$_temp0';
  }

  @override
  String starredBulkDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages unstared',
      one: '1 message unstared',
    );
    return '$_temp0';
  }

  @override
  String get savedTitle => 'Saved Messages';

  @override
  String get savedError => 'Saved Messages could not load';

  @override
  String get savedPermission => 'Permission denied';

  @override
  String get savedCaptureHint => 'Save a note';

  @override
  String get savedCaptureSend => 'Save note';

  @override
  String get savedVoiceStart => 'Record voice note';

  @override
  String get savedVoiceStop => 'Stop recording';

  @override
  String get savedVoiceLabel => 'Voice note';

  @override
  String get savedFileLabel => 'File';

  @override
  String get savedEmptyTitle => 'Nothing saved yet';

  @override
  String get savedEmptyBody =>
      'Write a note above or share text and files into Sargoshi.';

  @override
  String get savedNoResults => 'No saved items match';

  @override
  String get savedTagAdd => 'Add tag';

  @override
  String get savedTagHint => 'Tag name';

  @override
  String get savedDelete => 'Delete saved item';

  @override
  String get personasTitle => 'Personas and burners';

  @override
  String get personasError => 'Personas could not load';

  @override
  String get personasPermission => 'Permission denied';

  @override
  String get personasEmpty => 'No personas yet';

  @override
  String get personaCreate => 'New persona';

  @override
  String get personaEdit => 'Edit persona';

  @override
  String get personaSave => 'Save persona';

  @override
  String get personaDelete => 'Delete persona';

  @override
  String get personaDeleteTitle => 'Delete this persona?';

  @override
  String get personaDeleteBody => 'Chats using it return to your own name.';

  @override
  String get personaNameHint => 'Persona name';

  @override
  String get personaNameError => 'Enter a persona name';

  @override
  String get personaBioHint => 'Short bio';

  @override
  String get personaRingLabel => 'Colour ring';

  @override
  String get personaPhotoPick => 'Choose photo';

  @override
  String get personaPhotoRemove => 'Remove photo';

  @override
  String get burnersEmpty => 'No burner usernames';

  @override
  String burnerCountdownLabel(String countdown) {
    return 'Time left: $countdown';
  }

  @override
  String get burnerRevoked => 'Revoked';

  @override
  String get burnerExpired => 'Expired';

  @override
  String get burnerExtend => 'Extend once';

  @override
  String get burnerRevoke => 'Revoke';

  @override
  String get burnerUsernameHint => 'Burner username';

  @override
  String get burnerUsernameError =>
      'Use 3 to 30 lowercase letters, digits or _';

  @override
  String get burnerCreate => 'Create burner';

  @override
  String get burnerAutoExtendNote =>
      'A burner extends itself once in its last hour. When it expires, its chats are archived.';

  @override
  String burnerTtlMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String burnerTtlHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String burnerTtlDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String burnerCountdown(int days, int hours, int minutes) {
    return '${days}d ${hours}h ${minutes}m';
  }

  @override
  String get mediaTitle => 'Media gallery';

  @override
  String get mediaError => 'Media could not load';

  @override
  String get mediaEmptyTitle => 'No media yet';

  @override
  String get mediaEmptyBody =>
      'Photos, voice notes and files shared in this chat appear here.';

  @override
  String get mediaNoResults => 'No media of this kind';

  @override
  String mediaGalleryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count media items',
      one: '1 media item',
    );
    return '$_temp0';
  }

  @override
  String get homePersonasEntry => 'Personas and burners';

  @override
  String get burnerAutoExtend => 'Extend once';

  @override
  String burnerCountdownDays(int days, int hours) {
    return '${days}d ${hours}h left';
  }

  @override
  String burnerCountdownHours(int hours, int minutes) {
    return '${hours}h ${minutes}m left';
  }

  @override
  String burnerCountdownMinutes(int minutes) {
    return '${minutes}m left';
  }

  @override
  String get burnerCreateAction => 'Create burner username';

  @override
  String get burnerCreateError =>
      'Could not create the burner username. Try again.';

  @override
  String get burnerCreateTitle => 'New burner username';

  @override
  String burnerDays(int days) {
    return '$days days';
  }

  @override
  String get burnerDurationLabel => 'Ends after';

  @override
  String get burnerExtendedOnce => 'Extended once';

  @override
  String get burnerUsernameTaken => 'That username is taken. Try another.';

  @override
  String get burnersEmptyBody =>
      'Create a temporary username that ends on a date you choose.';

  @override
  String get burnersEmptyTitle => 'No burner usernames';

  @override
  String get burnersSection => 'Burner usernames';

  @override
  String chatInfoBurner(String username) {
    return 'Started with burner @$username';
  }

  @override
  String get chatInfoLabelsSection => 'Colour labels';

  @override
  String get chatInfoMessages => 'Messages';

  @override
  String get chatInfoNoLabels =>
      'No labels yet. Create labels to group chats in smart folders.';

  @override
  String get chatInfoNotFound => 'Chat not found';

  @override
  String get chatInfoNotFoundBody => 'This chat is not on this device.';

  @override
  String get chatInfoPersonaSection => 'Speaking as';

  @override
  String get chatInfoPinned => 'Pinned';

  @override
  String get chatInfoStarred => 'Starred';

  @override
  String get chatMediaEmptyBody =>
      'Link images and media from this chat appear here.';

  @override
  String get chatMediaEmptyTitle => 'No media yet';

  @override
  String get chatMediaTitle => 'Media gallery';

  @override
  String get linkPreviewShow => 'Show';

  @override
  String get orgError => 'Could not load this screen. Try again.';

  @override
  String get orgOffline =>
      'You are offline. Saved items show from this device.';

  @override
  String personaAssignedCount(int count) {
    return 'Assigned to $count chats';
  }

  @override
  String get personaCreateTitle => 'New persona';

  @override
  String get personaEditTitle => 'Edit persona';

  @override
  String get personaNone => 'No persona';

  @override
  String get personasEmptyBody =>
      'Create a persona to speak with a different name and bio in one chat.';

  @override
  String get personasEmptyTitle => 'No personas yet';

  @override
  String get personasSection => 'Personas';

  @override
  String get pinnedListTitle => 'Pinned messages';

  @override
  String get savedAdd => 'Save note';

  @override
  String get savedInputHint => 'Write a note to yourself';

  @override
  String get savedNoteRequired => 'Write something before saving.';

  @override
  String get savedTagsHint => 'Tags, separated by commas';

  @override
  String get starredBulkUnstar => 'Unstar';

  @override
  String starredCount(int count) {
    return '$count starred';
  }

  @override
  String starredFromChat(String chat) {
    return 'From $chat';
  }

  @override
  String get starredFromYou => 'You';

  @override
  String get starredSelect => 'Select message';

  @override
  String starredSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get starredUnstar => 'Unstar message';

  @override
  String get rulesTitle => 'Message rules';

  @override
  String get rulesChatSection => 'Chat rules';

  @override
  String get rulesMessageSection => 'Message rules';

  @override
  String get rulesTemplatesSection => 'Rule templates';

  @override
  String get rulesDefaultTemplate => 'Default rule template for new chats';

  @override
  String get rulesDefaultTemplateNone => 'None';

  @override
  String rulesPinChipCount(int count) {
    return '$count rules';
  }

  @override
  String get rulesMutualAgreement => 'Require both sides to agree';

  @override
  String get rulesMutualAgreementHint =>
      'New restrictions wait for the other side to agree.';

  @override
  String get rulesMutualAgreementNeeded =>
      'Both sides must agree before tightening this rule.';

  @override
  String get rulesAgreedByOther => 'Other side agreed';

  @override
  String get rulesHonestyTitle => 'What this does and does not stop';

  @override
  String get rulesHonestyButton => 'What this does and does not stop';

  @override
  String get rulesHonestyStops => 'Stops';

  @override
  String get rulesHonestyDoesNotStop => 'Does not stop';

  @override
  String get rulesHonestyExample => 'Example';

  @override
  String get rulesPresets => 'Presets';

  @override
  String get rulesAllowForward => 'Allow forwarding';

  @override
  String get rulesAllowCopy => 'Allow copying';

  @override
  String get rulesHideFromSearch => 'Hide from search';

  @override
  String get rulesHideFromAi => 'Hide from AI';

  @override
  String get rulesExpireAfter => 'Expire after';

  @override
  String get rulesExpireOff => 'Off';

  @override
  String get ruleExpiry30s => '30 seconds';

  @override
  String get ruleExpiry5m => '5 minutes';

  @override
  String get ruleExpiry1h => '1 hour';

  @override
  String get ruleExpiry1d => '1 day';

  @override
  String get ruleExpiry1w => '1 week';

  @override
  String get ruleExpiry4w => '4 weeks';

  @override
  String get rulesDeleteAfterRead => 'Delete after read';

  @override
  String get rulesRequireUnlock => 'Require unlock to open';

  @override
  String get rulesBlockExport => 'Block export';

  @override
  String get rulesBlockAutoDownload => 'Block auto-download';

  @override
  String get rulesBlockAi => 'Block AI processing';

  @override
  String get rulesBlockForwarding => 'Block forwarding';

  @override
  String get ruleStopForward =>
      'Stops forwarding in Sargoshi. Does not stop screenshots or a camera.';

  @override
  String get ruleStopCopy =>
      'Stops copying text in Sargoshi. Does not stop screenshots or a camera.';

  @override
  String get ruleStopSearch =>
      'Hides it from search in Sargoshi. Does not stop a screenshot.';

  @override
  String get ruleStopAi =>
      'Hides it from AI in Sargoshi. Does not stop a screenshot.';

  @override
  String get ruleStopExpiry =>
      'Hides it on this device after the time. Does not stop a screenshot before then.';

  @override
  String get ruleStopDeleteAfterRead =>
      'Hides it after it is read. Does not stop a screenshot before reading.';

  @override
  String get ruleStopUnlock =>
      'Asks for unlock to open. Does not stop a screenshot after unlock.';

  @override
  String get ruleStopExport =>
      'Stops chat export. Does not stop screenshots or a camera.';

  @override
  String get ruleStopAutoDownload =>
      'Stops auto-download. Does not stop a manual save or screenshot.';

  @override
  String get ruleStopAiChat =>
      'Stops AI processing for this chat. Does not stop a screenshot.';

  @override
  String get ruleStopForwardChat =>
      'Stops forwarding from this chat. Does not stop a screenshot or camera.';

  @override
  String get rulesTemplatesEdit => 'Edit template';

  @override
  String get rulesTemplatesName => 'Template name';

  @override
  String get rulesTemplatesSave => 'Save template';

  @override
  String get rulesTemplatesShare => 'Share template file';

  @override
  String get rulesTemplatesImport => 'Import template file';

  @override
  String get rulesTemplatesImportHint => 'Paste a template file';

  @override
  String get rulesTemplatesInvalid => 'This is not a valid template file.';

  @override
  String get rulesTemplatesAssignSpace => 'Assign to Space';

  @override
  String get rulesTemplatesSpaceNone => 'No Space';

  @override
  String get rulesTemplatesApply => 'Apply template';

  @override
  String get rulesTemplatesApplied => 'Template applied';

  @override
  String get rulesTemplatesDelete => 'Delete template';

  @override
  String get rulesTemplateSaved => 'Template saved';

  @override
  String get rulesUnlock => 'Unlock';

  @override
  String get rulesUnlockTitle => 'Message locked';

  @override
  String get rulesUnlockBody => 'Tap Unlock to open this message.';

  @override
  String get rulesLockedMessage => 'Locked message';

  @override
  String get rulesBadge => 'Rule';

  @override
  String get rulesBadgeNew => 'New rule';

  @override
  String rulesBadgeCount(int count) {
    return '$count rules';
  }

  @override
  String get rulesEmptyTitle => 'No rules on this chat';

  @override
  String get rulesEmptyBody => 'Choose a template or turn on a rule.';

  @override
  String get rulesError => 'Could not load rules. Try again.';

  @override
  String get rulesOffline => 'You are offline. Rules stay on this device.';

  @override
  String get rulesPermissionDenied => 'Sign in again to change rules.';

  @override
  String get chatMenuRules => 'Rules';

  @override
  String get ruleHonestyForwardStops =>
      'Stops the Forward action for this message inside Sargoshi.';

  @override
  String get ruleHonestyForwardDoesNotStop =>
      'Screenshots, screen recording, a camera or a second phone.';

  @override
  String get ruleHonestyForwardExample =>
      'A secret note cannot be forwarded to another chat.';

  @override
  String get ruleHonestyCopyStops =>
      'Stops copying the message text inside Sargoshi.';

  @override
  String get ruleHonestyCopyDoesNotStop =>
      'Screenshots, screen recording or typing it by hand.';

  @override
  String get ruleHonestyCopyExample =>
      'The Copy action is hidden for this message.';

  @override
  String get ruleHonestySearchAiStops =>
      'Stops the message appearing in search and AI tools inside Sargoshi. AI tools arrive in a later version, so the AI part waits as a gate.';

  @override
  String get ruleHonestySearchAiDoesNotStop =>
      'What the other person already read or saved.';

  @override
  String get ruleHonestySearchAiExample =>
      'Searching this chat will not find the hidden message.';

  @override
  String get ruleHonestyExpiryStops =>
      'Hides the message after the chosen time on this device.';

  @override
  String get ruleHonestyExpiryDoesNotStop =>
      'A screenshot taken before the time ends.';

  @override
  String get ruleHonestyExpiryExample =>
      'A 30-second message disappears after 30 seconds.';

  @override
  String get ruleHonestyUnlockStops =>
      'Locks the message until you unlock it in Sargoshi.';

  @override
  String get ruleHonestyUnlockDoesNotStop =>
      'Someone who knows your unlock PIN or has your open phone.';

  @override
  String get ruleHonestyUnlockExample =>
      'Tap the locked message and unlock to read it.';

  @override
  String get ruleHonestyScreenshotStops =>
      'Where the phone blocks screenshots, Sargoshi can ask; it cannot promise a block on all devices.';

  @override
  String get ruleHonestyScreenshotDoesNotStop =>
      'Every screenshot or screen recording on every phone.';

  @override
  String get ruleHonestyScreenshotExample =>
      'A rule says \"Stops forward\". It never promises to stop screenshots.';

  @override
  String get ruleHonestyCameraStops =>
      'Nothing in Sargoshi stops another camera pointed at your screen.';

  @override
  String get ruleHonestyCameraDoesNotStop =>
      'A second phone, a camera or a screen recorder outside the app.';

  @override
  String get ruleHonestyCameraExample =>
      'The honesty sheet always shows this limit.';

  @override
  String get ruleTemplateWhisper => 'Whisper';

  @override
  String get ruleTemplateConfidential => 'Confidential';

  @override
  String get ruleTemplateEphemeral => 'Ephemeral';

  @override
  String get ruleTemplateCustom => 'Custom';

  @override
  String get ruleBadgeSeen => 'Seen';

  @override
  String get whisperSendArmed => 'Release to send as Whisper';

  @override
  String get whisperSendHint => 'Hold send and slide up for Whisper';

  @override
  String get whisperPreviewLabel => 'Whisper preview';

  @override
  String get whisperDefaultAction => 'Make Whisper my default for this chat';

  @override
  String get whisperDefaultSetAction => 'Set default';

  @override
  String get whisperDefaultOn => 'Whisper is the default for this chat';

  @override
  String get whisperDefaultOff => 'Whisper default removed';

  @override
  String get whisperBadge => 'Whisper';

  @override
  String get forwardedLabel => 'Forwarded';

  @override
  String get forwardedManyTimes => 'Forwarded many times';

  @override
  String get forwardAsNew => 'Forward as new (hide origin)';

  @override
  String get forwardManyPauseBody =>
      'This message was forwarded many times. Take a moment before sending.';

  @override
  String get forwardManyPauseWait => 'Please wait a moment.';

  @override
  String get peekTitle => 'Peek';

  @override
  String get peekNoReceipt =>
      'Peek does not send a read receipt. The message stays unread until you open the chat.';

  @override
  String get peekEmpty => 'No messages to peek at yet.';

  @override
  String get peekOpen => 'Open chat';

  @override
  String get peekLabel => 'Peek at chat';

  @override
  String get peekDisabled => 'Peek is off in settings.';

  @override
  String get quickToolsSection => 'Quick tools';

  @override
  String get stb24Label => 'Peek without read receipt';

  @override
  String get ste41Label => 'Forwarded many times pause';

  @override
  String get voiceHoldToRecord => 'Hold the mic to reply with a voice note';

  @override
  String get voiceRecording => 'Recording… release to send';

  @override
  String get voiceNoteLabel => 'Voice note';

  @override
  String get voicePlay => 'Play voice note';

  @override
  String get voiceFailed => 'Could not record a voice note.';

  @override
  String get voiceTooLarge => 'This voice note is too long.';

  @override
  String get ruleHonestyExportStops =>
      'Stops chat export tools inside Sargoshi. This version has no chat export tool yet, so the rule waits as a gate.';

  @override
  String get ruleHonestyExportDoesNotStop =>
      'Server account export, screenshots, screen recording or copying by hand.';

  @override
  String get ruleHonestyExportExample =>
      'The chat rule says block export before an export tool exists.';

  @override
  String get ruleHonestyAutoDownloadStops =>
      'Stops automatic media downloads inside Sargoshi. This version has no media auto-download engine yet, so the rule waits as a gate.';

  @override
  String get ruleHonestyAutoDownloadDoesNotStop =>
      'Saving a file by hand, screenshots or another app.';

  @override
  String get ruleHonestyAutoDownloadExample =>
      'Photos never download by themselves in this chat.';

  @override
  String get advancedSearchTitle => 'Advanced search';

  @override
  String get advancedSearchOpen => 'Advanced search filters';

  @override
  String get advancedSearchClose => 'Close';

  @override
  String get advancedSearchPhraseLabel => 'Natural phrase';

  @override
  String get advancedSearchPhraseHint => 'photos from Ayesha last Eid';

  @override
  String get advancedSearchPhraseApply => 'Apply phrase';

  @override
  String get advancedSearchPersonLabel => 'From person';

  @override
  String get advancedSearchPersonHint => 'Name or @username';

  @override
  String get advancedSearchChatLabel => 'Chat';

  @override
  String get advancedSearchChatAll => 'All chats';

  @override
  String get advancedSearchDatesLabel => 'Date range';

  @override
  String get advancedSearchAnyDate => 'Any date';

  @override
  String advancedSearchFromDate(String date) {
    return 'From $date';
  }

  @override
  String advancedSearchToDate(String date) {
    return 'To $date';
  }

  @override
  String get advancedSearchPickFrom => 'Choose start date';

  @override
  String get advancedSearchPickTo => 'Choose end date';

  @override
  String get advancedSearchJumpLabel => 'Jump to date';

  @override
  String get advancedSearchJumpAction => 'Pick a day';

  @override
  String get advancedSearchTypeLabel => 'Message type';

  @override
  String get advancedSearchTypeAny => 'Any';

  @override
  String get advancedSearchTypeText => 'Text';

  @override
  String get advancedSearchTypeVoice => 'Voice';

  @override
  String get advancedSearchTypePhoto => 'Photo';

  @override
  String get advancedSearchTypeFile => 'File';

  @override
  String get advancedSearchHasLink => 'Has link';

  @override
  String get advancedSearchHasFile => 'Has file';

  @override
  String get advancedSearchApply => 'Apply filters';

  @override
  String get advancedSearchReset => 'Reset';

  @override
  String get advancedSearchSaveNameHint => 'Name this search';

  @override
  String get advancedSearchSave => 'Save search';

  @override
  String get advancedSearchSavedTitle => 'Saved searches';

  @override
  String get advancedSearchSavedEmpty => 'No saved searches yet.';

  @override
  String get advancedSearchPinToday => 'Pin to Today';

  @override
  String get advancedSearchUnpinToday => 'Unpin from Today';

  @override
  String get advancedSearchPinnedBadge => 'Pinned to Today';

  @override
  String get advancedSearchDelete => 'Delete saved search';

  @override
  String get advancedSearchResultsEmptyTitle => 'No messages match';

  @override
  String get advancedSearchResultsEmptyBody =>
      'Change the filters or the phrase and try again.';

  @override
  String get advancedSearchFilterOnlyHint =>
      'Pick filters to search without typing.';

  @override
  String get advancedSearchTagPhoto => 'photos';

  @override
  String get advancedSearchTagVoice => 'voice notes';

  @override
  String get advancedSearchTagFile => 'files';

  @override
  String get advancedSearchTagLink => 'links';

  @override
  String get advancedSearchTagPerson => 'person';

  @override
  String get advancedSearchTagToday => 'today';

  @override
  String get advancedSearchTagYesterday => 'yesterday';

  @override
  String get advancedSearchTagLastWeek => 'last week';

  @override
  String get advancedSearchTagLastMonth => 'last month';

  @override
  String get advancedSearchTagLastEid => 'last Eid';

  @override
  String get stickerSection => 'Stickers';

  @override
  String get stickerEmpty =>
      'No sticker packs yet. Stickers arrive in a later update.';

  @override
  String get stickerSearchHint => 'Search emojis and stickers by meaning';

  @override
  String get skinToneLabel => 'Skin tone';

  @override
  String get skinToneDefault => 'Default';

  @override
  String get skinToneLight => 'Light';

  @override
  String get skinToneMediumLight => 'Medium light';

  @override
  String get skinToneMedium => 'Medium';

  @override
  String get skinToneMediumDark => 'Medium dark';

  @override
  String get skinToneDark => 'Dark';

  @override
  String get stl07Label => 'Pakistani formats';

  @override
  String get stl07Body => 'CNIC mask, phone format and rupee words in Urdu.';

  @override
  String get ste16Label => 'Edit history';

  @override
  String get ste16Body =>
      'Shows earlier versions of an edited message to everyone in this chat.';

  @override
  String get ste17Label => 'Keep this message';

  @override
  String get ste17Body =>
      'In a disappearing chat, a person can ask the sender to keep a message. The sender approves.';

  @override
  String get ste18Label => 'Threads';

  @override
  String get ste18Body =>
      'Reply in a side thread without flooding the timeline.';

  @override
  String get chatMenuThread => 'Reply in thread';

  @override
  String get chatMenuEditHistory => 'Edit history';

  @override
  String get chatMenuKeep => 'Keep this message';

  @override
  String get chatMenuLink => 'Link to message';

  @override
  String get threadTitle => 'Thread';

  @override
  String get threadRootLabel => 'Original message';

  @override
  String get threadReplyHint => 'Reply in thread';

  @override
  String get threadSend => 'Send reply';

  @override
  String get threadEmpty => 'No replies yet. Start the thread.';

  @override
  String get threadError => 'This thread could not load.';

  @override
  String get threadOffline =>
      'You are offline. The thread will load when the connection returns.';

  @override
  String get threadNotFound => 'This thread is not available.';

  @override
  String get threadFollow => 'Follow thread';

  @override
  String get threadUnfollow => 'Unfollow thread';

  @override
  String get threadFollowed => 'Following';

  @override
  String get threadUnread => 'New replies';

  @override
  String get threadSelfLabel => 'You';

  @override
  String get threadOtherLabel => 'The other person';

  @override
  String threadParticipants(String participants) {
    return 'With $participants';
  }

  @override
  String threadReplyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count replies',
      one: '1 reply',
      zero: 'No replies',
    );
    return '$_temp0';
  }

  @override
  String get threadsInboxTitle => 'Threads';

  @override
  String get threadsInboxEmpty =>
      'No threads yet. Replies in side threads appear here.';

  @override
  String get threadsInboxError => 'Threads could not load.';

  @override
  String get threadsInboxOffline =>
      'You are offline. Threads will load when the connection returns.';

  @override
  String get threadsOpenInbox => 'Open threads';

  @override
  String get editHistoryTitle => 'Edit history';

  @override
  String get editHistoryOff =>
      'Edit history is off for this chat. Turn it on in chat settings.';

  @override
  String get editHistoryEmpty => 'No earlier versions yet.';

  @override
  String get editHistoryError => 'Edit history could not load.';

  @override
  String get editHistoryLocked =>
      'This message is locked by Message Rules. Unlock it to read the edit history.';

  @override
  String editHistoryVersion(int version) {
    return 'Version $version';
  }

  @override
  String get editHistoryCurrent => 'Current';

  @override
  String get editHistoryBefore => 'Before';

  @override
  String get editHistoryAfter => 'After';

  @override
  String get editHistoryRulesNote =>
      'Respects Message Rules: hidden messages show no history.';

  @override
  String get editHistoryOffline =>
      'You are offline. Edit history will load when the connection returns.';

  @override
  String get editHistoryRetry => 'Try again';

  @override
  String get keepTitle => 'Keep this message';

  @override
  String get keepIntro =>
      'In a disappearing chat, ask the sender to keep this message. The sender approves.';

  @override
  String get keepDuration7d => '7 days';

  @override
  String get keepDuration30d => '30 days';

  @override
  String get keepDurationForever => 'Forever';

  @override
  String get keepAskButton => 'Ask to keep';

  @override
  String keepAskedBySelf(String duration) {
    return 'You asked to keep this message for $duration. Waiting for the sender to approve.';
  }

  @override
  String keepAskedByOther(String who, String duration) {
    return '$who asked to keep this message for $duration.';
  }

  @override
  String get keepApprove => 'Approve';

  @override
  String get keepDecline => 'Decline';

  @override
  String get keepApproved => 'Kept';

  @override
  String get keepDeclined =>
      'Keep request declined. The message stays as it was.';

  @override
  String get keepDisabled =>
      'Keep requests are off for this chat. You can allow them in chat settings.';

  @override
  String get keepApprovedNote =>
      'The kept copy is marked on both sides and stays after the timer.';

  @override
  String get keepError => 'The keep request could not be saved.';

  @override
  String get keepOffline =>
      'You are offline. Try the keep request again when the connection returns.';

  @override
  String get keepRequestLabel => 'Keep request';

  @override
  String get keepWaitingShort => 'Waiting for approval';

  @override
  String get linkTitle => 'Link to message';

  @override
  String get linkBody =>
      'Anyone in this chat can open this link. People without access see a simple notice.';

  @override
  String get linkCreateButton => 'Create link';

  @override
  String get linkCopied => 'Link copied';

  @override
  String get linkCopy => 'Copy link';

  @override
  String get linkError => 'The link could not be created.';

  @override
  String get linkOffline =>
      'You are offline. Try again when the connection returns.';

  @override
  String get linkNoAccessTitle => 'This link is not available';

  @override
  String get linkNoAccessBody =>
      'It opens private messages only for people in that chat. Check that you are signed in to the right account.';

  @override
  String get linkOpenChats => 'Go to chats';

  @override
  String get linkOpening => 'Opening link…';

  @override
  String get linkLoadError => 'The link could not be checked.';

  @override
  String get linkRetry => 'Try again';

  @override
  String get linkReadyNote => 'Anyone without access sees a simple notice.';

  @override
  String get keptBadge => 'Kept';

  @override
  String peekVoiceDuration(int seconds) {
    return 'Voice note, $seconds s';
  }

  @override
  String get collectionsTitle => 'Saved collections';

  @override
  String get collectionsCreate => 'New collection';

  @override
  String get collectionsNameHint => 'Collection name';

  @override
  String get collectionsCreateAction => 'Create';

  @override
  String get collectionsEmpty =>
      'No collections yet. Create one to group starred messages and saved items.';

  @override
  String get collectionsError => 'Could not load collections. Try again.';

  @override
  String get collectionsOffline =>
      'You are offline. Collections load again when the connection is back.';

  @override
  String get collectionsRetry => 'Retry';

  @override
  String get collectionsReadOnly => 'Shared collection · read only';

  @override
  String get collectionsReadOnlyDenied =>
      'This shared collection is read only.';

  @override
  String get collectionsShare => 'Share in chat';

  @override
  String get collectionsShareHint => 'Chat username';

  @override
  String get collectionsShared => 'Read-only link sent to chat.';

  @override
  String get collectionsEmptyShareError => 'Add an item before sharing.';

  @override
  String get collectionsExport => 'Export offline';

  @override
  String collectionsExported(String path) {
    return 'Exported to $path';
  }

  @override
  String get collectionsDelete => 'Delete collection';

  @override
  String get collectionsRename => 'Rename';

  @override
  String get collectionsColor => 'Colour';

  @override
  String get collectionsItemsEmpty =>
      'No items yet. Add starred messages or saved items.';

  @override
  String get collectionsAddStarred => 'Add starred message';

  @override
  String get collectionsAddSaved => 'Add saved item';

  @override
  String get collectionsItemUnavailable => 'Unavailable';

  @override
  String get collectionsReorderHint =>
      'Use move up and move down to change the order.';

  @override
  String get collectionsMoveUp => 'Move up';

  @override
  String get collectionsMoveDown => 'Move down';

  @override
  String get collectionsRemoveItem => 'Remove from collection';

  @override
  String get collectionsNameRequired => 'Enter a collection name.';

  @override
  String collectionsItemCount(int count) {
    return 'Items: $count';
  }

  @override
  String get collectionsPermissionDenied =>
      'Collections are not available right now.';

  @override
  String get scheduledTitle => 'Scheduled and repeating';

  @override
  String get scheduledRepeatingSection => 'Repeating messages';

  @override
  String get scheduledUpcomingSection => 'Scheduled messages';

  @override
  String get scheduledEmpty => 'No repeating messages yet.';

  @override
  String get scheduledError => 'Could not load repeating messages. Try again.';

  @override
  String get scheduledOffline =>
      'You are offline. Repeating messages load when the connection is back.';

  @override
  String get scheduledPermissionDenied =>
      'Repeating messages are not available for this chat.';

  @override
  String get scheduledRetry => 'Retry';

  @override
  String get scheduledNew => 'New repeating message';

  @override
  String get scheduledBodyHint => 'Message text';

  @override
  String get scheduledDaily => 'Daily';

  @override
  String get scheduledWeekly => 'Weekly';

  @override
  String get scheduledMonthly => 'Monthly';

  @override
  String get scheduledEndNone => 'No end date';

  @override
  String get scheduledEnd7Days => 'Continue for 7 days';

  @override
  String get scheduledNextTimes => 'Next 3 send times';

  @override
  String get scheduledSkipNext => 'Skip next';

  @override
  String get scheduledPause => 'Pause';

  @override
  String get scheduledResume => 'Resume';

  @override
  String get scheduledPausedBadge => 'Paused';

  @override
  String get scheduledEndedBadge => 'Ended';

  @override
  String get scheduledDelete => 'Delete';

  @override
  String get scheduledSave => 'Save repeat';

  @override
  String get scheduledBodyRequired => 'Enter the message text.';

  @override
  String get scheduledWeekday => 'Day of week';

  @override
  String get scheduledDayOfMonth => 'Day of month';

  @override
  String get scheduledTime => 'Time';

  @override
  String get scheduledEdit => 'Edit';

  @override
  String get expressionsSheetTitle => 'Text stickers and reactions';

  @override
  String get expressionsStickerSection => 'Text sticker';

  @override
  String get expressionsStickerPhraseHint => 'Short phrase';

  @override
  String get expressionsStickerPreview => 'Live preview';

  @override
  String get expressionsStickerSave => 'Save sticker';

  @override
  String get expressionsStickerSaved => 'Sticker saved.';

  @override
  String get expressionsStickerSend => 'Send to chat';

  @override
  String get expressionsStickerFavourite => 'Add to favourites';

  @override
  String get expressionsStickerUnfavourite => 'Remove from favourites';

  @override
  String get expressionsStickerDelete => 'Delete sticker';

  @override
  String get expressionsStickerStyle => 'Style';

  @override
  String get expressionsStickerFavourites => 'Favourite stickers';

  @override
  String get expressionsStickerEmpty => 'No saved stickers yet.';

  @override
  String get expressionsStickerPhraseRequired => 'Enter a short phrase.';

  @override
  String get expressionsError => 'Could not load expressions. Try again.';

  @override
  String get expressionsRetry => 'Retry';

  @override
  String get expressionsReactionsSection => 'Custom reactions';

  @override
  String get expressionsReactionsHint =>
      'Tap an emoji to add or remove it from your favourites.';

  @override
  String get expressionsReactionFavourites => 'Reaction favourites';

  @override
  String get expressionsReactionAllowed => 'Allowed in this chat';

  @override
  String get expressionsReactionAllowedDefault => 'Use default set';

  @override
  String get expressionsReactionAllowedClear => 'Allow all reactions';

  @override
  String get expressionsReactionSaved => 'Favourites saved.';

  @override
  String expressionsReactionSticker(String phrase) {
    return 'Sticker: $phrase';
  }

  @override
  String get expressionsOffline =>
      'You are offline. Stickers and reactions load when the connection is back.';

  @override
  String get expressionsClose => 'Close';

  @override
  String get sharedThemeTitle => 'Shared chat theme';

  @override
  String get sharedThemeIntro =>
      'Both people see the wallpaper, accent and bubble style you agree on. Either person can switch it off.';

  @override
  String get sharedThemeWallpaper => 'Wallpaper';

  @override
  String get sharedThemeAccent => 'Accent';

  @override
  String get sharedThemeBubbleStyle => 'Bubble style';

  @override
  String get sharedThemeBubbleRounded => 'Rounded';

  @override
  String get sharedThemeBubbleCompact => 'Compact';

  @override
  String get sharedThemeBubblePill => 'Pill';

  @override
  String get sharedThemePropose => 'Propose theme';

  @override
  String get sharedThemePending => 'Waiting for their answer';

  @override
  String get sharedThemeIncoming => 'They proposed a theme';

  @override
  String get sharedThemeAccept => 'Accept';

  @override
  String get sharedThemeDecline => 'Decline';

  @override
  String get sharedThemeSwitchOff => 'Switch off shared theme';

  @override
  String get sharedThemeSwitchedOff =>
      'Shared theme is off. This chat uses the theme default.';

  @override
  String get sharedThemeOffMode =>
      'Shared theme proposals are off for this chat.';

  @override
  String get sharedThemeMode => 'When they propose a theme';

  @override
  String get sharedThemeModeAsk => 'Ask me';

  @override
  String get sharedThemeModeAuto => 'Auto-accept from contacts';

  @override
  String get sharedThemeModeOff => 'Off';

  @override
  String get sharedThemeError => 'Could not load the shared theme. Try again.';

  @override
  String get sharedThemeNotDecider =>
      'The person who proposed the theme cannot accept it.';

  @override
  String get sharedThemeSaved => 'Theme applied.';

  @override
  String get sharedThemeDeclinedMsg => 'Theme declined.';

  @override
  String get sharedThemeRetry => 'Retry';

  @override
  String get sharedThemeClose => 'Close';

  @override
  String get chatFontNastaliq => 'Nastaliq message style';

  @override
  String get chatFontScopeChat => 'This chat';

  @override
  String get chatFontScopeGlobal => 'All chats';

  @override
  String get nastaliqOff => 'Off';

  @override
  String get nastaliqUrdu => 'Urdu only';

  @override
  String get nastaliqEverywhere => 'Everywhere';

  @override
  String get nastaliqFallbackNote => 'Small text uses Naskh for legibility.';

  @override
  String get reactionCustomFavourites => 'Your favourites';

  @override
  String get chatMenuRepeating => 'Repeating messages';

  @override
  String get chatMenuExpressions => 'Text stickers and reactions';

  @override
  String get chatMenuSharedTheme => 'Shared chat theme';

  @override
  String get chatListCollections => 'Saved collections';

  @override
  String get collectionsSaveName => 'Save';

  @override
  String get collectionsEmptyTitle => 'No collections yet';

  @override
  String get collectionsEmptyBody =>
      'Create a collection for starred messages and saved items.';

  @override
  String get collectionsEdit => 'Edit collection';

  @override
  String get collectionsNameLabel => 'Name';

  @override
  String get collectionsColorLabel => 'Colour';

  @override
  String get collectionsSave => 'Save';

  @override
  String get collectionsNoItems => 'No items yet';

  @override
  String get collectionsNoItemsBody =>
      'Add starred messages and saved items to this collection.';

  @override
  String get collectionsShareChat => 'Chat username';

  @override
  String get collectionsShareChatHint => 'Type a chat username';

  @override
  String get collectionsShareDone => 'Read-only link ready for that chat';

  @override
  String get scheduledEmptyTitle => 'Nothing scheduled';

  @override
  String get scheduledEmptyBody =>
      'Repeating messages you add here appear with their next send times.';

  @override
  String get scheduledRepeatNone => 'Does not repeat';

  @override
  String get scheduledRepeatDaily => 'Daily';

  @override
  String get scheduledRepeatWeekly => 'Weekly';

  @override
  String get scheduledRepeatMonthly => 'Monthly';

  @override
  String get scheduledPaused => 'Paused';

  @override
  String get scheduledBodyLabel => 'Message';

  @override
  String get scheduledNoEnd => 'No end date';

  @override
  String get scheduledCreate => 'Add repeating message';

  @override
  String get expressionSheetTitle => 'Text stickers and reactions';

  @override
  String get expressionError => 'Stickers and reactions could not be loaded.';

  @override
  String get expressionOffline =>
      'You are offline. Try again when the connection returns.';

  @override
  String get stickerMakerTitle => 'Text sticker maker';

  @override
  String get stickerPhraseLabel => 'Phrase';

  @override
  String get stickerPhraseHint => 'Short phrase';

  @override
  String get stickerLivePreview => 'Live preview';

  @override
  String get stickerStyleLabel => 'Style';

  @override
  String get stickerSave => 'Save sticker';

  @override
  String get stickerFavourite => 'Favourite';

  @override
  String get stickerFavourites => 'Saved favourites';

  @override
  String get reactionsTitle => 'Custom reactions';

  @override
  String get reactionAddLabel => 'Emoji or sticker';

  @override
  String get reactionAddHint => 'Type an emoji';

  @override
  String get reactionAddButton => 'Add reaction';

  @override
  String get reactionEmpty => 'No custom reactions yet.';

  @override
  String get reactionAllowedAll => 'All reactions allowed in this chat';

  @override
  String get ste39Label => 'Nastaliq message style';

  @override
  String get ste39Body =>
      'Show Urdu text in Nastaliq. Small text uses Naskh for legibility.';

  @override
  String get nastaliqUrduOnly => 'Urdu only';

  @override
  String get ste40Label => 'Shared chat theme';

  @override
  String get ste40Body =>
      'Both people see the same wallpaper, accent and bubble style. Either of you can switch it off.';

  @override
  String get sharedThemeBody =>
      'Both people see the same wallpaper, accent and bubble style. Either of you can switch it off.';

  @override
  String get sharedThemeConsentLabel => 'Who can propose';

  @override
  String get sharedThemeConsentAsk => 'Ask';

  @override
  String get sharedThemeConsentAuto => 'Auto-accept from contacts';

  @override
  String get sharedThemeConsentOff => 'Off';

  @override
  String get sharedThemeWallpaperLabel => 'Wallpaper';

  @override
  String get sharedThemeAccentLabel => 'Accent';

  @override
  String get sharedThemeBubbleLabel => 'Bubbles';

  @override
  String get sharedThemeWaitingOther => 'Waiting for the other person';

  @override
  String get sharedThemeAskedYou => 'The other person proposed a shared theme';

  @override
  String get sharedThemeAccepted => 'Theme accepted';

  @override
  String get sharedThemeDeclined => 'Theme declined';

  @override
  String get sharedThemeOff => 'No shared theme is active';

  @override
  String get sharedThemeOffline =>
      'You are offline. Try again when the connection returns.';

  @override
  String get chatMenuScheduled => 'Scheduled and repeating';

  @override
  String get chatMenuExpression => 'Text stickers and reactions';

  @override
  String get chatMenuCollections => 'Saved collections';

  @override
  String get stickerStyleClean => 'Clean';

  @override
  String get stickerStyleBold => 'Bold';

  @override
  String get stickerStyleLight => 'Light';

  @override
  String get stickerStyleItalic => 'Italic';

  @override
  String get stickerStyleCaps => 'Caps';

  @override
  String get stickerStyleWide => 'Wide';

  @override
  String get stickerStyleUnder => 'Underline';

  @override
  String get stickerStyleBoxed => 'Boxed';

  @override
  String get stickerStyleBadge => 'Badge';

  @override
  String get stickerStyleMono => 'Mono';

  @override
  String get stickerStyleSerif => 'Serif';

  @override
  String get stickerStyleHeavy => 'Heavy';

  @override
  String get stickerStyleNastaliq => 'Nastaliq';

  @override
  String get stickerStyleNastaliqBold => 'Nastaliq bold';

  @override
  String get stickerStyleNastaliqBoxed => 'Nastaliq boxed';

  @override
  String get stickerStyleNastaliqBadge => 'Nastaliq badge';

  @override
  String get stickerStyleNaskh => 'Naskh';

  @override
  String get stickerStyleNaskhBold => 'Naskh bold';

  @override
  String get stickerStyleNaskhBoxed => 'Naskh boxed';

  @override
  String get stickerStyleNaskhBadge => 'Naskh badge';

  @override
  String get stickerStyleUrduWide => 'Urdu wide';

  @override
  String get stickerStyleUrduUnder => 'Urdu underline';

  @override
  String get stickerStyleAir => 'Air';

  @override
  String get stickerStylePunch => 'Punch';

  @override
  String scheduledEndDays(int days) {
    return 'Ends in $days days';
  }

  @override
  String sharedThemeActive(String wallpaper, String accent, String bubble) {
    return '$wallpaper wallpaper · $accent accent · $bubble bubbles';
  }

  @override
  String reactionAllowed(String list) {
    return 'Allowed in this chat: $list';
  }

  @override
  String get ste22Label => 'Chat lock (light)';

  @override
  String get ste24Label => 'Mentions and replies filter';

  @override
  String get ste25Label => 'Needs-reply markers';

  @override
  String get ste43Label => 'Auto-archive inactive chats';

  @override
  String get chatCleanupTitle => 'Clean-up rules';

  @override
  String get chatCleanupOpen => 'Open clean-up rules';

  @override
  String get smartFoldersTitle => 'Smart folders';

  @override
  String get smartFoldersCreate => 'New smart folder';

  @override
  String get smartFoldersEmptyTitle => 'No smart folders yet';

  @override
  String get smartFoldersEmptyBody =>
      'Create a folder that fills itself with rules.';

  @override
  String get smartFoldersError => 'Smart folders could not be loaded.';

  @override
  String get smartFoldersDelete => 'Delete smart folder';

  @override
  String get smartFolderNameLabel => 'Folder name';

  @override
  String get smartFolderNameHint => 'e.g. Unread from family';

  @override
  String get smartFolderSave => 'Save folder';

  @override
  String get smartFolderCancel => 'Cancel';

  @override
  String get smartFolderMatchLabel => 'Match chats';

  @override
  String get smartFolderMatchAll => 'All rules (AND)';

  @override
  String get smartFolderMatchAny => 'Any rule (OR)';

  @override
  String get smartFolderRuleLabel => 'Rules';

  @override
  String get smartFolderRulesEmpty => 'Pick at least one rule.';

  @override
  String get smartFolderFieldUnread => 'Unread';

  @override
  String get smartFolderFieldMentions => 'Mentions';

  @override
  String get smartFolderFieldGroups => 'Groups';

  @override
  String get smartFolderFieldPeople => 'People';

  @override
  String get smartFolderFieldLabels => 'Labels';

  @override
  String get smartFolderPinToday => 'Pin to Today';

  @override
  String get smartFolderUnpinToday => 'Unpin from Today';

  @override
  String get smartFolderEdit => 'Edit smart folder';

  @override
  String get smartFolderDelete => 'Delete';

  @override
  String get cleanupAutoArchiveLabel => 'Auto-archive inactive chats';

  @override
  String get cleanupOff => 'Off';

  @override
  String get cleanupArchiveNow => 'Archive inactive chats';

  @override
  String get cleanupMediaTitle => 'Large media';

  @override
  String get cleanupMediaBody => 'Suggestions to clear media over 25 MB.';

  @override
  String get cleanupMediaClear => 'Clear selected media';

  @override
  String get cleanupSuggestionsEmpty => 'Nothing to clean up.';

  @override
  String get cleanupUndo => 'Undo';

  @override
  String get cleanupError => 'Clean-up rules could not be loaded.';

  @override
  String get cleanupInactiveChat => 'Inactive chat';

  @override
  String get cleanupLargeMedia => 'Large file';

  @override
  String get mentionsRepliesTitle => 'Mentions and replies';

  @override
  String get mentionsClear => 'Mark read';

  @override
  String get mentionLabel => 'Mention';

  @override
  String get replyLabel => 'Reply';

  @override
  String get mentionsEmpty => 'No mentions or replies waiting.';

  @override
  String get needsReplyTitle => 'Needs reply';

  @override
  String get needsReplyMarker => 'Needs reply';

  @override
  String get needsReplyQuick => 'Quick reply';

  @override
  String get needsReplyQuickHint => 'Write a quick reply';

  @override
  String get needsReplySend => 'Send';

  @override
  String get needsReplyDue => 'Waiting for your reply';

  @override
  String get needsReplyToday => 'In Today';

  @override
  String get needsReplyEmpty => 'No chats need a reply.';

  @override
  String get bulkSelectChats => 'Select chats';

  @override
  String get bulkDone => 'Done';

  @override
  String get bulkArchive => 'Archive';

  @override
  String get bulkMute => 'Mute';

  @override
  String get bulkMarkRead => 'Mark read';

  @override
  String get bulkMoveFolder => 'Move to folder';

  @override
  String get bulkUndo => 'Undo';

  @override
  String get bulkArchived => 'Chats archived';

  @override
  String get bulkUndone => 'Action undone';

  @override
  String get bulkLabel => 'Label';

  @override
  String get chatLockTitle => 'Chat lock (light)';

  @override
  String get chatLockOff => 'Off';

  @override
  String get chatLockOn => 'Lock chat';

  @override
  String get chatLockIdleLabel => 'Ask biometrics after';

  @override
  String get chatLockIdleNever => 'Every open';

  @override
  String get chatLockNeutral => 'Show as neutral row';

  @override
  String get chatLockedRow => 'Locked chat';

  @override
  String get chatLockedBody => 'Unlock to see this chat';

  @override
  String get chatLockUnlock => 'Unlock';

  @override
  String smartFolderPreview(int count) {
    return 'Matches $count chats';
  }

  @override
  String cleanupDays(int days) {
    return '$days days';
  }

  @override
  String cleanupArchivedCount(int count) {
    return 'Archived $count chats';
  }

  @override
  String cleanupMediaCleared(int count) {
    return 'Cleared $count items';
  }

  @override
  String mentionsJump(int count) {
    return '$count waiting';
  }

  @override
  String bulkBarTitle(int count) {
    return '$count selected';
  }

  @override
  String chatLockIdle(int minutes) {
    return '$minutes minutes';
  }
}
