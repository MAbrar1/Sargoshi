// @summary Linked device detail at /you/devices/:id: rename, remote sign-out, remote wipe and one-tap "This was not me" lockdown.
// SG:ACC-04 — device rename, remote sign-out, remote wipe request and one-tap "This was not me".
// SG:ACC-03 — device metadata, place class, network class and health details.
// SG:ACC-17 — one-tap lockdown from a device that is not yours.
// SG:SCR-014 — device detail screen.
// SG:STC-11 — remote wipe on sign-out setting drives the sign-out prompt.
// SG:ACC-16 — remote wipe confirmation shows what will be erased and requires biometrics.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_app_lock.dart';
import '../../../data/sg_device_linking.dart';
import '../../../data/sg_remote_wipe_setting.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../platform/sg_platform_bridge.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../profile/application/sg_profile_providers.dart';
import '../../profile/presentation/sg_profile_widgets.dart';
import '../application/sg_account_security_providers.dart';
import 'device_approval_sheet.dart';

class SgDeviceDetailScreen extends ConsumerStatefulWidget {
  const SgDeviceDetailScreen({
    super.key,
    required this.deviceId,
    this.initial,
  });

  final String deviceId;
  final SgDeviceRecord? initial;

  @override
  ConsumerState<SgDeviceDetailScreen> createState() =>
      _SgDeviceDetailScreenState();
}

class _SgDeviceDetailScreenState extends ConsumerState<SgDeviceDetailScreen> {
  final TextEditingController _nameController = TextEditingController();
  SgProfileViewStatus _status = SgProfileViewStatus.loading;
  SgDeviceRecord? _device;
  String? _notice;
  bool _noticeWarning = false;
  bool _failed = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      _device = initial;
      _nameController.text = initial.name;
      _status = SgProfileViewStatus.ready;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_load()));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _status = SgProfileViewStatus.loading;
      _notice = null;
      _failed = false;
    });
    try {
      final account = await ref.read(sgLocalAccountProvider.future);
      if (!mounted) return;
      if (account == null) {
        setState(() => _status = SgProfileViewStatus.empty);
        return;
      }
      final devices = await ref
          .read(sgDeviceLinkServiceProvider)
          .listDevices(accessToken: account.accessToken);
      if (!mounted) return;
      SgDeviceRecord? found;
      for (final device in devices) {
        if (device.id == widget.deviceId) found = device;
      }
      if (found == null) {
        setState(() => _status = SgProfileViewStatus.empty);
        return;
      }
      setState(() {
        _device = found;
        _nameController.text = found!.name;
        _status = SgProfileViewStatus.ready;
      });
    } on Object {
      if (!mounted) return;
      setState(() => _status = SgProfileViewStatus.error);
    }
  }

  Future<bool> _confirm({
    required String title,
    required String body,
    required String confirmKey,
    required String confirmLabel,
    List<String> bullets = const <String>[],
  }) async {
    final l10n = SgLocalizations.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: SgBidiText(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SgBidiText(body),
            if (bullets.isNotEmpty) ...<Widget>[
              SizedBox(height: SgTokens.space[2]),
              for (final bullet in bullets)
                Padding(
                  padding: EdgeInsets.only(bottom: SgTokens.space[1]),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text('• '),
                      Expanded(child: SgBidiText(bullet)),
                    ],
                  ),
                ),
            ],
          ],
        ),
        actions: <Widget>[
          TextButton(
            key: const Key('sg-device-confirm-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: Key(confirmKey),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result == true;
  }

  /// Shows what a remote wipe erases, then requires a real biometric check.
  /// SG:ACC-16
  Future<bool> _confirmWipe(SgDeviceRecord device) async {
    final l10n = SgLocalizations.of(context);
    final confirmed = await _confirm(
      title: l10n.devicesWipeConfirmTitle(device.name),
      body: l10n.devicesWipeEraseTitle,
      bullets: <String>[
        l10n.devicesWipeEraseChats,
        l10n.devicesWipeEraseKeys,
        l10n.devicesWipeEraseVault,
      ],
      confirmKey: 'sg-device-confirm-wipe',
      confirmLabel: l10n.devicesWipeAction,
    );
    if (!confirmed || !mounted) return false;
    final platform = ref.read(sgAppLockPlatformProvider);
    bool passed = false;
    try {
      passed = await platform.authenticateBiometric(
        reason: l10n.devicesWipeBiometricReason,
        fallbackLabel: l10n.devicesBiometricFallback,
      );
    } on Object {
      passed = false;
    }
    if (!passed && mounted) {
      setState(() {
        _notice = l10n.devicesWipeBiometricFailed;
        _noticeWarning = true;
      });
    }
    return passed && mounted;
  }

  Future<void> _rename() async {
    final device = _device;
    if (device == null || _busy) return;
    final l10n = SgLocalizations.of(context);
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    final account = await ref.read(sgLocalAccountProvider.future);
    if (!mounted || account == null) return;
    setState(() {
      _busy = true;
      _notice = null;
      _failed = false;
    });
    try {
      final updated = await ref
          .read(sgDeviceLinkServiceProvider)
          .renameDevice(
            accessToken: account.accessToken,
            deviceId: device.id,
            name: name,
          );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _device = updated;
        _nameController.text = updated.name;
        _notice = l10n.devicesRenamed;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  Future<_RevokeWipeChoice?> _askRevokeWipe(SgDeviceRecord device) async {
    final l10n = SgLocalizations.of(context);
    final choice = await showDialog<_RevokeWipeChoice>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: SgBidiText(l10n.devicesRevokeWipeAskTitle(device.name)),
        content: SgBidiText(l10n.devicesRevokeWipeAskBody),
        actions: <Widget>[
          TextButton(
            key: const Key('sg-device-confirm-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            key: const Key('sg-device-revoke-only'),
            onPressed: () =>
                Navigator.of(dialogContext).pop(_RevokeWipeChoice.signOutOnly),
            child: Text(l10n.devicesRevokeOnlyAction),
          ),
          FilledButton(
            key: const Key('sg-device-revoke-wipe'),
            onPressed: () =>
                Navigator.of(dialogContext).pop(_RevokeWipeChoice.signOutAndWipe),
            child: Text(l10n.devicesRevokeAndWipeAction),
          ),
        ],
      ),
    );
    return choice;
  }

  Future<void> _revoke() async {
    final device = _device;
    if (device == null || _busy) return;
    final l10n = SgLocalizations.of(context);
    final account = await ref.read(sgLocalAccountProvider.future);
    if (!mounted || account == null) return;
    final identitySecret = account.identitySecret;
    if (identitySecret == null || identitySecret.isEmpty) {
      setState(() {
        _notice = l10n.devicesActionError;
        _noticeWarning = true;
      });
      return;
    }
    final mode = await sgReadRemoteWipeSetting(
      ref.read(sgPlatformBridgeProvider),
    );
    if (!mounted) return;
    var wipe = false;
    if (mode == SgRemoteWipeOnSignOut.ask) {
      final choice = await _askRevokeWipe(device);
      if (choice == null || !mounted) return;
      wipe = choice == _RevokeWipeChoice.signOutAndWipe;
      if (wipe && !await _confirmWipe(device)) return;
    } else if (mode == SgRemoteWipeOnSignOut.always) {
      wipe = true;
      if (!await _confirmWipe(device)) return;
    } else {
      final ok = await _confirm(
        title: l10n.devicesRevokeConfirmTitle(device.name),
        body: l10n.devicesRevokeConfirmBody,
        confirmKey: 'sg-device-confirm-revoke',
        confirmLabel: l10n.devicesRevokeAction,
      );
      if (!ok || !mounted) return;
    }
    setState(() {
      _busy = true;
      _failed = false;
      _noticeWarning = false;
    });
    try {
      final service = ref.read(sgDeviceLinkServiceProvider);
      if (wipe) {
        // The signed wipe ack revokes the device on the server, so a wipe
        // request must not sign the device out first. SG:ACC-16
        await service.requestWipe(
          accessToken: account.accessToken,
          identitySecret: identitySecret,
          requestedByDeviceId: account.deviceId,
          deviceId: device.id,
        );
      } else {
        await service.revokeDevice(
          accessToken: account.accessToken,
          deviceId: device.id,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(
        wipe ? l10n.devicesWipeSent : l10n.devicesRevoked,
      );
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  Future<void> _wipe() async {
    final device = _device;
    if (device == null || _busy) return;
    final l10n = SgLocalizations.of(context);
    final confirmed = await _confirmWipe(device);
    if (!confirmed || !mounted) return;
    final account = await ref.read(sgLocalAccountProvider.future);
    if (!mounted || account == null) return;
    final identitySecret = account.identitySecret;
    if (identitySecret == null || identitySecret.isEmpty) {
      setState(() {
        _notice = l10n.devicesActionError;
        _noticeWarning = true;
      });
      return;
    }
    setState(() {
      _busy = true;
      _notice = null;
      _noticeWarning = false;
      _failed = false;
    });
    try {
      await ref
          .read(sgDeviceLinkServiceProvider)
          .requestWipe(
            accessToken: account.accessToken,
            identitySecret: identitySecret,
            requestedByDeviceId: account.deviceId,
            deviceId: device.id,
          );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _notice = l10n.devicesWipeSent;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  Future<void> _notMe() async {
    final device = _device;
    if (device == null || _busy) return;
    final l10n = SgLocalizations.of(context);
    final account = await ref.read(sgLocalAccountProvider.future);
    if (!mounted || account == null) return;
    final identitySecret = account.identitySecret;
    if (identitySecret == null || identitySecret.isEmpty) {
      setState(() {
        _notice = l10n.devicesActionError;
        _noticeWarning = true;
      });
      return;
    }
    setState(() {
      _busy = true;
      _notice = null;
      _failed = false;
    });
    try {
      await ref
          .read(sgDeviceLinkServiceProvider)
          .requestWipe(
            accessToken: account.accessToken,
            identitySecret: identitySecret,
            requestedByDeviceId: account.deviceId,
            deviceId: device.id,
          );
      if (!mounted) return;
      Navigator.of(context).pop(l10n.devicesNotMeNotice);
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
      scaffoldKey: const Key('sg-device-detail-scaffold'),
      title: l10n.devicesDetailTitle,
      child: _status == SgProfileViewStatus.ready && _device != null
          ? _buildReady(context, l10n, _device!)
          : SgProfileStatePanel(
              prefix: 'sg-device-detail-state',
              status: _status,
              l10n: l10n,
              onRetry: _load,
              emptyTitle: l10n.devicesDetailTitle,
              emptyBody: l10n.devicesDetailMissing,
            ),
    );
  }

  Widget _buildReady(
    BuildContext context,
    SgLocalizations l10n,
    SgDeviceRecord device,
  ) {
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      key: const Key('sg-device-detail'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (_notice != null) ...<Widget>[
          SgAlertCard(
            key: const Key('sg-device-detail-notice'),
            level: _noticeWarning
                ? SgAlertLevel.warning
                : SgAlertLevel.info,
            title: l10n.devicesDetailTitle,
            message: _notice!,
          ),
          SizedBox(height: SgTokens.space[3]),
        ],
        if (_failed) ...<Widget>[
          SgAlertCard(
            key: const Key('sg-device-detail-error'),
            level: SgAlertLevel.critical,
            title: l10n.reglockErrorTitle,
            message: l10n.devicesActionError,
          ),
          SizedBox(height: SgTokens.space[3]),
        ],
        Container(
          padding: EdgeInsets.all(SgTokens.space[3]),
          decoration: BoxDecoration(
            color: sg.s1,
            border: Border.all(color: sg.line),
            borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  SgIcon(
                    sgDevicePlatformIcon(device.platform),
                    size: SgTokens.space[5],
                    color: sg.text2,
                  ),
                  SizedBox(width: SgTokens.space[2]),
                  Expanded(
                    child: SgBidiText(
                      device.name,
                      style: textTheme.titleMedium?.copyWith(color: sg.text),
                    ),
                  ),
                  if (device.isCurrent)
                    SgBidiText(
                      l10n.devicesCurrentBadge,
                      style: textTheme.labelSmall?.copyWith(color: sg.text),
                    ),
                ],
              ),
              SizedBox(height: SgTokens.space[2]),
              SgBidiText(
                l10n.devicesPlatform(sgDevicePlatformLabel(l10n, device.platform)),
                style: textTheme.bodyMedium?.copyWith(color: sg.text2),
              ),
              if (device.appVersion.isNotEmpty)
                SgBidiText(
                  l10n.devicesAppVersion(device.appVersion),
                  style: textTheme.bodyMedium?.copyWith(color: sg.text2),
                ),
              SgBidiText(
                l10n.devicesLocationClass(device.locationClass),
                style: textTheme.bodyMedium?.copyWith(color: sg.text2),
              ),
              SgBidiText(
                l10n.devicesIpClass(device.lastIpClass),
                style: textTheme.bodyMedium?.copyWith(color: sg.text2),
              ),
              SgBidiText(
                sgDeviceHealthLabel(l10n, device),
                style: textTheme.bodyMedium?.copyWith(color: sg.text2),
              ),
            ],
          ),
        ),
        SizedBox(height: SgTokens.space[4]),
        SgBidiText(
          l10n.devicesRenameTitle,
          style: textTheme.titleSmall?.copyWith(color: sg.text),
        ),
        SizedBox(height: SgTokens.space[2]),
        TextField(
          key: const Key('sg-device-rename-field'),
          controller: _nameController,
          enabled: !_busy,
          decoration: InputDecoration(hintText: l10n.devicesRenameHint),
        ),
        SizedBox(height: SgTokens.space[2]),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SgTonalButton(
            key: const Key('sg-device-rename-save'),
            label: l10n.devicesRenameSave,
            icon: 'pencil-simple',
            loading: _busy,
            onPressed: _busy ? null : () => unawaited(_rename()),
          ),
        ),
        if (!device.isCurrent) ...<Widget>[
          SizedBox(height: SgTokens.space[4]),
          SgTonalButton(
            key: const Key('sg-device-revoke'),
            label: l10n.devicesRevokeAction,
            icon: 'lock-key',
            variant: SgTonalButtonVariant.danger,
            onPressed: _busy ? null : () => unawaited(_revoke()),
          ),
          SizedBox(height: SgTokens.space[2]),
          SgTonalButton(
            key: const Key('sg-device-wipe'),
            label: l10n.devicesWipeAction,
            icon: 'trash',
            variant: SgTonalButtonVariant.danger,
            onPressed: _busy ? null : () => unawaited(_wipe()),
          ),
          SizedBox(height: SgTokens.space[2]),
          SgPrimaryButton(
            key: const Key('sg-device-not-me'),
            label: l10n.devicesNotMeAction,
            icon: 'shield-warning',
            loading: _busy,
            onPressed: _busy ? null : () => unawaited(_notMe()),
          ),
        ],
      ],
    );
  }
}

enum _RevokeWipeChoice { signOutOnly, signOutAndWipe }
