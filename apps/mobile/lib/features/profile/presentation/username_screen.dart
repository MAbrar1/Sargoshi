// @summary Username change screen SCR-020 at /you/username: local rules, debounced instant availability check, look-alike warnings, 30-day cooldown banner, reserved old username notice and real gateway change with encrypted local save.
// SG:SCR-020 — username change screen.
// SG:ACC-10 — availability check, look-alike warning, 30-day cooldown and reserved old username.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_identity_api.dart';
import '../../../data/sg_identity_store.dart';
import '../../../data/sg_profile_models.dart';
import '../../../data/sg_signup_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_inputs.dart';
import '../application/sg_profile_providers.dart';
import 'sg_profile_widgets.dart';

class SgUsernameChangeScreen extends ConsumerStatefulWidget {
  const SgUsernameChangeScreen({super.key, this.nowMs});

  final int Function()? nowMs;

  @override
  ConsumerState<SgUsernameChangeScreen> createState() =>
      _SgUsernameChangeScreenState();
}

class _SgUsernameChangeScreenState
    extends ConsumerState<SgUsernameChangeScreen> {
  final TextEditingController _candidate = TextEditingController();
  Timer? _debounce;
  SgProfileViewStatus _status = SgProfileViewStatus.loading;
  SgLocalIdentity? _account;
  SgUsernameCheck? _result;
  String? _checkedName;
  List<SgUsernameLookalike> _lookalikes = const <SgUsernameLookalike>[];
  String? _fieldError;
  String? _notice;
  String? _cooldownError;
  int? _cooldownUntilMs;
  int? _reservedUntilMs;
  String? _reservedUsername;
  bool _checking = false;
  bool _changing = false;
  bool _checkOffline = false;
  bool _checkPermission = false;
  bool _actionOffline = false;
  bool _actionPermission = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _candidate.dispose();
    super.dispose();
  }

  int _now() => widget.nowMs?.call() ?? DateTime.now().millisecondsSinceEpoch;

  int? get _activeCooldownUntil {
    final now = _now();
    final fromAccount = _account?.usernameChangedAtMs;
    final accountUntil = fromAccount == null
        ? null
        : fromAccount + sgUsernameCooldownMs;
    final stored = _cooldownUntilMs;
    int? until;
    if (accountUntil != null && accountUntil > now) until = accountUntil;
    if (stored != null && stored > now && (until == null || stored > until)) {
      until = stored;
    }
    return until;
  }

  Future<void> _load() async {
    if (_loading || !mounted) return;
    _loading = true;
    setState(() {
      _status = SgProfileViewStatus.loading;
    });
    try {
      final account = await ref.read(sgLocalAccountProvider.future);
      if (!mounted) return;
      if (account == null) {
        setState(() {
          _status = SgProfileViewStatus.empty;
        });
        return;
      }
      setState(() {
        _account = account;
        _reservedUsername = account.reservedUsername;
        _reservedUntilMs = account.reservedUntilMs;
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

  void _onChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    final account = _account;
    setState(() {
      _fieldError = null;
      _actionOffline = false;
      _actionPermission = false;
      _checkOffline = false;
      _checkPermission = false;
      _result = null;
      _checkedName = null;
      _lookalikes = account == null
          ? const <SgUsernameLookalike>[]
          : sgUsernameLookalikes(
              candidate: trimmed,
              currentUsername: account.username,
              reservedUsername: _reservedUsername,
              displayName: account.displayName,
            );
    });
    if (trimmed.isEmpty ||
        sgValidateUsername(trimmed) != null ||
        account == null) {
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted && _candidate.text.trim() == trimmed) {
        unawaited(_check(silent: true));
      }
    });
  }

  Future<void> _check({bool silent = false}) async {
    final account = _account;
    if (account == null || _checking) return;
    final l10n = SgLocalizations.of(context);
    final raw = _candidate.text.trim();
    if (sgValidateUsername(raw) != null) {
      if (!silent) {
        setState(() {
          _fieldError = l10n.usernameInvalid;
          _result = null;
        });
      }
      return;
    }
    _debounce?.cancel();
    final lookalikes = sgUsernameLookalikes(
      candidate: raw,
      currentUsername: account.username,
      reservedUsername: _reservedUsername,
      displayName: account.displayName,
    );
    if (raw == account.username) {
      setState(() {
        _fieldError = null;
        _lookalikes = lookalikes;
        _checkedName = raw;
        _result = SgUsernameCheck(
          username: raw,
          available: false,
          reason: 'same',
        );
        _checkOffline = false;
        _checkPermission = false;
      });
      return;
    }
    setState(() {
      _checking = true;
      _fieldError = null;
      _checkOffline = false;
      _checkPermission = false;
      _lookalikes = lookalikes;
    });
    try {
      final result = await ref
          .read(sgIdentityApiProvider)
          .checkUsername(accessToken: account.accessToken, username: raw);
      if (!mounted) return;
      setState(() {
        _result = result;
        _checkedName = raw;
        _checking = false;
      });
    } on SgIdentityException catch (error) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _result = null;
        _checkedName = null;
        if (error.kind == SgIdentityErrorKind.offline) {
          _checkOffline = true;
        } else if (error.kind == SgIdentityErrorKind.permissionDenied ||
            error.kind == SgIdentityErrorKind.notConfigured) {
          _checkPermission = true;
        } else {
          _fieldError = l10n.usernameError;
        }
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _fieldError = l10n.usernameError;
      });
    }
  }

  bool get _canChange {
    final result = _result;
    final account = _account;
    if (result == null || account == null) return false;
    if (!result.available || _changing) return false;
    if (_checkedName != _candidate.text.trim()) return false;
    if (_activeCooldownUntil != null) return false;
    return true;
  }

  Future<void> _change() async {
    final account = _account;
    if (account == null || !_canChange) return;
    final l10n = SgLocalizations.of(context);
    final username = _candidate.text.trim();
    setState(() {
      _changing = true;
      _notice = null;
      _cooldownError = null;
      _actionOffline = false;
      _actionPermission = false;
      _fieldError = null;
    });
    try {
      final result = await ref
          .read(sgIdentityApiProvider)
          .changeUsername(accessToken: account.accessToken, username: username);
      final store = ref.read(sgIdentityStoreProvider);
      if (store != null) {
        try {
          await store.applyUsernameChange(
            username: result.username,
            changedAtMs: result.changedAtMs,
            reservedUsername: result.reservedUsername,
            reservedUntilMs: result.reservedUntilMs,
          );
        } on Object {
          // The gateway change stands; the next reload repairs the local row.
        }
      }
      if (!mounted) return;
      ref.invalidate(sgLocalAccountProvider);
      ref.invalidate(sgProfileProvider);
      setState(() {
        _account = SgLocalIdentity(
          username: result.username,
          displayName: account.displayName,
          accountId: account.accountId,
          deviceId: account.deviceId,
          accessToken: account.accessToken,
          refreshToken: account.refreshToken,
          usernameChangedAtMs: result.changedAtMs,
          reservedUsername: result.reservedUsername,
          reservedUntilMs: result.reservedUntilMs,
        );
        _reservedUsername = result.reservedUsername;
        _reservedUntilMs = result.reservedUntilMs;
        _cooldownUntilMs = result.nextChangeAtMs;
        _notice = l10n.usernameChanged;
        _candidate.clear();
        _result = null;
        _checkedName = null;
        _lookalikes = const <SgUsernameLookalike>[];
        _changing = false;
      });
    } on SgIdentityException catch (error) {
      if (!mounted) return;
      setState(() {
        _changing = false;
        switch (error.kind) {
          case SgIdentityErrorKind.usernameCooldown:
            final seconds = error.retryAfterSeconds ?? 30 * 24 * 60 * 60;
            final until = _now() + seconds * 1000;
            _cooldownUntilMs = until;
            final days = (seconds / 86400).ceil();
            _cooldownError = l10n.usernameCooldownError('$days');
          case SgIdentityErrorKind.usernameTaken:
            _result = SgUsernameCheck(
              username: username,
              available: false,
              reason: 'taken',
            );
          case SgIdentityErrorKind.usernameReserved:
            _result = SgUsernameCheck(
              username: username,
              available: false,
              reason: 'reserved',
            );
          case SgIdentityErrorKind.usernameSame:
            _result = SgUsernameCheck(
              username: username,
              available: false,
              reason: 'same',
            );
          case SgIdentityErrorKind.invalidUsername:
            _fieldError = l10n.usernameInvalid;
          case SgIdentityErrorKind.offline:
            _actionOffline = true;
          case SgIdentityErrorKind.permissionDenied ||
                SgIdentityErrorKind.notConfigured:
            _actionPermission = true;
          case SgIdentityErrorKind.rateLimited:
            final retry = error.retryAfterSeconds;
            _notice = retry == null
                ? l10n.usernameError
                : l10n.usernameCooldown(retry.toString());
          case SgIdentityErrorKind.server ||
                SgIdentityErrorKind.invalidResponse:
            _notice = l10n.usernameError;
        }
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _changing = false;
        _notice = l10n.usernameError;
      });
    }
  }

  String? _resultText(SgLocalizations l10n, SgUsernameCheck result) {
    if (result.available) {
      return result.reclaimable
          ? l10n.usernameReclaimable
          : l10n.usernameAvailable;
    }
    return switch (result.reason) {
      'taken' => l10n.usernameTaken,
      'reserved' => l10n.usernameReserved,
      'burner' => l10n.usernameBurner,
      'same' => l10n.usernameSame,
      _ => l10n.usernameError,
    };
  }

  String _lookalikeMessage(SgLocalizations l10n) {
    final lines = <String>[];
    for (final warning in _lookalikes) {
      lines.add(
        switch (warning.kind) {
          'current' => l10n.usernameLookalikeCurrent(warning.value),
          'reserved' => l10n.usernameLookalikeReserved(warning.value),
          _ => l10n.usernameLookalikeDisplay(warning.value),
        },
      );
    }
    return lines.join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return SgProfileScaffold(
      scaffoldKey: const Key('sg-username-scaffold'),
      title: l10n.usernameTitle,
      child: _status == SgProfileViewStatus.ready
          ? _buildReady(context, l10n)
          : SgProfileStatePanel(
              prefix: 'sg-username',
              status: _status,
              l10n: l10n,
              onRetry: _load,
              emptyTitle: l10n.usernameEmptyTitle,
              emptyBody: l10n.usernameEmptyBody,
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
    final account = _account!;
    final cooldownUntil = _activeCooldownUntil;
    final result = _result;
    final resultText = result == null ? null : _resultText(l10n, result);
    final int? reservedUntil = _reservedUntilMs ?? _cooldownUntilMs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SgSectionCard(
          key: const Key('sg-username-card'),
          title: l10n.usernameCurrent,
          child: SgBidiText(
            '@${account.username}',
            key: const Key('sg-username-current'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: sg.text,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (cooldownUntil != null) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgBanner(
            key: const Key('sg-username-cooldown'),
            variant: SgBannerVariant.warning,
            icon: 'hourglass',
            message: l10n.usernameCooldown(
              sgFormatTimestamp(context, cooldownUntil),
            ),
          ),
        ],
        if (_cooldownError != null) ...<Widget>[
          SizedBox(height: SgTokens.space[2]),
          SgBidiText(
            _cooldownError!,
            key: const Key('sg-username-cooldown-error'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: sg.warning,
            ),
          ),
        ],
        if (_notice != null) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          Container(
            key: const Key('sg-username-notice'),
            padding: EdgeInsets.all(SgTokens.space[3]),
            decoration: BoxDecoration(
              color: sg.s1,
              borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
              border: Border.all(color: sg.line),
            ),
            child: Semantics(
              liveRegion: true,
              child: SgBidiText(
                _notice!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: sg.text,
                ),
              ),
            ),
          ),
        ],
        if (_reservedUsername != null &&
            _reservedUsername!.isNotEmpty &&
            (_reservedUntilMs == null || _reservedUntilMs! > _now())) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-username-old-reserved'),
            level: SgAlertLevel.info,
            title: l10n.usernameChanged,
            message: l10n.usernameOldReserved(
              _reservedUsername!,
              sgFormatTimestamp(context, reservedUntil ?? _now()),
            ),
            tall: true,
          ),
        ],
        SizedBox(height: SgTokens.space[4]),
        SgTextField(
          key: const Key('sg-username-input'),
          controller: _candidate,
          enabled: cooldownUntil == null && !_changing,
          hintText: l10n.usernameNew,
          helperText: l10n.usernameHint,
          semanticLabel: l10n.usernameNew,
          errorText: _fieldError,
          maxLength: 32,
          onChanged: _onChanged,
          onSubmitted: (_) => _check(),
        ),
        SizedBox(height: SgTokens.space[2]),
        SgTonalButton(
          key: const Key('sg-username-check'),
          label: l10n.usernameCheck,
          icon: 'magnifying-glass',
          loading: _checking,
          onPressed: _checking || _changing ? null : () => _check(),
        ),
        if (resultText != null) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          Semantics(
            liveRegion: true,
            child: Container(
              key: const Key('sg-username-result'),
              padding: EdgeInsets.all(SgTokens.space[3]),
              decoration: BoxDecoration(
                color: sg.s1,
                borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
                border: Border.all(
                  color: result!.available ? sg.success : sg.line,
                ),
              ),
              child: SgBidiText(
                resultText,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: result.available ? sg.success : sg.text,
                ),
              ),
            ),
          ),
        ],
        if (_checkOffline) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-username-offline'),
            level: SgAlertLevel.warning,
            title: l10n.signupOfflineTitle,
            message: l10n.signupOffline,
            actionLabel: l10n.signupRetry,
            onAction: _check,
          ),
        ],
        if (_checkPermission) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-username-permission'),
            level: SgAlertLevel.warning,
            title: l10n.signupPermissionTitle,
            message: l10n.signupPermissionDenied,
            actionLabel: l10n.signupRetry,
            onAction: _check,
          ),
        ],
        if (_lookalikes.isNotEmpty) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-username-lookalike'),
            level: SgAlertLevel.warning,
            title: l10n.usernameLookalikeTitle,
            message: _lookalikeMessage(l10n),
            tall: true,
          ),
        ],
        if (_actionOffline) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-username-action-offline'),
            level: SgAlertLevel.warning,
            title: l10n.signupOfflineTitle,
            message: l10n.signupOffline,
            actionLabel: l10n.signupRetry,
            onAction: _canChange ? _change : null,
          ),
        ],
        if (_actionPermission) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-username-action-permission'),
            level: SgAlertLevel.warning,
            title: l10n.signupPermissionTitle,
            message: l10n.signupPermissionDenied,
            actionLabel: l10n.signupRetry,
            onAction: _canChange ? _change : null,
          ),
        ],
        SizedBox(height: SgTokens.space[4]),
        SgPrimaryButton(
          key: const Key('sg-username-change'),
          label: l10n.usernameChange,
          icon: 'seal-check',
          loading: _changing,
          onPressed: _canChange ? _change : null,
        ),
      ],
    );
  }
}
