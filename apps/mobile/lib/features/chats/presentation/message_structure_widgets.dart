// @summary Sheets and small widgets for P07B-S04: edit history sheet SCR-047 with before/after word-level diff, Keep this message consent sheet SCR-048, message link sheet, the kept badge and the thread summary chip.
// SG:SCR-047 — Edit history sheet with version list, before/after word-level diff and rule-lock state.
// SG:SCR-048 — Keep this message consent sheet with who asked, how long, one-tap approve and decline.
// SG:MSG-23 — kept badge shown on both sides and keep request states.
// SG:MSG-24 — respects Message Rules: locked messages show no history.
// SG:MSG-25 — thread chip with reply count, participants and unread dot.
// SG:MSG-30 — message link sheet with copy action and private note.
import 'dart:async';

import 'package:flutter/services.dart';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_message_structure.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_message_structure_controller.dart';

/// Small "Kept" badge shown on a message when a keep request is approved on
/// both sides. SG:MSG-23
class SgKeptBadge extends StatelessWidget {
  const SgKeptBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: SgTokens.space[1],
        vertical: SgTokens.space[0],
      ),
      decoration: BoxDecoration(
        color: theme.s2,
        borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
        border: Border.all(color: theme.success),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SgIcon('seal-check', size: SgTokens.space[4], color: theme.success),
          SizedBox(width: SgTokens.space[0]),
          SgBidiText(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: theme.text),
          ),
        ],
      ),
    );
  }
}

/// Thread summary chip shown under a root message: reply count, participants
/// and an unread dot. SG:MSG-25
class SgThreadChip extends StatelessWidget {
  const SgThreadChip({
    super.key,
    required this.summary,
    required this.l10n,
    required this.chatTitle,
    this.onTap,
  });

  final SgThreadSummary summary;
  final SgLocalizations l10n;
  final String chatTitle;
  final VoidCallback? onTap;

  String get _participantLabel {
    final names = summary.participants
        .map((id) => id == 'self' ? l10n.threadSelfLabel : chatTitle)
        .toSet()
        .toList(growable: false);
    return l10n.threadParticipants(names.join(', '));
  }

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return SgPressable(
      key: ValueKey('sg-thread-chip-${summary.rootMessageId}'),
      onTap: onTap,
      semanticLabel: l10n.threadReplyCount(summary.replyCount),
      borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
      builder: (context, state) {
        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: SgTokens.space[1],
            vertical: SgTokens.space[0],
          ),
          decoration: BoxDecoration(
            color: theme.s1,
            borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
            border: Border.all(color: theme.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SgIcon(
                'chat-circle-dots',
                size: SgTokens.space[4],
                color: theme.accentFill,
              ),
              SizedBox(width: SgTokens.space[0]),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SgBidiText(
                      l10n.threadReplyCount(summary.replyCount),
                      key: ValueKey('sg-thread-count-${summary.rootMessageId}'),
                      style: Theme.of(
                        context,
                      ).textTheme.labelSmall?.copyWith(color: theme.text),
                    ),
                    SgBidiText(
                      _participantLabel,
                      style: Theme.of(
                        context,
                      ).textTheme.labelSmall?.copyWith(color: theme.text2),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (summary.unread) ...[
                SizedBox(width: SgTokens.space[1]),
                Semantics(
                  label: l10n.threadUnread,
                  child: Container(
                    key: ValueKey('sg-thread-unread-${summary.rootMessageId}'),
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
        );
      },
    );
  }
}

/// One before/after diff block with word-level highlights. SG:MSG-24
class SgEditDiffView extends StatelessWidget {
  const SgEditDiffView({super.key, required this.diff});

  final SgEditDiff diff;

  Widget _line(BuildContext context, String label, List<SgDiffPart> parts) {
    final theme = SgTheme.of(context);
    final base = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: theme.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SgBidiText(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: theme.text2),
        ),
        SizedBox(height: SgTokens.space[0]),
        Text.rich(
          TextSpan(
            style: base,
            children: <InlineSpan>[
              for (final part in parts)
                TextSpan(
                  text: '${part.text} ',
                  style: part.changed
                      ? TextStyle(
                          color: theme.text,
                          backgroundColor: theme.warning.withValues(
                            alpha: SgTokens.opacity.tint,
                          ),
                          fontWeight: FontWeight.w600,
                        )
                      : null,
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _line(context, l10n.editHistoryBefore, diff.before),
        SizedBox(height: SgTokens.space[1]),
        _line(context, l10n.editHistoryAfter, diff.after),
      ],
    );
  }
}

/// Opens SCR-047 edit history sheet for one edited message. Respects Message
/// Rules: a locked message shows the locked notice and no history. SG:MSG-24
Future<void> showSgEditHistorySheet(
  BuildContext context, {
  required SgStructureController controller,
  required SgTimelineEntry entry,
  bool locked = false,
}) async {
  final l10n = SgLocalizations.of(context);
  await controller.loadEditHistory(entry.id, locked: locked);
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SizedBox(
      height: MediaQuery.of(sheetContext).size.height * 0.85,
      child: SgBottomSheet(
        title: l10n.editHistoryTitle,
        onClose: () => Navigator.of(sheetContext).pop(),
        closeLabel: l10n.chatMenuClose,
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => SingleChildScrollView(
            key: const ValueKey('sg-edit-history-sheet'),
            padding: EdgeInsets.fromLTRB(
              SgTokens.space[3],
              0,
              SgTokens.space[3],
              SgTokens.space[3],
            ),
            child: _EditHistoryBody(controller: controller, entry: entry),
          ),
        ),
      ),
    ),
  );
}

class _EditHistoryBody extends StatelessWidget {
  const _EditHistoryBody({required this.controller, required this.entry});

  final SgStructureController controller;
  final SgTimelineEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    Widget notice(String text, {Key? key}) => Padding(
      padding: EdgeInsets.symmetric(vertical: SgTokens.space[3]),
      child: SgBidiText(
        text,
        key: key,
        textAlign: TextAlign.center,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: theme.text2),
      ),
    );
    switch (controller.editStatus) {
      case SgStructureStatus.loading:
        return const Column(
          key: ValueKey('sg-edit-history-loading'),
          children: [
            SgSkeleton(variant: SgSkeletonVariant.listRow),
            SizedBox(height: 8),
            SgSkeleton(variant: SgSkeletonVariant.listRow),
          ],
        );
      case SgStructureStatus.offline:
        return Column(
          children: [
            notice(l10n.editHistoryOffline, key: const ValueKey('sg-edit-history-offline')),
            SgTonalButton(
              key: const ValueKey('sg-edit-history-retry'),
              label: l10n.editHistoryRetry,
              onPressed: () => unawaited(controller.loadEditHistory(entry.id)),
            ),
          ],
        );
      case SgStructureStatus.permissionDenied:
        if (controller.editErrorCode == 'rules_locked') {
          return notice(
            l10n.editHistoryLocked,
            key: const ValueKey('sg-edit-history-locked'),
          );
        }
        return notice(
          l10n.editHistoryError,
          key: const ValueKey('sg-edit-history-error'),
        );
      case SgStructureStatus.error:
        return Column(
          children: [
            notice(
              l10n.editHistoryError,
              key: const ValueKey('sg-edit-history-error'),
            ),
            SgTonalButton(
              key: const ValueKey('sg-edit-history-retry'),
              label: l10n.editHistoryRetry,
              onPressed: () => unawaited(controller.loadEditHistory(entry.id)),
            ),
          ],
        );
      case SgStructureStatus.empty:
        if (controller.editErrorCode == 'edit_history_off') {
          return notice(
            l10n.editHistoryOff,
            key: const ValueKey('sg-edit-history-off'),
          );
        }
        return notice(
          l10n.editHistoryEmpty,
          key: const ValueKey('sg-edit-history-empty'),
        );
      case SgStructureStatus.ready:
        final edits = controller.edits;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SgBidiText(
              l10n.editHistoryRulesNote,
              key: const ValueKey('sg-edit-history-rules-note'),
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: theme.text2),
            ),
            SizedBox(height: SgTokens.space[2]),
            Container(
              key: const ValueKey('sg-edit-history-current'),
              padding: EdgeInsets.all(SgTokens.space[2]),
              decoration: BoxDecoration(
                color: theme.s1,
                borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
                border: Border.all(color: theme.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SgBidiText(
                    l10n.editHistoryCurrent,
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(color: theme.accentFill),
                  ),
                  SizedBox(height: SgTokens.space[0]),
                  SgBidiText(
                    entry.text,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: theme.text),
                  ),
                ],
              ),
            ),
            SizedBox(height: SgTokens.space[2]),
            for (var i = 0; i < edits.length; i++) ...[
              Container(
                key: ValueKey('sg-edit-history-version-${edits[i].version}'),
                margin: EdgeInsets.only(bottom: SgTokens.space[2]),
                padding: EdgeInsets.all(SgTokens.space[2]),
                decoration: BoxDecoration(
                  color: theme.bg,
                  borderRadius: BorderRadius.circular(
                    SgTokens.radius['card']!,
                  ),
                  border: Border.all(color: theme.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SgBidiText(
                      l10n.editHistoryVersion(edits[i].version),
                      style: Theme.of(
                        context,
                      ).textTheme.labelMedium?.copyWith(color: theme.text),
                    ),
                    SizedBox(height: SgTokens.space[1]),
                    SgEditDiffView(
                      diff: sgWordDiff(
                        edits[i].body,
                        i + 1 < edits.length ? edits[i + 1].body : entry.text,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
    }
  }
}

/// Opens SCR-048 Keep this message consent sheet. [onChanged] runs after a
/// request or decision so the chat can refresh. SG:MSG-23
Future<void> showSgKeepConsentSheet(
  BuildContext context, {
  required SgStructureController controller,
  required SgTimelineEntry entry,
  required String chatTitle,
  bool alreadyKept = false,
  VoidCallback? onChanged,
}) async {
  final l10n = SgLocalizations.of(context);
  await controller.loadKeep(entry.id);
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SizedBox(
      height: MediaQuery.of(sheetContext).size.height * 0.8,
      child: SgBottomSheet(
        title: l10n.keepTitle,
        onClose: () => Navigator.of(sheetContext).pop(),
        closeLabel: l10n.chatMenuClose,
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => SingleChildScrollView(
            key: const ValueKey('sg-keep-sheet'),
            padding: EdgeInsets.fromLTRB(
              SgTokens.space[3],
              0,
              SgTokens.space[3],
              SgTokens.space[3],
            ),
            child: _KeepConsentBody(
              controller: controller,
              entry: entry,
              chatTitle: chatTitle,
              alreadyKept: alreadyKept,
              onChanged: onChanged,
            ),
          ),
        ),
      ),
    ),
  );
}

class _KeepConsentBody extends StatefulWidget {
  const _KeepConsentBody({
    required this.controller,
    required this.entry,
    required this.chatTitle,
    required this.alreadyKept,
    this.onChanged,
  });

  final SgStructureController controller;
  final SgTimelineEntry entry;
  final String chatTitle;
  final bool alreadyKept;
  final VoidCallback? onChanged;

  @override
  State<_KeepConsentBody> createState() => _KeepConsentBodyState();
}

class _KeepConsentBodyState extends State<_KeepConsentBody> {
  int _duration = sgKeepDurationSeconds[1];

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final controller = widget.controller;
    String durationLabel(int seconds) =>
        l10n.getString(sgKeepDurationLabelKey(seconds));
    Widget notice(String text, {Key? key}) => Padding(
      padding: EdgeInsets.symmetric(vertical: SgTokens.space[2]),
      child: SgBidiText(
        text,
        key: key,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: theme.text2),
      ),
    );
    if (controller.keepStatus == SgStructureStatus.loading) {
      return const Column(
        key: ValueKey('sg-keep-loading'),
        children: [
          SgSkeleton(variant: SgSkeletonVariant.listRow),
          SizedBox(height: 8),
          SgSkeleton(variant: SgSkeletonVariant.listRow),
        ],
      );
    }
    if (controller.keepStatus == SgStructureStatus.offline) {
      return Column(
        children: [
          notice(l10n.keepOffline, key: const ValueKey('sg-keep-offline')),
          SgTonalButton(
            key: const ValueKey('sg-keep-retry'),
            label: l10n.editHistoryRetry,
            onPressed: () => unawaited(controller.loadKeep(widget.entry.id)),
          ),
        ],
      );
    }
    if (controller.keepStatus == SgStructureStatus.error ||
        controller.keepStatus == SgStructureStatus.permissionDenied) {
      return Column(
        children: [
          notice(
            controller.keepErrorCode == 'keep_disabled'
                ? l10n.keepDisabled
                : l10n.keepError,
            key: const ValueKey('sg-keep-error'),
          ),
          SgTonalButton(
            key: const ValueKey('sg-keep-retry'),
            label: l10n.editHistoryRetry,
            onPressed: () => unawaited(controller.loadKeep(widget.entry.id)),
          ),
        ],
      );
    }
    final request = controller.keepRequest;
    if (widget.alreadyKept ||
        (request != null && request.state == SgKeepRequestState.approved)) {
      return Column(
        key: const ValueKey('sg-keep-approved'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SgIcon(
                'seal-check',
                size: SgTokens.space[5],
                color: theme.success,
              ),
              SizedBox(width: SgTokens.space[1]),
              Expanded(
                child: SgBidiText(
                  l10n.keepApproved,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: theme.text),
                ),
              ),
            ],
          ),
          SizedBox(height: SgTokens.space[1]),
          notice(l10n.keepApprovedNote),
        ],
      );
    }
    if (request != null &&
        request.state == SgKeepRequestState.pending &&
        request.askedBySelf) {
      return Column(
        key: const ValueKey('sg-keep-pending-self'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          notice(
            l10n.keepAskedBySelf(durationLabel(request.durationSeconds)),
          ),
          SizedBox(height: SgTokens.space[1]),
          SgBidiText(
            l10n.keepWaitingShort,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: theme.accentFill),
          ),
          SizedBox(height: SgTokens.space[2]),
          SgTonalButton(
            key: const ValueKey('sg-keep-sender-approve'),
            label: l10n.keepApprove,
            onPressed: () {
              unawaited(
                controller
                    .recordKeepDecision(widget.entry.id, true)
                    .then((_) => widget.onChanged?.call()),
              );
            },
          ),
        ],
      );
    }
    if (request != null &&
        request.state == SgKeepRequestState.pending &&
        !request.askedBySelf) {
      return Column(
        key: const ValueKey('sg-keep-asked-other'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          notice(
            l10n.keepAskedByOther(
              widget.chatTitle,
              durationLabel(request.durationSeconds),
            ),
          ),
          SizedBox(height: SgTokens.space[2]),
          SgPrimaryButton(
            key: const ValueKey('sg-keep-approve'),
            label: l10n.keepApprove,
            onPressed: () {
              unawaited(
                controller
                    .decideKeep(request, true)
                    .then((_) => widget.onChanged?.call()),
              );
            },
          ),
          SizedBox(height: SgTokens.space[1]),
          SgGhostButton(
            key: const ValueKey('sg-keep-decline'),
            label: l10n.keepDecline,
            onPressed: () {
              unawaited(
                controller
                    .decideKeep(request, false)
                    .then((_) => widget.onChanged?.call()),
              );
            },
          ),
        ],
      );
    }
    if (!controller.keepAllowed) {
      return notice(
        l10n.keepDisabled,
        key: const ValueKey('sg-keep-disabled'),
      );
    }
    return Column(
      key: const ValueKey('sg-keep-form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        notice(l10n.keepIntro, key: const ValueKey('sg-keep-intro')),
        if (request != null && request.state == SgKeepRequestState.declined)
          notice(
            l10n.keepDeclined,
            key: const ValueKey('sg-keep-declined'),
          ),
        Wrap(
          spacing: SgTokens.space[1],
          runSpacing: SgTokens.space[1],
          children: [
            for (final seconds in sgKeepDurationSeconds)
              SgTonalButton(
                key: ValueKey('sg-keep-duration-$seconds'),
                label: durationLabel(seconds),
                onPressed: () => setState(() => _duration = seconds),
              ),
          ],
        ),
        SizedBox(height: SgTokens.space[2]),
        SgPrimaryButton(
          key: const ValueKey('sg-keep-ask'),
          label: l10n.keepAskButton,
          onPressed: () {
            unawaited(
              controller
                  .requestKeep(widget.entry.id, _duration)
                  .then((_) => widget.onChanged?.call()),
            );
          },
        ),
      ],
    );
  }
}

extension on SgLocalizations {
  String getString(String key) => switch (key) {
    'keepDurationForever' => keepDurationForever,
    'keepDuration7d' => keepDuration7d,
    _ => keepDuration30d,
  };
}

/// Opens the private message link sheet. Creates a link when needed and copies
/// it to the clipboard. SG:MSG-30
Future<void> showSgMessageLinkSheet(
  BuildContext context, {
  required SgStructureController controller,
  required SgTimelineEntry entry,
}) async {
  final l10n = SgLocalizations.of(context);
  await controller.createLink(entry.id);
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SizedBox(
      height: MediaQuery.of(sheetContext).size.height * 0.6,
      child: SgBottomSheet(
        title: l10n.linkTitle,
        onClose: () => Navigator.of(sheetContext).pop(),
        closeLabel: l10n.chatMenuClose,
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final theme = SgTheme.of(context);
            final link = controller.link;
            if (controller.linkStatus == SgStructureStatus.loading) {
              return const Padding(
                key: ValueKey('sg-link-loading'),
                padding: EdgeInsets.all(16),
                child: SgSkeleton(variant: SgSkeletonVariant.listRow),
              );
            }
            if (controller.linkStatus != SgStructureStatus.ready ||
                link == null) {
              return Padding(
                key: const ValueKey('sg-link-error'),
                padding: EdgeInsets.all(SgTokens.space[3]),
                child: Column(
                  children: [
                    SgBidiText(
                      controller.linkStatus == SgStructureStatus.offline
                          ? l10n.linkOffline
                          : l10n.linkError,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: theme.text2),
                    ),
                    SizedBox(height: SgTokens.space[2]),
                    SgTonalButton(
                      key: const ValueKey('sg-link-retry'),
                      label: l10n.editHistoryRetry,
                      onPressed: () =>
                          unawaited(controller.createLink(entry.id)),
                    ),
                  ],
                ),
              );
            }
            return Padding(
              key: const ValueKey('sg-link-sheet-body'),
              padding: EdgeInsets.all(SgTokens.space[3]),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: EdgeInsets.all(SgTokens.space[2]),
                    decoration: BoxDecoration(
                      color: theme.s1,
                      borderRadius: BorderRadius.circular(
                        SgTokens.radius['card']!,
                      ),
                      border: Border.all(color: theme.line),
                    ),
                    child: SgBidiText(
                      link.url,
                      key: const ValueKey('sg-link-url'),
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: theme.text),
                    ),
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  SgBidiText(
                    l10n.linkReadyNote,
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(color: theme.text2),
                  ),
                  SizedBox(height: SgTokens.space[2]),
                  SgPrimaryButton(
                    key: const ValueKey('sg-link-copy'),
                    icon: 'link',
                    label: l10n.linkCopy,
                    onPressed: () {
                      unawaited(
                        Clipboard.setData(ClipboardData(text: link.url)),
                      );
                      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                        SnackBar(content: Text(l10n.linkCopied)),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}
