// @summary Inactive account manager screen SCR-021 at /security/inactive: Off, 6, 12 or 24 months, next deletion date, reminders and "I am still here".
// SG:ACC-18 — inactive account timer with keep-alive on every device.
// SG:STC-13 — Off, 6, 12 and 24 month options with 12 month default.
// SG:SCR-021 — inactive account manager at /security/inactive.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_account_lifecycle.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../profile/application/sg_profile_providers.dart';
import '../../profile/presentation/sg_profile_widgets.dart';
import '../application/sg_account_lifecycle_providers.dart';

class SgInactiveAccountScreen extends ConsumerStatefulWidget {
  const SgInactiveAccountScreen({super.key});

  @override
  ConsumerState<SgInactiveAccountScreen> createState() =>
      _SgInactiveAccountScreenState();
}

class _SgInactiveAccountScreenState
    extends ConsumerState<SgInactiveAccountScreen> {
  SgProfileViewStatus _status = SgProfileViewStatus.loading;
  SgInactiveStatus? _inactive;
  bool _busy = false;
  String? _notice;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_load()));
  }

  SgProfileViewStatus _statusFor(Object error) {
    if (error is SgAccountLifecycleException) {
      return switch (error.kind) {
        SgAccountLifecycleErrorKind.offline => SgProfileViewStatus.offline,
        SgAccountLifecycleErrorKind.unauthorized ||
        SgAccountLifecycleErrorKind.permissionDenied ||
        SgAccountLifecycleErrorKind.notFound =>
          SgProfileViewStatus.permissionDenied,
        _ => SgProfileViewStatus.error,
      };
    }
    return SgProfileViewStatus.error;
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _status = SgProfileViewStatus.loading;
      _notice = null;
    });
    try {
      final account = await ref.read(sgLocalAccountProvider.future);
      if (!mounted) return;
      if (account == null) {
        setState(() => _status = SgProfileViewStatus.empty);
        return;
      }
      final status = await ref
          .read(sgAccountLifecycleApiProvider)
          .getInactive(accessToken: account.accessToken);
      if (!mounted) return;
      setState(() {
        _inactive = status;
        _status = SgProfileViewStatus.ready;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _status = _statusFor(error));
    }
  }

  Future<void> _setMonths(int months) async {
    if (_busy) return;
    final l10n = SgLocalizations.of(context);
    final account = await ref.read(sgLocalAccountProvider.future);
    if (!mounted || account == null) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final status = await ref
          .read(sgAccountLifecycleApiProvider)
          .setInactive(accessToken: account.accessToken, months: months);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _inactive = status;
        _notice = l10n.inactiveSaved;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _status = _statusFor(error);
      });
    }
  }

  Future<void> _keepAlive() async {
    if (_busy) return;
    final l10n = SgLocalizations.of(context);
    final account = await ref.read(sgLocalAccountProvider.future);
    if (!mounted || account == null) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final status = await ref
          .read(sgAccountLifecycleApiProvider)
          .keepAlive(accessToken: account.accessToken);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _inactive = status;
        _notice = l10n.inactiveKeepAliveDone;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _status = _statusFor(error);
      });
    }
  }

  String _monthLabel(SgLocalizations l10n, int months) => switch (months) {
    0 => l10n.inactiveMonthsOff,
    6 => l10n.inactiveMonths6,
    12 => l10n.inactiveMonths12,
    _ => l10n.inactiveMonths24,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return SgProfileScaffold(
      scaffoldKey: const Key('sg-inactive-scaffold'),
      title: l10n.inactiveTitle,
      child: _status == SgProfileViewStatus.ready && _inactive != null
          ? _buildReady(context, l10n)
          : SgProfileStatePanel(
              prefix: 'sg-inactive-state',
              status: _status,
              l10n: l10n,
              onRetry: _load,
              emptyTitle: l10n.inactiveTitle,
              emptyBody: l10n.deleteAccountEmptyBody,
              emptyActionLabel: l10n.homeCreateAccount,
              onEmptyAction: () => Navigator.of(context).pushNamed('/signup'),
            ),
    );
  }

  Widget _buildReady(BuildContext context, SgLocalizations l10n) {
    final sg = SgTheme.of(context);
    final inactive = _inactive!;
    final next = inactive.nextDeletionAtMs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SgBidiText(
          l10n.inactiveIntro,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: sg.text2,
          ),
        ),
        SizedBox(height: SgTokens.space[4]),
        if (_notice != null) ...<Widget>[
          SgAlertCard(
            key: const Key('sg-inactive-notice'),
            level: SgAlertLevel.info,
            title: l10n.inactiveTitle,
            message: _notice!,
          ),
          SizedBox(height: SgTokens.space[3]),
        ],
        SgBidiText(
          l10n.inactiveChoiceLabel,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: sg.text,
          ),
        ),
        SizedBox(height: SgTokens.space[2]),
        Wrap(
          key: const Key('sg-inactive-options'),
          spacing: SgTokens.space[2],
          runSpacing: SgTokens.space[2],
          children: <Widget>[
            for (final months in SgInactiveAccountSetting.options)
              if (inactive.months == months)
                SgPrimaryButton(
                  key: Key('sg-inactive-option-$months'),
                  label: _monthLabel(l10n, months),
                  icon: 'clock-counter-clockwise',
                  onPressed: _busy ? null : () => unawaited(_setMonths(months)),
                )
              else
                SgTonalButton(
                  key: Key('sg-inactive-option-$months'),
                  label: _monthLabel(l10n, months),
                  icon: 'clock-counter-clockwise',
                  onPressed: _busy ? null : () => unawaited(_setMonths(months)),
                ),
          ],
        ),
        SizedBox(height: SgTokens.space[4]),
        SgSectionCard(
          key: const Key('sg-inactive-status'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SgBidiText(
                next == null
                    ? l10n.inactiveOffBody
                    : l10n.inactiveNextDeletion(
                        sgFormatTimestamp(context, next),
                      ),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: sg.text,
                ),
              ),
              if (next != null) ...<Widget>[
                SizedBox(height: SgTokens.space[2]),
                SgBidiText(
                  l10n.inactiveRemindersBody,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: sg.text2,
                  ),
                ),
                SizedBox(height: SgTokens.space[3]),
                SgPrimaryButton(
                  key: const Key('sg-inactive-keep-alive'),
                  label: l10n.inactiveKeepAlive,
                  icon: 'heartbeat',
                  loading: _busy,
                  onPressed: _busy ? null : () => unawaited(_keepAlive()),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
