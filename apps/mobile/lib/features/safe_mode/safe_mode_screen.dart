// @summary Safe mode screen SCR-184 at route /safe-mode: explains Safe mode, lists crash count and database status, exports redacted diagnostics and restarts normally.
// SG:SCR-184 — Safe mode screen SCR-184 at /safe-mode with tokens, RTL, 200% text and screen-reader labels.
// SG:PRF-07 — extras stay off and the redacted diagnostics bundle can be generated here.
// SG:ALR-24 — actions Export diagnostics and Restart normally clear the crash history.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/logging/sg_log.dart';
import '../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../core/theme/sg_theme.dart';
import '../../data/sg_database_providers.dart';
import '../../data/sg_database_runtime.dart';
import '../../data/sg_safe_mode.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../platform/sg_platform_bridge.dart';
import '../../shared/sg_bidi_text.dart';
import '../../shared/sg_buttons.dart';
import '../../shared/sg_feedback.dart';
import '../../shared/sg_icon.dart';

class SgSafeModeScreen extends ConsumerStatefulWidget {
  const SgSafeModeScreen({super.key});

  @override
  ConsumerState<SgSafeModeScreen> createState() => _SgSafeModeScreenState();
}

class _SgSafeModeScreenState extends ConsumerState<SgSafeModeScreen> {
  String? _diagnostics;
  int _diagnosticsBytes = 0;
  bool _exportFailed = false;
  bool _restarted = false;
  bool _busy = false;

  Future<void> _exportDiagnostics() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final notifier = ref.read(sgSafeModeProvider);
      final repairState = ref.read(sgRepairStateProvider).value;
      final bundle = sgBuildDiagnosticsBundle(
        state: notifier.value,
        repairState: repairState,
        logs: SgLog.recent(limit: 100),
        appVersion: '0.1.0',
        nowMs: DateTime.now().millisecondsSinceEpoch,
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _diagnostics = bundle;
        _diagnosticsBytes = bundle.length;
        _exportFailed = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _exportFailed = true;
      });
    }
  }

  Future<void> _restartNormally() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(sgPlatformBridgeProvider).clearCrashHistory();
      final notifier = ref.read(sgSafeModeProvider);
      notifier.value = const SgSafeModeSnapshot.normal();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _restarted = true;
      });
      final navigator = Navigator.of(context);
      if (navigator.canPop()) navigator.maybePop();
    } on Object {
      if (!mounted) return;
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    final notifier = ref.watch(sgSafeModeProvider);
    final repairState = ref.watch(sgRepairStateProvider);
    return Scaffold(
      key: const Key('sg-safe-mode-scaffold'),
      backgroundColor: sg.bg,
      appBar: AppBar(
        backgroundColor: sg.bg,
        foregroundColor: sg.text,
        title: SgBidiText(l10n.safeModeScreenTitle),
      ),
      body: SafeArea(
        child: ValueListenableBuilder<SgSafeModeSnapshot>(
          valueListenable: notifier,
          builder: (context, state, _) {
            final repair = repairState.value;
            return SingleChildScrollView(
              padding: EdgeInsets.all(SgTokens.space[5]),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SgAlertCard(
                    key: const Key('sg-safe-mode-card'),
                    level: SgAlertLevel.notice,
                    title: l10n.safeModeScreenTitle,
                    message: l10n.safeModeDescription,
                    tall: true,
                  ),
                  SizedBox(height: SgTokens.space[4]),
                  SgBidiText(
                    l10n.safeModeCrashes(state.recentCrashes),
                    key: const Key('sg-safe-mode-crashes'),
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: sg.text),
                  ),
                  SizedBox(height: SgTokens.space[2]),
                  Row(
                    children: [
                      SgIcon(
                        repair.phase == SgRepairPhase.failed
                            ? 'shield-warning'
                            : 'shield-check',
                        color: repair.phase == SgRepairPhase.failed
                            ? sg.danger
                            : sg.accentInk,
                        semanticLabel: l10n.safeModeScreenTitle,
                      ),
                      SizedBox(width: SgTokens.space[2]),
                      Expanded(
                        child: SgBidiText(
                          repair.phase == SgRepairPhase.failed
                              ? l10n.safeModeDatabaseFailed
                              : l10n.safeModeDatabaseOk,
                          style: Theme.of(
                            context,
                          ).textTheme.bodyMedium?.copyWith(color: sg.text2),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: SgTokens.space[4]),
                  SgPrimaryButton(
                    key: const Key('sg-safe-mode-export'),
                    label: l10n.alr24ExportDiagnostics,
                    icon: 'download-simple',
                    loading: _busy,
                    onPressed: _exportDiagnostics,
                  ),
                  SizedBox(height: SgTokens.space[2]),
                  SgTonalButton(
                    key: const Key('sg-safe-mode-restart'),
                    label: l10n.alr24RestartNormally,
                    icon: 'clock-counter-clockwise',
                    onPressed: _restartNormally,
                  ),
                  if (_restarted) ...[
                    SizedBox(height: SgTokens.space[3]),
                    Semantics(
                      liveRegion: true,
                      child: SgBidiText(
                        l10n.safeModeRestartDone,
                        key: const Key('sg-safe-mode-restarted'),
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: sg.text),
                      ),
                    ),
                  ],
                  if (_exportFailed) ...[
                    SizedBox(height: SgTokens.space[3]),
                    Semantics(
                      liveRegion: true,
                      child: SgBidiText(
                        l10n.safeModeDiagnosticsFailed,
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: sg.danger),
                      ),
                    ),
                  ],
                  if (_diagnostics != null) ...[
                    SizedBox(height: SgTokens.space[4]),
                    Semantics(
                      liveRegion: true,
                      child: SgBidiText(
                        l10n.safeModeDiagnosticsReady(_diagnosticsBytes),
                        key: const Key('sg-safe-mode-diagnostics-ready'),
                        style: Theme.of(
                          context,
                        ).textTheme.titleSmall?.copyWith(color: sg.text),
                      ),
                    ),
                    SizedBox(height: SgTokens.space[2]),
                    Container(
                      key: const Key('sg-safe-mode-diagnostics'),
                      padding: EdgeInsets.all(SgTokens.space[3]),
                      decoration: BoxDecoration(
                        color: sg.s1,
                        border: Border.all(color: sg.line),
                        borderRadius: BorderRadius.circular(
                          SgTokens.radius['card']!,
                        ),
                      ),
                      child: SelectableText(
                        _diagnostics!,
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: sg.text2),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
