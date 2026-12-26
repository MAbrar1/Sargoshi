// @summary Passkeys and security keys screen SCR-018 at /security/passkeys: server-verified list, name, add, test, sign in and remove passkeys and FIDO2 keys with always-visible recovery and code fallback.
// SG:SCR-018 — passkeys and security keys screen at /security/passkeys.
// SG:ACC-07 — passkey creation with a clear what-is-this sheet and server-verified assertion sign-in.
// SG:ACC-20 — several hardware security keys named, tested and listed with last use; recovery path always explained.
// SG:STC-04 — Passkey Add and remove (default None, scope G).
// SG:STC-14 — Several passkeys and security keys Add and remove (default None, scope G).
// SG:ACC-12 — passkey sign-in registration token starts a device link request.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_account_security.dart';
import '../../../data/sg_device_linking.dart';
import '../../../data/sg_identity_store.dart';
import '../../../data/sg_signup_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_inputs.dart';
import '../../profile/application/sg_profile_providers.dart';
import '../../profile/presentation/sg_profile_widgets.dart';
import '../../signup/application/sg_signup_providers.dart';
import '../application/sg_account_security_providers.dart';
import 'device_link_panel.dart';

class SgPasskeyScreen extends ConsumerStatefulWidget {
  const SgPasskeyScreen({super.key, this.nowMs});

  final int Function()? nowMs;

  @override
  ConsumerState<SgPasskeyScreen> createState() => _SgPasskeyScreenState();
}

class _SgPasskeyScreenState extends ConsumerState<SgPasskeyScreen> {
  final TextEditingController _name = TextEditingController();
  SgProfileViewStatus _status = SgProfileViewStatus.loading;
  SgLocalIdentity? _account;
  List<SgPasskeyRecord> _records = const <SgPasskeyRecord>[];
  bool _available = true;
  SgPasskeyKind _kind = SgPasskeyKind.passkey;
  bool _busy = false;
  bool _formError = false;
  bool _permission = false;
  bool _unavailable = false;
  bool _failed = false;
  String? _notice;
  SgLinkSession? _linkSession;
  SgLinkStatus? _linkStatus;
  bool _linkBusy = false;
  bool _linkFailed = false;
  Timer? _linkTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_load()));
  }

  @override
  void dispose() {
    _linkTimer?.cancel();
    _name.dispose();
    super.dispose();
  }

  int _now() => widget.nowMs?.call() ?? DateTime.now().millisecondsSinceEpoch;

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _status = SgProfileViewStatus.loading;
      _notice = null;
      _permission = false;
      _unavailable = false;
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
      final api = ref.read(sgPasskeyApiProvider);
      final records = await api.list(accessToken: account.accessToken);
      final available = await ref.read(sgPasskeyPlatformProvider).isAvailable();
      if (!mounted) return;
      setState(() {
        _account = account;
        _records = records;
        _available = available;
        _status = SgProfileViewStatus.ready;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _status = sgProfileStatusForError(error));
    }
  }

  Future<void> _refreshRecords() async {
    final account = _account;
    if (account == null) return;
    try {
      final records = await ref
          .read(sgPasskeyApiProvider)
          .list(accessToken: account.accessToken);
      if (!mounted) return;
      setState(() => _records = records);
    } on Object {
      // The next visit reloads the server list.
    }
  }

  Future<bool> _showWhatIsThis(SgPasskeyKind kind) async {
    final l10n = SgLocalizations.of(context);
    final confirmed = await showSgDialog(
      context,
      title: l10n.passkeysWhatIsTitle,
      message: kind == SgPasskeyKind.passkey
          ? l10n.passkeysWhatIsBody
          : l10n.securityKeysWhatIsBody,
      confirmLabel: l10n.passkeysWhatIsOk,
      cancelLabel: l10n.reglockCancel,
    );
    return confirmed;
  }

  void _handleError(Object error) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (error is PlatformException) {
        if (error.code.contains('permission')) {
          _permission = true;
        } else if (error.code.contains('unavailable') ||
            error.code.contains('not_configured')) {
          _unavailable = true;
        } else {
          _failed = true;
        }
      } else {
        _failed = true;
      }
    });
  }

  Map<String, Object?> _decodeCredential(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const SgPasskeyApiException(SgPasskeyErrorKind.invalidResponse);
    }
    return decoded.cast<String, Object?>();
  }

  Future<void> _add() async {
    if (_busy) return;
    final l10n = SgLocalizations.of(context);
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _formError = true);
      return;
    }
    final account = _account;
    if (account == null) return;
    setState(() {
      _formError = false;
      _permission = false;
      _unavailable = false;
      _failed = false;
      _notice = null;
    });
    final confirmed = await _showWhatIsThis(_kind);
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      final api = ref.read(sgPasskeyApiProvider);
      final options = await api.registrationOptions(
        accessToken: account.accessToken,
        name: name,
        kind: _kind,
      );
      final response = await ref
          .read(sgPasskeyPlatformProvider)
          .createCredential(
            requestJson: jsonEncode(options.options),
            securityKey: _kind == SgPasskeyKind.securityKey,
          );
      if (!mounted) return;
      if (response == null || response.isEmpty) {
        setState(() => _busy = false);
        return;
      }
      final record = await api.register(
        accessToken: account.accessToken,
        challengeId: options.challengeId,
        credential: _decodeCredential(response),
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _records = <SgPasskeyRecord>[..._records, record];
        _name.clear();
        _notice = l10n.passkeysAdded;
      });
    } on Object catch (error) {
      _handleError(error);
    }
  }

  Future<void> _test(SgPasskeyRecord record) async {
    if (_busy) return;
    final l10n = SgLocalizations.of(context);
    final account = _account;
    if (account == null) return;
    setState(() {
      _busy = true;
      _notice = null;
      _permission = false;
      _failed = false;
    });
    try {
      final api = ref.read(sgPasskeyApiProvider);
      final options = await api.testOptions(
        accessToken: account.accessToken,
        id: record.id,
      );
      final assertion = await ref
          .read(sgPasskeyPlatformProvider)
          .getAssertion(
            requestJson: jsonEncode(options.options),
            securityKey: record.kind == SgPasskeyKind.securityKey,
          );
      if (!mounted) return;
      if (assertion == null || assertion.isEmpty) {
        setState(() => _busy = false);
        return;
      }
      final updated = await api.testVerify(
        accessToken: account.accessToken,
        id: record.id,
        challengeId: options.challengeId,
        credential: _decodeCredential(assertion),
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _records = _records
            .map((item) => item.id == record.id ? updated : item)
            .toList(growable: false);
        _notice = l10n.passkeysTested;
      });
    } on Object catch (error) {
      _handleError(error);
    }
  }

  Future<void> _signIn() async {
    if (_busy || _linkSession != null) return;
    final account = _account;
    if (account == null) return;
    setState(() {
      _busy = true;
      _notice = null;
      _permission = false;
      _failed = false;
      _linkFailed = false;
    });
    try {
      final api = ref.read(sgPasskeyApiProvider);
      final options = await api.signInOptions(username: account.username);
      final assertion = await ref
          .read(sgPasskeyPlatformProvider)
          .getAssertion(
            requestJson: jsonEncode(options.options),
            securityKey: false,
          );
      if (!mounted) return;
      if (assertion == null || assertion.isEmpty) {
        setState(() => _busy = false);
        return;
      }
      final token = await api.signInVerify(
        challengeId: options.challengeId,
        credential: _decodeCredential(assertion),
      );
      if (!mounted) return;
      await _startLink(token);
    } on Object catch (error) {
      _handleError(error);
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
        if (store != null && await store.loadAccount() == null) {
          if (outcome.username != null &&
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
              nowMs: _now(),
            );
          }
        }
        if (!mounted) return;
        setState(() {
          _linkBusy = false;
          _linkFailed = false;
          _linkSession = null;
          _linkStatus = SgLinkStatus.approved;
          _notice = SgLocalizations.of(context).passkeysSignInAccepted;
        });
        unawaited(_refreshRecords());
        return;
      }
      if (outcome.status == SgLinkStatus.denied) {
        _linkTimer?.cancel();
        setState(() {
          _linkBusy = false;
          _linkFailed = false;
          _linkSession = null;
          _linkStatus = SgLinkStatus.denied;
          _notice = SgLocalizations.of(context).linkDeniedBody;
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

  Future<void> _remove(SgPasskeyRecord record) async {
    if (_busy) return;
    final l10n = SgLocalizations.of(context);
    final account = _account;
    if (account == null) return;
    final confirmed = await showSgDialog(
      context,
      title: l10n.passkeysRemoveTitle,
      message: l10n.passkeysRemoveBody,
      confirmLabel: l10n.passkeysRemoveConfirm,
      cancelLabel: l10n.reglockCancel,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _busy = true;
      _notice = null;
      _failed = false;
    });
    try {
      await ref
          .read(sgPasskeyApiProvider)
          .remove(accessToken: account.accessToken, id: record.id);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _records = _records
            .where((item) => item.id != record.id)
            .toList(growable: false);
        _notice = l10n.passkeysRemoved;
      });
    } on Object catch (error) {
      _handleError(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return SgProfileScaffold(
      scaffoldKey: const Key('sg-passkeys-scaffold'),
      title: l10n.passkeysTitle,
      child: _status == SgProfileViewStatus.ready
          ? _buildReady(context, l10n)
          : SgProfileStatePanel(
              prefix: 'sg-passkeys-state',
              status: _status,
              l10n: l10n,
              onRetry: _load,
              emptyTitle: l10n.passkeysEmptyTitle,
              emptyBody: l10n.passkeysEmptyBody,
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
    final session = _linkSession;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SgAlertCard(
          key: const Key('sg-passkeys-recovery-path'),
          level: SgAlertLevel.info,
          title: l10n.passkeysRecoveryPathTitle,
          message: l10n.passkeysRecoveryPathBody,
          tall: true,
        ),
        SizedBox(height: SgTokens.space[3]),
        SgTonalButton(
          key: const Key('sg-passkeys-signin'),
          label: l10n.passkeysSignInAction,
          icon: 'key',
          onPressed: _busy || session != null
              ? null
              : () => unawaited(_signIn()),
        ),
        SizedBox(height: SgTokens.space[2]),
        Wrap(
          spacing: SgTokens.space[2],
          runSpacing: SgTokens.space[2],
          children: <Widget>[
            SgTonalButton(
              key: const Key('sg-passkeys-recovery-action'),
              label: l10n.passkeysUseRecoveryKey,
              icon: 'seal-check',
              onPressed: () =>
                  Navigator.of(context).pushNamed('/signin/recovery'),
            ),
            SgTonalButton(
              key: const Key('sg-passkeys-code-action'),
              label: l10n.passkeysUseCode,
              icon: 'chat-circle-dots',
              onPressed: () => Navigator.of(context).pushNamed('/signup'),
            ),
          ],
        ),
        if (session != null && _linkStatus == SgLinkStatus.pending) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgDeviceLinkPanel(
            matchCode: session.matchCode,
            approvalId: session.approvalId,
            expiresAtMs: session.expiresAtMs,
            busy: _linkBusy,
            onCheck: () => unawaited(_pollLink()),
            onCodeFallback: () => Navigator.of(context).pushNamed('/signup'),
          ),
        ],
        if (_linkFailed) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-passkeys-link-error'),
            level: SgAlertLevel.warning,
            title: l10n.reglockErrorTitle,
            message: l10n.linkUnavailable,
            actionLabel: l10n.reglockRetry,
            onAction: _linkBusy ? null : () => unawaited(_pollLink()),
          ),
        ],
        if (!_available || _unavailable) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-passkeys-unavailable'),
            level: SgAlertLevel.warning,
            title: l10n.passkeysUnavailableTitle,
            message: l10n.passkeysUnavailableBody,
          ),
        ],
        if (_notice != null) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          Semantics(
            liveRegion: true,
            child: Container(
              key: const Key('sg-passkeys-notice'),
              padding: EdgeInsets.all(SgTokens.space[3]),
              decoration: BoxDecoration(
                color: sg.s1,
                border: Border.all(color: sg.line),
                borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
              ),
              child: SgBidiText(
                _notice!,
                style: textTheme.bodyMedium?.copyWith(color: sg.text),
              ),
            ),
          ),
        ],
        if (_permission) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-passkeys-permission'),
            level: SgAlertLevel.warning,
            title: l10n.reglockPermissionTitle,
            message: l10n.passkeysPermissionDenied,
          ),
        ],
        if (_failed) ...<Widget>[
          SizedBox(height: SgTokens.space[3]),
          SgAlertCard(
            key: const Key('sg-passkeys-error'),
            level: SgAlertLevel.critical,
            title: l10n.reglockErrorTitle,
            message: l10n.passkeysError,
          ),
        ],
        SizedBox(height: SgTokens.space[4]),
        SgSectionCard(
          key: const Key('sg-passkeys-list-card'),
          title: l10n.passkeysListTitle,
          child: _records.isEmpty
              ? Column(
                  key: const Key('sg-passkeys-empty'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    SgBidiText(
                      l10n.passkeysNone,
                      style: textTheme.bodyMedium?.copyWith(color: sg.text2),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (final record in _records) ...<Widget>[
                      Container(
                        key: Key('sg-passkey-item-${record.id}'),
                        padding: EdgeInsets.all(SgTokens.space[3]),
                        margin: EdgeInsets.only(bottom: SgTokens.space[2]),
                        decoration: BoxDecoration(
                          color: sg.s2,
                          border: Border.all(color: sg.line),
                          borderRadius: BorderRadius.circular(
                            SgTokens.radius['card']!,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            SgBidiText(
                              record.name,
                              style: textTheme.titleSmall?.copyWith(
                                color: sg.text,
                              ),
                            ),
                            SizedBox(height: SgTokens.space[1]),
                            SgBidiText(
                              record.kind == SgPasskeyKind.passkey
                                  ? l10n.passkeysKindPasskey
                                  : l10n.passkeysKindSecurityKey,
                              style: textTheme.bodySmall?.copyWith(
                                color: sg.text2,
                              ),
                            ),
                            SgBidiText(
                              record.lastUsedAtMs == null
                                  ? l10n.passkeysLastUseNever
                                  : l10n.passkeysLastUse(
                                      sgFormatTimestamp(
                                        context,
                                        record.lastUsedAtMs!,
                                      ),
                                    ),
                              key: Key('sg-passkey-last-use-${record.id}'),
                              style: textTheme.bodySmall?.copyWith(
                                color: sg.text2,
                              ),
                            ),
                            if (record.testedAtMs != null)
                              SgBidiText(
                                l10n.passkeysTestedAt(
                                  sgFormatTimestamp(
                                    context,
                                    record.testedAtMs!,
                                  ),
                                ),
                                style: textTheme.bodySmall?.copyWith(
                                  color: sg.text2,
                                ),
                              ),
                            SizedBox(height: SgTokens.space[2]),
                            Wrap(
                              spacing: SgTokens.space[2],
                              runSpacing: SgTokens.space[2],
                              children: <Widget>[
                                SgTonalButton(
                                  key: Key('sg-passkey-test-${record.id}'),
                                  label: l10n.passkeysTestAction,
                                  icon: 'hard-drives',
                                  onPressed: _busy
                                      ? null
                                      : () => unawaited(_test(record)),
                                ),
                                SgTonalButton(
                                  key: Key('sg-passkey-remove-${record.id}'),
                                  label: l10n.passkeysRemoveConfirm,
                                  icon: 'trash',
                                  variant: SgTonalButtonVariant.danger,
                                  onPressed: _busy
                                      ? null
                                      : () => unawaited(_remove(record)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
        ),
        SizedBox(height: SgTokens.space[4]),
        SgSectionCard(
          key: const Key('sg-passkeys-add-card'),
          title: l10n.passkeysAddTitle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Wrap(
                spacing: SgTokens.space[2],
                runSpacing: SgTokens.space[2],
                children: <Widget>[
                  SgChip(
                    key: const Key('sg-passkeys-kind-passkey'),
                    label: l10n.passkeysKindPasskey,
                    selected: _kind == SgPasskeyKind.passkey,
                    onSelected: (_) =>
                        setState(() => _kind = SgPasskeyKind.passkey),
                  ),
                  SgChip(
                    key: const Key('sg-passkeys-kind-key'),
                    label: l10n.passkeysKindSecurityKey,
                    selected: _kind == SgPasskeyKind.securityKey,
                    onSelected: (_) =>
                        setState(() => _kind = SgPasskeyKind.securityKey),
                  ),
                ],
              ),
              SizedBox(height: SgTokens.space[2]),
              SgTextField(
                key: const Key('sg-passkeys-name'),
                controller: _name,
                hintText: l10n.passkeysNameHint,
                errorText: _formError ? l10n.passkeysNameError : null,
                semanticLabel: l10n.passkeysNameHint,
                enabled: !_busy,
                onChanged: (_) {
                  if (_formError) setState(() => _formError = false);
                },
              ),
              SizedBox(height: SgTokens.space[2]),
              Wrap(
                spacing: SgTokens.space[2],
                runSpacing: SgTokens.space[2],
                children: <Widget>[
                  SgPrimaryButton(
                    key: const Key('sg-passkeys-confirm-add'),
                    label: l10n.passkeysAddAction,
                    icon: 'key',
                    loading: _busy,
                    onPressed: _busy ? null : () => unawaited(_add()),
                  ),
                  SgTonalButton(
                    key: const Key('sg-passkeys-whatis'),
                    label: l10n.passkeysWhatIsButton,
                    icon: 'magnifying-glass',
                    onPressed: _busy
                        ? null
                        : () => unawaited(_showWhatIsThis(_kind)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
