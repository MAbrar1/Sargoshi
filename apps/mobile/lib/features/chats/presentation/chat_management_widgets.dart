// @summary Chat list management widgets for P07B-S06: bulk chat action bar SCR-209 with undo, mentions and replies jump strip, needs-reply Today markers with one-tap quick reply SCR-051, and quick reply sheet.
// SG:ORG-09 SG:ORG-10 SG:ORG-11 SG:ORG-12 SG:ORG-14 SG:ORG-15 SG:STE-22 SG:STE-23 SG:STE-24 SG:STE-25 SG:STE-43 SG:SCR-050 SG:SCR-051 SG:SCR-209 SG:SCR-210
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_chat_management.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_inputs.dart';
import '../application/sg_chat_management_controller.dart';

/// Bulk chat action bar with archive, mute, mark read, undo and done.
/// SG:ORG-14 SCR-209
class SgBulkChatBar extends StatelessWidget {
  const SgBulkChatBar({
    super.key,
    required this.controller,
    this.labelId,
    this.folderId,
  });

  final SgChatManagementController controller;
  final String? labelId;
  final String? folderId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (!controller.selecting && controller.lastBulkUndo == null) {
          return const SizedBox.shrink();
        }
        final l10n = SgLocalizations.of(context);
        final theme = SgTheme.of(context);
        return Container(
          key: const ValueKey('sg-bulk-bar'),
          width: double.infinity,
          color: theme.s1,
          padding: EdgeInsets.all(SgTokens.space[2]),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SgBidiText(
                controller.selecting
                    ? l10n.bulkBarTitle(controller.selectedChatIds.length)
                    : l10n.bulkUndone,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(color: theme.text),
                direction: Directionality.of(context),
              ),
              SizedBox(height: SgTokens.space[1]),
              Wrap(
                spacing: SgTokens.space[1],
                runSpacing: SgTokens.space[1],
                children: [
                  SgTonalButton(
                    key: const ValueKey('sg-bulk-archive'),
                    icon: 'archive',
                    label: l10n.bulkArchive,
                    onPressed: controller.selectedChatIds.isEmpty
                        ? null
                        : () => unawaited(
                            controller.applyBulk(SgBulkAction.archive),
                          ),
                  ),
                  SgTonalButton(
                    key: const ValueKey('sg-bulk-mute'),
                    icon: 'bell-slash',
                    label: l10n.bulkMute,
                    onPressed: controller.selectedChatIds.isEmpty
                        ? null
                        : () =>
                              unawaited(controller.applyBulk(SgBulkAction.mute)),
                  ),
                  SgTonalButton(
                    key: const ValueKey('sg-bulk-mark-read'),
                    icon: 'list-checks',
                    label: l10n.bulkMarkRead,
                    onPressed: controller.selectedChatIds.isEmpty
                        ? null
                        : () => unawaited(
                            controller.applyBulk(SgBulkAction.markRead),
                          ),
                  ),
                  if (labelId != null)
                    SgTonalButton(
                      key: const ValueKey('sg-bulk-label'),
                      icon: 'star',
                      label: l10n.bulkLabel,
                      onPressed: controller.selectedChatIds.isEmpty
                          ? null
                          : () => unawaited(
                              controller.applyBulk(
                                SgBulkAction.label,
                                labelId: labelId,
                              ),
                            ),
                    ),
                  if (folderId != null)
                    SgTonalButton(
                      key: const ValueKey('sg-bulk-move'),
                      icon: 'squares-four',
                      label: l10n.bulkMoveFolder,
                      onPressed: controller.selectedChatIds.isEmpty
                          ? null
                          : () => unawaited(
                              controller.applyBulk(
                                SgBulkAction.moveFolder,
                                folderId: folderId,
                              ),
                            ),
                    ),
                  if (controller.lastBulkUndo != null)
                    SgTonalButton(
                      key: const ValueKey('sg-bulk-undo'),
                      icon: 'clock-counter-clockwise',
                      label: l10n.bulkUndo,
                      onPressed: () => unawaited(controller.undoBulk()),
                    ),
                  SgGhostButton(
                    key: const ValueKey('sg-bulk-done'),
                    label: l10n.bulkDone,
                    onPressed: () => controller.setSelecting(false),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Mentions and replies jump strip above the chat list. SG:ORG-11 SCR-051
class SgMentionsRepliesStrip extends StatelessWidget {
  const SgMentionsRepliesStrip({
    super.key,
    required this.controller,
    this.onJump,
  });

  final SgChatManagementController controller;
  final ValueChanged<String>? onJump;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (!controller.mentionsStripVisible) return const SizedBox.shrink();
        final l10n = SgLocalizations.of(context);
        final theme = SgTheme.of(context);
        return Container(
          key: const ValueKey('sg-mentions-strip'),
          width: double.infinity,
          color: theme.bg,
          padding: EdgeInsets.symmetric(
            horizontal: SgTokens.space[2],
            vertical: SgTokens.space[1],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SgBidiText(
                '${l10n.mentionsRepliesTitle} · ${l10n.mentionsJump(controller.mentionsReplies.length)}',
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(color: theme.text2),
                direction: Directionality.of(context),
              ),
              SizedBox(height: SgTokens.space[1]),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final item in controller.mentionsReplies)
                      Padding(
                        padding: EdgeInsetsDirectional.only(
                          end: SgTokens.space[1],
                        ),
                        child: SgTonalButton(
                          key: ValueKey('sg-mentions-item-${item.messageId}'),
                          icon: item.isMention ? 'bell' : 'arrow-bend-up-left',
                          label:
                              '${item.isMention ? l10n.mentionLabel : l10n.replyLabel} · ${item.chatTitle} · ${item.preview}',
                          onPressed: () async {
                            final chatId = await controller.openMentionReply(
                              item.messageId,
                            );
                            if (chatId != null) onJump?.call(chatId);
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Needs-reply Today strip with one-tap quick reply. SG:ORG-12 SCR-051
class SgNeedsReplyStrip extends StatelessWidget {
  const SgNeedsReplyStrip({
    super.key,
    required this.controller,
    this.onOpenChat,
  });

  final SgChatManagementController controller;
  final ValueChanged<String>? onOpenChat;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (!controller.needsReplyVisible) return const SizedBox.shrink();
        final l10n = SgLocalizations.of(context);
        final theme = SgTheme.of(context);
        return Container(
          key: const ValueKey('sg-needs-reply-strip'),
          width: double.infinity,
          color: theme.bg,
          padding: EdgeInsets.symmetric(
            horizontal: SgTokens.space[2],
            vertical: SgTokens.space[1],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SgBidiText(
                l10n.needsReplyTitle,
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(color: theme.text2),
                direction: Directionality.of(context),
              ),
              SizedBox(height: SgTokens.space[1]),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final item in controller.needsReplyItems)
                      Padding(
                        padding: EdgeInsetsDirectional.only(
                          end: SgTokens.space[1],
                        ),
                        child: SgTonalButton(
                          key: ValueKey('sg-needs-reply-item-${item.chatId}'),
                          icon: item.dueNow ? 'clock-countdown' : 'chat-circle-dots',
                          label:
                              '${item.chatTitle} · ${item.dueNow ? l10n.needsReplyDue : l10n.needsReplyMarker}',
                          onPressed: () => onOpenChat?.call(item.chatId),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: SgTokens.space[1]),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final item in controller.needsReplyItems)
                      Padding(
                        padding: EdgeInsetsDirectional.only(
                          end: SgTokens.space[1],
                        ),
                        child: SgTonalButton(
                          key: ValueKey(
                            'sg-needs-reply-quick-${item.chatId}',
                          ),
                          icon: 'paper-plane-tilt',
                          label: l10n.needsReplyQuick,
                          onPressed: () => unawaited(
                            showSgQuickReplySheet(context, controller, item),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// One-tap quick reply sheet for a needs-reply chat. SG:ORG-12 SCR-051
Future<void> showSgQuickReplySheet(
  BuildContext context,
  SgChatManagementController controller,
  SgNeedsReplyItem item,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (sheetContext) => _QuickReplySheet(controller: controller, item: item),
);

class _QuickReplySheet extends StatefulWidget {
  const _QuickReplySheet({required this.controller, required this.item});

  final SgChatManagementController controller;
  final SgNeedsReplyItem item;

  @override
  State<_QuickReplySheet> createState() => _QuickReplySheetState();
}

class _QuickReplySheetState extends State<_QuickReplySheet> {
  final TextEditingController _body = TextEditingController();

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return SgBottomSheet(
      title: l10n.needsReplyQuick,
      onClose: () => Navigator.of(context).pop(),
      closeLabel: l10n.chatMenuClose,
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            SgTokens.space[3],
            0,
            SgTokens.space[3],
            SgTokens.space[3],
          ),
          child: Column(
            key: const ValueKey('sg-quick-reply-sheet'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SgBidiText(
                widget.item.chatTitle,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: theme.text),
                direction: Directionality.of(context),
              ),
              SizedBox(height: SgTokens.space[1]),
              SgTextField(
                key: const ValueKey('sg-quick-reply-input'),
                controller: _body,
                hintText: l10n.needsReplyQuickHint,
                semanticLabel: l10n.needsReplyQuickHint,
                onChanged: (_) => setState(() {}),
              ),
              SizedBox(height: SgTokens.space[2]),
              SgPrimaryButton(
                key: const ValueKey('sg-quick-reply-send'),
                label: l10n.needsReplySend,
                onPressed: _body.text.trim().isEmpty
                    ? null
                    : () {
                        final body = _body.text.trim();
                        Navigator.of(context).pop();
                        unawaited(
                          widget.controller.sendQuickReply(
                            widget.item.chatId,
                            body,
                          ),
                        );
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
