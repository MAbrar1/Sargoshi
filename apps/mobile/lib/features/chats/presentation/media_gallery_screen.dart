// @summary Chat media gallery screen SCR-032 at /chats/{chatId}/media: kind filters and attachment items with all states.
// SG:SCR-032 — Chat media gallery at /chats/{chatId}/media.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_organisation.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../application/sg_organisation_controller.dart';
import '../application/sg_organisation_providers.dart';
import 'chat_list_widgets.dart';
import 'organisation_widgets.dart';

class SgMediaGalleryScreen extends ConsumerWidget {
  const SgMediaGalleryScreen({
    super.key,
    required this.chatId,
    this.controller,
  });

  final String chatId;
  final SgMediaGalleryController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (controller != null) {
      return _MediaBody(controller: controller!);
    }
    final async = ref.watch(sgMediaGalleryControllerProvider(chatId));
    return async.when(
      loading: () => const _MediaScaffold(child: _MediaLoading()),
      error: (error, stack) => _MediaScaffold(
        child: SgChatStatePanel(
          key: const ValueKey('sg-media-error'),
          title: SgLocalizations.of(context).mediaError,
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _MediaScaffold(
            child: SgChatStatePanel(
              key: const ValueKey('sg-media-permission'),
              title: SgLocalizations.of(context).chatsPermissionDenied,
              icon: 'lock-key',
            ),
          );
        }
        return _MediaBody(controller: controller);
      },
    );
  }
}

class _MediaLoading extends StatelessWidget {
  const _MediaLoading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('sg-media-loading'),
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

class _MediaScaffold extends StatelessWidget {
  const _MediaScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return Scaffold(
      key: const ValueKey('sg-media-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(l10n.mediaTitle),
      ),
      body: SafeArea(child: child),
    );
  }
}

class _MediaBody extends StatelessWidget {
  const _MediaBody({required this.controller});

  final SgMediaGalleryController controller;

  String _detail(SgLocalizations l10n, SgMediaItem item) {
    final parts = <String>[];
    if (item.durationMs != null && item.durationMs! > 0) {
      final seconds = item.durationMs! ~/ 1000;
      parts.add('${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}');
    }
    final size = sgMediaSizeLabel(item.sizeBytes);
    if (size.isNotEmpty) parts.add(size);
    if (parts.isEmpty) parts.add(sgMediaKindName(l10n, item.kind));
    return parts.join(' · ');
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
          child = const _MediaLoading();
        } else if (status == SgOrgStatus.error) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-media-error'),
            title: l10n.mediaError,
            actionLabel: l10n.chatsRetry,
            onAction: () => unawaited(controller.refresh()),
          );
        } else if (status == SgOrgStatus.offline) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-media-offline'),
            title: l10n.chatsOffline,
            icon: 'cloud-slash',
            actionLabel: l10n.chatsRetry,
            onAction: () => unawaited(controller.refresh()),
          );
        } else if (status == SgOrgStatus.permissionDenied) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-media-permission'),
            title: l10n.chatsPermissionDenied,
            icon: 'lock-key',
          );
        } else {
          final visible = controller.visibleItems;
          child = Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: SgTokens.space[2],
                  vertical: SgTokens.space[1],
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Wrap(
                    spacing: SgTokens.space[1],
                    runSpacing: SgTokens.space[1],
                    children: [
                      for (final kind in SgMediaKind.values)
                        SgChip(
                          key: ValueKey('sg-media-filter-${kind.wireValue}'),
                          label: sgMediaKindName(l10n, kind),
                          icon: kind.icon,
                          variant: SgChipVariant.filter,
                          selected: controller.kind == kind,
                          onSelected: (_) => controller.setKind(kind),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: controller.items.isEmpty
                    ? SgChatStatePanel(
                        key: const ValueKey('sg-media-empty'),
                        title: l10n.mediaEmptyTitle,
                        body: l10n.mediaEmptyBody,
                        icon: 'image',
                      )
                    : visible.isEmpty
                    ? SgChatStatePanel(
                        key: const ValueKey('sg-media-no-results'),
                        title: l10n.mediaNoResults,
                        icon: 'funnel',
                      )
                    : GridView.builder(
                        key: const ValueKey('sg-media-grid'),
                        padding: EdgeInsets.all(SgTokens.space[2]),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 8,
                              crossAxisSpacing: 8,
                              childAspectRatio: 1.15,
                            ),
                        itemCount: visible.length,
                        itemBuilder: (context, index) {
                          final item = visible[index];
                          return Container(
                            key: ValueKey('sg-media-item-${item.id}'),
                            padding: EdgeInsets.all(SgTokens.space[2]),
                            decoration: BoxDecoration(
                              color: theme.s1,
                              borderRadius: BorderRadius.circular(
                                SgTokens.radius['card']!,
                              ),
                              border: Border.all(color: theme.line),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SgIcon(
                                  item.kind.icon,
                                  size: SgTokens.space[7],
                                  color: theme.accentFill,
                                ),
                                SizedBox(height: SgTokens.space[1]),
                                SgBidiText(
                                  item.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: theme.text),
                                  textAlign: TextAlign.center,
                                ),
                                SgBidiText(
                                  _detail(l10n, item),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(color: theme.text2),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        }
        return _MediaScaffold(child: child);
      },
    );
  }
}
