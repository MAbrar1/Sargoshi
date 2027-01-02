// @summary Saved collections screen SCR-045 at /chats/collections: create, rename, recolour, drag order, add or remove starred messages and saved items, share a read-only link in chat, export offline and open shared read-only links, with all screen states.
// SG:MSG-26 — Saved collections screen with colours, drag order, shared read-only links within a chat and offline export.
// SG:SCR-045 — /chats/collections saved collections screen.
// SG:STE-20 — Saved collections setting metadata.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_expressions.dart';
import '../../../data/sg_expressions_repository.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_expressions_controller.dart';
import '../application/sg_messaging_providers.dart';
import 'chat_list_widgets.dart';
import 'expression_widgets.dart';

/// Saved collections screen. When [sharedToken] is set the collection opens
/// read only. SG:MSG-26 SCR-045
class SgCollectionsScreen extends ConsumerStatefulWidget {
  const SgCollectionsScreen({super.key, this.controller, this.sharedToken});

  final SgCollectionsController? controller;
  final String? sharedToken;

  @override
  ConsumerState<SgCollectionsScreen> createState() =>
      _SgCollectionsScreenState();
}

class _SgCollectionsScreenState extends ConsumerState<SgCollectionsScreen> {
  SgCollectionsController? _controller;
  bool _bootError = false;

  @override
  void initState() {
    super.initState();
    final explicit = widget.controller;
    if (explicit != null) {
      _controller = explicit;
      if (explicit.status == SgExpressionsStatus.loading) {
        unawaited(explicit.load());
      }
      return;
    }
    unawaited(_loadBackend());
  }

  Future<void> _loadBackend() async {
    try {
      final backend = await ref.read(sgExpressionsBackendProvider.future);
      if (!mounted) return;
      if (backend == null) {
        setState(() => _bootError = true);
        return;
      }
      final controller = SgCollectionsController(
        backend: backend,
        sharedToken: widget.sharedToken,
      );
      setState(() => _controller = controller);
      unawaited(controller.load());
    } on Object {
      if (mounted) setState(() => _bootError = true);
    }
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final controller = _controller;
    return Scaffold(
      key: const ValueKey('sg-collections-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(
          l10n.collectionsTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (controller != null && !controller.isReadOnly)
            SgIconButton(
              key: const ValueKey('sg-collections-create'),
              icon: 'note-pencil',
              semanticLabel: l10n.collectionsCreate,
              enabled: !controller.busy,
              onPressed: () => _openCreateDialog(controller),
            ),
        ],
      ),
      body: SafeArea(
        child: _bootError || controller == null
            ? SgChatStatePanel(
                key: const ValueKey('sg-collections-error'),
                title: l10n.collectionsError,
                actionLabel: l10n.collectionsRetry,
                actionKey: const ValueKey('sg-collections-retry'),
                onAction: () {
                  setState(() => _bootError = false);
                  unawaited(_loadBackend());
                },
              )
            : ListenableBuilder(
                listenable: controller,
                builder: (context, _) => _body(context, controller),
              ),
      ),
    );
  }

  Widget _body(BuildContext context, SgCollectionsController controller) {
    final l10n = SgLocalizations.of(context);
    switch (controller.status) {
      case SgExpressionsStatus.loading:
        return Padding(
          key: const ValueKey('sg-collections-loading'),
          padding: sgExpressionPadding(),
          child: const Column(
            children: [
              SgSkeleton(variant: SgSkeletonVariant.card),
              SizedBox(height: 8),
              SgSkeleton(variant: SgSkeletonVariant.card),
            ],
          ),
        );
      case SgExpressionsStatus.offline:
        return SgChatStatePanel(
          key: const ValueKey('sg-collections-offline'),
          title: l10n.collectionsOffline,
          actionLabel: l10n.collectionsRetry,
          actionKey: const ValueKey('sg-collections-retry'),
          onAction: () => unawaited(controller.load()),
        );
      case SgExpressionsStatus.permissionDenied:
        return SgChatStatePanel(
          key: const ValueKey('sg-collections-denied'),
          title: l10n.collectionsReadOnlyDenied,
          body: l10n.collectionsReadOnly,
          icon: 'lock-key',
        );
      case SgExpressionsStatus.error:
        return SgChatStatePanel(
          key: const ValueKey('sg-collections-error'),
          title: l10n.collectionsError,
          actionLabel: l10n.collectionsRetry,
          actionKey: const ValueKey('sg-collections-retry'),
          onAction: () => unawaited(controller.load()),
        );
      case SgExpressionsStatus.empty:
        return SgChatStatePanel(
          key: const ValueKey('sg-collections-empty'),
          title: l10n.collectionsTitle,
          body: l10n.collectionsEmpty,
          actionLabel: controller.isReadOnly ? null : l10n.collectionsCreate,
          actionKey: const ValueKey('sg-collections-empty-create'),
          onAction: controller.isReadOnly
              ? null
              : () => _openCreateDialog(controller),
        );
      case SgExpressionsStatus.ready:
        return Column(
          children: [
            if (controller.isReadOnly)
              Padding(
                key: const ValueKey('sg-collections-readonly-banner'),
                padding: EdgeInsets.all(SgTokens.space[2]),
                child: SgBanner(
                  message: l10n.collectionsReadOnly,
                  icon: 'lock-key',
                ),
              ),
            Expanded(
              child: controller.isReadOnly
                  ? _CollectionCard(
                      collection: controller.collections.first,
                      controller: controller,
                      index: 0,
                    )
                  : ListView.builder(
                      key: const ValueKey('sg-collections-list'),
                      padding: EdgeInsets.all(SgTokens.space[2]),
                      itemCount: controller.collections.length,
                      itemBuilder: (context, index) {
                        final collection = controller.collections[index];
                        return Padding(
                          key: ValueKey('sg-collection-row-${collection.id}'),
                          padding: EdgeInsets.only(
                            bottom: SgTokens.space[2],
                          ),
                          child: _CollectionCard(
                            collection: collection,
                            controller: controller,
                            index: index,
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
    }
  }

  Future<void> _openCreateDialog(SgCollectionsController controller) async {
    final l10n = SgLocalizations.of(context);
    final nameController = TextEditingController();
    var colorId = sgCollectionColorIds.first;
    var validation = false;
    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: SgBidiText(l10n.collectionsCreate),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SgTextField(
                key: const ValueKey('sg-collection-name'),
                controller: nameController,
                hintText: l10n.collectionsNameHint,
                errorText: validation ? l10n.collectionsNameRequired : null,
                onChanged: (_) {
                  if (validation) setDialogState(() => validation = false);
                },
              ),
              SizedBox(height: SgTokens.space[2]),
              Wrap(
                spacing: SgTokens.space[2],
                children: [
                  for (final id in sgCollectionColorIds)
                    _ColorChoice(
                      key: ValueKey('sg-collection-color-new-$id'),
                      colorId: id,
                      selected: id == colorId,
                      onTap: () => setDialogState(() => colorId = id),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            SgGhostButton(
              label: l10n.expressionsClose,
              onPressed: () => Navigator.of(dialogContext).pop(false),
            ),
            SgPrimaryButton(
              key: const ValueKey('sg-collections-create-submit'),
              label: l10n.collectionsCreateAction,
              onPressed: () async {
                if (nameController.text.trim().isEmpty) {
                  setDialogState(() => validation = true);
                  return;
                }
                try {
                  await controller.createCollection(
                    name: nameController.text,
                    colorId: colorId,
                  );
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop(true);
                  }
                } on Object {
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop(false);
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
    if (created == true && mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: SgBidiText(l10n.collectionsTitle)),
      );
    }
  }
}

class _ColorChoice extends StatelessWidget {
  const _ColorChoice({
    super.key,
    required this.colorId,
    required this.selected,
    required this.onTap,
  });

  final String colorId;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return SgPressable(
      semanticLabel: colorId,
      borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
      onTap: onTap,
      builder: (context, state) => Container(
        padding: EdgeInsets.all(SgTokens.space[1]),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? theme.accentFill : theme.line,
            width: selected ? 2 : 1,
          ),
        ),
        child: SgCollectionColorDot(colorId: colorId),
      ),
    );
  }
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({
    required this.collection,
    required this.controller,
    required this.index,
  });

  final SgCollection collection;
  final SgCollectionsController controller;
  final int index;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final readOnly = controller.isReadOnly;
    final card = Container(
      key: ValueKey('sg-collection-card-${collection.id}'),
      padding: EdgeInsets.all(SgTokens.space[2]),
      decoration: BoxDecoration(
        color: theme.s1,
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
        border: Border.all(color: theme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (!readOnly)
                LongPressDraggable<String>(
                  key: ValueKey('sg-collection-drag-${collection.id}'),
                  data: collection.id,
                  feedback: Material(
                    color: Colors.transparent,
                    child: SgIcon(
                      'list-checks',
                      size: SgTokens.component.ruleBadgeIcon,
                      color: theme.accentFill,
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.only(right: SgTokens.space[1]),
                    child: SgIcon(
                      'list-checks',
                      size: SgTokens.component.ruleBadgeIcon,
                      color: theme.text2,
                    ),
                  ),
                ),
              SgCollectionColorDot(colorId: collection.colorId),
              SizedBox(width: SgTokens.space[1]),
              Expanded(
                child: SgBidiText(
                  collection.name,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: theme.text),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(width: SgTokens.space[1]),
              SgBidiText(
                l10n.collectionsItemCount(collection.itemCount),
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: theme.text2),
              ),
            ],
          ),
          SizedBox(height: SgTokens.space[1]),
          if (!readOnly)
            Wrap(
              spacing: SgTokens.space[1],
              runSpacing: SgTokens.space[1],
              children: [
                SgTonalButton(
                  key: ValueKey('sg-collection-share-${collection.id}'),
                  label: l10n.collectionsShare,
                  icon: 'link',
                  onPressed: controller.busy
                      ? null
                      : () => _share(context, l10n),
                ),
                SgTonalButton(
                  key: ValueKey('sg-collection-export-${collection.id}'),
                  label: l10n.collectionsExport,
                  icon: 'download-simple',
                  onPressed: controller.busy
                      ? null
                      : () => _export(context, l10n),
                ),
                SgTonalButton(
                  key: ValueKey('sg-collection-rename-${collection.id}'),
                  label: l10n.collectionsRename,
                  onPressed: controller.busy
                      ? null
                      : () => _rename(context, l10n),
                ),
                SgTonalButton(
                  key: ValueKey('sg-collection-delete-${collection.id}'),
                  label: l10n.collectionsDelete,
                  icon: 'trash',
                  onPressed: controller.busy
                      ? null
                      : () => unawaited(
                          controller.deleteCollection(collection.id),
                        ),
                ),
                for (var i = 0; i < sgCollectionColorIds.length; i++)
                  _ColorChoice(
                    key: ValueKey(
                      'sg-collection-color-${collection.id}-${sgCollectionColorIds[i]}',
                    ),
                    colorId: sgCollectionColorIds[i],
                    selected: collection.colorId == sgCollectionColorIds[i],
                    onTap: controller.busy
                        ? () {}
                        : () => unawaited(
                            controller.updateCollection(
                              collection.id,
                              colorId: sgCollectionColorIds[i],
                            ),
                          ),
                  ),
              ],
            ),
          SizedBox(height: SgTokens.space[1]),
          if (!readOnly)
            Wrap(
              spacing: SgTokens.space[1],
              children: [
                SgGhostButton(
                  key: ValueKey('sg-collection-add-${collection.id}'),
                  label: l10n.collectionsAddStarred,
                  icon: 'note-pencil',
                  onPressed: controller.busy
                      ? null
                      : () => _pickItem(context, l10n),
                ),
                if (index > 0)
                  SgGhostButton(
                    key: ValueKey('sg-collection-up-${collection.id}'),
                    label: l10n.collectionsMoveUp,
                    onPressed: controller.busy
                        ? null
                        : () => unawaited(
                            controller.moveCollection(index, -1),
                          ),
                  ),
                if (index < controller.collections.length - 1)
                  SgGhostButton(
                    key: ValueKey('sg-collection-down-${collection.id}'),
                    label: l10n.collectionsMoveDown,
                    onPressed: controller.busy
                        ? null
                        : () => unawaited(
                            controller.moveCollection(index, 1),
                          ),
                  ),
              ],
            ),
          if (collection.items.isEmpty)
            Padding(
              padding: EdgeInsets.only(top: SgTokens.space[1]),
              child: SgBidiText(
                l10n.collectionsItemsEmpty,
                key: ValueKey('sg-collection-items-empty-${collection.id}'),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: theme.text2),
              ),
            )
          else
            Column(
              children: [
                for (var i = 0; i < collection.items.length; i++)
                  _itemRow(
                    context,
                    l10n,
                    theme,
                    collection.items[i],
                    i,
                    collection,
                    readOnly,
                  ),
              ],
            ),
        ],
      ),
    );
    if (readOnly) return card;
    return DragTarget<String>(
      onWillAcceptWithDetails: (details) => details.data != collection.id,
      onAcceptWithDetails: (details) => unawaited(
        controller.moveCollectionTo(details.data, index),
      ),
      builder: (context, candidates, rejected) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
          border: Border.all(
            color: candidates.isEmpty ? Colors.transparent : theme.accentFill,
          ),
        ),
        child: card,
      ),
    );
  }

  Widget _itemRow(
    BuildContext context,
    SgLocalizations l10n,
    SgTokenTheme theme,
    SgCollectionItem item,
    int index,
    SgCollection collection,
    bool readOnly,
  ) {
    final preview = item.preview.isEmpty
        ? l10n.collectionsItemUnavailable
        : item.preview;
    return Padding(
      key: ValueKey(
        'sg-collection-item-${collection.id}-${item.itemId}',
      ),
      padding: EdgeInsets.only(top: SgTokens.space[1]),
      child: Row(
        children: [
          SgIcon(
            item.kind == sgCollectionItemMessage ? 'star' : 'note-pencil',
            size: SgTokens.component.bubbleIcon,
            color: theme.text2,
          ),
          SizedBox(width: SgTokens.space[1]),
          Expanded(
            child: SgBidiText(
              preview,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: theme.text),
            ),
          ),
          if (!readOnly) ...[
            if (index > 0)
              SgIconButton(
                key: ValueKey(
                  'sg-collection-item-up-${collection.id}-${item.itemId}',
                ),
                icon: 'arrow-bend-up-left',
                semanticLabel: l10n.collectionsMoveUp,
                onPressed: () => unawaited(
                  controller.moveItem(collection.id, index, -1),
                ),
              ),
            if (index < collection.items.length - 1)
              SgIconButton(
                key: ValueKey(
                  'sg-collection-item-down-${collection.id}-${item.itemId}',
                ),
                icon: 'arrow-bend-up-right',
                semanticLabel: l10n.collectionsMoveDown,
                onPressed: () => unawaited(
                  controller.moveItem(collection.id, index, 1),
                ),
              ),
            SgIconButton(
              key: ValueKey(
                'sg-collection-item-remove-${collection.id}-${item.itemId}',
              ),
              icon: 'trash',
              semanticLabel: l10n.collectionsRemoveItem,
              onPressed: () => unawaited(
                controller.toggleItem(
                  collection.id,
                  SgCollectionItemRef(item.kind, item.itemId),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _share(BuildContext context, SgLocalizations l10n) async {
    final chat = TextEditingController();
    final messenger = ScaffoldMessenger.maybeOf(context);
    final sent = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: SgBidiText(l10n.collectionsShare),
        content: SgTextField(
          key: const ValueKey('sg-collection-share-chat'),
          controller: chat,
          hintText: l10n.collectionsShareHint,
        ),
        actions: [
          SgGhostButton(
            label: l10n.expressionsClose,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          SgPrimaryButton(
            key: const ValueKey('sg-collection-share-submit'),
            label: l10n.collectionsShare,
            onPressed: () async {
              final target = chat.text.trim();
              if (target.isEmpty) return;
              try {
                final url = await controller.shareCollection(
                  collection.id,
                  target,
                );
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop(url != null);
                }
              } on SgEmptyCollectionError {
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop(false);
                }
                messenger?.showSnackBar(
                  SnackBar(
                    content: SgBidiText(l10n.collectionsEmptyShareError),
                  ),
                );
              } on Object {
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop(false);
                }
                messenger?.showSnackBar(
                  SnackBar(content: SgBidiText(l10n.collectionsError)),
                );
              }
            },
          ),
        ],
      ),
    );
    if (sent == true && context.mounted) {
      _showSnack(context, l10n.collectionsShared);
    }
  }

  Future<void> _rename(BuildContext context, SgLocalizations l10n) async {
    final name = TextEditingController(text: collection.name);
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: SgBidiText(l10n.collectionsRename),
        content: SgTextField(
          key: const ValueKey('sg-collection-rename-field'),
          controller: name,
          hintText: l10n.collectionsNameHint,
        ),
        actions: [
          SgGhostButton(
            label: l10n.expressionsClose,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          SgPrimaryButton(
            key: const ValueKey('sg-collection-rename-save'),
            label: l10n.collectionsSaveName,
            onPressed: () async {
              if (name.text.trim().isEmpty) return;
              try {
                await controller.updateCollection(
                  collection.id,
                  name: name.text,
                );
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop(true);
                }
              } on Object {
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop(false);
                }
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _export(BuildContext context, SgLocalizations l10n) async {
    final path = await controller.exportCollection(collection.id);
    if (!context.mounted) return;
    _showSnack(
      context,
      path == null ? l10n.collectionsError : l10n.collectionsExported(path),
    );
  }

  Future<void> _pickItem(BuildContext context, SgLocalizations l10n) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    List<SgCollectionCandidate> candidates;
    try {
      candidates = await controller.backend.loadCollectionCandidates();
    } on Object {
      messenger?.showSnackBar(
        SnackBar(content: SgBidiText(l10n.collectionsError)),
      );
      return;
    }
    if (!context.mounted) return;
    final existing = <SgCollectionItemRef>{
      for (final item in collection.items)
        SgCollectionItemRef(item.kind, item.itemId),
    };
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SgBottomSheet(
        title: l10n.collectionsAddStarred,
        child: candidates.isEmpty
            ? SgBidiText(
                l10n.collectionsItemsEmpty,
                key: const ValueKey('sg-collection-picker-empty'),
              )
            : ListView(
                key: const ValueKey('sg-collection-picker'),
                shrinkWrap: true,
                children: [
                  for (final candidate in candidates)
                    Padding(
                      padding: EdgeInsets.only(bottom: SgTokens.space[1]),
                      child: SgPressable(
                        key: ValueKey(
                          'sg-collection-pick-${candidate.kind}-${candidate.itemId}',
                        ),
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          unawaited(
                            controller.toggleItem(
                              collection.id,
                              SgCollectionItemRef(
                                candidate.kind,
                                candidate.itemId,
                              ),
                            ),
                          );
                        },
                        builder: (context, state) => Container(
                          padding: EdgeInsets.all(SgTokens.space[2]),
                          decoration: BoxDecoration(
                            color: SgTheme.of(sheetContext).s1,
                            borderRadius: BorderRadius.circular(
                              SgTokens.radius['card']!,
                            ),
                          ),
                          child: Row(
                            children: [
                              SgIcon(
                                existing.contains(
                                      SgCollectionItemRef(
                                        candidate.kind,
                                        candidate.itemId,
                                      ),
                                    )
                                    ? 'seal-check'
                                    : 'note-pencil',
                                size: SgTokens.component.bubbleIcon,
                                color: SgTheme.of(sheetContext).text2,
                              ),
                              SizedBox(width: SgTokens.space[1]),
                              Expanded(
                                child: SgBidiText(
                                  candidate.preview.isEmpty
                                      ? l10n.collectionsItemUnavailable
                                      : candidate.preview,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  void _showSnack(BuildContext context, String message) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: SgBidiText(message)),
    );
  }
}
