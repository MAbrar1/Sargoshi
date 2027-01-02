// @summary Thread screen SCR-044 at /chats/{chatId}/thread/{msgId}: root preview, replies, reply composer, thread unread clear and full state coverage.
// SG:MSG-25 SCR-044 — thread view with reply count, participants, unread clearing and sending thread replies.
// SG:MSG-30 — a thread link opens only for members of the chat.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../application/sg_chat_controller.dart';
import '../application/sg_messaging_providers.dart';
import '../application/sg_thread_controllers.dart';
import 'chat_list_widgets.dart';

class SgThreadScreen extends ConsumerWidget {
  const SgThreadScreen({
    super.key,
    required this.chatId,
    required this.rootId,
    this.controller,
  });

  final String chatId;
  final String rootId;
  final SgThreadController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = SgLocalizations.of(context);
    if (controller != null) {
      return _ThreadScaffold(chatId: chatId, controller: controller!);
    }
    final async = ref.watch(sgThreadControllerProvider((chatId, rootId)));
    return async.when(
      loading: () => const _ThreadStateScaffold(
        child: _ThreadLoading(),
      ),
      error: (error, stack) => _ThreadStateScaffold(
        child: SgChatStatePanel(
          key: const ValueKey('sg-thread-error'),
          title: l10n.threadError,
          actionLabel: l10n.threadRetry,
          onAction: () =>
              ref.invalidate(sgThreadControllerProvider((chatId, rootId))),
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _ThreadStateScaffold(
            child: SgChatStatePanel(
              key: const ValueKey('sg-thread-permission'),
              title: l10n.threadPermission,
              icon: 'lock-key',
            ),
          );
        }
        return _ThreadScaffold(chatId: chatId, controller: controller);
      },
    );
  }
}

class _ThreadLoading extends StatelessWidget {
  const _ThreadLoading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('sg-thread-loading'),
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

class _ThreadStateScaffold extends StatelessWidget {
  const _ThreadStateScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return Scaffold(
      key: const ValueKey('sg-thread-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(l10n.threadTitle),
      ),
      body: SafeArea(child: Center(child: child)),
    );
  }
}

class _ThreadScaffold extends StatefulWidget {
  const _ThreadScaffold({required this.chatId, required this.controller});

  final String chatId;
  final SgThreadController controller;

  @override
  State<_ThreadScaffold> createState() => _ThreadScaffoldState();
}

class _ThreadScaffoldState extends State<_ThreadScaffold> {
  final TextEditingController _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    final ok = await widget.controller.send(text);
    if (!mounted) return;
    if (ok) _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final controller = widget.controller;
    return Scaffold(
      key: const ValueKey('sg-thread-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(l10n.threadTitle),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final status = controller.status;
            if (status == SgChatStatus.loading) {
              return const _ThreadLoading();
            }
            if (status == SgChatStatus.error) {
              return Center(
                child: SgChatStatePanel(
                  key: const ValueKey('sg-thread-error'),
                  title: l10n.threadError,
                  actionLabel: l10n.threadRetry,
                  onAction: () => unawaited(controller.load()),
                ),
              );
            }
            if (status == SgChatStatus.offline) {
              return Center(
                child: SgChatStatePanel(
                  key: const ValueKey('sg-thread-offline'),
                  title: l10n.threadOffline,
                  actionLabel: l10n.threadRetry,
                  onAction: () => unawaited(controller.load()),
                ),
              );
            }
            if (status == SgChatStatus.permissionDenied) {
              return Center(
                child: SgChatStatePanel(
                  key: const ValueKey('sg-thread-permission'),
                  title: l10n.threadPermission,
                  icon: 'lock-key',
                ),
              );
            }
            if (status == SgChatStatus.empty) {
              return Center(
                child: Padding(
                  padding: EdgeInsets.all(SgTokens.space[4]),
                  child: SgEmptyState(
                    key: const ValueKey('sg-thread-empty'),
                    title: l10n.threadEmpty,
                    icon: 'chat-circle-dots',
                    actionLabel: l10n.threadRetry,
                    onAction: () => unawaited(controller.load()),
                  ),
                ),
              );
            }
            final entries = controller.timeline;
            return Column(
              children: [
                if (controller.errorNotice != null)
                  Padding(
                    padding: EdgeInsets.all(SgTokens.space[2]),
                    child: SgBanner(
                      key: const ValueKey('sg-thread-send-failed'),
                      variant: SgBannerVariant.warning,
                      message: controller.errorNotice == 'offline'
                          ? l10n.threadOffline
                          : controller.errorNotice == 'permission'
                          ? l10n.threadPermission
                          : l10n.threadSendFailed,
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    key: const ValueKey('sg-thread-messages'),
                    padding: EdgeInsets.all(SgTokens.space[2]),
                    itemCount: entries.length,
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      return _ThreadBubble(
                        key: ValueKey('sg-thread-message-${entry.id}'),
                        entry: entry,
                        l10n: l10n,
                        isRoot: index == 0,
                      );
                    },
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  child: Row(
                    children: [
                      Expanded(
                        child: SgTextField(
                          key: const ValueKey('sg-thread-input'),
                          controller: _input,
                          hintText: l10n.threadReplyHint,
                          semanticLabel: l10n.threadReplyHint,
                          maxLines: 3,
                        ),
                      ),
                      SizedBox(width: SgTokens.space[1]),
                      SgPrimaryButton(
                        key: const ValueKey('sg-thread-send'),
                        label: l10n.threadSend,
                        onPressed: controller.sending
                            ? null
                            : () => unawaited(_send()),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ThreadBubble extends StatelessWidget {
  const _ThreadBubble({
    super.key,
    required this.entry,
    required this.l10n,
    required this.isRoot,
  });

  final SgTimelineEntry entry;
  final SgLocalizations l10n;
  final bool isRoot;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final outgoing = entry.direction == SgMessageDirection.outgoing;
    return Align(
      alignment: outgoing
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: SgTokens.component.bubbleMaxWidth,
        ),
        margin: EdgeInsets.only(bottom: SgTokens.space[1]),
        padding: EdgeInsets.all(SgTokens.space[2]),
        decoration: BoxDecoration(
          color: outgoing ? theme.vault : theme.s1,
          borderRadius: BorderRadius.circular(SgTokens.radius['bubble']!),
          border: Border.all(
            color: isRoot ? theme.accentFill : theme.line,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isRoot)
              SgBidiText(
                l10n.threadTitle,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: theme.accentFill),
              ),
            if (entry.isKept)
              Padding(
                padding: EdgeInsets.only(bottom: SgTokens.space[0]),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SgIcon(
                      'archive',
                      size: SgTokens.component.bubbleIcon,
                      color: theme.text2,
                    ),
                    SizedBox(width: SgTokens.space[0]),
                    SgBidiText(
                      l10n.keptBadge,
                      style: Theme.of(
                        context,
                      ).textTheme.labelSmall?.copyWith(color: theme.text2),
                    ),
                  ],
                ),
              ),
            SgBidiText(
              entry.isTombstone ? '' : entry.text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: outgoing ? theme.onVault : theme.text,
              ),
              direction: Directionality.of(context),
            ),
            if (entry.isTombstone)
              SgBidiText(
                l10n.editHistoryEmpty,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: theme.text2),
              ),
          ],
        ),
      ),
    );
  }
}
