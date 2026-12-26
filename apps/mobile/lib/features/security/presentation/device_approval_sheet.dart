// @summary New-device approval bottom sheet: shows match code, platform, place class and amber scam reasons, then approves or denies after biometric check.
// SG:SCR-013 — approval sheet for new-device link requests.
// SG:ACC-12 — approve or deny a pending device with the trusted identity key.
// SG:ALR-18 — always-on amber scam signal reasons cannot be disabled.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_device_linking.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';

/// QR payload that a new device shows for a pending link request. SG:ACC-03
String sgDeviceLinkQrPayload(String approvalId) =>
    'sargoshi://device-link/v1?approval_id=${Uri.encodeQueryComponent(approvalId)}';

/// Parses a device-link QR payload and returns the approval id, or null. SG:ACC-03
String? sgParseDeviceLinkApprovalId(String raw) {
  final uri = Uri.tryParse(raw.trim());
  if (uri == null ||
      uri.scheme != 'sargoshi' ||
      uri.host != 'device-link' ||
      uri.path != '/v1') {
    return null;
  }
  final approvalId = uri.queryParameters['approval_id'];
  if (approvalId == null || approvalId.trim().isEmpty) return null;
  return approvalId.trim();
}

/// Localized label for a client platform name.
String sgDevicePlatformLabel(SgLocalizations l10n, String platform) {
  return switch (platform) {
    'android' => l10n.devicesPlatformAndroid,
    'ios' => l10n.devicesPlatformIos,
    'desktop' => l10n.devicesPlatformDesktop,
    'web' => l10n.devicesPlatformWeb,
    _ => l10n.devicesPlatformOther,
  };
}

/// Icon name for a client platform.
String sgDevicePlatformIcon(String platform) {
  return switch (platform) {
    'desktop' => 'desktop',
    'web' => 'globe',
    _ => 'devices',
  };
}

/// Localized health label for a linked device. SG:ACC-03
String sgDeviceHealthLabel(SgLocalizations l10n, SgDeviceRecord device) {
  if (device.isCurrent || device.health == 'current') {
    return l10n.devicesHealthCurrent;
  }
  if (device.health == 'dormant') return l10n.devicesHealthDormant;
  if (device.health == 'revoked') return l10n.devicesRevoked;
  return l10n.devicesHealthHealthy;
}

/// Localized scam-signal reasons joined for display. SG:ALR-18
String sgDeviceSignalReasons(SgLocalizations l10n, List<String> signals) {
  if (signals.isEmpty) return '';
  final lines = <String>[];
  for (final signal in signals) {
    lines.add(switch (signal) {
      'recent_code_request' => l10n.devicesSignalRecentCode,
      'unfamiliar_context' => l10n.devicesSignalUnfamiliar,
      'active_call' => l10n.devicesSignalActiveCall,
      _ => l10n.devicesSignalOther,
    });
  }
  return lines.join('\n');
}

/// Opens the approval sheet. Both callbacks return true when the sheet closes.
Future<void> showSgDeviceApprovalSheet({
  required BuildContext context,
  required SgPendingApproval approval,
  required Future<bool> Function() onApprove,
  required Future<bool> Function() onDeny,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => SgDeviceApprovalSheet(
      approval: approval,
      onApprove: onApprove,
      onDeny: onDeny,
    ),
  );
}

class SgDeviceApprovalSheet extends StatefulWidget {
  const SgDeviceApprovalSheet({
    super.key,
    required this.approval,
    required this.onApprove,
    required this.onDeny,
  });

  final SgPendingApproval approval;
  final Future<bool> Function() onApprove;
  final Future<bool> Function() onDeny;

  @override
  State<SgDeviceApprovalSheet> createState() => _SgDeviceApprovalSheetState();
}

class _SgDeviceApprovalSheetState extends State<SgDeviceApprovalSheet> {
  bool _busy = false;

  Future<void> _run(Future<bool> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    final close = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    if (close) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final approval = widget.approval;
    final reasons = sgDeviceSignalReasons(l10n, approval.signals);
    return SafeArea(
      child: SingleChildScrollView(
        key: const Key('sg-approval-sheet'),
        padding: EdgeInsets.all(SgTokens.space[4]),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SgBidiText(
              l10n.devicesApprovalSheetTitle,
              style: textTheme.titleLarge?.copyWith(color: sg.text),
            ),
            SizedBox(height: SgTokens.space[2]),
            SgBidiText(
              approval.deviceName,
              style: textTheme.titleMedium?.copyWith(color: sg.text),
            ),
            SizedBox(height: SgTokens.space[1]),
            SgBidiText(
              l10n.devicesMatchCode(approval.matchCode),
              style: textTheme.bodyLarge?.copyWith(color: sg.text),
            ),
            SizedBox(height: SgTokens.space[1]),
            SgBidiText(
              l10n.devicesPlatform(sgDevicePlatformLabel(l10n, approval.platform)),
              style: textTheme.bodyMedium?.copyWith(color: sg.text2),
            ),
            SgBidiText(
              l10n.devicesApprovalPlace(approval.locationClass),
              style: textTheme.bodyMedium?.copyWith(color: sg.text2),
            ),
            if (reasons.isNotEmpty) ...<Widget>[
              SizedBox(height: SgTokens.space[3]),
              SgAlertCard(
                key: const Key('sg-approval-sheet-scam'),
                level: SgAlertLevel.warning,
                title: l10n.devicesScamTitle,
                message: reasons,
                tall: true,
              ),
            ],
            SizedBox(height: SgTokens.space[4]),
            Wrap(
              spacing: SgTokens.space[2],
              runSpacing: SgTokens.space[2],
              children: <Widget>[
                SgPrimaryButton(
                  key: const Key('sg-approval-sheet-approve'),
                  label: approval.signals.isEmpty
                      ? l10n.devicesApprove
                      : l10n.devicesReviewAction,
                  icon: 'seal-check',
                  loading: _busy,
                  onPressed: _busy ? null : () => unawaited(_run(widget.onApprove)),
                ),
                SgTonalButton(
                  key: const Key('sg-approval-sheet-deny'),
                  label: approval.signals.isEmpty
                      ? l10n.devicesDeny
                      : l10n.devicesNotMeAction,
                  icon: 'trash',
                  variant: SgTonalButtonVariant.danger,
                  onPressed: _busy ? null : () => unawaited(_run(widget.onDeny)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
