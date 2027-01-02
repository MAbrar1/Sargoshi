// @summary Shared chat list widgets for P07A-S02: label colours, density preview, chat row with swipe and actions menu, mute presets, folder chips and state panels.
// SG:PRF-04 — dense virtualised chat rows for the chat list.
// SG:ORG-13 — Compact, Comfortable and Cards row layouts and the live preview.
// SG:ORG-01 — pin, mute preset, archive and unarchive actions with accessible alternatives.
// SG:ORG-02 — folder chips with unread counts and folder assignment.
// SG:ORG-05 — swipe action row with first-use preview and the accessible actions menu.
// SG:ORG-07 — unread dot colour follows the chat label colour.
// SG:STF-03 — mute presets from settings.csv.
// SG:MSG-05 — draft badge and draft preview in the chat list.
// SG:MSG-19 — contact card preview marker.
// SG:ORG-08 — small label dots on each row and the many-label picker with inline creation.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_chat_list_models.dart';
import '../../../data/sg_chat_management.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_chat_list_controller.dart';
import '../application/sg_chat_management_controller.dart';
import 'organisation_widgets.dart';

/// Maps a label colour id to a theme colour. SG:ORG-02 SG:ORG-07
Color sgLabelColor(SgTokenTheme theme, String? id) {
  return switch (id) {
    'info' => theme.info,
    'success' => theme.success,
    'warning' => theme.warning,
    'danger' => theme.danger,
    'vault' => theme.vault,
    _ => theme.accentFill,
  };
}

String sgLabelColorName(SgLocalizations l10n, String id) {
  return switch (id) {
    'info' => l10n.labelColorInfo,
    'success' => l10n.labelColorSuccess,
    'warning' => l10n.labelColorWarning,
    'danger' => l10n.labelColorDanger,
    'vault' => l10n.labelColorVault,
    _ => l10n.labelColorAccent,
  };
}

String sgDensityName(SgLocalizations l10n, SgChatDensity density) {
  return switch (density) {
    SgChatDensity.compact => l10n.densityCompact,
    SgChatDensity.comfortable => l10n.densityComfortable,
    SgChatDensity.cards => l10n.densityCards,
  };
}

String sgMuteName(SgLocalizations l10n, SgMuteChoice choice) {
  return switch (choice) {
    SgMuteChoice.off => l10n.chatMuteOff,
    SgMuteChoice.oneHour => l10n.chatMuteOneHour,
    SgMuteChoice.eightHours => l10n.chatMuteEightHours,
    SgMuteChoice.oneWeek => l10n.chatMuteOneWeek,
    SgMuteChoice.always => l10n.chatMuteAlways,
    SgMuteChoice.untilRead => l10n.chatMuteUntilRead,
  };
}

String sgSwipeName(SgLocalizations l10n, SgSwipeAction action) {
  return switch (action) {
    SgSwipeAction.archive => l10n.swipeArchive,
    SgSwipeAction.pin => l10n.swipePin,
    SgSwipeAction.mute => l10n.swipeMute,
    SgSwipeAction.markUnread => l10n.swipeMarkUnread,
    SgSwipeAction.none => l10n.swipeNone,
  };
}

String sgFolderRuleName(SgLocalizations l10n, SgFolderRule rule) {
  return switch (rule) {
    SgFolderRule.manual => l10n.folderRuleManual,
    SgFolderRule.unread => l10n.folderRuleUnread,
    SgFolderRule.muted => l10n.folderRuleMuted,
    SgFolderRule.pinned => l10n.folderRulePinned,
    SgFolderRule.label => l10n.folderRuleLabel,
  };
}

/// State panel shared by the chat list, folders and archived screens.
class SgChatStatePanel extends StatelessWidget {
  const SgChatStatePanel({
    super.key,
    required this.title,
    this.body,
    this.icon = 'chat-circle-dots',
    this.actionLabel,
    this.onAction,
    this.actionKey,
  });

  final String title;
  final String? body;
  final String icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Key? actionKey;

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
              icon,
              size: SgTokens.component.emptyIconDefault,
              color: theme.accentFill,
              style: SgIconStyle.duotone,
            ),
            SizedBox(height: SgTokens.space[3]),
            SgBidiText(
              title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: theme.text),
              textAlign: TextAlign.center,
              direction: Directionality.of(context),
            ),
            if (body != null) ...[
              SizedBox(height: SgTokens.space[1]),
              SgBidiText(
                body!,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: theme.text2),
                textAlign: TextAlign.center,
                direction: Directionality.of(context),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: SgTokens.space[3]),
              SgTonalButton(
                key: actionKey,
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

/// Live preview of one chat row in the chosen density. SG:ORG-13
class SgDensityPreview extends StatelessWidget {
  const SgDensityPreview({super.key, required this.density});

  final SgChatDensity density;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final compact = density == SgChatDensity.compact;
    final cards = density == SgChatDensity.cards;
    final height = compact ? SgTokens.space[9] : SgTokens.space[10];
    final inner = Row(
      children: [
        Container(
          width: SgTokens.space[8],
          height: SgTokens.space[8],
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: theme.accentFill,
            shape: BoxShape.circle,
          ),
          child: Text(
            'S',
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: theme.accentInk),
          ),
        ),
        SizedBox(width: SgTokens.space[2]),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SgBidiText(
                'Sara Khan',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: theme.text),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (!compact)
                SgBidiText(
                  'Salam, how are you?',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: theme.text2),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
        Container(
          width: SgTokens.space[2],
          height: SgTokens.space[2],
          decoration: BoxDecoration(
            color: theme.accentFill,
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: height),
      child: Container(
        padding: EdgeInsets.all(SgTokens.space[2]),
        decoration: cards
            ? BoxDecoration(
                color: theme.s1,
                borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
                border: Border.all(color: theme.line),
              )
            : null,
        child: inner,
      ),
    );
  }
}

/// One chat row with swipe action, accessible menu and density layout.
/// SG:PRF-04 SG:ORG-01 SG:ORG-05 SG:ORG-07 SG:ORG-13
class SgChatRow extends StatelessWidget {
  const SgChatRow({
    super.key,
    required this.chat,
    required this.density,
    required this.nowMs,
    required this.onTap,
    required this.onLongPress,
    required this.onSwipe,
    required this.rightSwipe,
    required this.leftSwipe,
    this.pinHandle,
    this.actionLabel,
    this.actionKey,
    this.onAction,
    this.onPeek,
    this.peekLabel,
  });

  final SgChatSummary chat;
  final SgChatDensity density;
  final int nowMs;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final Future<void> Function(SgSwipeAction action) onSwipe;
  final SgSwipeAction rightSwipe;
  final SgSwipeAction leftSwipe;
  final Widget? pinHandle;
  final String? actionLabel;
  final Key? actionKey;
  final VoidCallback? onAction;

  /// Peek action when STB-24 is On. SG:MSG-34
  final VoidCallback? onPeek;
  final String? peekLabel;

  String _previewText(SgLocalizations l10n, SgChatSummary chat) {
    final preview = chat.lastPreview == sgContactPreviewMarker
        ? l10n.chatContactCard
        : chat.lastPreview == sgVoicePreviewMarker
        ? l10n.voiceNoteLabel
        : chat.lastPreview;
    if (chat.hasDraft) {
      return preview.isEmpty
          ? l10n.chatDraftBadge
          : l10n.chatDraftPreview(preview);
    }
    return preview;
  }

  String _timeLabel(BuildContext context) {
    if (chat.lastMessageAtMs <= 0) return '';
    final localizations = MaterialLocalizations.of(context);
    final time = TimeOfDay.fromDateTime(
      DateTime.fromMillisecondsSinceEpoch(chat.lastMessageAtMs),
    );
    return localizations.formatTimeOfDay(
      time,
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
  }

  Widget _swipeBackground(
    BuildContext context,
    SgSwipeAction action,
    AlignmentGeometry alignment,
  ) {
    final theme = SgTheme.of(context);
    final l10n = SgLocalizations.of(context);
    return Container(
      color: theme.s2,
      alignment: alignment,
      padding: EdgeInsets.symmetric(horizontal: SgTokens.space[3]),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SgIcon(action.icon, size: SgTokens.space[5], color: theme.accentFill),
          SizedBox(width: SgTokens.space[1]),
          SgBidiText(
            sgSwipeName(l10n, action),
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: theme.text),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final l10n = SgLocalizations.of(context);
    final compact = density == SgChatDensity.compact;
    final cards = density == SgChatDensity.cards;
    final muted = chat.isMutedAt(nowMs);
    final dotColor = sgLabelColor(theme, chat.labelColor);
    final titleStyle = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: theme.text, fontWeight: FontWeight.w600);
    final previewStyle = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: theme.text2);
    final minHeight = compact ? SgTokens.space[9] : SgTokens.space[10];
    final content = Container(
      constraints: BoxConstraints(minHeight: minHeight),
      padding: EdgeInsets.symmetric(
        horizontal: SgTokens.space[2],
        vertical: compact ? SgTokens.space[1] : SgTokens.space[2],
      ),
      decoration: cards
          ? BoxDecoration(
              color: theme.s1,
              borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
              border: Border.all(color: theme.line),
            )
          : null,
      child: Row(
        children: [
          Container(
            width: SgTokens.space[8],
            height: SgTokens.space[8],
            alignment: Alignment.center,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
            child: SgBidiText(
              chat.displayTitle.substring(0, 1).toUpperCase(),
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: theme.accentInk),
            ),
          ),
          SizedBox(width: SgTokens.space[2]),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (chat.isPinned) ...[
                      SgIcon(
                        'push-pin',
                        key: ValueKey('sg-chat-pin-${chat.chatId}'),
                        size: SgTokens.space[4],
                        color: theme.accentFill,
                      ),
                      SizedBox(width: SgTokens.space[0]),
                    ],
                    Expanded(
                      child: SgBidiText(
                        chat.displayTitle,
                        style: titleStyle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        direction: Directionality.of(context),
                      ),
                    ),
                    if (chat.labelColors.isNotEmpty)
                      Padding(
                        padding: EdgeInsets.only(left: SgTokens.space[1]),
                        child: SgLabelDots(
                          key: ValueKey('sg-chat-label-dots-${chat.chatId}'),
                          colors: chat.labelColors,
                        ),
                      ),
                    if (muted)
                      Padding(
                        padding: EdgeInsets.only(left: SgTokens.space[1]),
                        child: SgIcon(
                          'bell-slash',
                          key: ValueKey('sg-chat-mute-${chat.chatId}'),
                          size: SgTokens.space[4],
                          color: theme.text2,
                        ),
                      ),
                    if (chat.hasDraft)
                      Padding(
                        padding: EdgeInsets.only(left: SgTokens.space[1]),
                        child: SgBidiText(
                          l10n.chatDraftBadge,
                          key: ValueKey('sg-chat-draft-${chat.chatId}'),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: theme.accentFill,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    if (chat.isUnread)
                      Padding(
                        padding: EdgeInsets.only(left: SgTokens.space[1]),
                        child: Container(
                          key: ValueKey('sg-chat-unread-dot-${chat.chatId}'),
                          width: SgTokens.space[2],
                          height: SgTokens.space[2],
                          decoration: BoxDecoration(
                            color: dotColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                if (!compact && (chat.hasDraft || chat.lastPreview.isNotEmpty))
                  SgBidiText(
                    _previewText(l10n, chat),
                    key: ValueKey('sg-chat-preview-${chat.chatId}'),
                    style: previewStyle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    direction: Directionality.of(context),
                  ),
              ],
            ),
          ),
          SizedBox(width: SgTokens.space[1]),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SgBidiText(
                _timeLabel(context),
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: theme.text2),
              ),
              if (chat.unreadCount > 0)
                Container(
                  key: ValueKey('sg-chat-unread-count-${chat.chatId}'),
                  margin: EdgeInsets.only(top: SgTokens.space[0]),
                  padding: EdgeInsets.symmetric(
                    horizontal: SgTokens.space[1],
                    vertical: SgTokens.space[0] / 2,
                  ),
                  decoration: BoxDecoration(
                    color: theme.accentFill,
                    borderRadius: BorderRadius.circular(
                      SgTokens.radius['chip']!,
                    ),
                  ),
                  child: SgBidiText(
                    '${chat.unreadCount}',
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: theme.accentInk),
                  ),
                )
              else if (chat.markedUnread)
                Padding(
                  padding: EdgeInsets.only(top: SgTokens.space[0]),
                  child: SgIcon(
                    'chat-circle-dots',
                    key: ValueKey('sg-chat-marked-unread-${chat.chatId}'),
                    size: SgTokens.component.bubbleIcon,
                    color: dotColor,
                  ),
                ),
              if (onPeek != null)
                SgIconButton(
                  key: ValueKey('sg-chat-peek-${chat.chatId}'),
                  icon: 'binoculars',
                  semanticLabel: peekLabel ?? '',
                  onPressed: onPeek,
                ),
              ?pinHandle,
            ],
          ),
        ],
      ),
    );
    final interactive = SgPressable(
      key: ValueKey('sg-chat-row-${chat.chatId}'),
      onTap: onTap,
      onLongPress: onLongPress,
      semanticLabel:
          '${chat.displayTitle}${chat.isUnread ? ', ${l10n.chatsUnreadOnly}' : ''}',
      borderRadius: BorderRadius.circular(
        cards ? SgTokens.radius['card']! : SgTokens.radius['button']!,
      ),
      builder: (context, state) => content,
    );
    return Padding(
      padding: EdgeInsets.only(
        bottom: cards ? SgTokens.space[2] : SgTokens.space[0] / 2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Dismissible(
            key: ValueKey('sg-chat-swipe-${chat.chatId}'),
            direction: DismissDirection.horizontal,
            background: _swipeBackground(
              context,
              rightSwipe,
              AlignmentDirectional.centerStart,
            ),
            secondaryBackground: _swipeBackground(
              context,
              leftSwipe,
              AlignmentDirectional.centerEnd,
            ),
            confirmDismiss: (direction) async {
              final action = direction == DismissDirection.startToEnd
                  ? rightSwipe
                  : leftSwipe;
              await onSwipe(action);
              return false;
            },
            child: interactive,
          ),
          if (actionLabel != null && onAction != null)
            Padding(
              padding: EdgeInsets.only(top: SgTokens.space[0]),
              child: SgTonalButton(
                key: actionKey,
                label: actionLabel!,
                onPressed: onAction,
              ),
            ),
        ],
      ),
    );
  }
}

/// Shows the first-use swipe preview sheet. SG:ORG-05
Future<void> showSgSwipePreviewSheet(
  BuildContext context,
  SgChatListController controller,
) async {
  final l10n = SgLocalizations.of(context);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SgBottomSheet(
      title: l10n.swipePreviewTitle,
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
          key: const ValueKey('sg-swipe-preview'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SgBidiText(
              l10n.swipePreviewBody(
                sgSwipeName(l10n, controller.swipeMapping.startToEnd),
                sgSwipeName(l10n, controller.swipeMapping.endToStart),
              ),
              direction: Directionality.of(context),
            ),
            SizedBox(height: SgTokens.space[3]),
            SgTonalButton(
              key: const ValueKey('sg-swipe-preview-ok'),
              label: l10n.swipePreviewOk,
              onPressed: () {
                Navigator.of(sheetContext).pop();
                unawaited(controller.confirmSwipePreview());
              },
            ),
          ],
        ),
      ),
    ),
  );
}

/// Accessible actions menu for one chat row: the alternative to swiping.
/// SG:ORG-01 SG:ORG-02 SG:ORG-05 SG:ORG-07 STF-03
Future<void> showSgChatActionsSheet(
  BuildContext context,
  SgChatListController controller,
  SgChatSummary chat, {
  SgChatManagementController? management,
}) async {
  final l10n = SgLocalizations.of(context);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SgBottomSheet(
      title: l10n.chatActionsTitle,
      onClose: () => Navigator.of(sheetContext).pop(),
      closeLabel: l10n.chatMenuClose,
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            SgTokens.space[3],
            0,
            SgTokens.space[3],
            SgTokens.space[3],
          ),
          child: ListenableBuilder(
            listenable: management == null
                ? controller
                : Listenable.merge(<Listenable>[controller, management]),
            builder: (context, _) {
              final theme = SgTheme.of(context);
              final current = controller.allChats
                  .where((item) => item.chatId == chat.chatId)
                  .firstOrNull;
              final target = current ?? chat;
              final nowMs = DateTime.now().millisecondsSinceEpoch;
              final muted = target.isMutedAt(nowMs);
              final sectionStyle = Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: theme.text2);
              return Column(
                key: const ValueKey('sg-chat-actions'),
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: SgTokens.space[2],
                    runSpacing: SgTokens.space[2],
                    children: [
                      SgTonalButton(
                        key: const ValueKey('sg-chat-action-archive'),
                        label: target.archived
                            ? l10n.chatUnarchive
                            : l10n.chatArchive,
                        icon: 'archive',
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          unawaited(
                            controller.setArchived(target, !target.archived),
                          );
                        },
                      ),
                      SgTonalButton(
                        key: const ValueKey('sg-chat-action-pin'),
                        label: target.isPinned ? l10n.chatUnpin : l10n.chatPin,
                        icon: 'push-pin',
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          unawaited(controller.togglePin(target));
                        },
                      ),
                      SgTonalButton(
                        key: const ValueKey('sg-chat-action-unread'),
                        label: target.markedUnread
                            ? l10n.chatMarkRead
                            : l10n.chatMarkUnread,
                        icon: 'chat-circle-dots',
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          unawaited(controller.toggleMarkUnread(target));
                        },
                      ),
                      if (target.isUnread)
                        SgTonalButton(
                          key: const ValueKey('sg-chat-action-read'),
                          label: l10n.chatMarkRead,
                          icon: 'list-checks',
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            unawaited(controller.markRead(target));
                          },
                        ),
                    ],
                  ),
                  SizedBox(height: SgTokens.space[3]),
                  SgBidiText(
                    l10n.chatMuteTitle,
                    style: sectionStyle,
                    direction: Directionality.of(context),
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  Wrap(
                    spacing: SgTokens.space[1],
                    runSpacing: SgTokens.space[1],
                    children: [
                      for (final choice in SgMuteSetting.options)
                        SgChip(
                          key: ValueKey('sg-chat-mute-${choice.wireValue}'),
                          label: sgMuteName(l10n, choice),
                          icon: choice == SgMuteChoice.off
                              ? 'bell'
                              : 'bell-slash',
                          variant: SgChipVariant.filter,
                          selected: choice == SgMuteChoice.off
                              ? !muted
                              : muted && choice != SgMuteChoice.off,
                          onSelected: (_) {
                            Navigator.of(sheetContext).pop();
                            unawaited(controller.muteChat(target, choice));
                          },
                        ),
                    ],
                  ),
                  if (controller.folders.isNotEmpty) ...[
                    SizedBox(height: SgTokens.space[3]),
                    SgBidiText(
                      l10n.chatMoveToFolder,
                      style: sectionStyle,
                      direction: Directionality.of(context),
                    ),
                    SizedBox(height: SgTokens.space[1]),
                    Wrap(
                      spacing: SgTokens.space[1],
                      runSpacing: SgTokens.space[1],
                      children: [
                        SgChip(
                          key: const ValueKey('sg-chat-folder-none'),
                          label: l10n.folderRuleManual,
                          variant: SgChipVariant.filter,
                          selected: target.folderId == null,
                          onSelected: (_) {
                            Navigator.of(sheetContext).pop();
                            unawaited(controller.assignFolder(target, null));
                          },
                        ),
                        for (final folder in controller.folders)
                          SgChip(
                            key: ValueKey('sg-chat-folder-${folder.id}'),
                            label: folder.name,
                            icon: folder.icon,
                            variant: SgChipVariant.filter,
                            selected: target.folderId == folder.id,
                            onSelected: (_) {
                              Navigator.of(sheetContext).pop();
                              unawaited(
                                controller.assignFolder(target, folder.id),
                              );
                            },
                          ),
                      ],
                    ),
                  ],
                  if (controller.labels.isNotEmpty) ...[
                    SizedBox(height: SgTokens.space[3]),
                    SgBidiText(
                      l10n.labelsTitle,
                      style: sectionStyle,
                      direction: Directionality.of(context),
                    ),
                    SizedBox(height: SgTokens.space[1]),
                    Wrap(
                      spacing: SgTokens.space[1],
                      runSpacing: SgTokens.space[1],
                      children: [
                        for (final label in controller.labels)
                          SgChip(
                            key: ValueKey('sg-chat-multi-label-${label.id}'),
                            label: label.name,
                            icon: 'star',
                            variant: SgChipVariant.filter,
                            selected: target.labelIds.contains(label.id),
                            onSelected: (selected) {
                              final next = Set<String>.of(target.labelIds);
                              if (selected) {
                                next.add(label.id);
                              } else {
                                next.remove(label.id);
                              }
                              unawaited(controller.setChatLabels(target, next));
                            },
                          ),
                        SgChip(
                          key: const ValueKey('sg-chat-labels-manage'),
                          label: l10n.labelsManage,
                          icon: 'note-pencil',
                          variant: SgChipVariant.assist,
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            unawaited(
                              showSgLabelsSheet(context, controller, target),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                  SizedBox(height: SgTokens.space[3]),
                  SgBidiText(
                    l10n.chatLabelColor,
                    style: sectionStyle,
                    direction: Directionality.of(context),
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  Wrap(
                    spacing: SgTokens.space[1],
                    runSpacing: SgTokens.space[1],
                    children: [
                      SgChip(
                        key: const ValueKey('sg-chat-label-none'),
                        label: l10n.labelColorNone,
                        variant: SgChipVariant.filter,
                        selected: target.labelColor == null,
                        onSelected: (_) {
                          Navigator.of(sheetContext).pop();
                          unawaited(controller.setLabelColor(target, null));
                        },
                      ),
                      for (final colorId in sgLabelColorIds)
                        Semantics(
                          label: sgLabelColorName(l10n, colorId),
                          button: true,
                          selected: target.labelColor == colorId,
                          child: SgPressable(
                            key: ValueKey('sg-chat-label-$colorId'),
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              unawaited(
                                controller.setLabelColor(target, colorId),
                              );
                            },
                            minHeight: SgTokens.target.min,
                            minWidth: SgTokens.target.min,
                            semanticLabel: sgLabelColorName(l10n, colorId),
                            builder: (context, state) => Center(
                              child: Container(
                                width: SgTokens.space[5],
                                height: SgTokens.space[5],
                                decoration: BoxDecoration(
                                  color: sgLabelColor(theme, colorId),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: target.labelColor == colorId
                                        ? theme.text
                                        : theme.line,
                                    width: target.labelColor == colorId
                                        ? SgTokens.component.controlBorderWidth
                                        : 1,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (management != null) ...[
                    SizedBox(height: SgTokens.space[3]),
                    SgBidiText(
                      l10n.chatLockTitle,
                      style: sectionStyle,
                      direction: Directionality.of(context),
                    ),
                    SizedBox(height: SgTokens.space[1]),
                    Wrap(
                      spacing: SgTokens.space[1],
                      runSpacing: SgTokens.space[1],
                      children: [
                        SgChip(
                          key: const ValueKey('sg-chat-lock-off'),
                          label: l10n.chatLockOff,
                          variant: SgChipVariant.filter,
                          selected: !(management.lockFor(target.chatId)?.locked ??
                              false),
                          onSelected: (_) => unawaited(
                            management.setChatLock(target.chatId, locked: false),
                          ),
                        ),
                        SgChip(
                          key: const ValueKey('sg-chat-lock-on'),
                          label: l10n.chatLockOn,
                          variant: SgChipVariant.filter,
                          selected:
                              management.lockFor(target.chatId)?.locked ?? false,
                          onSelected: (_) => unawaited(
                            management.setChatLock(
                              target.chatId,
                              locked: true,
                              idleMinutes:
                                  management.lockFor(target.chatId)?.idleMinutes ??
                                  0,
                              neutralRow:
                                  management.lockFor(target.chatId)?.neutralRow ??
                                  false,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (management.lockFor(target.chatId)?.locked ?? false) ...[
                      SizedBox(height: SgTokens.space[2]),
                      SgBidiText(
                        l10n.chatLockIdleLabel,
                        style: sectionStyle,
                        direction: Directionality.of(context),
                      ),
                      SizedBox(height: SgTokens.space[1]),
                      Wrap(
                        spacing: SgTokens.space[1],
                        runSpacing: SgTokens.space[1],
                        children: [
                          for (final minutes in sgChatLockIdleOptions)
                            SgChip(
                              key: ValueKey('sg-chat-lock-idle-$minutes'),
                              label: minutes == 0
                                  ? l10n.chatLockIdleNever
                                  : l10n.chatLockIdle(minutes),
                              variant: SgChipVariant.filter,
                              selected:
                                  (management.lockFor(target.chatId)
                                          ?.idleMinutes ??
                                      0) ==
                                  minutes,
                              onSelected: (_) => unawaited(
                                management.setChatLock(
                                  target.chatId,
                                  locked: true,
                                  idleMinutes: minutes,
                                  neutralRow:
                                      management
                                          .lockFor(target.chatId)
                                          ?.neutralRow ??
                                      false,
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: SgTokens.space[1]),
                      SgChip(
                        key: const ValueKey('sg-chat-lock-neutral'),
                        label: l10n.chatLockNeutral,
                        icon: 'lock-key',
                        variant: SgChipVariant.filter,
                        selected:
                            management.lockFor(target.chatId)?.neutralRow ??
                            false,
                        onSelected: (selected) => unawaited(
                          management.setChatLock(
                            target.chatId,
                            locked: true,
                            idleMinutes:
                                management
                                    .lockFor(target.chatId)
                                    ?.idleMinutes ??
                                0,
                            neutralRow: selected,
                          ),
                        ),
                      ),
                    ],
                  ],
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}
