// @summary Inactive account manager screen SCR-021 at /security/inactive: choose Off, 6, 12 or 24 months, see the 30/7/1-day reminder stage and tap I am still here.
// SG:SCR-021 — inactive account manager screen with all states.
// SG:ACC-18 — inactive account timer and gentle reminders with one-tap still here.
// SG:STC-13 — settings row Inactive account: Off, 6, 12, 24 months, default 12 months.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_account_lifecycle.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../profile/application/sg_account_lifecycle_providers.dart';
import '../../profile/application/sg_profile_providers.dart';
import 'sg_lifecycle_widgets.dart';

class SgInactiveAccountScreen extends ConsumerStatefulWidget {
  const SgInactiveAccountScreen({super.key});

  @override
  ConsumerState<SgInactiveAccountScreen> createState() =>
      _SgInactiveAccountScreenState();
}

class _SgInactiveAccountScreenState
    extends ConsumerState<SgInactiveAccountScreen> {
  SgLifecycleViewState _view = SgLifecycleViewState.loading;
  SgInactivityState? _state;
  int? _selected;
  bool _busy = false;
  String? _notice;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    if (mounted) setState(() => _view = SgLifecycleViewState.loading);
    try {
      final account = await ref.read(sgLocalAccountProvider.future);
      final service = ref.read(sgAccountLifecycleServiceProvider);
      if (account == null || service == null) {
        if (mounted) setState(() => _view = SgLifecycleViewState.error);
        return;
      }
      final state = await service.api.inactivity(
        accessToken: account.accessToken,
      );
      if (!mounted) return;
      setState(() {
        _state = state;
        _selected = state.months;
        _view = SgLifecycleViewState.ready;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _view = sgLifecycleStateForError(error));
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    final l10n = SgLocalizations.of(context);
    try {
      final account = await ref.read(sgLocalAccountProvider.future);
      final service = ref.read(sgAccountLifecycleServiceProvider);
      if (account == null || service == null) {
        if (mounted) {
          setState(() {
            _busy = false;
            _view = SgLifecycleViewState.error;
          });
        }
        return;
      }
      await service.api.setInactivity(
        accessToken: account.accessToken,
        months: _selected,
      );
      final state = await service.api.inactivity(
        accessToken: account.accessToken,
      );
      if (!mounted) return;
      setState(() {
        _state = state;
        _selected = state.months;
        _busy = false;
        _notice = l10n.inactiveSaved;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _view = sgLifecycleStateForError(error);
      });
    }
  }

  Future<void> _checkin() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    final l10n = SgLocalizations.of(context);
    try {
      final account = await ref.read(sgLocalAccountProvider.future);
      final service = ref.read(sgAccountLifecycleServiceProvider);
      if (account == null || service == null) {
        if (mounted) {
          setState(() {
            _busy = false;
            _view = SgLifecycleViewState.error;
          });
        }
        return;
      }
      await service.api.inactivityCheckin(accessToken: account.accessToken);
      final state = await service.api.inactivity(
        accessToken: account.accessToken,
      );
      if (!mounted) return;
      setState(() {
        _state = state;
        _busy = false;
        _notice = l10n.inactiveCheckedIn;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _view = sgLifecycleStateForError(error);
      });
    }
  }

  String _problemMessage(SgLocalizations l10n, SgLifecycleViewState state) {
    return switch (state) {
      SgLifecycleViewState.offline => l10n.inactiveOffline,
      SgLifecycleViewState.permissionDenied => l10n.inactivePermissionDenied,
      _ => l10n.inactiveError,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    if (_view == SgLifecycleViewState.loading) {
      return SgLifecycleScaffold(
        scaffoldKey: const Key('sg-inactive-scaffold'),
        title: l10n.inactiveTitle,
        child: SgLifecycleLoading(label: l10n.inactiveLoading),
      );
    }
    if (_view != SgLifecycleViewState.ready) {
      return SgLifecycleScaffold(
        scaffoldKey: const Key('sg-inactive-scaffold'),
        title: l10n.inactiveTitle,
        child: SgLifecycleProblemPanel(
          title: l10n.inactiveTitle,
          message: _problemMessage(l10n, _view),
          onRetry: _load,
        ),
      );
    }
    final state = _state;
    final stage = state?.stage ?? 0;
    return SgLifecycleScaffold(
      scaffoldKey: const Key('sg-inactive-scaffold'),
      title: l10n.inactiveTitle,
      child: ListView(
        padding: EdgeInsets.all(SgTokens.space[4]),
        children: <Widget>[
          SgBidiText(
            l10n.inactiveBody,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: sg.text2),
          ),
          SizedBox(height: SgTokens.space[4]),
          if (stage == 1)
            SgAlertCard(
              key: const Key('sg-inactive-reminder-30'),
              level: SgAlertLevel.info,
              title: l10n.inactiveTitle,
              message: l10n.inactiveReminder30,
            ),
          if (stage == 2)
            SgAlertCard(
              key: const Key('sg-inactive-reminder-7'),
              level: SgAlertLevel.warning,
              title: l10n.inactiveTitle,
              message: l10n.inactiveReminder7,
            ),
          if (stage >= 3)
            SgAlertCard(
              key: const Key('sg-inactive-reminder-1'),
              level: SgAlertLevel.critical,
              title: l10n.inactiveTitle,
              message: l10n.inactiveReminder1,
            ),
          if (state?.months != null && state?.daysLeft != null) ...<Widget>[
            SizedBox(height: SgTokens.space[2]),
            SgBidiText(
              l10n.inactiveDaysLeft(state!.daysLeft!),
              key: const Key('sg-inactive-days-left'),
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: sg.text2),
            ),
          ],
          if (state?.months == null) ...<Widget>[
            SizedBox(height: SgTokens.space[2]),
            SgBidiText(
              l10n.inactiveEmpty,
              key: const Key('sg-inactive-empty'),
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: sg.text2),
            ),
          ],
          SizedBox(height: SgTokens.space[4]),
          Wrap(
            spacing: SgTokens.space[2],
            runSpacing: SgTokens.space[2],
            children: <Widget>[
              for (final months in <int?>[null, ...SgInactiveAccountSetting.choices])
                if (_selected == months)
                  SgPrimaryButton(
                    key: Key('sg-inactive-choice-${months ?? 'off'}'),
                    label: months == null
                        ? l10n.inactiveOff
                        : l10n.inactiveMonths(months),
                    icon: 'clock-counter-clockwise',
                    onPressed: _busy
                        ? null
                        : () => setState(() => _selected = months),
                  )
                else
                  SgTonalButton(
                    key: Key('sg-inactive-choice-${months ?? 'off'}'),
                    label: months == null
                        ? l10n.inactiveOff
                        : l10n.inactiveMonths(months),
                    icon: 'clock-counter-clockwise',
                    onPressed: _busy
                        ? null
                        : () => setState(() => _selected = months),
                  ),
            ],
          ),
          SizedBox(height: SgTokens.space[4]),
          SgPrimaryButton(
            key: const Key('sg-inactive-save'),
            label: l10n.inactiveSave,
            icon: 'seal-check',
            loading: _busy,
            onPressed: _busy ? null : _save,
          ),
          SizedBox(height: SgTokens.space[2]),
          SgTonalButton(
            key: const Key('sg-inactive-still-here'),
            label: l10n.inactiveStillHere,
            icon: 'user-circle',
            onPressed: _busy ? null : _checkin,
          ),
          if (_notice != null) ...<Widget>[
            SizedBox(height: SgTokens.space[3]),
            Semantics(
              liveRegion: true,
              child: SgBidiText(
                _notice!,
                key: const Key('sg-inactive-notice'),
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: sg.text),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
