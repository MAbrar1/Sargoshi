// @summary Request my data screen SCR-022 at /you/data-request: shows progress, encrypts the server archive with the Recovery Kit key and lists a plain-language summary.
// SG:SCR-022 — request my data screen with all states.
// SG:ACC-15 — server data export encrypted with the recovery key into one archive plus summary.
// SG:STA-08 — Account and profile entry Request my data.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_account_lifecycle.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../profile/application/sg_account_lifecycle_providers.dart';
import '../../profile/application/sg_profile_providers.dart';
import '../../security/application/sg_account_security_providers.dart';
import 'sg_lifecycle_widgets.dart';

class SgDataRequestScreen extends ConsumerStatefulWidget {
  const SgDataRequestScreen({super.key});

  @override
  ConsumerState<SgDataRequestScreen> createState() =>
      _SgDataRequestScreenState();
}

class _SgDataRequestScreenState extends ConsumerState<SgDataRequestScreen> {
  SgLifecycleViewState _view = SgLifecycleViewState.loading;
  String? _phrase;
  double _progress = 0;
  bool _busy = false;
  SgDataExportResult? _result;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    if (mounted) setState(() => _view = SgLifecycleViewState.loading);
    try {
      final vault = ref.read(sgRecoveryKeyVaultProvider);
      final phrase = vault == null ? null : await vault.loadPhrase();
      if (!mounted) return;
      if (phrase == null || phrase.trim().isEmpty) {
        setState(() => _view = SgLifecycleViewState.empty);
        return;
      }
      setState(() {
        _phrase = phrase;
        _view = SgLifecycleViewState.ready;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _view = sgLifecycleStateForError(error));
    }
  }

  Future<void> _request() async {
    if (_busy) return;
    final phrase = _phrase;
    if (phrase == null || phrase.trim().isEmpty) {
      setState(() => _view = SgLifecycleViewState.empty);
      return;
    }
    setState(() {
      _busy = true;
      _progress = 0;
      _result = null;
    });
    try {
      final account = await ref.read(sgLocalAccountProvider.future);
      final service = ref.read(sgAccountLifecycleServiceProvider);
      if (account == null || service == null) {
        if (mounted) {
          setState(() {
            _busy = false;
            _view = SgLifecycleViewState.error;
          });
        }
        return;
      }
      final result = await service.exportData(
        accessToken: account.accessToken,
        phrase: phrase,
        onProgress: (value) {
          if (mounted) setState(() => _progress = value);
        },
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _progress = 1;
        _result = result;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _view = sgLifecycleStateForError(error);
      });
    }
  }

  String _problemMessage(SgLocalizations l10n, SgLifecycleViewState state) {
    return switch (state) {
      SgLifecycleViewState.offline => l10n.dataRequestOffline,
      SgLifecycleViewState.permissionDenied => l10n.dataRequestPermissionDenied,
      _ => l10n.dataRequestError,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    if (_view == SgLifecycleViewState.loading) {
      return SgLifecycleScaffold(
        scaffoldKey: const Key('sg-data-request-scaffold'),
        title: l10n.dataRequestTitle,
        child: SgLifecycleLoading(label: l10n.dataRequestLoading),
      );
    }
    if (_view == SgLifecycleViewState.empty) {
      return SgLifecycleScaffold(
        scaffoldKey: const Key('sg-data-request-scaffold'),
        title: l10n.dataRequestTitle,
        child: Padding(
          key: const Key('sg-data-request-empty'),
          padding: EdgeInsets.all(SgTokens.space[5]),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SgBidiText(
                l10n.dataRequestBody,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: sg.text2),
              ),
              SizedBox(height: SgTokens.space[3]),
              SgAlertCard(
                level: SgAlertLevel.info,
                title: l10n.dataRequestTitle,
                message: l10n.dataRequestNeedPhrase,
              ),
              SizedBox(height: SgTokens.space[3]),
              SgPrimaryButton(
                key: const Key('sg-data-request-recovery'),
                label: l10n.setupOpenRecovery,
                icon: 'seal-check',
                onPressed: () =>
                    Navigator.of(context).pushNamed('/you/recovery'),
              ),
            ],
          ),
        ),
      );
    }
    if (_view != SgLifecycleViewState.ready) {
      return SgLifecycleScaffold(
        scaffoldKey: const Key('sg-data-request-scaffold'),
        title: l10n.dataRequestTitle,
        child: SgLifecycleProblemPanel(
          title: l10n.dataRequestTitle,
          message: _problemMessage(l10n, _view),
          onRetry: _view == SgLifecycleViewState.permissionDenied ? null : _load,
        ),
      );
    }
    final result = _result;
    return SgLifecycleScaffold(
      scaffoldKey: const Key('sg-data-request-scaffold'),
      title: l10n.dataRequestTitle,
      child: ListView(
        padding: EdgeInsets.all(SgTokens.space[4]),
        children: <Widget>[
          SgBidiText(
            l10n.dataRequestBody,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: sg.text2),
          ),
          SizedBox(height: SgTokens.space[4]),
          if (_busy) ...<Widget>[
            SgBidiText(
              l10n.dataRequestProgress,
              key: const Key('sg-data-request-progress-label'),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: sg.text),
            ),
            SizedBox(height: SgTokens.space[2]),
            LinearProgressIndicator(
              key: const Key('sg-data-request-progress'),
              value: _progress,
              color: sg.accentFill,
              backgroundColor: sg.line,
            ),
            SizedBox(height: SgTokens.space[4]),
          ],
          if (result != null) ...<Widget>[
            SgAlertCard(
              key: const Key('sg-data-request-done'),
              level: SgAlertLevel.info,
              title: l10n.dataRequestDoneTitle,
              message: l10n.dataRequestFileNotice,
            ),
            SizedBox(height: SgTokens.space[3]),
            SgBidiText(
              l10n.dataRequestSummaryDevices(result.devices),
              key: const Key('sg-data-request-summary-devices'),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: sg.text),
            ),
            SgBidiText(
              l10n.dataRequestSummaryBackups(result.backupBlobs),
              key: const Key('sg-data-request-summary-backups'),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: sg.text),
            ),
            SgBidiText(
              l10n.dataRequestSummaryReports(result.reports),
              key: const Key('sg-data-request-summary-reports'),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: sg.text),
            ),
            SizedBox(height: SgTokens.space[4]),
          ],
          SgPrimaryButton(
            key: const Key('sg-data-request-action'),
            label: l10n.dataRequestAction,
            icon: 'seal-check',
            loading: _busy,
            onPressed: _busy ? null : _request,
          ),
        ],
      ),
    );
  }
}
