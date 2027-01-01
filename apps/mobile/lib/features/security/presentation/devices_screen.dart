// @summary Trusted-device screen at /you/devices: lists linked devices with health, lists pending link requests with amber scam reasons, and opens details, approval sheet or QR linking.
// SG:ACC-12 — approve or deny a new device from a trusted device with match code and signature.
// SG:ACC-03 — linked device list with health and last activity; link new device entry.
// SG:ACC-04 — device detail, rename, sign-out and remote wipe entry points.
// SG:ALR-18 — suspicious signals shown as amber scam reasons and "This was not me" action.
// SG:STC-06 — device list and new-device approval entry from settings.
// SG:STC-07 — device management metadata and always-on approval caption.
// SG:STC-12 — settings device screen link and metadata.
// SG:SCR-011 — devices screen.
// SG:STC-11 — remote wipe on sign-out setting control.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_app_lock.dart';
import '../../../data/sg_database_providers.dart';
import '../../../data/sg_device_linking.dart';
import '../../../data/sg_lifecycle_alerts.dart';
import '../../../data/sg_remote_wipe_setting.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../platform/sg_platform_bridge.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../profile/application/sg_profile_providers.dart';
import '../../profile/presentation/sg_profile_widgets.dart';
import '../application/sg_account_security_providers.dart';
import 'device_approval_sheet.dart';

class SgDevicesScreen extends ConsumerStatefulWidget {
  const SgDevicesScreen({super.key});

  @override
  ConsumerState<SgDevicesScreen> createState() => _SgDevicesScreenState();
}

class _SgDevicesScreenState extends ConsumerState<SgDevicesScreen> {
  SgProfileViewStatus _status = SgProfileViewStatus.loading;
  List<SgPendingApproval> _approvals = const <SgPendingApproval>[];
  List<SgDeviceRecord> _devices = const <SgDeviceRecord>[];
  String? _notice;
  bool _noticeWarning = false;
  bool _failed = false;
  String? _busyApproval;
  SgRemoteWipeOnSignOut _wipeOnSignOut = SgRemoteWipeSetting.defaultValue;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_load()));
  }

  SgProfileViewStatus _statusFor(Object error) {
    if (error is SgDeviceLinkException) {
      return switch (error.kind) {
        SgDeviceLinkErrorKind.offline => SgProfileViewStatus.offline,
        SgDeviceLinkErrorKind.permissionDenied =>
          SgProfileViewStatus.permissionDenied,
        _ => SgProfileViewStatus.error,
      };
    }
    return SgProfileViewStatus.error;
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _status = SgProfileViewStatus.loading;
      _notice = null;
      _noticeWarning = false;
      _failed = false;
    });
    try {
      ref.invalidate(sgLocalAccountProvider);
      final account = await ref.read(sgLocalAccountProvider.future);
      if (!mounted) return;
      if (account == null) {
        setState(() {
          _approvals = const <SgPendingApproval>[];
          _devices = const <SgDeviceRecord>[];
          _status = SgProfileViewStatus.empty;
        });
        return;
      }
      final service = ref.read(sgDeviceLinkServiceProvider);
      final devicesFuture = service.listDevices(accessToken: account.accessToken);
      final approvalsFuture = service.pendingApprovals(
        accessToken: account.accessToken,
      );
      final wipeSetting = await sgReadRemoteWipeSetting(
        ref.read(sgPlatformBridgeProvider),
      );
      final devices = await devicesFuture;
      final approvals = await approvalsFuture;
      if (!mounted) return;
      setState(() {
        _devices = devices;
        _approvals = approvals;
        _wipeOnSignOut = wipeSetting;
        _status = SgProfileViewStatus.ready;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _status = _statusFor(error));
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
      setState(() {
        _notice = l10n.devicesBiometricFailed;
        _noticeWarning = true;
      });
    }
    return passed;
  }

  Future<bool> _decide(
    SgPendingApproval approval,
    bool approve, {
    bool biometric = false,
  }) async {
    if (_busyApproval != null) return false;
    final l10n = SgLocalizations.of(context);
    if (approve && biometric && !await _approveGate()) return false;
    final account = await ref.read(sgLocalAccountProvider.future);
    if (!mounted) return false;
    if (account == null) {
      setState(() => _status = SgProfileViewStatus.empty);
      return false;
    }
    setState(() {
      _busyApproval = approval.approvalId;
      _notice = null;
      _noticeWarning = false;
      _failed = false;
    });
    try {
      final service = ref.read(sgDeviceLinkServiceProvider);
      await service.decide(
        accessToken: account.accessToken,
        identitySecret: account.identitySecret ?? Uint8List(0),
        approvalId: approval.approvalId,
        approve: approve,
      );
      if (approve) {
        // SG:ALR-01 — record the new-device-linked alert for the Security centre.
        final runtime = ref.read(sgDatabaseRuntimeProvider);
        if (runtime != null) {
          try {
            await sgRecordLifecycleAlert(runtime, 'ALR-01');
          } on Object {
            // The approval already succeeded; the alert is best effort.
          }
        }
      }
      final devices = await service.listDevices(accessToken: account.accessToken);
      final approvals = await service.pendingApprovals(
        accessToken: account.accessToken,
      );
      if (!mounted) return false;
      setState(() {
        _busyApproval = null;
        _devices = devices;
        _approvals = approvals;
        _notice = approve ? l10n.devicesApproved : l10n.devicesDenied;
      });
      return true;
    } on Object {
      if (!mounted) return false;
      setState(() {
        _busyApproval = null;
        _failed = true;
      });
      return false;
    }
  }

  Future<void> _openApproval(SgPendingApproval approval) async {
    await showSgDeviceApprovalSheet(
      context: context,
      approval: approval,
      onApprove: () => _decide(approval, true, biometric: true),
      onDeny: () => _decide(approval, false),
    );
  }

  Future<void> _openDevice(SgDeviceRecord device) async {
    final result = await Navigator.of(context).pushNamed(
      '/you/devices/${Uri.encodeComponent(device.id)}',
      arguments: device,
    );
    if (!mounted) return;
    if (result is String && result.isNotEmpty) {
      setState(() {
        _notice = result;
        _noticeWarning = false;
      });
    }
    await _load();
  }

  String _formatTime(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms).toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return SgProfileScaffold(
      scaffoldKey: const Key('sg-devices-scaffold'),
      title: l10n.devicesTitle,
      child: _status == SgProfileViewStatus.ready
          ? _buildReady(context, l10n)
          : SgProfileStatePanel(
              prefix: 'sg-devices-state',
              status: _status,
              l10n: l10n,
              onRetry: _load,
              emptyTitle: l10n.devicesTitle,
              emptyBody: l10n.devicesEmpty,
            ),
    );
  }

  Widget _buildDeviceCard(
    BuildContext context,
    SgLocalizations l10n,
    SgDeviceRecord device,
  ) {
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final healthLabel = sgDeviceHealthLabel(l10n, device);
    final healthColor = device.isCurrent || device.health == 'current'
        ? sg.success
        : device.health == 'dormant'
        ? sg.warning
        : device.health == 'revoked'
        ? sg.danger
        : sg.success;
    return InkWell(
      key: Key('sg-device-record-${device.id}'),
      borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
      onTap: () => unawaited(_openDevice(device)),
      child: Container(
        padding: EdgeInsets.all(SgTokens.space[3]),
        margin: EdgeInsets.only(bottom: SgTokens.space[2]),
        decoration: BoxDecoration(
          color: sg.s1,
          border: Border.all(color: sg.line),
          borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SgIcon(
              sgDevicePlatformIcon(device.platform),
              size: SgTokens.space[5],
              color: sg.text2,
            ),
            SizedBox(width: SgTokens.space[2]),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: SgBidiText(
                          device.name,
                          style: textTheme.titleSmall?.copyWith(color: sg.text),
                        ),
                      ),
                      if (device.isCurrent) ...<Widget>[
                        SizedBox(width: SgTokens.space[2]),
                        SgBidiText(
                          l10n.devicesCurrentBadge,
                          style: textTheme.labelSmall?.copyWith(color: sg.text),
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  Row(
                    children: <Widget>[
                      Semantics(
                        label: l10n.devicesHealthDotLabel(healthLabel),
                        child: Container(
                          key: Key('sg-device-health-${device.id}'),
                          width: SgTokens.space[2],
                          height: SgTokens.space[2],
                          decoration: BoxDecoration(
                            color: healthColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      SizedBox(width: SgTokens.space[1]),
                      SgBidiText(
                        healthLabel,
                        style: textTheme.bodySmall?.copyWith(color: sg.text2),
                      ),
                    ],
                  ),
                  SizedBox(height: SgTokens.space[1]),
                  SgBidiText(
                    l10n.devicesLastActive(_formatTime(device.lastActiveAtMs)),
                    style: textTheme.bodySmall?.copyWith(color: sg.text2),
                  ),
                  SgBidiText(
                    l10n.devicesPlatform(sgDevicePlatformLabel(l10n, device.platform)),
                    style: textTheme.bodySmall?.copyWith(color: sg.text2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApprovalCard(
    BuildContext context,
    SgLocalizations l10n,
    SgPendingApproval approval,
  ) {
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final reasons = sgDeviceSignalReasons(l10n, approval.signals);
    return Container(
      key: Key('sg-device-item-${approval.approvalId}'),
      padding: EdgeInsets.all(SgTokens.space[3]),
      margin: EdgeInsets.only(bottom: SgTokens.space[2]),
      decoration: BoxDecoration(
        color: sg.s1,
        border: Border.all(
          color: approval.signals.isNotEmpty ? sg.warning : sg.line,
        ),
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SgBidiText(
            approval.deviceName,
            style: textTheme.titleSmall?.copyWith(color: sg.text),
          ),
          SizedBox(height: SgTokens.space[1]),
          SgBidiText(
            l10n.devicesMatchCode(approval.matchCode),
            style: textTheme.bodyMedium?.copyWith(color: sg.text),
          ),
          SizedBox(height: SgTokens.space[1]),
          SgBidiText(
            l10n.devicesPlatform(sgDevicePlatformLabel(l10n, approval.platform)),
            style: textTheme.bodySmall?.copyWith(color: sg.text2),
          ),
          if (reasons.isNotEmpty) ...<Widget>[
            SizedBox(height: SgTokens.space[2]),
            SgAlertCard(
              key: Key('sg-device-scam-${approval.approvalId}'),
              level: SgAlertLevel.warning,
              title: l10n.devicesScamTitle,
              message: reasons,
              tall: true,
            ),
          ],
          SizedBox(height: SgTokens.space[2]),
          Wrap(
            spacing: SgTokens.space[2],
            runSpacing: SgTokens.space[2],
            children: <Widget>[
              SgPrimaryButton(
                key: Key('sg-device-approve-${approval.approvalId}'),
                label: l10n.devicesApprove,
                icon: 'seal-check',
                loading: _busyApproval == approval.approvalId,
                onPressed: _busyApproval == null
                    ? () => unawaited(_decide(approval, true, biometric: true))
                    : null,
              ),
              SgTonalButton(
                key: Key('sg-device-deny-${approval.approvalId}'),
                label: approval.signals.isEmpty
                    ? l10n.devicesDeny
                    : l10n.devicesNotMeAction,
                icon: 'trash',
                variant: SgTonalButtonVariant.danger,
                onPressed: _busyApproval == null
                    ? () => unawaited(_decide(approval, false))
                    : null,
              ),
              SgTonalButton(
                key: Key('sg-device-review-${approval.approvalId}'),
                label: l10n.devicesReviewAction,
                icon: 'shield-check',
                onPressed: _busyApproval == null
                    ? () => unawaited(_openApproval(approval))
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReady(BuildContext context, SgLocalizations l10n) {
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (_notice != null) ...<Widget>[
          SgAlertCard(
            key: const Key('sg-devices-notice'),
            level: _noticeWarning ? SgAlertLevel.warning : SgAlertLevel.info,
            title: l10n.devicesTitle,
            message: _notice!,
          ),
          SizedBox(height: SgTokens.space[3]),
        ],
        if (_failed) ...<Widget>[
          SgAlertCard(
            key: const Key('sg-devices-error'),
            level: SgAlertLevel.critical,
            title: l10n.reglockErrorTitle,
            message: l10n.devicesActionError,
          ),
          SizedBox(height: SgTokens.space[3]),
        ],
        Wrap(
          spacing: SgTokens.space[2],
          runSpacing: SgTokens.space[2],
          children: <Widget>[
            SgTonalButton(
              key: const Key('sg-devices-refresh'),
              label: l10n.devicesRefresh,
              icon: 'clock-counter-clockwise',
              onPressed: () => unawaited(_load()),
            ),
            SgPrimaryButton(
              key: const Key('sg-devices-link-action'),
              label: l10n.devicesLinkAction,
              icon: 'qr-code',
              onPressed: () => unawaited(_openLinkScreen()),
            ),
          ],
        ),
        SizedBox(height: SgTokens.space[2]),
        SgBidiText(
          l10n.devicesSecurityAlwaysOn,
          key: const Key('sg-devices-security-caption'),
          style: textTheme.bodySmall?.copyWith(color: sg.text2),
        ),
        SizedBox(height: SgTokens.space[4]),
        Container(
          key: const Key('sg-stc11-card'),
          padding: EdgeInsets.all(SgTokens.space[3]),
          decoration: BoxDecoration(
            color: sg.s1,
            border: Border.all(color: sg.line),
            borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SgBidiText(
                l10n.stc11Label,
                style: textTheme.titleSmall?.copyWith(color: sg.text),
              ),
              SizedBox(height: SgTokens.space[1]),
              SgBidiText(
                l10n.stc11Help,
                style: textTheme.bodySmall?.copyWith(color: sg.text2),
              ),
              SizedBox(height: SgTokens.space[2]),
              SgSegmentedControl<SgRemoteWipeOnSignOut>(
                key: const Key('sg-stc11-option'),
                semanticLabel: l10n.stc11Label,
                value: _wipeOnSignOut,
                onChanged: (value) {
                  setState(() => _wipeOnSignOut = value);
                  unawaited(
                    sgWriteRemoteWipeSetting(
                      ref.read(sgPlatformBridgeProvider),
                      value,
                    ),
                  );
                },
                options: <SgSegment<SgRemoteWipeOnSignOut>>[
                  SgSegment(
                    value: SgRemoteWipeOnSignOut.ask,
                    label: l10n.stc11Ask,
                  ),
                  SgSegment(
                    value: SgRemoteWipeOnSignOut.always,
                    label: l10n.stc11Always,
                  ),
                  SgSegment(
                    value: SgRemoteWipeOnSignOut.never,
                    label: l10n.stc11Never,
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: SgTokens.space[4]),
        SgBidiText(
          l10n.devicesPendingTitle,
          style: textTheme.titleMedium?.copyWith(color: sg.text),
        ),
        SizedBox(height: SgTokens.space[2]),
        if (_approvals.isEmpty)
          SgBidiText(
            l10n.devicesEmpty,
            key: const Key('sg-devices-empty'),
            style: textTheme.bodyMedium?.copyWith(color: sg.text2),
          )
        else
          for (final approval in _approvals)
            _buildApprovalCard(context, l10n, approval),
        SizedBox(height: SgTokens.space[4]),
        SgBidiText(
          l10n.devicesLinkedTitle,
          style: textTheme.titleMedium?.copyWith(color: sg.text),
        ),
        SizedBox(height: SgTokens.space[2]),
        for (final device in _devices) _buildDeviceCard(context, l10n, device),
      ],
    );
  }

  Future<void> _openLinkScreen() async {
    await Navigator.of(context).pushNamed('/you/devices/link');
    if (!mounted) return;
    await _load();
  }
}
