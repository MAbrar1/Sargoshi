// @summary Scheduled and repeating messages screen SCR-043 at /chats/{chatId}/scheduled: repeating send list with next three send times, skip-next, pause/resume, edit, delete and the create form, with all screen states.
// SG:MSG-27 — Repeating messages show the next 3 send times, skip-next and pause without deleting; daily, weekly or monthly with an end date.
// SG:SCR-043 — /chats/{chatId}/scheduled scheduled and repeating messages screen.
// SG:STE-19 — Repeating scheduled messages setting metadata.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_expressions.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_indicators.dart';
import '../application/sg_expressions_controller.dart';
import '../application/sg_messaging_providers.dart';
import 'chat_list_widgets.dart';

/// Scheduled and repeating messages screen. SG:MSG-27 SCR-043
class SgScheduledScreen extends ConsumerStatefulWidget {
  const SgScheduledScreen({super.key, required this.chatId, this.controller});

  final String chatId;
  final SgRepeatingController? controller;

  @override
  ConsumerState<SgScheduledScreen> createState() => _SgScheduledScreenState();
}

class _SgScheduledScreenState extends ConsumerState<SgScheduledScreen> {
  SgRepeatingController? _controller;
  bool _bootError = false;

  @override
  void initState() {
    super.initState();
    final explicit = widget.controller;
    if (explicit != null) {
      _controller = explicit;
      if (explicit.status == SgExpressionsStatus.loading) {
        unawaited(explicit.load());
      }
      return;
    }
    unawaited(_loadBackend());
  }

  Future<void> _loadBackend() async {
    try {
      final backend = await ref.read(sgExpressionsBackendProvider.future);
      if (!mounted) return;
      if (backend == null) {
        setState(() => _bootError = true);
        return;
      }
      final controller = SgRepeatingController(
        backend: backend,
        chatId: widget.chatId,
      );
      setState(() => _controller = controller);
      unawaited(controller.load());
    } on Object {
      if (mounted) setState(() => _bootError = true);
    }
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final controller = _controller;
    return Scaffold(
      key: const ValueKey('sg-scheduled-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(
          l10n.scheduledTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (controller != null)
            Padding(
              padding: EdgeInsets.only(right: SgTokens.space[1]),
              child: SgIconButton(
                key: const ValueKey('sg-scheduled-new'),
                icon: 'note-pencil',
                semanticLabel: l10n.scheduledNew,
                enabled: !controller.busy,
                onPressed: () => _openForm(controller, l10n),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: _bootError || controller == null
            ? SgChatStatePanel(
                key: const ValueKey('sg-scheduled-error'),
                title: l10n.scheduledError,
                actionLabel: l10n.scheduledRetry,
                actionKey: const ValueKey('sg-scheduled-retry'),
                onAction: () {
                  setState(() => _bootError = false);
                  unawaited(_loadBackend());
                },
              )
            : ListenableBuilder(
                listenable: controller,
                builder: (context, _) => _body(context, controller, l10n),
              ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    SgRepeatingController controller,
    SgLocalizations l10n,
  ) {
    switch (controller.status) {
      case SgExpressionsStatus.loading:
        return Padding(
          key: const ValueKey('sg-scheduled-loading'),
          padding: EdgeInsets.all(SgTokens.space[3]),
          child: const Column(
            children: [
              SgSkeleton(variant: SgSkeletonVariant.card),
              SizedBox(height: 8),
              SgSkeleton(variant: SgSkeletonVariant.card),
            ],
          ),
        );
      case SgExpressionsStatus.offline:
        return SgChatStatePanel(
          key: const ValueKey('sg-scheduled-offline'),
          title: l10n.scheduledOffline,
          actionLabel: l10n.scheduledRetry,
          actionKey: const ValueKey('sg-scheduled-retry'),
          onAction: () => unawaited(controller.load()),
        );
      case SgExpressionsStatus.permissionDenied:
        return SgChatStatePanel(
          key: const ValueKey('sg-scheduled-permission'),
          title: l10n.scheduledPermissionDenied,
          icon: 'lock-key',
        );
      case SgExpressionsStatus.error:
        return SgChatStatePanel(
          key: const ValueKey('sg-scheduled-error'),
          title: l10n.scheduledError,
          actionLabel: l10n.scheduledRetry,
          actionKey: const ValueKey('sg-scheduled-retry'),
          onAction: () => unawaited(controller.load()),
        );
      case SgExpressionsStatus.empty:
        return SgChatStatePanel(
          key: const ValueKey('sg-scheduled-empty'),
          title: l10n.scheduledRepeatingSection,
          body: l10n.scheduledEmpty,
          icon: 'timer',
          actionLabel: l10n.scheduledNew,
          actionKey: const ValueKey('sg-scheduled-empty-new'),
          onAction: () => _openForm(controller, l10n),
        );
      case SgExpressionsStatus.ready:
        return ListView.separated(
          key: const ValueKey('sg-scheduled-list'),
          padding: EdgeInsets.all(SgTokens.space[2]),
          itemCount: controller.items.length,
          separatorBuilder: (_, _) => SizedBox(height: SgTokens.space[1]),
          itemBuilder: (context, index) => _RepeatCard(
            schedule: controller.items[index],
            controller: controller,
            l10n: l10n,
            onEdit: () => _openForm(controller, l10n, initial: controller.items[index]),
          ),
        );
    }
  }

  Future<void> _openForm(
    SgRepeatingController controller,
    SgLocalizations l10n, {
    SgRepeatingSchedule? initial,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SgRepeatFormSheet(
        controller: controller,
        initial: initial,
      ),
    );
  }
}

class _RepeatCard extends StatelessWidget {
  const _RepeatCard({
    required this.schedule,
    required this.controller,
    required this.l10n,
    required this.onEdit,
  });

  final SgRepeatingSchedule schedule;
  final SgRepeatingController controller;
  final SgLocalizations l10n;
  final VoidCallback onEdit;

  String _frequencyLabel(SgLocalizations l10n) => switch (schedule.frequency) {
    SgRepeatFrequency.daily => l10n.scheduledDaily,
    SgRepeatFrequency.weekly => l10n.scheduledWeekly,
    SgRepeatFrequency.monthly => l10n.scheduledMonthly,
  };

  String _timeLabel(BuildContext context, int atMs) {
    final local = DateTime.fromMillisecondsSinceEpoch(atMs);
    final l = MaterialLocalizations.of(context);
    final time = l.formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return '${l.formatMediumDate(local)}, $time';
  }

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final nextTimes = schedule.paused
        ? const <int>[]
        : sgRepeatingNextTimes(schedule);
    return Container(
      key: ValueKey('sg-repeat-card-${schedule.id}'),
      padding: EdgeInsets.all(SgTokens.space[2]),
      decoration: BoxDecoration(
        color: theme.s1,
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
        border: Border.all(color: theme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: SgBidiText(
                  schedule.body,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(color: theme.text),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (schedule.paused)
                SgChip(
                  key: ValueKey('sg-repeat-paused-${schedule.id}'),
                  label: l10n.scheduledPausedBadge,
                ),
              if (schedule.hasEnded)
                SgChip(
                  key: ValueKey('sg-repeat-ended-${schedule.id}'),
                  label: l10n.scheduledEndedBadge,
                ),
            ],
          ),
          SizedBox(height: SgTokens.space[0]),
          SgBidiText(
            '${_frequencyLabel(l10n)} · ${schedule.hour.toString().padLeft(2, '0')}:${schedule.minute.toString().padLeft(2, '0')}',
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: theme.text2),
          ),
          if (nextTimes.isNotEmpty) ...[
            SizedBox(height: SgTokens.space[1]),
            SgBidiText(
              l10n.scheduledNextTimes,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: theme.text2),
            ),
            for (var i = 0; i < nextTimes.length; i++)
              SgBidiText(
                _timeLabel(context, nextTimes[i]),
                key: ValueKey('sg-repeat-next-${schedule.id}-$i'),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: theme.text),
              ),
          ],
          SizedBox(height: SgTokens.space[1]),
          Wrap(
            spacing: SgTokens.space[1],
            runSpacing: SgTokens.space[1],
            children: [
              SgTonalButton(
                key: ValueKey('sg-repeat-pause-${schedule.id}'),
                label: schedule.paused ? l10n.scheduledResume : l10n.scheduledPause,
                onPressed: controller.busy
                    ? null
                    : () => unawaited(
                        controller.setPaused(schedule, !schedule.paused),
                      ),
              ),
              SgTonalButton(
                key: ValueKey('sg-repeat-skip-${schedule.id}'),
                label: l10n.scheduledSkipNext,
                onPressed: controller.busy || schedule.hasEnded
                    ? null
                    : () => unawaited(controller.skipNext(schedule)),
              ),
              SgTonalButton(
                key: ValueKey('sg-repeat-edit-${schedule.id}'),
                label: l10n.scheduledEdit,
                onPressed: controller.busy ? null : onEdit,
              ),
              SgTonalButton(
                key: ValueKey('sg-repeat-delete-${schedule.id}'),
                label: l10n.scheduledDelete,
                icon: 'trash',
                onPressed: controller.busy
                    ? null
                    : () => unawaited(controller.delete(schedule)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SgRepeatFormSheet extends StatefulWidget {
  const _SgRepeatFormSheet({required this.controller, this.initial});

  final SgRepeatingController controller;
  final SgRepeatingSchedule? initial;

  @override
  State<_SgRepeatFormSheet> createState() => _SgRepeatFormSheetState();
}

class _SgRepeatFormSheetState extends State<_SgRepeatFormSheet> {
  late final TextEditingController _body;
  late SgRepeatFrequency _frequency;
  late int _hour;
  late int _minute;
  late int _weekday;
  late int _dayOfMonth;
  int _endOption = 0;
  bool _saving = false;
  bool _validation = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _body = TextEditingController(text: initial?.body ?? '');
    _frequency = initial?.frequency ?? SgRepeatFrequency.daily;
    _hour = initial?.hour ?? 9;
    _minute = initial?.minute ?? 0;
    _weekday = initial?.weekday ?? DateTime.now().weekday;
    _dayOfMonth = initial?.dayOfMonth ?? DateTime.now().day;
    _endOption = 0;
  }

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  int? _endAtMs(int nowMs) {
    if (_endOption == 0) return null;
    final days = _endOption == 1 ? 7 : 30;
    return nowMs + days * 24 * 60 * 60 * 1000;
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _hour, minute: _minute),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _hour = picked.hour;
      _minute = picked.minute;
    });
  }

  Future<void> _save() async {
    final l10n = SgLocalizations.of(context);
    if (_body.text.trim().isEmpty) {
      setState(() => _validation = true);
      return;
    }
    setState(() => _saving = true);
    final nowMs = widget.controller.clockMs();
    try {
      await widget.controller.save(
        id: widget.initial?.id,
        body: _body.text,
        frequency: _frequency,
        hour: _hour,
        minute: _minute,
        weekday: _frequency == SgRepeatFrequency.weekly ? _weekday : null,
        dayOfMonth: _frequency == SgRepeatFrequency.monthly ? _dayOfMonth : null,
        endAtMs: _endAtMs(nowMs),
        tzOffsetMin: DateTime.now().timeZoneOffset.inMinutes,
      );
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _validation = true;
      });
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: SgBidiText(l10n.scheduledError)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SgBottomSheet(
      key: const ValueKey('sg-repeat-form'),
      title: widget.initial == null ? l10n.scheduledNew : l10n.scheduledEdit,
      child: SingleChildScrollView(
        padding: EdgeInsets.only(bottom: bottomInset + SgTokens.space[2]),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SgTextField(
              key: const ValueKey('sg-repeat-body'),
              controller: _body,
              hintText: l10n.scheduledBodyHint,
              errorText: _validation ? l10n.scheduledBodyRequired : null,
              maxLines: 2,
            ),
            SizedBox(height: SgTokens.space[2]),
            SgSegmentedControl<SgRepeatFrequency>(
              key: const ValueKey('sg-repeat-frequency'),
              value: _frequency,
              onChanged: (value) => setState(() => _frequency = value),
              options: <SgSegment<SgRepeatFrequency>>[
                SgSegment(
                  value: SgRepeatFrequency.daily,
                  label: l10n.scheduledDaily,
                ),
                SgSegment(
                  value: SgRepeatFrequency.weekly,
                  label: l10n.scheduledWeekly,
                ),
                SgSegment(
                  value: SgRepeatFrequency.monthly,
                  label: l10n.scheduledMonthly,
                ),
              ],
            ),
            SizedBox(height: SgTokens.space[2]),
            if (_frequency == SgRepeatFrequency.weekly) ...[
              SgBidiText(
                l10n.scheduledWeekday,
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(color: theme.text2),
              ),
              Wrap(
                spacing: SgTokens.space[0],
                children: [
                  for (var day = 1; day <= 7; day++)
                    SgChip(
                      key: ValueKey('sg-repeat-weekday-$day'),
                      label: '$day',
                      selected: _weekday == day,
                      onSelected: (_) => setState(() => _weekday = day),
                    ),
                ],
              ),
              SizedBox(height: SgTokens.space[1]),
            ],
            if (_frequency == SgRepeatFrequency.monthly) ...[
              SgBidiText(
                l10n.scheduledDayOfMonth,
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(color: theme.text2),
              ),
              Wrap(
                spacing: SgTokens.space[0],
                runSpacing: SgTokens.space[0],
                children: [
                  for (var day = 1; day <= 31; day++)
                    SgChip(
                      key: ValueKey('sg-repeat-day-$day'),
                      label: '$day',
                      selected: _dayOfMonth == day,
                      onSelected: (_) => setState(() => _dayOfMonth = day),
                    ),
                ],
              ),
              SizedBox(height: SgTokens.space[1]),
            ],
            SgTonalButton(
              key: const ValueKey('sg-repeat-time'),
              label:
                  '${l10n.scheduledTime}: ${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}',
              icon: 'timer',
              onPressed: _pickTime,
            ),
            SizedBox(height: SgTokens.space[2]),
            SgSegmentedControl<int>(
              key: const ValueKey('sg-repeat-end'),
              value: _endOption,
              onChanged: (value) => setState(() => _endOption = value),
              options: <SgSegment<int>>[
                SgSegment(value: 0, label: l10n.scheduledEndNone),
                SgSegment(value: 1, label: l10n.scheduledEnd7Days),
                SgSegment(value: 2, label: l10n.scheduledMonthly),
              ],
            ),
            SizedBox(height: SgTokens.space[2]),
            SgPrimaryButton(
              key: const ValueKey('sg-repeat-save'),
              label: l10n.scheduledSave,
              loading: _saving,
              onPressed: _saving ? null : () => unawaited(_save()),
            ),
          ],
        ),
      ),
    );
  }
}
