// @summary Advanced search filters overlay SCR-046: natural phrase, person, chat, date range, jump to date, type, has link/file filters, saved searches pinned to Today and results with all states.
// SG:SCR-046 — advanced search filters overlay.
// SG:MSG-22 — filters, natural phrases, date jump, empty-query filter search, saved searches pinned to Today.
// SG:MSG-36 — results come from cross-script search over the on-device index.
// SG:LOC-13 STL-07 — result dates use the local date style when Pakistani formats is On.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/sg_pakistani_formats.dart';
import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_search_depth.dart';
import '../../../data/sg_search_repository.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_advanced_search_controller.dart';
import 'search_screen.dart';

/// Opens the advanced search filters overlay SCR-046. SG:MSG-22 SG:SCR-046
Future<void> showSgAdvancedSearchOverlay(
  BuildContext context, {
  required SgAdvancedSearchController controller,
  void Function(SgSearchHit hit)? onOpen,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => _SgAdvancedSearchDialog(
      controller: controller,
      onOpen: onOpen,
    ),
  );
}

class _SgAdvancedSearchDialog extends StatefulWidget {
  const _SgAdvancedSearchDialog({required this.controller, this.onOpen});

  final SgAdvancedSearchController controller;
  final void Function(SgSearchHit hit)? onOpen;

  @override
  State<_SgAdvancedSearchDialog> createState() =>
      _SgAdvancedSearchDialogState();
}

class _SgAdvancedSearchDialogState extends State<_SgAdvancedSearchDialog> {
  final TextEditingController _phrase = TextEditingController();
  final TextEditingController _person = TextEditingController();
  final TextEditingController _saveName = TextEditingController();

  @override
  void initState() {
    super.initState();
    _person.text = widget.controller.filters.person ?? '';
  }

  @override
  void dispose() {
    _phrase.dispose();
    _person.dispose();
    _saveName.dispose();
    super.dispose();
  }

  String _tagLabel(SgLocalizations l10n, String key) => switch (key) {
    'photo' => l10n.advancedSearchTagPhoto,
    'voice' => l10n.advancedSearchTagVoice,
    'file' => l10n.advancedSearchTagFile,
    'link' => l10n.advancedSearchTagLink,
    'person' => l10n.advancedSearchTagPerson,
    'today' => l10n.advancedSearchTagToday,
    'yesterday' => l10n.advancedSearchTagYesterday,
    'lastWeek' => l10n.advancedSearchTagLastWeek,
    'lastMonth' => l10n.advancedSearchTagLastMonth,
    'lastEid' => l10n.advancedSearchTagLastEid,
    _ => key,
  };

  Future<void> _applyPhrase() async {
    final parsed = await widget.controller.applyNaturalPhrase(_phrase.text);
    if (!mounted) return;
    setState(() {
      _person.text = parsed.filters.person ?? '';
    });
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final controller = widget.controller;
    final filters = controller.filters;
    final now = DateTime.now();
    final initialMs = isFrom ? filters.fromMs : filters.toMs;
    final initial = initialMs == null
        ? now
        : DateTime.fromMillisecondsSinceEpoch(initialMs);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    final range = sgLocalDayRange(picked);
    final next = isFrom
        ? filters.copyWith(fromMs: range.$1)
        : filters.copyWith(toMs: range.$2);
    await controller.search(filters: next);
  }

  Future<void> _jumpToDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    await widget.controller.jumpToDate(picked);
  }

  Future<void> _applyFilters() async {
    final person = _person.text.trim();
    final next = widget.controller.filters.copyWith(
      person: person.isEmpty ? null : person,
      clearPerson: person.isEmpty,
    );
    await widget.controller.search(filters: next);
  }

  Future<void> _saveSearch() async {
    final saved = await widget.controller.saveCurrent(_saveName.text);
    if (!mounted || saved == null) return;
    _saveName.clear();
  }

  String _formatDate(BuildContext context, int ms) {
    final date = DateTime.fromMillisecondsSinceEpoch(ms);
    final urdu = Localizations.localeOf(context).languageCode == 'ur';
    return widget.controller.pakistaniFormats
        ? sgFormatLocalDate(date, urdu: urdu)
        : sgFormatLocalShortDate(date);
  }

  Widget _label(BuildContext context, String text) => Padding(
    padding: EdgeInsets.only(top: SgTokens.space[2], bottom: SgTokens.space[0]),
    child: SgBidiText(
      text,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: SgTheme.of(context).text2,
        fontWeight: FontWeight.w600,
      ),
      direction: Directionality.of(context),
    ),
  );

  Widget _statePanel(
    BuildContext context,
    SgLocalizations l10n, {
    required String key,
    required String title,
    String? body,
    String? icon,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final theme = SgTheme.of(context);
    return Padding(
      key: ValueKey(key),
      padding: EdgeInsets.all(SgTokens.space[4]),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SgIcon(
            icon ?? 'funnel',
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
    );
  }

  Widget _filters(
    BuildContext context,
    SgLocalizations l10n,
    SgAdvancedSearchController controller,
  ) {
    final theme = SgTheme.of(context);
    final filters = controller.filters;
    final urdu = Localizations.localeOf(context).languageCode == 'ur';
    String dateLabel(int ms, {required bool isFrom}) {
      final date = DateTime.fromMillisecondsSinceEpoch(ms);
      final text = controller.pakistaniFormats
          ? sgFormatLocalDate(date, urdu: urdu)
          : sgFormatLocalShortDate(date);
      return isFrom
          ? l10n.advancedSearchFromDate(text)
          : l10n.advancedSearchToDate(text);
    }

    return Column(
      key: const ValueKey('sg-advanced-search-filters'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label(context, l10n.advancedSearchPhraseLabel),
        SgTextField(
          key: const ValueKey('sg-advanced-search-phrase'),
          controller: _phrase,
          hintText: l10n.advancedSearchPhraseHint,
          semanticLabel: l10n.advancedSearchPhraseLabel,
          prefixIcon: 'magic-wand',
        ),
        SizedBox(height: SgTokens.space[1]),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SgTonalButton(
            key: const ValueKey('sg-advanced-search-phrase-apply'),
            label: l10n.advancedSearchPhraseApply,
            onPressed: () => unawaited(_applyPhrase()),
          ),
        ),
        if (controller.understood.isNotEmpty) ...[
          SizedBox(height: SgTokens.space[1]),
          Wrap(
            key: const ValueKey('sg-advanced-search-understood'),
            spacing: SgTokens.space[1],
            runSpacing: SgTokens.space[0],
            children: [
              for (final tag in controller.understood)
                Container(
                  key: ValueKey('sg-advanced-understood-$tag'),
                  padding: EdgeInsets.symmetric(
                    horizontal: SgTokens.space[1],
                    vertical: SgTokens.space[0],
                  ),
                  decoration: BoxDecoration(
                    color: theme.accentFill.withValues(
                      alpha: SgTokens.opacity.softTint,
                    ),
                    borderRadius: BorderRadius.circular(
                      SgTokens.radius['button']!,
                    ),
                  ),
                  child: SgBidiText(
                    _tagLabel(l10n, tag),
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(color: theme.accentFill),
                  ),
                ),
            ],
          ),
        ],
        _label(context, l10n.advancedSearchPersonLabel),
        SgTextField(
          key: const ValueKey('sg-advanced-search-person'),
          controller: _person,
          hintText: l10n.advancedSearchPersonHint,
          semanticLabel: l10n.advancedSearchPersonLabel,
          prefixIcon: 'person-simple-circle',
        ),
        _label(context, l10n.advancedSearchChatLabel),
        Wrap(
          key: const ValueKey('sg-advanced-search-chats'),
          spacing: SgTokens.space[1],
          runSpacing: SgTokens.space[0],
          children: [
            SgChip(
              key: const ValueKey('sg-advanced-search-chat-all'),
              label: l10n.advancedSearchChatAll,
              variant: SgChipVariant.filter,
              selected: filters.chatId == null,
              onSelected: (_) => unawaited(
                controller.search(filters: filters.copyWith(clearChatId: true)),
              ),
            ),
            for (final chat in controller.chats.take(12))
              SgChip(
                key: ValueKey('sg-advanced-search-chat-${chat.id}'),
                label: chat.title,
                variant: SgChipVariant.filter,
                selected: filters.chatId == chat.id,
                onSelected: (_) => unawaited(
                  controller.search(
                    filters: filters.copyWith(chatId: chat.id),
                  ),
                ),
              ),
          ],
        ),
        _label(context, l10n.advancedSearchDatesLabel),
        Wrap(
          spacing: SgTokens.space[1],
          runSpacing: SgTokens.space[1],
          children: [
            SgTonalButton(
              key: const ValueKey('sg-advanced-search-from'),
              label: filters.fromMs == null
                  ? l10n.advancedSearchPickFrom
                  : dateLabel(filters.fromMs!, isFrom: true),
              onPressed: () => unawaited(_pickDate(isFrom: true)),
            ),
            SgTonalButton(
              key: const ValueKey('sg-advanced-search-to'),
              label: filters.toMs == null
                  ? l10n.advancedSearchPickTo
                  : dateLabel(filters.toMs!, isFrom: false),
              onPressed: () => unawaited(_pickDate(isFrom: false)),
            ),
            SgGhostButton(
              key: const ValueKey('sg-advanced-search-jump'),
              label: l10n.advancedSearchJumpAction,
              onPressed: () => unawaited(_jumpToDate()),
            ),
          ],
        ),
        _label(context, l10n.advancedSearchTypeLabel),
        Wrap(
          key: const ValueKey('sg-advanced-search-type'),
          spacing: SgTokens.space[1],
          runSpacing: SgTokens.space[0],
          children: [
            for (final type in SgSearchType.values)
              SgChip(
                key: ValueKey('sg-advanced-type-${type.wireValue}'),
                label: switch (type) {
                  SgSearchType.any => l10n.advancedSearchTypeAny,
                  SgSearchType.text => l10n.advancedSearchTypeText,
                  SgSearchType.voice => l10n.advancedSearchTypeVoice,
                  SgSearchType.photo => l10n.advancedSearchTypePhoto,
                  SgSearchType.file => l10n.advancedSearchTypeFile,
                },
                variant: SgChipVariant.filter,
                selected: filters.type == type,
                onSelected: (_) => unawaited(
                  controller.search(filters: filters.copyWith(type: type)),
                ),
              ),
          ],
        ),
        SizedBox(height: SgTokens.space[1]),
        Row(
          children: [
            Expanded(
              child: SgToggle(
                key: const ValueKey('sg-advanced-search-has-link'),
                semanticLabel: l10n.advancedSearchHasLink,
                explanation: l10n.advancedSearchHasLink,
                value: filters.hasLink,
                onChanged: (value) => unawaited(
                  controller.search(filters: filters.copyWith(hasLink: value)),
                ),
              ),
            ),
            SizedBox(width: SgTokens.space[2]),
            Expanded(
              child: SgToggle(
                key: const ValueKey('sg-advanced-search-has-file'),
                semanticLabel: l10n.advancedSearchHasFile,
                explanation: l10n.advancedSearchHasFile,
                value: filters.hasFile,
                onChanged: (value) => unawaited(
                  controller.search(filters: filters.copyWith(hasFile: value)),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: SgTokens.space[1]),
        Wrap(
          spacing: SgTokens.space[1],
          runSpacing: SgTokens.space[1],
          children: [
            SgTonalButton(
              key: const ValueKey('sg-advanced-search-apply'),
              label: l10n.advancedSearchApply,
              onPressed: () => unawaited(_applyFilters()),
            ),
            SgGhostButton(
              key: const ValueKey('sg-advanced-search-reset'),
              label: l10n.advancedSearchReset,
              onPressed: () {
                _phrase.clear();
                _person.clear();
                setState(controller.reset);
              },
            ),
          ],
        ),
        _label(context, l10n.advancedSearchSave),
        SgTextField(
          key: const ValueKey('sg-advanced-search-save-name'),
          controller: _saveName,
          hintText: l10n.advancedSearchSaveNameHint,
          semanticLabel: l10n.advancedSearchSaveNameHint,
          prefixIcon: 'star',
        ),
        SizedBox(height: SgTokens.space[1]),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SgTonalButton(
            key: const ValueKey('sg-advanced-search-save'),
            label: l10n.advancedSearchSave,
            onPressed: () => unawaited(_saveSearch()),
          ),
        ),
        _label(context, l10n.advancedSearchSavedTitle),
        if (controller.saved.isEmpty)
          SgBidiText(
            l10n.advancedSearchSavedEmpty,
            key: const ValueKey('sg-advanced-search-saved-empty'),
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: theme.text2),
            direction: Directionality.of(context),
          )
        else
          for (final saved in controller.saved)
            Container(
              key: ValueKey('sg-advanced-search-saved-${saved.id}'),
              margin: EdgeInsets.only(bottom: SgTokens.space[1]),
              padding: EdgeInsets.all(SgTokens.space[1]),
              decoration: BoxDecoration(
                color: theme.s1,
                borderRadius: BorderRadius.circular(SgTokens.radius['button']!),
                border: Border.all(color: theme.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SgPressable(
                    key: ValueKey('sg-advanced-search-saved-apply-${saved.id}'),
                    semanticLabel: saved.name,
                    onTap: () {
                      _phrase.text = saved.query;
                      _person.text = saved.filters.person ?? '';
                      unawaited(controller.applySaved(saved));
                    },
                    borderRadius: BorderRadius.circular(
                      SgTokens.radius['button']!,
                    ),
                    builder: (context, state) => Padding(
                      padding: EdgeInsets.all(SgTokens.space[1]),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SgBidiText(
                            saved.name,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: theme.text,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          if (saved.pinnedToToday)
                            SgBidiText(
                              l10n.advancedSearchPinnedBadge,
                              key: ValueKey(
                                'sg-advanced-search-saved-pinned-${saved.id}',
                              ),
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: theme.accentFill),
                            ),
                          if (saved.query.trim().isNotEmpty)
                            SgBidiText(
                              saved.query,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: theme.text2),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: SgGhostButton(
                          key: ValueKey(
                            'sg-advanced-search-saved-pin-${saved.id}',
                          ),
                          label: saved.pinnedToToday
                              ? l10n.advancedSearchUnpinToday
                              : l10n.advancedSearchPinToday,
                          onPressed: () => unawaited(
                            controller.setPinned(
                              saved.id,
                              pinned: !saved.pinnedToToday,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: SgGhostButton(
                          key: ValueKey(
                            'sg-advanced-search-saved-delete-${saved.id}',
                          ),
                          label: l10n.advancedSearchDelete,
                          onPressed: () =>
                              unawaited(controller.deleteSaved(saved.id)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
      ],
    );
  }

  Widget _results(
    BuildContext context,
    SgLocalizations l10n,
    SgAdvancedSearchController controller,
  ) {
    final theme = SgTheme.of(context);
    switch (controller.status) {
      case SgAdvancedSearchStatus.idle:
        return _statePanel(
          context,
          l10n,
          key: 'sg-advanced-search-idle',
          title: l10n.advancedSearchTitle,
          body: l10n.advancedSearchFilterOnlyHint,
        );
      case SgAdvancedSearchStatus.loading:
        return Padding(
          key: const ValueKey('sg-advanced-search-loading'),
          padding: EdgeInsets.all(SgTokens.space[2]),
          child: const Column(
            children: [
              SgSkeleton(variant: SgSkeletonVariant.listRow),
              SgSkeleton(variant: SgSkeletonVariant.listRow),
              SgSkeleton(variant: SgSkeletonVariant.listRow),
            ],
          ),
        );
      case SgAdvancedSearchStatus.error:
        return _statePanel(
          context,
          l10n,
          key: 'sg-advanced-search-error',
          title: l10n.searchError,
          icon: 'shield-warning',
          actionLabel: l10n.searchRetry,
          onAction: () => unawaited(controller.retry()),
        );
      case SgAdvancedSearchStatus.offline:
        return _statePanel(
          context,
          l10n,
          key: 'sg-advanced-search-offline',
          title: l10n.searchOffline,
          icon: 'cloud-slash',
          actionLabel: l10n.searchRetry,
          onAction: () => unawaited(controller.retry()),
        );
      case SgAdvancedSearchStatus.permissionDenied:
        return _statePanel(
          context,
          l10n,
          key: 'sg-advanced-search-permission',
          title: l10n.searchPermissionDenied,
          icon: 'lock-key',
        );
      case SgAdvancedSearchStatus.empty:
        return _statePanel(
          context,
          l10n,
          key: 'sg-advanced-search-empty',
          title: l10n.advancedSearchResultsEmptyTitle,
          body: l10n.advancedSearchResultsEmptyBody,
        );
      case SgAdvancedSearchStatus.ready:
        final hits = controller.hits;
        return Column(
          key: const ValueKey('sg-advanced-search-results'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.only(
                top: SgTokens.space[2],
                bottom: SgTokens.space[1],
              ),
              child: SgBidiText(
                l10n.searchResultCount(hits.length),
                key: const ValueKey('sg-advanced-search-count'),
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: theme.text2),
              ),
            ),
            for (final hit in hits)
              SgPressable(
                key: ValueKey('sg-advanced-search-hit-${hit.messageId}'),
                semanticLabel: hit.snippet,
                onTap: () {
                  final handler = widget.onOpen;
                  if (handler != null) {
                    Navigator.of(context).pop();
                    handler(hit);
                  }
                },
                borderRadius: BorderRadius.circular(SgTokens.radius['button']!),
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
                        SgBidiText(
                          hit.displayChatTitle,
                          key: ValueKey(
                            'sg-advanced-search-chat-title-${hit.messageId}',
                          ),
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: theme.accentFill),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SgBidiText(
                          _formatDate(context, hit.createdAtMs),
                          key: ValueKey(
                            'sg-advanced-search-date-${hit.messageId}',
                          ),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: theme.text2),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: SgTokens.space[0]),
                        SgHighlightedSnippet(
                          key: ValueKey(
                            'sg-advanced-search-snippet-${hit.messageId}',
                          ),
                          text: hit.snippet,
                          ranges: hit.ranges,
                          style: Theme.of(
                            context,
                          ).textTheme.bodyMedium?.copyWith(color: theme.text),
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final maxHeight = MediaQuery.of(context).size.height * 0.9;
    return Dialog(
      key: const ValueKey('sg-advanced-search-overlay'),
      backgroundColor: theme.bg,
      insetPadding: EdgeInsets.all(SgTokens.space[2]),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SgTokens.radius['card']!),
        side: BorderSide(color: theme.line),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 560, maxHeight: maxHeight),
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            final controller = widget.controller;
            return Column(
              key: const ValueKey('sg-advanced-search-body'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    SgTokens.space[3],
                    SgTokens.space[3],
                    SgTokens.space[2],
                    SgTokens.space[1],
                  ),
                  child: Row(
                    children: [
                      SgIcon(
                        'funnel',
                        size: SgTokens.space[5],
                        color: theme.accentFill,
                      ),
                      SizedBox(width: SgTokens.space[1]),
                      Expanded(
                        child: SgBidiText(
                          l10n.advancedSearchTitle,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(color: theme.text),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SgGhostButton(
                        key: const ValueKey('sg-advanced-search-close'),
                        label: l10n.advancedSearchClose,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                Divider(height: SgTokens.space[0], color: theme.line),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      SgTokens.space[3],
                      SgTokens.space[1],
                      SgTokens.space[3],
                      SgTokens.space[3],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _filters(context, l10n, controller),
                        Divider(
                          height: SgTokens.space[3],
                          color: theme.line,
                        ),
                        _results(context, l10n, controller),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
