// @summary Search widgets for P07A-S04: highlighted snippets, the in-chat search sheet (SCR-029) and the global search overlay (SCR-030) with loading, empty, error, offline, permission and recent-search states.
// SG:MSG-10 — instant as-you-type search results with highlights, recent searches and cross-script matching.
// SG:SCR-029 — in-chat search bottom sheet.
// SG:SCR-030 — global search overlay screen at /search.
// SG:SCR-046 — funnel button opens the advanced search filters overlay.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_search_repository.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_advanced_search_controller.dart';
import '../application/sg_messaging_providers.dart';
import '../application/sg_search_controller.dart';
import 'advanced_search_overlay.dart';

/// Text with highlighted query matches. SG:MSG-10
class SgHighlightedSnippet extends StatelessWidget {
  const SgHighlightedSnippet({
    super.key,
    required this.text,
    required this.ranges,
    required this.style,
  });

  final String text;
  final List<(int, int)> ranges;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    if (ranges.isEmpty) {
      return SgBidiText(
        text,
        style: style,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        direction: Directionality.of(context),
      );
    }
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final range in ranges) {
      final start = range.$1.clamp(0, text.length);
      final end = range.$2.clamp(start, text.length);
      if (start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, start)));
      }
      spans.add(
        TextSpan(
          text: text.substring(start, end),
          style: TextStyle(
            backgroundColor: theme.accentFill.withValues(
              alpha: SgTokens.opacity.pressed,
            ),
            color: theme.text,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      cursor = end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return Text.rich(
      TextSpan(style: style, children: spans),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textDirection: Directionality.of(context),
    );
  }
}

class _SgSearchBody extends StatefulWidget {
  const _SgSearchBody({
    required this.controller,
    required this.onOpen,
    required this.showChatTitle,
  });

  final SgSearchController controller;
  final void Function(SgSearchHit hit) onOpen;
  final bool showChatTitle;

  @override
  State<_SgSearchBody> createState() => _SgSearchBodyState();
}

class _SgSearchBodyState extends State<_SgSearchBody> {
  final TextEditingController _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _applyRecent(String query) async {
    _field.text = query;
    _field.selection = TextSelection.collapsed(offset: query.length);
    await widget.controller.onQueryChanged(query);
  }

  Future<void> _open(SgSearchHit hit) async {
    await widget.controller.recordOpened();
    if (!mounted) return;
    widget.onOpen(hit);
  }

  Widget _statePanel(
    BuildContext context,
    SgLocalizations l10n,
    String title,
    String key, {
    String? body,
    String? icon,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final theme = SgTheme.of(context);
    return Center(
      child: Padding(
        key: ValueKey(key),
        padding: EdgeInsets.all(SgTokens.space[4]),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SgIcon(
              icon ?? 'magnifying-glass',
              size: SgTokens.component.emptyIconDefault,
              color: theme.accentFill,
              style: SgIconStyle.duotone,
            ),
            SizedBox(height: SgTokens.space[2]),
            SgBidiText(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: theme.text),
              textAlign: TextAlign.center,
            ),
            if (body != null) ...[
              SizedBox(height: SgTokens.space[1]),
              SgBidiText(
                body,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: theme.text2),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: SgTokens.space[2]),
              SgTonalButton(
                key: ValueKey('$key-retry'),
                label: actionLabel,
                onPressed: onAction,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _recentList(
    BuildContext context,
    SgLocalizations l10n,
    SgSearchController controller,
  ) {
    final theme = SgTheme.of(context);
    if (controller.recent.isEmpty) {
      return _statePanel(
        context,
        l10n,
        l10n.searchStartTitle,
        'sg-search-start',
        body: l10n.searchStartBody,
      );
    }
    return ListView(
      key: const ValueKey('sg-search-recent'),
      padding: EdgeInsets.all(SgTokens.space[2]),
      children: [
        Row(
          children: [
            Expanded(
              child: SgBidiText(
                l10n.searchRecentTitle,
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(color: theme.text2),
              ),
            ),
            SgGhostButton(
              key: const ValueKey('sg-search-recent-clear'),
              label: l10n.searchRecentClear,
              onPressed: () => unawaited(controller.clearRecent()),
            ),
          ],
        ),
        for (final query in controller.recent)
          SgPressable(
            key: ValueKey('sg-search-recent-$query'),
            semanticLabel: query,
            onTap: () => unawaited(_applyRecent(query)),
            borderRadius: BorderRadius.circular(SgTokens.radius['button']!),
            builder: (context, state) {
              final pressed = state == SgPressableState.pressed;
              return Container(
                constraints: BoxConstraints(minHeight: SgTokens.target.min),
                padding: EdgeInsets.symmetric(horizontal: SgTokens.space[2]),
                decoration: BoxDecoration(
                  color: pressed ? theme.s2 : Colors.transparent,
                  borderRadius: BorderRadius.circular(
                    SgTokens.radius['button']!,
                  ),
                ),
                child: Row(
                  children: [
                    SgIcon(
                      'clock-counter-clockwise',
                      size: SgTokens.space[5],
                      color: theme.text2,
                    ),
                    SizedBox(width: SgTokens.space[2]),
                    Expanded(
                      child: SgBidiText(
                        query,
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: theme.text),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _results(
    BuildContext context,
    SgLocalizations l10n,
    SgSearchController controller,
  ) {
    final theme = SgTheme.of(context);
    final hits = controller.hits;
    return Column(
      key: const ValueKey('sg-search-results'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: SgTokens.space[3]),
          child: SgBidiText(
            l10n.searchResultCount(hits.length),
            key: const ValueKey('sg-search-count'),
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: theme.text2),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.all(SgTokens.space[2]),
            itemCount: hits.length,
            itemBuilder: (context, index) {
              final hit = hits[index];
              return SgPressable(
                key: ValueKey('sg-search-hit-${hit.messageId}'),
                semanticLabel: hit.snippet,
                onTap: () => unawaited(_open(hit)),
                borderRadius: BorderRadius.circular(
                  SgTokens.radius['button']!,
                ),
                builder: (context, state) {
                  final pressed = state == SgPressableState.pressed;
                  return Container(
                    constraints: BoxConstraints(minHeight: SgTokens.target.min),
                    margin: EdgeInsets.only(bottom: SgTokens.space[1]),
                    padding: EdgeInsets.all(SgTokens.space[2]),
                    decoration: BoxDecoration(
                      color: pressed ? theme.s2 : theme.s1,
                      borderRadius: BorderRadius.circular(
                        SgTokens.radius['card']!,
                      ),
                      border: Border.all(color: theme.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.showChatTitle)
                          SgBidiText(
                            hit.displayChatTitle,
                            key: ValueKey('sg-search-chat-${hit.messageId}'),
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(color: theme.accentFill),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        SgHighlightedSnippet(
                          key: ValueKey('sg-search-snippet-${hit.messageId}'),
                          text: hit.snippet,
                          ranges: hit.ranges,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: theme.text),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        final status = controller.status;
        final showRecent =
            controller.query.trim().isEmpty &&
            (status == SgSearchStatus.empty ||
                status == SgSearchStatus.loading);
        Widget content;
        if (status == SgSearchStatus.error) {
          content = _statePanel(
            context,
            l10n,
            l10n.searchError,
            'sg-search-error',
            icon: 'shield-warning',
            actionLabel: l10n.searchRetry,
            onAction: () => unawaited(controller.retry()),
          );
        } else if (status == SgSearchStatus.offline) {
          content = _statePanel(
            context,
            l10n,
            l10n.searchOffline,
            'sg-search-offline',
            icon: 'cloud-slash',
            actionLabel: l10n.searchRetry,
            onAction: () => unawaited(controller.retry()),
          );
        } else if (status == SgSearchStatus.permissionDenied) {
          content = _statePanel(
            context,
            l10n,
            l10n.searchPermissionDenied,
            'sg-search-permission',
            icon: 'lock-key',
          );
        } else if (showRecent) {
          content = _recentList(context, l10n, controller);
        } else if (status == SgSearchStatus.loading) {
          content = Padding(
            key: const ValueKey('sg-search-loading'),
            padding: EdgeInsets.all(SgTokens.space[3]),
            child: Column(
              children: const [
                SgSkeleton(variant: SgSkeletonVariant.listRow),
                SgSkeleton(variant: SgSkeletonVariant.listRow),
                SgSkeleton(variant: SgSkeletonVariant.listRow),
              ],
            ),
          );
        } else if (status == SgSearchStatus.empty) {
          content = _statePanel(
            context,
            l10n,
            l10n.searchEmptyTitle,
            'sg-search-empty',
            body: l10n.searchEmptyBody,
          );
        } else {
          content = _results(context, l10n, controller);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                SgTokens.space[3],
                SgTokens.space[1],
                SgTokens.space[3],
                SgTokens.space[1],
              ),
              child: SgTextField(
                key: const ValueKey('sg-search-field'),
                controller: _field,
                hintText: l10n.searchHint,
                prefixIcon: 'magnifying-glass',
                semanticLabel: l10n.searchHint,
                onChanged: (value) =>
                    unawaited(controller.onQueryChanged(value)),
              ),
            ),
            Expanded(child: content),
          ],
        );
      },
    );
  }
}

/// Opens the in-chat search sheet SCR-029. SG:MSG-10 SG:SCR-029
Future<void> showSgChatSearchSheet(
  BuildContext context, {
  required SgSearchController controller,
  required void Function(SgSearchHit hit) onOpen,
}) async {
  final l10n = SgLocalizations.of(context);
  await controller.load();
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SizedBox(
      height: MediaQuery.of(sheetContext).size.height * 0.82,
      child: SgBottomSheet(
        title: l10n.chatSearchTitle,
        onClose: () => Navigator.of(sheetContext).pop(),
        closeLabel: l10n.chatMenuClose,
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * 0.65,
          child: _SgSearchBody(
            controller: controller,
            showChatTitle: false,
            onOpen: (hit) {
              Navigator.of(sheetContext).pop();
              onOpen(hit);
            },
          ),
        ),
      ),
    ),
  );
}

/// Global search overlay screen at /search. SG:MSG-10 SG:SCR-030
class SgGlobalSearchScreen extends ConsumerWidget {
  const SgGlobalSearchScreen({
    super.key,
    this.controller,
    this.onOpenChat,
    this.sheet = false,
    this.advancedController,
  });

  final SgSearchController? controller;
  final void Function(String chatId)? onOpenChat;
  final bool sheet;

  /// Optional injected advanced search controller for SCR-046. SG:MSG-22
  final SgAdvancedSearchController? advancedController;

  Future<void> _openAdvanced(BuildContext context, WidgetRef ref) async {
    var advanced = advancedController;
    if (advanced == null) {
      try {
        advanced = await ref.read(sgAdvancedSearchControllerProvider.future);
      } on Object {
        return;
      }
    }
    if (advanced == null || !context.mounted) return;
    await showSgAdvancedSearchOverlay(
      context,
      controller: advanced,
      onOpen: (hit) {
        final handler = onOpenChat;
        if (handler != null) {
          handler(hit.chatId);
        } else {
          Navigator.of(
            context,
          ).pushNamed('/chats/${Uri.encodeComponent(hit.chatId)}');
        }
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    Widget body;
    if (controller != null) {
      body = _SgSearchBody(
        controller: controller!,
        showChatTitle: true,
        onOpen: (hit) =>
            (onOpenChat ?? (id) => Navigator.of(context).pushNamed('/chats/${Uri.encodeComponent(id)}'))(hit.chatId),
      );
    } else {
      final async = ref.watch(sgGlobalSearchControllerProvider);
      body = async.when(
        loading: () => Padding(
          key: const ValueKey('sg-search-loading'),
          padding: EdgeInsets.all(SgTokens.space[3]),
          child: const Column(
            children: [
              SgSkeleton(variant: SgSkeletonVariant.listRow),
              SgSkeleton(variant: SgSkeletonVariant.listRow),
            ],
          ),
        ),
        error: (error, stack) => Center(
          child: SgTonalButton(
            key: const ValueKey('sg-search-retry'),
            label: l10n.searchRetry,
            onPressed: () => ref.invalidate(sgGlobalSearchControllerProvider),
          ),
        ),
        data: (controller) {
          if (controller == null) {
            return Center(
              child: Padding(
                key: const ValueKey('sg-search-permission'),
                padding: EdgeInsets.all(SgTokens.space[4]),
                child: SgBidiText(
                  l10n.searchPermissionDenied,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: theme.text),
                ),
              ),
            );
          }
          return _SgSearchBody(
            controller: controller,
            showChatTitle: true,
            onOpen: (hit) {
              final handler = onOpenChat;
              if (handler != null) {
                handler(hit.chatId);
              } else {
                Navigator.of(
                  context,
                ).pushNamed('/chats/${Uri.encodeComponent(hit.chatId)}');
              }
            },
          );
        },
      );
    }
    if (sheet) {
      return SgBottomSheet(
        title: l10n.searchGlobalTitle,
        onClose: () => Navigator.of(context).maybePop(),
        closeLabel: l10n.chatMenuClose,
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: body,
        ),
      );
    }
    return Scaffold(
      key: const ValueKey('sg-global-search-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(l10n.searchGlobalTitle),
        actions: [
          IconButton(
            key: const ValueKey('sg-search-advanced'),
            tooltip: l10n.advancedSearchOpen,
            onPressed: () => unawaited(_openAdvanced(context, ref)),
            icon: SgIcon(
              'funnel',
              size: SgTokens.space[5],
              color: theme.text,
              semanticLabel: l10n.advancedSearchOpen,
            ),
          ),
        ],
      ),
      body: SafeArea(child: body),
    );
  }
}
