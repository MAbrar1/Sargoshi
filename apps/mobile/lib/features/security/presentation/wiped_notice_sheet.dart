// @summary ALR-20 wiped notice: sheet shown on the next open after this device was signed out and wiped by the owner, with Sign in again and Learn more actions.
// SG:ALR-20 — notice sheet on the next open after ACC-16 wipe.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';

enum SgWipedNoticeAction { signInAgain, learnMore }

class SgWipedNoticeSheet extends StatelessWidget {
  const SgWipedNoticeSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        key: const Key('sg-alr20-sheet'),
        padding: EdgeInsets.all(SgTokens.space[4]),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SgBidiText(
              l10n.alr20Title,
              style: textTheme.titleMedium?.copyWith(
                color: sg.text,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: SgTokens.space[2]),
            SgBidiText(
              l10n.alr20Body,
              style: textTheme.bodyMedium?.copyWith(color: sg.text2),
            ),
            SizedBox(height: SgTokens.space[3]),
            SgPrimaryButton(
              key: const Key('sg-alr20-signin'),
              label: l10n.alr20SignInAgain,
              icon: 'user-circle',
              onPressed: () =>
                  Navigator.of(context).pop(SgWipedNoticeAction.signInAgain),
            ),
            SizedBox(height: SgTokens.space[2]),
            SgTonalButton(
              key: const Key('sg-alr20-learn'),
              label: l10n.alr20LearnMore,
              icon: 'binoculars',
              onPressed: () =>
                  Navigator.of(context).pop(SgWipedNoticeAction.learnMore),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows ALR-20 and runs its actions. SG:ALR-20
Future<void> showSgWipedNoticeSheet(BuildContext context) async {
  final action = await showModalBottomSheet<SgWipedNoticeAction>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const SgWipedNoticeSheet(),
  );
  if (action == null || !context.mounted) return;
  if (action == SgWipedNoticeAction.signInAgain) {
    await Navigator.of(context).pushNamed('/signup');
    return;
  }
  final l10n = SgLocalizations.of(context);
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      key: const Key('sg-alr20-learn-dialog'),
      title: SgBidiText(l10n.alr20LearnMoreTitle),
      content: SgBidiText(l10n.alr20LearnMoreBody),
      actions: <Widget>[
        TextButton(
          key: const Key('sg-alr20-learn-close'),
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(l10n.commonClose),
        ),
      ],
    ),
  );
}
