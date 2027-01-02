// @summary Status picker bottom sheet SCR-201: focus presets, emoji, text, end time, audience, clear and save for statuses with loading, empty, error, offline and permission states.
// SG:SCR-201 — status picker sheet opened by the status chip.
// SG:EXP-06 — manual status with emoji, text, optional end time and audience.
// SG:STA-01 — quick focus-profile statuses stored with focus source.
// SG:ORG-16 CMP-41 — limit status audience to named audience lists chosen with the reusable picker.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_profile_models.dart';
import '../../../data/sg_spaces_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_status_chip.dart';
import '../../chats/application/sg_messaging_providers.dart';
import '../../chats/presentation/audience_picker_sheet.dart';
import '../application/sg_profile_providers.dart';
import 'sg_profile_widgets.dart';

/// Opens the status picker sheet and returns the saved status, or null when
/// cleared or dismissed.
Future<SgStatus?> showSgStatusPicker(
  BuildContext context, {
  int Function()? nowMs,
}) {
  return showSgBottomSheet<SgStatus>(
    context,
    builder: (_) => SgStatusPickerSheet(nowMs: nowMs),
  );
}

class SgStatusPickerSheet extends ConsumerStatefulWidget {
  const SgStatusPickerSheet({super.key, this.nowMs});

  final int Function()? nowMs;

  @override
  ConsumerState<SgStatusPickerSheet> createState() =>
      _SgStatusPickerSheetState();
}

class _SgStatusPickerSheetState extends ConsumerState<SgStatusPickerSheet> {
  final TextEditingController _text = TextEditingController();
  SgProfileViewStatus _status = SgProfileViewStatus.loading;
  SgStatus? _existing;
  String _emoji = '';
  String _durationId = '4h';
  SgStatusAudience _audience = SgStatusAudience.contacts;
  List<SgAudienceList> _lists = const <SgAudienceList>[];
  Set<String> _audienceListIds = <String>{};
  SgStatusSource _source = SgStatusSource.manual;
  String? _presetId;
  String? _textError;
  String? _notice;
  bool _saving = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  int _now() => widget.nowMs?.call() ?? DateTime.now().millisecondsSinceEpoch;

  Future<void> _load() async {
    if (_loading || !mounted) return;
    _loading = true;
    setState(() {
      _status = SgProfileViewStatus.loading;
    });
    try {
      final existing = await ref.read(sgStatusProvider.future);
      List<SgAudienceList> lists = const <SgAudienceList>[];
      try {
        lists = await ref.read(sgAudienceListsProvider.future);
      } on Object {
        lists = const <SgAudienceList>[];
      }
      if (!mounted) return;
      final now = _now();
      final active = existing != null && existing.isActiveAt(now);
      setState(() {
        _existing = active ? existing : null;
        _lists = lists;
        if (active) {
          _text.text = existing.text;
          _emoji = existing.emoji;
          _audience = existing.audience;
          _audienceListIds = existing.audienceListIds.toSet();
          _source = existing.source;
          _presetId = existing.presetId;
          _durationId = _durationFor(existing.endAtMs, now);
        }
        _status = SgProfileViewStatus.ready;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _status = sgProfileStatusForError(error);
      });
    } finally {
      _loading = false;
    }
  }

  String _durationFor(int? endAtMs, int nowMs) {
    if (endAtMs == null) return 'none';
    final remaining = ((endAtMs - nowMs) / 60000).clamp(0, 100000).toInt();
    if (remaining <= 30) return '30m';
    if (remaining <= 60) return '1h';
    if (remaining <= 240) return '4h';
    return '8h';
  }

  String _presetLabel(SgLocalizations l10n, SgStatusPreset preset) {
    return switch (preset) {
      SgStatusPreset.work => l10n.statusPresetWork,
      SgStatusPreset.praying => l10n.statusPresetPraying,
      SgStatusPreset.driving => l10n.statusPresetDriving,
      SgStatusPreset.away => l10n.statusPresetAway,
    };
  }

  String _durationLabel(SgLocalizations l10n, SgStatusDuration duration) {
    return switch (duration.id) {
      '30m' => l10n.statusDuration30m,
      '1h' => l10n.statusDuration1h,
      '4h' => l10n.statusDuration4h,
      '8h' => l10n.statusDuration8h,
      _ => l10n.statusDurationNone,
    };
  }

  int _durationMinutes() {
    for (final duration in sgStatusDurations) {
      if (duration.id == _durationId) return duration.minutes;
    }
    return 0;
  }

  void _applyPreset(SgStatusPreset preset, SgLocalizations l10n) {
    setState(() {
      _emoji = preset.emoji;
      _text.text = _presetLabel(l10n, preset);
      _source = SgStatusSource.focus;
      _presetId = preset.id;
      _textError = null;
    });
  }

  Future<void> _save(SgLocalizations l10n) async {
    if (_text.text.trim().isEmpty && _emoji.isEmpty) {
      setState(() {
        _textError = l10n.statusTextError;
      });
      return;
    }
    final store = ref.read(sgIdentityStoreProvider);
    if (store == null) {
      setState(() {
        _notice = l10n.statusError;
      });
      return;
    }
    final now = _now();
    final status = SgStatus(
      text: _text.text.trim(),
      emoji: _emoji,
      endAtMs: sgStatusEndAtMs(now, _durationMinutes()),
      audience: _audience,
      audienceListIds: _audienceListIds.toList(growable: false)..sort(),
      source: _source,
      presetId: _source == SgStatusSource.focus ? _presetId : null,
      setAtMs: now,
      updatedAtMs: now,
    );
    setState(() {
      _saving = true;
      _notice = null;
      _textError = null;
    });
    try {
      await store.saveStatus(status);
      if (!mounted) return;
      ref.invalidate(sgStatusProvider);
      Navigator.of(context).pop(status);
    } on Object {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _notice = l10n.statusError;
      });
    }
  }

  Future<void> _chooseAudienceLists() async {
    final picked = await showSgAudiencePicker(
      context,
      lists: _lists,
      people: const <String>[],
      initial: SgAudienceSelection(listIds: _audienceListIds),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _audienceListIds = picked.listIds;
    });
  }

  Future<void> _clear(SgLocalizations l10n) async {
    final store = ref.read(sgIdentityStoreProvider);
    if (store == null) return;
    setState(() {
      _saving = true;
      _notice = null;
    });
    try {
      await store.clearStatus();
      if (!mounted) return;
      ref.invalidate(sgStatusProvider);
      Navigator.of(context).pop();
    } on Object {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _notice = l10n.statusError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    if (_status != SgProfileViewStatus.ready) {
      return SgBottomSheet(
        key: const Key('sg-status-sheet'),
        title: l10n.statusTitle,
        closeLabel: l10n.commonCancel,
        onClose: () => Navigator.of(context).maybePop(),
        semanticLabel: l10n.statusTitle,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(SgTokens.space[4]),
          child: SgProfileStatePanel(
            prefix: 'sg-status',
            status: _status,
            l10n: l10n,
            onRetry: _load,
          ),
        ),
      );
    }
    final existing = _existing;
    final now = _now();
    return SgBottomSheet(
      key: const Key('sg-status-sheet'),
      title: l10n.statusTitle,
      closeLabel: l10n.commonCancel,
      onClose: () => Navigator.of(context).maybePop(),
      semanticLabel: l10n.statusTitle,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(SgTokens.space[4]),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (existing != null) ...<Widget>[
              SgStatusChip(
                key: const Key('sg-status-current'),
                text: existing.text,
                emoji: existing.emoji,
                endAtMs: existing.endAtMs,
                setAtMs: existing.setAtMs,
                nowMs: now,
                variant: SgStatusChipVariant.picker,
                semanticLabel: existing.text,
              ),
              SizedBox(height: SgTokens.space[1]),
              SgBidiText(
                l10n.statusEmpty,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: sg.text2,
                ),
              ),
            ] else
              SgBidiText(
                l10n.statusEmpty,
                key: const Key('sg-status-empty'),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: sg.text2,
                ),
              ),
            if (_notice != null) ...<Widget>[
              SizedBox(height: SgTokens.space[3]),
              Semantics(
                liveRegion: true,
                child: SgAlertCard(
                  key: const Key('sg-status-notice'),
                  level: SgAlertLevel.warning,
                  title: l10n.statusError,
                  message: _notice!,
                ),
              ),
            ],
            SgProfileSectionLabel(l10n.statusTitle),
            Wrap(
              spacing: SgTokens.space[2],
              runSpacing: SgTokens.space[2],
              children: <Widget>[
                for (final preset in SgStatusPreset.values)
                  SgChip(
                    key: Key('sg-status-preset-${preset.id}'),
                    label: '${preset.emoji} ${_presetLabel(l10n, preset)}',
                    selected: _source == SgStatusSource.focus &&
                        _presetId == preset.id,
                    onSelected: (_) => _applyPreset(preset, l10n),
                  ),
              ],
            ),
            SgProfileSectionLabel(l10n.statusEmoji),
            Wrap(
              spacing: SgTokens.space[2],
              runSpacing: SgTokens.space[2],
              children: <Widget>[
                for (var index = 0; index < sgStatusEmojiChoices.length; index++)
                  SgChip(
                    key: Key('sg-status-emoji-$index'),
                    label: sgStatusEmojiChoices[index],
                    selected: _emoji == sgStatusEmojiChoices[index],
                    onSelected: (selected) => setState(() {
                      _emoji = selected ? sgStatusEmojiChoices[index] : '';
                      _source = SgStatusSource.manual;
                      _presetId = null;
                    }),
                  ),
              ],
            ),
            SizedBox(height: SgTokens.space[3]),
            SgTextField(
              key: const Key('sg-status-text-field'),
              controller: _text,
              hintText: l10n.statusText,
              semanticLabel: l10n.statusText,
              errorText: _textError,
              maxLength: 80,
              onChanged: (_) => setState(() {
                _source = SgStatusSource.manual;
                _presetId = null;
                _textError = null;
              }),
            ),
            SgProfileSectionLabel(l10n.statusDuration),
            Wrap(
              spacing: SgTokens.space[2],
              runSpacing: SgTokens.space[2],
              children: <Widget>[
                for (final duration in sgStatusDurations)
                  SgChip(
                    key: Key('sg-status-duration-${duration.id}'),
                    label: _durationLabel(l10n, duration),
                    selected: _durationId == duration.id,
                    onSelected: (_) => setState(() {
                      _durationId = duration.id;
                    }),
                  ),
              ],
            ),
            SgProfileSectionLabel(l10n.statusAudience),
            SgSegmentedControl<SgStatusAudience>(
              key: const Key('sg-status-audience'),
              semanticLabel: l10n.statusAudience,
              value: _audience,
              onChanged: (value) => setState(() {
                _audience = value;
              }),
              options: <SgSegment<SgStatusAudience>>[
                SgSegment<SgStatusAudience>(
                  value: SgStatusAudience.contacts,
                  label: l10n.commonContacts,
                ),
                SgSegment<SgStatusAudience>(
                  value: SgStatusAudience.everyone,
                  label: l10n.commonEveryone,
                ),
              ],
            ),
            if (_lists.isNotEmpty) ...<Widget>[
              SgProfileSectionLabel(l10n.statusAudienceLists),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SgChip(
                  key: const ValueKey('sg-status-audience-lists'),
                  label: _audienceListIds.isEmpty
                      ? l10n.statusAudienceListsChoose
                      : l10n.statusAudienceListsSummary(
                          _audienceListIds.length,
                        ),
                  icon: 'list-checks',
                  variant: SgChipVariant.assist,
                  selected: _audienceListIds.isNotEmpty,
                  onPressed: () => unawaited(_chooseAudienceLists()),
                ),
              ),
            ],
            SizedBox(height: SgTokens.space[4]),
            SgPrimaryButton(
              key: const Key('sg-status-save'),
              label: l10n.statusSave,
              icon: 'seal-check',
              loading: _saving,
              onPressed: _saving ? null : () => _save(l10n),
            ),
            if (existing != null) ...<Widget>[
              SizedBox(height: SgTokens.space[2]),
              SgTonalButton(
                key: const Key('sg-status-clear'),
                label: l10n.statusClear,
                icon: 'trash',
                variant: SgTonalButtonVariant.danger,
                onPressed: _saving ? null : () => _clear(l10n),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
