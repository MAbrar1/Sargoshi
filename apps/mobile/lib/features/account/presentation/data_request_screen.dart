// @summary Request my data screen SCR-022 at /you/data-request: fetches the server export, seals it with the Recovery Kit key and saves the archive with a plain summary.
// SG:ACC-15 — data request progress, encrypted archive and plain-language summary.
// SG:STA-08 — Account and profile "Request my data" entry.
// SG:SCR-022 — request my data screen at /you/data-request.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_account_lifecycle.dart';
import '../../../data/sg_identity_store.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../profile/application/sg_profile_providers.dart';
import '../../profile/presentation/sg_profile_widgets.dart';
import '../../security/application/sg_account_security_providers.dart';
import '../application/sg_account_lifecycle_providers.dart';

class SgDataRequestScreen extends ConsumerStatefulWidget {
  const SgDataRequestScreen({super.key});

  @override
  ConsumerState<SgDataRequestScreen> createState() =>
      _SgDataRequestScreenState();
}

class _SgDataRequestScreenState extends ConsumerState<SgDataRequestScreen> {
  SgProfileViewStatus _status = SgProfileViewStatus.loading;
  SgLocalIdentity? _account;
  String? _phrase;
  bool _busy = false;
  bool _exporting = false;
  SgDataExportResult? _result;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_load()));
  }

  SgProfileViewStatus _statusFor(Object error) {
    if (error is SgAccountLifecycleException) {
      return switch (error.kind) {
        SgAccountLifecycleErrorKind.offline => SgProfileViewStatus.offline,
        SgAccountLifecycleErrorKind.unauthorized ||
        SgAccountLifecycleErrorKind.permissionDenied ||
        SgAccountLifecycleErrorKind.notFound =>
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
      _result = null;
    });
    try {
      final account = await ref.read(sgLocalAccountProvider.future);
      if (!mounted) return;
      if (account == null) {
        setState(() => _status = SgProfileViewStatus.empty);
        return;
      }
      final phrase = await ref.read(sgRecoveryKeyVaultProvider)?.loadPhrase();
      if (!mounted) return;
      setState(() {
        _account = account;
        _phrase = phrase;
        _status = SgProfileViewStatus.ready;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _status = _statusFor(error));
    }
  }

  Future<void> _request() async {
    if (_busy) return;
    final account = _account;
    final phrase = _phrase;
    if (account == null || phrase == null || phrase.trim().isEmpty) return;
    setState(() {
      _busy = true;
      _exporting = true;
      _result = null;
    });
    try {
      final result = await ref
          .read(sgDataExportServiceProvider)
          .export(
            accessToken: account.accessToken,
            phrase: phrase,
            username: account.username,
          );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _exporting = false;
        _result = result;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _exporting = false;
        _status = _statusFor(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return SgProfileScaffold(
      scaffoldKey: const Key('sg-data-request-scaffold'),
      title: l10n.dataRequestTitle,
      child: _status == SgProfileViewStatus.ready
          ? _buildReady(context, l10n)
          : SgProfileStatePanel(
              prefix: 'sg-data-request-state',
              status: _status,
              l10n: l10n,
              onRetry: _load,
              emptyTitle: l10n.dataRequestTitle,
              emptyBody: l10n.deleteAccountEmptyBody,
              emptyActionLabel: l10n.homeCreateAccount,
              onEmptyAction: () => Navigator.of(context).pushNamed('/signup'),
            ),
    );
  }

  Widget _buildReady(BuildContext context, SgLocalizations l10n) {
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final hasKey = (_phrase ?? '').trim().isNotEmpty;
    final result = _result;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SgBidiText(
          l10n.dataRequestBody,
          style: textTheme.bodyMedium?.copyWith(color: sg.text2),
        ),
        SizedBox(height: SgTokens.space[4]),
        if (!hasKey) ...<Widget>[
          SgAlertCard(
            key: const Key('sg-data-request-no-key'),
            level: SgAlertLevel.notice,
            title: l10n.dataRequestNoKeyTitle,
            message: l10n.dataRequestNoKeyBody,
            actionLabel: l10n.dataRequestOpenRecovery,
            onAction: () => Navigator.of(context).pushNamed('/you/recovery'),
            tall: true,
          ),
        ] else ...<Widget>[
          if (_exporting) ...<Widget>[
            Semantics(
              liveRegion: true,
              child: SgBidiText(
                l10n.dataRequestProgress,
                key: const Key('sg-data-request-progress'),
                style: textTheme.bodyMedium?.copyWith(color: sg.text),
              ),
            ),
            SizedBox(height: SgTokens.space[3]),
          ],
          if (result == null)
            SgPrimaryButton(
              key: const Key('sg-data-request-action'),
              label: l10n.dataRequestAction,
              icon: 'download-simple',
              loading: _busy,
              onPressed: _busy ? null : () => unawaited(_request()),
            )
          else
            SgAlertCard(
              key: const Key('sg-data-request-result'),
              level: SgAlertLevel.notice,
              title: l10n.dataRequestDoneTitle,
              message: <String>[
                l10n.dataRequestDoneBody,
                l10n.dataRequestSummaryDevices('${result.deviceCount}'),
                l10n.dataRequestSummaryBackups('${result.backupBlobCount}'),
                l10n.dataRequestSummaryReports('${result.reportCount}'),
                l10n.dataRequestArchivePath(result.filePath),
              ].join('\n'),
              tall: true,
            ),
        ],
      ],
    );
  }
}
