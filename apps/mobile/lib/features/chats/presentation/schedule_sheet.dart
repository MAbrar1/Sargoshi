// @summary Schedule and reminder sheets for P07A-S05: scheduled send with Tonight, Tomorrow morning, After Fajr and custom time-zone aware pickers, the time capsule switch and the Remind me sheet with snooze and cancel.
// SG:MSG-11 — scheduled send and time capsules with presets, time-zone note, cancel list and error, offline and permission states.
// SG:MSG-12 — Remind me sheet with presets, active reminder snooze and cancel.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../data/sg_scheduling.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_inputs.dart';
import '../application/sg_chat_controller.dart';

String _formatDateTime(BuildContext context, int atMs) {
  final local = DateTime.fromMillisecondsSinceEpoch(atMs);
  final localizations = MaterialLocalizations.of(context);
  final date = localizations.formatMediumDate(local);
  final time = localizations.formatTimeOfDay(
    TimeOfDay.fromDateTime(local),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return '$date, $time';
}

/// Opens the Schedule message sheet. SG:MSG-11
Future<void> showSgScheduleSheet(
  BuildContext context,
  SgChatController controller, {
  String initialText = '',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) =>
        SgScheduleSheet(controller: controller, initialText: initialText),
  );
}

/// Schedule message sheet with presets, custom picker, time capsule switch
/// and the upcoming schedule list for this chat. SG:MSG-11
class SgScheduleSheet extends StatefulWidget {
  const SgScheduleSheet({
    super.key,
    required this.controller,
    this.initialText = '',
  });

  final SgChatController controller;
  final String initialText;

  @override
  State<SgScheduleSheet> createState() => _SgScheduleSheetState();
}

class _SgScheduleSheetState extends State<SgScheduleSheet> {
  late final TextEditingController _text;
  SgSchedulePreset _preset = SgSchedulePreset.tonight;
  DateTime? _customAt;
  bool _capsule = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  SgScheduleSuggestion _selected(DateTime nowLocal) {
    final presets = sgSchedulePresets(nowLocal);
    if (_preset == SgSchedulePreset.custom && _customAt != null) {
      return sgScheduleSuggestionAt(_customAt!);
    }
    for (final item in presets) {
      if (item.preset == _preset) return item;
    }
    return presets.first;
  }

  Future<void> _pickCustom(DateTime nowLocal) async {
    final chosen = _customAt ?? _selected(nowLocal).localDateTime;
    final firstDate = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: chosen.isBefore(firstDate) ? firstDate : chosen,
      firstDate: firstDate,
      lastDate: DateTime(nowLocal.year + 5, nowLocal.month, nowLocal.day),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(chosen),
    );
    if (pickedTime == null || !mounted) return;
    setState(() {
      _customAt = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
      _preset = SgSchedulePreset.custom;
    });
  }

  Future<void> _submit(SgScheduleSuggestion at) async {
    final body = _text.text.trim();
    if (body.isEmpty) {
      setState(() => _error = 'empty');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await widget.controller.scheduleMessage(
      body,
      releaseAtMs: at.atMs,
      tzOffsetMin: at.tzOffsetMin,
      capsule: _capsule,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() {
      _busy = false;
      _error = widget.controller.offline
          ? 'offline'
          : widget.controller.permissionDenied
          ? 'permission'
          : 'generic';
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final nowLocal = DateTime.fromMillisecondsSinceEpoch(
      widget.controller.clockMs(),
    );
    final presets = sgSchedulePresets(nowLocal);
    final selected = _selected(nowLocal);
    String presetLabel(SgSchedulePreset preset) => switch (preset) {
      SgSchedulePreset.tonight => l10n.schedulePresetTonight,
      SgSchedulePreset.tomorrowMorning => l10n.schedulePresetTomorrowMorning,
      SgSchedulePreset.afterFajr => l10n.schedulePresetAfterFajr,
      SgSchedulePreset.custom => l10n.schedulePresetCustom,
    };
    final errorText = switch (_error) {
      'empty' => l10n.scheduleMessageHint,
      'offline' => l10n.scheduleErrorOffline,
      'permission' => l10n.scheduleErrorPermission,
      'generic' => l10n.scheduleErrorGeneric,
      _ => null,
    };
    return SgBottomSheet(
      title: l10n.scheduleSheetTitle,
      onClose: () => Navigator.of(context).maybePop(),
      closeLabel: l10n.scheduleClose,
      child: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final scheduled = widget.controller.scheduled
              .where((item) => item.state == SgScheduleState.scheduled)
              .toList(growable: false);
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              SgTokens.space[3],
              0,
              SgTokens.space[3],
              SgTokens.space[3],
            ),
            child: Column(
              key: const ValueKey('sg-schedule-sheet'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SgTextField(
                  key: const ValueKey('sg-schedule-text'),
                  controller: _text,
                  hintText: l10n.scheduleMessageHint,
                  maxLines: 3,
                  errorText: _error == 'empty'
                      ? l10n.scheduleMessageHint
                      : null,
                ),
                SizedBox(height: SgTokens.space[2]),
                Wrap(
                  spacing: SgTokens.space[1],
                  runSpacing: SgTokens.space[1],
                  children: [
                    for (final item in presets)
                      SgChip(
                        key: ValueKey(
                          'sg-schedule-preset-${item.preset.name}',
                        ),
                        label: presetLabel(item.preset),
                        variant: SgChipVariant.filter,
                        selected: _preset == item.preset,
                        onSelected: (_) => setState(() => _preset = item.preset),
                      ),
                  ],
                ),
                SizedBox(height: SgTokens.space[1]),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SgGhostButton(
                    key: const ValueKey('sg-schedule-custom'),
                    icon: 'calendar-dots',
                    label: l10n.schedulePresetCustom,
                    onPressed: () => unawaited(_pickCustom(nowLocal)),
                  ),
                ),
                SizedBox(height: SgTokens.space[1]),
                SgBidiText(
                  l10n.scheduleAtLabel(
                    _formatDateTime(context, selected.atMs),
                  ),
                  key: const ValueKey('sg-schedule-at'),
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: theme.text),
                  direction: Directionality.of(context),
                ),
                SgBidiText(
                  l10n.scheduleTimeZoneNote(
                    sgFormatUtcOffset(selected.tzOffsetMin),
                  ),
                  key: const ValueKey('sg-schedule-timezone'),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: theme.text2),
                  direction: Directionality.of(context),
                ),
                SizedBox(height: SgTokens.space[1]),
                SgToggle(
                  key: const ValueKey('sg-schedule-capsule'),
                  value: _capsule,
                  explanation: l10n.scheduleCapsuleHint,
                  semanticLabel: l10n.scheduleCapsuleToggle,
                  onChanged: (value) => setState(() => _capsule = value),
                ),
                if (errorText != null && _error != 'empty') ...[
                  SizedBox(height: SgTokens.space[1]),
                  Row(
                    key: const ValueKey('sg-schedule-error'),
                    children: [
                      Expanded(
                        child: SgBidiText(
                          errorText,
                          style: Theme.of(
                            context,
                          ).textTheme.bodySmall?.copyWith(color: theme.danger),
                          direction: Directionality.of(context),
                        ),
                      ),
                      SgGhostButton(
                        key: const ValueKey('sg-schedule-retry'),
                        label: l10n.msgInfoRetry,
                        onPressed: _busy
                            ? null
                            : () => unawaited(_submit(selected)),
                      ),
                    ],
                  ),
                ],
                SizedBox(height: SgTokens.space[2]),
                SgPrimaryButton(
                  key: const ValueKey('sg-schedule-confirm'),
                  label: _busy ? l10n.scheduleSending : l10n.scheduleConfirm,
                  loading: _busy,
                  onPressed: _busy ? null : () => unawaited(_submit(selected)),
                ),
                if (scheduled.isNotEmpty) ...[
                  SizedBox(height: SgTokens.space[3]),
                  SgBidiText(
                    l10n.schedulePresetCustom,
                    style: Theme.of(
                      context,
                    ).textTheme.titleSmall?.copyWith(color: theme.text),
                    direction: Directionality.of(context),
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  for (final item in scheduled)
                    Padding(
                      key: ValueKey('sg-schedule-row-${item.id}'),
                      padding: EdgeInsets.only(bottom: SgTokens.space[1]),
                      child: Row(
                        children: [
                          SgIcon(
                            item.capsule ? 'hourglass' : 'timer',
                            size: SgTokens.space[5],
                            color: theme.text2,
                          ),
                          SizedBox(width: SgTokens.space[1]),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SgBidiText(
                                  item.body,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(color: theme.text),
                                  direction: Directionality.of(context),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                SgBidiText(
                                  _formatDateTime(context, item.releaseAtMs),
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: theme.text2),
                                  direction: Directionality.of(context),
                                ),
                              ],
                            ),
                          ),
                          SgGhostButton(
                            key: ValueKey('sg-schedule-cancel-${item.id}'),
                            label: l10n.scheduleCancel,
                            onPressed: () => unawaited(
                              widget.controller.cancelScheduled(item.id),
                            ),
                          ),
                        ],
                      ),
                    ),
                ] else ...[
                  SizedBox(height: SgTokens.space[2]),
                  SgBidiText(
                    l10n.scheduleUpcomingNone,
                    key: const ValueKey('sg-schedule-empty'),
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: theme.text2),
                    direction: Directionality.of(context),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Opens the Remind me sheet for one message. SG:MSG-12
Future<void> showSgReminderSheet(
  BuildContext context, {
  required SgTimelineEntry entry,
  required SgChatController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) =>
        SgReminderSheet(controller: controller, entry: entry),
  );
}

/// Remind me sheet with presets, the active reminder note, snooze and cancel.
/// SG:MSG-12
class SgReminderSheet extends StatefulWidget {
  const SgReminderSheet({
    super.key,
    required this.controller,
    required this.entry,
  });

  final SgChatController controller;
  final SgTimelineEntry entry;

  @override
  State<SgReminderSheet> createState() => _SgReminderSheetState();
}

class _SgReminderSheetState extends State<SgReminderSheet> {
  SgReminderPreset _preset = SgReminderPreset.inOneHour;
  DateTime? _customAt;
  bool _busy = false;
  String? _error;

  SgReminderSuggestion _selected(int nowMs) {
    final presets = sgReminderPresets(nowMs);
    if (_preset == SgReminderPreset.custom && _customAt != null) {
      return SgReminderSuggestion(
        preset: SgReminderPreset.custom,
        atMs: _customAt!.millisecondsSinceEpoch,
      );
    }
    for (final item in presets) {
      if (item.preset == _preset) return item;
    }
    return presets.first;
  }

  Future<void> _pickCustom(int nowMs) async {
    final nowLocal = DateTime.fromMillisecondsSinceEpoch(nowMs);
    final firstDate = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
    final SgReminderSuggestion initial = _customAt != null
        ? SgReminderSuggestion(
            preset: SgReminderPreset.custom,
            atMs: _customAt!.millisecondsSinceEpoch,
          )
        : _selected(nowMs);
    final initialLocal = DateTime.fromMillisecondsSinceEpoch(initial.atMs);
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialLocal.isBefore(firstDate) ? firstDate : initialLocal,
      firstDate: firstDate,
      lastDate: DateTime(nowLocal.year + 5, nowLocal.month, nowLocal.day),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialLocal),
    );
    if (pickedTime == null || !mounted) return;
    setState(() {
      _customAt = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
      _preset = SgReminderPreset.custom;
    });
  }

  Future<void> _save(SgReminderSuggestion selected) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    await widget.controller.addReminder(widget.entry, selected.atMs);
    if (!mounted) return;
    if (widget.controller.offline) {
      setState(() {
        _busy = false;
        _error = 'offline';
      });
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final nowMs = widget.controller.clockMs();
    final presets = sgReminderPresets(nowMs);
    final selected = _selected(nowMs);
    String presetLabel(SgReminderPreset preset) => switch (preset) {
      SgReminderPreset.inOneHour => l10n.reminderPresetHour,
      SgReminderPreset.tonight => l10n.reminderPresetTonight,
      SgReminderPreset.tomorrowMorning => l10n.reminderPresetTomorrow,
      SgReminderPreset.custom => l10n.reminderPresetCustom,
    };
    return SgBottomSheet(
      title: l10n.reminderSheetTitle,
      onClose: () => Navigator.of(context).maybePop(),
      closeLabel: l10n.scheduleClose,
      child: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final active = widget.controller.reminderFor(widget.entry.id);
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              SgTokens.space[3],
              0,
              SgTokens.space[3],
              SgTokens.space[3],
            ),
            child: Column(
              key: const ValueKey('sg-reminder-sheet'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SgBidiText(
                  widget.entry.text,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: theme.text2),
                  direction: Directionality.of(context),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: SgTokens.space[2]),
                if (active != null) ...[
                  Container(
                    key: const ValueKey('sg-reminder-active'),
                    padding: EdgeInsets.all(SgTokens.space[2]),
                    decoration: BoxDecoration(
                      color: theme.s2,
                      borderRadius: BorderRadius.circular(
                        SgTokens.radius['card'] ?? 16,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            SgIcon(
                              'bell',
                              size: SgTokens.space[5],
                              color: theme.accentFill,
                            ),
                            SizedBox(width: SgTokens.space[1]),
                            Expanded(
                              child: SgBidiText(
                                l10n.reminderActiveNote(
                                  _formatDateTime(context, active.remindAtMs),
                                ),
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: theme.text),
                                direction: Directionality.of(context),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: SgTokens.space[1]),
                        Row(
                          children: [
                            Expanded(
                              child: SgTonalButton(
                                key: const ValueKey('sg-reminder-snooze'),
                                label: l10n.reminderSnooze,
                                onPressed: () => unawaited(
                                  widget.controller.snoozeReminder(
                                    active.id,
                                    widget.controller.clockMs() +
                                        sgReminderSnoozeMs,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: SgTokens.space[1]),
                            Expanded(
                              child: SgGhostButton(
                                key: const ValueKey('sg-reminder-cancel'),
                                label: l10n.reminderCancel,
                                onPressed: () => unawaited(
                                  widget.controller.cancelReminder(active.id),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: SgTokens.space[2]),
                ] else ...[
                  SgBidiText(
                    l10n.reminderEmpty,
                    key: const ValueKey('sg-reminder-empty'),
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: theme.text2),
                    direction: Directionality.of(context),
                  ),
                  SizedBox(height: SgTokens.space[2]),
                ],
                Wrap(
                  spacing: SgTokens.space[1],
                  runSpacing: SgTokens.space[1],
                  children: [
                    for (final item in presets)
                      SgChip(
                        key: ValueKey('sg-reminder-preset-${item.preset.name}'),
                        label: presetLabel(item.preset),
                        variant: SgChipVariant.filter,
                        selected: _preset == item.preset,
                        onSelected: (_) => setState(() => _preset = item.preset),
                      ),
                  ],
                ),
                SizedBox(height: SgTokens.space[1]),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SgGhostButton(
                    key: const ValueKey('sg-reminder-custom'),
                    icon: 'calendar-dots',
                    label: l10n.reminderPresetCustom,
                    onPressed: () => unawaited(_pickCustom(nowMs)),
                  ),
                ),
                SizedBox(height: SgTokens.space[1]),
                SgBidiText(
                  l10n.reminderAtLabel(
                    _formatDateTime(context, selected.atMs),
                  ),
                  key: const ValueKey('sg-reminder-at'),
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: theme.text),
                  direction: Directionality.of(context),
                ),
                if (_error != null) ...[
                  SizedBox(height: SgTokens.space[1]),
                  SgBidiText(
                    _error == 'offline'
                        ? l10n.reminderErrorOffline
                        : l10n.reminderErrorGeneric,
                    key: const ValueKey('sg-reminder-error'),
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: theme.danger),
                    direction: Directionality.of(context),
                  ),
                ],
                SizedBox(height: SgTokens.space[2]),
                SgPrimaryButton(
                  key: const ValueKey('sg-reminder-save'),
                  label: l10n.reminderSave,
                  loading: _busy,
                  onPressed: _busy ? null : () => unawaited(_save(selected)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
