// @summary Chat conversation screen: optimistic bubbles, send/edit/delete/reply/reactions, undo countdown in the send button, mention autocomplete, queue link and chat settings.
// SG:MSG-02 — replies, double-tap reactions, quick reaction picker and mention autocomplete ranked by recency.
// SG:MSG-03 — edit and delete travel as messages; edited label and hideable tombstone.
// SG:MSG-18 — optimistic bubble under 50 ms, circular undo countdown in the send button, cancel before network.
// SG:MSG-09 — offline queue states, automatic retry notice and manual retry.
// SG:NET-06 — waiting-to-send queue button with waiting count opens /chats/queue.
// SG:STE-04 — Undo send setting Off or 5 seconds, persisted from the chat settings sheet.
// SG:STG-07 — Waiting-to-send queue action in chat settings opens the queue view.
// SG:SCR-027 — double-tap opens the reaction picker sheet.
// SG:SCR-034 — queue link opens the waiting-to-send queue.
// SG:PRF-04 — the virtualised message list loads the next older page near the top.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_messaging.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_chat_controller.dart';
import '../application/sg_messaging_providers.dart';
import 'reaction_picker_sheet.dart';

class SgChatScreen extends ConsumerStatefulWidget {
  const SgChatScreen({super.key, required this.chatId, this.controller});

  final String chatId;
  final SgChatController? controller;

  @override
  ConsumerState<SgChatScreen> createState() => _SgChatScreenState();
}

class _SgChatScreenState extends ConsumerState<SgChatScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    if (widget.controller != null) {
      return _ChatBody(chatId: widget.chatId, controller: widget.controller!);
    }
    final async = ref.watch(sgChatControllerProvider(widget.chatId));
    return async.when(
      loading: () => _ChatScaffold(
        chatId: widget.chatId,
        waitingCount: 0,
        onQueue: null,
        onSettings: null,
        child: const _ChatLoading(),
      ),
      error: (error, stack) => _ChatScaffold(
        chatId: widget.chatId,
        waitingCount: 0,
        onQueue: null,
        onSettings: null,
        child: _ChatStatePanel(
          key: const ValueKey('sg-chat-error'),
          title: l10n.chatError,
          actionLabel: l10n.chatRetry,
          onAction: () =>
              ref.invalidate(sgChatControllerProvider(widget.chatId)),
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _ChatScaffold(
            chatId: widget.chatId,
            waitingCount: 0,
            onQueue: null,
            onSettings: null,
            child: _ChatStatePanel(
              key: const ValueKey('sg-chat-permission'),
              title: l10n.chatPermissionDenied,
            ),
          );
        }
        return _ChatBody(chatId: widget.chatId, controller: controller);
      },
    );
  }
}

class _ChatScaffold extends StatelessWidget {
  const _ChatScaffold({
    required this.chatId,
    required this.waitingCount,
    required this.onQueue,
    required this.onSettings,
    required this.child,
  });

  final String chatId;
  final int waitingCount;
  final VoidCallback? onQueue;
  final VoidCallback? onSettings;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return Scaffold(
      key: const ValueKey('sg-chat-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(
          chatId,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: theme.text,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          if (waitingCount > 0)
            Padding(
              padding: EdgeInsets.symmetric(vertical: SgTokens.space[2]),
              child: SgChip(
                key: const ValueKey('sg-chat-queue-count'),
                label: l10n.queueWaitingCount(waitingCount),
                variant: SgChipVariant.assist,
                icon: 'clock-countdown',
                onPressed: onQueue,
              ),
            ),
          SgIconButton(
            key: const ValueKey('sg-chat-queue-button'),
            icon: 'list-checks',
            semanticLabel: l10n.stg07Label,
            onPressed: onQueue,
          ),
          SgIconButton(
            key: const ValueKey('sg-chat-settings-button'),
            icon: 'sliders-horizontal',
            semanticLabel: l10n.chatSettingsAction,
            onPressed: onSettings,
          ),
        ],
      ),
      body: SafeArea(child: child),
    );
  }
}

class _ChatLoading extends StatelessWidget {
  const _ChatLoading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('sg-chat-loading'),
      padding: EdgeInsets.all(SgTokens.space[3]),
      child: const Column(
        children: [
          SgSkeleton(variant: SgSkeletonVariant.listRow),
          SgSkeleton(variant: SgSkeletonVariant.listRow),
          SgSkeleton(variant: SgSkeletonVariant.listRow),
        ],
      ),
    );
  }
}

class _ChatStatePanel extends StatelessWidget {
  const _ChatStatePanel({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.all(SgTokens.space[4]),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SgIcon(
              'chat-circle-dots',
              size: SgTokens.component.emptyIconDefault,
              color: theme.accentFill,
              style: SgIconStyle.duotone,
            ),
            SizedBox(height: SgTokens.space[3]),
            SgBidiText(
              title,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: theme.text),
              textAlign: TextAlign.center,
              direction: Directionality.of(context),
            ),
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: SgTokens.space[3]),
              SgGhostButton(
                key: const ValueKey('sg-chat-retry'),
                label: actionLabel!,
                onPressed: onAction,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ChatBody extends StatefulWidget {
  const _ChatBody({required this.chatId, required this.controller});

  final String chatId;
  final SgChatController controller;

  @override
  State<_ChatBody> createState() => _ChatBodyState();
}

class _ChatBodyState extends State<_ChatBody> {
  final TextEditingController _composer = TextEditingController();
  final List<String> _recentReactions = <String>[];
  String? _lastEditingId;

  SgChatController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onControllerChanged);
    _lastEditingId = _controller.editingId;
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _composer.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    final editing = _controller.editingId;
    if (editing != _lastEditingId) {
      _lastEditingId = editing;
      if (editing != null) {
        final target = _controller.editingTarget;
        _composer.text = target?.text ?? '';
        _composer.selection = TextSelection.collapsed(
          offset: _composer.text.length,
        );
      } else {
        _composer.clear();
      }
      setState(() {});
    }
  }

  Future<void> _openQueue() async {
    await Navigator.of(context).pushNamed('/chats/queue');
  }

  Future<void> _openSettings() async {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SgBottomSheet(
        title: l10n.chatSettingsTitle,
        onClose: () => Navigator.of(sheetContext).pop(),
        closeLabel: l10n.chatMenuClose,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            SgTokens.space[3],
            0,
            SgTokens.space[3],
            SgTokens.space[3],
          ),
          child: ListenableBuilder(
            listenable: _controller,
            builder: (context, _) => Column(
              key: const ValueKey('sg-chat-settings-sheet'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SgToggle(
                  key: const ValueKey('sg-chat-undo-toggle'),
                  value: _controller.undoChoice == SgUndoSendChoice.fiveSeconds,
                  explanation: l10n.ste04Label,
                  semanticLabel: l10n.ste04Label,
                  onChanged: (value) =>
                      unawaited(_controller.setUndoEnabled(value)),
                ),
                SizedBox(height: SgTokens.space[2]),
                Row(
                  children: [
                    Expanded(
                      child: SgBidiText(
                        l10n.stg07Label,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: theme.text),
                        direction: Directionality.of(context),
                      ),
                    ),
                    SgTonalButton(
                      key: const ValueKey('sg-chat-queue-view'),
                      label: l10n.stg07Action,
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        unawaited(_openQueue());
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openMessageMenu(SgTimelineEntry entry) async {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final canEdit =
        entry.direction == SgMessageDirection.outgoing &&
        !entry.isTombstone;
    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SgBottomSheet(
        title: l10n.chatMenuTitle,
        onClose: () => Navigator.of(sheetContext).pop(),
        closeLabel: l10n.chatMenuClose,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            SgTokens.space[2],
            0,
            SgTokens.space[2],
            SgTokens.space[3],
          ),
          child: Column(
            key: const ValueKey('sg-chat-message-menu'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _menuItem(
                keyName: 'sg-chat-menu-reply',
                icon: 'arrow-bend-up-left',
                label: l10n.chatMenuReply,
                color: theme.text,
                onTap: () => Navigator.of(sheetContext).pop('reply'),
              ),
              if (canEdit)
                _menuItem(
                  keyName: 'sg-chat-menu-edit',
                  icon: 'pencil-simple',
                  label: l10n.chatMenuEdit,
                  color: theme.text,
                  onTap: () => Navigator.of(sheetContext).pop('edit'),
                ),
              _menuItem(
                keyName: 'sg-chat-menu-react',
                icon: 'smiley',
                label: l10n.chatMenuReact,
                color: theme.text,
                onTap: () => Navigator.of(sheetContext).pop('react'),
              ),
              if (!entry.isTombstone)
                _menuItem(
                  keyName: 'sg-chat-menu-delete',
                  icon: 'trash',
                  label: l10n.chatMenuDelete,
                  color: theme.danger,
                  onTap: () => Navigator.of(sheetContext).pop('delete'),
                ),
            ],
          ),
        ),
      ),
    );
    if (action == null || !mounted) return;
    switch (action) {
      case 'reply':
        _controller.selectReply(entry);
      case 'edit':
        _controller.beginEdit(entry);
      case 'delete':
        unawaited(_controller.deleteMessage(entry));
      case 'react':
        unawaited(_openReactionPicker(entry));
    }
  }

  Widget _menuItem({
    required String keyName,
    required String icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SgPressable(
      key: ValueKey(keyName),
      onTap: onTap,
      semanticLabel: label,
      borderRadius: BorderRadius.circular(SgTokens.radius['button']!),
      builder: (context, state) {
        final pressed = state == SgPressableState.pressed;
        final theme = SgTheme.of(context);
        return Container(
          constraints: BoxConstraints(minHeight: SgTokens.target.min),
          padding: EdgeInsets.symmetric(horizontal: SgTokens.space[2]),
          decoration: BoxDecoration(
            color: pressed ? theme.s3 : Colors.transparent,
            borderRadius: BorderRadius.circular(SgTokens.radius['button']!),
          ),
          child: Row(
            children: [
              SgIcon(icon, size: SgTokens.space[5], color: color),
              SizedBox(width: SgTokens.space[2]),
              Expanded(
                child: SgBidiText(
                  label,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: color),
                  direction: Directionality.of(context),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openReactionPicker(SgTimelineEntry entry) async {
    final emoji = await showSgReactionPickerSheet(
      context,
      chosenEmoji: entry.myReactions.isEmpty ? null : entry.myReactions.first,
      recents: List<String>.unmodifiable(_recentReactions),
    );
    if (emoji == null || !mounted) return;
    setState(() {
      _recentReactions.remove(emoji);
      _recentReactions.insert(0, emoji);
      if (_recentReactions.length > 6) _recentReactions.removeLast();
    });
    unawaited(_controller.toggleReaction(entry.id, emoji));
  }

  void _sendFromComposer(String text) {
    unawaited(_controller.send(text));
    _composer.clear();
    _controller.onTextChanged('');
  }

  void _applyMention(String username) {
    final next = _controller.applyMention(_composer.text, username);
    _composer.text = next;
    _composer.selection = TextSelection.collapsed(offset: next.length);
    _controller.onTextChanged(next);
    unawaited(_controller.recordMention(username));
  }

  Widget _mentionBar(SgLocalizations l10n) {
    final suggestions = _controller.mentionSuggestions;
    if (_controller.mentionQuery == null || suggestions.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = SgTheme.of(context);
    return Semantics(
      label: l10n.chatMentionLabel,
      container: true,
      child: Container(
        key: const ValueKey('sg-chat-mentions'),
        width: double.infinity,
        color: theme.s1,
        padding: EdgeInsets.symmetric(
          horizontal: SgTokens.space[2],
          vertical: SgTokens.space[1],
        ),
        child: Wrap(
          spacing: SgTokens.space[1],
          runSpacing: SgTokens.space[1],
          children: [
            for (final name in suggestions)
              SgChip(
                key: ValueKey('sg-mention-$name'),
                label: '@$name',
                variant: SgChipVariant.suggestion,
                onPressed: () => _applyMention(name),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final status = _controller.status;
        final entries = _controller.timeline;
        final replyTarget = _controller.replyTarget;
        final editingTarget = _controller.editingTarget;
        final editing = _controller.editingId != null;
        Widget content;
        if (status == SgChatStatus.loading) {
          content = const _ChatLoading();
        } else if (status == SgChatStatus.error) {
          content = _ChatStatePanel(
            key: const ValueKey('sg-chat-error'),
            title: l10n.chatError,
            actionLabel: l10n.chatRetry,
            onAction: () => unawaited(_controller.load()),
          );
        } else if (status == SgChatStatus.offline) {
          content = _ChatStatePanel(
            key: const ValueKey('sg-chat-offline'),
            title: l10n.chatOffline,
            actionLabel: l10n.chatRetry,
            onAction: () => unawaited(_controller.load()),
          );
        } else if (status == SgChatStatus.permissionDenied) {
          content = _ChatStatePanel(
            key: const ValueKey('sg-chat-permission'),
            title: l10n.chatPermissionDenied,
          );
        } else {
          content = Column(
            children: [
              if (_controller.offline)
                Padding(
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  child: SgBanner(
                    key: const ValueKey('sg-chat-offline-banner'),
                    variant: SgBannerVariant.warning,
                    message: l10n.chatOffline,
                    actionLabel: l10n.chatRetry,
                    onAction: () => unawaited(_controller.retryNow()),
                  ),
                ),
              if (_controller.permissionDenied)
                Padding(
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  child: SgBanner(
                    key: const ValueKey('sg-chat-permission-banner'),
                    variant: SgBannerVariant.warning,
                    message: l10n.chatPermissionDenied,
                  ),
                ),
              Expanded(
                child: entries.isEmpty
                    ? Center(
                        child: Padding(
                          padding: EdgeInsets.all(SgTokens.space[4]),
                          child: SgEmptyState(
                            key: const ValueKey('sg-chat-empty'),
                            variant: SgEmptyStateVariant.chat,
                            title: l10n.chatEmptyTitle,
                            message: l10n.chatEmptyBody,
                          ),
                        ),
                      )
                    : NotificationListener<ScrollNotification>(
                        onNotification: (notification) {
                          if (notification.metrics.pixels <= 120) {
                            unawaited(_controller.loadOlder());
                          }
                          return false;
                        },
                        child: ListView.builder(
                          key: const ValueKey('sg-chat-messages'),
                          padding: EdgeInsets.all(SgTokens.space[2]),
                          itemCount:
                              entries.length +
                              (_controller.hasOlder || _controller.loadingOlder
                                  ? 1
                                  : 0),
                          itemBuilder: (context, index) {
                            final older = _controller.hasOlder ||
                                _controller.loadingOlder;
                            if (older && index == 0) {
                              return Padding(
                                key: const ValueKey('sg-chat-older'),
                                padding: EdgeInsets.all(SgTokens.space[2]),
                                child: const SgSkeleton(
                                  variant: SgSkeletonVariant.listRow,
                                ),
                              );
                            }
                            final entry = entries[index - (older ? 1 : 0)];
                            return _MessageBubble(
                              key: ValueKey('sg-message-${entry.id}'),
                              entry: entry,
                              controller: _controller,
                              l10n: l10n,
                              onOpenMenu: () => _openMessageMenu(entry),
                              onDoubleTap: () => _openReactionPicker(entry),
                            );
                          },
                        ),
                      ),
              ),
              _mentionBar(l10n),
              SgComposer(
                key: const ValueKey('sg-chat-composer'),
                variant: editing
                    ? SgComposerVariant.edit
                    : replyTarget != null
                    ? SgComposerVariant.reply
                    : SgComposerVariant.text,
                controller: _composer,
                hintText: l10n.chatInputHint,
                sendLabel: l10n.chatSendLabel,
                onSend: _sendFromComposer,
                onChanged: _controller.onTextChanged,
                contextLabel: editing
                    ? l10n.chatEditLabel
                    : l10n.chatReplyLabel,
                contextText: editing
                    ? (editingTarget?.text ?? '')
                    : (replyTarget?.text ?? ''),
                cancelLabel: l10n.chatCancelLabel,
                onCancel: editing
                    ? _controller.cancelEdit
                    : _controller.cancelReply,
                undoProgress: _controller.isUndoing
                    ? _controller.undoProgress
                    : null,
                onUndo: _controller.isUndoing
                    ? () => unawaited(_controller.undoSend())
                    : null,
                undoLabel: l10n.chatUndoLabel,
              ),
            ],
          );
        }
        return _ChatScaffold(
          chatId: widget.chatId,
          waitingCount: _controller.waitingCount,
          onQueue: () => unawaited(_openQueue()),
          onSettings: () => unawaited(_openSettings()),
          child: content,
        );
      },
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    super.key,
    required this.entry,
    required this.controller,
    required this.l10n,
    required this.onOpenMenu,
    required this.onDoubleTap,
  });

  final SgTimelineEntry entry;
  final SgChatController controller;
  final SgLocalizations l10n;
  final VoidCallback onOpenMenu;
  final VoidCallback onDoubleTap;

  String _timeLabel(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final time = TimeOfDay.fromDateTime(
      DateTime.fromMillisecondsSinceEpoch(entry.timeMs),
    );
    return localizations.formatTimeOfDay(
      time,
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
  }

  (String, String) _stateVisual() {
    if (entry.state == SgMessageState.undo) {
      return ('clock-countdown', l10n.chatStatusUndo);
    }
    return switch (entry.state) {
      SgMessageState.pending => ('clock-countdown', l10n.chatStatusPending),
      SgMessageState.sent => ('seal-check', l10n.chatStatusSent),
      SgMessageState.delivered => ('cloud-check', l10n.chatStatusDelivered),
      SgMessageState.read => ('list-checks', l10n.chatStatusRead),
      SgMessageState.failed => ('shield-warning', l10n.chatStatusFailed),
      SgMessageState.cancelled => ('shield-warning', l10n.chatStatusCancelled),
      SgMessageState.undo => ('clock-countdown', l10n.chatStatusUndo),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final outgoing = entry.direction == SgMessageDirection.outgoing;
    final bubbleKind = entry.isTombstone
        ? SgChatBubbleKind.system
        : outgoing
        ? SgChatBubbleKind.outgoing
        : SgChatBubbleKind.incoming;
    final text = entry.isTombstone ? l10n.chatMessageDeleted : entry.text;
    final status = _stateVisual();
    final reactions = entry.reactions.entries.toList(growable: false);
    return Padding(
      padding: EdgeInsets.only(bottom: SgTokens.space[2]),
      child: Column(
        crossAxisAlignment: outgoing
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          if (entry.replyPreview != null)
            Container(
              key: ValueKey('sg-message-reply-${entry.id}'),
              margin: EdgeInsets.only(bottom: SgTokens.space[0]),
              padding: EdgeInsets.symmetric(
                horizontal: SgTokens.space[2],
                vertical: SgTokens.space[1],
              ),
              decoration: BoxDecoration(
                color: theme.s1,
                borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
                border: BorderDirectional(
                  start: BorderSide(
                    color: theme.accentFill,
                    width: SgTokens.component.composerContextBar,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SgBidiText(
                    l10n.chatReplyLabel,
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(color: theme.accentFill),
                  ),
                  SgBidiText(
                    entry.replyPreview!,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: theme.text2),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    direction: Directionality.of(context),
                  ),
                ],
              ),
            ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onDoubleTap: onDoubleTap,
            onLongPress: onOpenMenu,
            child: SgChatBubble(
              text: text,
              time: _timeLabel(context),
              kind: bubbleKind,
              semanticLabel: text,
            ),
          ),
          if (entry.edited && !entry.isTombstone)
            Padding(
              padding: EdgeInsets.only(top: SgTokens.space[0] / 2),
              child: SgBidiText(
                l10n.chatMessageEdited,
                key: ValueKey('sg-message-edited-${entry.id}'),
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: theme.text2),
                direction: Directionality.of(context),
              ),
            ),
          if (outgoing && !entry.isTombstone)
            Padding(
              padding: EdgeInsets.only(top: SgTokens.space[0] / 2),
              child: Row(
                key: ValueKey('sg-message-status-${entry.id}'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  SgIcon(
                    status.$1,
                    size: SgTokens.component.bubbleIcon,
                    color: entry.state == SgMessageState.failed ||
                            entry.state == SgMessageState.cancelled
                        ? theme.danger
                        : theme.text2,
                  ),
                  SizedBox(width: SgTokens.space[0] / 2),
                  SgBidiText(
                    status.$2,
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(color: theme.text2),
                    direction: Directionality.of(context),
                  ),
                ],
              ),
            ),
          if (entry.isTombstone)
            SgGhostButton(
              key: ValueKey('sg-message-tombstone-hide-${entry.id}'),
              label: l10n.chatHideTombstone,
              onPressed: () => unawaited(controller.hideTombstone(entry)),
            ),
          if (reactions.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: SgTokens.space[0]),
              child: Wrap(
                spacing: SgTokens.space[0],
                children: [
                  for (final reaction in reactions)
                    SgChip(
                      key: ValueKey(
                        'sg-reaction-chip-${entry.id}-${reaction.key}',
                      ),
                      label: '${reaction.key} ${reaction.value}',
                      variant: SgChipVariant.filter,
                      selected: entry.myReactions.contains(reaction.key),
                      onSelected: (_) => unawaited(
                        controller.toggleReaction(entry.id, reaction.key),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
