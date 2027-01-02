// @summary Threads inbox screen at /chats/threads: gathers every followed side thread with unread dot, reply count, participants and all states.
// SG:MSG-25 — Threads inbox gathers every thread you follow.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_message_structure_controller.dart';
import '../application/sg_messaging_providers.dart';
import 'chat_list_widgets.dart';

class SgThreadsInboxScreen extends ConsumerWidget {
  const SgThreadsInboxScreen({super.key, this.controller});

  final SgThreadsInboxController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = SgLocalizations.of(context);
    final explicit = controller;
    if (explicit == null) {
      final async = ref.watch(sgThreadsInboxControllerProvider);
      return async.when(
        loading: () => _InboxScaffold(
          child: Padding(
            padding: EdgeInsets.all(SgTokens.space[3]),
            child: Column(
              key: const ValueKey('sg-threads-inbox-loading'),
              children: const [
                SgSkeleton(variant: SgSkeletonVariant.listRow),
                SizedBox(height: 8),
                SgSkeleton(variant: SgSkeletonVariant.listRow),
              ],
            ),
          ),
        ),
        error: (error, stack) => _InboxScaffold(
          child: SgChatStatePanel(
            key: const ValueKey('sg-threads-inbox-error'),
            title: l10n.threadsInboxError,
          ),
        ),
        data: (controller) {
          if (controller == null) {
            return _InboxScaffold(
              child: SgChatStatePanel(
                key: const ValueKey('sg-threads-inbox-empty'),
                title: l10n.threadsInboxEmpty,
              ),
            );
          }
          return _InboxScaffold(child: _InboxBody(controller: controller));
        },
      );
    }
    return _InboxScaffold(child: _InboxBody(controller: explicit));
  }
}

class _InboxScaffold extends StatelessWidget {
  const _InboxScaffold({required this.child});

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
        title: SgBidiText(
          l10n.threadsInboxTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(child: child),
    );
  }
}

class _InboxBody extends StatelessWidget {
  const _InboxBody({required this.controller});

  final SgThreadsInboxController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        switch (controller.status) {
          case SgStructureStatus.loading:
            return Padding(
              padding: EdgeInsets.all(SgTokens.space[3]),
              child: const Column(
                key: ValueKey('sg-threads-inbox-loading'),
                children: [
                  SgSkeleton(variant: SgSkeletonVariant.listRow),
                  SizedBox(height: 8),
                  SgSkeleton(variant: SgSkeletonVariant.listRow),
                ],
              ),
            );
          case SgStructureStatus.offline:
            return SgChatStatePanel(
              key: const ValueKey('sg-threads-inbox-offline'),
              title: l10n.threadsInboxOffline,
              actionLabel: l10n.editHistoryRetry,
              actionKey: const ValueKey('sg-threads-inbox-retry'),
              onAction: () => unawaited(controller.load()),
            );
          case SgStructureStatus.permissionDenied:
          case SgStructureStatus.error:
            return SgChatStatePanel(
              key: const ValueKey('sg-threads-inbox-error'),
              title: l10n.threadsInboxError,
              actionLabel: l10n.editHistoryRetry,
              actionKey: const ValueKey('sg-threads-inbox-retry'),
              onAction: () => unawaited(controller.load()),
            );
          case SgStructureStatus.empty:
            return SgChatStatePanel(
              key: const ValueKey('sg-threads-inbox-empty'),
              title: l10n.threadsInboxEmpty,
              icon: 'chat-circle-dots',
            );
          case SgStructureStatus.ready:
            return ListView.separated(
              key: const ValueKey('sg-threads-inbox-list'),
              padding: EdgeInsets.all(SgTokens.space[2]),
              itemCount: controller.items.length,
              separatorBuilder: (_, _) =>
                  SizedBox(height: SgTokens.space[1]),
              itemBuilder: (context, index) {
                final item = controller.items[index];
                final names = item.participants
                    .map(
                      (id) => id == 'self'
                          ? l10n.threadSelfLabel
                          : l10n.threadOtherLabel,
                    )
                    .toSet()
                    .join(', ');
                return SgPressable(
                  key: ValueKey('sg-thread-inbox-${item.rootMessageId}'),
                  semanticLabel: l10n.threadReplyCount(item.replyCount),
                  borderRadius: BorderRadius.circular(
                    SgTokens.radius['card']!,
                  ),
                  onTap: () => unawaited(
                    Navigator.of(context).pushNamed(
                      '/chats/${item.chatId}/thread/${item.rootMessageId}',
                    ),
                  ),
                  builder: (context, state) => Container(
                    padding: EdgeInsets.all(SgTokens.space[2]),
                    decoration: BoxDecoration(
                      color: theme.s1,
                      borderRadius: BorderRadius.circular(
                        SgTokens.radius['card']!,
                      ),
                      border: Border.all(color: theme.line),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SgIcon(
                          'chat-circle-dots',
                          size: SgTokens.space[5],
                          color: theme.accentFill,
                        ),
                        SizedBox(width: SgTokens.space[1]),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SgBidiText(
                                item.chatTitle,
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(color: theme.text),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (item.rootLocked || item.rootPreview.isNotEmpty)
                                SgBidiText(
                                  item.rootLocked
                                      ? l10n.rulesLockedMessage
                                      : item.rootPreview,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: theme.text2),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              SizedBox(height: SgTokens.space[0]),
                              SgBidiText(
                                '${l10n.threadReplyCount(item.replyCount)} · ${l10n.threadParticipants(names)}',
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(color: theme.text2),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        if (item.unread) ...[
                          SizedBox(width: SgTokens.space[1]),
                          Container(
                            key: ValueKey(
                              'sg-thread-inbox-unread-${item.rootMessageId}',
                            ),
                            width: SgTokens.space[2],
                            height: SgTokens.space[2],
                            decoration: BoxDecoration(
                              color: theme.accentFill,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            );
        }
      },
    );
  }
}
