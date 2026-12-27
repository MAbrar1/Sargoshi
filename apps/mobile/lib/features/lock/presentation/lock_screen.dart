// @summary App lock setup and gate screen SCR-007 at /lock: PIN or biometrics setup with lock-after presets, PIN gate with attempt delays and biometric fallback.
// SG:SCR-007 — app lock setup and gate at /lock.
// SG:PRV-14 — PIN and biometric app lock with fallback, lock-after presets, attempt delays and a gate that covers the whole app.
// SG:STC-01 — Off, PIN and Biometrics options persist through the app lock controller.
// SG:STC-02 — Immediately, 1 min, 5 min and 30 min lock-after presets persist with the app lock.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_app_lock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_logo.dart';
import '../../security/presentation/security_alert_sheet.dart';

class SgLockScreen extends StatefulWidget {
  const SgLockScreen({
    super.key,
    required this.controller,
    this.setup = false,
    this.onWrongPinLimit,
    this.onResetAfterWrongPin,
  });

  final SgAppLockController controller;

  /// Saves the ALR-04 log entry when the gate reaches three wrong PINs.
  final Future<void> Function()? onWrongPinLimit;

  /// Clears the local lock and local account data after the ALR-04 Reset.
  final Future<void> Function()? onResetAfterWrongPin;

  /// True for the /lock setup route, false for the whole-app gate.
  final bool setup;

  @override
  State<SgLockScreen> createState() => _SgLockScreenState();
}

class _SgLockScreenState extends State<SgLockScreen> {
  String _entry = '';
  bool _busy = false;
  String? _gateMessage;
  bool _biometricTried = false;
  Timer? _delayTimer;

  SgAppLockMode _setupMode = SgAppLockMode.off;
  SgLockAfter _setupAfter = SgLockAfter.oneMinute;
  final TextEditingController _pin = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  String? _pinError;
  String? _confirmError;
  bool _saving = false;
  bool _saved = false;
  bool _saveFailed = false;
  bool _biometricUnavailable = false;

  @override
  void initState() {
    super.initState();
    _setupMode = widget.controller.mode;
    _setupAfter = widget.controller.lockAfter;
    widget.controller.addListener(_onControllerChanged);
    if (!widget.setup) {
      unawaited(widget.controller.start());
      WidgetsBinding.instance.addPostFrameCallback((_) => _autoBiometric());
    }
    _syncDelayTimer();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _delayTimer?.cancel();
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    _syncDelayTimer();
    setState(() {});
  }

  void _syncDelayTimer() {
    if (widget.setup) return;
    final waiting = widget.controller.delayRemainingSeconds() > 0;
    if (waiting && _delayTimer == null) {
      _delayTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        if (widget.controller.delayRemainingSeconds() <= 0) {
          _delayTimer?.cancel();
          _delayTimer = null;
          _gateMessage = null;
        }
        setState(() {});
      });
    } else if (!waiting && _delayTimer != null) {
      _delayTimer?.cancel();
      _delayTimer = null;
    }
  }

  Future<void> _autoBiometric() async {
    if (_biometricTried || !mounted || widget.setup) return;
    _biometricTried = true;
    if (widget.controller.mode != SgAppLockMode.biometrics ||
        widget.controller.locked == false) {
      return;
    }
    final l10n = SgLocalizations.of(context);
    await _tryBiometric(l10n);
  }

  Future<void> _tryBiometric(SgLocalizations l10n) async {
    if (_busy || widget.controller.delayRemainingSeconds() > 0) return;
    setState(() => _busy = true);
    bool ok = false;
    try {
      ok = await widget.controller.unlockWithBiometric(
        reason: l10n.appLockBiometricReason,
        fallbackLabel: l10n.appLockBiometricUsePin,
      );
    } on Object {
      ok = false;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!ok) _gateMessage = l10n.appLockGateBiometricFailed;
    });
  }

  void _onDigit(int digit) {
    if (_busy || widget.controller.delayRemainingSeconds() > 0) return;
    if (widget.controller.loadingCredential ||
        widget.controller.credentialError) {
      return;
    }
    if (_entry.length >= sgAppLockPinLength) return;
    setState(() {
      _entry = '$_entry$digit';
      _gateMessage = null;
    });
    if (_entry.length == sgAppLockPinLength) unawaited(_submitPin());
  }

  void _onBackspace() {
    if (_busy || _entry.isEmpty) return;
    setState(() => _entry = _entry.substring(0, _entry.length - 1));
  }

  Future<void> _submitPin() async {
    if (_busy) return;
    final l10n = SgLocalizations.of(context);
    final pin = _entry;
    setState(() => _busy = true);
    bool ok;
    try {
      ok = await widget.controller.unlockWithPin(pin);
    } on SgAppLockException {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _entry = '';
        _gateMessage = l10n.appLockGateErrorBody;
      });
      return;
    }
    if (!mounted) return;
    final delay = widget.controller.delayRemainingSeconds();
    setState(() {
      _busy = false;
      _entry = '';
      if (!ok) {
        if (delay > 0) {
          _gateMessage = null;
        } else {
          final remaining =
              sgAppLockAttemptsBeforeDelay - widget.controller.failedAttempts;
          _gateMessage = l10n.appLockGateWrongPin(
            '$remaining'.replaceFirst('-', ''),
          );
        }
      }
    });
    _syncDelayTimer();
    if (!ok && !widget.setup && widget.controller.failedAttempts == 3) {
      await _handleWrongPinLimit();
    }
  }

  /// ALR-04: save the local alert, show the sheet and reset only after confirm.
  Future<void> _handleWrongPinLimit() async {
    try {
      await widget.onWrongPinLimit?.call();
    } on Object {
      // The local alert must never block the gate.
    }
    if (!mounted) return;
    final reset = await showSgWrongPinSheet(context);
    if (!reset || !mounted) return;
    final l10n = SgLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('sg-alr04-reset-dialog'),
        title: SgBidiText(l10n.alr04ResetTitle),
        content: SgBidiText(l10n.alr04ResetBody),
        actions: <Widget>[
          TextButton(
            key: const Key('sg-alr04-reset-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonClose),
          ),
          TextButton(
            key: const Key('sg-alr04-reset-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.alr04ResetConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.onResetAfterWrongPin?.call();
    } on Object {
      if (mounted) {
        setState(() => _gateMessage = l10n.alr04ResetFailed);
      }
    }
  }

  Future<void> _save(SgLocalizations l10n) async {
    final mode = _setupMode;
    if (mode != SgAppLockMode.off) {
      if (!sgIsValidAppLockPin(_pin.text)) {
        setState(() => _pinError = l10n.appLockPinLengthError);
        return;
      }
      if (_pin.text != _confirm.text) {
        setState(() => _confirmError = l10n.appLockPinMismatch);
        return;
      }
    }
    setState(() {
      _saving = true;
      _saved = false;
      _saveFailed = false;
      _biometricUnavailable = false;
      _pinError = null;
      _confirmError = null;
    });
    try {
      await widget.controller.configure(
        mode: mode,
        lockAfter: _setupAfter,
        pin: mode == SgAppLockMode.off ? null : _pin.text,
      );
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saved = true;
        _pin.clear();
        _confirm.clear();
      });
    } on SgAppLockException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        switch (error.kind) {
          case SgAppLockErrorKind.invalidPin:
            _pinError = l10n.appLockPinLengthError;
          case SgAppLockErrorKind.biometricUnavailable:
            _biometricUnavailable = true;
          case SgAppLockErrorKind.storage:
            _saveFailed = true;
        }
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.setup ? _buildSetup(context) : _buildGate(context);
  }

  Widget _buildGate(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final controller = widget.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final loading = controller.loadingCredential;
        final error = controller.credentialError;
        final delay = controller.delayRemainingSeconds();
        final biometrics = controller.mode == SgAppLockMode.biometrics;
        final message = delay > 0
            ? l10n.appLockGateDelay('$delay')
            : _gateMessage;
        return Scaffold(
          key: const Key('sg-lock-gate-scaffold'),
          backgroundColor: sg.bg,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(SgTokens.space[5]),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Center(child: SgLogo(size: SgTokens.space[8])),
                    SizedBox(height: SgTokens.space[4]),
                    SgBidiText(
                      l10n.appLockGateTitle,
                      textAlign: TextAlign.center,
                      style: textTheme.headlineSmall?.copyWith(
                        color: sg.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: SgTokens.space[1]),
                    SgBidiText(
                      biometrics
                          ? l10n.appLockGateBiometricPrompt
                          : l10n.appLockGatePinPrompt,
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(color: sg.text2),
                    ),
                    SizedBox(height: SgTokens.space[4]),
                    if (loading)
                      Semantics(
                        label: l10n.appLockGateLoading,
                        liveRegion: true,
                        child: const Column(
                          key: Key('sg-lock-loading'),
                          children: <Widget>[
                            SgSkeleton(
                              variant: SgSkeletonVariant.card,
                              animate: false,
                            ),
                            SizedBox(height: 12),
                            SgSkeleton(
                              variant: SgSkeletonVariant.listRow,
                              animate: false,
                            ),
                          ],
                        ),
                      )
                    else if (error)
                      Column(
                        key: const Key('sg-lock-gate-error'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          SgAlertCard(
                            level: SgAlertLevel.critical,
                            title: l10n.appLockGateErrorTitle,
                            message: l10n.appLockGateErrorBody,
                            tall: true,
                          ),
                          SizedBox(height: SgTokens.space[3]),
                          SgTonalButton(
                            key: const Key('sg-lock-retry'),
                            label: l10n.appLockGateRetry,
                            icon: 'clock-counter-clockwise',
                            onPressed: () =>
                                unawaited(controller.retryLoad()),
                          ),
                        ],
                      )
                    else ...<Widget>[
                      _PinDots(count: _entry.length),
                      if (message != null) ...<Widget>[
                        SizedBox(height: SgTokens.space[3]),
                        Semantics(
                          liveRegion: true,
                          child: SgAlertCard(
                            key: const Key('sg-lock-gate-message'),
                            level: delay > 0
                                ? SgAlertLevel.warning
                                : SgAlertLevel.critical,
                            title: l10n.appLockGateTitle,
                            message: message,
                          ),
                        ),
                      ],
                      if (_busy) ...<Widget>[
                        SizedBox(height: SgTokens.space[2]),
                        Semantics(
                          liveRegion: true,
                          child: SgBidiText(
                            l10n.appLockGateChecking,
                            key: const Key('sg-lock-checking'),
                            textAlign: TextAlign.center,
                            style: textTheme.bodySmall?.copyWith(
                              color: sg.text2,
                            ),
                          ),
                        ),
                      ],
                      SizedBox(height: SgTokens.space[4]),
                      Center(
                        child: SgPinPad(
                          semanticLabel: l10n.appLockPinPadLabel,
                          onDigit: _onDigit,
                          onBackspace: _onBackspace,
                          backspaceLabel: l10n.appLockGateBackspace,
                          onBiometric: biometrics && delay <= 0
                              ? () => unawaited(_tryBiometric(l10n))
                              : null,
                          biometricLabel: biometrics
                              ? l10n.appLockGateBiometricPrompt
                              : null,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSetup(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      key: const Key('sg-lock-setup-scaffold'),
      backgroundColor: sg.bg,
      appBar: AppBar(
        backgroundColor: sg.bg,
        foregroundColor: sg.text,
        title: SgBidiText(l10n.appLockTitle),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(SgTokens.space[4]),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _saving
                ? <Widget>[
                    Semantics(
                      liveRegion: true,
                      child: const Column(
                        key: Key('sg-lock-loading'),
                        children: <Widget>[
                          SgSkeleton(
                            variant: SgSkeletonVariant.card,
                            animate: false,
                          ),
                          SizedBox(height: 12),
                          SgSkeleton(
                            variant: SgSkeletonVariant.listRow,
                            animate: false,
                          ),
                        ],
                      ),
                    ),
                  ]
                : _setupChildren(context, l10n, sg, textTheme),
          ),
        ),
      ),
    );
  }

  List<Widget> _setupChildren(
    BuildContext context,
    SgLocalizations l10n,
    SgTokenTheme sg,
    TextTheme textTheme,
  ) {
    final enabled = _setupMode != SgAppLockMode.off;
    return <Widget>[
      SgBidiText(
        l10n.appLockTitle,
        style: textTheme.headlineSmall?.copyWith(
          color: sg.text,
          fontWeight: FontWeight.w700,
        ),
      ),
      SizedBox(height: SgTokens.space[1]),
      SgBidiText(
        l10n.appLockSetupSubtitle,
        style: textTheme.bodyMedium?.copyWith(color: sg.text2),
      ),
      SizedBox(height: SgTokens.space[3]),
      SgBanner(
        key: const Key('sg-lock-offline-hint'),
        variant: SgBannerVariant.info,
        icon: 'lock-key',
        message: l10n.appLockOfflineHint,
      ),
      SizedBox(height: SgTokens.space[4]),
      SgBidiText(
        l10n.appLockModeLabel,
        style: textTheme.labelLarge?.copyWith(
          color: sg.text2,
          fontWeight: FontWeight.w600,
        ),
      ),
      SizedBox(height: SgTokens.space[2]),
      SgSegmentedControl<SgAppLockMode>(
        key: const Key('sg-lock-mode'),
        semanticLabel: l10n.appLockModeLabel,
        value: _setupMode,
        onChanged: (value) {
          setState(() {
            _setupMode = value;
            _saved = false;
            _saveFailed = false;
            _biometricUnavailable = false;
            _pinError = null;
            _confirmError = null;
          });
        },
        options: <SgSegment<SgAppLockMode>>[
          SgSegment<SgAppLockMode>(
            value: SgAppLockMode.off,
            label: l10n.appLockModeOff,
            icon: 'lock-key',
          ),
          SgSegment<SgAppLockMode>(
            value: SgAppLockMode.pin,
            label: l10n.appLockModePin,
            icon: 'key',
          ),
          SgSegment<SgAppLockMode>(
            value: SgAppLockMode.biometrics,
            label: l10n.appLockModeBiometrics,
            icon: 'fingerprint',
          ),
        ],
      ),
      if (enabled) ...<Widget>[
        SizedBox(height: SgTokens.space[3]),
        SgBidiText(
          _setupMode == SgAppLockMode.biometrics
              ? l10n.appLockBiometricFallbackNote
              : l10n.appLockPinHint,
          style: textTheme.bodySmall?.copyWith(color: sg.text2),
        ),
        SizedBox(height: SgTokens.space[3]),
        SgTextField(
          key: const Key('sg-lock-pin'),
          variant: SgTextFieldVariant.pin,
          controller: _pin,
          hintText: l10n.appLockPinLabel,
          helperText: l10n.appLockPinHint,
          errorText: _pinError,
          obscureText: true,
          maxLength: sgAppLockPinLength,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          semanticLabel: l10n.appLockPinLabel,
          enabled: !_saving,
          onChanged: (_) => setState(() => _pinError = null),
        ),
        SizedBox(height: SgTokens.space[2]),
        SgTextField(
          key: const Key('sg-lock-pin-confirm'),
          variant: SgTextFieldVariant.pin,
          controller: _confirm,
          hintText: l10n.appLockPinConfirmLabel,
          errorText: _confirmError,
          obscureText: true,
          maxLength: sgAppLockPinLength,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          semanticLabel: l10n.appLockPinConfirmLabel,
          enabled: !_saving,
          onChanged: (_) => setState(() => _confirmError = null),
        ),
        SizedBox(height: SgTokens.space[3]),
        SgBidiText(
          l10n.appLockAfterLabel,
          style: textTheme.labelLarge?.copyWith(
            color: sg.text2,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: SgTokens.space[2]),
        Wrap(
          spacing: SgTokens.space[2],
          runSpacing: SgTokens.space[2],
          children: <Widget>[
            for (final preset in SgLockAfterSetting.options)
              SgChip(
                key: Key('sg-lock-after-${preset.wireValue}'),
                label: _afterLabel(l10n, preset),
                variant: SgChipVariant.filter,
                selected: _setupAfter == preset,
                onSelected: (_) {
                  setState(() {
                    _setupAfter = preset;
                    _saved = false;
                  });
                },
              ),
          ],
        ),
      ],
      if (_biometricUnavailable) ...<Widget>[
        SizedBox(height: SgTokens.space[3]),
        Column(
          key: const Key('sg-lock-permission'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SgAlertCard(
              level: SgAlertLevel.warning,
              title: l10n.reglockPermissionTitle,
              message: l10n.appLockBiometricUnavailable,
              tall: true,
            ),
            SizedBox(height: SgTokens.space[2]),
            SgTonalButton(
              key: const Key('sg-lock-retry'),
              label: l10n.appLockGateRetry,
              icon: 'clock-counter-clockwise',
              onPressed: () => unawaited(_save(l10n)),
            ),
          ],
        ),
      ],
      if (_saveFailed) ...<Widget>[
        SizedBox(height: SgTokens.space[3]),
        Column(
          key: const Key('sg-lock-error'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SgAlertCard(
              level: SgAlertLevel.critical,
              title: l10n.reglockErrorTitle,
              message: l10n.appLockSaveError,
              tall: true,
            ),
            SizedBox(height: SgTokens.space[2]),
            SgTonalButton(
              key: const Key('sg-lock-retry'),
              label: l10n.appLockGateRetry,
              icon: 'clock-counter-clockwise',
              onPressed: () => unawaited(_save(l10n)),
            ),
          ],
        ),
      ],
      if (_saved) ...<Widget>[
        SizedBox(height: SgTokens.space[3]),
        Semantics(
          liveRegion: true,
          child: Container(
            key: const Key('sg-lock-saved'),
            padding: EdgeInsets.all(SgTokens.space[3]),
            decoration: BoxDecoration(
              color: sg.s1,
              borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
              border: Border.all(color: sg.success),
            ),
            child: SgBidiText(
              l10n.appLockSaved,
              style: textTheme.bodyMedium?.copyWith(color: sg.text),
            ),
          ),
        ),
      ],
      SizedBox(height: SgTokens.space[4]),
      SgPrimaryButton(
        key: const Key('sg-lock-save'),
        label: l10n.appLockSave,
        icon: 'lock-key',
        loading: _saving,
        onPressed: _saving ? null : () => unawaited(_save(l10n)),
      ),
    ];
  }

  String _afterLabel(SgLocalizations l10n, SgLockAfter preset) {
    return switch (preset) {
      SgLockAfter.immediately => l10n.appLockAfterImmediately,
      SgLockAfter.oneMinute => l10n.appLockAfter1m,
      SgLockAfter.fiveMinutes => l10n.appLockAfter5m,
      SgLockAfter.thirtyMinutes => l10n.appLockAfter30m,
    };
  }
}

class _PinDots extends StatelessWidget {
  const _PinDots({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final sg = SgTheme.of(context);
    return Semantics(
      key: const Key('sg-lock-gate-dots'),
      label: '$count of $sgAppLockPinLength digits',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          for (var i = 0; i < sgAppLockPinLength; i++) ...<Widget>[
            if (i > 0) SizedBox(width: SgTokens.space[2]),
            Container(
              width: SgTokens.space[3],
              height: SgTokens.space[3],
              decoration: BoxDecoration(
                color: i < count ? sg.accentInk : sg.s2,
                shape: BoxShape.circle,
                border: Border.all(color: sg.line),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
