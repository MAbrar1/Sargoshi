// @summary Starred messages screen SCR-037 at /chats/starred: groups by chat and date, search, selection and bulk unstar with all states.
// SG:SCR-037 — Starred messages screen at /chats/starred.
// SG:ORG-03 — groups by chat and date, with search and bulk unstar.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_organisation.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_organisation_controller.dart';
import '../application/sg_organisation_providers.dart';
import 'chat_list_widgets.dart';

class SgStarredScreen extends ConsumerWidget {
  const SgStarredScreen({super.key, this.controller});

  final SgStarredController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (controller != null) return _StarredBody(controller: controller!);
    final l10n = SgLocalizations.of(context);
    final async = ref.watch(sgStarredControllerProvider);
    return async.when(
      loading: () => const _StarredScaffold(child: _StarredLoading()),
      error: (error, stack) => _StarredScaffold(
        child: SgChatStatePanel(
          key: const ValueKey('sg-starred-error'),
          title: l10n.starredError,
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _StarredScaffold(
            child: SgChatStatePanel(
              key: const ValueKey('sg-starred-permission'),
              title: l10n.starredPermission,
              icon: 'lock-key',
            ),
          );
        }
        return _StarredBody(controller: controller);
      },
    );
  }
}

class _StarredLoading extends StatelessWidget {
  const _StarredLoading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('sg-starred-loading'),
      padding: EdgeInsets.all(SgTokens.space[3]),
      child: const Column(
        children: [
          SgSkeleton(variant: SgSkeletonVariant.listRow),
          SgSkeleton(variant: SgSkeletonVariant.listRow),
          SgSkeleton(variant: SgSkeletonVariant.listRow),
        ],
      ),
    );
  }
}

class _StarredScaffold extends StatelessWidget {
  const _StarredScaffold({required this.child, this.actions});

  final Widget child;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return Scaffold(
      key: const ValueKey('sg-starred-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(l10n.starredTitle),
        actions: actions,
      ),
      body: SafeArea(child: child),
    );
  }
}

class _StarredBody extends StatelessWidget {
  const _StarredBody({required this.controller});

  final SgStarredController controller;

  Future<void> _unstar(BuildContext context) async {
    final l10n = SgLocalizations.of(context);
    final count = await controller.unstarSelected();
    if (!context.mounted) return;
    if (count > 0) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(l10n.starredBulkDone(count))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final status = controller.status;
        Widget child;
        if (status == SgOrgStatus.loading) {
          child = const _StarredLoading();
        } else if (status == SgOrgStatus.error) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-starred-error'),
            title: l10n.starredError,
            actionLabel: l10n.chatsRetry,
            onAction: () => unawaited(controller.refresh()),
          );
        } else if (status == SgOrgStatus.offline) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-starred-offline'),
            title: l10n.chatsOffline,
            icon: 'cloud-slash',
            actionLabel: l10n.chatsRetry,
            onAction: () => unawaited(controller.refresh()),
          );
        } else if (status == SgOrgStatus.permissionDenied) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-starred-permission'),
            title: l10n.chatsPermissionDenied,
            icon: 'lock-key',
          );
        } else if (controller.items.isEmpty) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-starred-empty'),
            title: l10n.starredEmptyTitle,
            body: l10n.starredEmptyBody,
            icon: 'star',
          );
        } else {
          final groups = controller.groups;
          final flat = <Object>[];
          for (final group in groups) {
            flat.add(group);
            flat.addAll(group.items);
          }
          child = Column(
            children: [
              Padding(
                padding: EdgeInsets.all(SgTokens.space[2]),
                child: SgTextField(
                  key: const ValueKey('sg-starred-search'),
                  controller: TextEditingController(text: controller.query),
                  hintText: l10n.starredSearchHint,
                  semanticLabel: l10n.starredSearchHint,
                  onChanged: controller.setQuery,
                ),
              ),
              if (controller.offlineBanner)
                Padding(
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  child: SgBanner(
                    key: const ValueKey('sg-starred-offline-banner'),
                    variant: SgBannerVariant.warning,
                    message: l10n.chatsOffline,
                    actionLabel: l10n.chatsRetry,
                    onAction: () => unawaited(controller.refresh()),
                  ),
                ),
              if (controller.permissionBanner)
                Padding(
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  child: SgBanner(
                    key: const ValueKey('sg-starred-permission-banner'),
                    variant: SgBannerVariant.warning,
                    message: l10n.chatsPermissionDenied,
                  ),
                ),
              Expanded(
                child: groups.isEmpty
                    ? SgChatStatePanel(
                        key: const ValueKey('sg-starred-no-results'),
                        title: l10n.starredNoResults,
                        icon: 'magnifying-glass',
                      )
                    : ListView.builder(
                        key: const ValueKey('sg-starred-list'),
                        padding: EdgeInsets.all(SgTokens.space[2]),
                        itemCount: flat.length,
                        itemBuilder: (context, index) {
                          final entry = flat[index];
                          if (entry is SgStarredGroup) {
                            final date = MaterialLocalizations.of(context)
                                .formatMediumDate(
                                  DateTime.fromMillisecondsSinceEpoch(
                                    entry.dayMs,
                                  ),
                                );
                            return Padding(
                              key: ValueKey('sg-starred-group-${entry.chatId}'),
                              padding: EdgeInsets.only(
                                top: index == 0 ? 0 : SgTokens.space[2],
                                bottom: SgTokens.space[1],
                              ),
                              child: SgBidiText(
                                '${entry.chatTitle} · $date',
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: theme.text2,
                                      fontWeight: FontWeight.w600,
                                    ),
                                direction: Directionality.of(context),
                              ),
                            );
                          }
                          final item = entry as SgStarredItem;
                          final messageId = item.messageId;
                          final selected = controller.selected.contains(
                            messageId,
                          );
                          return SgPressable(
                            key: ValueKey('sg-starred-item-$messageId'),
                            semanticLabel: l10n.starredToggleSelect,
                            onTap: () {
                              if (controller.selecting) {
                                controller.toggleSelected(messageId);
                              }
                            },
                            borderRadius: BorderRadius.circular(
                              SgTokens.radius['button']!,
                            ),
                            builder: (context, state) => Container(
                              constraints: BoxConstraints(
                                minHeight: SgTokens.target.min,
                              ),
                              padding: EdgeInsets.all(SgTokens.space[2]),
                              decoration: BoxDecoration(
                                color: selected ? theme.s2 : theme.s1,
                                borderRadius: BorderRadius.circular(
                                  SgTokens.radius['button']!,
                                ),
                                border: Border.all(color: theme.line),
                              ),
                              child: Row(
                                children: [
                                  SgIcon(
                                    'star',
                                    size: SgTokens.space[5],
                                    color: theme.accentFill,
                                    style: controller.selecting && selected
                                        ? SgIconStyle.fill
                                        : SgIconStyle.regular,
                                  ),
                                  SizedBox(width: SgTokens.space[2]),
                                  Expanded(
                                    child: SgBidiText(
                                      item.body,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      direction: Directionality.of(context),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(color: theme.text),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              if (controller.selecting)
                Container(
                  key: const ValueKey('sg-starred-bulk-bar'),
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  decoration: BoxDecoration(
                    color: theme.s1,
                    border: Border(top: BorderSide(color: theme.line)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: SgGhostButton(
                          key: const ValueKey('sg-starred-select-all'),
                          label: l10n.starredSelectAll,
                          onPressed: controller.selectAllVisible,
                        ),
                      ),
                      SizedBox(width: SgTokens.space[2]),
                      Expanded(
                        child: SgPrimaryButton(
                          key: const ValueKey('sg-starred-bulk-unstar'),
                          label: l10n.starredUnstarSelected(
                            controller.selected.length,
                          ),
                          icon: 'star',
                          onPressed: controller.selected.isEmpty ||
                                  controller.busy
                              ? null
                              : () => unawaited(_unstar(context)),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        }
        return _StarredScaffold(
          actions: [
            if (status == SgOrgStatus.ready)
              SgIconButton(
                key: const ValueKey('sg-starred-select-toggle'),
                icon: 'list-checks',
                variant: SgIconButtonVariant.toggle,
                selected: controller.selecting,
                semanticLabel: l10n.starredSelectAction,
                onPressed: controller.toggleSelecting,
              ),
          ],
          child: child,
        );
      },
    );
  }
}
