// @summary Security centre alert list SCR-155 partial: reads persisted ALR-25 and other stored alerts from the encrypted database with loading, empty, error, RTL and token-based UI.
// SG:SCR-155 — Security centre alert list reads persisted alerts; full score and checkup cards arrive with P18-S06.
// SG:ALR-25 — shows the ALR-25 warning card with See what changed and Run backup check actions.
// SG:ALR-24 — shows the persisted Safe mode notice beside other stored alerts.
// SG:SCR-007 — entry opens app lock setup at /lock.
// SG:SCR-017 — entry opens the registration lock PIN screen at /security/reglock.
// SG:SCR-008 — entry opens the recovery key screen at /you/recovery.
// SG:SCR-018 — entry opens passkeys and security keys at /security/passkeys.
// SG:ACC-12 — entry opens trusted-device approvals at /you/devices.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../core/theme/sg_theme.dart';
import '../../data/sg_database_health.dart';
import '../../data/sg_database_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/sg_bidi_text.dart';
import '../../shared/sg_buttons.dart';
import '../../shared/sg_feedback.dart';
import '../../shared/sg_icon.dart';
import '../../features/repair/repair_screen.dart';

/// Loads the persisted alert rows. The default uses the database runtime.
typedef SgSecurityAlertLoader = Future<List<SgDatabaseAlert>> Function();

SgSecurityAlertLoader _runtimeLoader(WidgetRef ref) {
  final runtime = ref.read(sgDatabaseRuntimeProvider);
  if (runtime == null) return () async => const <SgDatabaseAlert>[];
  return runtime.allAlerts;
}

class SgSecurityCentreScreen extends ConsumerStatefulWidget {
  const SgSecurityCentreScreen({super.key, this.loader});

  final SgSecurityAlertLoader? loader;

  @override
  ConsumerState<SgSecurityCentreScreen> createState() =>
      _SgSecurityCentreScreenState();
}

class _SgSecurityCentreScreenState
    extends ConsumerState<SgSecurityCentreScreen> {
  late Future<List<SgDatabaseAlert>> _future;
  final Set<int> _expanded = <int>{};
  final Map<int, String> _backupResults = <int, String>{};
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<SgDatabaseAlert>> _load() {
    final loader = widget.loader ?? _runtimeLoader(ref);
    return loader();
  }

  Future<void> _retry() async {
    setState(() {
      _future = _load();
    });
    await _future.catchError((Object _) => const <SgDatabaseAlert>[]);
  }

  Future<void> _runBackupCheck(int alertId) async {
    if (_checking) return;
    setState(() => _checking = true);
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
      _checking = false;
      _backupResults[alertId] = (result?.ok ?? false)
          ? l10n.alr25BackupCheckOk
          : l10n.alr25BackupCheckFailed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    return Scaffold(
      key: const Key('sg-security-scaffold'),
      backgroundColor: sg.bg,
      appBar: AppBar(
        backgroundColor: sg.bg,
        foregroundColor: sg.text,
        title: SgBidiText(l10n.securityCentreTitle),
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: EdgeInsets.fromLTRB(
                SgTokens.space[4],
                SgTokens.space[4],
                SgTokens.space[4],
                0,
              ),
              child: Wrap(
                key: const Key('sg-security-lock-entries'),
                spacing: SgTokens.space[2],
                runSpacing: SgTokens.space[2],
                children: <Widget>[
                  SgTonalButton(
                    key: const Key('sg-security-app-lock-entry'),
                    label: l10n.securityAppLockEntry,
                    icon: 'lock-key',
                    onPressed: () => Navigator.of(context).pushNamed('/lock'),
                  ),
                  SgTonalButton(
                    key: const Key('sg-security-reglock-entry'),
                    label: l10n.securityReglockEntry,
                    icon: 'key',
                    onPressed: () =>
                        Navigator.of(context).pushNamed('/security/reglock'),
                  ),
                  SgTonalButton(
                    key: const Key('sg-security-passkeys-entry'),
                    label: l10n.securityPasskeysEntry,
                    icon: 'key',
                    onPressed: () =>
                        Navigator.of(context).pushNamed('/security/passkeys'),
                  ),
                  SgTonalButton(
                    key: const Key('sg-security-devices-entry'),
                    label: l10n.securityDevicesEntry,
                    icon: 'hard-drives',
                    onPressed: () => Navigator.of(context).pushNamed('/you/devices'),
                  ),
                  SgTonalButton(
                    key: const Key('sg-security-recovery-entry'),
                    label: l10n.securityRecoveryEntry,
                    icon: 'seal-check',
                    onPressed: () =>
                        Navigator.of(context).pushNamed('/you/recovery'),
                  ),
                  SgTonalButton(
                    key: const Key('sg-security-inactive-entry'),
                    label: l10n.stc13Label,
                    icon: 'clock-counter-clockwise',
                    onPressed: () =>
                        Navigator.of(context).pushNamed('/security/inactive'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<List<SgDatabaseAlert>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return Center(
                      key: const Key('sg-security-loading'),
                      child: Semantics(
                        label: l10n.securityCentreTitle,
                        child: SgBidiText(
                          l10n.securityCentreLoading,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: sg.text2),
                        ),
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return Center(
                      key: const Key('sg-security-error'),
                      child: Padding(
                        padding: EdgeInsets.all(SgTokens.space[5]),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SgBidiText(
                              l10n.securityCentreLoadFailed,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: sg.text),
                            ),
                            SizedBox(height: SgTokens.space[3]),
                            SgTonalButton(
                              label: l10n.actionRetry,
                              icon: 'clock-counter-clockwise',
                              onPressed: _retry,
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  final alerts = snapshot.data ?? const <SgDatabaseAlert>[];
                  if (alerts.isEmpty) {
                    return Center(
                      key: const Key('sg-security-empty'),
                      child: Padding(
                        padding: EdgeInsets.all(SgTokens.space[5]),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SgIcon(
                              'shield-check',
                              color: sg.accentInk,
                              semanticLabel: l10n.securityCentreTitle,
                            ),
                            SizedBox(height: SgTokens.space[3]),
                            SgBidiText(
                              l10n.securityCentreEmpty,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: sg.text2),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    key: const Key('sg-security-list'),
                    padding: EdgeInsets.all(SgTokens.space[4]),
                    itemCount: alerts.length,
                    separatorBuilder: (_, _) =>
                        SizedBox(height: SgTokens.space[3]),
                    itemBuilder: (context, index) => _AlertTile(
                      alert: alerts[index],
                      expanded: _expanded.contains(alerts[index].id),
                      backupResult: _backupResults[alerts[index].id],
                      checking: _checking,
                      onToggleChanged: () {
                        setState(() {
                          final id = alerts[index].id;
                          if (!_expanded.add(id)) _expanded.remove(id);
                        });
                      },
                      onRunBackupCheck: () => _runBackupCheck(alerts[index].id),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertTile extends StatelessWidget {
  const _AlertTile({
    required this.alert,
    required this.expanded,
    required this.backupResult,
    required this.checking,
    required this.onToggleChanged,
    required this.onRunBackupCheck,
  });

  final SgDatabaseAlert alert;
  final bool expanded;
  final String? backupResult;
  final bool checking;
  final VoidCallback onToggleChanged;
  final VoidCallback onRunBackupCheck;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    final title = switch (alert.alertId) {
      'ALR-25' => l10n.alr25Title,
      'ALR-24' => l10n.alr24Title,
      'ALR-01' => l10n.alr01Title,
      'ALR-03' => l10n.alr03Title,
      'ALR-04' => l10n.alr04Title,
      'ALR-07' => l10n.alr07Title,
      'inactivity_reminder' => l10n.alrInactiveTitle,
      _ => l10n.securityCentreGenericAlertTitle(alert.alertId),
    };
    final body = switch (alert.alertId) {
      'ALR-25' => l10n.alr25Body,
      'ALR-24' => l10n.alr24Body,
      'ALR-01' => l10n.alr01Body,
      'ALR-03' => l10n.alr03Body,
      'ALR-04' => l10n.alr04Body,
      'ALR-07' => l10n.alr07Body,
      'inactivity_reminder' => l10n.alrInactiveBody,
      _ => l10n.securityCentreGenericAlertBody,
    };
    final level = switch (alert.severity) {
      'critical' => SgAlertLevel.critical,
      'warning' => SgAlertLevel.warning,
      'notice' => SgAlertLevel.notice,
      _ => SgAlertLevel.info,
    };
    final detail = alert.detail;
    final time = DateTime.fromMillisecondsSinceEpoch(alert.createdAtMs)
        .toLocal()
        .toIso8601String();
    return Container(
      key: Key('sg-security-alert-${alert.alertId}'),
      padding: EdgeInsets.all(SgTokens.space[3]),
      decoration: BoxDecoration(
        color: sg.s1,
        border: Border.all(color: sg.line),
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SgAlertCard(
            level: level,
            title: title,
            message: body,
            tall: alert.alertId == 'ALR-25',
          ),
          SizedBox(height: SgTokens.space[2]),
          SgBidiText(
            l10n.securityAlertTime(time),
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: sg.text2),
          ),
          if (alert.alertId == 'ALR-25') ...[
            SizedBox(height: SgTokens.space[2]),
            SgTonalButton(
              label: l10n.alr25SeeWhatChanged,
              icon: 'list-checks',
              onPressed: onToggleChanged,
            ),
            if (expanded && detail != null) ...[
              SizedBox(height: SgTokens.space[2]),
              SgRepairDetailText(detail: detail),
            ],
            if (expanded && detail == null) ...[
              SizedBox(height: SgTokens.space[2]),
              SgBidiText(
                l10n.alr25Body,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: sg.text2),
              ),
            ],
            SizedBox(height: SgTokens.space[2]),
            SgPrimaryButton(
              label: l10n.alr25RunBackupCheck,
              icon: 'shield-check',
              loading: checking,
              onPressed: onRunBackupCheck,
            ),
            if (backupResult != null) ...[
              SizedBox(height: SgTokens.space[2]),
              Semantics(
                liveRegion: true,
                child: SgBidiText(
                  backupResult!,
                  key: const Key('sg-security-backup-result'),
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: sg.text),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
