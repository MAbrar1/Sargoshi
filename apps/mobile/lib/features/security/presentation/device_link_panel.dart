// @summary Pending device-link panel shared by recovery-key and passkey sign-in: shows the match code, check approval action and one-time code fallback.
// SG:ACC-12 — match code comparison and waiting state for new-device approval.
// SG:ACC-13 — recovery-key sign-in completes through device linking.
// SG:ACC-07 — passkey sign-in completes through device linking.
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';

class SgDeviceLinkPanel extends StatelessWidget {
  const SgDeviceLinkPanel({
    super.key,
    required this.matchCode,
    this.busy = false,
    this.onCheck,
    this.onCodeFallback,
  });

  final String matchCode;
  final bool busy;
  final VoidCallback? onCheck;
  final VoidCallback? onCodeFallback;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return Column(
      key: const Key('sg-link-panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SgAlertCard(
          key: const Key('sg-link-waiting'),
          level: SgAlertLevel.info,
          title: l10n.linkWaitingTitle,
          message: l10n.linkWaitingBody(matchCode),
          tall: true,
        ),
        SizedBox(height: SgTokens.space[3]),
        Wrap(
          spacing: SgTokens.space[2],
          runSpacing: SgTokens.space[2],
          children: <Widget>[
            if (onCheck != null)
              SgTonalButton(
                key: const Key('sg-link-check'),
                label: l10n.linkCheckAction,
                icon: 'seal-check',
                loading: busy,
                onPressed: busy ? null : onCheck,
              ),
            if (onCodeFallback != null)
              SgTonalButton(
                key: const Key('sg-link-code-fallback'),
                label: l10n.linkCodeFallback,
                icon: 'chat-circle-dots',
                onPressed: onCodeFallback,
              ),
          ],
        ),
      ],
    );
  }
}
