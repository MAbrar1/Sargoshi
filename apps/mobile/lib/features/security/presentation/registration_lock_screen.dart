// @summary Registration lock screen SCR-017 at /security/reglock: set, change, re-enter and remove the registration lock PIN with hint-free copy, 14-day reminder and all states.
// SG:SCR-017 — registration lock PIN screen at /security/reglock.
// SG:ACC-09 — registration lock PIN set, change, remove, hint-free recovery copy and the 14-day re-enter reminder.
// SG:STC-03 — Set, change and remove actions match the STC-03 Registration lock PIN setting.
// SG:ALR-07 — a set, change or removal records the registration lock changed alert.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_database_providers.dart';
import '../../../data/sg_identity_store.dart';
import '../../../data/sg_lifecycle_alerts.dart';
import '../../../data/sg_registration_lock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_inputs.dart';
import '../../profile/application/sg_profile_providers.dart';
import '../../profile/presentation/sg_profile_widgets.dart';
import '../application/sg_registration_lock_providers.dart';

class SgRegistrationLockScreen extends ConsumerStatefulWidget {
  const SgRegistrationLockScreen({super.key, this.nowMs});

  final int Function()? nowMs;

  @override
  ConsumerState<SgRegistrationLockScreen> createState() =>
      _SgRegistrationLockScreenState();
}

class _SgRegistrationLockScreenState
    extends ConsumerState<SgRegistrationLockScreen> {
  final TextEditingController _currentPin = TextEditingController();
  final TextEditingController _pin = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  SgProfileViewStatus _status = SgProfileViewStatus.loading;
  SgLocalIdentity? _account;
  SgRegistrationLockState _lock = const SgRegistrationLockState.off();
  String? _currentError;
  String? _pinError;
  String? _confirmError;
  String? _notice;
  bool _busy = false;
  bool _offline = false;
  bool _permission = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_load()));
  }

  @override
  void dispose() {
    _currentPin.dispose();
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  int _now() => widget.nowMs?.call() ?? DateTime.now().millisecondsSinceEpoch;

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _status = SgProfileViewStatus.loading;
      _offline = false;
      _permission = false;
      _failed = false;
    });
    try {
      ref.invalidate(sgLocalAccountProvider);
      final account = await ref.read(sgLocalAccountProvider.future);
      if (!mounted) return;
      if (account == null) {
        setState(() {
          _account = null;
          _status = SgProfileViewStatus.empty;
        });
        return;
      }
      final stored = await ref.read(sgRegistrationLockStoreProvider).load();
      if (!mounted) return;
      try {
        final remoteEnabled = await ref
            .read(sgRegistrationLockApiProvider)
            .getStatus(accessToken: account.accessToken);
        final synced = SgRegistrationLockState(
          enabled: remoteEnabled,
          lastConfirmedAtMs: remoteEnabled && stored.enabled
              ? stored.lastConfirmedAtMs
              : null,
        );
        await ref.read(sgRegistrationLockStoreProvider).save(synced);
        if (!mounted) return;
        setState(() {
          _account = account;
          _lock = synced;
          _status = SgProfileViewStatus.ready;
        });
      } on SgRegistrationLockException catch (error) {
        if (!mounted) return;
        setState(() {
          _account = account;
          _lock = stored;
          _status = switch (error.kind) {
            SgRegistrationLockErrorKind.offline => SgProfileViewStatus.offline,
            SgRegistrationLockErrorKind.permissionDenied ||
            SgRegistrationLockErrorKind.currentPinRequired ||
            SgRegistrationLockErrorKind.invalidCurrentPin ||
            SgRegistrationLockErrorKind.invalidPin =>
              SgProfileViewStatus.permissionDenied,
            _ => SgProfileViewStatus.error,
          };
        });
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _status = sgProfileStatusForError(error);
      });
    }
  }

  void _clearFeedback() {
    _currentError = null;
    _pinError = null;
    _confirmError = null;
    _notice = null;
    _offline = false;
    _permission = false;
    _failed = false;
  }

  Future<void> _recordChanged() async {
    final runtime = ref.read(sgDatabaseRuntimeProvider);
    if (runtime == null) return;
    try {
      await sgRecordLifecycleAlert(runtime, 'ALR-07');
    } on Object {
      // The lock change already succeeded; the alert is best effort.
    }
  }

  Future<void> _submitPin() async {
    final l10n = SgLocalizations.of(context);
    final wasEnabled = _lock.enabled;
    final currentPin = _currentPin.text;
    if (wasEnabled && !sgIsValidRegistrationLockPin(currentPin)) {
      setState(() {
        _clearFeedback();
        _currentError = l10n.reglockCurrentPinLengthError;
      });
      return;
    }
    final pin = _pin.text;
    if (!sgIsValidRegistrationLockPin(pin)) {
      setState(() {
        _clearFeedback();
        _pinError = l10n.reglockPinLengthError;
      });
      return;
    }
    if (pin != _confirm.text) {
      setState(() {
        _clearFeedback();
        _confirmError = l10n.reglockPinMismatch;
      });
      return;
    }
    final account = _account;
    if (account == null || _busy) return;
    final reminderDue = _lock.reminderDueAt(_now());
    setState(() {
      _busy = true;
      _clearFeedback();
    });
    try {
      await ref
          .read(sgRegistrationLockApiProvider)
          .setPin(
            accessToken: account.accessToken,
            pin: pin,
            currentPin: wasEnabled ? currentPin : null,
          );
      final now = _now();
      final next = SgRegistrationLockState(
        enabled: true,
        lastConfirmedAtMs: now,
      );
      await ref.read(sgRegistrationLockStoreProvider).save(next);
      await _recordChanged();
      if (!mounted) return;
      setState(() {
        _lock = next;
        _busy = false;
        _notice = !wasEnabled
            ? l10n.reglockSaved
            : reminderDue
            ? l10n.reglockReentered
            : l10n.reglockSaved;
        _currentPin.clear();
        _pin.clear();
        _confirm.clear();
      });
    } on SgRegistrationLockException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        switch (error.kind) {
          case SgRegistrationLockErrorKind.offline:
            _offline = true;
          case SgRegistrationLockErrorKind.permissionDenied:
            _permission = true;
          case SgRegistrationLockErrorKind.rateLimited:
            _notice = error.retryAfterSeconds == null
                ? l10n.reglockError
                : l10n.reglockRateLimited('${error.retryAfterSeconds}');
          case SgRegistrationLockErrorKind.invalidPin:
            _pinError = l10n.reglockPinLengthError;
          case SgRegistrationLockErrorKind.currentPinRequired ||
              SgRegistrationLockErrorKind.invalidCurrentPin:
            _currentError = l10n.reglockCurrentPinWrong;
          case SgRegistrationLockErrorKind.server ||
              SgRegistrationLockErrorKind.invalidResponse:
            _failed = true;
        }
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  Future<void> _remove() async {
    final l10n = SgLocalizations.of(context);
    final account = _account;
    if (account == null || _busy) return;
    final currentPin = _currentPin.text;
    if (!sgIsValidRegistrationLockPin(currentPin)) {
      setState(() {
        _clearFeedback();
        _currentError = l10n.reglockCurrentPinLengthError;
      });
      return;
    }
    final confirmed = await showSgDialog(
      context,
      title: l10n.reglockRemoveTitle,
      message: l10n.reglockRemoveBody,
      confirmLabel: l10n.reglockRemoveConfirm,
      cancelLabel: l10n.reglockCancel,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _busy = true;
      _clearFeedback();
    });
    try {
      await ref
          .read(sgRegistrationLockApiProvider)
          .removePin(accessToken: account.accessToken, currentPin: currentPin);
      const next = SgRegistrationLockState.off();
      await ref.read(sgRegistrationLockStoreProvider).save(next);
      await _recordChanged();
      if (!mounted) return;
      setState(() {
        _lock = next;
        _busy = false;
        _notice = l10n.reglockRemoved;
        _currentPin.clear();
        _pin.clear();
        _confirm.clear();
      });
    } on SgRegistrationLockException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        switch (error.kind) {
          case SgRegistrationLockErrorKind.offline:
            _offline = true;
          case SgRegistrationLockErrorKind.permissionDenied:
            _permission = true;
          case SgRegistrationLockErrorKind.rateLimited:
            _notice = error.retryAfterSeconds == null
                ? l10n.reglockError
                : l10n.reglockRateLimited('${error.retryAfterSeconds}');
          case SgRegistrationLockErrorKind.invalidPin:
            _failed = true;
          case SgRegistrationLockErrorKind.currentPinRequired ||
              SgRegistrationLockErrorKind.invalidCurrentPin:
            _currentError = l10n.reglockCurrentPinWrong;
          case SgRegistrationLockErrorKind.server ||
              SgRegistrationLockErrorKind.invalidResponse:
            _failed = true;
        }
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return SgProfileScaffold(
      scaffoldKey: const Key('sg-reglock-scaffold'),
      title: l10n.reglockTitle,
      child: _status == SgProfileViewStatus.ready
          ? _buildReady(context, l10n)
          : SgProfileStatePanel(
              prefix: 'sg-reglock',
              status: _status,
              l10n: l10n,
              onRetry: _load,
              emptyTitle: l10n.reglockEmptyTitle,
              emptyBody: l10n.reglockEmptyBody,
              emptyActionLabel: l10n.homeCreateAccount,
              onEmptyAction: () async {
                await Navigator.of(context).pushNamed('/signup');
                if (mounted) await _load();
              },
            ),
    );
  }

  Widget _buildReady(BuildContext context, SgLocalizations l10n) {
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final enabled = _lock.enabled;
    final now = _now();
    final reminderDue = _lock.reminderDueAt(now);
    final lastConfirmed = _lock.lastConfirmedAtMs == null
        ? l10n.reglockNeverConfirmed
        : l10n.reglockLastConfirmed(
            sgFormatTimestamp(context, _lock.lastConfirmedAtMs!),
          );
    final actionLabel = !enabled
        ? l10n.reglockSetAction
        : reminderDue
        ? l10n.reglockReenterAction
        : l10n.reglockChangeAction;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (enabled)
          SgSectionCard(
            key: const Key('sg-reglock-on'),
            title: l10n.reglockOnTitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SgBidiText(
                  l10n.reglockOnBody,
                  style: textTheme.bodyMedium?.copyWith(color: sg.text),
                ),
                SizedBox(height: SgTokens.space[2]),
                SgBidiText(
                  lastConfirmed,
                  key: const Key('sg-reglock-last-confirmed'),
                  style: textTheme.bodySmall?.copyWith(color: sg.text2),
                ),
              ],
            ),
          )
        else
          SgSectionCard(
            key: const Key('sg-reglock-intro-card'),
            child: SgBidiText(
              l10n.reglockIntro,
              key: const Key('sg-reglock-intro'),
              style: textTheme.bodyMedium?.copyWith(color: sg.text),
            ),
          ),
        SizedBox(height: SgTokens.space[3]),
        SgAlertCard(
          key: const Key('sg-reglock-hint-free'),
          level: SgAlertLevel.info,
          title: l10n.reglockHintFreeTitle,
          message: l10n.reglockHintFreeNote,
          tall: true,
        ),
        if (reminderDue) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-reglock-reminder'),
            level: SgAlertLevel.warning,
            title: l10n.reglockReminderTitle,
            message: l10n.reglockReminderBody,
            tall: true,
          ),
        ],
        if (_notice != null) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          Semantics(
            liveRegion: true,
            child: Container(
              key: const Key('sg-reglock-notice'),
              padding: EdgeInsets.all(SgTokens.space[3]),
              decoration: BoxDecoration(
                color: sg.s1,
                borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
                border: Border.all(color: sg.line),
              ),
              child: SgBidiText(
                _notice!,
                style: textTheme.bodyMedium?.copyWith(color: sg.text),
              ),
            ),
          ),
        ],
        if (_offline) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-reglock-save-offline'),
            level: SgAlertLevel.warning,
            title: l10n.reglockOfflineTitle,
            message: l10n.reglockOffline,
            actionLabel: l10n.reglockRetry,
            onAction: _busy ? null : () => unawaited(_submitPin()),
          ),
        ],
        if (_permission) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-reglock-save-permission'),
            level: SgAlertLevel.warning,
            title: l10n.reglockPermissionTitle,
            message: l10n.reglockPermissionDenied,
            actionLabel: l10n.reglockRetry,
            onAction: _busy ? null : () => unawaited(_submitPin()),
          ),
        ],
        if (_failed) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-reglock-save-error'),
            level: SgAlertLevel.critical,
            title: l10n.reglockErrorTitle,
            message: l10n.reglockError,
            actionLabel: l10n.reglockRetry,
            onAction: _busy ? null : () => unawaited(_submitPin()),
          ),
        ],
        SizedBox(height: SgTokens.space[4]),
        if (enabled) ...<Widget>[
          SgTextField(
            key: const Key('sg-reglock-current'),
            variant: SgTextFieldVariant.pin,
            controller: _currentPin,
            hintText: l10n.reglockCurrentPinLabel,
            helperText: l10n.reglockCurrentPinHint,
            errorText: _currentError,
            obscureText: true,
            maxLength: sgRegistrationLockPinLength,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            semanticLabel: l10n.reglockCurrentPinLabel,
            enabled: !_busy,
            onChanged: (_) => setState(() => _currentError = null),
          ),
          SizedBox(height: SgTokens.space[2]),
        ],
        SgTextField(
          key: const Key('sg-reglock-pin'),
          variant: SgTextFieldVariant.pin,
          controller: _pin,
          hintText: enabled ? l10n.reglockNewPinLabel : l10n.reglockPinLabel,
          helperText: l10n.reglockPinHint,
          errorText: _pinError,
          obscureText: true,
          maxLength: sgRegistrationLockPinLength,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          semanticLabel: enabled
              ? l10n.reglockNewPinLabel
              : l10n.reglockPinLabel,
          enabled: !_busy,
          onChanged: (_) => setState(() => _pinError = null),
        ),
        SizedBox(height: SgTokens.space[2]),
        SgTextField(
          key: const Key('sg-reglock-confirm'),
          variant: SgTextFieldVariant.pin,
          controller: _confirm,
          hintText: l10n.reglockPinConfirmLabel,
          errorText: _confirmError,
          obscureText: true,
          maxLength: sgRegistrationLockPinLength,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          semanticLabel: l10n.reglockPinConfirmLabel,
          enabled: !_busy,
          onChanged: (_) => setState(() => _confirmError = null),
          onSubmitted: (_) => unawaited(_submitPin()),
        ),
        SizedBox(height: SgTokens.space[4]),
        SgPrimaryButton(
          key: const Key('sg-reglock-submit'),
          label: actionLabel,
          icon: 'key',
          loading: _busy,
          onPressed: _busy ? null : () => unawaited(_submitPin()),
        ),
        if (enabled) ...<Widget>[
          SizedBox(height: SgTokens.space[2]),
          SgTonalButton(
            key: const Key('sg-reglock-remove'),
            label: l10n.reglockRemoveAction,
            icon: 'trash',
            variant: SgTonalButtonVariant.danger,
            onPressed: _busy ? null : () => unawaited(_remove()),
          ),
        ],
      ],
    );
  }
}
