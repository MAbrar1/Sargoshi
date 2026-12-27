// @summary Secure setup screen SCR-006 at /setup: three guided steps for app lock, recovery key and optional Vault, skippable with a reminder.
// SG:SCR-006 — secure setup screen with app lock, recovery key and optional Vault steps.
// SG:JNY-01 — first run secure setup after welcome.
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import 'sg_lifecycle_widgets.dart';

class SgSecureSetupScreen extends StatefulWidget {
  const SgSecureSetupScreen({super.key});

  @override
  State<SgSecureSetupScreen> createState() => _SgSecureSetupScreenState();
}

class _SgSecureSetupScreenState extends State<SgSecureSetupScreen> {
  bool _showReminder = false;

  void _skip() {
    setState(() => _showReminder = true);
  }

  void _finish() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacementNamed('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    return SgLifecycleScaffold(
      scaffoldKey: const Key('sg-setup-scaffold'),
      title: l10n.setupTitle,
      child: ListView(
        padding: EdgeInsets.all(SgTokens.space[4]),
        children: <Widget>[
          SgBidiText(
            l10n.setupSubtitle,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: sg.text2),
          ),
          SizedBox(height: SgTokens.space[4]),
          _SetupStep(
            keyPrefix: 'sg-setup-lock',
            icon: 'lock-key',
            title: l10n.setupStepLockTitle,
            body: l10n.setupStepLockBody,
            action: SgPrimaryButton(
              key: const Key('sg-setup-open-lock'),
              label: l10n.setupOpenLock,
              icon: 'lock-key',
              onPressed: () => Navigator.of(context).pushNamed('/lock'),
            ),
          ),
          SizedBox(height: SgTokens.space[3]),
          _SetupStep(
            keyPrefix: 'sg-setup-recovery',
            icon: 'seal-check',
            title: l10n.setupStepRecoveryTitle,
            body: l10n.setupStepRecoveryBody,
            action: SgTonalButton(
              key: const Key('sg-setup-open-recovery'),
              label: l10n.setupOpenRecovery,
              icon: 'seal-check',
              onPressed: () => Navigator.of(context).pushNamed('/you/recovery'),
            ),
          ),
          SizedBox(height: SgTokens.space[3]),
          _SetupStep(
            keyPrefix: 'sg-setup-vault',
            icon: 'hard-drives',
            title: l10n.setupStepVaultTitle,
            body: l10n.setupStepVaultBody,
          ),
          if (_showReminder) ...<Widget>[
            SizedBox(height: SgTokens.space[3]),
            SgAlertCard(
              key: const Key('sg-setup-reminder'),
              level: SgAlertLevel.info,
              title: l10n.setupTitle,
              message: l10n.setupReminder,
            ),
          ],
          SizedBox(height: SgTokens.space[5]),
          SgPrimaryButton(
            key: const Key('sg-setup-done'),
            label: l10n.setupDone,
            icon: 'shield-check',
            onPressed: _finish,
          ),
          SizedBox(height: SgTokens.space[2]),
          SgGhostButton(
            key: const Key('sg-setup-skip'),
            label: l10n.setupSkip,
            onPressed: _skip,
          ),
        ],
      ),
    );
  }
}

class _SetupStep extends StatelessWidget {
  const _SetupStep({
    required this.keyPrefix,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });

  final String keyPrefix;
  final String icon;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final sg = SgTheme.of(context);
    return Container(
      key: Key(keyPrefix),
      padding: EdgeInsets.all(SgTokens.space[4]),
      decoration: BoxDecoration(
        color: sg.s1,
        border: Border.all(color: sg.line),
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              SgIcon(icon, color: sg.accentInk),
              SizedBox(width: SgTokens.space[2]),
              Expanded(
                child: SgBidiText(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: sg.text),
                ),
              ),
            ],
          ),
          SizedBox(height: SgTokens.space[2]),
          SgBidiText(
            body,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: sg.text2),
          ),
          if (action != null) ...<Widget>[
            SizedBox(height: SgTokens.space[3]),
            action!,
          ],
        ],
      ),
    );
  }
}
