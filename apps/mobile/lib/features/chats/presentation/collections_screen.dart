// SG:MSG-26 STE-20 SCR-045
// @summary Saved collections screen SCR-045 at /chats/collections: create, edit, colour, drag order, add starred messages and saved items, read-only chat share link, offline export and all states.
// SG:MSG-26 — saved collections of starred messages and saved items with colour, order, read-only chat share and offline export.
// SG:SCR-045 — Saved collections screen at /chats/collections.
// SG:STE-20 — Saved collections capability (create, edit).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_expression.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_expression_controller.dart';
import '../application/sg_messaging_providers.dart';
import 'chat_list_widgets.dart';

class SgCollectionsScreen extends ConsumerWidget {
  const SgCollectionsScreen({super.key, this.controller});

  final SgCollectionsController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = SgLocalizations.of(context);
    if (controller != null) {
      return _CollectionsScaffold(child: _CollectionsBody(controller: controller!));
    }
    final async = ref.watch(sgCollectionsControllerProvider);
    return async.when(
      loading: () => const _CollectionsScaffold(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            key: ValueKey('sg-collections-loading'),
            children: [
              SgSkeleton(variant: SgSkeletonVariant.listRow),
              SgSkeleton(variant: SgSkeletonVariant.listRow),
            ],
          ),
        ),
      ),
      error: (error, stack) => _CollectionsScaffold(
        child: SgChatStatePanel(
          key: const ValueKey('sg-collections-error'),
          title: l10n.collectionsError,
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _CollectionsScaffold(
            child: SgChatStatePanel(
              key: const ValueKey('sg-collections-permission'),
              title: l10n.chatsPermissionDenied,
              icon: 'lock-key',
            ),
          );
        }
        return _CollectionsScaffold(child: _CollectionsBody(controller: controller));
      },
    );
  }
}

class _CollectionsScaffold extends StatelessWidget {
  const _CollectionsScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return Scaffold(
      key: const ValueKey('sg-collections-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(l10n.collectionsTitle),
      ),
      body: SafeArea(child: child),
    );
  }
}

Future<void> _openCollectionEditor(
  BuildContext context,
  SgCollectionsController controller, {
  SgCollection? collection,
}) async {
  final l10n = SgLocalizations.of(context);
  final theme = SgTheme.of(context);
  final name = TextEditingController(text: collection?.name ?? '');
  var color = collection?.colorId ?? sgCollectionColors.first;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SgBottomSheet(
      title: collection == null
          ? l10n.collectionsCreate
          : l10n.collectionsEdit,
      onClose: () => Navigator.of(sheetContext).pop(),
      closeLabel: l10n.chatMenuClose,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          SgTokens.space[3],
          0,
          SgTokens.space[3],
          SgTokens.space[3],
        ),
        child: StatefulBuilder(
          builder: (context, setSheetState) => Column(
            key: const ValueKey('sg-collection-editor'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SgTextField(
                key: const ValueKey('sg-collection-name'),
                controller: name,
                hintText: l10n.collectionsNameHint,
                semanticLabel: l10n.collectionsNameLabel,
                maxLength: 40,
              ),
              SizedBox(height: SgTokens.space[1]),
              SgBidiText(
                l10n.collectionsColorLabel,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: theme.text2),
              ),
              SizedBox(height: SgTokens.space[1]),
              Wrap(
                spacing: SgTokens.space[1],
                children: [
                  for (final colorId in sgCollectionColors)
                    KeyedSubtree(
                      key: ValueKey('sg-collection-color-$colorId'),
                      child: SgChip(
                        label: colorId,
                        selected: color == colorId,
                        onSelected: (_) => setSheetState(() => color = colorId),
                      ),
                    ),
                ],
              ),
              SizedBox(height: SgTokens.space[2]),
              SgPrimaryButton(
                key: const ValueKey('sg-collection-save'),
                label: l10n.collectionsSave,
                onPressed: () async {
                  final ok = await controller.saveCollection(
                    id: collection?.id,
                    name: name.text,
                    colorId: color,
                  );
                  if (ok && sheetContext.mounted) {
                    Navigator.of(sheetContext).pop();
                  }
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> _openShareDialog(
  BuildContext context,
  SgCollectionsController controller,
) async {
  final l10n = SgLocalizations.of(context);
  final chatId = TextEditingController();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SgBottomSheet(
      title: l10n.collectionsShare,
      onClose: () => Navigator.of(sheetContext).pop(),
      closeLabel: l10n.chatMenuClose,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          SgTokens.space[3],
          0,
          SgTokens.space[3],
          SgTokens.space[3],
        ),
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SgTextField(
                key: const ValueKey('sg-collection-share-chat'),
                controller: chatId,
                hintText: l10n.collectionsShareChatHint,
                semanticLabel: l10n.collectionsShareChat,
              ),
              SizedBox(height: SgTokens.space[1]),
              SgTonalButton(
                key: const ValueKey('sg-collection-share-confirm'),
                label: l10n.collectionsShare,
                onPressed: () =>
                    unawaited(controller.shareWithChat(chatId.text.trim())),
              ),
              if (controller.share != null) ...[
                SizedBox(height: SgTokens.space[1]),
                SgBidiText(
                  controller.share!.url,
                  key: const ValueKey('sg-collection-share-url'),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.primary),
                ),
                SgBidiText(
                  l10n.collectionsShareDone,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _CollectionsBody extends StatelessWidget {
  const _CollectionsBody({required this.controller});

  final SgCollectionsController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        Widget header({required bool canCreate}) => Padding(
          padding: EdgeInsets.all(SgTokens.space[2]),
          child: Wrap(
            spacing: SgTokens.space[1],
            runSpacing: SgTokens.space[1],
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SgBidiText(
                l10n.collectionsTitle,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(color: theme.text),
              ),
              if (canCreate)
                SgTonalButton(
                  key: const ValueKey('sg-collections-create'),
                  icon: 'note-pencil',
                  label: l10n.collectionsCreate,
                  onPressed: () =>
                      unawaited(_openCollectionEditor(context, controller)),
                ),
            ],
          ),
        );
        switch (controller.status) {
          case SgExpressionStatus.loading:
            return Padding(
              key: const ValueKey('sg-collections-loading'),
              padding: EdgeInsets.all(SgTokens.space[3]),
              child: const Column(
                children: [
                  SgSkeleton(variant: SgSkeletonVariant.listRow),
                  SizedBox(height: 8),
                  SgSkeleton(variant: SgSkeletonVariant.listRow),
                ],
              ),
            );
          case SgExpressionStatus.offline:
            return SgChatStatePanel(
              key: const ValueKey('sg-collections-offline'),
              title: l10n.collectionsOffline,
              actionLabel: l10n.editHistoryRetry,
              actionKey: const ValueKey('sg-collections-retry'),
              onAction: () => unawaited(controller.load()),
            );
          case SgExpressionStatus.permissionDenied:
          case SgExpressionStatus.error:
            return SgChatStatePanel(
              key: const ValueKey('sg-collections-error'),
              title: l10n.collectionsError,
              actionLabel: l10n.editHistoryRetry,
              actionKey: const ValueKey('sg-collections-retry'),
              onAction: () => unawaited(controller.load()),
            );
          case SgExpressionStatus.empty:
            return Column(
              key: const ValueKey('sg-collections-empty'),
              children: [
                header(canCreate: true),
                Expanded(
                  child: SgChatStatePanel(
                    title: l10n.collectionsEmptyTitle,
                    body: l10n.collectionsEmptyBody,
                    icon: 'star',
                  ),
                ),
              ],
            );
          case SgExpressionStatus.ready:
            final selected = controller.collections.firstWhere(
              (item) => item.id == controller.selectedId,
              orElse: () => controller.collections.first,
            );
            final index = controller.collections.indexOf(selected);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header(canCreate: true),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: SgTokens.space[2],
                  ),
                  child: Wrap(
                    key: const ValueKey('sg-collections-list'),
                    spacing: SgTokens.space[1],
                    runSpacing: SgTokens.space[1],
                    children: [
                      for (final collection in controller.collections)
                        SgPressable(
                          key: ValueKey('sg-collection-${collection.id}'),
                          onTap: () =>
                              unawaited(controller.select(collection.id)),
                          semanticLabel:
                              '${collection.name}, ${l10n.collectionsItemCount(collection.itemCount)}',
                          borderRadius: BorderRadius.circular(
                            SgTokens.radius['chip']!,
                          ),
                          builder: (context, state) => Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: SgTokens.space[1],
                              vertical: SgTokens.space[0],
                            ),
                            decoration: BoxDecoration(
                              color: collection.id == selected.id
                                  ? theme.accentFill
                                  : theme.s1,
                              borderRadius: BorderRadius.circular(
                                SgTokens.radius['chip']!,
                              ),
                              border: Border.all(color: theme.line),
                            ),
                            child: SgBidiText(
                              '${collection.name} · ${collection.itemCount}',
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color: collection.id == selected.id
                                        ? theme.onVault
                                        : theme.text,
                                  ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(height: SgTokens.space[1]),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: SgTokens.space[2]),
                  child: Wrap(
                    spacing: SgTokens.space[1],
                    runSpacing: SgTokens.space[1],
                    children: [
                      SgGhostButton(
                        key: const ValueKey('sg-collection-move-up'),
                        label: l10n.collectionsMoveUp,
                        onPressed: index > 0
                            ? () => unawaited(
                                controller.moveCollection(selected.id, -1),
                              )
                            : null,
                      ),
                      SgGhostButton(
                        key: const ValueKey('sg-collection-move-down'),
                        label: l10n.collectionsMoveDown,
                        onPressed: index >= 0 &&
                                index + 1 < controller.collections.length
                            ? () => unawaited(
                                controller.moveCollection(selected.id, 1),
                              )
                            : null,
                      ),
                      SgTonalButton(
                        key: const ValueKey('sg-collection-edit'),
                        label: l10n.collectionsEdit,
                        onPressed: () => unawaited(
                          _openCollectionEditor(
                            context,
                            controller,
                            collection: selected,
                          ),
                        ),
                      ),
                      SgTonalButton(
                        key: const ValueKey('sg-collection-share'),
                        label: l10n.collectionsShare,
                        onPressed: () =>
                            unawaited(_openShareDialog(context, controller)),
                      ),
                      SgTonalButton(
                        key: const ValueKey('sg-collection-export'),
                        label: l10n.collectionsExport,
                        onPressed: () =>
                            unawaited(controller.exportOffline()),
                      ),
                      SgGhostButton(
                        key: const ValueKey('sg-collection-delete'),
                        label: l10n.collectionsDelete,
                        onPressed: () =>
                            unawaited(controller.deleteCollection(selected.id)),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: SgTokens.space[1]),
                if (controller.exportText != null)
                  Container(
                    key: const ValueKey('sg-collection-export-text'),
                    margin: EdgeInsets.symmetric(
                      horizontal: SgTokens.space[2],
                    ),
                    padding: EdgeInsets.all(SgTokens.space[2]),
                    decoration: BoxDecoration(
                      color: theme.s1,
                      borderRadius: BorderRadius.circular(
                        SgTokens.radius['card']!,
                      ),
                      border: Border.all(color: theme.line),
                    ),
                    child: SgBidiText(
                      controller.exportText!,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: theme.text),
                    ),
                  ),
                SizedBox(height: SgTokens.space[1]),
                Expanded(
                  child: controller.items.isEmpty
                      ? SgChatStatePanel(
                          key: const ValueKey('sg-collection-items-empty'),
                          title: l10n.collectionsNoItems,
                          body: l10n.collectionsNoItemsBody,
                          icon: 'star',
                        )
                      : ListView.separated(
                          key: const ValueKey('sg-collection-items'),
                          padding: EdgeInsets.all(SgTokens.space[2]),
                          itemCount: controller.items.length,
                          separatorBuilder: (_, _) =>
                              SizedBox(height: SgTokens.space[1]),
                          itemBuilder: (context, itemIndex) {
                            final item = controller.items[itemIndex];
                            return Container(
                              key: ValueKey(
                                'sg-collection-item-${item.refId}',
                              ),
                              padding: EdgeInsets.all(SgTokens.space[2]),
                              decoration: BoxDecoration(
                                color: theme.s1,
                                borderRadius: BorderRadius.circular(
                                  SgTokens.radius['card']!,
                                ),
                                border: Border.all(color: theme.line),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: SgBidiText(
                                      item.preview,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(color: theme.text),
                                    ),
                                  ),
                                  SgIconButton(
                                    key: ValueKey(
                                      'sg-collection-remove-${item.refId}',
                                    ),
                                    icon: 'trash',
                                    semanticLabel: l10n.collectionsRemoveItem,
                                    onPressed: () => unawaited(
                                      controller.removeItem(
                                        item.kind,
                                        item.refId,
                                      ),
                                    ),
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
      },
    );
  }
}
