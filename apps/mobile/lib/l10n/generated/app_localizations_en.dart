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
}
