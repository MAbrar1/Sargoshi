// @summary Chat list screen at /chats: cursor-paged virtualised list, density modes with live preview, Space and folder switcher, unread filter, pin, mute, archive, unread mark and swipe actions.
// SG:PRF-04 — cursor pages load near the end of the virtualised chat list.
// SG:ORG-13 — Compact, Comfortable and Cards density with a live preview in options.
// SG:ORG-01 — pin up to five chats with drag-reorder, mute presets, archive.
// SG:ORG-02 — folder chips with unread counts in the Space switcher.
// SG:ORG-05 — unread filter, first-use swipe preview, remap and accessible chat actions menu.
// SG:ORG-07 — one-tap mark as unread and label colour for the unread dot.
// SG:STE-12 — archive behaviour option in chat list options.
// SG:STE-30 — density option in chat list options.
// SG:MSG-10 — search entry opens the global search overlay (SCR-030).
// SG:SCR-024 — the chat list at /chats shows label dots, starred and saved entries and the chat row actions.
// SG:ORG-08 — each chat row draws small dots for its many colour labels.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_chat_list_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../application/sg_chat_list_controller.dart';
import '../application/sg_chat_management_controller.dart';
import '../application/sg_messaging_providers.dart';
import 'chat_list_widgets.dart';
import 'chat_management_widgets.dart';
import 'peek_overlay.dart';

class SgChatListScreen extends ConsumerWidget {
  const SgChatListScreen({super.key, this.controller, this.management});

  final SgChatListController? controller;
  final SgChatManagementController? management;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = SgLocalizations.of(context);
    if (controller != null) {
      return _ChatListBody(controller: controller!, management: management);
    }
    final async = ref.watch(sgChatListControllerProvider);
    final managementController = ref
        .watch(sgChatManagementControllerProvider)
        .asData
        ?.value;
    return async.when(
      loading: () => _ChatListScaffold(
        l10n: l10n,
        onUnreadFilter: null,
        onFolders: null,
        onArchived: null,
        onSettings: null,
        onSearch: null,
        child: const _ChatListLoading(),
      ),
      error: (error, stack) => _ChatListScaffold(
        l10n: l10n,
        onUnreadFilter: null,
        onFolders: null,
        onArchived: null,
        onSettings: null,
        onSearch: null,
        child: SgChatStatePanel(
          key: const ValueKey('sg-chatlist-error'),
          title: l10n.chatsError,
          actionLabel: l10n.chatsRetry,
          onAction: () => ref.invalidate(sgChatListControllerProvider),
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _ChatListScaffold(
            l10n: l10n,
            onUnreadFilter: null,
            onFolders: null,
            onArchived: null,
            onSettings: null,
            onSearch: null,
            child: SgChatStatePanel(
              key: const ValueKey('sg-chatlist-permission'),
              title: l10n.chatsPermissionDenied,
              icon: 'lock-key',
            ),
          );
        }
        return _ChatListBody(
          controller: controller,
          management: managementController,
        );
      },
    );
  }
}

class _ChatListLoading extends StatelessWidget {
  const _ChatListLoading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('sg-chatlist-loading'),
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

class _ChatListScaffold extends StatelessWidget {
  const _ChatListScaffold({
    required this.l10n,
    required this.child,
    this.onUnreadFilter,
    this.onFolders,
    this.onArchived,
    this.onSettings,
    this.onSearch,
    this.onSelect,
    this.unreadFilterOn = false,
  });

  final SgLocalizations l10n;
  final Widget child;
  final VoidCallback? onUnreadFilter;
  final VoidCallback? onFolders;
  final VoidCallback? onArchived;
  final VoidCallback? onSettings;
  final VoidCallback? onSearch;
  final VoidCallback? onSelect;
  final bool unreadFilterOn;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return Scaffold(
      key: const ValueKey('sg-chatlist-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(l10n.chatsTitle),
        actions: [
          if (onSelect != null)
            SgIconButton(
              key: const ValueKey('sg-chatlist-select'),
              icon: 'list-checks',
              semanticLabel: l10n.bulkSelectChats,
              onPressed: onSelect,
            ),
          SgIconButton(
            key: const ValueKey('sg-chatlist-search'),
            icon: 'magnifying-glass',
            semanticLabel: l10n.searchGlobalTitle,
            onPressed: onSearch,
          ),
          SgIconButton(
            key: const ValueKey('sg-chatlist-unread-filter'),
            icon: 'funnel',
            variant: SgIconButtonVariant.toggle,
            selected: unreadFilterOn,
            semanticLabel: l10n.chatsUnreadOnly,
            onPressed: onUnreadFilter,
          ),
          SgIconButton(
            key: const ValueKey('sg-chatlist-folders'),
            icon: 'squares-four',
            semanticLabel: l10n.chatsFoldersAction,
            onPressed: onFolders,
          ),
          SgIconButton(
            key: const ValueKey('sg-chatlist-archived'),
            icon: 'archive',
            semanticLabel: l10n.chatsArchivedAction,
            onPressed: onArchived,
          ),
          SgIconButton(
            key: const ValueKey('sg-chatlist-settings'),
            icon: 'sliders-horizontal',
            semanticLabel: l10n.chatListOptions,
            onPressed: onSettings,
          ),
        ],
      ),
      body: SafeArea(child: child),
    );
  }
}

class _ChatListBody extends StatelessWidget {
  const _ChatListBody({required this.controller, this.management});

  final SgChatListController controller;
  final SgChatManagementController? management;

  Future<void> _openSettings(BuildContext context) =>
      showSgChatListSettingsSheet(context, controller, management: management);

  Widget _stateContent(
    BuildContext context,
    SgLocalizations l10n,
    SgChatListStatus status,
  ) {
    if (status == SgChatListStatus.loading) return const _ChatListLoading();
    if (status == SgChatListStatus.error) {
      return SgChatStatePanel(
        key: const ValueKey('sg-chatlist-error'),
        title: l10n.chatsError,
        actionLabel: l10n.chatsRetry,
        onAction: () => unawaited(controller.refresh()),
      );
    }
    if (status == SgChatListStatus.offline) {
      return SgChatStatePanel(
        key: const ValueKey('sg-chatlist-offline'),
        title: l10n.chatsOffline,
        icon: 'cloud-slash',
        actionLabel: l10n.chatsRetry,
        onAction: () => unawaited(controller.refresh()),
      );
    }
    if (status == SgChatListStatus.permissionDenied) {
      return SgChatStatePanel(
        key: const ValueKey('sg-chatlist-permission'),
        title: l10n.chatsPermissionDenied,
        icon: 'lock-key',
      );
    }
    if (controller.unreadOnly) {
      return SgChatStatePanel(
        key: const ValueKey('sg-chatlist-empty'),
        title: l10n.chatsUnreadEmptyTitle,
        body: l10n.chatsUnreadEmptyBody,
        icon: 'list-checks',
      );
    }
    return SgChatStatePanel(
      key: const ValueKey('sg-chatlist-empty'),
      title: l10n.chatsEmptyTitle,
      body: l10n.chatsEmptyBody,
      actionLabel: l10n.chatsUnreadOnly,
      onAction: () => unawaited(controller.toggleUnreadFilter()),
    );
  }

  Future<void> _onSwipe(
    BuildContext context,
    SgChatSummary chat,
    SgSwipeAction action,
  ) async {
    if (!controller.swipePreviewed) {
      await showSgSwipePreviewSheet(context, controller);
      return;
    }
    await controller.applySwipe(chat, action);
  }

  Widget _row(
    BuildContext context,
    SgChatSummary chat, {
    required SgLocalizations l10n,
    required int nowMs,
    Widget? pinHandle,
  }) {
    final mgmt = management;
    void openChat() => Navigator.of(context)
        .pushNamed('/chats/${Uri.encodeComponent(chat.chatId)}');
    if (mgmt != null) {
      final lock = mgmt.lockFor(chat.chatId);
      if (lock != null && lock.locked && lock.neutralRow) {
        final theme = SgTheme.of(context);
        return Container(
          key: ValueKey('sg-chat-locked-${chat.chatId}'),
          margin: EdgeInsets.only(bottom: SgTokens.space[1]),
          padding: EdgeInsets.all(SgTokens.space[3]),
          decoration: BoxDecoration(
            color: theme.s1,
            borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
            border: Border.all(color: theme.line),
          ),
          child: Row(
            children: [
              SgIcon(
                'lock-key',
                size: SgTokens.space[5],
                color: theme.text2,
              ),
              SizedBox(width: SgTokens.space[2]),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SgBidiText(
                      l10n.chatLockedRow,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: theme.text),
                    ),
                    SgBidiText(
                      l10n.chatLockedBody,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: theme.text2),
                    ),
                  ],
                ),
              ),
              SgTonalButton(
                key: ValueKey('sg-chat-unlock-${chat.chatId}'),
                label: l10n.chatLockUnlock,
                onPressed: () {
                  mgmt.markUnlocked(chat.chatId, nowMs);
                  openChat();
                },
              ),
            ],
          ),
        );
      }
    }
    final row = SgChatRow(
      chat: chat,
      density: controller.density,
      nowMs: nowMs,
      rightSwipe: controller.swipeMapping.startToEnd,
      leftSwipe: controller.swipeMapping.endToStart,
      pinHandle: pinHandle,
      onTap: () {
        if (mgmt != null && mgmt.selecting) {
          mgmt.toggleSelected(chat.chatId);
          return;
        }
        openChat();
      },
      onLongPress: () => unawaited(
        showSgChatActionsSheet(
          context,
          controller,
          chat,
          management: mgmt,
        ),
      ),
      onSwipe: (action) => _onSwipe(context, chat, action),
      onPeek: controller.peekEnabled
          ? () => unawaited(_peek(context, chat, l10n))
          : null,
      peekLabel: l10n.peekLabel,
    );
    if (mgmt == null) return row;
    final waiting = mgmt.needsReplyVisible &&
        mgmt.needsReplyItems.any((item) => item.chatId == chat.chatId);
    if (!mgmt.selecting && !waiting) return row;
    final theme = SgTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (mgmt.selecting)
          SgChip(
            key: ValueKey('sg-chat-select-${chat.chatId}'),
            label: chat.displayTitle,
            icon: 'list-checks',
            variant: SgChipVariant.filter,
            selected: mgmt.selectedChatIds.contains(chat.chatId),
            onSelected: (_) => mgmt.toggleSelected(chat.chatId),
          ),
        if (waiting)
          Padding(
            padding: EdgeInsetsDirectional.only(
              start: SgTokens.space[2],
              bottom: SgTokens.space[1],
            ),
            child: SgBidiText(
              l10n.needsReplyMarker,
              key: ValueKey('sg-needs-reply-marker-${chat.chatId}'),
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: theme.accentFill),
            ),
          ),
        row,
      ],
    );
  }

  /// Opens the Peek overlay without marking the chat read or sending a receipt.
  /// SG:MSG-34 SCR-207
  Future<void> _peek(
    BuildContext context,
    SgChatSummary chat,
    SgLocalizations l10n,
  ) async {
    final message = await controller.peekMessage(chat.chatId);
    if (!context.mounted) return;
    final opened = await showSgPeekOverlay(
      context,
      chat: chat,
      message: message,
    );
    if (opened == true && context.mounted) {
      await Navigator.of(context)
          .pushNamed('/chats/${Uri.encodeComponent(chat.chatId)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return ListenableBuilder(
      listenable: management == null
          ? controller
          : Listenable.merge(<Listenable>[controller, management!]),
      builder: (context, _) {
        final status = controller.status;
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        final ready = status == SgChatListStatus.ready;
        return _ChatListScaffold(
          l10n: l10n,
          unreadFilterOn: controller.unreadOnly,
          onUnreadFilter: () => unawaited(controller.toggleUnreadFilter()),
          onFolders: () => Navigator.of(context).pushNamed('/chats/folders'),
          onArchived: () => Navigator.of(context).pushNamed('/chats/archived'),
          onSettings: () => unawaited(_openSettings(context)),
          onSearch: () => Navigator.of(context).pushNamed('/search'),
          onSelect: management == null
              ? null
              : () => management!.setSelecting(!management!.selecting),
          child: Column(
            children: [
              if (controller.offlineBanner)
                Padding(
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  child: SgBanner(
                    key: const ValueKey('sg-chatlist-offline-banner'),
                    variant: SgBannerVariant.warning,
                    message: l10n.chatsOffline,
                    actionLabel: l10n.chatsRetry,
                    onAction: () => unawaited(controller.retry()),
                  ),
                ),
              if (controller.permissionBanner)
                Padding(
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  child: SgBanner(
                    key: const ValueKey('sg-chatlist-permission-banner'),
                    variant: SgBannerVariant.warning,
                    message: l10n.chatsPermissionDenied,
                  ),
                ),
              if (controller.pinLimitReached)
                Padding(
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  child: SgBanner(
                    key: const ValueKey('sg-chatlist-pin-limit'),
                    variant: SgBannerVariant.warning,
                    message: l10n.pinLimitReached,
                  ),
                ),
              _SpaceSwitcher(controller: controller, l10n: l10n),
              if (management != null)
                SgBulkChatBar(
                  controller: management!,
                  labelId: controller.labels.firstOrNull?.id,
                  folderId: controller.folders.firstOrNull?.id,
                ),
              if (management != null)
                SgMentionsRepliesStrip(
                  controller: management!,
                  onJump: (chatId) => unawaited(
                    Navigator.of(
                      context,
                    ).pushNamed('/chats/${Uri.encodeComponent(chatId)}'),
                  ),
                ),
              if (management != null)
                SgNeedsReplyStrip(
                  controller: management!,
                  onOpenChat: (chatId) => unawaited(
                    Navigator.of(
                      context,
                    ).pushNamed('/chats/${Uri.encodeComponent(chatId)}'),
                  ),
                ),
              Expanded(
                child: !ready
                    ? _stateContent(context, l10n, status)
                    : Column(
                        children: [
                          if (controller.pinned.isNotEmpty)
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                SgTokens.space[3],
                                SgTokens.space[1],
                                SgTokens.space[3],
                                0,
                              ),
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: SgBidiText(
                                  l10n.chatPinnedLabel,
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(
                                        color: SgTheme.of(context).text2,
                                      ),
                                ),
                              ),
                            ),
                          if (controller.pinned.isNotEmpty)
                            ReorderableListView.builder(
                              key: const ValueKey('sg-chatlist-pinned'),
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              buildDefaultDragHandles: false,
                              padding: EdgeInsets.symmetric(
                                horizontal: SgTokens.space[2],
                              ),
                              itemCount: controller.pinned.length,
                              onReorderItem: (oldIndex, newIndex) => unawaited(
                                controller.reorderPins(oldIndex, newIndex),
                              ),
                              itemBuilder: (context, index) {
                                final chat = controller.pinned[index];
                                return KeyedSubtree(
                                  key: ValueKey(
                                    'sg-chat-pinned-${chat.chatId}',
                                  ),
                                  child: _row(
                                    context,
                                    chat,
                                    l10n: l10n,
                                    nowMs: nowMs,
                                    pinHandle: ReorderableDragStartListener(
                                      index: index,
                                      child: SgIcon(
                                        'push-pin',
                                        key: ValueKey(
                                          'sg-chat-pin-handle-${chat.chatId}',
                                        ),
                                        size: SgTokens.space[4],
                                        color: SgTheme.of(context).accentFill,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          Expanded(
                            child: NotificationListener<ScrollNotification>(
                              onNotification: (notification) {
                                if (notification.metrics.pixels >=
                                    notification.metrics.maxScrollExtent -
                                        200) {
                                  unawaited(controller.loadMore());
                                }
                                return false;
                              },
                              child: ListView.builder(
                                key: const ValueKey('sg-chatlist-list'),
                                padding: EdgeInsets.symmetric(
                                  horizontal: SgTokens.space[2],
                                  vertical: SgTokens.space[1],
                                ),
                                itemCount:
                                    controller.items.length +
                                    (controller.loadingMore ? 1 : 0),
                                itemBuilder: (context, index) {
                                  if (index >= controller.items.length) {
                                    return Padding(
                                      key: const ValueKey(
                                        'sg-chatlist-loading-more',
                                      ),
                                      padding: EdgeInsets.all(
                                        SgTokens.space[2],
                                      ),
                                      child: const SgSkeleton(
                                        variant: SgSkeletonVariant.listRow,
                                      ),
                                    );
                                  }
                                  return _row(
                                    context,
                                    controller.items[index],
                                    l10n: l10n,
                                    nowMs: nowMs,
                                  );
                                },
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

class _SpaceSwitcher extends StatelessWidget {
  const _SpaceSwitcher({required this.controller, required this.l10n});

  final SgChatListController controller;
  final SgLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return Container(
      key: const ValueKey('sg-chatlist-spaces'),
      width: double.infinity,
      color: theme.bg,
      padding: EdgeInsets.symmetric(
        horizontal: SgTokens.space[2],
        vertical: SgTokens.space[1],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            SgChip(
              key: const ValueKey('sg-folder-chip-all'),
              label: l10n.chatsAll,
              icon: 'chat-circle-dots',
              variant: SgChipVariant.filter,
              selected: controller.folderId == null,
              onSelected: (_) => unawaited(controller.openFolder(null)),
            ),
            for (final folder in controller.folders) ...[
              SizedBox(width: SgTokens.space[1]),
              Builder(
                builder: (context) {
                  final count = controller.folderUnread[folder.id] ?? 0;
                  final label = count > 0
                      ? '${folder.name} · ${l10n.foldersUnreadCount(count)}'
                      : folder.name;
                  return SgChip(
                    key: ValueKey('sg-folder-chip-${folder.id}'),
                    label: label,
                    icon: folder.icon,
                    variant: SgChipVariant.filter,
                    inVault: folder.color == 'vault',
                    selected: controller.folderId == folder.id,
                    onSelected: (_) => unawaited(controller.openFolder(folder)),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Chat list options sheet: density with live preview, archive rule and swipe mapping.
/// SG:ORG-13 SG:ORG-01 SG:ORG-05 SG:STE-12 SG:STE-30
Future<void> showSgChatListSettingsSheet(
  BuildContext context,
  SgChatListController controller, {
  SgChatManagementController? management,
}) async {
  final l10n = SgLocalizations.of(context);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SgBottomSheet(
      title: l10n.chatListOptions,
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
            listenable: controller,
            builder: (context, _) {
              final theme = SgTheme.of(context);
              final labelStyle = Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: theme.text2);
              return Column(
                key: const ValueKey('sg-chatlist-settings-sheet'),
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SgBidiText(
                    l10n.densityLabel,
                    style: labelStyle,
                    direction: Directionality.of(context),
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  SgSegmentedControl<SgChatDensity>(
                    key: const ValueKey('sg-chatlist-density'),
                    semanticLabel: l10n.densityLabel,
                    value: controller.density,
                    onChanged: (value) =>
                        unawaited(controller.setDensity(value)),
                    options: [
                      for (final density in SgDensitySetting.options)
                        SgSegment<SgChatDensity>(
                          value: density,
                          label: sgDensityName(l10n, density),
                        ),
                    ],
                  ),
                  SizedBox(height: SgTokens.space[2]),
                  SgBidiText(
                    l10n.densityLivePreview,
                    style: labelStyle,
                    direction: Directionality.of(context),
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  Container(
                    key: const ValueKey('sg-density-live-preview'),
                    decoration: BoxDecoration(
                      color: theme.bg,
                      borderRadius: BorderRadius.circular(
                        SgTokens.radius['card']!,
                      ),
                      border: Border.all(color: theme.line),
                    ),
                    padding: EdgeInsets.all(SgTokens.space[2]),
                    child: SgDensityPreview(density: controller.density),
                  ),
                  SizedBox(height: SgTokens.space[3]),
                  SgBidiText(
                    l10n.ste12Label,
                    style: labelStyle,
                    direction: Directionality.of(context),
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  SgSegmentedControl<SgArchiveBehavior>(
                    key: const ValueKey('sg-chatlist-archive-behavior'),
                    semanticLabel: l10n.ste12Label,
                    value: controller.archiveBehavior,
                    onChanged: (value) =>
                        unawaited(controller.setArchiveBehavior(value)),
                    options: [
                      SgSegment<SgArchiveBehavior>(
                        value: SgArchiveBehavior.stayArchived,
                        label: l10n.archiveStay,
                      ),
                      SgSegment<SgArchiveBehavior>(
                        value: SgArchiveBehavior.unarchiveOnMessage,
                        label: l10n.archiveUnarchiveOnMessage,
                      ),
                    ],
                  ),
                  SizedBox(height: SgTokens.space[3]),
                  SgBidiText(
                    l10n.swipeSettingsTitle,
                    style: labelStyle,
                    direction: Directionality.of(context),
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  SgBidiText(
                    l10n.swipeRightLabel,
                    style: labelStyle,
                    direction: Directionality.of(context),
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  SgSegmentedControl<SgSwipeAction>(
                    key: const ValueKey('sg-swipe-right'),
                    semanticLabel: l10n.swipeRightLabel,
                    value: controller.swipeMapping.startToEnd,
                    onChanged: (value) => unawaited(
                      controller.remapSwipe(startToEnd: true, action: value),
                    ),
                    options: _swipeSegments(l10n),
                  ),
                  SizedBox(height: SgTokens.space[2]),
                  SgBidiText(
                    l10n.swipeLeftLabel,
                    style: labelStyle,
                    direction: Directionality.of(context),
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  SgSegmentedControl<SgSwipeAction>(
                    key: const ValueKey('sg-swipe-left'),
                    semanticLabel: l10n.swipeLeftLabel,
                    value: controller.swipeMapping.endToStart,
                    onChanged: (value) => unawaited(
                      controller.remapSwipe(startToEnd: false, action: value),
                    ),
                    options: _swipeSegments(l10n),
                  ),
                  SizedBox(height: SgTokens.space[3]),
                  SgBidiText(
                    l10n.quickToolsSection,
                    style: labelStyle,
                    direction: Directionality.of(context),
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  SgBidiText(
                    l10n.stb24Label,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: theme.text),
                  ),
                  SgBidiText(
                    l10n.ste18Label,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: theme.text),
                  ),
                  SgToggle(
                    key: const ValueKey('sg-setting-threads'),
                    semanticLabel: l10n.ste18Label,
                    explanation: l10n.ste18Body,
                    value: controller.threadsEnabled,
                    onChanged: (value) =>
                        unawaited(controller.setThreadsEnabled(value)),
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  SgTonalButton(
                    key: const ValueKey('sg-chatlist-threads'),
                    icon: 'chat-circle-dots',
                    label: l10n.threadsOpenInbox,
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      unawaited(Navigator.of(context).pushNamed('/chats/threads'));
                    },
                  ),
                  SgTonalButton(
                    key: const ValueKey('sg-chatlist-collections'),
                    icon: 'star',
                    label: l10n.chatMenuCollections,
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      unawaited(
                        Navigator.of(context).pushNamed('/chats/collections'),
                      );
                    },
                  ),
                  SizedBox(height: SgTokens.space[2]),
                  SgToggle(
                    key: const ValueKey('sg-setting-peek'),
                    semanticLabel: l10n.stb24Label,
                    explanation: l10n.peekNoReceipt,
                    value: controller.peekEnabled,
                    onChanged: (value) =>
                        unawaited(controller.setPeekEnabled(value)),
                  ),
                  SizedBox(height: SgTokens.space[2]),
                  SgBidiText(
                    l10n.ste41Label,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: theme.text),
                  ),
                  SgToggle(
                    key: const ValueKey('sg-setting-forward-pause'),
                    semanticLabel: l10n.ste41Label,
                    explanation: l10n.forwardManyPauseBody,
                    value: controller.forwardManyPause,
                    onChanged: (value) =>
                        unawaited(controller.setForwardManyPause(value)),
                  ),
                  SizedBox(height: SgTokens.space[2]),
                  SgBidiText(
                    l10n.stl07Label,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: theme.text),
                  ),
                  SgToggle(
                    key: const ValueKey('sg-setting-pakistani-formats'),
                    semanticLabel: l10n.stl07Label,
                    explanation: l10n.stl07Body,
                    value: controller.pakistaniFormats,
                    onChanged: (value) =>
                        unawaited(controller.setPakistaniFormats(value)),
                  ),
                  if (management != null) ...[
                    SizedBox(height: SgTokens.space[2]),
                    SgBidiText(
                      l10n.ste24Label,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: theme.text),
                    ),
                    SgToggle(
                      key: const ValueKey('sg-setting-mentions-filter'),
                      semanticLabel: l10n.ste24Label,
                      explanation: l10n.mentionsRepliesTitle,
                      value: management.mentionsFilterOn,
                      onChanged: (value) =>
                          unawaited(management.setMentionsFilter(value)),
                    ),
                    SizedBox(height: SgTokens.space[1]),
                    SgBidiText(
                      l10n.ste25Label,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: theme.text),
                    ),
                    SgToggle(
                      key: const ValueKey('sg-setting-needs-reply'),
                      semanticLabel: l10n.ste25Label,
                      explanation: l10n.needsReplyMarker,
                      value: management.needsReplyOn,
                      onChanged: (value) =>
                          unawaited(management.setNeedsReplyEnabled(value)),
                    ),
                    SizedBox(height: SgTokens.space[1]),
                    SgTonalButton(
                      key: const ValueKey('sg-chatlist-smart-folders'),
                      icon: 'funnel',
                      label: l10n.smartFoldersTitle,
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        unawaited(
                          Navigator.of(
                            context,
                          ).pushNamed('/chats/folders/smart'),
                        );
                      },
                    ),
                    SizedBox(height: SgTokens.space[1]),
                    SgTonalButton(
                      key: const ValueKey('sg-chatlist-cleanup'),
                      icon: 'trash',
                      label: l10n.chatCleanupOpen,
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        unawaited(
                          Navigator.of(
                            context,
                          ).pushNamed('/settings/chats/cleanup'),
                        );
                      },
                    ),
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

List<SgSegment<SgSwipeAction>> _swipeSegments(
  SgLocalizations l10n,
) => <SgSegment<SgSwipeAction>>[
  SgSegment<SgSwipeAction>(
    value: SgSwipeAction.archive,
    label: l10n.swipeArchive,
  ),
  SgSegment<SgSwipeAction>(value: SgSwipeAction.pin, label: l10n.swipePin),
  SgSegment<SgSwipeAction>(value: SgSwipeAction.mute, label: l10n.swipeMute),
  SgSegment<SgSwipeAction>(
    value: SgSwipeAction.markUnread,
    label: l10n.swipeMarkUnread,
  ),
];
