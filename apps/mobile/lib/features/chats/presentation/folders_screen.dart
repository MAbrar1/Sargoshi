// @summary Folders manager screen SCR-035 at /chats/folders: list folders with icon, colour, rule and unread counts; create, edit, reorder and delete with loading, empty, error, offline and permission states.
// SG:SCR-035 — chat folders manager at /chats/folders.
// SG:ORG-02 — folders get icons, colours, unread counts, order and auto-rules.
// SG:STE-13 — folder manager provides create, order and auto-rules from settings.csv.
// SG:ORG-08 — folders can fill by label: the editor picks one of the chat labels as a smart-folder rule.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_chat_list_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_chat_list_controller.dart';
import '../application/sg_messaging_providers.dart';
import 'chat_list_widgets.dart';

class SgFoldersScreen extends ConsumerWidget {
  const SgFoldersScreen({super.key, this.controller});

  final SgChatListController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = SgLocalizations.of(context);
    if (controller != null) {
      return _FoldersBody(controller: controller!);
    }
    final async = ref.watch(sgChatListControllerProvider);
    return async.when(
      loading: () => _FoldersScaffold(
        l10n: l10n,
        child: const _FoldersLoading(),
      ),
      error: (error, stack) => _FoldersScaffold(
        l10n: l10n,
        child: SgChatStatePanel(
          key: const ValueKey('sg-folders-error'),
          title: l10n.foldersError,
          actionLabel: l10n.chatsRetry,
          onAction: () => ref.invalidate(sgChatListControllerProvider),
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _FoldersScaffold(
            l10n: l10n,
            child: SgChatStatePanel(
              key: const ValueKey('sg-folders-permission'),
              title: l10n.chatsPermissionDenied,
              icon: 'lock-key',
            ),
          );
        }
        return _FoldersBody(controller: controller);
      },
    );
  }
}

class _FoldersLoading extends StatelessWidget {
  const _FoldersLoading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('sg-folders-loading'),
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

class _FoldersScaffold extends StatelessWidget {
  const _FoldersScaffold({
    required this.l10n,
    required this.child,
    this.onCreate,
  });

  final SgLocalizations l10n;
  final Widget child;
  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return Scaffold(
      key: const ValueKey('sg-folders-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(l10n.chatsFoldersTitle),
        actions: [
          SgIconButton(
            key: const ValueKey('sg-folder-create'),
            icon: 'note-pencil',
            semanticLabel: l10n.folderCreate,
            onPressed: onCreate,
          ),
        ],
      ),
      body: SafeArea(child: child),
    );
  }
}

class _FoldersBody extends StatelessWidget {
  const _FoldersBody({required this.controller});

  final SgChatListController controller;

  Future<void> _openEditor(
    BuildContext context, {
    SgChatFolder? folder,
  }) => showSgFolderEditor(context, controller, folder: folder);

  Future<void> _confirmDelete(
    BuildContext context,
    SgChatFolder folder,
  ) async {
    final l10n = SgLocalizations.of(context);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => SgDialog(
        title: l10n.folderDeleteTitle,
        message: l10n.folderDeleteBody,
        confirmLabel: l10n.folderDelete,
        cancelLabel: l10n.folderCancel,
        onCancel: () => Navigator.of(dialogContext).pop(),
        onConfirm: () {
          Navigator.of(dialogContext).pop();
          unawaited(controller.deleteFolder(folder.id));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final status = controller.status;
        void create() => unawaited(_openEditor(context));
        Widget child;
        if (status == SgChatListStatus.loading) {
          child = const _FoldersLoading();
        } else if (status == SgChatListStatus.error) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-folders-error'),
            title: l10n.foldersError,
            actionLabel: l10n.chatsRetry,
            onAction: () => unawaited(controller.refresh()),
          );
        } else if (status == SgChatListStatus.offline) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-folders-offline'),
            title: l10n.chatsOffline,
            icon: 'cloud-slash',
            actionLabel: l10n.chatsRetry,
            onAction: () => unawaited(controller.refresh()),
          );
        } else if (status == SgChatListStatus.permissionDenied) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-folders-permission'),
            title: l10n.chatsPermissionDenied,
            icon: 'lock-key',
          );
        } else if (controller.folders.isEmpty) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-folders-empty'),
            title: l10n.foldersEmptyTitle,
            body: l10n.foldersEmptyBody,
            icon: 'squares-four',
            actionLabel: l10n.folderCreate,
            actionKey: const ValueKey('sg-folder-create-empty'),
            onAction: create,
          );
        } else {
          child = ListView.builder(
            key: const ValueKey('sg-folders-list'),
            padding: EdgeInsets.all(SgTokens.space[3]),
            itemCount: controller.folders.length,
            itemBuilder: (context, index) {
              final folder = controller.folders[index];
              return _FolderCard(
                folder: folder,
                controller: controller,
                l10n: l10n,
                index: index,
                onEdit: () => unawaited(
                  _openEditor(context, folder: folder),
                ),
                onDelete: () => unawaited(_confirmDelete(context, folder)),
              );
            },
          );
        }
        return _FoldersScaffold(l10n: l10n, onCreate: create, child: child);
      },
    );
  }
}

class _FolderCard extends StatelessWidget {
  const _FolderCard({
    required this.folder,
    required this.controller,
    required this.l10n,
    required this.index,
    required this.onEdit,
    required this.onDelete,
  });

  final SgChatFolder folder;
  final SgChatListController controller;
  final SgLocalizations l10n;
  final int index;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final color = sgLabelColor(theme, folder.color);
    final unread = controller.folderUnread[folder.id] ?? 0;
    return Container(
      key: ValueKey('sg-folder-card-${folder.id}'),
      margin: EdgeInsets.only(bottom: SgTokens.space[2]),
      padding: EdgeInsets.all(SgTokens.space[3]),
      decoration: BoxDecoration(
        color: theme.s1,
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
        border: Border.all(color: theme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: SgTokens.space[8],
                height: SgTokens.space[8],
                alignment: Alignment.center,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: SgIcon(
                  folder.icon,
                  size: SgTokens.space[5],
                  color: theme.accentInk,
                ),
              ),
              SizedBox(width: SgTokens.space[2]),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SgBidiText(
                      folder.name,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: theme.text),
                      direction: Directionality.of(context),
                    ),
                    SgBidiText(
                      sgFolderRuleName(l10n, folder.rule),
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: theme.text2),
                      direction: Directionality.of(context),
                    ),
                    if (unread > 0)
                      SgBidiText(
                        l10n.foldersUnreadCount(unread),
                        key: ValueKey('sg-folder-unread-${folder.id}'),
                        style: Theme.of(
                          context,
                        ).textTheme.labelSmall?.copyWith(color: color),
                        direction: Directionality.of(context),
                      ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: SgTokens.space[2]),
          Wrap(
            spacing: SgTokens.space[1],
            runSpacing: SgTokens.space[1],
            children: [
              SgIconButton(
                key: ValueKey('sg-folder-up-${folder.id}'),
                icon: 'arrow-bend-up-left',
                semanticLabel: l10n.folderMoveUp,
                enabled: index > 0,
                onPressed: index > 0
                    ? () => unawaited(controller.moveFolder(folder.id, -1))
                    : null,
              ),
              SgIconButton(
                key: ValueKey('sg-folder-down-${folder.id}'),
                icon: 'arrow-bend-up-right',
                semanticLabel: l10n.folderMoveDown,
                enabled: index < controller.folders.length - 1,
                onPressed: index < controller.folders.length - 1
                    ? () => unawaited(controller.moveFolder(folder.id, 1))
                    : null,
              ),
              SgIconButton(
                key: ValueKey('sg-folder-edit-${folder.id}'),
                icon: 'pencil-simple',
                semanticLabel: l10n.folderEdit,
                onPressed: onEdit,
              ),
              SgIconButton(
                key: ValueKey('sg-folder-delete-${folder.id}'),
                icon: 'trash',
                semanticLabel: l10n.folderDelete,
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Create or edit one folder with name, icon, colour and rule. SG:ORG-02
Future<void> showSgFolderEditor(
  BuildContext context,
  SgChatListController controller, {
  SgChatFolder? folder,
}) async {
  final l10n = SgLocalizations.of(context);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _FolderEditorSheet(
      controller: controller,
      folder: folder,
      l10n: l10n,
    ),
  );
}

class _FolderEditorSheet extends StatefulWidget {
  const _FolderEditorSheet({
    required this.controller,
    required this.folder,
    required this.l10n,
  });

  final SgChatListController controller;
  final SgChatFolder? folder;
  final SgLocalizations l10n;

  @override
  State<_FolderEditorSheet> createState() => _FolderEditorSheetState();
}

class _FolderEditorSheetState extends State<_FolderEditorSheet> {
  late final TextEditingController _name;
  late String _icon;
  late String _color;
  late SgFolderRule _rule;
  String? _labelId;
  bool _showNameError = false;

  @override
  void initState() {
    super.initState();
    final folder = widget.folder;
    _name = TextEditingController(text: folder?.name ?? '');
    _icon = folder?.icon ?? sgFolderIconIds.first;
    _color = folder?.color ?? sgLabelColorIds.first;
    _rule = folder?.rule ?? SgFolderRule.manual;
    _labelId = folder?.labelId;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _showNameError = true);
      return;
    }
    final controller = widget.controller;
    final existing = widget.folder;
    Navigator.of(context).pop();
    unawaited(
      controller.saveFolder(
        id: existing?.id,
        name: name,
        icon: _icon,
        color: _color,
        rule: _rule,
        labelId: _rule == SgFolderRule.label ? _labelId : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final theme = SgTheme.of(context);
    final labelStyle = Theme.of(
      context,
    ).textTheme.labelMedium?.copyWith(color: theme.text2);
    return SgBottomSheet(
      title: widget.folder == null ? l10n.folderCreate : l10n.folderEdit,
      onClose: () => Navigator.of(context).pop(),
      closeLabel: l10n.chatMenuClose,
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            SgTokens.space[3],
            0,
            SgTokens.space[3],
            SgTokens.space[3],
          ),
          child: Column(
            key: const ValueKey('sg-folder-editor'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SgBidiText(
                l10n.folderNameLabel,
                style: labelStyle,
                direction: Directionality.of(context),
              ),
              SizedBox(height: SgTokens.space[1]),
              SgTextField(
                key: const ValueKey('sg-folder-name'),
                controller: _name,
                hintText: l10n.folderNameHint,
                semanticLabel: l10n.folderNameLabel,
                errorText: _showNameError ? l10n.folderNameLabel : null,
                onChanged: (_) {
                  if (_showNameError) setState(() => _showNameError = false);
                },
              ),
              SizedBox(height: SgTokens.space[3]),
              SgBidiText(
                l10n.folderIconLabel,
                style: labelStyle,
                direction: Directionality.of(context),
              ),
              SizedBox(height: SgTokens.space[1]),
              Wrap(
                spacing: SgTokens.space[1],
                runSpacing: SgTokens.space[1],
                children: [
                  for (final icon in sgFolderIconIds)
                    SgPressable(
                      key: ValueKey('sg-folder-icon-$icon'),
                      onTap: () => setState(() => _icon = icon),
                      minHeight: SgTokens.target.min,
                      minWidth: SgTokens.target.min,
                      semanticLabel: icon,
                      semanticSelected: _icon == icon,
                      borderRadius: BorderRadius.circular(
                        SgTokens.radius['button']!,
                      ),
                      builder: (context, state) => Container(
                        width: SgTokens.target.min,
                        height: SgTokens.target.min,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _icon == icon ? theme.s2 : Colors.transparent,
                          borderRadius: BorderRadius.circular(
                            SgTokens.radius['button']!,
                          ),
                          border: Border.all(
                            color: _icon == icon ? theme.accentFill : theme.line,
                          ),
                        ),
                        child: SgIcon(
                          icon,
                          size: SgTokens.space[5],
                          color: _icon == icon
                              ? theme.accentFill
                              : theme.text2,
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: SgTokens.space[3]),
              SgBidiText(
                l10n.folderColorLabel,
                style: labelStyle,
                direction: Directionality.of(context),
              ),
              SizedBox(height: SgTokens.space[1]),
              Wrap(
                spacing: SgTokens.space[1],
                runSpacing: SgTokens.space[1],
                children: [
                  for (final colorId in sgLabelColorIds)
                    SgPressable(
                      key: ValueKey('sg-folder-color-$colorId'),
                      onTap: () => setState(() => _color = colorId),
                      minHeight: SgTokens.target.min,
                      minWidth: SgTokens.target.min,
                      semanticLabel: sgLabelColorName(l10n, colorId),
                      semanticSelected: _color == colorId,
                      builder: (context, state) => Center(
                        child: Container(
                          width: SgTokens.space[5],
                          height: SgTokens.space[5],
                          decoration: BoxDecoration(
                            color: sgLabelColor(theme, colorId),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _color == colorId
                                  ? theme.text
                                  : theme.line,
                              width: _color == colorId
                                  ? SgTokens.component.controlBorderWidth
                                  : 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: SgTokens.space[3]),
              SgBidiText(
                l10n.folderRuleLabel,
                style: labelStyle,
                direction: Directionality.of(context),
              ),
              SizedBox(height: SgTokens.space[1]),
              SgSegmentedControl<SgFolderRule>(
                key: const ValueKey('sg-folder-rule'),
                semanticLabel: l10n.folderRuleLabel,
                value: _rule,
                onChanged: (value) => setState(() => _rule = value),
                options: [
                  for (final rule in SgFolderRule.values)
                    if (rule != SgFolderRule.label ||
                        widget.controller.labels.isNotEmpty)
                      SgSegment<SgFolderRule>(
                        value: rule,
                        label: sgFolderRuleName(l10n, rule),
                      ),
                ],
              ),
              if (_rule == SgFolderRule.label &&
                  widget.controller.labels.isNotEmpty) ...[
                SizedBox(height: SgTokens.space[2]),
                Wrap(
                  spacing: SgTokens.space[1],
                  runSpacing: SgTokens.space[1],
                  children: [
                    for (final label in widget.controller.labels)
                      SgChip(
                        key: ValueKey('sg-folder-label-${label.id}'),
                        label: label.name,
                        icon: 'star',
                        variant: SgChipVariant.filter,
                        selected: _labelId == label.id,
                        onSelected: (_) => setState(() => _labelId = label.id),
                      ),
                  ],
                ),
              ],
              SizedBox(height: SgTokens.space[3]),
              Row(
                children: [
                  Expanded(
                    child: SgGhostButton(
                      key: const ValueKey('sg-folder-cancel'),
                      label: l10n.folderCancel,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  SizedBox(width: SgTokens.space[2]),
                  Expanded(
                    child: SgPrimaryButton(
                      key: const ValueKey('sg-folder-save'),
                      label: l10n.folderSave,
                      onPressed: _save,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
