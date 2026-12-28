// @summary Archived chats screen SCR-036 at /chats/archived: archived chat list with unarchive actions and loading, empty, error, offline and permission states.
// SG:SCR-036 — archived chats screen at /chats/archived.
// SG:ORG-01 — archived chats wait here and unarchive with one tap or the actions menu.
// SG:STE-12 — archive behaviour option decides when a new message unarchives a chat.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_indicators.dart';
import '../application/sg_chat_list_controller.dart';
import '../application/sg_messaging_providers.dart';
import 'chat_list_widgets.dart';

class SgArchivedScreen extends ConsumerWidget {
  const SgArchivedScreen({super.key, this.controller});

  final SgChatListController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = SgLocalizations.of(context);
    if (controller != null) {
      return _ArchivedBody(controller: controller!);
    }
    final async = ref.watch(sgArchivedChatsControllerProvider);
    return async.when(
      loading: () => _ArchivedScaffold(
        l10n: l10n,
        child: const _ArchivedLoading(),
      ),
      error: (error, stack) => _ArchivedScaffold(
        l10n: l10n,
        child: SgChatStatePanel(
          key: const ValueKey('sg-archived-error'),
          title: l10n.chatsError,
          actionLabel: l10n.chatsRetry,
          onAction: () => ref.invalidate(sgArchivedChatsControllerProvider),
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _ArchivedScaffold(
            l10n: l10n,
            child: SgChatStatePanel(
              key: const ValueKey('sg-archived-permission'),
              title: l10n.chatsPermissionDenied,
              icon: 'lock-key',
            ),
          );
        }
        return _ArchivedBody(controller: controller);
      },
    );
  }
}

class _ArchivedLoading extends StatelessWidget {
  const _ArchivedLoading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('sg-archived-loading'),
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

class _ArchivedScaffold extends StatelessWidget {
  const _ArchivedScaffold({required this.l10n, required this.child});

  final SgLocalizations l10n;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return Scaffold(
      key: const ValueKey('sg-archived-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(l10n.chatsArchivedTitle),
      ),
      body: SafeArea(child: child),
    );
  }
}

class _ArchivedBody extends StatelessWidget {
  const _ArchivedBody({required this.controller});

  final SgChatListController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final status = controller.status;
        Widget child;
        if (status == SgChatListStatus.loading) {
          child = const _ArchivedLoading();
        } else if (status == SgChatListStatus.error) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-archived-error'),
            title: l10n.chatsError,
            actionLabel: l10n.chatsRetry,
            onAction: () => unawaited(controller.refresh()),
          );
        } else if (status == SgChatListStatus.offline) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-archived-offline'),
            title: l10n.chatsOffline,
            icon: 'cloud-slash',
            actionLabel: l10n.chatsRetry,
            onAction: () => unawaited(controller.refresh()),
          );
        } else if (status == SgChatListStatus.permissionDenied) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-archived-permission'),
            title: l10n.chatsPermissionDenied,
            icon: 'lock-key',
          );
        } else if (controller.items.isEmpty) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-archived-empty'),
            title: l10n.chatsArchivedEmptyTitle,
            body: l10n.chatsArchivedEmptyBody,
            icon: 'archive',
          );
        } else {
          final nowMs = controller.clockMs();
          child = NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification.metrics.pixels >=
                  notification.metrics.maxScrollExtent - 200) {
                unawaited(controller.loadMore());
              }
              return false;
            },
            child: ListView.builder(
              key: const ValueKey('sg-archived-list'),
              padding: EdgeInsets.all(SgTokens.space[2]),
              itemCount:
                  controller.items.length + (controller.loadingMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= controller.items.length) {
                  return Padding(
                    padding: EdgeInsets.all(SgTokens.space[2]),
                    child: const SgSkeleton(
                      variant: SgSkeletonVariant.listRow,
                    ),
                  );
                }
                final chat = controller.items[index];
                return SgChatRow(
                  chat: chat,
                  density: controller.density,
                  nowMs: nowMs,
                  rightSwipe: controller.swipeMapping.startToEnd,
                  leftSwipe: controller.swipeMapping.endToStart,
                  actionLabel: l10n.chatUnarchive,
                  actionKey: ValueKey('sg-archived-unarchive-${chat.chatId}'),
                  onAction: () =>
                      unawaited(controller.setArchived(chat, false)),
                  onTap: () => Navigator.of(
                    context,
                  ).pushNamed('/chats/${Uri.encodeComponent(chat.chatId)}'),
                  onLongPress: () => unawaited(
                    showSgChatActionsSheet(context, controller, chat),
                  ),
                  onSwipe: (action) async {
                    if (!controller.swipePreviewed) {
                      await showSgSwipePreviewSheet(context, controller);
                      return;
                    }
                    await controller.applySwipe(chat, action);
                  },
                );
              },
            ),
          );
        }
        return _ArchivedScaffold(l10n: l10n, child: child);
      },
    );
  }
}
