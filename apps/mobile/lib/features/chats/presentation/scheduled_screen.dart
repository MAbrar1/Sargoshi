// SG:MSG-27 STE-19 SCR-043
// @summary Scheduled and repeating messages screen SCR-043 at /chats/{chatId}/scheduled: list scheduled and repeating messages, next three send times, skip-next, pause without deleting, create repeating message and all states.
// SG:MSG-27 — repeating scheduled messages with daily, weekly, monthly, end date, next three send times, skip-next and pause without deleting.
// SG:SCR-043 — Scheduled and repeating messages screen at /chats/{chatId}/scheduled.
// SG:STE-19 — Repeating scheduled messages capability (view, edit).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_expression.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../application/sg_expression_controller.dart';
import '../application/sg_messaging_providers.dart';
import 'chat_list_widgets.dart';

class SgScheduledScreen extends ConsumerWidget {
  const SgScheduledScreen({super.key, required this.chatId, this.controller});

  final String chatId;
  final SgScheduledController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = SgLocalizations.of(context);
    if (controller != null) {
      return _ScheduledScaffold(child: _ScheduledBody(controller: controller!));
    }
    final async = ref.watch(sgScheduledControllerProvider(chatId));
    return async.when(
      loading: () => const _ScheduledScaffold(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            key: ValueKey('sg-scheduled-loading'),
            children: [
              SgSkeleton(variant: SgSkeletonVariant.listRow),
              SgSkeleton(variant: SgSkeletonVariant.listRow),
            ],
          ),
        ),
      ),
      error: (error, stack) => _ScheduledScaffold(
        child: SgChatStatePanel(
          key: const ValueKey('sg-scheduled-error'),
          title: l10n.scheduledError,
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _ScheduledScaffold(
            child: SgChatStatePanel(
              key: const ValueKey('sg-scheduled-permission'),
              title: l10n.chatsPermissionDenied,
              icon: 'lock-key',
            ),
          );
        }
        return _ScheduledScaffold(
          child: _ScheduledBody(controller: controller),
        );
      },
    );
  }
}

class _ScheduledScaffold extends StatelessWidget {
  const _ScheduledScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return Scaffold(
      key: const ValueKey('sg-scheduled-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(l10n.scheduledTitle),
      ),
      body: SafeArea(child: child),
    );
  }
}

String _ruleLabel(SgLocalizations l10n, SgRepeatRule rule) => switch (rule) {
  SgRepeatRule.none => l10n.scheduledRepeatNone,
  SgRepeatRule.daily => l10n.scheduledRepeatDaily,
  SgRepeatRule.weekly => l10n.scheduledRepeatWeekly,
  SgRepeatRule.monthly => l10n.scheduledRepeatMonthly,
};

String _formatTime(BuildContext context, int atMs) {
  final local = DateTime.fromMillisecondsSinceEpoch(atMs);
  final date = MaterialLocalizations.of(context).formatMediumDate(local);
  final time = MaterialLocalizations.of(context).formatTimeOfDay(
    TimeOfDay.fromDateTime(local),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return '$date, $time';
}

class _ScheduledBody extends StatefulWidget {
  const _ScheduledBody({required this.controller});

  final SgScheduledController controller;

  @override
  State<_ScheduledBody> createState() => _ScheduledBodyState();
}

class _ScheduledBodyState extends State<_ScheduledBody> {
  final TextEditingController _body = TextEditingController();
  SgRepeatRule _rule = SgRepeatRule.daily;
  int _endDays = 0;
  bool _busy = false;

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_busy) return;
    _busy = true;
    final now = widget.controller.clockMs();
    final hourMs = 60 * 60 * 1000;
    final firstSend = ((now ~/ hourMs) + 1) * hourMs;
    final endAt = _endDays > 0
        ? firstSend + _endDays * 24 * hourMs
        : null;
    final ok = await widget.controller.saveRepeating(
      body: _body.text,
      releaseAtMs: firstSend,
      rule: _rule,
      repeatEndAtMs: endAt,
    );
    _busy = false;
    if (!mounted) return;
    if (ok) {
      _body.clear();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final controller = widget.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final form = Container(
          key: const ValueKey('sg-scheduled-form'),
          margin: EdgeInsets.all(SgTokens.space[2]),
          padding: EdgeInsets.all(SgTokens.space[2]),
          decoration: BoxDecoration(
            color: theme.s1,
            borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
            border: Border.all(color: theme.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SgTextField(
                key: const ValueKey('sg-scheduled-body'),
                controller: _body,
                hintText: l10n.scheduledBodyHint,
                semanticLabel: l10n.scheduledBodyLabel,
                maxLength: 280,
              ),
              SizedBox(height: SgTokens.space[1]),
              Wrap(
                spacing: SgTokens.space[1],
                runSpacing: SgTokens.space[1],
                children: [
                  for (final rule in SgRepeatRule.values)
                    KeyedSubtree(
                      key: ValueKey('sg-schedule-rule-${rule.wireValue}'),
                      child: SgChip(
                        label: _ruleLabel(l10n, rule),
                        selected: _rule == rule,
                        onSelected: (_) => setState(() => _rule = rule),
                      ),
                    ),
                ],
              ),
              SizedBox(height: SgTokens.space[1]),
              Wrap(
                spacing: SgTokens.space[1],
                runSpacing: SgTokens.space[1],
                children: [
                  for (final days in const <int>[0, 7, 30, 90])
                    KeyedSubtree(
                      key: ValueKey('sg-schedule-end-$days'),
                      child: SgChip(
                        label: days == 0
                            ? l10n.scheduledNoEnd
                            : l10n.scheduledEndDays(days),
                        selected: _endDays == days,
                        onSelected: (_) => setState(() => _endDays = days),
                      ),
                    ),
                ],
              ),
              SizedBox(height: SgTokens.space[2]),
              SgPrimaryButton(
                key: const ValueKey('sg-scheduled-create'),
                label: l10n.scheduledCreate,
                onPressed: _busy ? null : () => unawaited(_create()),
              ),
            ],
          ),
        );
        switch (controller.status) {
          case SgExpressionStatus.loading:
            return Padding(
              key: const ValueKey('sg-scheduled-loading'),
              padding: EdgeInsets.all(SgTokens.space[3]),
              child: const Column(
                children: [
                  SgSkeleton(variant: SgSkeletonVariant.listRow),
                  SizedBox(height: 8),
                  SgSkeleton(variant: SgSkeletonVariant.listRow),
                ],
              ),
            );
          case SgExpressionStatus.offline:
            return SgChatStatePanel(
              key: const ValueKey('sg-scheduled-offline'),
              title: l10n.scheduledOffline,
              actionLabel: l10n.editHistoryRetry,
              actionKey: const ValueKey('sg-scheduled-retry'),
              onAction: () => unawaited(controller.load()),
            );
          case SgExpressionStatus.permissionDenied:
          case SgExpressionStatus.error:
            return SgChatStatePanel(
              key: const ValueKey('sg-scheduled-error'),
              title: l10n.scheduledError,
              actionLabel: l10n.editHistoryRetry,
              actionKey: const ValueKey('sg-scheduled-retry'),
              onAction: () => unawaited(controller.load()),
            );
          case SgExpressionStatus.empty:
          case SgExpressionStatus.ready:
            final empty = controller.items.isEmpty;
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (empty)
                    SgChatStatePanel(
                      key: const ValueKey('sg-scheduled-empty'),
                      title: l10n.scheduledEmptyTitle,
                      body: l10n.scheduledEmptyBody,
                      icon: 'calendar-dots',
                    )
                  else
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        SgTokens.space[2],
                        SgTokens.space[2],
                        SgTokens.space[2],
                        0,
                      ),
                      child: Column(
                        key: const ValueKey('sg-scheduled-list'),
                        children: [
                          for (final schedule in controller.items)
                            Container(
                              key: ValueKey('sg-scheduled-${schedule.id}'),
                              margin: EdgeInsets.only(
                                bottom: SgTokens.space[2],
                              ),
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
                                    schedule.body,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(color: theme.text),
                                  ),
                                  SizedBox(height: SgTokens.space[1]),
                                  SgBidiText(
                                    '${_ruleLabel(l10n, schedule.rule)} · ${schedule.paused ? l10n.scheduledPaused : _formatTime(context, schedule.releaseAtMs)}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(color: theme.text2),
                                  ),
                                  if (schedule.repeats && !schedule.isPaused) ...[
                                    SizedBox(height: SgTokens.space[1]),
                                    SgBidiText(
                                      '${l10n.scheduledNextTimes}: ${schedule.nextTimes.map((at) => _formatTime(context, at)).join(' · ')}',
                                      key: ValueKey(
                                        'sg-schedule-next-${schedule.id}',
                                      ),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(color: theme.text2),
                                    ),
                                  ],
                                  SizedBox(height: SgTokens.space[1]),
                                  Wrap(
                                    spacing: SgTokens.space[1],
                                    runSpacing: SgTokens.space[1],
                                    children: [
                                      if (schedule.repeats)
                                        SgTonalButton(
                                          key: ValueKey(
                                            'sg-scheduled-skip-${schedule.id}',
                                          ),
                                          label: l10n.scheduledSkipNext,
                                          onPressed: () => unawaited(
                                            controller.skipNext(schedule.id),
                                          ),
                                        ),
                                      if (schedule.repeats)
                                        SgTonalButton(
                                          key: ValueKey(
                                            'sg-scheduled-pause-${schedule.id}',
                                          ),
                                          label: schedule.paused
                                              ? l10n.scheduledResume
                                              : l10n.scheduledPause,
                                          onPressed: () => unawaited(
                                            controller.togglePause(schedule),
                                          ),
                                        ),
                                      SgGhostButton(
                                        key: ValueKey(
                                          'sg-scheduled-delete-${schedule.id}',
                                        ),
                                        label: l10n.scheduledDelete,
                                        onPressed: () => unawaited(
                                          controller.delete(schedule.id),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  form,
                ],
              ),
            );
        }
      },
    );
  }
}
