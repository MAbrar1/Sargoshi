// @summary Delete account screen SCR-023 at /you/delete: lists what disappears, offers export first, schedules deletion with a 7-day undo window and supports cancel.
// SG:ACC-05 — delete wizard with export first, 7-day undo window and final purge.
// SG:STA-09 — Account and profile "Delete account" entry.
// SG:SCR-023 — delete account screen at /you/delete.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_account_lifecycle.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../profile/application/sg_profile_providers.dart';
import '../../profile/presentation/sg_profile_widgets.dart';
import '../application/sg_account_lifecycle_providers.dart';

class SgDeleteAccountScreen extends ConsumerStatefulWidget {
  const SgDeleteAccountScreen({super.key});

  @override
  ConsumerState<SgDeleteAccountScreen> createState() =>
      _SgDeleteAccountScreenState();
}

class _SgDeleteAccountScreenState
    extends ConsumerState<SgDeleteAccountScreen> {
  SgProfileViewStatus _status = SgProfileViewStatus.loading;
  SgDeletionStatus? _deletion;
  bool _busy = false;
  bool _requestedNow = false;
  String? _notice;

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
      _notice = null;
    });
    try {
      final account = await ref.read(sgLocalAccountProvider.future);
      if (!mounted) return;
      if (account == null) {
        setState(() => _status = SgProfileViewStatus.empty);
        return;
      }
      final status = await ref
          .read(sgAccountLifecycleApiProvider)
          .getDeletion(accessToken: account.accessToken);
      if (!mounted) return;
      setState(() {
        _deletion = status;
        _status = SgProfileViewStatus.ready;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _status = _statusFor(error));
    }
  }

  Future<void> _request() async {
    if (_busy) return;
    final l10n = SgLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('sg-delete-confirm-dialog'),
        title: SgBidiText(l10n.deleteAccountConfirmTitle),
        content: SgBidiText(l10n.deleteAccountConfirmBody),
        actions: <Widget>[
          TextButton(
            key: const Key('sg-delete-confirm-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonClose),
          ),
          TextButton(
            key: const Key('sg-delete-confirm-action'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.deleteAccountConfirmAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final account = await ref.read(sgLocalAccountProvider.future);
    if (!mounted || account == null) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final status = await ref
          .read(sgAccountLifecycleApiProvider)
          .requestDeletion(accessToken: account.accessToken);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _deletion = status;
        _requestedNow = true;
        _notice = l10n.deleteAccountRequested;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _status = _statusFor(error);
      });
    }
  }

  Future<void> _cancel() async {
    if (_busy) return;
    final l10n = SgLocalizations.of(context);
    final account = await ref.read(sgLocalAccountProvider.future);
    if (!mounted || account == null) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      await ref
          .read(sgAccountLifecycleApiProvider)
          .cancelDeletion(accessToken: account.accessToken);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _deletion = const SgDeletionStatus(scheduled: false);
        _requestedNow = false;
        _notice = l10n.deleteAccountCancelled;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _status = _statusFor(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return SgProfileScaffold(
      scaffoldKey: const Key('sg-delete-scaffold'),
      title: l10n.deleteAccountTitle,
      child: _status == SgProfileViewStatus.ready && _deletion != null
          ? _buildReady(context, l10n)
          : SgProfileStatePanel(
              prefix: 'sg-delete-state',
              status: _status,
              l10n: l10n,
              onRetry: _load,
              emptyTitle: l10n.deleteAccountTitle,
              emptyBody: l10n.deleteAccountEmptyBody,
              emptyActionLabel: l10n.homeCreateAccount,
              onEmptyAction: () => Navigator.of(context).pushNamed('/signup'),
            ),
    );
  }

  Widget _buildReady(BuildContext context, SgLocalizations l10n) {
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final deletion = _deletion!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SgBidiText(
          l10n.deleteAccountIntro,
          style: textTheme.bodyMedium?.copyWith(color: sg.text2),
        ),
        SizedBox(height: SgTokens.space[4]),
        if (_notice != null) ...<Widget>[
          SgAlertCard(
            key: const Key('sg-delete-notice'),
            level: SgAlertLevel.info,
            title: l10n.deleteAccountTitle,
            message: _notice!,
          ),
          SizedBox(height: SgTokens.space[3]),
        ],
        if (deletion.scheduled && deletion.purgeAtMs != null) ...<Widget>[
          SgAlertCard(
            key: const Key('sg-delete-scheduled'),
            level: SgAlertLevel.warning,
            title: l10n.deleteAccountScheduledTitle,
            message: l10n.deleteAccountScheduledBody(
              sgFormatTimestamp(context, deletion.purgeAtMs!),
            ),
            tall: true,
          ),
          SizedBox(height: SgTokens.space[2]),
          SgBidiText(
            l10n.deleteAccountScheduledHint,
            style: textTheme.bodySmall?.copyWith(color: sg.text2),
          ),
          SizedBox(height: SgTokens.space[3]),
          SgTonalButton(
            key: const Key('sg-delete-cancel'),
            label: l10n.deleteAccountCancelRequest,
            icon: 'clock-counter-clockwise',
            loading: _busy,
            onPressed: _busy ? null : () => unawaited(_cancel()),
          ),
        ] else ...<Widget>[
          SgSectionCard(
            key: const Key('sg-delete-list'),
            title: l10n.deleteAccountListTitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final item in <String>[
                  l10n.deleteAccountListItemServer,
                  l10n.deleteAccountListItemBackups,
                  l10n.deleteAccountListItemVault,
                  l10n.deleteAccountListItemChats,
                  l10n.deleteAccountListItemKeys,
                ])
                  Padding(
                    padding: EdgeInsets.only(bottom: SgTokens.space[1]),
                    child: SgBidiText(
                      '• $item',
                      style: textTheme.bodyMedium?.copyWith(color: sg.text),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: SgTokens.space[4]),
          SgTonalButton(
            key: const Key('sg-delete-export'),
            label: l10n.deleteAccountExportFirst,
            icon: 'download-simple',
            onPressed: _busy
                ? null
                : () => Navigator.of(context).pushNamed('/you/data-request'),
          ),
          SizedBox(height: SgTokens.space[2]),
          SgPrimaryButton(
            key: const Key('sg-delete-request'),
            label: l10n.deleteAccountRequest,
            icon: 'trash',
            loading: _busy,
            onPressed: _busy ? null : () => unawaited(_request()),
          ),
          if (_requestedNow) ...<Widget>[
            SizedBox(height: SgTokens.space[2]),
            Semantics(
              liveRegion: true,
              child: SgBidiText(
                l10n.deleteAccountScheduledHint,
                style: textTheme.bodySmall?.copyWith(color: sg.text2),
              ),
            ),
          ],
        ],
      ],
    );
  }
}
