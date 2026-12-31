// @summary Saved Messages screen SCR-038 at /chats/saved: quick capture, tags, voice notes, files from share sheet and widget, and all states.
// SG:SCR-038 — Saved Messages screen at /chats/saved.
// SG:ORG-04 — tags, voice, files and quick capture from share sheet and widget.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_organisation.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../application/sg_organisation_controller.dart';
import '../application/sg_organisation_providers.dart';
import 'chat_list_widgets.dart';

class SgSavedScreen extends ConsumerStatefulWidget {
  const SgSavedScreen({super.key, this.controller});

  final SgSavedController? controller;

  @override
  ConsumerState<SgSavedScreen> createState() => _SgSavedScreenState();
}

class _SgSavedScreenState extends ConsumerState<SgSavedScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final controller = widget.controller;
      if (controller != null) {
        unawaited(controller.consumeQuickCapture());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.controller != null) {
      return _SavedBody(controller: widget.controller!);
    }
    final l10n = SgLocalizations.of(context);
    final async = ref.watch(sgSavedControllerProvider);
    return async.when(
      loading: () => const _SavedScaffold(child: _SavedLoading()),
      error: (error, stack) => _SavedScaffold(
        child: SgChatStatePanel(
          key: const ValueKey('sg-saved-error'),
          title: l10n.savedError,
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _SavedScaffold(
            child: SgChatStatePanel(
              key: const ValueKey('sg-saved-permission'),
              title: l10n.savedPermission,
              icon: 'lock-key',
            ),
          );
        }
        unawaited(controller.consumeQuickCapture());
        return _SavedBody(controller: controller);
      },
    );
  }
}

class _SavedLoading extends StatelessWidget {
  const _SavedLoading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('sg-saved-loading'),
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

class _SavedScaffold extends StatelessWidget {
  const _SavedScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return Scaffold(
      key: const ValueKey('sg-saved-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: SgBidiText(l10n.savedTitle),
      ),
      body: SafeArea(child: child),
    );
  }
}

class _SavedBody extends StatefulWidget {
  const _SavedBody({required this.controller});

  final SgSavedController controller;

  @override
  State<_SavedBody> createState() => _SavedBodyState();
}

class _SavedBodyState extends State<_SavedBody> {
  final TextEditingController _capture = TextEditingController();
  final TextEditingController _tag = TextEditingController();

  SgSavedController get _controller => widget.controller;

  @override
  void dispose() {
    _capture.dispose();
    _tag.dispose();
    super.dispose();
  }

  Future<void> _sendCapture() async {
    final text = _capture.text.trim();
    if (text.isEmpty) return;
    await _controller.quickCapture(text);
    _capture.clear();
  }

  Future<void> _addTag(SgSavedItem item) async {
    _tag.clear();
    final l10n = SgLocalizations.of(context);
    final tag = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SgBottomSheet(
        title: l10n.savedTagAdd,
        onClose: () => Navigator.of(sheetContext).pop(),
        closeLabel: l10n.chatMenuClose,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            SgTokens.space[3],
            0,
            SgTokens.space[3],
            SgTokens.space[3],
          ),
          child: Column(
            key: const ValueKey('sg-saved-tag-sheet'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SgTextField(
                key: const ValueKey('sg-saved-tag-input'),
                controller: _tag,
                hintText: l10n.savedTagHint,
                semanticLabel: l10n.savedTagHint,
              ),
              SizedBox(height: SgTokens.space[2]),
              SgPrimaryButton(
                key: const ValueKey('sg-saved-tag-save'),
                label: l10n.savedTagAdd,
                onPressed: () =>
                    Navigator.of(sheetContext).pop(_tag.text.trim()),
              ),
            ],
          ),
        ),
      ),
    );
    if (tag == null || tag.isEmpty || !mounted) return;
    await _controller.addTag(item, tag);

  }

  String _durationLabel(int? durationMs) {
    if (durationMs == null || durationMs <= 0) return '';
    final seconds = durationMs ~/ 1000;
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final status = _controller.status;
        Widget child;
        if (status == SgOrgStatus.loading) {
          child = const _SavedLoading();
        } else if (status == SgOrgStatus.error) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-saved-error'),
            title: l10n.savedError,
            actionLabel: l10n.chatsRetry,
            onAction: () => unawaited(_controller.refresh()),
          );
        } else if (status == SgOrgStatus.offline) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-saved-offline'),
            title: l10n.chatsOffline,
            icon: 'cloud-slash',
            actionLabel: l10n.chatsRetry,
            onAction: () => unawaited(_controller.refresh()),
          );
        } else if (status == SgOrgStatus.permissionDenied) {
          child = SgChatStatePanel(
            key: const ValueKey('sg-saved-permission'),
            title: l10n.chatsPermissionDenied,
            icon: 'lock-key',
          );
        } else {
          final visible = _controller.visibleItems;
          child = Column(
            children: [
              Padding(
                padding: EdgeInsets.all(SgTokens.space[2]),
                child: Row(
                  children: [
                    Expanded(
                      child: SgTextField(
                        key: const ValueKey('sg-saved-capture-input'),
                        controller: _capture,
                        hintText: l10n.savedCaptureHint,
                        semanticLabel: l10n.savedCaptureHint,
                        onChanged: _controller.setCaptureText,
                      ),
                    ),
                    SgIconButton(
                      key: const ValueKey('sg-saved-voice'),
                      icon: 'microphone',
                      variant: SgIconButtonVariant.toggle,
                      selected: _controller.recording,
                      semanticLabel: _controller.recording
                          ? l10n.savedVoiceStop
                          : l10n.savedVoiceStart,
                      onPressed: () =>
                          unawaited(_controller.toggleVoiceRecording()),
                    ),
                    SgIconButton(
                      key: const ValueKey('sg-saved-capture-send'),
                      icon: 'paper-plane-tilt',
                      semanticLabel: l10n.savedCaptureSend,
                      onPressed: _controller.busy
                          ? null
                          : () => unawaited(_sendCapture()),
                    ),
                  ],
                ),
              ),
              if (_controller.allTags.isNotEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: SgTokens.space[2],
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Wrap(
                      spacing: SgTokens.space[1],
                      runSpacing: SgTokens.space[1],
                      children: [
                        for (final tag in _controller.allTags)
                          SgChip(
                            key: ValueKey('sg-saved-filter-$tag'),
                            label: '#$tag',
                            variant: SgChipVariant.filter,
                            selected: _controller.tagFilter == tag,
                            onSelected: (_) => _controller.setTagFilter(tag),
                          ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: _controller.items.isEmpty
                    ? SgChatStatePanel(
                        key: const ValueKey('sg-saved-empty'),
                        title: l10n.savedEmptyTitle,
                        body: l10n.savedEmptyBody,
                        icon: 'note-pencil',
                      )
                    : visible.isEmpty
                    ? SgChatStatePanel(
                        key: const ValueKey('sg-saved-no-results'),
                        title: l10n.savedNoResults,
                        icon: 'magnifying-glass',
                      )
                    : ListView.builder(
                        key: const ValueKey('sg-saved-list'),
                        padding: EdgeInsets.all(SgTokens.space[2]),
                        itemCount: visible.length,
                        itemBuilder: (context, index) {
                          final item = visible[index];
                          final title = item.kind == SgSavedKind.text
                              ? item.body
                              : (item.attachmentName ??
                                    (item.kind == SgSavedKind.voice
                                        ? l10n.savedVoiceLabel
                                        : l10n.savedFileLabel));
                          final icon = switch (item.kind) {
                            SgSavedKind.text => 'note-pencil',
                            SgSavedKind.voice => 'microphone',
                            SgSavedKind.file => 'file-text',
                          };
                          final duration = _durationLabel(item.durationMs);
                          return Container(
                            key: ValueKey('sg-saved-item-${item.id}'),
                            margin: EdgeInsets.only(bottom: SgTokens.space[1]),
                            padding: EdgeInsets.all(SgTokens.space[2]),
                            decoration: BoxDecoration(
                              color: theme.s1,
                              borderRadius: BorderRadius.circular(
                                SgTokens.radius['button']!,
                              ),
                              border: Border.all(color: theme.line),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    SgIcon(
                                      icon,
                                      size: SgTokens.space[5],
                                      color: theme.accentFill,
                                    ),
                                    SizedBox(width: SgTokens.space[2]),
                                    Expanded(
                                      child: SgBidiText(
                                        title,
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        direction: Directionality.of(context),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(color: theme.text),
                                      ),
                                    ),
                                    if (duration.isNotEmpty)
                                      Padding(
                                        padding: EdgeInsets.only(
                                          left: SgTokens.space[1],
                                        ),
                                        child: SgBidiText(
                                          duration,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall
                                              ?.copyWith(color: theme.text2),
                                        ),
                                      ),
                                    SgIconButton(
                                      key: ValueKey(
                                        'sg-saved-delete-${item.id}',
                                      ),
                                      icon: 'trash',
                                      semanticLabel: l10n.savedDelete,
                                      onPressed: _controller.busy
                                          ? null
                                          : () => unawaited(
                                              _controller.deleteItem(item.id),
                                            ),
                                    ),
                                  ],
                                ),
                                if (item.tags.isNotEmpty || true) ...[
                                  SizedBox(height: SgTokens.space[1]),
                                  Wrap(
                                    spacing: SgTokens.space[1],
                                    runSpacing: SgTokens.space[1],
                                    children: [
                                      for (final tag in item.tags)
                                        SgChip(
                                          key: ValueKey(
                                            'sg-saved-tag-${item.id}-$tag',
                                          ),
                                          label: '#$tag',
                                          variant: SgChipVariant.filter,
                                          selected:
                                              _controller.tagFilter == tag,
                                          onSelected: (_) =>
                                              _controller.setTagFilter(tag),
                                        ),
                                      SgChip(
                                        key: ValueKey(
                                          'sg-saved-tag-add-${item.id}',
                                        ),
                                        label: l10n.savedTagAdd,
                                        icon: 'note-pencil',
                                        variant: SgChipVariant.assist,
                                        onPressed: _controller.busy
                                            ? null
                                            : () => unawaited(_addTag(item)),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        }
        return _SavedScaffold(child: child);
      },
    );
  }
}
