// @summary Security alert sheets: one sheet for server alerts ALR-01, ALR-03, ALR-07 and inactivity reminders, and the ALR-04 wrong-PIN sheet with Try later and Reset.
// SG:ALR-01 — new device sign-in alert with Review my devices and This wasn't me.
// SG:ALR-03 — recovery contact or email change alert with This was me and This wasn't me.
// SG:ALR-07 — registration lock or recovery key change alert with Review security centre and This wasn't me.
// SG:ACC-18 — inactivity reminder sheet with I am still here.
// SG:ALR-04 — local wrong-PIN sheet after three wrong PINs with Try later and Reset.
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';

enum SgSecurityAlertAction {
  reviewDevices,
  reviewSecurity,
  notMe,
  wasMe,
  stillHere,
  close,
}

class SgSecurityAlertSheet extends StatelessWidget {
  const SgSecurityAlertSheet({super.key, required this.alertId});

  final String alertId;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final (title, body, primaryLabel, primaryAction, secondaryLabel) =
        switch (alertId) {
          'ALR-01' => (
            l10n.alr01Title,
            l10n.alr01Body,
            l10n.alr01ReviewDevice,
            SgSecurityAlertAction.reviewDevices,
            l10n.alr01NotMe,
          ),
          'ALR-03' => (
            l10n.alr03Title,
            l10n.alr03Body,
            l10n.alr03WasMe,
            SgSecurityAlertAction.wasMe,
            l10n.alr03NotMe,
          ),
          'ALR-07' => (
            l10n.alr07Title,
            l10n.alr07Body,
            l10n.alr07Review,
            SgSecurityAlertAction.reviewSecurity,
            l10n.alr07NotMe,
          ),
          'inactivity_reminder' => (
            l10n.alrInactiveTitle,
            l10n.alrInactiveBody,
            l10n.alrInactiveStillHere,
            SgSecurityAlertAction.stillHere,
            l10n.commonClose,
          ),
          _ => (
            l10n.securityCentreGenericAlertTitle(alertId),
            l10n.securityCentreGenericAlertBody,
            l10n.commonClose,
            SgSecurityAlertAction.close,
            null,
          ),
        };
    final secondaryAction = primaryAction == SgSecurityAlertAction.stillHere
        ? SgSecurityAlertAction.close
        : (primaryAction == SgSecurityAlertAction.close
              ? null
              : SgSecurityAlertAction.notMe);
    return SafeArea(
      child: SingleChildScrollView(
        key: Key('sg-security-alert-sheet-$alertId'),
        padding: EdgeInsets.all(SgTokens.space[4]),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SgBidiText(
              title,
              style: textTheme.titleMedium?.copyWith(
                color: sg.text,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: SgTokens.space[2]),
            SgBidiText(
              body,
              style: textTheme.bodyMedium?.copyWith(color: sg.text2),
            ),
            SizedBox(height: SgTokens.space[3]),
            SgPrimaryButton(
              key: const Key('sg-security-alert-primary'),
              label: primaryLabel,
              icon: 'shield-check',
              onPressed: () => Navigator.of(context).pop(primaryAction),
            ),
            if (secondaryLabel != null && secondaryAction != null) ...<Widget>[
              SizedBox(height: SgTokens.space[2]),
              SgTonalButton(
                key: const Key('sg-security-alert-secondary'),
                label: secondaryLabel,
                icon: 'shield-warning',
                onPressed: () => Navigator.of(context).pop(secondaryAction),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Shows the alert sheet and opens the related screen. SG:ALR-01 SG:ALR-03 SG:ALR-07 SG:ACC-18
Future<void> showSgSecurityAlertSheet(
  BuildContext context, {
  required String alertId,
}) async {
  final action = await showModalBottomSheet<SgSecurityAlertAction>(
    context: context,
    isScrollControlled: true,
    builder: (_) => SgSecurityAlertSheet(alertId: alertId),
  );
  if (action == null || !context.mounted) return;
  switch (action) {
    case SgSecurityAlertAction.reviewDevices:
      await Navigator.of(context).pushNamed('/you/devices');
    case SgSecurityAlertAction.reviewSecurity:
    case SgSecurityAlertAction.notMe:
      await Navigator.of(context).pushNamed('/security');
    case SgSecurityAlertAction.stillHere:
      await Navigator.of(context).pushNamed('/security/inactive');
    case SgSecurityAlertAction.wasMe:
    case SgSecurityAlertAction.close:
      break;
  }
}

class SgWrongPinSheet extends StatelessWidget {
  const SgWrongPinSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        key: const Key('sg-alr04-sheet'),
        padding: EdgeInsets.all(SgTokens.space[4]),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SgBidiText(
              l10n.alr04Title,
              style: textTheme.titleMedium?.copyWith(
                color: sg.text,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: SgTokens.space[2]),
            SgBidiText(
              l10n.alr04Body,
              style: textTheme.bodyMedium?.copyWith(color: sg.text2),
            ),
            SizedBox(height: SgTokens.space[3]),
            SgTonalButton(
              key: const Key('sg-wrong-pin-later'),
              label: l10n.alr04TryLater,
              icon: 'clock-counter-clockwise',
              onPressed: () => Navigator.of(context).pop(false),
            ),
            SizedBox(height: SgTokens.space[2]),
            SgGhostButton(
              key: const Key('sg-wrong-pin-reset'),
              label: l10n.alr04Reset,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows the local wrong-PIN sheet. Returns true when the owner chose Reset. SG:ALR-04
Future<bool> showSgWrongPinSheet(BuildContext context) async {
  final reset = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const SgWrongPinSheet(),
  );
  return reset == true;
}
