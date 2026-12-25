// @summary Verify code screen SCR-003 at /signup/verify: 6-digit code entry, SMS Retriever autofill without SMS permission, 30 second resend back-off timer and all states.
// SG:SCR-003 — verify code screen at /signup/verify.
// SG:ACC-01 — verify with auto-fill from the SMS Retriever API without SMS permission and resend back-off with a plain timer.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_signup_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_inputs.dart';
import '../application/sg_signup_providers.dart';
import '../domain/sg_signup_state.dart';
import 'sg_signup_widgets.dart';

class SgVerifyCodeScreen extends ConsumerStatefulWidget {
  const SgVerifyCodeScreen({super.key, this.args});

  final SgVerifyArgs? args;

  @override
  ConsumerState<SgVerifyCodeScreen> createState() => _SgVerifyCodeScreenState();
}

class _SgVerifyCodeScreenState extends ConsumerState<SgVerifyCodeScreen> {
  final TextEditingController _code = TextEditingController();
  SgVerifyArgs? _args;
  bool _resolvedArgs = false;
  SgSignupViewStatus _status = SgSignupViewStatus.ready;
  String? _errorMessage;
  String? _fieldError;
  bool _autofilled = false;
  int _remaining = sgSignupResendBackoff.inSeconds;
  Timer? _timer;
  StreamSubscription<String>? _smsSubscription;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_resolvedArgs) return;
    _resolvedArgs = true;
    _args =
        widget.args ??
        ModalRoute.of(context)?.settings.arguments as SgVerifyArgs?;
    if (_args == null) {
      _status = SgSignupViewStatus.error;
      _errorMessage = SgLocalizations.of(context).signupErrorVerify;
      return;
    }
    _startTimer();
    if (_args!.channel == SgSignupChannel.sms) {
      final retriever = ref.read(sgSmsRetrieverProvider);
      _smsSubscription = retriever.messages.listen(_onSms);
      unawaited(retriever.start());
    }
  }

  void _onSms(String message) {
    final code = sgExtractSixDigitCode(message);
    if (code == null || !mounted) return;
    _code.text = code;
    setState(() {
      _autofilled = true;
      _fieldError = null;
    });
    unawaited(ref.read(sgSmsRetrieverProvider).stop());
  }

  void _startTimer() {
    _timer?.cancel();
    _remaining = sgSignupResendBackoff.inSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remaining <= 1) {
        timer.cancel();
        setState(() => _remaining = 0);
      } else {
        setState(() => _remaining--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_smsSubscription?.cancel());
    _code.dispose();
    super.dispose();
  }

  Future<void> _resend() async {
    final args = _args;
    if (args == null) return;
    final l10n = SgLocalizations.of(context);
    final api = ref.read(sgSignupApiProvider);
    setState(() {
      _status = SgSignupViewStatus.loading;
      _errorMessage = null;
      _autofilled = false;
    });
    try {
      await api.sendCode(identifier: args.identifier, channel: args.channel);
      if (!mounted) return;
      setState(() => _status = SgSignupViewStatus.ready);
      _startTimer();
    } on SgSignupException catch (error) {
      if (!mounted) return;
      setState(() {
        _status = sgSignupStatusFor(error);
        _errorMessage = sgSignupMessageFor(
          error,
          l10n,
          fallback: l10n.signupErrorSend,
        );
      });
    }
  }

  Future<void> _verify() async {
    final args = _args;
    if (args == null) return;
    final l10n = SgLocalizations.of(context);
    final code = _code.text.trim();
    if (code.length != 6) {
      setState(() => _fieldError = l10n.signupCodeInvalid);
      return;
    }
    final api = ref.read(sgSignupApiProvider);
    setState(() {
      _status = SgSignupViewStatus.loading;
      _errorMessage = null;
      _fieldError = null;
    });
    try {
      final token = await api.verifyCode(identifier: args.identifier, code: code);
      if (!mounted) return;
      _timer?.cancel();
      setState(() => _status = SgSignupViewStatus.ready);
      await Navigator.of(context).pushNamed(
        '/signup/username',
        arguments: SgUsernameArgs(registrationToken: token),
      );
    } on SgSignupException catch (error) {
      if (!mounted) return;
      setState(() {
        _status = sgSignupStatusFor(error);
        _errorMessage = error.kind == SgSignupErrorKind.invalidCode
            ? l10n.signupCodeInvalid
            : sgSignupMessageFor(error, l10n, fallback: l10n.signupErrorVerify);
      });
    }
  }

  String _sentText(SgLocalizations l10n) {
    final args = _args!;
    return switch (args.channel) {
      SgSignupChannel.voice => l10n.signupCodeSentVoice(args.identifier),
      SgSignupChannel.email => l10n.signupCodeSentEmail(args.identifier),
      SgSignupChannel.sms => l10n.signupCodeSentSms(args.identifier),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    final theme = Theme.of(context);
    if (_status != SgSignupViewStatus.ready) {
      return SgSignupScaffold(
        scaffoldKey: const Key('sg-verify-scaffold'),
        title: l10n.signupVerifyTitle,
        child: SgSignupStatePanel(
          status: _status,
          message: _errorMessage ?? '',
          onRetry: () => unawaited(
            _args == null ? Navigator.maybePop(context) : _verify(),
          ),
        ),
      );
    }
    final args = _args;
    if (args == null) return const SizedBox.shrink();
    final codeEmpty = _code.text.trim().isEmpty;
    return SgSignupScaffold(
      scaffoldKey: const Key('sg-verify-scaffold'),
      title: l10n.signupVerifyTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SgBidiText(
            _sentText(l10n),
            style: theme.textTheme.bodyMedium?.copyWith(color: sg.text),
          ),
          SizedBox(height: SgTokens.space[4]),
          SgTextField(
            key: const Key('sg-signup-code'),
            controller: _code,
            hintText: l10n.signupVerifyHint,
            helperText: l10n.signupVerifyLabel,
            errorText: _fieldError,
            prefixIcon: 'password',
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            maxLength: 6,
            semanticLabel: l10n.signupVerifyLabel,
            onChanged: (_) => setState(() {
              _fieldError = null;
            }),
            onSubmitted: (_) => unawaited(_verify()),
          ),
          if (_autofilled) ...<Widget>[
            SizedBox(height: SgTokens.space[2]),
            Semantics(
              liveRegion: true,
              child: SgBidiText(
                l10n.signupCodeAutofilled,
                key: const Key('sg-signup-autofilled'),
                style: theme.textTheme.bodySmall?.copyWith(color: sg.success),
              ),
            ),
          ],
          if (codeEmpty) ...<Widget>[
            SizedBox(height: SgTokens.space[3]),
            SgSignupEmptyHint(
              title: l10n.signupCodeEmptyTitle,
              message: l10n.signupCodeEmptyBody,
            ),
          ],
          SizedBox(height: SgTokens.space[4]),
          SgPrimaryButton(
            key: const Key('sg-signup-verify'),
            label: l10n.signupVerifyButton,
            icon: 'seal-check',
            onPressed: () => unawaited(_verify()),
          ),
          SizedBox(height: SgTokens.space[2]),
          SgTonalButton(
            key: const Key('sg-signup-resend'),
            label: _remaining > 0
                ? l10n.signupResendIn(_remaining)
                : l10n.signupResendCode,
            icon: 'clock-counter-clockwise',
            onPressed: _remaining > 0 ? null : () => unawaited(_resend()),
          ),
          SizedBox(height: SgTokens.space[2]),
          SgGhostButton(
            key: const Key('sg-signup-change-identifier'),
            label: l10n.signupChangeIdentifier,
            icon: 'arrow-bend-up-left',
            onPressed: () => Navigator.maybePop(context),
          ),
        ],
      ),
    );
  }
}
