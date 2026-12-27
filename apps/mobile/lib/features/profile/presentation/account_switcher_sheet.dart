// @summary Multi-account switcher sheet SCR-019: lists local accounts with colour rings and lock badges, shows loading, empty and error states, and switches the active account.
// SG:ACC-08 — account switcher with per-account colour ring, separate notification channel and lock settings.
// SG:SCR-019 — multi-account switcher sheet.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_identity_store.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../platform/sg_notification_channels.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_identity.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_pressable.dart';
import '../../profile/application/sg_profile_providers.dart';

/// Opens the account switcher. State stays in the sheet so loading and error
/// states stay inside the sheet. SG:ACC-08 SG:SCR-019
Future<void> showSgAccountSwitcher(BuildContext context, WidgetRef ref) async {
  final l10n = SgLocalizations.of(context);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => _AccountSwitcherHost(
      onSelect: (account) async {
        Navigator.of(sheetContext).pop();
        final store = ref.read(sgAccountsStoreProvider);
        if (store == null) return;
        try {
          await store.switchAccount(account.accountId);
          await ref
              .read(sgNotificationChannelsProvider)
              .ensureAccountChannel(
                channelId: sgAccountNotificationChannelId(account.accountId),
                accountName: account.displayName,
                description: l10n.notificationChannelDescription,
              );
        } on Object {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: SgBidiText(l10n.accountSwitcherLoadError)),
            );
          }
        }
      },
      onAdd: () {
        Navigator.of(sheetContext).pop();
        Navigator.of(context).pushNamed('/signup');
      },
    ),
  );
}

class _AccountSwitcherHost extends ConsumerWidget {
  const _AccountSwitcherHost({required this.onSelect, required this.onAdd});

  final Future<void> Function(SgLocalIdentity account) onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = SgLocalizations.of(context);
    final accounts = ref.watch(sgAccountsProvider);
    final active = ref.watch(sgLocalAccountProvider).asData?.value;
    return SafeArea(
      child: switch (accounts) {
        AsyncData(:final value) => SgAccountSwitcherSheet(
          accounts: value,
          activeAccountId: active?.accountId,
          onSelect: (account) => unawaited(onSelect(account)),
          onAdd: onAdd,
        ),
        AsyncError() => Padding(
          padding: EdgeInsets.all(SgTokens.space[4]),
          child: Column(
            key: const Key('sg-account-switcher-error'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SgBidiText(
                l10n.accountSwitcherTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              SizedBox(height: SgTokens.space[2]),
              SgBidiText(l10n.accountSwitcherLoadError),
              SizedBox(height: SgTokens.space[3]),
              SgTonalButton(
                key: const Key('sg-account-switcher-retry'),
                label: l10n.commonRetry,
                icon: 'clock-counter-clockwise',
                onPressed: () => ref.invalidate(sgAccountsProvider),
              ),
            ],
          ),
        ),
        _ => Padding(
          key: const Key('sg-account-switcher-loading'),
          padding: EdgeInsets.all(SgTokens.space[4]),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SgSkeleton(variant: SgSkeletonVariant.card, animate: false),
              SizedBox(height: 12),
              SgSkeleton(variant: SgSkeletonVariant.listRow, animate: false),
            ],
          ),
        ),
      },
    );
  }
}

/// Presentational account switcher sheet used by tests and goldens.
/// SG:ACC-08 SG:SCR-019
class SgAccountSwitcherSheet extends StatelessWidget {
  const SgAccountSwitcherSheet({
    super.key,
    required this.accounts,
    required this.activeAccountId,
    required this.onSelect,
    this.onAdd,
  });

  final List<SgLocalIdentity> accounts;
  final String? activeAccountId;
  final ValueChanged<SgLocalIdentity> onSelect;
  final VoidCallback? onAdd;

  Color _ringColor(BuildContext context, String ringId) {
    final themeId = SgThemeScope.of(context).themeId;
    final accent = SgTokens.accents[ringId];
    return accent?.byTheme[themeId] ?? SgTheme.of(context).accentFill;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      key: const Key('sg-account-switcher-sheet'),
      padding: EdgeInsets.fromLTRB(
        SgTokens.space[4],
        SgTokens.space[4],
        SgTokens.space[4],
        SgTokens.space[4],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SgBidiText(
            l10n.accountSwitcherTitle,
            style: textTheme.titleMedium?.copyWith(
              color: sg.text,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: SgTokens.space[1]),
          SgBidiText(
            l10n.accountSwitcherHint,
            style: textTheme.bodySmall?.copyWith(color: sg.text2),
          ),
          SizedBox(height: SgTokens.space[3]),
          if (accounts.isEmpty)
            SgBidiText(
              l10n.accountSwitcherEmpty,
              key: const Key('sg-account-switcher-empty'),
              style: textTheme.bodyMedium?.copyWith(color: sg.text2),
            )
          else
            for (final account in accounts) ...<Widget>[
              Semantics(
                selected: account.accountId == activeAccountId,
                button: true,
                label: account.accountId == activeAccountId
                    ? l10n.accountSwitcherSelected(account.displayName)
                    : account.displayName,
                child: SgPressable(
                  key: Key('sg-account-switch-${account.username}'),
                  onTap: () => onSelect(account),
                  borderRadius: BorderRadius.circular(
                    SgTokens.radius['card']!,
                  ),
                  builder: (context, state) => Container(
                    padding: EdgeInsets.all(SgTokens.space[3]),
                    margin: EdgeInsets.only(bottom: SgTokens.space[2]),
                    decoration: BoxDecoration(
                      color: sg.s1,
                      border: Border.all(
                        color: account.accountId == activeAccountId
                            ? sg.accentInk
                            : sg.line,
                      ),
                      borderRadius: BorderRadius.circular(
                        SgTokens.radius['card']!,
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Container(
                          key: Key('sg-account-ring-${account.username}'),
                          padding: EdgeInsets.all(SgTokens.space[1] / 2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _ringColor(context, account.colorRing),
                              width: SgTokens.component.focusRingWidth,
                            ),
                          ),
                          child: SgAvatar(
                            name: account.displayName,
                            size: SgTokens.component.avatarSizes[2],
                          ),
                        ),
                        SizedBox(width: SgTokens.space[3]),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              SgBidiText(
                                account.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleSmall?.copyWith(
                                  color: sg.text,
                                ),
                              ),
                              SgBidiText(
                                '@${account.username}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: sg.text2,
                                ),
                              ),
                              if (account.lockMode != 'off')
                                SgBidiText(
                                  l10n.accountSwitcherLocked,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: sg.accentInk,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (account.accountId == activeAccountId)
                          SgIcon('seal-check', color: sg.accentInk),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          if (onAdd != null) ...<Widget>[
            SizedBox(height: SgTokens.space[2]),
            SgTonalButton(
              key: const Key('sg-account-switcher-add'),
              label: l10n.accountSwitcherAdd,
              icon: 'user-circle',
              onPressed: onAdd,
            ),
          ],
        ],
      ),
    );
  }
}
