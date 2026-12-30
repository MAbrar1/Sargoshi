// @summary Saved Messages screen SCR-038 at /chats/saved: note to self with quick capture, tags and delete.
// SG:SCR-038 — saved messages screen at /chats/saved.
// SG:ORG-04 — tags, quick capture from the route/share intent; voice and file notes wait for the P08 media engine.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_organisation_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_messaging_providers.dart';
import '../application/sg_organisation_controller.dart';
import 'chat_list_widgets.dart';
import 'org_shared.dart';

class SgSavedScreen extends ConsumerStatefulWidget {
  const SgSavedScreen({super.key, this.controller, this.initialText});

  final SgOrganisationController? controller;

  /// Quick-capture text from a share intent or `/chats/saved?text=...`. SG:ORG-04
  final String? initialText;

  @override
  ConsumerState<SgSavedScreen> createState() => _SgSavedScreenState();
}

class _SgSavedScreenState extends ConsumerState<SgSavedScreen> {
  late final TextEditingController _body;
  final TextEditingController _tags = TextEditingController();

  @override
  void initState() {
    super.initState();
    _body = TextEditingController(text: widget.initialText ?? '');
  }

  @override
  void dispose() {
    _body.dispose();
    _tags.dispose();
    super.dispose();
  }

  Future<void> _add(SgOrganisationController controller) async {
    if (_body.text.trim().isEmpty) return;
    final tags = _tags.text
        .split(',')
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toList(growable: false);
    await controller.saveNote(body: _body.text, tags: tags);
    if (!mounted) return;
    if (controller.status == SgOrganisationStatus.ready ||
        controller.status == SgOrganisationStatus.empty) {
      _body.clear();
      _tags.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final explicit = widget.controller;
    if (explicit != null) {
      return _SavedBody(
        controller: explicit,
        body: _body,
        tags: _tags,
        onAdd: () => unawaited(_add(explicit)),
        onRetry: () => unawaited(explicit.loadSaved()),
      );
    }
    final async = ref.watch(sgOrganisationControllerProvider('saved'));
    return async.when(
      loading: () => SgOrgScaffold(
        screenKey: const ValueKey('sg-saved-screen'),
        title: l10n.savedTitle,
        child: const SgOrgLoading(),
      ),
      error: (error, stack) => SgOrgScaffold(
        screenKey: const ValueKey('sg-saved-screen'),
        title: l10n.savedTitle,
        child: SgChatStatePanel(
          title: l10n.orgError,
          actionLabel: l10n.chatsRetry,
          onAction: () => ref.invalidate(sgOrganisationControllerProvider('saved')),
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return SgOrgScaffold(
            screenKey: const ValueKey('sg-saved-screen'),
            title: l10n.savedTitle,
            child: SgChatStatePanel(
              title: l10n.chatsPermissionDenied,
              icon: 'lock-key',
            ),
          );
        }
        return _SavedBody(
          controller: controller,
          body: _body,
          tags: _tags,
          onAdd: () => unawaited(_add(controller)),
          onRetry: () =>
              ref.invalidate(sgOrganisationControllerProvider('saved')),
        );
      },
    );
  }
}

class _SavedBody extends StatelessWidget {
  const _SavedBody({
    required this.controller,
    required this.body,
    required this.tags,
    required this.onAdd,
    required this.onRetry,
  });

  final SgOrganisationController controller;
  final TextEditingController body;
  final TextEditingController tags;
  final VoidCallback onAdd;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final ready =
            controller.status == SgOrganisationStatus.ready ||
            controller.status == SgOrganisationStatus.empty;
        return SgOrgScaffold(
          screenKey: const ValueKey('sg-saved-screen'),
          title: l10n.savedTitle,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.all(SgTokens.space[2]),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (controller.errorCode != null)
                      Padding(
                        padding: EdgeInsets.only(bottom: SgTokens.space[1]),
                        child: SgBanner(
                          key: const ValueKey('sg-saved-error-banner'),
                          variant: SgBannerVariant.warning,
                          message: l10n.savedNoteRequired,
                        ),
                      ),
                    SgTextField(
                      key: const ValueKey('sg-saved-input'),
                      controller: body,
                      maxLines: 3,
                      hintText: l10n.savedInputHint,
                      semanticLabel: l10n.savedInputHint,
                    ),
                    SizedBox(height: SgTokens.space[1]),
                    SgTextField(
                      key: const ValueKey('sg-saved-tags-input'),
                      controller: tags,
                      hintText: l10n.savedTagsHint,
                      semanticLabel: l10n.savedTagsHint,
                    ),
                    SizedBox(height: SgTokens.space[1]),
                    SgPrimaryButton(
                      key: const ValueKey('sg-saved-add'),
                      label: l10n.savedAdd,
                      icon: 'note-pencil',
                      onPressed: onAdd,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: !ready
                    ? SgOrgStateContent(
                        status: controller.status,
                        onRetry: onRetry,
                        emptyTitle: l10n.savedEmptyTitle,
                        emptyBody: l10n.savedEmptyBody,
                        emptyIcon: 'note-pencil',
                        readyBuilder: (_) => const SizedBox.shrink(),
                      )
                    : controller.savedNotes.isEmpty
                    ? SgOrgInlineEmpty(
                        key: const ValueKey('sg-saved-empty'),
                        title: l10n.savedEmptyTitle,
                        message: l10n.savedEmptyBody,
                      )
                    : ListView.builder(
                        key: const ValueKey('sg-saved-list'),
                        padding: EdgeInsets.symmetric(
                          horizontal: SgTokens.space[2],
                        ),
                        itemCount: controller.savedNotes.length,
                        itemBuilder: (context, index) => _SavedRow(
                          note: controller.savedNotes[index],
                          onDelete: () => unawaited(
                            controller.deleteNote(
                              controller.savedNotes[index].id,
                            ),
                          ),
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

class _SavedRow extends StatelessWidget {
  const _SavedRow({required this.note, required this.onDelete});

  final SgSavedNote note;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final l10n = SgLocalizations.of(context);
    return Container(
      key: ValueKey('sg-saved-row-${note.id}'),
      margin: EdgeInsets.only(bottom: SgTokens.space[1]),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SgBidiText(
                  note.body,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: theme.text),
                ),
              ),
              SgPressable(
                key: ValueKey('sg-saved-delete-${note.id}'),
                onTap: onDelete,
                semanticLabel: l10n.savedDelete,
                minWidth: SgTokens.target.min,
                minHeight: SgTokens.target.min,
                builder: (context, state) => SgIcon(
                  'trash',
                  size: SgTokens.space[5],
                  color: theme.danger,
                ),
              ),
            ],
          ),
          if (note.tags.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: SgTokens.space[1]),
              child: Wrap(
                spacing: SgTokens.space[1],
                runSpacing: SgTokens.space[1],
                children: [
                  for (final tag in note.tags)
                    SgChip(
                      key: ValueKey('sg-saved-tag-${note.id}-$tag'),
                      label: '#$tag',
                      variant: SgChipVariant.filter,
                      selected: true,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
