// @summary Thread view SCR-044 at /chats/{chatId}/thread/{msgId}: root message, replies with participants and unread dot, follow toggle and a reply composer with all states.
// SG:SCR-044 — Thread view screen at /chats/{chatId}/thread/{msgId}.
// SG:MSG-25 — side thread replies, participants, unread dot, follow toggle and reply composer.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../application/sg_message_structure_controller.dart';
import '../application/sg_messaging_providers.dart';
import 'chat_list_widgets.dart';

class SgThreadScreen extends ConsumerStatefulWidget {
  const SgThreadScreen({
    super.key,
    required this.chatId,
    required this.rootMessageId,
    this.controller,
  });

  final String chatId;
  final String rootMessageId;
  final SgThreadController? controller;

  @override
  ConsumerState<SgThreadScreen> createState() => _SgThreadScreenState();
}

class _SgThreadScreenState extends ConsumerState<SgThreadScreen> {
  @override
  void initState() {
    super.initState();
    final controller = widget.controller;
    if (controller != null) {
      unawaited(controller.load(markRead: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final explicit = widget.controller;
    if (explicit != null) {
      return _ThreadBody(controller: explicit);
    }
    final async = ref.watch(
      sgThreadControllerProvider('${widget.chatId}|${widget.rootMessageId}'),
    );
    return async.when(
      loading: () => _ThreadScaffold(
        child: const SgSkeletonList(),
      ),
      error: (error, stack) => _ThreadScaffold(
        child: SgChatStatePanel(
          key: const ValueKey('sg-thread-error'),
          title: l10n.threadError,
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _ThreadScaffold(
            child: SgChatStatePanel(
              key: const ValueKey('sg-thread-not-found'),
              title: l10n.threadNotFound,
            ),
          );
        }
        return _ThreadBody(controller: controller);
      },
    );
  }
}

class SgSkeletonList extends StatelessWidget {
  const SgSkeletonList({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(SgTokens.space[3]),
      child: const Column(
        key: ValueKey('sg-thread-loading'),
        children: [
          SgSkeleton(variant: SgSkeletonVariant.listRow),
          SizedBox(height: 8),
          SgSkeleton(variant: SgSkeletonVariant.listRow),
          SizedBox(height: 8),
          SgSkeleton(variant: SgSkeletonVariant.listRow),
        ],
      ),
    );
  }
}

class _ThreadScaffold extends StatelessWidget {
  const _ThreadScaffold({required this.child});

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
        title: SgBidiText(
          l10n.threadTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(child: child),
    );
  }
}

class _ThreadBody extends StatefulWidget {
  const _ThreadBody({required this.controller});

  final SgThreadController controller;

  @override
  State<_ThreadBody> createState() => _ThreadBodyState();
}

class _ThreadBodyState extends State<_ThreadBody> {
  final TextEditingController _composer = TextEditingController();
  bool _canSend = false;

  @override
  void initState() {
    super.initState();
    if (widget.controller.status == SgStructureStatus.loading &&
        widget.controller.view == null) {
      unawaited(widget.controller.load(markRead: true));
    }
  }

  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _composer.text;
    if (text.trim().isEmpty) return;
    final ok = await widget.controller.sendReply(text);
    if (ok && mounted) {
      _composer.clear();
      setState(() => _canSend = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        final view = controller.view;
        Widget body;
        switch (controller.status) {
          case SgStructureStatus.loading:
            body = const SgSkeletonList();
          case SgStructureStatus.offline:
            body = SgChatStatePanel(
              key: const ValueKey('sg-thread-offline'),
              title: l10n.threadOffline,
              icon: 'chat-circle-dots',
              actionLabel: l10n.editHistoryRetry,
              actionKey: const ValueKey('sg-thread-retry'),
              onAction: () => unawaited(controller.load()),
            );
          case SgStructureStatus.permissionDenied:
          case SgStructureStatus.error:
            if (controller.errorCode == 'thread_not_found') {
              body = SgChatStatePanel(
                key: const ValueKey('sg-thread-not-found'),
                title: l10n.threadNotFound,
                icon: 'chat-circle-dots',
              );
            } else {
              body = SgChatStatePanel(
                key: const ValueKey('sg-thread-error'),
                title: l10n.threadError,
                actionLabel: l10n.editHistoryRetry,
                actionKey: const ValueKey('sg-thread-retry'),
                onAction: () => unawaited(controller.load()),
              );
            }
          case SgStructureStatus.empty:
          case SgStructureStatus.ready:
            if (view == null) {
              body = SgChatStatePanel(
                key: const ValueKey('sg-thread-not-found'),
                title: l10n.threadNotFound,
              );
            } else {
              body = Column(
                children: [
                  Expanded(
                    child: ListView(
                      key: const ValueKey('sg-thread-list'),
                      padding: EdgeInsets.all(SgTokens.space[3]),
                      children: [
                        if (view.root != null)
                          _ThreadBubble(
                            key: const ValueKey('sg-thread-root'),
                            message: view.root!,
                            label: l10n.threadRootLabel,
                            isRoot: true,
                            locked: view.lockedIds.contains(view.root!.id),
                          ),
                        if (view.participants.isNotEmpty)
                          Padding(
                            padding: EdgeInsets.only(
                              top: SgTokens.space[2],
                              bottom: SgTokens.space[1],
                            ),
                            child: SgBidiText(
                              l10n.threadParticipants(
                                view.participants
                                    .map(
                                      (id) => id == 'self'
                                          ? l10n.threadSelfLabel
                                          : l10n.threadOtherLabel,
                                    )
                                    .toSet()
                                    .join(', '),
                              ),
                              key: const ValueKey('sg-thread-participants'),
                              style: Theme.of(
                                context,
                              ).textTheme.labelSmall?.copyWith(
                                color: theme.text2,
                              ),
                            ),
                          ),
                        if (view.unread)
                          Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: SgTokens.space[1],
                            ),
                            child: Row(
                              key: const ValueKey('sg-thread-unread'),
                              children: [
                                Container(
                                  width: SgTokens.space[2],
                                  height: SgTokens.space[2],
                                  decoration: BoxDecoration(
                                    color: theme.accentFill,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                SizedBox(width: SgTokens.space[1]),
                                SgBidiText(
                                  l10n.threadUnread,
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(color: theme.accentFill),
                                ),
                              ],
                            ),
                          ),
                        if (view.replies.isEmpty)
                          Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: SgTokens.space[4],
                            ),
                            child: SgBidiText(
                              l10n.threadEmpty,
                              key: const ValueKey('sg-thread-empty'),
                              textAlign: TextAlign.center,
                              style: Theme.of(
                                context,
                              ).textTheme.bodyMedium?.copyWith(
                                color: theme.text2,
                              ),
                            ),
                          )
                        else
                          for (final reply in view.replies)
                            _ThreadBubble(
                              key: ValueKey('sg-thread-reply-${reply.id}'),
                              message: reply,
                              label: reply.direction ==
                                      SgMessageDirection.outgoing
                                  ? l10n.threadSelfLabel
                                  : l10n.threadOtherLabel,
                              locked: view.lockedIds.contains(reply.id),
                            ),
                        if (controller.errorCode != null &&
                            controller.errorCode != 'thread_not_found')
                          Padding(
                            padding: EdgeInsets.only(top: SgTokens.space[2]),
                            child: SgBidiText(
                              l10n.keepError,
                              key: const ValueKey('sg-thread-send-error'),
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: theme.danger),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.all(SgTokens.space[2]),
                    decoration: BoxDecoration(
                      color: theme.bg,
                      border: Border(top: BorderSide(color: theme.line)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SgTextField(
                          key: const ValueKey('sg-thread-input'),
                          controller: _composer,
                          hintText: l10n.threadReplyHint,
                          semanticLabel: l10n.threadReplyHint,
                          maxLines: 3,
                          onChanged: (value) {
                            final can = value.trim().isNotEmpty;
                            if (can != _canSend) {
                              setState(() => _canSend = can);
                            }
                          },
                        ),
                        SizedBox(height: SgTokens.space[1]),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: SgPrimaryButton(
                            key: const ValueKey('sg-thread-send'),
                            label: l10n.threadSend,
                            loading: controller.sending,
                            onPressed: _canSend && !controller.sending
                                ? () => unawaited(_send())
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }
        }
        final showFollow =
            view != null &&
            (controller.status == SgStructureStatus.ready ||
                controller.status == SgStructureStatus.empty);
        if (!showFollow) {
          return _ThreadScaffold(child: body);
        }
        return _ThreadScaffold(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: SgTokens.space[3],
                  vertical: SgTokens.space[1],
                ),
                child: Row(
                  children: [
                    Flexible(
                      child: SgTonalButton(
                        key: const ValueKey('sg-thread-follow'),
                        label: view.followed
                            ? l10n.threadUnfollow
                            : l10n.threadFollow,
                        onPressed: controller.followBusy
                            ? null
                            : () => unawaited(controller.toggleFollow()),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: body),
            ],
          ),
        );
      },
    );
  }
}

class _ThreadBubble extends StatelessWidget {
  const _ThreadBubble({
    super.key,
    required this.message,
    required this.label,
    this.isRoot = false,
    this.locked = false,
  });

  final SgStoredMessage message;
  final String label;
  final bool isRoot;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final l10n = SgLocalizations.of(context);
    final outgoing = message.direction == SgMessageDirection.outgoing;
    return Align(
      alignment: outgoing
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        margin: EdgeInsets.only(bottom: SgTokens.space[2]),
        padding: EdgeInsets.all(SgTokens.space[2]),
        constraints: BoxConstraints(
          maxWidth: SgTokens.component.bubbleMaxWidth,
        ),
        decoration: BoxDecoration(
          color: isRoot
              ? theme.s2
              : outgoing
              ? theme.vault
              : theme.s1,
          borderRadius: BorderRadius.circular(SgTokens.radius['bubble']!),
          border: Border.all(color: isRoot ? theme.accentFill : theme.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SgBidiText(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: outgoing && !isRoot ? theme.onVault : theme.accentFill,
              ),
            ),
            SizedBox(height: SgTokens.space[0]),
            SgBidiText(
              locked ? l10n.rulesLockedMessage : message.body,
              key: locked ? ValueKey('sg-thread-locked-${message.id}') : null,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: locked
                    ? theme.text2
                    : outgoing && !isRoot
                    ? theme.onVault
                    : theme.text,
              ),
              direction: Directionality.of(context),
            ),
            if (message.keptCopy && !locked) ...[
              SizedBox(height: SgTokens.space[0]),
              SgIcon(
                'seal-check',
                size: SgTokens.space[4],
                color: outgoing && !isRoot ? theme.onVault : theme.success,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
