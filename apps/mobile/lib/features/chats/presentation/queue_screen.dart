// @summary Waiting-to-send queue screen SCR-034 at /chats/queue: waiting count, reorder, cancel, manual retry, Wi-Fi-only and send-now with loading, empty, error, offline and permission states.
// SG:SCR-034 — waiting-to-send queue screen at /chats/queue with reorder, cancel and send-now.
// SG:NET-06 — queue view shows the waiting count and supports reorder, cancel and send-now.
// SG:MSG-09 — true state per message, automatic retry countdown, manual retry and send later on Wi-Fi for large items.
// SG:STG-07 — waiting-to-send queue setting opens this view.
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
import '../../../shared/sg_identity.dart';
import '../../../shared/sg_indicators.dart';
import '../application/sg_chat_controller.dart';
import '../application/sg_messaging_providers.dart';

class SgWaitingQueueScreen extends ConsumerStatefulWidget {
  const SgWaitingQueueScreen({super.key, this.controller});

  final SgWaitingQueueController? controller;

  @override
  ConsumerState<SgWaitingQueueScreen> createState() =>
      _SgWaitingQueueScreenState();
}

class _SgWaitingQueueScreenState extends ConsumerState<SgWaitingQueueScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    if (widget.controller != null) {
      return _QueueBody(controller: widget.controller!);
    }
    final async = ref.watch(sgWaitingQueueProvider);
    return async.when(
      loading: () => _QueueScaffold(
        child: Padding(
          key: const ValueKey('sg-queue-loading'),
          padding: EdgeInsets.all(SgTokens.space[3]),
          child: const Column(
            children: [
              SgSkeleton(variant: SgSkeletonVariant.listRow),
              SgSkeleton(variant: SgSkeletonVariant.listRow),
              SgSkeleton(variant: SgSkeletonVariant.listRow),
            ],
          ),
        ),
      ),
      error: (error, stack) => _QueueScaffold(
        child: _QueueStatePanel(
          key: const ValueKey('sg-queue-error'),
          title: l10n.queueError,
          actionLabel: l10n.queueRetry,
          onAction: () => ref.invalidate(sgWaitingQueueProvider),
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _QueueScaffold(
            child: _QueueStatePanel(
              key: const ValueKey('sg-queue-permission'),
              title: l10n.chatPermissionDenied,
            ),
          );
        }
        return _QueueBody(controller: controller);
      },
    );
  }
}

class _QueueScaffold extends StatelessWidget {
  const _QueueScaffold({required this.child, this.actions});

  final Widget child;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return Scaffold(
      key: const ValueKey('sg-queue-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(l10n.queueTitle),
        actions: actions,
      ),
      body: SafeArea(child: child),
    );
  }
}

class _QueueBody extends StatelessWidget {
  const _QueueBody({required this.controller});

  final SgWaitingQueueController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final status = controller.status;
        Widget child;
        if (status == SgQueueStatus.loading) {
          child = Padding(
            key: const ValueKey('sg-queue-loading'),
            padding: EdgeInsets.all(SgTokens.space[3]),
            child: const Column(
              children: [
                SgSkeleton(variant: SgSkeletonVariant.listRow),
                SgSkeleton(variant: SgSkeletonVariant.listRow),
                SgSkeleton(variant: SgSkeletonVariant.listRow),
              ],
            ),
          );
        } else if (status == SgQueueStatus.offline) {
          child = _QueueStatePanel(
            key: const ValueKey('sg-queue-offline'),
            title: l10n.queueOffline,
            icon: 'cloud-slash',
            actionLabel: l10n.queueRetry,
            onAction: () => unawaited(controller.refresh()),
          );
        } else if (status == SgQueueStatus.permissionDenied) {
          child = _QueueStatePanel(
            key: const ValueKey('sg-queue-permission'),
            title: l10n.queuePermissionDenied,
            icon: 'lock-key',
          );
        } else if (status == SgQueueStatus.error) {
          child = _QueueStatePanel(
            key: const ValueKey('sg-queue-error'),
            title: l10n.queueError,
            actionLabel: l10n.queueRetry,
            onAction: () => unawaited(controller.refresh()),
          );
        } else if (status == SgQueueStatus.empty) {
          child = Center(
            child: Padding(
              padding: EdgeInsets.all(SgTokens.space[4]),
              child: SgEmptyState(
                key: const ValueKey('sg-queue-empty'),
                variant: SgEmptyStateVariant.chat,
                title: l10n.queueEmptyTitle,
                message: l10n.queueEmptyBody,
              ),
            ),
          );
        } else {
          child = _QueueList(controller: controller);
        }
        return _QueueScaffold(
          actions: [
            SgIconButton(
              key: const ValueKey('sg-queue-refresh'),
              icon: 'clock-counter-clockwise',
              semanticLabel: l10n.queueRetry,
              onPressed: controller.busy
                  ? null
                  : () => unawaited(controller.refresh()),
            ),
          ],
          child: Column(
            children: [
              if (controller.offlineBanner)
                Padding(
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  child: SgBanner(
                    key: const ValueKey('sg-queue-offline-banner'),
                    variant: SgBannerVariant.warning,
                    message: l10n.queueOffline,
                    actionLabel: l10n.queueRetry,
                    onAction: controller.busy
                        ? null
                        : () => unawaited(controller.retryDelivery()),
                  ),
                ),
              if (controller.permissionBanner)
                Padding(
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  child: SgBanner(
                    key: const ValueKey('sg-queue-permission-banner'),
                    variant: SgBannerVariant.warning,
                    message: l10n.queuePermissionDenied,
                  ),
                ),
              Expanded(child: child),
            ],
          ),
        );
      },
    );
  }
}

class _QueueStatePanel extends StatelessWidget {
  const _QueueStatePanel({
    super.key,
    required this.title,
    this.icon = 'shield-warning',
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String icon;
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
            SgBidiText(
              title,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: theme.text),
              textAlign: TextAlign.center,
              direction: Directionality.of(context),
            ),
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: SgTokens.space[3]),
              SgGhostButton(
                key: const ValueKey('sg-queue-retry'),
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

class _QueueList extends StatelessWidget {
  const _QueueList({required this.controller});

  final SgWaitingQueueController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final items = controller.items;
    return ListView(
      key: const ValueKey('sg-queue-list'),
      padding: EdgeInsets.all(SgTokens.space[2]),
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            SgTokens.space[1],
            SgTokens.space[1],
            SgTokens.space[1],
            SgTokens.space[2],
          ),
          child: SgBidiText(
            l10n.queueWaitingCount(items.length),
            key: const ValueKey('sg-queue-count'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: SgTheme.of(context).text,
              fontWeight: FontWeight.w600,
            ),
            direction: Directionality.of(context),
          ),
        ),
        for (var i = 0; i < items.length; i++)
          _QueueTile(
            key: ValueKey('sg-queue-item-${items[i].messageId}'),
            item: items[i],
            index: i,
            total: items.length,
            controller: controller,
            l10n: l10n,
          ),
      ],
    );
  }
}

class _QueueTile extends StatelessWidget {
  const _QueueTile({
    super.key,
    required this.item,
    required this.index,
    required this.total,
    required this.controller,
    required this.l10n,
  });

  final SgQueueItem item;
  final int index;
  final int total;
  final SgWaitingQueueController controller;
  final SgLocalizations l10n;

  String _statusText(BuildContext context, int nowMs) {
    if (item.wifiOnly) return l10n.queueWaitingForWifi;
    if (item.messageState == SgMessageState.failed ||
        item.messageState == SgMessageState.cancelled) {
      return l10n.queueStatusNotSent;
    }
    final remaining = item.nextAttemptAtMs - nowMs;
    if (item.attempts > 0 && remaining > 0) {
      final seconds = (remaining / 1000).ceil();
      return l10n.queueStatusRetrying(seconds);
    }
    return l10n.queueStatusWaiting;
  }

  String _kindLabel() => switch (item.kind) {
    SgMessageKind.edit => l10n.queueKindEdit,
    SgMessageKind.delete => l10n.queueKindDelete,
    SgMessageKind.reaction => l10n.queueKindReaction,
    SgMessageKind.contact => l10n.chatContactCard,
    SgMessageKind.voice => l10n.voiceNoteLabel,
    SgMessageKind.text ||
    SgMessageKind.typing ||
    SgMessageKind.activity ||
    SgMessageKind.presence ||
    SgMessageKind.receipt ||
    SgMessageKind.keepRequest ||
    SgMessageKind.keepResponse => '',
  };

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final l10n = this.l10n;
    final nowMs = controller.clockMs();
    final kind = _kindLabel();
    final preview = kind.isEmpty
        ? item.preview
        : (item.preview.isEmpty ? kind : '$kind: ${item.preview}');
    final status = _statusText(context, nowMs);
    return Padding(
      padding: EdgeInsets.only(bottom: SgTokens.space[2]),
      child: SgCard(
        variant: SgCardVariant.outlined,
        padding: EdgeInsets.all(SgTokens.space[2]),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SgBidiText(
                  item.chatId,
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: theme.text2),
                  direction: Directionality.of(context),
                ),
                SizedBox(height: SgTokens.space[0] / 2),
                SgBidiText(
                  preview,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: theme.text),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  direction: Directionality.of(context),
                ),
              ],
            ),
            SizedBox(height: SgTokens.space[1]),
            Wrap(
              spacing: SgTokens.space[0],
              runSpacing: SgTokens.space[0],
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SgChip(
                  key: ValueKey('sg-queue-status-${item.messageId}'),
                  label: status,
                  variant: SgChipVariant.assist,
                  icon: item.wifiOnly
                      ? 'wifi-high'
                      : item.messageState == SgMessageState.failed
                      ? 'shield-warning'
                      : 'clock-countdown',
                ),
                if (item.isLarge)
                  SgChip(
                    key: ValueKey('sg-queue-wifi-${item.messageId}'),
                    label: l10n.queueSendLaterWifi,
                    variant: SgChipVariant.filter,
                    selected: item.wifiOnly,
                    onSelected: (selected) => unawaited(
                      controller.setWifiOnly(item.messageId, selected),
                    ),
                  ),
              ],
            ),
            if (item.isLarge)
              Padding(
                padding: EdgeInsets.only(top: SgTokens.space[0]),
                child: SgBidiText(
                  l10n.queueWifiOnlyHint,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: theme.text2),
                  direction: Directionality.of(context),
                ),
              ),
            SizedBox(height: SgTokens.space[1]),
            Wrap(
              spacing: SgTokens.space[0],
              runSpacing: SgTokens.space[0],
              children: [
                SgIconButton(
                  key: ValueKey('sg-queue-up-${item.messageId}'),
                  icon: 'arrow-bend-up-left',
                  semanticLabel: l10n.queueMoveUp,
                  onPressed: index == 0
                      ? null
                      : () => unawaited(controller.move(item.messageId, -1)),
                ),
                SgIconButton(
                  key: ValueKey('sg-queue-down-${item.messageId}'),
                  icon: 'arrow-bend-up-right',
                  semanticLabel: l10n.queueMoveDown,
                  onPressed: index == total - 1
                      ? null
                      : () => unawaited(controller.move(item.messageId, 1)),
                ),
                SgIconButton(
                  key: ValueKey('sg-queue-retry-${item.messageId}'),
                  icon: 'clock-counter-clockwise',
                  semanticLabel: l10n.queueRetry,
                  onPressed: () => unawaited(controller.retry(item.messageId)),
                ),
                SgIconButton(
                  key: ValueKey('sg-queue-send-now-${item.messageId}'),
                  icon: 'paper-plane-tilt',
                  semanticLabel: l10n.queueSendNow,
                  variant: SgIconButtonVariant.filled,
                  onPressed: () =>
                      unawaited(controller.sendNow(item.messageId)),
                ),
                SgIconButton(
                  key: ValueKey('sg-queue-cancel-${item.messageId}'),
                  icon: 'trash',
                  semanticLabel: l10n.queueCancel,
                  onPressed: () => unawaited(controller.cancel(item.messageId)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
