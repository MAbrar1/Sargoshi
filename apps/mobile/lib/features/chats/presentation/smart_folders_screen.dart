// @summary Smart folders editor SCR-050 at /chats/folders/smart: AND/OR rules over unread, mentions, groups, people and labels, preview counts, Today pin, create, edit and delete with loading, empty, error, offline, permission, RTL and 200% states.
// SG:ORG-09 SG:ORG-10 SG:ORG-11 SG:ORG-12 SG:ORG-14 SG:ORG-15 SG:STE-22 SG:STE-23 SG:STE-24 SG:STE-25 SG:STE-43 SG:SCR-050 SG:SCR-051 SG:SCR-209 SG:SCR-210
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_chat_list_models.dart';
import '../../../data/sg_chat_management.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../application/sg_chat_management_controller.dart';
import '../application/sg_messaging_providers.dart';
import 'chat_list_widgets.dart';

class SgSmartFoldersScreen extends ConsumerWidget {
  const SgSmartFoldersScreen({super.key, this.controller});

  final SgChatManagementController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (controller != null) {
      return _SmartFoldersBody(controller: controller!);
    }
    final async = ref.watch(sgChatManagementControllerProvider);
    return async.when(
      loading: () => const _SmartFoldersScaffold(
        child: _SmartFoldersLoading(),
      ),
      error: (error, stack) => _SmartFoldersScaffold(
        child: SgChatStatePanel(
          key: const ValueKey('sg-smart-folders-error'),
          title: SgLocalizations.of(context).smartFoldersError,
          actionLabel: SgLocalizations.of(context).chatsRetry,
          onAction: () => ref.invalidate(sgChatManagementControllerProvider),
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _SmartFoldersScaffold(
            child: SgChatStatePanel(
              key: const ValueKey('sg-smart-folders-permission'),
              title: SgLocalizations.of(context).chatsPermissionDenied,
              icon: 'lock-key',
            ),
          );
        }
        return _SmartFoldersBody(controller: controller);
      },
    );
  }
}

class _SmartFoldersLoading extends StatelessWidget {
  const _SmartFoldersLoading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('sg-smart-folders-loading'),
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

class _SmartFoldersScaffold extends StatelessWidget {
  const _SmartFoldersScaffold({required this.child, this.onCreate});

  final Widget child;
  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return Scaffold(
      key: const ValueKey('sg-smart-folders-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(l10n.smartFoldersTitle),
        actions: [
          SgIconButton(
            key: const ValueKey('sg-smart-folder-create'),
            icon: 'note-pencil',
            semanticLabel: l10n.smartFoldersCreate,
            onPressed: onCreate,
          ),
        ],
      ),
      body: SafeArea(child: child),
    );
  }
}

class _SmartFoldersBody extends StatelessWidget {
  const _SmartFoldersBody({required this.controller});

  final SgChatManagementController controller;

  Future<void> _openEditor(
    BuildContext context, {
    SgSmartFolder? folder,
  }) => showSgSmartFolderEditor(context, controller, folder: folder);

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final status = controller.status;
        void create() => unawaited(_openEditor(context));
        Widget child;
        if (status == SgManagementStatus.loading) {
          child = const _SmartFoldersLoading();
        } else if (status == SgManagementStatus.error) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-smart-folders-error'),
            title: l10n.smartFoldersError,
            actionLabel: l10n.chatsRetry,
            onAction: () => unawaited(controller.refresh()),
          );
        } else if (status == SgManagementStatus.offline) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-smart-folders-offline'),
            title: l10n.chatsOffline,
            icon: 'cloud-slash',
            actionLabel: l10n.chatsRetry,
            actionKey: const ValueKey('sg-smart-folders-retry'),
            onAction: () => unawaited(controller.refresh()),
          );
        } else if (status == SgManagementStatus.permissionDenied) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-smart-folders-permission'),
            title: l10n.chatsPermissionDenied,
            icon: 'lock-key',
          );
        } else if (controller.smartFolders.isEmpty) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-smart-folders-empty'),
            title: l10n.smartFoldersEmptyTitle,
            body: l10n.smartFoldersEmptyBody,
            icon: 'funnel',
            actionLabel: l10n.smartFoldersCreate,
            actionKey: const ValueKey('sg-smart-folder-create-empty'),
            onAction: create,
          );
        } else {
          child = ListView.builder(
            key: const ValueKey('sg-smart-folders-list'),
            padding: EdgeInsets.all(SgTokens.space[3]),
            itemCount: controller.smartFolders.length,
            itemBuilder: (context, index) {
              final folder = controller.smartFolders[index];
              return _SmartFolderCard(
                folder: folder,
                count: controller.smartFolderCounts[folder.id] ?? 0,
                onEdit: () => unawaited(_openEditor(context, folder: folder)),
                onDelete: () =>
                    unawaited(controller.deleteSmartFolder(folder.id)),
                onPin: () => unawaited(controller.toggleSmartFolderPin(folder)),
              );
            },
          );
        }
        return _SmartFoldersScaffold(onCreate: create, child: child);
      },
    );
  }
}

String sgSmartFieldLabel(SgLocalizations l10n, String field) =>
    switch (field) {
      'unread' => l10n.smartFolderFieldUnread,
      'mentions' => l10n.smartFolderFieldMentions,
      'groups' => l10n.smartFolderFieldGroups,
      'people' => l10n.smartFolderFieldPeople,
      'labels' => l10n.smartFolderFieldLabels,
      _ => field,
    };

String sgSmartRuleSummary(SgLocalizations l10n, SgSmartRule rule) {
  final match = rule.match == SgSmartRuleMatch.all
      ? l10n.smartFolderMatchAll
      : l10n.smartFolderMatchAny;
  final parts = rule.fields.map((field) => sgSmartFieldLabel(l10n, field));
  return '$match · ${parts.join(' + ')}';
}

class _SmartFolderCard extends StatelessWidget {
  const _SmartFolderCard({
    required this.folder,
    required this.count,
    required this.onEdit,
    required this.onDelete,
    required this.onPin,
  });

  final SgSmartFolder folder;
  final int count;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onPin;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final color = sgLabelColor(theme, folder.color);
    return Container(
      key: ValueKey('sg-smart-folder-${folder.id}'),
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
          Wrap(
            spacing: SgTokens.space[2],
            runSpacing: SgTokens.space[1],
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SgIcon(folder.icon, size: SgTokens.space[5], color: color),
              SgBidiText(
                folder.name,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: theme.text),
                direction: Directionality.of(context),
              ),
              if (folder.pinnedToToday)
                SgChip(
                  key: ValueKey('sg-smart-folder-today-${folder.id}'),
                  label: l10n.needsReplyToday,
                  icon: 'push-pin',
                  variant: SgChipVariant.filter,
                  selected: true,
                  onSelected: (_) => onPin(),
                ),
            ],
          ),
          SizedBox(height: SgTokens.space[1]),
          SgBidiText(
            sgSmartRuleSummary(l10n, folder.rule),
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: theme.text2),
            direction: Directionality.of(context),
          ),
          SizedBox(height: SgTokens.space[1]),
          SgBidiText(
            l10n.smartFolderPreview(count),
            key: ValueKey('sg-smart-folder-count-${folder.id}'),
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: color),
            direction: Directionality.of(context),
          ),
          SizedBox(height: SgTokens.space[2]),
          Wrap(
            spacing: SgTokens.space[1],
            runSpacing: SgTokens.space[1],
            children: [
              SgTonalButton(
                key: ValueKey('sg-smart-folder-edit-${folder.id}'),
                icon: 'pencil-simple',
                label: l10n.smartFolderEdit,
                onPressed: onEdit,
              ),
              SgGhostButton(
                key: ValueKey('sg-smart-folder-pin-${folder.id}'),
                label: folder.pinnedToToday
                    ? l10n.smartFolderUnpinToday
                    : l10n.smartFolderPinToday,
                onPressed: onPin,
              ),
              SgGhostButton(
                key: ValueKey('sg-smart-folder-delete-${folder.id}'),
                icon: 'trash',
                label: l10n.smartFolderDelete,
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Create or edit a smart folder with AND/OR rule fields and a Today pin.
/// SG:ORG-10 STE-23 SCR-050
Future<void> showSgSmartFolderEditor(
  BuildContext context,
  SgChatManagementController controller, {
  SgSmartFolder? folder,
}) async {
  final l10n = SgLocalizations.of(context);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _SmartFolderEditor(
      controller: controller,
      folder: folder,
      l10n: l10n,
    ),
  );
}

class _SmartFolderEditor extends StatefulWidget {
  const _SmartFolderEditor({
    required this.controller,
    required this.folder,
    required this.l10n,
  });

  final SgChatManagementController controller;
  final SgSmartFolder? folder;
  final SgLocalizations l10n;

  @override
  State<_SmartFolderEditor> createState() => _SmartFolderEditorState();
}

class _SmartFolderEditorState extends State<_SmartFolderEditor> {
  late final TextEditingController _name;
  late SgSmartRuleMatch _match;
  late Set<String> _fields;
  late bool _pinned;
  bool _showError = false;

  @override
  void initState() {
    super.initState();
    final folder = widget.folder;
    _name = TextEditingController(text: folder?.name ?? '');
    _match = folder?.rule.match ?? SgSmartRuleMatch.all;
    _fields = <String>{...?folder?.rule.fields};
    _pinned = folder?.pinnedToToday ?? false;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty || _fields.isEmpty) {
      setState(() => _showError = true);
      return;
    }
    final folder = widget.folder;
    Navigator.of(context).pop();
    unawaited(
      widget.controller.saveSmartFolder(
        id: folder?.id,
        name: name,
        icon: folder?.icon ?? 'funnel',
        color: folder?.color ?? sgLabelColorIds.first,
        rule: SgSmartRule(
          match: _match,
          fields: SgSmartRule.fieldIds.where(_fields.contains).toList(),
          labelIds: folder?.rule.labelIds ?? const <String>[],
        ),
        pinnedToToday: _pinned,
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
      title: widget.folder == null
          ? l10n.smartFoldersCreate
          : l10n.smartFolderEdit,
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
            key: const ValueKey('sg-smart-folder-editor'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SgBidiText(
                l10n.smartFolderNameLabel,
                style: labelStyle,
                direction: Directionality.of(context),
              ),
              SizedBox(height: SgTokens.space[1]),
              SgTextField(
                key: const ValueKey('sg-smart-folder-name'),
                controller: _name,
                hintText: l10n.smartFolderNameHint,
                semanticLabel: l10n.smartFolderNameLabel,
                errorText: _showError && _name.text.trim().isEmpty
                    ? l10n.smartFolderNameLabel
                    : null,
                onChanged: (_) {
                  if (_showError) setState(() => _showError = false);
                },
              ),
              SizedBox(height: SgTokens.space[3]),
              SgBidiText(
                l10n.smartFolderMatchLabel,
                style: labelStyle,
                direction: Directionality.of(context),
              ),
              SizedBox(height: SgTokens.space[1]),
              SgSegmentedControl<SgSmartRuleMatch>(
                key: const ValueKey('sg-smart-folder-match'),
                semanticLabel: l10n.smartFolderMatchLabel,
                value: _match,
                onChanged: (value) => setState(() => _match = value),
                options: [
                  SgSegment<SgSmartRuleMatch>(
                    value: SgSmartRuleMatch.all,
                    label: l10n.smartFolderMatchAll,
                  ),
                  SgSegment<SgSmartRuleMatch>(
                    value: SgSmartRuleMatch.any,
                    label: l10n.smartFolderMatchAny,
                  ),
                ],
              ),
              SizedBox(height: SgTokens.space[3]),
              SgBidiText(
                l10n.smartFolderRuleLabel,
                style: labelStyle,
                direction: Directionality.of(context),
              ),
              SizedBox(height: SgTokens.space[1]),
              Wrap(
                spacing: SgTokens.space[1],
                runSpacing: SgTokens.space[1],
                children: [
                  for (final field in SgSmartRule.fieldIds)
                    SgChip(
                      key: ValueKey('sg-smart-field-$field'),
                      label: sgSmartFieldLabel(l10n, field),
                      variant: SgChipVariant.filter,
                      selected: _fields.contains(field),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _fields.add(field);
                          } else {
                            _fields.remove(field);
                          }
                        });
                      },
                    ),
                ],
              ),
              if (_showError && _fields.isEmpty) ...[
                SizedBox(height: SgTokens.space[1]),
                SgBidiText(
                  l10n.smartFolderRulesEmpty,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: theme.danger),
                  direction: Directionality.of(context),
                ),
              ],
              SizedBox(height: SgTokens.space[2]),
              SgToggle(
                key: const ValueKey('sg-smart-folder-pin-today'),
                semanticLabel: l10n.smartFolderPinToday,
                explanation: l10n.needsReplyToday,
                value: _pinned,
                onChanged: (value) => setState(() => _pinned = value),
              ),
              SizedBox(height: SgTokens.space[3]),
              Wrap(
                spacing: SgTokens.space[2],
                runSpacing: SgTokens.space[1],
                children: [
                  SgGhostButton(
                    key: const ValueKey('sg-smart-folder-cancel'),
                    label: l10n.smartFolderCancel,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  SgPrimaryButton(
                    key: const ValueKey('sg-smart-folder-save'),
                    label: l10n.smartFolderSave,
                    onPressed: _save,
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
