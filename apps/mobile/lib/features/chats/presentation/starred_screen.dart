// @summary Starred messages screen SCR-037 at /chats/starred: groups stars by chat and date with as-you-type search and bulk unstar.
// SG:SCR-037 — starred messages screen at /chats/starred.
// SG:ORG-03 — groups by chat and date, search and bulk unstar actions.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_organisation_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_messaging_providers.dart';
import '../application/sg_organisation_controller.dart';
import 'chat_list_widgets.dart';
import 'org_shared.dart';

class SgStarredScreen extends ConsumerStatefulWidget {
  const SgStarredScreen({super.key, this.controller});

  final SgOrganisationController? controller;

  @override
  ConsumerState<SgStarredScreen> createState() => _SgStarredScreenState();
}

class _SgStarredScreenState extends ConsumerState<SgStarredScreen> {
  final TextEditingController _search = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(SgOrganisationController controller, String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 150), () {
      unawaited(controller.setStarredQuery(value));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final explicit = widget.controller;
    if (explicit != null) {
      return _StarredBody(
        controller: explicit,
        search: _search,
        onSearch: (value) => _onSearch(explicit, value),
        onRetry: () => unawaited(explicit.loadStarred()),
      );
    }
    final async = ref.watch(sgOrganisationControllerProvider('starred'));
    return async.when(
      loading: () => SgOrgScaffold(
        screenKey: const ValueKey('sg-starred-screen'),
        title: l10n.starredTitle,
        child: const SgOrgLoading(),
      ),
      error: (error, stack) => SgOrgScaffold(
        screenKey: const ValueKey('sg-starred-screen'),
        title: l10n.starredTitle,
        child: SgChatStatePanel(
          title: l10n.orgError,
          actionLabel: l10n.chatsRetry,
          onAction: () => ref.invalidate(sgOrganisationControllerProvider('starred')),
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return SgOrgScaffold(
            screenKey: const ValueKey('sg-starred-screen'),
            title: l10n.starredTitle,
            child: SgChatStatePanel(
              title: l10n.chatsPermissionDenied,
              icon: 'lock-key',
            ),
          );
        }
        return _StarredBody(
          controller: controller,
          search: _search,
          onSearch: (value) => _onSearch(controller, value),
          onRetry: () =>
              ref.invalidate(sgOrganisationControllerProvider('starred')),
        );
      },
    );
  }
}

class _StarredBody extends StatelessWidget {
  const _StarredBody({
    required this.controller,
    required this.search,
    required this.onSearch,
    required this.onRetry,
  });

  final SgOrganisationController controller;
  final TextEditingController search;
  final ValueChanged<String> onSearch;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final groups = controller.starredGroups;
        final selectedCount = controller.starredSelected.length;
        return SgOrgScaffold(
          screenKey: const ValueKey('sg-starred-screen'),
          title: l10n.starredTitle,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.all(SgTokens.space[2]),
                child: SgTextField(
                  key: const ValueKey('sg-starred-search'),
                  controller: search,
                  hintText: l10n.starredSearchHint,
                  prefixIcon: 'magnifying-glass',
                  semanticLabel: l10n.starredSearchHint,
                  onChanged: onSearch,
                ),
              ),
              if (selectedCount > 0)
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: SgTokens.space[2],
                    vertical: SgTokens.space[1],
                  ),
                  child: Row(
                    key: const ValueKey('sg-starred-bulk-bar'),
                    children: [
                      Expanded(
                        child: SgBidiText(
                          l10n.starredSelectedCount(selectedCount),
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: theme.text2),
                        ),
                      ),
                      SgPrimaryButton(
                        key: const ValueKey('sg-starred-bulk-unstar'),
                        label: l10n.starredBulkUnstar,
                        icon: 'star',
                        onPressed: () =>
                            unawaited(controller.unstarSelected()),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: SgOrgStateContent(
                  status: controller.status,
                  onRetry: onRetry,
                  emptyTitle: controller.starredQuery.isEmpty
                      ? l10n.starredEmptyTitle
                      : l10n.starredNoResults,
                  emptyBody: l10n.starredEmptyBody,
                  emptyIcon: 'star',
                  readyBuilder: (context) => ListView(
                    key: const ValueKey('sg-starred-list'),
                    padding: EdgeInsets.symmetric(
                      horizontal: SgTokens.space[2],
                    ),
                    children: [
                      if (groups.isEmpty && controller.starredQuery.isNotEmpty)
                        SgOrgInlineEmpty(
                          title: l10n.starredNoResults,
                          message: l10n.starredEmptyBody,
                          icon: 'star',
                        ),
                      for (final chat in groups) ...[
                        Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: SgTokens.space[1],
                          ),
                          child: SgBidiText(
                            '${chat.chatTitle} · ${l10n.starredCount(chat.count)}',
                            key: ValueKey('sg-starred-chat-${chat.chatId}'),
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(color: theme.text),
                          ),
                        ),
                        for (final date in chat.groups) ...[
                          Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: SgTokens.space[1],
                            ),
                            child: SgBidiText(
                              date.dateKey,
                              key: ValueKey(
                                'sg-starred-date-${chat.chatId}-${date.dateKey}',
                              ),
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: theme.text2),
                            ),
                          ),
                          for (final entry in date.entries)
                            _StarredRow(
                              entry: entry,
                              selected: controller.starredSelected.contains(
                                entry.messageId,
                              ),
                              onSelect: () => controller
                                  .toggleStarredSelection(entry.messageId),
                              onUnstar: () => unawaited(
                                controller.setStarred(entry.messageId, false),
                              ),
                            ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StarredRow extends StatelessWidget {
  const _StarredRow({
    required this.entry,
    required this.selected,
    required this.onSelect,
    required this.onUnstar,
  });

  final SgStarredEntry entry;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onUnstar;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final l10n = SgLocalizations.of(context);
    return Container(
      key: ValueKey('sg-starred-row-${entry.messageId}'),
      margin: EdgeInsets.only(bottom: SgTokens.space[1]),
      padding: EdgeInsets.all(SgTokens.space[2]),
      decoration: BoxDecoration(
        color: selected ? theme.s2 : theme.s1,
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
        border: Border.all(color: selected ? theme.accentFill : theme.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SgPressable(
            key: ValueKey('sg-starred-select-${entry.messageId}'),
            onTap: onSelect,
            semanticLabel: l10n.starredSelect,
            semanticSelected: selected,
            minWidth: SgTokens.target.min,
            minHeight: SgTokens.target.min,
            builder: (context, state) => SgIcon(
              selected ? 'star' : 'circle-dashed',
              size: SgTokens.space[5],
              color: selected ? theme.accentFill : theme.text2,
            ),
          ),
          SizedBox(width: SgTokens.space[1]),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SgBidiText(
                  entry.body,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: theme.text),
                ),
                SizedBox(height: SgTokens.space[0]),
                SgBidiText(
                  entry.direction == 'outgoing'
                      ? l10n.starredFromYou
                      : l10n.starredFromChat(entry.chatTitle),
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: theme.text2),
                ),
              ],
            ),
          ),
          SgPressable(
            key: ValueKey('sg-starred-unstar-${entry.messageId}'),
            onTap: onUnstar,
            semanticLabel: l10n.starredUnstar,
            minWidth: SgTokens.target.min,
            minHeight: SgTokens.target.min,
            builder: (context, state) => SgIcon(
              'star',
              size: SgTokens.space[5],
              color: theme.warning,
            ),
          ),
        ],
      ),
    );
  }
}
