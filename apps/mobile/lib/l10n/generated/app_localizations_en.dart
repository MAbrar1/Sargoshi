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
}
