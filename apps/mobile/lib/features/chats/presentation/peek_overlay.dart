// @summary Peek preview overlay SCR-207 for P07B-S02: shows the newest message from the chat list with a clear no-read-receipt label and an Open chat action.
// SG:MSG-34 — peek preview from the chat list without sending a read receipt; read state changes only when the chat opens.
// SG:STB-24 — the overlay is used only while Peek without read receipt is On.
// SG:SCR-207 — Peek preview overlay.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_chat_list_models.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_icon.dart';

/// Opens the Peek overlay for one chat. Returns true when the person chose
/// Open chat. It never marks the chat read and never sends a receipt. SG:MSG-34
Future<bool?> showSgPeekOverlay(
  BuildContext context, {
  required SgChatSummary chat,
  required SgStoredMessage? message,
}) {
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => _SgPeekDialog(chat: chat, message: message),
  );
}

class _SgPeekDialog extends StatelessWidget {
  const _SgPeekDialog({required this.chat, required this.message});

  final SgChatSummary chat;
  final SgStoredMessage? message;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final message = this.message;
    String body;
    if (message == null) {
      body = l10n.peekEmpty;
    } else if (message.kind == SgMessageKind.contact) {
      body = l10n.chatContactCard;
    } else if (message.kind == SgMessageKind.voice) {
      final note = SgVoiceNote.decode(message.body);
      body = note == null
          ? l10n.voiceNoteLabel
          : '${l10n.voiceNoteLabel} · ${(note.durationMs / 1000).ceil()}s';
    } else {
      body = message.body;
    }
    final outgoing = message?.direction == SgMessageDirection.outgoing;
    return Dialog(
      key: const ValueKey('sg-peek-overlay'),
      backgroundColor: theme.bg,
      insetPadding: EdgeInsets.all(SgTokens.space[3]),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
        side: BorderSide(color: theme.line),
      ),
      child: Padding(
        padding: EdgeInsets.all(SgTokens.space[3]),
        child: Column(
          key: const ValueKey('sg-peek-overlay-body'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SgIcon(
                  'binoculars',
                  size: SgTokens.space[5],
                  color: theme.accentFill,
                ),
                SizedBox(width: SgTokens.space[1]),
                Expanded(
                  child: SgBidiText(
                    l10n.peekTitle,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: theme.text),
                    direction: Directionality.of(context),
                  ),
                ),
              ],
            ),
            SizedBox(height: SgTokens.space[1]),
            SgBidiText(
              chat.displayTitle,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: theme.text2),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              direction: Directionality.of(context),
            ),
            SizedBox(height: SgTokens.space[2]),
            Container(
              key: const ValueKey('sg-peek-message'),
              padding: EdgeInsets.all(SgTokens.space[2]),
              decoration: BoxDecoration(
                color: outgoing == true ? theme.s2 : theme.s1,
                borderRadius: BorderRadius.circular(SgTokens.radius['bubble']!),
                border: Border.all(color: theme.line),
              ),
              child: SgBidiText(
                body,
                maxLines: 6,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: theme.text),
                direction: Directionality.of(context),
              ),
            ),
            SizedBox(height: SgTokens.space[2]),
            Row(
              children: [
                SgIcon(
                  'shield-check',
                  size: SgTokens.space[4],
                  color: theme.success,
                ),
                SizedBox(width: SgTokens.space[1]),
                Expanded(
                  child: SgBidiText(
                    l10n.peekNoReceipt,
                    key: const ValueKey('sg-peek-no-receipt'),
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: theme.text2),
                    direction: Directionality.of(context),
                  ),
                ),
              ],
            ),
            SizedBox(height: SgTokens.space[3]),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: SgTokens.space[1],
              runSpacing: SgTokens.space[1],
              children: [
                SgGhostButton(
                  key: const ValueKey('sg-peek-close'),
                  label: l10n.chatMenuClose,
                  onPressed: () => Navigator.of(context).pop(false),
                ),
                SgPrimaryButton(
                  key: const ValueKey('sg-peek-open'),
                  label: l10n.peekOpen,
                  onPressed: () => Navigator.of(context).pop(true),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
