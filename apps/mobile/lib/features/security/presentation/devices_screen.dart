// @summary Trusted-device approvals screen at /you/devices: lists pending new-device link requests and signs approve or deny with the local device identity key.
// SG:ACC-12 — approve or deny a new device from a trusted device with match code and signature.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_device_linking.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../profile/application/sg_profile_providers.dart';
import '../../profile/presentation/sg_profile_widgets.dart';
import '../application/sg_account_security_providers.dart';

class SgDevicesScreen extends ConsumerStatefulWidget {
  const SgDevicesScreen({super.key});

  @override
  ConsumerState<SgDevicesScreen> createState() => _SgDevicesScreenState();
}

class _SgDevicesScreenState extends ConsumerState<SgDevicesScreen> {
  SgProfileViewStatus _status = SgProfileViewStatus.loading;
  List<SgPendingApproval> _approvals = const <SgPendingApproval>[];
  String? _notice;
  bool _failed = false;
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
      _notice = null;
      _failed = false;
    });
    try {
      ref.invalidate(sgLocalAccountProvider);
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

  Future<void> _decide(SgPendingApproval approval, bool approve) async {
    if (_busyApproval != null) return;
    final l10n = SgLocalizations.of(context);
    final account = await ref.read(sgLocalAccountProvider.future);
    if (!mounted) return;
    if (account == null) {
      setState(() => _status = SgProfileViewStatus.empty);
      return;
    }
    setState(() {
      _busyApproval = approval.approvalId;
      _notice = null;
      _failed = false;
    });
    try {
      await ref
          .read(sgDeviceLinkServiceProvider)
          .decide(
            accessToken: account.accessToken,
            identitySecret: account.identitySecret ?? Uint8List(0),
            approvalId: approval.approvalId,
            approve: approve,
          );
      final approvals = await ref
          .read(sgDeviceLinkServiceProvider)
          .pendingApprovals(accessToken: account.accessToken);
      if (!mounted) return;
      setState(() {
        _busyApproval = null;
        _approvals = approvals;
        _notice = approve ? l10n.devicesApproved : l10n.devicesDenied;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busyApproval = null;
        _failed = true;
      });
    }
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

  Widget _buildReady(BuildContext context, SgLocalizations l10n) {
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (_notice != null) ...<Widget>[
          SgAlertCard(
            key: const Key('sg-devices-notice'),
            level: SgAlertLevel.info,
            title: _notice!,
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
          ],
        ),
        SizedBox(height: SgTokens.space[3]),
        if (_approvals.isEmpty)
          SgBidiText(
            l10n.devicesEmpty,
            key: const Key('sg-devices-empty'),
            style: textTheme.bodyMedium?.copyWith(color: sg.text2),
          )
        else
          for (final approval in _approvals) ...<Widget>[
            Container(
              key: Key('sg-device-item-${approval.approvalId}'),
              padding: EdgeInsets.all(SgTokens.space[3]),
              margin: EdgeInsets.only(bottom: SgTokens.space[2]),
              decoration: BoxDecoration(
                color: sg.s1,
                border: Border.all(color: sg.line),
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
                  if (approval.signals.isNotEmpty) ...<Widget>[
                    SizedBox(height: SgTokens.space[1]),
                    SgBidiText(
                      approval.signals.join(', '),
                      style: textTheme.bodySmall?.copyWith(color: sg.text2),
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
                            ? () => unawaited(_decide(approval, true))
                            : null,
                      ),
                      SgTonalButton(
                        key: Key('sg-device-deny-${approval.approvalId}'),
                        label: l10n.devicesDeny,
                        icon: 'trash',
                        variant: SgTonalButtonVariant.danger,
                        onPressed: _busyApproval == null
                            ? () => unawaited(_decide(approval, false))
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
      ],
    );
  }
}
