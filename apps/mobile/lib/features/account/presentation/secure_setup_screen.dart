// @summary Secure setup screen SCR-006 at /setup: app lock and recovery key steps with a skip action before first sign-up.
// SG:SCR-006 — secure setup screen at /setup.
// SG:JNY-01 — welcome leads to secure setup before sign-up.
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../profile/presentation/sg_profile_widgets.dart';

class SgSecureSetupScreen extends StatelessWidget {
  const SgSecureSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return SgProfileScaffold(
      scaffoldKey: const Key('sg-setup-scaffold'),
      title: l10n.setupTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SgBidiText(
            l10n.setupIntro,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: SgTheme.of(context).text2,
            ),
          ),
          SizedBox(height: SgTokens.space[4]),
          SgSectionCard(
            key: const Key('sg-setup-app-lock'),
            title: l10n.setupAppLockTitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SgBidiText(
                  l10n.setupAppLockBody,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: SgTheme.of(context).text2,
                  ),
                ),
                SizedBox(height: SgTokens.space[3]),
                SgTonalButton(
                  key: const Key('sg-setup-app-lock-action'),
                  label: l10n.setupAppLockAction,
                  icon: 'lock-key',
                  onPressed: () => Navigator.of(context).pushNamed('/lock'),
                ),
              ],
            ),
          ),
          SizedBox(height: SgTokens.space[3]),
          SgSectionCard(
            key: const Key('sg-setup-recovery'),
            title: l10n.setupRecoveryTitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SgBidiText(
                  l10n.setupRecoveryBody,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: SgTheme.of(context).text2,
                  ),
                ),
                SizedBox(height: SgTokens.space[3]),
                SgTonalButton(
                  key: const Key('sg-setup-recovery-action'),
                  label: l10n.setupRecoveryAction,
                  icon: 'seal-check',
                  onPressed: () =>
                      Navigator.of(context).pushNamed('/you/recovery'),
                ),
              ],
            ),
          ),
          SizedBox(height: SgTokens.space[3]),
          SgSectionCard(
            key: const Key('sg-setup-vault'),
            title: l10n.setupVaultTitle,
            child: SgBidiText(
              l10n.setupVaultBody,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: SgTheme.of(context).text2,
              ),
            ),
          ),
          SizedBox(height: SgTokens.space[4]),
          SgPrimaryButton(
            key: const Key('sg-setup-continue'),
            label: l10n.setupContinue,
            icon: 'arrow-bend-up-right',
            onPressed: () => Navigator.of(context).pushNamed('/signup'),
          ),
          SizedBox(height: SgTokens.space[2]),
          SgGhostButton(
            key: const Key('sg-setup-skip'),
            label: l10n.setupSkip,
            onPressed: () => Navigator.of(context).pushNamed('/signup'),
          ),
        ],
      ),
    );
  }
}
