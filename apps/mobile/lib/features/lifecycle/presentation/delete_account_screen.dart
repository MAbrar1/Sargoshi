// @summary Delete account screen SCR-023 at /you/delete: lists what disappears, offers export first, confirms deletion and keeps the 7-day undo window.
// SG:SCR-023 — delete account wizard screen with all states.
// SG:ACC-05 — delete account inside the app with export first and 7-day undo.
// SG:STA-09 — Account and profile entry Delete account.
// SG:JNY-10 — delete account journey steps.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_account_lifecycle.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../profile/application/sg_account_lifecycle_providers.dart';
import '../../profile/application/sg_profile_providers.dart';
import 'sg_lifecycle_widgets.dart';

class SgDeleteAccountScreen extends ConsumerStatefulWidget {
  const SgDeleteAccountScreen({super.key});

  @override
  ConsumerState<SgDeleteAccountScreen> createState() =>
      _SgDeleteAccountScreenState();
}

class _SgDeleteAccountScreenState
    extends ConsumerState<SgDeleteAccountScreen> {
  SgLifecycleViewState _view = SgLifecycleViewState.loading;
  SgDeletionStatus? _status;
  bool _busy = false;
  String? _notice;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    if (mounted) setState(() => _view = SgLifecycleViewState.loading);
    try {
      final account = await ref.read(sgLocalAccountProvider.future);
      final service = ref.read(sgAccountLifecycleServiceProvider);
      if (account == null || service == null) {
        if (mounted) setState(() => _view = SgLifecycleViewState.error);
        return;
      }
      final status = await service.api.deletionStatus(
        accessToken: account.accessToken,
      );
      if (!mounted) return;
      setState(() {
        _status = status;
        _view = SgLifecycleViewState.ready;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _view = sgLifecycleStateForError(error));
    }
  }

  Future<bool> _confirm() async {
    final l10n = SgLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('sg-delete-confirm-dialog'),
        title: SgBidiText(l10n.deleteConfirmTitle),
        content: SgBidiText(l10n.deleteConfirmBody),
        actions: <Widget>[
          TextButton(
            key: const Key('sg-delete-confirm-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const Key('sg-delete-confirm-action'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.deleteConfirmAction),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _requestDelete() async {
    if (_busy) return;
    final confirmed = await _confirm();
    if (!confirmed || !mounted) return;
    final l10n = SgLocalizations.of(context);
    setState(() {
      _busy = true;
      _notice = null;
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
      final status = await service.api.requestDelete(
        accessToken: account.accessToken,
      );
      if (!mounted) return;
      setState(() {
        _status = status;
        _busy = false;
        _notice = l10n.deleteScheduled;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _view = sgLifecycleStateForError(error);
      });
    }
  }

  Future<void> _cancelDelete() async {
    if (_busy) return;
    final l10n = SgLocalizations.of(context);
    setState(() {
      _busy = true;
      _notice = null;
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
      await service.api.cancelDelete(accessToken: account.accessToken);
      final status = await service.api.deletionStatus(
        accessToken: account.accessToken,
      );
      if (!mounted) return;
      setState(() {
        _status = status;
        _busy = false;
        _notice = l10n.deleteUndone;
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
      SgLifecycleViewState.offline => l10n.deleteOffline,
      SgLifecycleViewState.permissionDenied => l10n.deletePermissionDenied,
      _ => l10n.deleteError,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    if (_view == SgLifecycleViewState.loading) {
      return SgLifecycleScaffold(
        scaffoldKey: const Key('sg-delete-scaffold'),
        title: l10n.deleteTitle,
        child: SgLifecycleLoading(label: l10n.deleteLoading),
      );
    }
    if (_view != SgLifecycleViewState.ready) {
      return SgLifecycleScaffold(
        scaffoldKey: const Key('sg-delete-scaffold'),
        title: l10n.deleteTitle,
        child: SgLifecycleProblemPanel(
          title: l10n.deleteTitle,
          message: _problemMessage(l10n, _view),
          onRetry: _load,
        ),
      );
    }
    final pending = _status?.pending ?? false;
    return SgLifecycleScaffold(
      scaffoldKey: const Key('sg-delete-scaffold'),
      title: l10n.deleteTitle,
      child: ListView(
        padding: EdgeInsets.all(SgTokens.space[4]),
        children: <Widget>[
          SgBidiText(
            l10n.deleteBody,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: sg.text2),
          ),
          SizedBox(height: SgTokens.space[4]),
          if (pending)
            SgAlertCard(
              key: const Key('sg-delete-pending'),
              level: SgAlertLevel.warning,
              title: l10n.deleteTitle,
              message: l10n.deletePending,
            )
          else
            SgAlertCard(
              key: const Key('sg-delete-empty'),
              level: SgAlertLevel.info,
              title: l10n.deleteTitle,
              message: l10n.deleteEmpty,
            ),
          SizedBox(height: SgTokens.space[4]),
          for (final line in <String>[
            l10n.deleteDisappearsServer,
            l10n.deleteDisappearsBackups,
            l10n.deleteDisappearsVault,
          ])
            Padding(
              padding: EdgeInsets.only(bottom: SgTokens.space[2]),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SgIcon('shield-check', color: sg.accentInk, size: 20),
                  SizedBox(width: SgTokens.space[2]),
                  Expanded(
                    child: SgBidiText(
                      line,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: sg.text),
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(height: SgTokens.space[4]),
          if (!pending) ...<Widget>[
            SgTonalButton(
              key: const Key('sg-delete-export-first'),
              label: l10n.deleteExportFirst,
              icon: 'seal-check',
              onPressed: _busy
                  ? null
                  : () => Navigator.of(context).pushNamed('/you/data-request'),
            ),
            SizedBox(height: SgTokens.space[3]),
            SgTonalButton(
              key: const Key('sg-delete-action'),
              variant: SgTonalButtonVariant.danger,
              label: l10n.deleteConfirmAction,
              icon: 'user-circle',
              loading: _busy,
              onPressed: _busy ? null : _requestDelete,
            ),
          ] else
            SgPrimaryButton(
              key: const Key('sg-delete-undo'),
              label: l10n.deleteUndoAction,
              icon: 'clock-counter-clockwise',
              loading: _busy,
              onPressed: _busy ? null : _cancelDelete,
            ),
          if (_notice != null) ...<Widget>[
            SizedBox(height: SgTokens.space[3]),
            Semantics(
              liveRegion: true,
              child: SgBidiText(
                _notice!,
                key: const Key('sg-delete-notice'),
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: sg.text),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
