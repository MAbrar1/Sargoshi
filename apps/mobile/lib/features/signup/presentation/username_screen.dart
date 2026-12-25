// @summary Choose username screen SCR-004 at /signup/username: live local username rules, unique-name errors, real device registration and encrypted local account save.
// SG:SCR-004 — choose username screen at /signup/username.
// SG:ACC-01 — unique username, device key registration and typed errors.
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

class SgUsernameScreen extends ConsumerStatefulWidget {
  const SgUsernameScreen({super.key, this.args});

  final SgUsernameArgs? args;

  @override
  ConsumerState<SgUsernameScreen> createState() => _SgUsernameScreenState();
}

class _SgUsernameScreenState extends ConsumerState<SgUsernameScreen> {
  final TextEditingController _username = TextEditingController();
  SgUsernameArgs? _args;
  bool _resolvedArgs = false;
  SgSignupViewStatus _status = SgSignupViewStatus.ready;
  String? _errorMessage;
  String? _fieldError;
  SgSignupAccount? _pendingAccount;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_resolvedArgs) return;
    _resolvedArgs = true;
    _args =
        widget.args ??
        ModalRoute.of(context)?.settings.arguments as SgUsernameArgs?;
    if (_args == null) {
      _status = SgSignupViewStatus.error;
      _errorMessage = SgLocalizations.of(context).signupErrorRegister;
    }
  }

  @override
  void dispose() {
    _username.dispose();
    super.dispose();
  }

  String? _validate(String raw, SgLocalizations l10n) {
    final error = sgValidateUsername(raw);
    return switch (error) {
      null => null,
      SgUsernameError.empty => l10n.signupUsernameInvalid,
      SgUsernameError.length => l10n.signupUsernameInvalid,
      SgUsernameError.start => l10n.signupUsernameInvalid,
      SgUsernameError.characters => l10n.signupUsernameInvalid,
      SgUsernameError.reserved => l10n.signupUsernameReserved,
    };
  }

  Future<void> _savePending(SgSignupAccount account, SgLocalizations l10n) async {
    final store = ref.read(sgSignupStoreProvider);
    if (store == null) {
      if (!mounted) return;
      setState(() {
        _status = SgSignupViewStatus.error;
        _errorMessage = l10n.signupErrorRegister;
      });
      return;
    }
    try {
      await store.saveAccount(
        account,
        nowMs: DateTime.now().millisecondsSinceEpoch,
      );
      if (!mounted) return;
      setState(() {
        _pendingAccount = null;
        _status = SgSignupViewStatus.ready;
      });
      await Navigator.of(context).pushNamed(
        '/signup/age',
        arguments: SgAgeArgs(account: account),
      );
    } on Object {
      if (!mounted) return;
      setState(() {
        _status = SgSignupViewStatus.error;
        _errorMessage = l10n.signupErrorRegister;
      });
    }
  }

  Future<void> _submit() async {
    final l10n = SgLocalizations.of(context);
    final pending = _pendingAccount;
    if (pending != null) {
      setState(() {
        _status = SgSignupViewStatus.loading;
        _errorMessage = null;
      });
      await _savePending(pending, l10n);
      return;
    }
    final args = _args;
    final localError = _validate(_username.text, l10n);
    if (localError != null) {
      setState(() => _fieldError = localError);
      return;
    }
    if (args == null) return;
    final api = ref.read(sgSignupApiProvider);
    final username = _username.text.trim();
    setState(() {
      _status = SgSignupViewStatus.loading;
      _errorMessage = null;
      _fieldError = null;
    });
    try {
      final account = await api.registerAccount(
        username: username,
        displayName: username,
        registrationToken: args.registrationToken,
        deviceName: 'Sargoshi Android',
      );
      if (!mounted) return;
      _pendingAccount = account;
      await _savePending(account, l10n);
    } on SgSignupException catch (error) {
      if (!mounted) return;
      if (error.kind == SgSignupErrorKind.usernameTaken) {
        setState(() {
          _status = SgSignupViewStatus.ready;
          _fieldError = l10n.signupUsernameTaken;
        });
        return;
      }
      setState(() {
        _status = sgSignupStatusFor(error);
        _errorMessage = switch (error.kind) {
          SgSignupErrorKind.identifierInUse => l10n.signupIdentifierInUse,
          SgSignupErrorKind.invalidUsername => l10n.signupUsernameInvalid,
          _ => sgSignupMessageFor(
            error,
            l10n,
            fallback: l10n.signupErrorRegister,
          ),
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    final theme = Theme.of(context);
    if (_status != SgSignupViewStatus.ready) {
      return SgSignupScaffold(
        scaffoldKey: const Key('sg-username-scaffold'),
        title: l10n.signupUsernameTitle,
        child: SgSignupStatePanel(
          status: _status,
          message: _errorMessage ?? '',
          onRetry: () => unawaited(
            _args == null ? Navigator.maybePop(context) : _submit(),
          ),
        ),
      );
    }
    final empty = _username.text.trim().isEmpty;
    return SgSignupScaffold(
      scaffoldKey: const Key('sg-username-scaffold'),
      title: l10n.signupUsernameTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SgBidiText(
            l10n.signupUsernameBody,
            style: theme.textTheme.bodyMedium?.copyWith(color: sg.text),
          ),
          SizedBox(height: SgTokens.space[4]),
          SgTextField(
            key: const Key('sg-signup-username'),
            controller: _username,
            hintText: l10n.signupUsernameHint,
            helperText: l10n.signupUsernameLabel,
            errorText: _fieldError,
            prefixIcon: 'identification-card',
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.done,
            maxLength: 32,
            semanticLabel: l10n.signupUsernameLabel,
            onChanged: (_) => setState(() => _fieldError = null),
            onSubmitted: (_) => unawaited(_submit()),
          ),
          SizedBox(height: SgTokens.space[3]),
          if (empty)
            SgSignupEmptyHint(
              title: l10n.signupUsernameEmptyTitle,
              message: l10n.signupUsernameBody,
            ),
          if (empty) SizedBox(height: SgTokens.space[3]),
          SgPrimaryButton(
            key: const Key('sg-signup-register'),
            label: l10n.signupRegisterButton,
            icon: 'seal-check',
            onPressed: () => unawaited(_submit()),
          ),
        ],
      ),
    );
  }
}
