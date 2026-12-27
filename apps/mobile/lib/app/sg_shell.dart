// @summary Sargoshi shell screen: brand mark, welcome/first-run card that opens the sign-up route, account identity entries, status chip, Security centre entry and the ALR-24 Safe mode card with extras hidden.
// SG:ENG-03
// SG:ENG-04 — reads inherited tokens from the theme engine instead of hard-coded colours.
// SG:ENG-05 — brand mark draws from the bundled SVG logo kit through SgLogo.
// SG:SCR-155 — Security centre entry opens the alert list at /security.
// SG:ALR-24 — Safe mode card in the chat list with Export diagnostics and Restart normally actions.
// SG:PRF-07 — extras (the Upgrade button) are hidden while Safe mode is active.
// SG:STN-14 — the overflow menu carries the Advanced and About "Restart in Safe mode" action.
// SG:SCR-015 — /you/profile entry from the home shell account card.
// SG:SCR-020 — /you/username entry from the home shell account card.
// SG:SCR-202 — /you/card entry from the home shell account card.
// SG:SCR-201 — status chip opens the status picker sheet.
// SG:ACC-01 — welcome/first-run card opens the sign-up route when no local account exists.
// SG:ACC-08 — long press on the avatar opens the multi-account switcher sheet.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/generated/sargoshi_tokens.g.dart';
import '../core/theme/sg_theme.dart';
import '../data/sg_database_providers.dart';
import '../data/sg_identity_store.dart';
import '../data/sg_safe_mode.dart';
import '../data/sg_safe_mode_setting.dart';
import '../features/profile/application/sg_profile_providers.dart';
import '../features/profile/presentation/account_switcher_sheet.dart';
import '../features/profile/presentation/sg_profile_widgets.dart';
import '../features/profile/presentation/status_picker_sheet.dart';
import '../l10n/generated/app_localizations.dart';
import '../platform/sg_platform_bridge.dart';
import '../shared/sg_bidi_text.dart';
import '../shared/sg_buttons.dart';
import '../shared/sg_feedback.dart';
import '../shared/sg_icon.dart';
import '../shared/sg_identity.dart';
import '../shared/sg_indicators.dart';
import '../shared/sg_logo.dart';
import '../shared/sg_status_chip.dart';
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
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: SgTokens.space[4],
                    vertical: SgTokens.space[3],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DecoratedBox(
                        key: const Key('sg-shell-card'),
                        decoration: BoxDecoration(
                          color: sg.s1,
                          border: Border.all(color: sg.line),
                          borderRadius: BorderRadius.all(
                            Radius.circular(cardRadius),
                          ),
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
                      SizedBox(height: SgTokens.space[4]),
                      const _ShellIdentitySection(),
                    ],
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

class _ShellIdentitySection extends ConsumerWidget {
  const _ShellIdentitySection();

  void _refresh(WidgetRef ref) {
    ref.invalidate(sgLocalAccountProvider);
    ref.invalidate(sgProfileProvider);
    ref.invalidate(sgStatusProvider);
  }

  Future<void> _openWelcome(BuildContext context, WidgetRef ref) async {
    await Navigator.of(context).pushNamed('/welcome');
    _refresh(ref);
  }

  Future<void> _openRoute(
    BuildContext context,
    WidgetRef ref,
    String route,
  ) async {
    await Navigator.of(context).pushNamed(route);
    _refresh(ref);
  }

  Future<void> _openStatus(BuildContext context, WidgetRef ref) async {
    await showSgStatusPicker(context);
    _refresh(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = Localizations.of<SgLocalizations>(context, SgLocalizations);
    if (l10n == null) return const SizedBox.shrink();
    final sg = SgTheme.of(context);
    final accountAsync = ref.watch(sgLocalAccountProvider);
    return accountAsync.when(
      loading: () => Container(
        key: const Key('sg-shell-account-loading'),
        padding: EdgeInsets.all(SgTokens.space[4]),
        decoration: BoxDecoration(
          color: sg.s1,
          border: Border.all(color: sg.line),
          borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
        ),
        child: const SgSkeleton(
          variant: SgSkeletonVariant.card,
          animate: false,
        ),
      ),
      error: (error, stackTrace) => Container(
        key: const Key('sg-shell-account-error'),
        padding: EdgeInsets.all(SgTokens.space[4]),
        decoration: BoxDecoration(
          color: sg.s1,
          border: Border.all(color: sg.line),
          borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SgBidiText(
              l10n.homeAccountError,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: sg.text,
              ),
            ),
            SizedBox(height: SgTokens.space[2]),
            SgTonalButton(
              key: const Key('sg-shell-account-retry'),
              label: l10n.commonRetry,
              icon: 'clock-counter-clockwise',
              onPressed: () => _refresh(ref),
            ),
          ],
        ),
      ),
      data: (account) {
        if (account == null) {
          return Container(
            key: const Key('sg-shell-welcome'),
            padding: EdgeInsets.all(SgTokens.space[4]),
            decoration: BoxDecoration(
              color: sg.s1,
              border: Border.all(color: sg.line),
              borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SgBidiText(
                  l10n.homeWelcomeTitle,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: sg.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: SgTokens.space[1]),
                SgBidiText(
                  l10n.homeWelcomeBody,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: sg.text2,
                  ),
                ),
                SizedBox(height: SgTokens.space[3]),
                SgPrimaryButton(
                  key: const Key('sg-shell-create-account'),
                  label: l10n.homeCreateAccount,
                  icon: 'user-circle',
                  onPressed: () => _openWelcome(context, ref),
                ),
              ],
            ),
          );
        }
        return _ShellAccountCard(
          account: account,
          onOpenProfile: () => _openRoute(context, ref, '/you/profile'),
          onOpenUsername: () => _openRoute(context, ref, '/you/username'),
          onOpenCard: () => _openRoute(context, ref, '/you/card'),
          onOpenStatus: () => _openStatus(context, ref),
          onOpenDataRequest: () =>
              _openRoute(context, ref, '/you/data-request'),
          onDeleteAccount: () => _openRoute(context, ref, '/you/delete'),
          onOpenInactive: () =>
              _openRoute(context, ref, '/security/inactive'),
        );
      },
    );
  }
}

class _ShellAccountCard extends ConsumerWidget {
  const _ShellAccountCard({
    required this.account,
    required this.onOpenProfile,
    required this.onOpenUsername,
    required this.onOpenCard,
    required this.onOpenStatus,
    required this.onOpenDataRequest,
    required this.onDeleteAccount,
    required this.onOpenInactive,
  });

  final SgLocalIdentity account;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenUsername;
  final VoidCallback onOpenCard;
  final VoidCallback onOpenStatus;
  final VoidCallback onOpenDataRequest;
  final VoidCallback onDeleteAccount;
  final VoidCallback onOpenInactive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = Localizations.of<SgLocalizations>(context, SgLocalizations);
    if (l10n == null) return const SizedBox.shrink();
    final sg = SgTheme.of(context);
    final profile = ref.watch(sgProfileProvider).asData?.value;
    final status = ref.watch(sgStatusProvider).asData?.value;
    final displayName = profile == null || profile.displayName.trim().isEmpty
        ? account.displayName
        : profile.displayName.trim();
    final photo = profile?.photo;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final active = status != null && status.isActiveAt(nowMs);
    final statusLabel = active
        ? (status.endAtMs == null
              ? status.text
              : '${status.text}, ${l10n.statusEndsAt(sgFormatTimestamp(context, status.endAtMs!))}')
        : l10n.homeStatusSet;
    return Container(
      key: const Key('sg-shell-account'),
      padding: EdgeInsets.all(SgTokens.space[4]),
      decoration: BoxDecoration(
        color: sg.s1,
        border: Border.all(color: sg.line),
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Semantics(
                button: true,
                label: l10n.accountSwitcherHint,
                onLongPress: () => showSgAccountSwitcher(context, ref),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onLongPress: () => showSgAccountSwitcher(context, ref),
                  child: SgAvatar(
                    key: const Key('sg-shell-account-avatar'),
                    name: displayName,
                    size: SgTokens.component.avatarSizes[3],
                    image: photo == null ? null : MemoryImage(photo),
                    semanticLabel: l10n.cardPhotoAlt,
                  ),
                ),
              ),
              SizedBox(width: SgTokens.space[3]),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SgBidiText(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: sg.text,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SgBidiText(
                      '@${account.username}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: sg.text2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: SgTokens.space[3]),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: SgStatusChip(
              key: const Key('sg-shell-status-chip'),
              text: active ? status.text : l10n.homeStatusSet,
              emoji: active ? status.emoji : '',
              endAtMs: active ? status.endAtMs : null,
              setAtMs: active ? status.setAtMs : null,
              nowMs: nowMs,
              variant: SgStatusChipVariant.picker,
              semanticLabel: statusLabel,
              onTap: onOpenStatus,
            ),
          ),
          SizedBox(height: SgTokens.space[3]),
          Wrap(
            spacing: SgTokens.space[2],
            runSpacing: SgTokens.space[2],
            children: <Widget>[
              SgTonalButton(
                key: const Key('sg-shell-profile-entry'),
                label: l10n.homeProfileEntry,
                icon: 'user-circle',
                onPressed: onOpenProfile,
              ),
              SgTonalButton(
                key: const Key('sg-shell-username-entry'),
                label: l10n.homeUsernameEntry,
                icon: 'pencil-simple',
                onPressed: onOpenUsername,
              ),
              SgTonalButton(
                key: const Key('sg-shell-card-entry'),
                label: l10n.homeCardEntry,
                icon: 'qr-code',
                onPressed: onOpenCard,
              ),
              SgTonalButton(
                key: const Key('sg-shell-data-request-entry'),
                label: l10n.sta08Label,
                icon: 'download-simple',
                onPressed: onOpenDataRequest,
              ),
              SgTonalButton(
                key: const Key('sg-shell-delete-account-entry'),
                label: l10n.sta09Label,
                icon: 'trash',
                onPressed: onDeleteAccount,
              ),
              SgTonalButton(
                key: const Key('sg-shell-inactive-entry'),
                label: l10n.stc13Label,
                icon: 'clock-counter-clockwise',
                onPressed: onOpenInactive,
              ),
            ],
          ),
          SizedBox(height: SgTokens.space[3]),
          _SecureSetupReminder(
            onOpenSetup: () => Navigator.of(context).pushNamed('/setup'),
          ),
        ],
      ),
    );
  }
}

/// Shows a secure setup reminder while the account has no app lock. SG:SCR-006
class _SecureSetupReminder extends ConsumerStatefulWidget {
  const _SecureSetupReminder({required this.onOpenSetup});

  final VoidCallback onOpenSetup;

  @override
  ConsumerState<_SecureSetupReminder> createState() =>
      _SecureSetupReminderState();
}

class _SecureSetupReminderState extends ConsumerState<_SecureSetupReminder> {
  String? _mode;

  @override
  void initState() {
    super.initState();
    () async {
      try {
        final mode = await ref
            .read(sgPlatformBridgeProvider)
            .readSetting(SgSettingKeys.appLockMode);
        if (mounted) setState(() => _mode = mode ?? 'off');
      } on Object {
        // Hide the reminder when settings cannot be read.
      }
    }();
  }

  @override
  Widget build(BuildContext context) {
    if (_mode != 'off') return const SizedBox.shrink();
    final l10n = SgLocalizations.of(context);
    return SgAlertCard(
      key: const Key('sg-shell-setup-reminder'),
      level: SgAlertLevel.notice,
      title: l10n.shellFinishSetupTitle,
      message: l10n.shellFinishSetupBody,
      actionLabel: l10n.shellFinishSetupAction,
      onAction: widget.onOpenSetup,
      tall: true,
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
