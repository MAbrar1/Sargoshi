// @summary Audience lists manager SCR-208 at /chats/lists: create, edit and delete named audience lists, toggle their use for last seen, Moments, calls, Status and Broadcast, and choose members with the CMP-41 picker.
// SG:SCR-208 — audience lists manager screen at /chats/lists.
// SG:ORG-16 — named audience lists reused by Status, Moments, Broadcast, last seen and calls.
// SG:STB-26 — privacy audience lists setting.
// SG:CMP-41 — audience picker for choosing list members.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_spaces_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../application/sg_messaging_providers.dart';
import '../application/sg_spaces_controller.dart';
import 'audience_picker_sheet.dart';
import 'chat_list_widgets.dart';
import 'spaces_widgets.dart';

class SgAudienceListsScreen extends ConsumerWidget {
  const SgAudienceListsScreen({super.key, this.controller});

  final SgSpacesController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = SgLocalizations.of(context);
    if (controller != null) {
      return _AudienceListsBody(controller: controller!);
    }
    final async = ref.watch(sgSpacesControllerProvider);
    return async.when(
      loading: () => _AudienceScaffold(
        l10n: l10n,
        child: const _AudienceLoading(),
      ),
      error: (error, stack) => _AudienceScaffold(
        l10n: l10n,
        child: SgChatStatePanel(
          key: const ValueKey('sg-audience-error'),
          title: l10n.audienceError,
          actionLabel: l10n.chatsRetry,
          onAction: () => ref.invalidate(sgSpacesControllerProvider),
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _AudienceScaffold(
            l10n: l10n,
            child: SgChatStatePanel(
              key: const ValueKey('sg-audience-permission'),
              title: l10n.audiencePermission,
              icon: 'lock-key',
            ),
          );
        }
        return _AudienceListsBody(controller: controller);
      },
    );
  }
}

class _AudienceLoading extends StatelessWidget {
  const _AudienceLoading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('sg-audience-loading'),
      padding: EdgeInsets.all(SgTokens.space[3]),
      child: const Column(
        children: [
          SgSkeleton(variant: SgSkeletonVariant.card),
          SgSkeleton(variant: SgSkeletonVariant.listRow),
        ],
      ),
    );
  }
}

class _AudienceScaffold extends StatelessWidget {
  const _AudienceScaffold({
    required this.l10n,
    required this.child,
    this.onAdd,
    this.addKey,
  });

  final SgLocalizations l10n;
  final Widget child;
  final VoidCallback? onAdd;
  final Key? addKey;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return Scaffold(
      key: const ValueKey('sg-audience-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(l10n.audienceListsTitle),
        actions: [
          if (onAdd != null)
            SgIconButton(
              key: addKey,
              icon: 'note-pencil',
              semanticLabel: l10n.audienceCreate,
              onPressed: onAdd,
            ),
        ],
      ),
      body: SafeArea(child: child),
    );
  }
}

Future<void> _openAudienceEditor(
  BuildContext context,
  SgSpacesController controller, {
  SgAudienceList? list,
}) {
  return showSgBottomSheet<void>(
    context,
    builder: (_) => _AudienceEditorSheet(controller: controller, list: list),
  );
}

Future<void> _confirmAudienceDelete(
  BuildContext context,
  SgSpacesController controller,
  SgAudienceList list,
) async {
  final l10n = SgLocalizations.of(context);
  final confirmed = await showSgDialog(
    context,
    title: l10n.audienceDeleteTitle,
    message: l10n.audienceDeleteBody,
    confirmLabel: l10n.audienceDelete,
    cancelLabel: l10n.spaceCancel,
  );
  if (!confirmed) return;
  await controller.deleteAudienceList(list.id);
}

class _AudienceListsBody extends StatelessWidget {
  const _AudienceListsBody({required this.controller});

  final SgSpacesController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final status = controller.status;
        final empty =
            (status == SgSpacesStatus.ready ||
                status == SgSpacesStatus.empty) &&
            controller.audienceLists.isEmpty;
        final ready = (status == SgSpacesStatus.ready ||
                status == SgSpacesStatus.empty) &&
            !empty;
        Widget child;
        if (status == SgSpacesStatus.loading) {
          child = const _AudienceLoading();
        } else if (status == SgSpacesStatus.error) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-audience-error'),
            title: l10n.audienceError,
            actionLabel: l10n.chatsRetry,
            onAction: () => unawaited(controller.refresh()),
          );
        } else if (status == SgSpacesStatus.offline) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-audience-offline'),
            title: l10n.audienceOffline,
            icon: 'cloud-slash',
            actionLabel: l10n.chatsRetry,
            onAction: () => unawaited(controller.refresh()),
          );
        } else if (status == SgSpacesStatus.permissionDenied) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-audience-permission'),
            title: l10n.audiencePermission,
            icon: 'lock-key',
          );
        } else if (empty) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-audience-empty'),
            title: l10n.audienceEmptyTitle,
            body: l10n.audienceEmptyBody,
            icon: 'list-checks',
            actionLabel: l10n.audienceCreate,
            actionKey: const ValueKey('sg-audience-empty-create'),
            onAction: () =>
                unawaited(_openAudienceEditor(context, controller)),
          );
        } else if (ready) {
          child = ListView(
            key: const ValueKey('sg-audience-list'),
            padding: EdgeInsets.all(SgTokens.space[3]),
            children: <Widget>[
              SgBidiText(
                l10n.audienceListsBody,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: theme.text2),
                direction: Directionality.of(context),
              ),
              SizedBox(height: SgTokens.space[2]),
              for (final list in controller.audienceLists)
                Padding(
                  padding: EdgeInsets.only(bottom: SgTokens.space[2]),
                  child: _AudienceCard(
                    key: ValueKey('sg-audience-card-${list.id}'),
                    list: list,
                    controller: controller,
                  ),
                ),
            ],
          );
        } else {
          child = const _AudienceLoading();
        }
        return _AudienceScaffold(
          l10n: l10n,
          onAdd: ready || empty
              ? () => unawaited(_openAudienceEditor(context, controller))
              : null,
          addKey: const ValueKey('sg-audience-create-top'),
          child: Column(
            children: [
              if (controller.offlineBanner)
                Padding(
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  child: SgBanner(
                    key: const ValueKey('sg-audience-offline-banner'),
                    variant: SgBannerVariant.warning,
                    message: l10n.audienceOffline,
                    actionLabel: l10n.chatsRetry,
                    onAction: () => unawaited(controller.refresh()),
                  ),
                ),
              if (controller.permissionBanner)
                Padding(
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  child: SgBanner(
                    key: const ValueKey('sg-audience-permission-banner'),
                    variant: SgBannerVariant.warning,
                    message: l10n.audiencePermission,
                  ),
                ),
              Expanded(child: child),
            ],
          ),
        );
      },
    );
  }
}

class _AudienceCard extends StatelessWidget {
  const _AudienceCard({
    super.key,
    required this.list,
    required this.controller,
  });

  final SgAudienceList list;
  final SgSpacesController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final labelStyle = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: theme.text2);
    return Container(
      decoration: BoxDecoration(
        color: theme.s1,
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
        border: Border.all(color: theme.line),
      ),
      padding: EdgeInsets.all(SgTokens.space[3]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SgSpaceColorDot(colorId: list.color, size: 16),
              SizedBox(width: SgTokens.space[2]),
              Expanded(
                child: SgBidiText(
                  list.name,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(color: theme.text),
                  direction: Directionality.of(context),
                ),
              ),
              SgIconButton(
                key: ValueKey('sg-audience-edit-${list.id}'),
                icon: 'pencil-simple',
                semanticLabel: l10n.audienceEdit,
                onPressed: () => unawaited(
                  _openAudienceEditor(context, controller, list: list),
                ),
              ),
              SgIconButton(
                key: ValueKey('sg-audience-delete-${list.id}'),
                icon: 'trash',
                semanticLabel: l10n.audienceDelete,
                onPressed: () =>
                    unawaited(_confirmAudienceDelete(context, controller, list)),
              ),
            ],
          ),
          SgBidiText(
            list.members.isEmpty
                ? l10n.audienceMembersNone
                : l10n.audienceMembersCount(list.members.length),
            key: ValueKey('sg-audience-members-${list.id}'),
            style: labelStyle,
            direction: Directionality.of(context),
          ),
          if (list.members.isNotEmpty)
            SgBidiText(
              list.members.join(', '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: theme.text),
              direction: Directionality.of(context),
            ),
          SizedBox(height: SgTokens.space[1]),
          for (final use in SgAudienceUse.values)
            SgToggle(
              key: ValueKey('sg-audience-use-${list.id}-${use.name}'),
              semanticLabel: sgAudienceUseName(l10n, use),
              explanation: sgAudienceUseName(l10n, use),
              value: list.uses(use),
              onChanged: (value) => unawaited(
                controller.setAudienceUse(list, use, value),
              ),
            ),
        ],
      ),
    );
  }
}

class _AudienceEditorSheet extends StatefulWidget {
  const _AudienceEditorSheet({required this.controller, this.list});

  final SgSpacesController controller;
  final SgAudienceList? list;

  @override
  State<_AudienceEditorSheet> createState() => _AudienceEditorSheetState();
}

class _AudienceEditorSheetState extends State<_AudienceEditorSheet> {
  late final TextEditingController _name;
  late String _color;
  late Set<String> _members;
  String? _nameError;
  String? _notice;
  SgAudienceList? _saved;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final list = widget.list;
    _name = TextEditingController(text: list?.name ?? '');
    _color = list?.color ?? sgSpaceColorIds.first;
    _members = Set<String>.of(list?.members ?? const <String>[]);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _choosePeople() async {
    final picked = await showSgAudiencePicker(
      context,
      lists: const <SgAudienceList>[],
      people: widget.controller.contacts,
      initial: SgAudienceSelection(people: _members),
      enableLists: false,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _members = picked.people;
    });
  }

  Future<void> _save(SgLocalizations l10n) async {
    if (_saving) return;
    final trimmed = _name.text.trim();
    if (!sgValidAudienceListName(trimmed)) {
      setState(() {
        _nameError = l10n.audienceNameError;
      });
      return;
    }
    setState(() {
      _saving = true;
      _nameError = null;
      _notice = null;
    });
    final existing = _saved ?? widget.list;
    SgAudienceList? target = existing;
    if (existing == null) {
      final created = await widget.controller.createAudienceList(
        name: trimmed,
        color: _color,
      );
      if (created == null) {
        if (!mounted) return;
        setState(() {
          _saving = false;
          _notice = sgSpacesFailureText(l10n, widget.controller);
        });
        return;
      }
      _saved = created;
      target = created;
    } else {
      final updated = existing.copyWith(
        name: trimmed,
        color: _color,
        members: _members.toList(growable: false),
      );
      final ok = await widget.controller.saveAudienceList(updated);
      if (!ok) {
        if (!mounted) return;
        setState(() {
          _saving = false;
          _notice = sgSpacesFailureText(l10n, widget.controller);
        });
        return;
      }
      _saved = updated;
      target = updated;
    }
    final membersOk = await widget.controller.setAudienceMembers(
      target,
      _members,
    );
    if (!membersOk) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _notice = sgSpacesFailureText(l10n, widget.controller);
      });
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final list = widget.list;
    final sectionStyle = Theme.of(
      context,
    ).textTheme.labelMedium?.copyWith(color: theme.text2);
    final title = list == null ? l10n.audienceCreate : l10n.audienceEdit;
    return SgBottomSheet(
      key: const ValueKey('sg-audience-editor'),
      title: title,
      onClose: () => Navigator.of(context).pop(),
      closeLabel: l10n.spaceCancel,
      semanticLabel: title,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(SgTokens.space[3]),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SgTextField(
              key: const ValueKey('sg-audience-name'),
              controller: _name,
              hintText: l10n.audienceNameLabel,
              semanticLabel: l10n.audienceNameLabel,
              errorText: _nameError,
              maxLength: sgAudienceListNameMax,
              onChanged: (_) => setState(() {
                _nameError = null;
              }),
            ),
            SizedBox(height: SgTokens.space[2]),
            SgBidiText(l10n.spaceColorLabel, style: sectionStyle),
            SizedBox(height: SgTokens.space[1]),
            Wrap(
              spacing: SgTokens.space[2],
              runSpacing: SgTokens.space[2],
              children: <Widget>[
                for (final color in sgSpaceColorIds)
                  SgChip(
                    key: ValueKey('sg-audience-color-$color'),
                    label: sgLabelColorName(l10n, color),
                    selected: _color == color,
                    onSelected: (_) => setState(() {
                      _color = color;
                    }),
                  ),
              ],
            ),
            SizedBox(height: SgTokens.space[3]),
            SgBidiText(l10n.audienceMembersLabel, style: sectionStyle),
            SizedBox(height: SgTokens.space[1]),
            if (_members.isEmpty)
              SgBidiText(
                l10n.audienceMembersNone,
                key: const ValueKey('sg-audience-editor-members-empty'),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: theme.text2),
                direction: Directionality.of(context),
              )
            else
              Wrap(
                spacing: SgTokens.space[1],
                runSpacing: SgTokens.space[1],
                children: <Widget>[
                  for (final member in _members)
                    SgChip(
                      key: ValueKey('sg-audience-member-$member'),
                      label: member,
                      variant: SgChipVariant.input,
                      onDeleted: () => setState(() {
                        _members.remove(member);
                      }),
                    ),
                ],
              ),
            SizedBox(height: SgTokens.space[2]),
            SgTonalButton(
              key: const ValueKey('sg-audience-choose-people'),
              label: l10n.audiencePickPeople,
              icon: 'users-three',
              onPressed: () => unawaited(_choosePeople()),
            ),
            if (_notice != null) ...<Widget>[
              SizedBox(height: SgTokens.space[2]),
              Semantics(
                liveRegion: true,
                child: SgBidiText(
                  _notice!,
                  key: const ValueKey('sg-audience-editor-notice'),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: theme.danger),
                  direction: Directionality.of(context),
                ),
              ),
            ],
            SizedBox(height: SgTokens.space[3]),
            SgPrimaryButton(
              key: const ValueKey('sg-audience-save'),
              label: l10n.spaceSave,
              icon: 'seal-check',
              loading: _saving,
              onPressed: () => unawaited(_save(l10n)),
            ),
          ],
        ),
      ),
    );
  }
}
