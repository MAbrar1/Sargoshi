// @summary Link-new-device screen at /you/devices/link: scans the new device QR payload, matches a pending approval, shows a progress ring and opens the approval sheet.
// SG:ACC-03 — QR scan flow and progress ring for linking a new device.
// SG:ACC-12 — approve or deny the matched pending request.
// SG:ALR-18 — amber scam reasons shown inside the approval sheet.
// SG:SCR-012 — link new device screen.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_app_lock.dart';
import '../../../data/sg_device_linking.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../profile/application/sg_profile_providers.dart';
import '../../profile/presentation/sg_profile_widgets.dart';
import '../application/sg_account_security_providers.dart';
import 'device_approval_sheet.dart';

class SgDeviceLinkScreen extends ConsumerStatefulWidget {
  const SgDeviceLinkScreen({super.key});

  @override
  ConsumerState<SgDeviceLinkScreen> createState() => _SgDeviceLinkScreenState();
}

class _SgDeviceLinkScreenState extends ConsumerState<SgDeviceLinkScreen> {
  SgProfileViewStatus _status = SgProfileViewStatus.loading;
  List<SgPendingApproval> _approvals = const <SgPendingApproval>[];
  String? _message;
  bool _scanning = false;
  String? _busyApproval;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_load()));
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _status = SgProfileViewStatus.loading;
      _message = null;
    });
    try {
      final account = await ref.read(sgLocalAccountProvider.future);
      if (!mounted) return;
      if (account == null) {
        setState(() {
          _approvals = const <SgPendingApproval>[];
          _status = SgProfileViewStatus.empty;
        });
        return;
      }
      final approvals = await ref
          .read(sgDeviceLinkServiceProvider)
          .pendingApprovals(accessToken: account.accessToken);
      if (!mounted) return;
      setState(() {
        _approvals = approvals;
        _status = SgProfileViewStatus.ready;
      });
    } on Object {
      if (!mounted) return;
      setState(() => _status = SgProfileViewStatus.error);
    }
  }

  Future<bool> _approveGate() async {
    final l10n = SgLocalizations.of(context);
    final platform = ref.read(sgAppLockPlatformProvider);
    final available = await platform.isBiometricAvailable();
    if (!available) return true;
    final passed = await platform.authenticateBiometric(
      reason: l10n.devicesBiometricReason,
      fallbackLabel: l10n.devicesBiometricFallback,
    );
    if (!passed && mounted) {
      setState(() => _message = l10n.devicesBiometricFailed);
    }
    return passed;
  }

  Future<bool> _decide(SgPendingApproval approval, bool approve) async {
    if (_busyApproval != null) return false;
    final l10n = SgLocalizations.of(context);
    if (approve && !await _approveGate()) return false;
    final account = await ref.read(sgLocalAccountProvider.future);
    if (!mounted || account == null) return false;
    setState(() {
      _busyApproval = approval.approvalId;
      _message = null;
    });
    try {
      final service = ref.read(sgDeviceLinkServiceProvider);
      await service.decide(
        accessToken: account.accessToken,
        identitySecret: account.identitySecret ?? Uint8List(0),
        approvalId: approval.approvalId,
        approve: approve,
      );
      final approvals = await service.pendingApprovals(
        accessToken: account.accessToken,
      );
      if (!mounted) return false;
      setState(() {
        _busyApproval = null;
        _approvals = approvals;
        _message = approve ? l10n.devicesApproved : l10n.devicesDenied;
      });
      return true;
    } on Object {
      if (!mounted) return false;
      setState(() {
        _busyApproval = null;
        _message = l10n.devicesActionError;
      });
      return false;
    }
  }

  Future<void> _openApproval(SgPendingApproval approval) async {
    await showSgDeviceApprovalSheet(
      context: context,
      approval: approval,
      onApprove: () => _decide(approval, true),
      onDeny: () => _decide(approval, false),
    );
  }

  Future<void> _scan() async {
    if (_scanning) return;
    final l10n = SgLocalizations.of(context);
    setState(() {
      _scanning = true;
      _message = null;
    });
    try {
      final raw = await ref.read(sgPasskeyPlatformProvider).scanRecoveryQr();
      if (!mounted) return;
      if (raw == null) {
        setState(() => _scanning = false);
        return;
      }
      final approvalId = sgParseDeviceLinkApprovalId(raw);
      if (approvalId == null) {
        setState(() {
          _scanning = false;
          _message = l10n.devicesLinkInvalid;
        });
        return;
      }
      final account = await ref.read(sgLocalAccountProvider.future);
      if (!mounted || account == null) return;
      final approvals = await ref
          .read(sgDeviceLinkServiceProvider)
          .pendingApprovals(accessToken: account.accessToken);
      if (!mounted) return;
      setState(() {
        _scanning = false;
        _approvals = approvals;
      });
      SgPendingApproval? match;
      for (final approval in approvals) {
        if (approval.approvalId == approvalId) match = approval;
      }
      if (match == null) {
        setState(() => _message = l10n.devicesLinkNotFound);
        return;
      }
      await _openApproval(match);
    } on PlatformException {
      if (!mounted) return;
      setState(() {
        _scanning = false;
        _message = l10n.devicesLinkPermission;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _scanning = false;
        _message = l10n.devicesLinkNotFound;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return SgProfileScaffold(
      scaffoldKey: const Key('sg-device-link-scaffold'),
      title: l10n.devicesLinkTitle,
      child: _status == SgProfileViewStatus.ready
          ? _buildReady(context, l10n)
          : SgProfileStatePanel(
              prefix: 'sg-device-link-state',
              status: _status,
              l10n: l10n,
              onRetry: _load,
              emptyTitle: l10n.devicesLinkTitle,
              emptyBody: l10n.devicesEmpty,
            ),
    );
  }

  Widget _buildReady(BuildContext context, SgLocalizations l10n) {
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SgBidiText(
          l10n.devicesLinkInstructions,
          style: textTheme.bodyMedium?.copyWith(color: sg.text),
        ),
        SizedBox(height: SgTokens.space[3]),
        if (_scanning) ...<Widget>[
          Row(
            key: const Key('sg-device-link-progress'),
            children: <Widget>[
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: SgTokens.space[2]),
              SgBidiText(
                l10n.devicesLinkScanning,
                style: textTheme.bodySmall?.copyWith(color: sg.text2),
              ),
            ],
          ),
          SizedBox(height: SgTokens.space[3]),
        ],
        if (_message != null) ...<Widget>[
          SgAlertCard(
            key: const Key('sg-device-link-message'),
            level: SgAlertLevel.warning,
            title: l10n.devicesLinkTitle,
            message: _message!,
            tall: true,
          ),
          SizedBox(height: SgTokens.space[3]),
        ],
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SgPrimaryButton(
            key: const Key('sg-device-link-scan'),
            label: l10n.devicesLinkScanAction,
            icon: 'qr-code',
            loading: _scanning,
            onPressed: _scanning ? null : () => unawaited(_scan()),
          ),
        ),
        SizedBox(height: SgTokens.space[4]),
        SgBidiText(
          l10n.devicesLinkPendingHint,
          style: textTheme.titleSmall?.copyWith(color: sg.text),
        ),
        SizedBox(height: SgTokens.space[2]),
        if (_approvals.isEmpty)
          SgBidiText(
            l10n.devicesEmpty,
            key: const Key('sg-device-link-empty'),
            style: textTheme.bodyMedium?.copyWith(color: sg.text2),
          )
        else
          for (final approval in _approvals)
            Padding(
              padding: EdgeInsets.only(bottom: SgTokens.space[2]),
              child: SgTonalButton(
                key: Key('sg-device-link-item-${approval.approvalId}'),
                label: '${approval.deviceName} · ${approval.matchCode}',
                icon: 'devices',
                onPressed: _busyApproval == null
                    ? () => unawaited(_openApproval(approval))
                    : null,
              ),
            ),
      ],
    );
  }
}
