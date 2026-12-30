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
// SG:MSG-05 — restores draft text, cursor, selection and reply target and saves drafts.
// SG:MSG-06 — single receipt glyph with a long-press delivery and read timeline.
// SG:MSG-07 — typing indicator with names and animated dots.
// SG:MSG-08 — link preview card with a collapsed card for unsafe links.
// SG:MSG-33 — recording and choosing-media activity indicators.
// SG:MSG-37 — peer local time and quiet-hours hint in the header.
// SG:ORG-03 — long-press menu stars and unstars a message.
// SG:ORG-06 — stacked pinned bar with tap-to-cycle and a full pinned list sheet.
// SG:PER-01 — persona strip in the composer header with colour rings and a speaking-as label.
// SG:SCR-025 — chat screen at /chats/{chatId}.
// SG:SCR-026 — message long-press menu sheet.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_conversation_settings.dart';
import '../../../data/sg_link_preview.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../data/sg_organisation_models.dart';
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
import '../application/sg_organisation_controller.dart';
import 'chat_list_widgets.dart';
import 'reaction_picker_sheet.dart';

class SgChatScreen extends ConsumerStatefulWidget {
  const SgChatScreen({
    super.key,
    required this.chatId,
    this.controller,
    this.organisationController,
  });

  final String chatId;
  final SgChatController? controller;
  final SgOrganisationController? organisationController;

  @override
  ConsumerState<SgChatScreen> createState() => _SgChatScreenState();
}

class _SgChatScreenState extends ConsumerState<SgChatScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final explicitOrg = widget.organisationController;
    final orgAsync = explicitOrg == null && widget.controller == null
        ? ref.watch(sgOrganisationControllerProvider('chatAddons:${widget.chatId}'))
        : null;
    final org = explicitOrg ?? orgAsync?.asData?.value;
    if (widget.controller != null) {
      return _ChatBody(
        chatId: widget.chatId,
        controller: widget.controller!,
        organisation: org,
      );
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
        return _ChatBody(
          chatId: widget.chatId,
          controller: controller,
          organisation: org,
        );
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
    this.peerTime,
    this.quietHint,
  });

  final String chatId;
  final int waitingCount;
  final VoidCallback? onQueue;
  final VoidCallback? onSettings;
  final Widget child;
  final String? peerTime;
  final String? quietHint;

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
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SgBidiText(
              chatId,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: theme.text,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (peerTime != null)
              SgBidiText(
                peerTime!,
                key: const ValueKey('sg-chat-local-time'),
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: theme.text2),
                direction: Directionality.of(context),
              ),
            if (quietHint != null)
              SgBidiText(
                quietHint!,
                key: const ValueKey('sg-chat-quiet-hours'),
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: theme.accentFill),
                direction: Directionality.of(context),
              ),
          ],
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
  const _ChatBody({
    required this.chatId,
    required this.controller,
    this.organisation,
  });

  final String chatId;
  final SgChatController controller;
  final SgOrganisationController? organisation;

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
    widget.organisation?.addListener(_onOrgChanged);
    _syncPersona();
    _lastEditingId = _controller.editingId;
    final draft = _controller.draftText;
    if (draft.isNotEmpty) {
      _composer.text = draft;
      final length = draft.length;
      final base = _controller.draftSelectionBase.clamp(0, length);
      final extent = _controller.draftSelectionExtent.clamp(0, length);
      final cursor = _controller.draftCursorOffset.clamp(0, length);
      _composer.selection = base != extent
          ? TextSelection(baseOffset: base, extentOffset: extent)
          : TextSelection.collapsed(offset: cursor);
    }
  }

  /// Saves the draft with cursor/selection and sends throttled typing.
  void _onComposerChanged(String text) {
    _controller.onTextChanged(text);
    final selection = _composer.selection;
    unawaited(
      _controller.onDraftChanged(
        text: text,
        cursorOffset: selection.extentOffset.clamp(0, text.length),
        selectionBase: selection.baseOffset.clamp(0, text.length),
        selectionExtent: selection.extentOffset.clamp(0, text.length),
      ),
    );
    unawaited(_controller.notifyTyping());
    unawaited(_controller.refreshPreviewFor(text));
  }

  @override
  void didUpdateWidget(covariant _ChatBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.organisation != widget.organisation) {
      oldWidget.organisation?.removeListener(_onOrgChanged);
      widget.organisation?.addListener(_onOrgChanged);
      _syncPersona();
    }
  }

  void _syncPersona() {
    final persona = widget.organisation?.personaForChat(widget.chatId);
    _controller.sendingPersonaId = persona?.id;
  }

  void _onOrgChanged() {
    if (!mounted) return;
    _syncPersona();
    setState(() {});
  }

  @override
  void dispose() {
    widget.organisation?.removeListener(_onOrgChanged);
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
          child: SingleChildScrollView(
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
                SgToggle(
                  key: const ValueKey('sg-chat-link-preview-toggle'),
                  value: _controller.linkPreviewsEnabled,
                  explanation: l10n.stb08Label,
                  semanticLabel: l10n.stb08Label,
                  onChanged: (value) => unawaited(
                    _controller.setConversationFlag(
                      SgConversationKey.linkPreviews,
                      value,
                    ),
                  ),
                ),
                SgToggle(
                  key: const ValueKey('sg-chat-receipts-toggle'),
                  value: _controller.readReceiptsEnabled,
                  explanation: l10n.stb06Label,
                  semanticLabel: l10n.stb06Label,
                  onChanged: (value) => unawaited(
                    _controller.setConversationFlag(
                      SgConversationKey.readReceipts,
                      value,
                    ),
                  ),
                ),
                SgToggle(
                  key: const ValueKey('sg-chat-typing-toggle'),
                  value: _controller.typingEnabled,
                  explanation: l10n.stb07Label,
                  semanticLabel: l10n.stb07Label,
                  onChanged: (value) => unawaited(
                    _controller.setConversationFlag(
                      SgConversationKey.typing,
                      value,
                    ),
                  ),
                ),
                SgToggle(
                  key: const ValueKey('sg-chat-activity-recording-toggle'),
                  value: _controller.activityRecordingEnabled,
                  explanation: l10n.stb25Recording,
                  semanticLabel: l10n.stb25Recording,
                  onChanged: (value) => unawaited(
                    _controller.setConversationFlag(
                      SgConversationKey.activityRecording,
                      value,
                    ),
                  ),
                ),
                SgToggle(
                  key: const ValueKey('sg-chat-activity-media-toggle'),
                  value: _controller.activityChoosingMediaEnabled,
                  explanation: l10n.stb25ChoosingMedia,
                  semanticLabel: l10n.stb25ChoosingMedia,
                  onChanged: (value) => unawaited(
                    _controller.setConversationFlag(
                      SgConversationKey.activityChoosingMedia,
                      value,
                    ),
                  ),
                ),
                SgToggle(
                  key: const ValueKey('sg-chat-local-time-toggle'),
                  value: _controller.localTimeEnabled,
                  explanation: l10n.ste42Label,
                  semanticLabel: l10n.ste42Label,
                  onChanged: (value) => unawaited(
                    _controller.setConversationFlag(
                      SgConversationKey.localTime,
                      value,
                    ),
                  ),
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
                SizedBox(height: SgTokens.space[2]),
                Row(
                  children: [
                    Expanded(
                      child: SgTonalButton(
                        key: const ValueKey('sg-chat-open-info'),
                        label: l10n.chatInfoTitle,
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          unawaited(
                            Navigator.of(context).pushNamed(
                              '/chats/${Uri.encodeComponent(widget.chatId)}/info',
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(width: SgTokens.space[1]),
                    Expanded(
                      child: SgTonalButton(
                        key: const ValueKey('sg-chat-open-media'),
                        label: l10n.chatMediaTitle,
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          unawaited(
                            Navigator.of(context).pushNamed(
                              '/chats/${Uri.encodeComponent(widget.chatId)}/media',
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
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
    final org = widget.organisation;
    final starred = org == null ? false : await org.isStarredMessage(entry.id);
    final pinned = org == null ? false : await org.isPinnedMessage(entry.id);
    if (!mounted) return;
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
              if (org != null)
                _menuItem(
                  keyName: 'sg-chat-menu-star',
                  icon: 'star',
                  label: starred ? l10n.chatMenuUnstar : l10n.chatMenuStar,
                  color: theme.text,
                  onTap: () => Navigator.of(sheetContext).pop('star'),
                ),
              if (org != null)
                _menuItem(
                  keyName: 'sg-chat-menu-pin',
                  icon: 'push-pin',
                  label: pinned ? l10n.chatMenuUnpin : l10n.chatMenuPin,
                  color: theme.text,
                  onTap: () => Navigator.of(sheetContext).pop('pin'),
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
      case 'star':
        unawaited(org!.setStarred(entry.id, !starred, reload: false));
      case 'pin':
        unawaited(org!.setPinned(widget.chatId, entry.id, !pinned));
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

  Future<void> _showReceiptTimeline(SgTimelineEntry entry) async {
    final l10n = SgLocalizations.of(context);
    String timeLabel(int? ms) {
      if (ms == null) return l10n.receiptNotYet;
      final time = TimeOfDay.fromDateTime(
        DateTime.fromMillisecondsSinceEpoch(ms),
      );
      return MaterialLocalizations.of(context).formatTimeOfDay(
        time,
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
      );
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SgBottomSheet(
        title: l10n.receiptTimelineTitle,
        onClose: () => Navigator.of(sheetContext).pop(),
        closeLabel: l10n.chatMenuClose,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            SgTokens.space[3],
            0,
            SgTokens.space[3],
            SgTokens.space[3],
          ),
          child: Column(
            key: const ValueKey('sg-receipt-timeline'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _receiptRow(
                keyName: 'sg-receipt-sent',
                label: l10n.receiptSent,
                time: timeLabel(entry.timeMs),
              ),
              _receiptRow(
                keyName: 'sg-receipt-delivered',
                label: l10n.receiptDelivered,
                time: timeLabel(entry.deliveredAtMs),
              ),
              _receiptRow(
                keyName: 'sg-receipt-read',
                label: l10n.receiptRead,
                time: timeLabel(entry.readAtMs),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _receiptRow({
    required String keyName,
    required String label,
    required String time,
  }) {
    final theme = SgTheme.of(context);
    return Padding(
      key: ValueKey(keyName),
      padding: EdgeInsets.symmetric(vertical: SgTokens.space[1]),
      child: Row(
        children: [
          Expanded(
            child: SgBidiText(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: theme.text),
              direction: Directionality.of(context),
            ),
          ),
          SgBidiText(
            time,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: theme.text2),
          ),
        ],
      ),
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
    unawaited(
      _controller.onDraftChanged(
        text: next,
        cursorOffset: next.length,
        selectionBase: next.length,
        selectionExtent: next.length,
      ),
    );
    unawaited(_controller.recordMention(username));
  }

  /// Stacked pinned bar: tap cycles, list button opens every pinned message. SG:ORG-06
  Widget _pinnedBar(SgLocalizations l10n, SgOrganisationController org) {
    final theme = SgTheme.of(context);
    final current = org.pinned[org.pinnedCycleIndex % org.pinned.length];
    return Container(
      key: const ValueKey('sg-chat-pinned-bar'),
      width: double.infinity,
      color: theme.s2,
      padding: EdgeInsets.symmetric(horizontal: SgTokens.space[2]),
      child: Row(
        children: [
          SgIcon('push-pin', size: SgTokens.space[5], color: theme.accentFill),
          SizedBox(width: SgTokens.space[1]),
          Expanded(
            child: SgPressable(
              key: const ValueKey('sg-pinned-cycle'),
              onTap: () {
                org.cyclePinned();
                setState(() {});
              },
              semanticLabel: l10n.pinnedCount(org.pinned.length),
              builder: (context, state) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SgBidiText(
                    l10n.pinnedCount(org.pinned.length),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: theme.accentFill,
                    ),
                  ),
                  SgBidiText(
                    current.body,
                    key: const ValueKey('sg-pinned-current'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: theme.text),
                  ),
                ],
              ),
            ),
          ),
          SgPressable(
            key: const ValueKey('sg-pinned-list-button'),
            onTap: () => unawaited(_openPinnedList(org)),
            semanticLabel: l10n.pinnedListTitle,
            minWidth: SgTokens.target.min,
            minHeight: SgTokens.target.min,
            builder: (context, state) => SgIcon(
              'list-checks',
              size: SgTokens.space[5],
              color: theme.text,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPinnedList(SgOrganisationController org) async {
    final l10n = SgLocalizations.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SgBottomSheet(
        title: l10n.pinnedListTitle,
        onClose: () => Navigator.of(sheetContext).pop(),
        closeLabel: l10n.chatMenuClose,
        child: ListenableBuilder(
          listenable: org,
          builder: (context, _) => Padding(
            padding: EdgeInsets.fromLTRB(
              SgTokens.space[3],
              0,
              SgTokens.space[3],
              SgTokens.space[3],
            ),
            child: Column(
              key: const ValueKey('sg-pinned-sheet'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in org.pinned)
                  Row(
                    key: ValueKey('sg-pinned-row-${item.messageId}'),
                    children: [
                      Expanded(
                        child: SgBidiText(
                          item.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: SgTheme.of(context).text),
                        ),
                      ),
                      SgTonalButton(
                        key: ValueKey('sg-pinned-unpin-${item.messageId}'),
                        label: l10n.pinnedUnpin,
                        onPressed: () => unawaited(
                          org.setPinned(widget.chatId, item.messageId, false),
                        ),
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

  /// Persona strip in the composer header with colour rings. SG:PER-01
  Widget _personaStrip(SgLocalizations l10n, SgOrganisationController org) {
    final theme = SgTheme.of(context);
    final active = org.personaForChat(widget.chatId);
    return Container(
      key: const ValueKey('sg-persona-strip'),
      width: double.infinity,
      color: theme.s1,
      padding: EdgeInsets.symmetric(
        horizontal: SgTokens.space[2],
        vertical: SgTokens.space[0],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SgBidiText(
            active == null
                ? l10n.personaSpeakingAsSelf
                : l10n.personaSpeakingAs(active.name),
            key: const ValueKey('sg-persona-speaking-as'),
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: theme.text2),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _personaOption(
                  keyName: 'sg-persona-option-default',
                  label: l10n.personaSelf,
                  initial: 'Y',
                  color: theme.text2,
                  selected: active == null,
                  onTap: () => unawaited(_selectPersona(org, null)),
                ),
                for (final persona in org.personas)
                  _personaOption(
                    keyName: 'sg-persona-option-${persona.id}',
                    label: persona.name,
                    initial: persona.name.trim().isEmpty
                        ? '?'
                        : String.fromCharCode(
                            persona.name.trim().runes.first,
                          ),
                    color: sgLabelColor(theme, persona.ringColor),
                    selected: active?.id == persona.id,
                    onTap: () => unawaited(_selectPersona(org, persona)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _personaOption({
    required String keyName,
    required String label,
    required String initial,
    required Color color,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final theme = SgTheme.of(context);
    return SgPressable(
      key: ValueKey(keyName),
      onTap: onTap,
      semanticLabel: label,
      semanticSelected: selected,
      borderRadius: BorderRadius.circular(SgTokens.radius['button']!),
      builder: (context, state) => Padding(
        padding: EdgeInsets.symmetric(horizontal: SgTokens.space[1]),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: SgTokens.space[6],
              height: SgTokens.space[6],
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.s2,
                border: Border.all(
                  color: color,
                  width: selected ? 3 : 1.5,
                ),
              ),
              child: SgBidiText(
                initial,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: theme.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SizedBox(width: SgTokens.space[0]),
            SgBidiText(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: selected ? theme.text : theme.text2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectPersona(
    SgOrganisationController org,
    SgPersona? persona,
  ) async {
    await org.assignPersona(widget.chatId, persona?.id);
    _controller.sendingPersonaId = persona?.id;
    if (mounted) setState(() {});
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

  Widget _typingOrActivity(SgLocalizations l10n) {
    final nowMs = _controller.clockMs();
    final names = _controller.typingNamesAt(nowMs);
    if (names.isNotEmpty) {
      final label = names.length == 1
          ? l10n.typingOne(names.first)
          : l10n.typingMany(names[0], names[1]);
      return SgTypingIndicator(
        key: const ValueKey('sg-chat-typing'),
        label: label,
      );
    }
    final kind = _controller.activityKindAt(nowMs);
    if (kind == null) return const SizedBox.shrink();
    final recursive = kind == 'recording';
    return Padding(
      key: const ValueKey('sg-chat-activity'),
      padding: EdgeInsets.symmetric(
        horizontal: SgTokens.space[2],
        vertical: SgTokens.space[0],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SgIcon(
            recursive ? 'microphone' : 'image',
            size: SgTokens.space[4],
            color: SgTheme.of(context).text2,
          ),
          SizedBox(width: SgTokens.space[1]),
          SgBidiText(
            recursive ? l10n.activityRecording : l10n.activityChoosingMedia,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: SgTheme.of(context).text2),
            direction: Directionality.of(context),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final nowMs = _controller.clockMs();
        final peerTime = _controller.peerLocalTimeLabel(
          nowMs,
          use24h: MediaQuery.alwaysUse24HourFormatOf(context),
        );
        final quietHint = _controller.peerQuietNow(nowMs)
            ? l10n.peerQuietHours
            : null;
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
              if (widget.organisation != null &&
                  widget.organisation!.pinned.isNotEmpty)
                _pinnedBar(l10n, widget.organisation!),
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
                              (_controller.loadingOlder ? 1 : 0),
                          itemBuilder: (context, index) {
                            final older = _controller.loadingOlder;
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
                              showReceipts: _controller.showReceipts,
                              onOpenMenu: () => _openMessageMenu(entry),
                              onDoubleTap: () => _openReactionPicker(entry),
                              onReceiptLongPress: () =>
                                  _showReceiptTimeline(entry),
                            );
                          },
                        ),
                      ),
              ),
              if (widget.organisation != null &&
                  widget.organisation!.personas.isNotEmpty)
                _personaStrip(l10n, widget.organisation!),
              _mentionBar(l10n),
              if (_controller.linkPreview != null &&
                  _controller.linkPreviewsEnabled)
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: SgTokens.space[2],
                    vertical: SgTokens.space[1],
                  ),
                  child: SgLinkPreviewCard(
                    key: const ValueKey('sg-link-preview'),
                    preview: _controller.linkPreview!,
                    l10n: l10n,
                  ),
                ),
              _typingOrActivity(l10n),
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
                onChanged: _onComposerChanged,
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
          peerTime: peerTime == null
              ? null
              : l10n.peerLocalTimeLabel(peerTime),
          quietHint: quietHint,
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
    required this.showReceipts,
    required this.onOpenMenu,
    required this.onDoubleTap,
    required this.onReceiptLongPress,
  });

  final SgTimelineEntry entry;
  final SgChatController controller;
  final SgLocalizations l10n;
  final bool showReceipts;
  final VoidCallback onOpenMenu;
  final VoidCallback onDoubleTap;
  final VoidCallback onReceiptLongPress;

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

  /// One compact receipt glyph for delivered/read; failed and waiting states
  /// keep their icon and label. SG:MSG-06
  Widget _receiptGlyph(
    BuildContext context,
    SgTokenTheme theme,
    (String, String) status,
  ) {
    final compact =
        entry.state == SgMessageState.sent ||
        entry.state == SgMessageState.delivered ||
        entry.state == SgMessageState.read;
    if (!compact) {
      return Row(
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
      );
    }
    return Semantics(
      label: status.$2,
      child: GestureDetector(
        key: ValueKey('sg-message-receipt-${entry.id}'),
        behavior: HitTestBehavior.opaque,
        onLongPress: onReceiptLongPress,
        child: SgIcon(
          status.$1,
          size: SgTokens.component.bubbleIcon,
          color: theme.text2,
        ),
      ),
    );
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
          if (outgoing &&
              !entry.isTombstone &&
              !(!showReceipts &&
                  (entry.state == SgMessageState.delivered ||
                      entry.state == SgMessageState.read)))
            Padding(
              padding: EdgeInsets.only(top: SgTokens.space[0] / 2),
              child: _receiptGlyph(context, theme, status),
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

/// Typing indicator with two animated dots and the sender name. SG:MSG-07
class SgTypingIndicator extends StatelessWidget {
  const SgTypingIndicator({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: SgTokens.space[2],
        vertical: SgTokens.space[0],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var index = 0; index < 2; index++)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: SgTokens.space[0] / 2),
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.3, end: 1.0),
                duration: Duration(milliseconds: 300 + index * 150),
                builder: (context, value, child) => Opacity(
                  opacity: value,
                  child: Container(
                    width: SgTokens.space[1],
                    height: SgTokens.space[1],
                    decoration: BoxDecoration(
                      color: theme.accentFill,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
          SizedBox(width: SgTokens.space[1]),
          Flexible(
            child: SgBidiText(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: theme.text2),
              direction: Directionality.of(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// Link preview card; unsafe links start collapsed and expand on tap.
/// SG:MSG-08
class SgLinkPreviewCard extends StatefulWidget {
  const SgLinkPreviewCard({
    super.key,
    required this.preview,
    required this.l10n,
  });

  final SgLinkPreview preview;
  final SgLocalizations l10n;

  @override
  State<SgLinkPreviewCard> createState() => _SgLinkPreviewCardState();
}

class _SgLinkPreviewCardState extends State<SgLinkPreviewCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final preview = widget.preview;
    final l10n = widget.l10n;
    final unsafe = !preview.safe;
    final collapsed = unsafe && !_expanded;
    return Container(
      key: ValueKey(unsafe ? 'sg-link-preview-unsafe' : 'sg-link-preview-safe'),
      padding: EdgeInsets.all(SgTokens.space[2]),
      decoration: BoxDecoration(
        color: theme.s1,
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
        border: Border.all(color: theme.line),
      ),
      child: collapsed
          ? Row(
              children: [
                SgIcon(
                  'shield-warning',
                  size: SgTokens.space[4],
                  color: theme.danger,
                ),
                SizedBox(width: SgTokens.space[1]),
                Expanded(
                  child: SgBidiText(
                    l10n.linkPreviewUnsafe,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: theme.text2),
                    direction: Directionality.of(context),
                  ),
                ),
                SgGhostButton(
                  key: const ValueKey('sg-link-preview-expand'),
                  label: l10n.linkPreviewShow,
                  onPressed: () => setState(() => _expanded = true),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (preview.title.isNotEmpty)
                  SgBidiText(
                    preview.title,
                    style: Theme.of(
                      context,
                    ).textTheme.labelMedium?.copyWith(color: theme.text),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    direction: Directionality.of(context),
                  ),
                if (preview.description.isNotEmpty)
                  SgBidiText(
                    preview.description,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: theme.text2),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    direction: Directionality.of(context),
                  ),
                if (preview.host.isNotEmpty)
                  SgBidiText(
                    preview.host,
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: theme.accentFill),
                    direction: Directionality.of(context),
                  ),
              ],
            ),
    );
  }
}
