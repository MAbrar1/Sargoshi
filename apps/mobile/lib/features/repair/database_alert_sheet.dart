// @summary ALR-25 warning sheet shown on next open and from the Security centre: what changed detail, Run backup check and Dismiss actions.
// SG:ALR-25 — Warning alert "Database repaired from backup or integrity check failed" with See what changed and Run backup check actions.
// SG:PRF-05 — the Run backup check action verifies the latest snapshot and creates a fresh one when the database is healthy.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../core/theme/sg_theme.dart';
import '../../data/sg_database_health.dart';
import '../../data/sg_database_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/sg_buttons.dart';
import '../../shared/sg_feedback.dart';
import 'repair_screen.dart';

/// Opens the ALR-25 sheet as a modal bottom sheet.
Future<void> showSgDatabaseAlertSheet(
  BuildContext context,
  SgDatabaseAlert alert,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => SgDatabaseAlertSheet(alert: alert),
  );
}

class SgDatabaseAlertSheet extends ConsumerStatefulWidget {
  const SgDatabaseAlertSheet({super.key, required this.alert});

  final SgDatabaseAlert alert;

  @override
  ConsumerState<SgDatabaseAlertSheet> createState() =>
      _SgDatabaseAlertSheetState();
}

class _SgDatabaseAlertSheetState extends ConsumerState<SgDatabaseAlertSheet> {
  bool _showChanged = false;
  bool _runningCheck = false;
  String? _backupResult;

  Future<void> _runBackupCheck() async {
    if (_runningCheck) return;
    setState(() => _runningCheck = true);
    final runtime = ref.read(sgDatabaseRuntimeProvider);
    SgBackupCheckResult? result;
    if (runtime != null) {
      try {
        result = await runtime.runBackupCheck();
      } on Object {
        result = null;
      }
    }
    if (!mounted) return;
    final l10n = SgLocalizations.of(context);
    setState(() {
      _runningCheck = false;
      _backupResult = (result?.ok ?? false)
          ? l10n.alr25BackupCheckOk
          : l10n.alr25BackupCheckFailed;
    });
  }

  Future<void> _dismiss() async {
    final runtime = ref.read(sgDatabaseRuntimeProvider);
    await runtime?.acknowledgePendingAlert();
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    final detail = widget.alert.detail;
    return SafeArea(
      child: Container(
        key: const Key('sg-database-alert-sheet'),
        decoration: BoxDecoration(
          color: sg.s1,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(SgTokens.radius['sheet']!),
          ),
        ),
        padding: EdgeInsets.all(SgTokens.space[5]),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SgAlertCard(
                level: SgAlertLevel.warning,
                title: l10n.alr25Title,
                message: l10n.alr25Body,
                tall: true,
              ),
              if (_showChanged && detail != null) ...[
                SizedBox(height: SgTokens.space[3]),
                SgRepairDetailText(detail: detail),
              ],
              if (_showChanged && detail == null) ...[
                SizedBox(height: SgTokens.space[3]),
                Text(
                  l10n.alr25Body,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: sg.text2),
                ),
              ],
              if (_backupResult != null) ...[
                SizedBox(height: SgTokens.space[3]),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _backupResult!,
                    key: const Key('sg-database-alert-backup-result'),
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: sg.text),
                  ),
                ),
              ],
              SizedBox(height: SgTokens.space[4]),
              SgTonalButton(
                label: l10n.alr25SeeWhatChanged,
                icon: 'list-checks',
                onPressed: () => setState(() => _showChanged = true),
              ),
              SizedBox(height: SgTokens.space[2]),
              SgPrimaryButton(
                label: l10n.alr25RunBackupCheck,
                icon: 'shield-check',
                loading: _runningCheck,
                onPressed: _runBackupCheck,
              ),
              SizedBox(height: SgTokens.space[2]),
              SgGhostButton(
                label: l10n.alr25Dismiss,
                onPressed: _dismiss,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
