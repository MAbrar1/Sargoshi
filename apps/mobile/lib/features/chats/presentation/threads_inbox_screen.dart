// @summary Threads inbox screen: every followed thread with reply count, participants and unread dot, plus loading, empty, error, offline and permission states.
// SG:MSG-25 — Threads inbox gathers every followed thread and opens its thread screen.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_conversation_structure.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_chat_controller.dart';
import '../application/sg_messaging_providers.dart';
import '../application/sg_thread_controllers.dart';
import 'chat_list_widgets.dart';

class SgThreadsInboxScreen extends ConsumerWidget {
  const SgThreadsInboxScreen({super.key, this.controller, this.onOpenThread});

  final SgThreadsInboxController? controller;
  final void Function(SgThreadSummary thread)? onOpenThread;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = SgLocalizations.of(context);
    if (controller != null) {
      return _InboxScaffold(
        controller: controller!,
        onOpenThread: onOpenThread,
      );
    }
    final async = ref.watch(sgThreadsInboxControllerProvider);
    return async.when(
      loading: () => const _InboxStateScaffold(child: _InboxLoading()),
      error: (error, stack) => _InboxStateScaffold(
        child: SgChatStatePanel(
          key: const ValueKey('sg-threads-inbox-error'),
          title: l10n.threadError,
          actionLabel: l10n.threadRetry,
          onAction: () => ref.invalidate(sgThreadsInboxControllerProvider),
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _InboxStateScaffold(
            child: SgChatStatePanel(
              key: const ValueKey('sg-threads-inbox-permission'),
              title: l10n.chatsPermissionDenied,
              icon: 'lock-key',
            ),
          );
        }
        return _InboxScaffold(
          controller: controller,
          onOpenThread: onOpenThread,
        );
      },
    );
  }
}

class _InboxLoading extends StatelessWidget {
  const _InboxLoading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('sg-threads-inbox-loading'),
      padding: EdgeInsets.all(SgTokens.space[3]),
      child: const Column(
        children: [
          SgSkeleton(variant: SgSkeletonVariant.card),
          SgSkeleton(variant: SgSkeletonVariant.listRow),
          SgSkeleton(variant: SgSkeletonVariant.listRow),
        ],
      ),
    );
  }
}

class _InboxStateScaffold extends StatelessWidget {
  const _InboxStateScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return Scaffold(
      key: const ValueKey('sg-threads-inbox-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(l10n.threadsInboxTitle),
      ),
      body: SafeArea(child: Center(child: child)),
    );
  }
}

class _InboxScaffold extends StatelessWidget {
  const _InboxScaffold({required this.controller, this.onOpenThread});

  final SgThreadsInboxController controller;
  final void Function(SgThreadSummary thread)? onOpenThread;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return Scaffold(
      key: const ValueKey('sg-threads-inbox-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(l10n.threadsInboxTitle),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final status = controller.status;
            if (status == SgChatStatus.loading) {
              return const _InboxLoading();
            }
            if (status == SgChatStatus.error) {
              return SgChatStatePanel(
                key: const ValueKey('sg-threads-inbox-error'),
                title: l10n.threadError,
                actionLabel: l10n.threadRetry,
                onAction: () => unawaited(controller.load()),
              );
            }
            if (status == SgChatStatus.offline) {
              return SgChatStatePanel(
                key: const ValueKey('sg-threads-inbox-offline'),
                title: l10n.threadOffline,
                actionLabel: l10n.threadRetry,
                onAction: () => unawaited(controller.load()),
              );
            }
            if (status == SgChatStatus.permissionDenied) {
              return SgChatStatePanel(
                key: const ValueKey('sg-threads-inbox-permission'),
                title: l10n.chatsPermissionDenied,
                icon: 'lock-key',
              );
            }
            if (controller.entries.isEmpty) {
              return Center(
                child: Padding(
                  padding: EdgeInsets.all(SgTokens.space[4]),
                  child: SgEmptyState(
                    key: const ValueKey('sg-threads-inbox-empty'),
                    title: l10n.threadsInboxEmpty,
                    message: l10n.threadsInboxEmptyBody,
                    icon: 'chat-circle-dots',
                    actionLabel: l10n.threadRetry,
                    onAction: () => unawaited(controller.load()),
                  ),
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: controller.load,
              child: ListView.separated(
                key: const ValueKey('sg-threads-inbox-list'),
                padding: EdgeInsets.all(SgTokens.space[2]),
                itemCount: controller.entries.length,
                separatorBuilder: (_, _) =>
                    SizedBox(height: SgTokens.space[1]),
                itemBuilder: (context, index) {
                  final thread = controller.entries[index];
                  final names = thread.participantsWithRoot.join(', ');
                  return SgPressable(
                    key: ValueKey('sg-inbox-thread-${thread.rootMessageId}'),
                    semanticLabel:
                        '${thread.rootPreview} '
                        '${l10n.threadReplies(thread.replyCount)}',
                    onTap: () {
                      final callback = onOpenThread;
                      if (callback != null) {
                        callback(thread);
                      } else {
                        Navigator.of(context).pushNamed(
                          '/chats/${thread.chatId}/thread/'
                          '${thread.rootMessageId}',
                        );
                      }
                    },
                    builder: (context, _) => Container(
                      padding: EdgeInsets.all(SgTokens.space[2]),
                      decoration: BoxDecoration(
                        color: theme.s1,
                        borderRadius: BorderRadius.circular(
                          SgTokens.radius['card']!,
                        ),
                        border: Border.all(color: theme.line),
                      ),
                      child: Row(
                        children: [
                          SgIcon(
                            'chat-circle-dots',
                            size: SgTokens.component.emptyIconDefault * 0.5,
                            color: theme.accentFill,
                          ),
                          SizedBox(width: SgTokens.space[2]),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SgBidiText(
                                  thread.rootPreview.isEmpty
                                      ? l10n.threadTitle
                                      : thread.rootPreview,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(color: theme.text),
                                  direction: Directionality.of(context),
                                ),
                                SizedBox(height: SgTokens.space[0]),
                                SgBidiText(
                                  names.isEmpty
                                      ? l10n.threadReplies(thread.replyCount)
                                      : '${l10n.threadReplies(thread.replyCount)}'
                                            ' · ${l10n.threadParticipants(names)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(color: theme.text2),
                                  direction: Directionality.of(context),
                                ),
                              ],
                            ),
                          ),
                          if (thread.hasUnread) ...[
                            SizedBox(width: SgTokens.space[1]),
                            Semantics(
                              label: l10n.threadUnread,
                              child: Container(
                                key: ValueKey(
                                  'sg-inbox-unread-${thread.rootMessageId}',
                                ),
                                width: SgTokens.space[2],
                                height: SgTokens.space[2],
                                decoration: BoxDecoration(
                                  color: theme.accentFill,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
