// @summary Database repair progress screen SCR-185 at route /repair: shows the current repair step, progress bar, result details and retry action.
// SG:SCR-185 — screen SCR-185 "Database repair progress" on route /repair, built with tokens, RTL and screen-reader labels.
// SG:PRF-05 — listens to the repair runtime and shows restoring-from-backup or rebuilding progress.
// SG:ALR-25 — shows what changed after a repair and offers a backup check result.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../core/theme/sg_theme.dart';
import '../../data/sg_database_health.dart';
import '../../data/sg_database_providers.dart';
import '../../data/sg_database_runtime.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/sg_bidi_text.dart';
import '../../shared/sg_buttons.dart';
import '../../shared/sg_icon.dart';
import '../../shared/sg_indicators.dart';

class SgRepairScreen extends ConsumerWidget {
  const SgRepairScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    final stateListenable = ref.watch(sgRepairStateProvider);
    return Scaffold(
      key: const Key('sg-repair-scaffold'),
      backgroundColor: sg.bg,
      appBar: AppBar(
        backgroundColor: sg.bg,
        foregroundColor: sg.text,
        title: SgBidiText(l10n.repairScreenTitle),
      ),
      body: SafeArea(
        child: ValueListenableBuilder<SgRepairState>(
          valueListenable: stateListenable,
          builder: (context, state, _) {
            final percent = (state.progress.clamp(0.0, 1.0) * 100).round();
            final headline = _headline(l10n, state);
            final stepLabel = _stepLabel(l10n, state.step);
            return SingleChildScrollView(
              padding: EdgeInsets.all(SgTokens.space[5]),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    liveRegion: true,
                    label: '${l10n.repairScreenTitle}: $headline',
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SgIcon(
                          'shield-warning',
                          color: state.phase == SgRepairPhase.failed
                              ? sg.danger
                              : sg.accentInk,
                          semanticLabel: l10n.repairScreenTitle,
                        ),
                        SizedBox(width: SgTokens.space[3]),
                        Expanded(
                          child: SgBidiText(
                            headline,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(color: sg.text),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: SgTokens.space[4]),
                  SgProgress(
                    key: const Key('sg-repair-progress'),
                    value: state.progress,
                    semanticLabel: l10n.repairPercent(percent),
                  ),
                  SizedBox(height: SgTokens.space[2]),
                  SgBidiText(
                    l10n.repairPercent(percent),
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: sg.text2),
                  ),
                  if (state.phase == SgRepairPhase.repairing ||
                      state.phase == SgRepairPhase.checking) ...[
                    SizedBox(height: SgTokens.space[2]),
                    SgBidiText(
                      stepLabel,
                      key: const Key('sg-repair-step'),
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: sg.text),
                    ),
                  ],
                  if (state.report != null)
                    _RepairDetail(report: state.report!),
                  SizedBox(height: SgTokens.space[5]),
                  if (state.phase == SgRepairPhase.failed)
                    SgTonalButton(
                      label: l10n.repairRetryButton,
                      icon: 'clock-counter-clockwise',
                      onPressed: () {
                        ref.read(sgDatabaseRuntimeProvider)?.runNow();
                      },
                    )
                  else if (!state.isRepairing &&
                      state.phase != SgRepairPhase.checking)
                    SgPrimaryButton(
                      label: l10n.repairDoneButton,
                      icon: 'seal-check',
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  String _headline(SgLocalizations l10n, SgRepairState state) {
    return switch (state.phase) {
      SgRepairPhase.idle => l10n.repairIdle,
      SgRepairPhase.checking => l10n.repairChecking,
      SgRepairPhase.healthy => l10n.repairHealthy,
      SgRepairPhase.repairing => _stepLabel(l10n, state.step),
      SgRepairPhase.repaired =>
        (state.report?.recoveredFromBackup ?? false)
            ? l10n.repairRepairedFromBackup
            : l10n.repairRebuiltEmpty,
      SgRepairPhase.failed => l10n.repairFailed,
    };
  }

  String _stepLabel(SgLocalizations l10n, SgRepairStep step) {
    return switch (step) {
      SgRepairStep.detect => l10n.repairStepDetect,
      SgRepairStep.findBackup => l10n.repairStepFindBackup,
      SgRepairStep.verifyBackup => l10n.repairStepVerifyBackup,
      SgRepairStep.restoreBackup => l10n.repairStepRestoreBackup,
      SgRepairStep.rebuild => l10n.repairStepRebuild,
      SgRepairStep.verify => l10n.repairStepVerify,
      SgRepairStep.record => l10n.repairStepRecord,
      SgRepairStep.done => l10n.repairStepDone,
    };
  }
}

/// Shared "what changed" detail block used by the repair screen and alert sheet.
class SgRepairDetailText extends StatelessWidget {
  const SgRepairDetailText({super.key, required this.detail});

  final SgRepairDetail detail;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    final textStyle = Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: sg.text2);
    final stamp = detail.snapshotAtMs ?? detail.completedAtMs;
    final time = DateTime.fromMillisecondsSinceEpoch(stamp).toLocal();
    return Column(
      key: const Key('sg-repair-detail'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (detail.snapshotAtMs != null)
          SgBidiText(
            l10n.repairDetailSnapshot(time.toIso8601String()),
            style: textStyle,
          ),
        if (detail.snapshotAtMs != null) SizedBox(height: SgTokens.space[1]),
        SgBidiText(
          l10n.repairDetailCounts(
            detail.chats,
            detail.messages,
            detail.outbox,
          ),
          style: textStyle,
        ),
        if (detail.quarantinedFileName != null) ...[
          SizedBox(height: SgTokens.space[1]),
          SgBidiText(
            l10n.repairDetailQuarantine(detail.quarantinedFileName!),
            style: textStyle,
          ),
        ],
      ],
    );
  }
}

class _RepairDetail extends StatelessWidget {
  const _RepairDetail({required this.report});

  final SgRepairReport report;

  @override
  Widget build(BuildContext context) {
    final sg = SgTheme.of(context);
    return Container(
      margin: EdgeInsets.only(top: SgTokens.space[4]),
      padding: EdgeInsets.all(SgTokens.space[4]),
      decoration: BoxDecoration(
        color: sg.s1,
        border: Border.all(color: sg.line),
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SgBidiText(
            SgLocalizations.of(context).alr25Title,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(color: sg.text),
          ),
          SizedBox(height: SgTokens.space[2]),
          if (report.source == SgRepairSource.backup)
            SgRepairDetailText(detail: report.detail)
          else
            SgBidiText(
              SgLocalizations.of(context).repairRebuiltEmpty,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: sg.text2),
            ),
        ],
      ),
    );
  }
}
