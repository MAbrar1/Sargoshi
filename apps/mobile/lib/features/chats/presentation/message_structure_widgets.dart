// @summary Sheets and toggles for Keep consent (SCR-048), edit history diffs (SCR-047) and structure settings (STE-16, STE-17, STE-18).
// SG:MSG-23 SCR-048 — keep consent sheet with who asked, request window, one-tap approve and decline.
// SG:MSG-24 SCR-047 STE-16 — edit history sheet with word-level before and after highlights.
// SG:STE-16 SG:STE-17 SG:STE-18 — per-chat edit history and keep request toggles plus the Threads toggle.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_conversation_structure.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_chat_controller.dart';

/// Opens the keep request sheet for [entry]. Shows the consent view when the
/// other member asked to keep the message, otherwise the request view. SG:MSG-23 SCR-048
Future<void> showSgKeepSheet(
  BuildContext context, {
  required SgChatController controller,
  required SgTimelineEntry entry,
  SgKeepRequest? request,
}) async {
  final l10n = SgLocalizations.of(context);
  final pending = request ??
      controller.pendingIncomingKeepRequests
          .where((item) => item.messageId == entry.id)
          .firstOrNull;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SgBottomSheet(
      title: pending == null
          ? l10n.keepTitle
          : l10n.keepRequestIncomingTitle(
              _keepName(pending.requestedBy),
            ),
      onClose: () => Navigator.of(sheetContext).pop(),
      closeLabel: l10n.chatMenuClose,
      child: _KeepSheetBody(
        controller: controller,
        entry: entry,
        request: pending,
      ),
    ),
  );
}

String _keepName(String username) => username == 'self' ? 'You' : username;

class _KeepSheetBody extends StatefulWidget {
  const _KeepSheetBody({
    required this.controller,
    required this.entry,
    required this.request,
  });

  final SgChatController controller;
  final SgTimelineEntry entry;
  final SgKeepRequest? request;

  @override
  State<_KeepSheetBody> createState() => _KeepSheetBodyState();
}

class _KeepSheetBodyState extends State<_KeepSheetBody> {
  bool _busy = false;
  bool _failed = false;

  Future<void> _decide(bool approve) async {
    final request = widget.request;
    if (request == null || _busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final ok = await widget.controller.decideKeep(
      request,
      approve: approve,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _busy = false;
      _failed = true;
    });
  }

  Future<void> _ask() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final ok = await widget.controller.requestKeep(widget.entry);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _busy = false;
      _failed = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final request = widget.request;
    final entry = widget.entry;
    final String body;
    if (request != null) {
      body = l10n.keepRequestWindow;
    } else if (!widget.controller.keepRequestsAsk) {
      body = l10n.keepNoAsk;
    } else {
      body = l10n.keepAskBody(widget.controller.chatId);
    }
    return SingleChildScrollView(
      key: const ValueKey('sg-keep-sheet'),
      padding: EdgeInsets.fromLTRB(
        SgTokens.space[3],
        0,
        SgTokens.space[3],
        SgTokens.space[3],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!entry.isTombstone && entry.text.isNotEmpty)
            Container(
              key: const ValueKey('sg-keep-preview'),
              padding: EdgeInsets.all(SgTokens.space[2]),
              decoration: BoxDecoration(
                color: theme.s2,
                borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
              ),
              child: SgBidiText(
                entry.text,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: theme.text),
                direction: Directionality.of(context),
              ),
            ),
          SizedBox(height: SgTokens.space[2]),
          SgBidiText(
            body,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: theme.text2),
            direction: Directionality.of(context),
          ),
          if (_failed) ...<Widget>[
            SizedBox(height: SgTokens.space[2]),
            SgBanner(
              key: const ValueKey('sg-keep-failed'),
              variant: SgBannerVariant.warning,
              message: l10n.keepRequestFailed,
            ),
          ],
          SizedBox(height: SgTokens.space[3]),
          if (request != null) ...<Widget>[
            SgPrimaryButton(
              key: const ValueKey('sg-keep-approve'),
              label: l10n.keepApprove,
              onPressed: _busy ? null : () => unawaited(_decide(true)),
            ),
            SizedBox(height: SgTokens.space[1]),
            SgGhostButton(
              key: const ValueKey('sg-keep-decline'),
              label: l10n.keepDecline,
              onPressed: _busy ? null : () => unawaited(_decide(false)),
            ),
          ] else if (widget.controller.keepRequestsAsk)
            SgPrimaryButton(
              key: const ValueKey('sg-keep-ask'),
              label: l10n.keepAskAction,
              onPressed: _busy ? null : () => unawaited(_ask()),
            ),
        ],
      ),
    );
  }
}

/// Opens the edit history sheet for one edited message. SG:MSG-24 SCR-047
Future<void> showSgEditHistorySheet(
  BuildContext context, {
  required SgChatController controller,
  required SgTimelineEntry entry,
}) async {
  final l10n = SgLocalizations.of(context);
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
        child: _EditHistoryBody(controller: controller, entry: entry),
      ),
    ),
  );
}

class _EditHistoryBody extends StatefulWidget {
  const _EditHistoryBody({required this.controller, required this.entry});

  final SgChatController controller;
  final SgTimelineEntry entry;

  @override
  State<_EditHistoryBody> createState() => _EditHistoryBodyState();
}

class _EditHistoryBodyState extends State<_EditHistoryBody> {
  List<SgEditVersion>? _versions;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
    });
    final versions = await widget.controller.editHistory(widget.entry.id);
    if (!mounted) return;
    setState(() {
      _versions = versions;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    if (_loading) {
      return Padding(
        key: const ValueKey('sg-edit-history-loading'),
        padding: EdgeInsets.all(SgTokens.space[3]),
        child: const Column(
          children: [
            SgSkeleton(variant: SgSkeletonVariant.card),
            SgSkeleton(variant: SgSkeletonVariant.listRow),
          ],
        ),
      );
    }
    final versions = _versions ?? const <SgEditVersion>[];
    if (!widget.controller.editHistoryEnabled) {
      return Padding(
        key: const ValueKey('sg-edit-history-off'),
        padding: EdgeInsets.all(SgTokens.space[3]),
        child: SgBidiText(
          l10n.editHistoryOff,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: theme.text2),
          direction: Directionality.of(context),
        ),
      );
    }
    if (versions.isEmpty) {
      return Padding(
        key: const ValueKey('sg-edit-history-empty'),
        padding: EdgeInsets.all(SgTokens.space[3]),
        child: SgEmptyState(
          key: const ValueKey('sg-edit-history-empty-state'),
          title: l10n.editHistoryEmpty,
          icon: 'note-pencil',
        ),
      );
    }
    return Column(
      key: const ValueKey('sg-edit-history-list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < versions.length; index++)
          Padding(
            padding: EdgeInsets.only(bottom: SgTokens.space[2]),
            child: Builder(
              builder: (context) {
                final version = versions[index];
                final after = index + 1 < versions.length
                    ? versions[index + 1].body
                    : widget.entry.text;
                return Container(
                  key: ValueKey('sg-edit-version-$index'),
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  decoration: BoxDecoration(
                    color: theme.s1,
                    borderRadius: BorderRadius.circular(
                      SgTokens.radius['card']!,
                    ),
                    border: Border.all(color: theme.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SgBidiText(
                        l10n.editHistoryEditedBy(_keepName(version.editor)),
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: theme.text2),
                      ),
                      SizedBox(height: SgTokens.space[1]),
                      SgBidiText(
                        l10n.editHistoryBefore,
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: theme.danger),
                      ),
                      _DiffText(
                        key: ValueKey('sg-diff-before-$index'),
                        before: version.body,
                        after: after,
                        side: SgDiffKind.removed,
                      ),
                      SizedBox(height: SgTokens.space[1]),
                      SgBidiText(
                        l10n.editHistoryAfter,
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: theme.accentFill),
                      ),
                      _DiffText(
                        key: ValueKey('sg-diff-after-$index'),
                        before: version.body,
                        after: after,
                        side: SgDiffKind.added,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _DiffText extends StatelessWidget {
  const _DiffText({
    super.key,
    required this.before,
    required this.after,
    required this.side,
  });

  final String before;
  final String after;
  final SgDiffKind side;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final base = Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: theme.text);
    final segments = sgWordDiff(before, after);
    final spans = <InlineSpan>[];
    for (final segment in segments) {
      if (segment.kind != SgDiffKind.same && segment.kind != side) continue;
      final changed = segment.kind == side;
      spans.add(
        TextSpan(
          text: segment.text,
          style: changed
              ? base?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: side == SgDiffKind.removed
                      ? theme.danger
                      : theme.accentFill,
                )
              : base,
        ),
      );
    }
    return Semantics(
      label: side == SgDiffKind.removed ? before : after,
      child: ExcludeSemantics(
        child: Text.rich(
          TextSpan(children: spans),
          key: ValueKey('sg-diff-text-${side.name}'),
          textDirection: Directionality.of(context),
        ),
      ),
    );
  }
}

/// Settings toggles for STE-16, STE-17 and STE-18 shown inside the chat
/// settings sheet. SG:STE-16 SG:STE-17 SG:STE-18
class SgStructureSettingsToggles extends StatelessWidget {
  const SgStructureSettingsToggles({super.key, required this.controller});

  final SgChatController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Column(
        key: const ValueKey('sg-structure-settings'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SgToggle(
            key: const ValueKey('sg-chat-edit-history'),
            value: controller.editHistoryEnabled,
            explanation: l10n.ste16Body,
            semanticLabel: l10n.ste16Label,
            onChanged: (value) =>
                unawaited(controller.setEditHistoryEnabled(value)),
          ),
          SgToggle(
            key: const ValueKey('sg-chat-keep-ask'),
            value: controller.keepRequestsAsk,
            explanation: l10n.ste17Body,
            semanticLabel: l10n.ste17Label,
            onChanged: (value) =>
                unawaited(controller.setKeepRequestsAsk(value)),
          ),
          SgToggle(
            key: const ValueKey('sg-chat-threads'),
            value: controller.threadsEnabled,
            explanation: l10n.ste18Body,
            semanticLabel: l10n.ste18Label,
            onChanged: (value) =>
                unawaited(controller.setThreadsEnabled(value)),
          ),
        ],
      ),
    );
  }
}

/// Compact thread reply summary shown under a root message. SG:MSG-25
class SgThreadSummaryBar extends StatelessWidget {
  const SgThreadSummaryBar({
    super.key,
    required this.entry,
    required this.l10n,
    required this.onOpen,
  });

  final SgTimelineEntry entry;
  final SgLocalizations l10n;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final names = entry.threadParticipants.join(', ');
    return Align(
      alignment: entry.direction == SgMessageDirection.outgoing
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Padding(
        padding: EdgeInsets.only(top: SgTokens.space[0]),
        child: SgPressable(
          key: ValueKey('sg-thread-summary-${entry.id}'),
          onTap: onOpen,
          semanticLabel:
              '${l10n.threadReplies(entry.threadReplyCount)}'
              '${entry.threadUnread > 0 ? ', ${l10n.threadUnread}' : ''}',
          builder: (context, _) => Container(
            padding: EdgeInsets.symmetric(
              horizontal: SgTokens.space[2],
              vertical: SgTokens.space[1],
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
                  size: SgTokens.component.bubbleIcon,
                  color: theme.accentFill,
                ),
                SizedBox(width: SgTokens.space[0]),
                Flexible(
                  child: SgBidiText(
                    names.isEmpty
                        ? l10n.threadReplies(entry.threadReplyCount)
                        : '${l10n.threadReplies(entry.threadReplyCount)} · '
                              '${l10n.threadParticipants(names)}',
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(color: theme.text),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    direction: Directionality.of(context),
                  ),
                ),
                if (entry.threadUnread > 0) ...<Widget>[
                  SizedBox(width: SgTokens.space[0]),
                  Semantics(
                    label: l10n.threadUnread,
                    child: Container(
                      key: ValueKey('sg-thread-unread-${entry.id}'),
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
        ),
      ),
    );
  }
}
