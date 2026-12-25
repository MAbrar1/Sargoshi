// @summary Sign-up screen SCR-002 at /signup: welcome, phone or email choice, identifier validation, SMS or voice or email code request with loading, empty, error, offline and permission states.
// SG:SCR-002 — sign-up phone or email screen at /signup.
// SG:ACC-01 — phone or email sign-up with code by SMS, email or in-app voice call and typed errors.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_signup_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_logo.dart';
import '../application/sg_signup_providers.dart';
import '../domain/sg_signup_state.dart';
import 'sg_signup_widgets.dart';

class SgSignupScreen extends ConsumerStatefulWidget {
  const SgSignupScreen({super.key});

  @override
  ConsumerState<SgSignupScreen> createState() => _SgSignupScreenState();
}

class _SgSignupScreenState extends ConsumerState<SgSignupScreen> {
  final TextEditingController _identifier = TextEditingController();
  SgSignupChannel _channel = SgSignupChannel.sms;
  SgSignupViewStatus _status = SgSignupViewStatus.ready;
  String? _errorMessage;
  String? _fieldError;
  bool _retryVoice = false;

  @override
  void dispose() {
    _identifier.dispose();
    super.dispose();
  }

  Future<void> _send({bool voice = false}) async {
    final l10n = SgLocalizations.of(context);
    final isPhone = _channel != SgSignupChannel.email;
    final identifier = _identifier.text.trim();
    final validation = sgValidateIdentifier(_identifier.text, phone: isPhone);
    if (validation != null) {
      setState(() {
        _fieldError = validation == SgIdentifierError.empty
            ? l10n.signupIdentifierEmptyTitle
            : isPhone
            ? l10n.signupIdentifierInvalidPhone
            : l10n.signupIdentifierInvalidEmail;
      });
      return;
    }
    final channel = voice ? SgSignupChannel.voice : _channel;
    final api = ref.read(sgSignupApiProvider);
    setState(() {
      _status = SgSignupViewStatus.loading;
      _errorMessage = null;
      _fieldError = null;
      _retryVoice = voice;
    });
    try {
      await api.sendCode(identifier: identifier, channel: channel);
      if (!mounted) return;
      setState(() => _status = SgSignupViewStatus.ready);
      await Navigator.of(context).pushNamed(
        '/signup/verify',
        arguments: SgVerifyArgs(identifier: identifier, channel: channel),
      );
    } on SgSignupException catch (error) {
      if (!mounted) return;
      setState(() {
        _status = sgSignupStatusFor(error);
        _errorMessage = sgSignupMessageFor(
          error,
          l10n,
          fallback: l10n.signupErrorSend,
          voice: voice,
        );
      });
    }
  }

  String _identifierLabel(SgSignupChannel channel) {
    return channel == SgSignupChannel.email
        ? SgLocalizations.of(context).signupEmailLabel
        : SgLocalizations.of(context).signupPhoneLabel;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    final theme = Theme.of(context);
    if (_status != SgSignupViewStatus.ready) {
      return SgSignupScaffold(
        scaffoldKey: const Key('sg-signup-scaffold'),
        title: l10n.signupTitle,
        child: SgSignupStatePanel(
          status: _status,
          message: _errorMessage ?? '',
          onRetry: () => unawaited(_send(voice: _retryVoice)),
        ),
      );
    }
    final isEmail = _channel == SgSignupChannel.email;
    final isEmpty = _identifier.text.trim().isEmpty;
    return SgSignupScaffold(
      scaffoldKey: const Key('sg-signup-scaffold'),
      title: l10n.signupTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(child: SgLogo(size: SgTokens.space[8])),
          SizedBox(height: SgTokens.space[4]),
          SgBidiText(
            l10n.signupWelcomeTitle,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: sg.text,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: SgTokens.space[1]),
          SgBidiText(
            l10n.signupWelcomeBody,
            style: theme.textTheme.bodyMedium?.copyWith(color: sg.text2),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: SgTokens.space[5]),
          SgSegmentedControl<SgSignupChannel>(
            key: const Key('sg-signup-channel'),
            options: <SgSegment<SgSignupChannel>>[
              SgSegment<SgSignupChannel>(
                value: SgSignupChannel.sms,
                label: l10n.signupMethodPhone,
                icon: 'phone',
              ),
              SgSegment<SgSignupChannel>(
                value: SgSignupChannel.email,
                label: l10n.signupMethodEmail,
                icon: 'paper-plane-tilt',
              ),
            ],
            value: _channel,
            onChanged: (value) {
              setState(() {
                _channel = value;
                _fieldError = null;
              });
            },
            semanticLabel: l10n.signupTitle,
          ),
          SizedBox(height: SgTokens.space[4]),
          SgTextField(
            key: const Key('sg-signup-identifier'),
            controller: _identifier,
            hintText: isEmail ? l10n.signupEmailHint : l10n.signupPhoneHint,
            helperText: _identifierLabel(_channel),
            errorText: _fieldError,
            prefixIcon: isEmail ? 'paper-plane-tilt' : 'phone',
            keyboardType: isEmail
                ? TextInputType.emailAddress
                : TextInputType.phone,
            textInputAction: TextInputAction.done,
            semanticLabel: _identifierLabel(_channel),
            onChanged: (_) => setState(() => _fieldError = null),
            onSubmitted: (_) => unawaited(_send()),
          ),
          SizedBox(height: SgTokens.space[3]),
          if (isEmpty)
            SgSignupEmptyHint(
              title: l10n.signupIdentifierEmptyTitle,
              message: l10n.signupIdentifierEmptyBody,
            ),
          if (isEmpty) SizedBox(height: SgTokens.space[3]),
          SgPrimaryButton(
            key: const Key('sg-signup-send'),
            label: isEmail ? l10n.signupSendCodeEmail : l10n.signupSendCode,
            icon: 'paper-plane-tilt',
            onPressed: () => unawaited(_send()),
          ),
          if (!isEmail) ...<Widget>[
            SizedBox(height: SgTokens.space[2]),
            SgGhostButton(
              key: const Key('sg-signup-voice'),
              label: l10n.signupSendCodeVoice,
              icon: 'phone',
              onPressed: () => unawaited(_send(voice: true)),
            ),
          ],
        ],
      ),
    );
  }
}
