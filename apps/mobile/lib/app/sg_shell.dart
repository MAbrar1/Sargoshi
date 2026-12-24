// @summary Sargoshi shell screen: brand mark and surface card with tokens, Security centre entry and the ALR-24 Safe mode card with extras hidden.
// SG:ENG-03
// SG:ENG-04 — reads inherited tokens from the theme engine instead of hard-coded colours.
// SG:ENG-05 — brand mark draws from the bundled SVG logo kit through SgLogo.
// SG:SCR-155 — Security centre entry opens the alert list at /security.
// SG:ALR-24 — Safe mode card in the chat list with Export diagnostics and Restart normally actions.
// SG:PRF-07 — extras (the Upgrade button) are hidden while Safe mode is active.
// SG:STN-14 — the overflow menu carries the Advanced and About "Restart in Safe mode" action.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/generated/sargoshi_tokens.g.dart';
import '../core/theme/sg_theme.dart';
import '../data/sg_safe_mode.dart';
import '../data/sg_safe_mode_setting.dart';
import '../data/sg_database_providers.dart';
import '../l10n/generated/app_localizations.dart';
import '../platform/sg_platform_bridge.dart';
import '../shared/sg_buttons.dart';
import '../shared/sg_feedback.dart';
import '../shared/sg_icon.dart';
import '../shared/sg_logo.dart';
import '../superwall_setup.dart';

class SgShell extends ConsumerWidget {
  const SgShell({
    super.key,
    this.initialSafeMode = const SgSafeModeSnapshot.normal(),
  });

  final SgSafeModeSnapshot initialSafeMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sg = SgTheme.of(context);
    final l10n = Localizations.of<SgLocalizations>(context, SgLocalizations);
    final safeMode = ref.watch(sgSafeModeProvider);
    // The cached snapshot marks Safe mode on the very first frame; hydration
    // later replaces the shared notifier value.
    if (initialSafeMode.active && !safeMode.value.active) {
      safeMode.value = initialSafeMode;
    }
    final markSize = SgTokens.space[7];
    final accentSize = SgTokens.space[2];
    final gap = SgTokens.space[3];
    final cardRadius = SgTokens.radius['card']!;
    final padding = EdgeInsets.all(SgTokens.space[5]);
    return Scaffold(
      key: const Key('sg-shell-scaffold'),
      backgroundColor: sg.bg,
      appBar: AppBar(
        actions: [
          ValueListenableBuilder<SgSafeModeSnapshot>(
            valueListenable: safeMode,
            builder: (context, state, _) => state.active
                ? const SizedBox.shrink()
                : const SuperwallUpgradeButton(),
          ),
          if (l10n != null)
            IconButton(
              key: const Key('sg-shell-security-entry'),
              tooltip: l10n.securityCentreTitle,
              icon: SgIcon(
                'shield-check',
                semanticLabel: l10n.securityCentreTitle,
              ),
              onPressed: () => Navigator.of(context).pushNamed('/security'),
            ),
          if (l10n != null)
            PopupMenuButton<String>(
              key: const Key('sg-shell-overflow'),
              tooltip: l10n.groupAdvancedAndAbout,
              icon: SgIcon(
                'gear',
                semanticLabel: l10n.groupAdvancedAndAbout,
              ),
              onSelected: (value) async {
                if (value == 'restart-safe-mode') {
                  await sgRestartInSafeMode(
                    runtime: ref.read(sgDatabaseRuntimeProvider),
                    notifier: safeMode,
                  );
                }
              },
              itemBuilder: (context) => <PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  key: const Key('sg-stn14-restart-safe-mode'),
                  value: 'restart-safe-mode',
                  child: Text(l10n.stn14RestartInSafeMode),
                ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: DecoratedBox(
                  key: const Key('sg-shell-card'),
                  decoration: BoxDecoration(
                    color: sg.s1,
                    border: Border.all(color: sg.line),
                    borderRadius: BorderRadius.all(Radius.circular(cardRadius)),
                  ),
                  child: Padding(
                    padding: padding,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        KeyedSubtree(
                          key: const Key('sg-shell-mark'),
                          child: SgLogo(size: markSize),
                        ),
                        SizedBox(height: gap),
                        DecoratedBox(
                          key: const Key('sg-shell-accent'),
                          decoration: BoxDecoration(
                            color: sg.accentInk,
                            shape: BoxShape.circle,
                          ),
                          child: SizedBox.square(dimension: accentSize),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (l10n != null)
              ValueListenableBuilder<SgSafeModeSnapshot>(
                valueListenable: safeMode,
                builder: (context, state, _) => state.active
                    ? _SafeModeCard(l10n: l10n, notifier: safeMode)
                    : const SizedBox.shrink(),
              ),
          ],
        ),
      ),
    );
  }
}

class _SafeModeCard extends ConsumerWidget {
  const _SafeModeCard({required this.l10n, required this.notifier});

  final SgLocalizations l10n;
  final ValueNotifier<SgSafeModeSnapshot> notifier;

  Future<void> _restartNormally(BuildContext context, WidgetRef ref) async {
    await ref.read(sgPlatformBridgeProvider).clearCrashHistory();
    notifier.value = const SgSafeModeSnapshot.normal();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      key: const Key('sg-shell-safe-mode-card'),
      padding: EdgeInsets.all(SgTokens.space[4]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SgAlertCard(
            level: SgAlertLevel.notice,
            title: l10n.alr24Title,
            message: l10n.alr24Body,
            tall: true,
          ),
          SizedBox(height: SgTokens.space[2]),
          SgTonalButton(
            label: l10n.alr24ExportDiagnostics,
            icon: 'download-simple',
            onPressed: () => Navigator.of(context).pushNamed('/safe-mode'),
          ),
          SizedBox(height: SgTokens.space[2]),
          SgGhostButton(
            label: l10n.alr24RestartNormally,
            onPressed: () => _restartNormally(context, ref),
          ),
        ],
      ),
    );
  }
}
