// @summary User-facing English and Urdu copy for structured contrast guard failures.
// SG:ENG-04 — runtime contrast guard failures carry structured kinds.
// SG:ENG-07 — contrast guard messages are resolved from the ARB files.
import '../theme/sg_contrast.dart';
import '../../l10n/generated/app_localizations.dart';

abstract final class SgContrastMessages {
  static String of(SgLocalizations l10n, SgContrastException exception) {
    return switch (exception.kind) {
      SgContrastFailure.pairRefused => l10n.contrastGuardPairRefused(
        (exception.ratio ?? 0).toStringAsFixed(2),
        (exception.requiredRatio ?? 0).toStringAsFixed(1),
      ),
      SgContrastFailure.accentUnreachable =>
        l10n.contrastGuardAccentUnreachable,
      SgContrastFailure.accentWhiteUnreachable =>
        l10n.contrastGuardAccentWhiteUnreachable(exception.accentId ?? ''),
      SgContrastFailure.themeFails => l10n.contrastGuardThemeFails(
        exception.themeId ?? '',
        exception.accentId ?? '',
      ),
    };
  }
}
