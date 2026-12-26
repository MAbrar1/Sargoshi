// @summary Recovery-key sign-in screen at /signin/recovery: identifier, phrase entry with word autocomplete and per-word checksum feedback, QR scan, real gateway sign-in and P06-S06 device linking with match code and approval polling.
// SG:ACC-13 — sign in with the recovery key instead of a one-time code, including QR scan and typing with autocomplete and checksum feedback.
// SG:STC-05 — the STC-05 Allow or Disallow setting blocks or allows recovery-key sign-in.
// SG:ACC-12 — accepted registration token starts a device link request approved on a trusted device.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_account_security.dart';
import '../../../data/sg_device_linking.dart';
import '../../../data/sg_signup_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_inputs.dart';
import '../../profile/presentation/sg_profile_widgets.dart';
import '../../signup/application/sg_signup_providers.dart';
import '../application/sg_account_security_providers.dart';
import 'device_link_panel.dart';

class SgRecoverySignInScreen extends ConsumerStatefulWidget {
  const SgRecoverySignInScreen({super.key});

  @override
  ConsumerState<SgRecoverySignInScreen> createState() =>
      _SgRecoverySignInScreenState();
}

class _SgRecoverySignInScreenState
    extends ConsumerState<SgRecoverySignInScreen> {
  final TextEditingController _identifier = TextEditingController();
  final TextEditingController _phrase = TextEditingController();
  SgProfileViewStatus _status = SgProfileViewStatus.loading;
  SgRecoveryState _recovery = const SgRecoveryState();
  SgRecoveryPhraseCheck? _check;
  List<String> _suggestions = const <String>[];
  String? _feedback;
  String? _identifierError;
  bool _busy = false;
  bool _blocked = false;
  bool _offline = false;
  bool _permission = false;
  bool _failed = false;
  SgLinkSession? _linkSession;
  SgLinkStatus? _linkStatus;
  bool _linkBusy = false;
  bool _linkFailed = false;
  Timer? _linkTimer;
  int _checkSerial = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_load()));
  }

  @override
  void dispose() {
    _linkTimer?.cancel();
    _identifier.dispose();
    _phrase.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _status = SgProfileViewStatus.loading;
      _feedback = null;
    });
    try {
      final recovery = await ref
          .read(sgAccountSecurityStoreProvider)
          .loadRecovery();
      if (!mounted) return;
      setState(() {
        _recovery = recovery;
        _status = SgProfileViewStatus.ready;
      });
    } on Object {
      if (!mounted) return;
      setState(() => _status = SgProfileViewStatus.error);
    }
  }

  List<String> _enteredWords() => _phrase.text
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();

  Future<void> _onPhraseChanged() async {
    final serial = ++_checkSerial;
    final words = _enteredWords();
    final service = ref.read(sgRecoveryKeyServiceProvider);
    final endsWithSpace = _phrase.text.endsWith(' ');
    final active = words.isEmpty || endsWithSpace
        ? ''
        : words.last.trim().toLowerCase();
    final suggestions = active.isEmpty || words.length > sgRecoveryWordCount
        ? const <String>[]
        : await service.suggestions(active);
    final check = await service.check(words);
    if (!mounted || serial != _checkSerial) return;
    setState(() {
      _suggestions = suggestions
          .where(
            (word) => word != active || words.length == sgRecoveryWordCount,
          )
          .toList(growable: false);
      _check = check;
      _feedback = _feedbackFor(check);
    });
  }

  String? _feedbackFor(SgRecoveryPhraseCheck check) {
    final l10n = SgLocalizations.of(context);
    final unknown = check.firstUnknownIndex;
    if (check.checksumState == SgRecoveryChecksumState.invalid) {
      return l10n.recoverySigninChecksumWrong;
    }
    if (unknown != null) {
      return l10n.recoverySigninWordUnknown('${unknown + 1}');
    }
    if (check.checksumState == SgRecoveryChecksumState.valid) {
      return l10n.recoverySigninChecksumOk;
    }
    return null;
  }

  void _chooseSuggestion(String word) {
    final words = _enteredWords();
    final endsWithSpace = _phrase.text.endsWith(' ');
    if (endsWithSpace || words.isEmpty) {
      words.add(word);
    } else {
      words[words.length - 1] = word;
    }
    _phrase.text = '${words.join(' ')} ';
    _phrase.selection = TextSelection.collapsed(offset: _phrase.text.length);
    unawaited(_onPhraseChanged());
  }

  Future<void> _scanQr() async {
    final l10n = SgLocalizations.of(context);
    setState(() {
      _offline = false;
      _permission = false;
      _failed = false;
      _feedback = null;
    });
    try {
      final raw = await ref.read(sgPasskeyPlatformProvider).scanRecoveryQr();
      if (!mounted) return;
      if (raw == null) return;
      final words = ref.read(sgRecoveryKeyServiceProvider).parseKitQr(raw);
      if (words == null) {
        setState(() => _feedback = l10n.recoverySigninQrInvalid);
        return;
      }
      _phrase.text = words.join(' ');
      await _onPhraseChanged();
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        if (error.code.contains('permission')) {
          _permission = true;
        } else {
          _failed = true;
        }
      });
    } on Object {
      if (!mounted) return;
      setState(() => _failed = true);
    }
  }

  Future<void> _submit() async {
    if (_busy || _linkSession != null) return;
    final l10n = SgLocalizations.of(context);
    if (!_recovery.signInAllowed) {
      setState(() => _blocked = true);
      return;
    }
    final identifier = _identifier.text.trim();
    if (identifier.isEmpty) {
      setState(() => _identifierError = l10n.recoverySigninIdentifierError);
      return;
    }
    final service = ref.read(sgRecoveryKeyServiceProvider);
    final words = _enteredWords();
    final check = await service.check(words);
    if (!mounted) return;
    if (!check.isValid) {
      setState(() {
        _check = check;
        _feedback = _feedbackFor(check) ?? l10n.recoverySigninInvalidPhrase;
        _identifierError = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _blocked = false;
      _offline = false;
      _permission = false;
      _failed = false;
      _linkFailed = false;
      _feedback = null;
      _identifierError = null;
    });
    try {
      final verifier = await service.verifierForPhrase(words.join(' '));
      final token = await ref
          .read(sgRecoverySignInApiProvider)
          .signIn(identifier: identifier, verifier: verifier);
      if (!mounted) return;
      await _startLink(token);
    } on SgRecoveryAuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        switch (error.kind) {
          case SgRecoveryAuthErrorKind.offline:
            _offline = true;
          case SgRecoveryAuthErrorKind.rateLimited:
            _feedback = error.retryAfterSeconds == null
                ? l10n.reglockError
                : l10n.reglockRateLimited('${error.retryAfterSeconds}');
          case SgRecoveryAuthErrorKind.invalidKey:
            _feedback = l10n.recoverySigninInvalidPhrase;
          case SgRecoveryAuthErrorKind.invalidIdentifier:
            _identifierError = l10n.recoverySigninIdentifierError;
          case SgRecoveryAuthErrorKind.permissionDenied:
            _permission = true;
          case SgRecoveryAuthErrorKind.server ||
              SgRecoveryAuthErrorKind.invalidResponse:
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

  Future<void> _startLink(String token) async {
    setState(() => _linkBusy = true);
    try {
      final session = await ref
          .read(sgDeviceLinkServiceProvider)
          .start(registrationToken: token, deviceName: 'Sargoshi Android');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _linkBusy = false;
        _linkFailed = false;
        _linkSession = session;
        _linkStatus = SgLinkStatus.pending;
      });
      _linkTimer?.cancel();
      _linkTimer = Timer.periodic(
        const Duration(seconds: 2),
        (_) => unawaited(_pollLink()),
      );
      await _pollLink();
    } on SgDeviceLinkException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _linkBusy = false;
        _linkFailed = true;
        _offline = error.kind == SgDeviceLinkErrorKind.offline;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _linkBusy = false;
        _linkFailed = true;
      });
    }
  }

  Future<void> _pollLink() async {
    final session = _linkSession;
    if (session == null || _linkBusy) return;
    if (_linkStatus != null && _linkStatus != SgLinkStatus.pending) return;
    setState(() => _linkBusy = true);
    try {
      final outcome = await ref
          .read(sgDeviceLinkServiceProvider)
          .poll(session);
      if (!mounted) return;
      if (outcome.status == SgLinkStatus.approved) {
        _linkTimer?.cancel();
        final store = ref.read(sgSignupStoreProvider);
        if (store != null &&
            outcome.username != null &&
            outcome.displayName != null &&
            outcome.accountId != null &&
            outcome.deviceId != null &&
            outcome.accessToken != null &&
            outcome.refreshToken != null) {
          await store.saveAccount(
            SgSignupAccount(
              username: outcome.username!,
              displayName: outcome.displayName!,
              accountId: outcome.accountId!,
              deviceId: outcome.deviceId!,
              identitySecret: session.identitySecret,
              prekeySecrets: session.prekeySecrets,
              accessToken: outcome.accessToken!,
              refreshToken: outcome.refreshToken!,
            ),
            nowMs: DateTime.now().millisecondsSinceEpoch,
          );
        }
        if (!mounted) return;
        setState(() {
          _linkBusy = false;
          _linkFailed = false;
          _linkStatus = SgLinkStatus.approved;
        });
        return;
      }
      if (outcome.status == SgLinkStatus.denied) {
        _linkTimer?.cancel();
        setState(() {
          _linkBusy = false;
          _linkFailed = false;
          _linkStatus = SgLinkStatus.denied;
        });
        return;
      }
      setState(() {
        _linkBusy = false;
        _linkFailed = false;
        _linkStatus = SgLinkStatus.pending;
      });
    } on Object {
      if (!mounted) return;
      _linkTimer?.cancel();
      setState(() {
        _linkBusy = false;
        _linkFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return SgProfileScaffold(
      scaffoldKey: const Key('sg-rsignin-scaffold'),
      title: l10n.recoverySigninTitle,
      child: _status == SgProfileViewStatus.ready
          ? _buildReady(context, l10n)
          : SgProfileStatePanel(
              prefix: 'sg-rsignin-state',
              status: _status,
              l10n: l10n,
              onRetry: _load,
            ),
    );
  }

  Widget _buildReady(BuildContext context, SgLocalizations l10n) {
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final session = _linkSession;
    if (session != null) {
      if (_linkStatus == SgLinkStatus.approved) {
        return SgAlertCard(
          key: const Key('sg-rsignin-success'),
          level: SgAlertLevel.info,
          title: l10n.linkApprovedTitle,
          message: l10n.linkApprovedBody,
          tall: true,
        );
      }
      if (_linkStatus == SgLinkStatus.denied) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SgAlertCard(
              key: const Key('sg-rsignin-denied'),
              level: SgAlertLevel.warning,
              title: l10n.linkDeniedTitle,
              message: l10n.linkDeniedBody,
              tall: true,
            ),
            SizedBox(height: SgTokens.space[3]),
            SgTonalButton(
              key: const Key('sg-rsignin-code-fallback'),
              label: l10n.recoverySigninUseCode,
              icon: 'chat-circle-dots',
              onPressed: () => Navigator.of(context).pushNamed('/signup'),
            ),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SgDeviceLinkPanel(
            matchCode: session.matchCode,
            approvalId: session.approvalId,
            expiresAtMs: session.expiresAtMs,
            busy: _linkBusy,
            onCheck: () => unawaited(_pollLink()),
            onCodeFallback: () => Navigator.of(context).pushNamed('/signup'),
          ),
          if (_linkFailed) ...<Widget>[
            SizedBox(height: SgTokens.space[3]),
            SgAlertCard(
              key: const Key('sg-rsignin-link-error'),
              level: SgAlertLevel.warning,
              title: l10n.reglockErrorTitle,
              message: l10n.linkUnavailable,
              actionLabel: l10n.reglockRetry,
              onAction: _linkBusy ? null : () => unawaited(_pollLink()),
            ),
          ],
        ],
      );
    }
    final check = _check;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SgAlertCard(
          key: const Key('sg-rsignin-fallback'),
          level: SgAlertLevel.info,
          title: l10n.recoverySigninFallbackTitle,
          message: l10n.recoverySigninFallbackBody,
          tall: true,
        ),
        SizedBox(height: SgTokens.space[3]),
        SgTextField(
          key: const Key('sg-rsignin-identifier'),
          controller: _identifier,
          hintText: l10n.recoverySigninIdentifierLabel,
          helperText: l10n.recoverySigninIdentifierHint,
          errorText: _identifierError,
          keyboardType: TextInputType.emailAddress,
          semanticLabel: l10n.recoverySigninIdentifierLabel,
          enabled: !_busy,
          onChanged: (_) => setState(() => _identifierError = null),
        ),
        SizedBox(height: SgTokens.space[3]),
        SgTextField(
          key: const Key('sg-rsignin-phrase'),
          controller: _phrase,
          hintText: l10n.recoverySigninPhraseLabel,
          helperText: l10n.recoverySigninPhraseHint,
          errorText: _feedback,
          maxLines: 3,
          semanticLabel: l10n.recoverySigninPhraseLabel,
          enabled: !_busy,
          onChanged: (_) => unawaited(_onPhraseChanged()),
        ),
        if (_suggestions.isNotEmpty) ...<Widget>[
          SizedBox(height: SgTokens.space[2]),
          SgBidiText(
            l10n.recoverySigninSuggestions,
            style: textTheme.bodySmall?.copyWith(color: sg.text2),
          ),
          SizedBox(height: SgTokens.space[1]),
          Wrap(
            key: const Key('sg-rsignin-suggestions'),
            spacing: SgTokens.space[2],
            runSpacing: SgTokens.space[2],
            children: <Widget>[
              for (var i = 0; i < _suggestions.length; i++)
                SgChip(
                  key: Key('sg-rsignin-suggestion-$i'),
                  label: _suggestions[i],
                  variant: SgChipVariant.suggestion,
                  onPressed: () => _chooseSuggestion(_suggestions[i]),
                ),
            ],
          ),
        ],
        if (check != null &&
            check.wordStates.any(
              (s) => s == SgRecoveryWordState.unknown,
            )) ...<Widget>[
          SizedBox(height: SgTokens.space[1]),
          SgBidiText(
            l10n.recoverySigninUnknownWords,
            key: const Key('sg-rsignin-unknown-words'),
            style: textTheme.bodySmall?.copyWith(color: sg.danger),
          ),
        ],
        if (check != null &&
            check.checksumState == SgRecoveryChecksumState.valid) ...<Widget>[
          SizedBox(height: SgTokens.space[1]),
          SgBidiText(
            l10n.recoverySigninChecksumOk,
            key: const Key('sg-rsignin-checksum-ok'),
            style: textTheme.bodySmall?.copyWith(color: sg.text2),
          ),
        ],
        SizedBox(height: SgTokens.space[3]),
        SgTonalButton(
          key: const Key('sg-rsignin-scan'),
          label: l10n.recoverySigninScan,
          icon: 'qr-code',
          onPressed: _busy ? null : () => unawaited(_scanQr()),
        ),
        if (_blocked) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-rsignin-blocked'),
            level: SgAlertLevel.warning,
            title: l10n.recoverySigninBlockedTitle,
            message: l10n.recoverySigninBlockedBody,
          ),
        ],
        if (_offline) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-rsignin-offline'),
            level: SgAlertLevel.warning,
            title: l10n.reglockOfflineTitle,
            message: l10n.reglockOffline,
            actionLabel: l10n.reglockRetry,
            onAction: _busy ? null : () => unawaited(_submit()),
          ),
        ],
        if (_permission) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-rsignin-permission'),
            level: SgAlertLevel.warning,
            title: l10n.reglockPermissionTitle,
            message: l10n.recoverySigninPermissionDenied,
          ),
        ],
        if (_failed) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-rsignin-error'),
            level: SgAlertLevel.critical,
            title: l10n.reglockErrorTitle,
            message: l10n.recoveryError,
            actionLabel: l10n.reglockRetry,
            onAction: _busy ? null : () => unawaited(_submit()),
          ),
        ],
        if (_linkFailed) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-rsignin-link-error'),
            level: SgAlertLevel.critical,
            title: l10n.reglockErrorTitle,
            message: l10n.linkFailed,
            actionLabel: l10n.reglockRetry,
            onAction: _busy ? null : () => unawaited(_submit()),
          ),
        ],
        SizedBox(height: SgTokens.space[4]),
        SgPrimaryButton(
          key: const Key('sg-rsignin-submit'),
          label: l10n.recoverySigninSubmit,
          icon: 'arrow-bend-up-right',
          loading: _busy,
          onPressed: _busy ? null : () => unawaited(_submit()),
        ),
        SizedBox(height: SgTokens.space[2]),
        SgTonalButton(
          key: const Key('sg-rsignin-code-fallback'),
          label: l10n.recoverySigninUseCode,
          icon: 'chat-circle-dots',
          onPressed: () => Navigator.of(context).pushNamed('/signup'),
        ),
      ],
    );
  }
}
