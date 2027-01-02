// @summary Chat conversation screen: optimistic bubbles, send/edit/delete/reply/reactions, undo countdown in the send button, mention autocomplete, queue link and chat settings.
// SG:MSG-02 — replies, double-tap reactions, quick reaction picker and mention autocomplete ranked by recency.
// SG:MSG-03 — edit and delete travel as messages; edited label and hideable tombstone.
// SG:MSG-18 — optimistic bubble under 50 ms, circular undo countdown in the send button, cancel before network.
// SG:MSG-09 — offline queue states, automatic retry notice and manual retry.
// SG:NET-06 — waiting-to-send queue button with waiting count opens /chats/queue.
// SG:STE-04 — Undo send setting Off or 5 seconds, persisted from the chat settings sheet.
// SG:STG-07 — Waiting-to-send queue action in chat settings opens the queue view.
// SG:SCR-027 — double-tap opens the reaction picker sheet.
// SG:SCR-034 — queue link opens the waiting-to-send queue.
// SG:PRF-04 — the virtualised message list loads the next older page near the top.
// SG:MSG-05 — restores drafts with cursor, selection and reply target, then saves every edit.
// SG:MSG-06 — compact receipt glyph; long-press opens the delivery timeline; chat settings hold the receipt switches.
// SG:MSG-07 SG:MSG-33 — floating activity bar above the composer and settings toggles.
// SG:MSG-08 — link preview cards under messages; unsafe links stay collapsed.
// SG:MSG-37 — chat header shows the contact local time and quiet-hours hint when shared.
// SG:MSG-10 — search in chat sheet (SCR-029) and jump to a hit from the global overlay (SCR-030).
// SG:MSG-04 — forward picker sheet (SCR-028) from the message menu.
// SG:MSG-14 — quote part of a message from the menu; quote context shows in a block.
// SG:MSG-19 — share a contact card with chosen fields and QR.
// SG:MSG-20 — rich text render, floating toolbar and keyboard shortcuts; clean plain text copy.
// SG:MSG-21 — silent send sheet on send button long-press.
// SG:MSG-11 — schedule action opens the Schedule message sheet; time capsule bubbles stay covered until their open date.
// SG:MSG-12 — Remind me action in the message menu opens the reminder sheet.
// SG:MSG-13 — Message info action (SCR-033) for outgoing messages; STE-15 switch in chat settings.
// SG:MSG-15 STE-14 — chat wallpaper surface and per-chat accent from the Wallpaper and accent sheet.
// SG:SCR-025 — the chat screen at /chats/{chatId} carries the pinned bar, persona strip and info entry.
// SG:SCR-026 — the message long-press menu sheet adds Star, Pin and Save to Saved Messages.
// SG:ORG-03 — star and unstar a message from the menu.
// SG:ORG-04 — save a message into Saved Messages from the menu.
// SG:ORG-06 — stacked pinned bar with tap-to-cycle and the full pinned list sheet.
// SG:PER-01 — persona strip in the composer header with a clear speaking-as label.
// SG:MSG-17 — Whisper Send gesture sends with the Whisper rule set, fades the preview and offers a one-tap chat default.
// SG:MSG-34 — peek is read from the chat list and never marks read.
// SG:MSG-35 — forwarded labels and Forward as new reach the bubble and the forward sheet.
// SG:MSG-38 — swipe a bubble to reply, then hold the mic to send a voice note that quotes it.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../data/sg_chat_list_models.dart';
import '../../../data/sg_conversation_signals.dart';
import '../../../data/sg_database_providers.dart';
import '../../../data/sg_expressions.dart';
import '../../../data/sg_expressions_repository.dart';
import '../../../data/sg_message_structure.dart';
import '../../../data/sg_message_tools.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../data/sg_quick_tools.dart';
import '../../../data/sg_scheduling.dart';
import '../../../data/sg_wallpapers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_chips.dart';
import '../../../shared/sg_feedback.dart';
import '../../../shared/sg_icon.dart';
import '../../../shared/sg_indicators.dart';
import '../../../shared/sg_inputs.dart';
import '../../../shared/sg_messaging.dart';
import '../../../shared/sg_pressable.dart';
import '../application/sg_chat_controller.dart';
import '../application/sg_messaging_providers.dart';
import '../../../data/sg_rules_models.dart';
import '../application/sg_message_structure_controller.dart';
import '../application/sg_rules_controller.dart';
import 'rules_widgets.dart';
import '../application/sg_search_controller.dart';
import 'chat_appearance_widgets.dart';
import 'chat_tools_widgets.dart';
import 'expression_sheets.dart';
import 'expression_widgets.dart';
import 'forward_picker_sheet.dart';
import 'message_structure_widgets.dart';
import 'message_info_sheet.dart';
import 'organisation_widgets.dart';
import 'reaction_picker_sheet.dart';
import 'schedule_sheet.dart';
import 'search_screen.dart';

class SgChatScreen extends ConsumerStatefulWidget {
  const SgChatScreen({
    super.key,
    required this.chatId,
    this.controller,
    this.rulesController,
    this.voiceRecorder,
    this.initialMessageId,
  });

  final String chatId;
  final SgChatController? controller;
  final SgRulesController? rulesController;

  /// Scroll-to and highlight target from a message link. SG:MSG-30
  final String? initialMessageId;

  /// Voice recorder bridge for voice-first replies; tests pass a fake.
  final SgVoiceRecorderBackend? voiceRecorder;

  @override
  ConsumerState<SgChatScreen> createState() => _SgChatScreenState();
}

class _SgChatScreenState extends ConsumerState<SgChatScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final explicitRules = widget.rulesController;
    final rulesAsync = explicitRules == null && widget.controller == null
        ? ref.watch(sgRulesControllerProvider('rules:${widget.chatId}'))
        : null;
    final rules = explicitRules ?? rulesAsync?.asData?.value;
    if (widget.controller != null) {
      return _ChatBody(
        chatId: widget.chatId,
        controller: widget.controller!,
        rules: rules,
        voiceRecorder: widget.voiceRecorder,
        initialMessageId: widget.initialMessageId,
      );
    }
    final async = ref.watch(sgChatControllerProvider(widget.chatId));
    return async.when(
      loading: () => _ChatScaffold(
        chatId: widget.chatId,
        waitingCount: 0,
        onQueue: null,
        onSettings: null,
        onSearch: null,
        child: const _ChatLoading(),
      ),
      error: (error, stack) => _ChatScaffold(
        chatId: widget.chatId,
        waitingCount: 0,
        onQueue: null,
        onSettings: null,
        onSearch: null,
        child: _ChatStatePanel(
          key: const ValueKey('sg-chat-error'),
          title: l10n.chatError,
          actionLabel: l10n.chatRetry,
          onAction: () =>
              ref.invalidate(sgChatControllerProvider(widget.chatId)),
        ),
      ),
      data: (controller) {
        if (controller == null) {
          return _ChatScaffold(
            chatId: widget.chatId,
            waitingCount: 0,
            onQueue: null,
            onSettings: null,
            onSearch: null,
            child: _ChatStatePanel(
              key: const ValueKey('sg-chat-permission'),
              title: l10n.chatPermissionDenied,
            ),
          );
        }
        return _ChatBody(
          chatId: widget.chatId,
          controller: controller,
          rules: rules,
          voiceRecorder: widget.voiceRecorder,
          initialMessageId: widget.initialMessageId,
        );
      },
    );
  }
}

class _ChatScaffold extends StatelessWidget {
  const _ChatScaffold({
    required this.chatId,
    required this.waitingCount,
    required this.onQueue,
    required this.onSettings,
    required this.onSearch,
    this.onSchedule,
    this.onInfo,
    this.onRules,
    this.ruleCount = 0,
    required this.child,
    this.wallpaperId = sgWallpaperDefaultId,
    this.theirTimeLine,
    this.quietNow = false,
  });

  final String chatId;
  final int waitingCount;
  final VoidCallback? onQueue;
  final VoidCallback? onSettings;
  final VoidCallback? onSearch;
  final VoidCallback? onSchedule;
  final VoidCallback? onInfo;
  final VoidCallback? onRules;
  final int ruleCount;
  final String wallpaperId;
  final Widget child;
  final String? theirTimeLine;
  final bool quietNow;

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    return Scaffold(
      key: const ValueKey('sg-chat-screen'),
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.bg,
        foregroundColor: theme.text,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SgBidiText(
              chatId,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: theme.text, fontWeight: FontWeight.w600),
            ),
            if (theirTimeLine != null)
              Row(
                key: const ValueKey('sg-chat-their-time'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  SgIcon(
                    'clock-countdown',
                    size: SgTokens.space[4],
                    color: theme.text2,
                  ),
                  SizedBox(width: SgTokens.space[0]),
                  Flexible(
                    child: SgBidiText(
                      theirTimeLine!,
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(color: theme.text2),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (quietNow) ...[
                    SizedBox(width: SgTokens.space[1]),
                    Flexible(
                      child: SgBidiText(
                        l10n.chatTheirTimeQuiet,
                        key: const ValueKey('sg-chat-quiet-hint'),
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: theme.warning),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            if (ruleCount > 0 && onRules != null)
              Padding(
                padding: EdgeInsets.only(top: SgTokens.space[0]),
                child: SgChip(
                  key: const ValueKey('sg-chat-rules-chip'),
                  label: l10n.rulesPinChipCount(ruleCount),
                  variant: SgChipVariant.assist,
                  icon: 'shield-check',
                  onPressed: onRules,
                ),
              ),
          ],
        ),
        actions: [
          if (onInfo != null)
            SgIconButton(
              key: const ValueKey('sg-chat-info-button'),
              icon: 'identification-card',
              semanticLabel: l10n.chatInfoTitle,
              onPressed: onInfo,
            ),
          if (onSchedule != null)
            SgIconButton(
              key: const ValueKey('sg-chat-schedule-button'),
              icon: 'calendar-dots',
              semanticLabel: l10n.chatScheduleAction,
              onPressed: onSchedule,
            ),
          if (onSearch != null)
            SgIconButton(
              key: const ValueKey('sg-chat-search-button'),
              icon: 'magnifying-glass',
              semanticLabel: l10n.chatSearchAction,
              onPressed: onSearch,
            ),
          if (waitingCount > 0)
            Padding(
              padding: EdgeInsets.symmetric(vertical: SgTokens.space[2]),
              child: Semantics(
                label: l10n.queueWaitingCount(waitingCount),
                button: true,
                child: ExcludeSemantics(
                  child: SgChip(
                    key: const ValueKey('sg-chat-queue-count'),
                    label: '$waitingCount',
                    variant: SgChipVariant.assist,
                    icon: 'clock-countdown',
                    onPressed: onQueue,
                  ),
                ),
              ),
            ),
          SgIconButton(
            key: const ValueKey('sg-chat-queue-button'),
            icon: 'list-checks',
            semanticLabel: l10n.stg07Label,
            onPressed: onQueue,
          ),
          SgIconButton(
            key: const ValueKey('sg-chat-settings-button'),
            icon: 'sliders-horizontal',
            semanticLabel: l10n.chatSettingsAction,
            onPressed: onSettings,
          ),
        ],
      ),
      body: SgChatWallpaper(
        wallpaperId: wallpaperId,
        child: SafeArea(child: child),
      ),
    );
  }
}

class _ChatLoading extends StatelessWidget {
  const _ChatLoading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('sg-chat-loading'),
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

class _ChatStatePanel extends StatelessWidget {
  const _ChatStatePanel({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.all(SgTokens.space[4]),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SgIcon(
              'chat-circle-dots',
              size: SgTokens.component.emptyIconDefault,
              color: theme.accentFill,
              style: SgIconStyle.duotone,
            ),
            SizedBox(height: SgTokens.space[3]),
            SgBidiText(
              title,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: theme.text),
              textAlign: TextAlign.center,
              direction: Directionality.of(context),
            ),
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: SgTokens.space[3]),
              SgGhostButton(
                key: const ValueKey('sg-chat-retry'),
                label: actionLabel!,
                onPressed: onAction,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ChatBody extends ConsumerStatefulWidget {
  const _ChatBody({
    required this.chatId,
    required this.controller,
    this.rules,
    this.voiceRecorder,
    this.initialMessageId,
  });

  final String chatId;
  final SgChatController controller;
  final SgRulesController? rules;
  final SgVoiceRecorderBackend? voiceRecorder;
  final String? initialMessageId;

  @override
  ConsumerState<_ChatBody> createState() => _ChatBodyState();
}

class _ChatBodyState extends ConsumerState<_ChatBody>
    with WidgetsBindingObserver {
  final TextEditingController _composer = TextEditingController();
  final List<String> _recentReactions = <String>[];
  String? _lastEditingId;
  late final SgVoiceRecorderBackend _recorder =
      widget.voiceRecorder ?? SgPlatformVoiceRecorder();
  bool _recordingVoice = false;
  bool _playingVoice = false;
  int _lastRulesRevision = 0;
  bool _threadsEnabled = SgThreadsEnabledSetting.defaultValue;
  SgStructureController? _structure;
  SgExpressionsBackend? _expressions;
  SgChatAppearance? _appearance;
  SgNastaliqStyle _nastaliq = SgNastaliqStyle.off;
  List<String> _reactionFavourites = sgDefaultReactionFavourites;
  List<String>? _allowedReactions;
  Map<String, SgTextSticker> _stickersById = const <String, SgTextSticker>{};

  SgChatController get _controller => widget.controller;
  SgRulesController? get _rules => widget.rules;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onControllerChanged);
    _controller.addListener(_onComposerStateChanged);
    _composer.addListener(_onComposerControllerChanged);
    widget.rules?.addListener(_onRulesChanged);
    WidgetsBinding.instance.addObserver(this);
    _lastRulesRevision = widget.rules?.enforcementRevision ?? 0;
    _lastEditingId = _controller.editingId;
    final draft = _controller.draft;
    if (draft != null && draft.text.isNotEmpty) {
      _composer.text = draft.text;
      _composer.selection = TextSelection(
        baseOffset: draft.selectionStart,
        extentOffset: draft.selectionEnd,
      );
    }
    final structureBackend = _controller.structure;
    if (structureBackend != null) {
      _structure = SgStructureController(
        backend: structureBackend,
        chatId: widget.chatId,
      );
      unawaited(_structure!.loadSettings());
    }
    unawaited(_loadThreadsEnabled());
    unawaited(_loadExpressions());
    final initialMessage = widget.initialMessageId;
    if (initialMessage != null) {
      unawaited(_controller.jumpToMessage(initialMessage));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_controller.markRead());
      unawaited(_runEnforcementAndRefresh());
    });
  }

  Future<void> _loadThreadsEnabled() async {
    final enabled = await sgReadThreadsEnabled(_controller.bridge);
    if (mounted && enabled != _threadsEnabled) {
      setState(() => _threadsEnabled = enabled);
    }
  }

  /// Runs rule enforcement and reloads the thread when rows were hidden. SG:RSL-01
  Future<void> _runEnforcementAndRefresh() async {
    final rules = _rules;
    if (rules == null) return;
    await rules.runEnforcement();
    _syncEnforcement();
  }

  void _syncEnforcement() {
    final rules = _rules;
    if (rules == null || !mounted) return;
    if (rules.enforcementRevision != _lastRulesRevision) {
      _lastRulesRevision = rules.enforcementRevision;
      unawaited(_controller.refreshMessages());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      // Time events and return-to-foreground re-run expiry and delete-after-read. SG:RSL-01
      unawaited(_runEnforcementAndRefresh());
    }
  }

  @override
  void didUpdateWidget(covariant _ChatBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rules != widget.rules) {
      oldWidget.rules?.removeListener(_onRulesChanged);
      widget.rules?.addListener(_onRulesChanged);
    }
  }

  void _onRulesChanged() {
    if (!mounted) return;
    _syncEnforcement();
    setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_onControllerChanged);
    _controller.removeListener(_onComposerStateChanged);
    _composer.removeListener(_onComposerControllerChanged);
    widget.rules?.removeListener(_onRulesChanged);
    _structure?.dispose();
    _composer.dispose();
    super.dispose();
  }

  bool _toolbarVisible = false;

  void _onComposerStateChanged() {
    if (!mounted) return;
    final visible =
        _controller.richTextEnabled && !_composer.selection.isCollapsed;
    if (visible != _toolbarVisible) {
      setState(() => _toolbarVisible = visible);
    }
  }

  void _onComposerControllerChanged() {
    if (!mounted) return;
    final selection = _composer.selection;
    _controller.onComposerChanged(
      _composer.text,
      selectionStart: selection.baseOffset,
      selectionEnd: selection.extentOffset,
    );
    final visible =
        _controller.richTextEnabled &&
        selection.isValid &&
        !selection.isCollapsed;
    if (visible != _toolbarVisible) {
      setState(() => _toolbarVisible = visible);
    }
  }

  void _onControllerChanged() {
    if (!mounted) return;
    final editing = _controller.editingId;
    if (editing != _lastEditingId) {
      _lastEditingId = editing;
      if (editing != null) {
        final target = _controller.editingTarget;
        _composer.text = target?.text ?? '';
        _composer.selection = TextSelection.collapsed(
          offset: _composer.text.length,
        );
      } else {
        _composer.clear();
      }
      setState(() {});
    }
  }

  Future<void> _openQueue() async {
    await Navigator.of(context).pushNamed('/chats/queue');
  }

  Future<void> _openSearch() async {
    SgSearchController? searchController;
    final backend = _controller.searchBackend;
    if (backend != null) {
      searchController = SgSearchController(
        backend: backend,
        chatId: widget.chatId,
        clockMs: _controller.clockMs,
      );
    } else {
      try {
        searchController = await ref.read(
          sgChatSearchControllerProvider(widget.chatId).future,
        );
      } on Object {
        searchController = null;
      }
    }
    if (!mounted || searchController == null) return;
    final controller = searchController;
    await showSgChatSearchSheet(
      context,
      controller: controller,
      onOpen: (hit) => unawaited(_controller.jumpToMessage(hit.messageId)),
    );
    if (_controller.searchBackend != null) controller.dispose();
  }

  Future<void> _openThread(SgTimelineEntry entry) async {
    await Navigator.of(
      context,
    ).pushNamed('/chats/${widget.chatId}/thread/${entry.id}');
    if (mounted) {
      unawaited(_controller.refreshMessages());
      unawaited(_controller.reloadStructure());
    }
  }

  Future<void> _openEditHistory(SgTimelineEntry entry) async {
    final structure = _structure;
    if (structure == null) return;
    final rules = _rules;
    final locked =
        rules?.chatMessageRules[entry.id]?.requireUnlock == true &&
        !(rules?.isUnlocked(entry.id) ?? false);
    await showSgEditHistorySheet(
      context,
      controller: structure,
      entry: entry,
      locked: locked,
    );
  }

  Future<void> _openKeep(SgTimelineEntry entry) async {
    final structure = _structure;
    if (structure == null) return;
    await showSgKeepConsentSheet(
      context,
      controller: structure,
      entry: entry,
      chatTitle: widget.chatId,
      alreadyKept: entry.keptCopy,
      onChanged: () {
        unawaited(_controller.refreshMessages());
        unawaited(_controller.reloadStructure());
      },
    );
  }

  Future<void> _openMessageLink(SgTimelineEntry entry) async {
    final structure = _structure;
    if (structure == null) return;
    await showSgMessageLinkSheet(context, controller: structure, entry: entry);
  }

  Future<void> _openForwardPicker(SgTimelineEntry entry) async {
    final rules = _rules;
    if (rules != null && !await rules.backend.canForwardMessage(entry.id)) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(SgLocalizations.of(context).ruleStopForward)),
        );
      }
      return;
    }
    if (!mounted) return;
    final l10n = SgLocalizations.of(context);
    List<SgChatSummary> chats = const <SgChatSummary>[];
    var error = false;
    try {
      final backend = await ref.read(sgChatListBackendProvider.future);
      if (backend != null) {
        final page = await backend.loadChats(const SgChatListFilter());
        chats = <SgChatSummary>[...page.pinned, ...page.items];
      }
    } on Object {
      error = true;
    }
    final maxRecipients = await sgReadForwardMaxRecipients(_controller.bridge);
    if (!mounted) return;
    final count = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.of(sheetContext).size.height * 0.85,
        child: SgBottomSheet(
          title: l10n.forwardPickerTitle,
          onClose: () => Navigator.of(sheetContext).pop(),
          closeLabel: l10n.chatMenuClose,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              SgTokens.space[3],
              0,
              SgTokens.space[3],
              SgTokens.space[3],
            ),
            child: SgForwardPickerSheet(
              chats: chats,
              controller: _controller,
              entry: entry,
              l10n: l10n,
              maxRecipients: maxRecipients,
              loadError: error,
            ),
          ),
        ),
      ),
    );
    if (count != null && count > 0 && mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(l10n.forwardRecipientCount(count))),
      );
    }
  }

  Future<void> _openContactCardPicker() async {
    final choices = <SgContactChoice>[];
    try {
      final runtime = ref.read(sgDatabaseRuntimeProvider);
      if (runtime != null && runtime.isStarted) {
        final db = await runtime.database();
        final contacts = await db.listContacts();
        for (final contact in contacts) {
          choices.add(
            SgContactChoice(
              username: contact.username,
              displayName: contact.displayName,
              bio: contact.privateNote ?? '',
            ),
          );
        }
      }
    } on Object {
      // An unreadable contact list opens the picker with its empty state.
    }
    if (!mounted) return;
    final card = await showSgContactPickerSheet(context, contacts: choices);
    if (card == null || !mounted) return;
    await _controller.sendContactCard(card);
  }

  Future<void> _copyPlainText(SgTimelineEntry entry) async {
    final rules = _rules;
    if (rules != null && !await rules.backend.canCopyMessage(entry.id)) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(SgLocalizations.of(context).ruleStopCopy)),
        );
      }
      return;
    }
    if (!mounted) return;
    final l10n = SgLocalizations.of(context);
    await Clipboard.setData(
      ClipboardData(
        text: _controller.richTextEnabled
            ? sgPlainTextOf(entry.text)
            : entry.text,
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(l10n.chatCopied)));
  }

  void _applyMarkup(SgMarkupCommand command) {
    final selection = _composer.selection;
    if (!selection.isValid) return;
    final result = sgApplyMarkup(
      _composer.text,
      selection.baseOffset,
      selection.extentOffset,
      command,
    );
    _composer.value = TextEditingValue(
      text: result.text,
      selection: TextSelection(
        baseOffset: result.selectionStart,
        extentOffset: result.selectionEnd,
      ),
    );
  }

  Future<void> _openQuoteSelection(SgTimelineEntry entry) async {
    final selected = await showSgQuoteSelectionSheet(context, entry: entry);
    if (selected == null || selected.isEmpty) return;
    _controller.selectQuote(entry, selected);
  }

  Future<void> _openSchedule() async {
    await showSgScheduleSheet(
      context,
      _controller,
      initialText: _composer.text,
    );
  }

  Future<void> _openReminder(SgTimelineEntry entry) async {
    await showSgReminderSheet(context, entry: entry, controller: _controller);
  }

  Future<void> _openMessageInfo(SgTimelineEntry entry) async {
    await showSgMessageInfo(context, entry: entry, controller: _controller);
  }

  Future<void> _openAppearance() async {
    await showSgAppearanceSheet(context, _controller);
  }

  /// Loads shared theme appearance, Nastaliq style and reaction prefs from the
  /// expressions backend. SG:EXP-09 SG:EXP-11 SG:MSG-29
  Future<void> _loadExpressions() async {
    try {
      final backend = await ref.read(sgExpressionsBackendProvider.future);
      if (backend == null) return;
      final appearance = await backend.loadAppearance(widget.chatId);
      final nastaliq = await backend.nastaliqStyleFor(widget.chatId);
      final favourites = await backend.loadReactionFavourites();
      final allowed = await backend.loadAllowedReactions(widget.chatId);
      final stickers = await backend.loadTextStickers();
      if (!mounted) return;
      setState(() {
        _expressions = backend;
        _appearance = appearance;
        _nastaliq = nastaliq;
        _reactionFavourites = favourites;
        _allowedReactions = allowed;
        _stickersById = <String, SgTextSticker>{
          for (final sticker in stickers) sticker.id: sticker,
        };
      });
    } on Object {
      // Expression preferences are best effort; chat still works without them.
    }
  }

  Future<void> _openExpressions() async {
    final backend = _expressions;
    if (backend == null) return;
    await showSgExpressionsSheet(
      context,
      backend: backend,
      chatId: widget.chatId,
      onSendSticker: (phrase, styleId) =>
          _controller.sendTextSticker(phrase, styleId),
    );
    if (mounted) unawaited(_loadExpressions());
  }

  Future<void> _openSharedTheme() async {
    final backend = _expressions;
    if (backend == null) return;
    await showSgSharedThemeSheet(
      context,
      backend: backend,
      chatId: widget.chatId,
      onThemeChanged: _controller.reloadAppearance,
    );
    if (mounted) unawaited(_loadExpressions());
  }

  Future<void> _openInfo() async {
    await Navigator.of(context).pushNamed('/chats/${widget.chatId}/info');
  }

  Future<void> _saveToSaved(SgTimelineEntry entry) async {
    final l10n = SgLocalizations.of(context);
    final saved = await _controller.saveToSaved(entry);
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(saved ? l10n.savedCaptured : l10n.savedCaptureFailed),
      ),
    );
  }

  Future<void> _openSettings() async {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SgBottomSheet(
        title: l10n.chatSettingsTitle,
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
            listenable: _controller,
            builder: (context, _) {
              final settings = _controller.signals;
              return SingleChildScrollView(
                child: Column(
                  key: const ValueKey('sg-chat-settings-sheet'),
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SgToggle(
                      key: const ValueKey('sg-chat-undo-toggle'),
                      value:
                          _controller.undoChoice ==
                          SgUndoSendChoice.fiveSeconds,
                      explanation: l10n.ste04Label,
                      semanticLabel: l10n.ste04Label,
                      onChanged: (value) =>
                          unawaited(_controller.setUndoEnabled(value)),
                    ),
                    SizedBox(height: SgTokens.space[2]),
                    Row(
                      children: [
                        Expanded(
                          child: SgBidiText(
                            l10n.stg07Label,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: theme.text),
                            direction: Directionality.of(context),
                          ),
                        ),
                        SgTonalButton(
                          key: const ValueKey('sg-chat-queue-view'),
                          label: l10n.stg07Action,
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            unawaited(_openQueue());
                          },
                        ),
                      ],
                    ),
                    SizedBox(height: SgTokens.space[2]),
                    SgToggle(
                      key: const ValueKey('sg-chat-receipts-global'),
                      value: settings.globalReadReceipts,
                      explanation: l10n.stb06Label,
                      semanticLabel: l10n.stb06Label,
                      onChanged: (value) =>
                          unawaited(_setGlobalReceipts(value)),
                    ),
                    SgToggle(
                      key: const ValueKey('sg-chat-show-delivered'),
                      value: settings.showDelivered,
                      enabled: settings.globalReadReceipts,
                      explanation: l10n.chatSendDeliveredLabel,
                      semanticLabel: l10n.chatSendDeliveredLabel,
                      onChanged: (value) =>
                          unawaited(_controller.setShowDelivered(value)),
                    ),
                    SgToggle(
                      key: const ValueKey('sg-chat-show-read'),
                      value: settings.showRead,
                      enabled: settings.globalReadReceipts,
                      explanation: l10n.chatSendReadLabel,
                      semanticLabel: l10n.chatSendReadLabel,
                      onChanged: (value) =>
                          unawaited(_controller.setShowRead(value)),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: SgGhostButton(
                            key: const ValueKey('sg-chat-receipts-reset'),
                            label: l10n.chatReceiptsResetDefault,
                            onPressed: () =>
                                unawaited(_controller.clearReceiptOverrides()),
                          ),
                        ),
                        SizedBox(width: SgTokens.space[1]),
                        Expanded(
                          child: SgGhostButton(
                            key: const ValueKey('sg-chat-receipts-contact'),
                            label: l10n.chatReceiptsSaveContact,
                            onPressed: () => unawaited(
                              _controller.setContactReceiptDefault(
                                delivered: settings.showDelivered,
                                read: settings.showRead,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: SgTokens.space[2]),
                    SgToggle(
                      key: const ValueKey('sg-chat-share-time'),
                      value: settings.shareLocalTime,
                      explanation: l10n.chatShareLocalTime,
                      semanticLabel: l10n.chatShareLocalTime,
                      onChanged: (value) =>
                          unawaited(_controller.setShareLocalTime(value)),
                    ),
                    SgToggle(
                      key: const ValueKey('sg-chat-their-time'),
                      value: settings.theirTimeVisible,
                      explanation: l10n.ste42Label,
                      semanticLabel: l10n.ste42Label,
                      onChanged: (value) => unawaited(
                        _controller.setChatTheirTimeOverride(value),
                      ),
                    ),
                    SgToggle(
                      key: const ValueKey('sg-chat-link-previews'),
                      value: settings.linkPreviewsEnabled,
                      explanation: l10n.stb08Label,
                      semanticLabel: l10n.stb08Label,
                      onChanged: (value) => unawaited(
                        _controller.setChatLinkPreviewsOverride(value),
                      ),
                    ),
                    SgToggle(
                      key: const ValueKey('sg-chat-rich-text'),
                      value: _controller.richTextEnabled,
                      explanation: l10n.ste06Label,
                      semanticLabel: l10n.ste06Label,
                      onChanged: (value) =>
                          unawaited(_controller.setRichTextEnabled(value)),
                    ),
                    SgToggle(
                      key: const ValueKey('sg-chat-typing'),
                      value: settings.typingEnabled,
                      explanation: l10n.stb07Label,
                      semanticLabel: l10n.stb07Label,
                      onChanged: (value) =>
                          unawaited(_controller.setChatTypingOverride(value)),
                    ),
                    SgToggle(
                      key: const ValueKey('sg-chat-activity-typing'),
                      value: settings.activity.typing,
                      explanation: l10n.stb25Typing,
                      semanticLabel: l10n.stb25Typing,
                      onChanged: (value) => unawaited(
                        _controller.setChatActivityOverride(
                          SgActivityKind.typing,
                          value,
                        ),
                      ),
                    ),
                    SgToggle(
                      key: const ValueKey('sg-chat-activity-recording'),
                      value: settings.activity.recording,
                      explanation: l10n.stb25Recording,
                      semanticLabel: l10n.stb25Recording,
                      onChanged: (value) => unawaited(
                        _controller.setChatActivityOverride(
                          SgActivityKind.recording,
                          value,
                        ),
                      ),
                    ),
                    SgToggle(
                      key: const ValueKey('sg-chat-activity-media'),
                      value: settings.activity.choosingMedia,
                      explanation: l10n.stb25Media,
                      semanticLabel: l10n.stb25Media,
                      onChanged: (value) => unawaited(
                        _controller.setChatActivityOverride(
                          SgActivityKind.choosingMedia,
                          value,
                        ),
                      ),
                    ),
                    SgToggle(
                      key: const ValueKey('sg-chat-forward-block'),
                      value: settings.forwardBlocked,
                      explanation: l10n.chatForwardBlockLabel,
                      semanticLabel: l10n.chatForwardBlockLabel,
                      onChanged: (value) =>
                          unawaited(_controller.setForwardBlocked(value)),
                    ),
                    SgToggle(
                      key: const ValueKey('sg-chat-message-info-toggle'),
                      value: _controller.messageInfoEnabled,
                      explanation: l10n.ste15Label,
                      semanticLabel: l10n.ste15Label,
                      onChanged: (value) =>
                          unawaited(_controller.setMessageInfoEnabled(value)),
                    ),
                    SgTonalButton(
                      key: const ValueKey('sg-chat-appearance-button'),
                      icon: 'palette',
                      label: l10n.ste14Label,
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        unawaited(_openAppearance());
                      },
                    ),
                    SgTonalButton(
                      key: const ValueKey('sg-chat-repeating-button'),
                      icon: 'timer',
                      label: l10n.chatMenuRepeating,
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        unawaited(
                          Navigator.of(context).pushNamed(
                            '/chats/${Uri.encodeComponent(widget.chatId)}/scheduled',
                          ),
                        );
                      },
                    ),
                    SgTonalButton(
                      key: const ValueKey('sg-chat-expressions-button'),
                      icon: 'smiley',
                      label: l10n.chatMenuExpressions,
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        unawaited(_openExpressions());
                      },
                    ),
                    SgTonalButton(
                      key: const ValueKey('sg-chat-shared-theme-button'),
                      icon: 'palette',
                      label: l10n.chatMenuSharedTheme,
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        unawaited(_openSharedTheme());
                      },
                    ),
                    if (_expressions != null)
                      SgNastaliqSettingsSection(
                        backend: _expressions!,
                        chatId: widget.chatId,
                        onChatStyleChanged: (style) =>
                            setState(() => _nastaliq = style),
                      ),
                    SgToggle(
                      key: const ValueKey('sg-chat-edit-history-toggle'),
                      value: _controller.editHistoryEnabled,
                      explanation: l10n.ste16Body,
                      semanticLabel: l10n.ste16Label,
                      onChanged: (value) => unawaited(
                        _controller.setEditHistoryEnabled(value),
                      ),
                    ),
                    SgToggle(
                      key: const ValueKey('sg-chat-keep-allowed-toggle'),
                      value: _controller.keepAllowed,
                      explanation: l10n.ste17Body,
                      semanticLabel: l10n.ste17Label,
                      onChanged: (value) =>
                          unawaited(_controller.setKeepAllowed(value)),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _openMessageMenu(SgTimelineEntry entry) async {
    final l10n = SgLocalizations.of(context);
    final theme = SgTheme.of(context);
    final canEdit =
        entry.direction == SgMessageDirection.outgoing && !entry.isTombstone;
    final starred = _controller.isStarred(entry.id);
    final pinned = _controller.isPinned(entry.id);
    final rules = _rules;
    final canForward = rules == null
        ? true
        : await rules.backend.canForwardMessage(entry.id);
    final canCopy = rules == null
        ? true
        : await rules.backend.canCopyMessage(entry.id);
    if (!mounted) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SgBottomSheet(
        title: l10n.chatMenuTitle,
        onClose: () => Navigator.of(sheetContext).pop(),
        closeLabel: l10n.chatMenuClose,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            SgTokens.space[2],
            0,
            SgTokens.space[2],
            SgTokens.space[3],
          ),
          child: Column(
            key: const ValueKey('sg-chat-message-menu'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _menuItem(
                keyName: 'sg-chat-menu-reply',
                icon: 'arrow-bend-up-left',
                label: l10n.chatMenuReply,
                color: theme.text,
                onTap: () => Navigator.of(sheetContext).pop('reply'),
              ),
              if (!entry.isTombstone && _threadsEnabled)
                _menuItem(
                  keyName: 'sg-chat-menu-thread',
                  icon: 'chat-circle-dots',
                  label: l10n.chatMenuThread,
                  color: theme.text,
                  onTap: () => Navigator.of(sheetContext).pop('thread'),
                ),
              if (!entry.isTombstone && entry.edited)
                _menuItem(
                  keyName: 'sg-chat-menu-edit-history',
                  icon: 'clock-counter-clockwise',
                  label: l10n.chatMenuEditHistory,
                  color: theme.text,
                  onTap: () => Navigator.of(sheetContext).pop('edits'),
                ),
              if (!entry.isTombstone && _controller.keepAllowed)
                _menuItem(
                  keyName: 'sg-chat-menu-keep',
                  icon: 'seal-check',
                  label: l10n.chatMenuKeep,
                  color: theme.text,
                  onTap: () => Navigator.of(sheetContext).pop('keep'),
                ),
              if (!entry.isTombstone)
                _menuItem(
                  keyName: 'sg-chat-menu-link',
                  icon: 'link',
                  label: l10n.chatMenuLink,
                  color: theme.text,
                  onTap: () => Navigator.of(sheetContext).pop('link'),
                ),
              if (canEdit)
                _menuItem(
                  keyName: 'sg-chat-menu-edit',
                  icon: 'pencil-simple',
                  label: l10n.chatMenuEdit,
                  color: theme.text,
                  onTap: () => Navigator.of(sheetContext).pop('edit'),
                ),
              _menuItem(
                keyName: 'sg-chat-menu-react',
                icon: 'smiley',
                label: l10n.chatMenuReact,
                color: theme.text,
                onTap: () => Navigator.of(sheetContext).pop('react'),
              ),
              if (!entry.isTombstone) ...[
                _menuItem(
                  keyName: 'sg-chat-menu-quote',
                  icon: 'arrow-bend-up-right',
                  label: l10n.chatMenuQuote,
                  color: theme.text,
                  onTap: () => Navigator.of(sheetContext).pop('quote'),
                ),
                if (canForward)
                  _menuItem(
                    keyName: 'sg-chat-menu-forward',
                    icon: 'share-network',
                    label: l10n.chatMenuForward,
                    color: theme.text,
                    onTap: () => Navigator.of(sheetContext).pop('forward'),
                  ),
                if (canCopy)
                  _menuItem(
                    keyName: 'sg-chat-menu-copy',
                    icon: 'note-pencil',
                    label: l10n.chatMenuCopy,
                    color: theme.text,
                    onTap: () => Navigator.of(sheetContext).pop('copy'),
                  ),
                if (entry.kind == SgMessageKind.text)
                  _menuItem(
                    keyName: 'sg-chat-menu-share-contact',
                    icon: 'identification-card',
                    label: l10n.chatMenuShareContact,
                    color: theme.text,
                    onTap: () => Navigator.of(sheetContext).pop('contact'),
                  ),
              ],
              if (!entry.isTombstone)
                _menuItem(
                  keyName: 'sg-chat-menu-star',
                  icon: 'star',
                  label: starred ? l10n.chatMenuUnstar : l10n.chatMenuStar,
                  color: theme.text,
                  onTap: () => Navigator.of(sheetContext).pop('star'),
                ),
              if (!entry.isTombstone)
                _menuItem(
                  keyName: 'sg-chat-menu-pin',
                  icon: 'push-pin',
                  label: pinned ? l10n.chatMenuUnpin : l10n.chatMenuPin,
                  color: theme.text,
                  onTap: () => Navigator.of(sheetContext).pop('pin'),
                ),
              if (!entry.isTombstone)
                _menuItem(
                  keyName: 'sg-chat-menu-save',
                  icon: 'note-pencil',
                  label: l10n.chatMenuSave,
                  color: theme.text,
                  onTap: () => Navigator.of(sheetContext).pop('save'),
                ),
              if (!entry.isTombstone)
                _menuItem(
                  keyName: 'sg-chat-menu-remind',
                  icon: 'bell',
                  label: l10n.chatMenuRemind,
                  color: theme.text,
                  onTap: () => Navigator.of(sheetContext).pop('remind'),
                ),
              if (canEdit && _controller.messageInfoEnabled)
                _menuItem(
                  keyName: 'sg-chat-menu-info',
                  icon: 'identification-card',
                  label: l10n.chatMenuInfo,
                  color: theme.text,
                  onTap: () => Navigator.of(sheetContext).pop('info'),
                ),
              if (rules != null && !entry.isTombstone)
                _menuItem(
                  keyName: 'sg-chat-menu-rules',
                  icon: 'shield-check',
                  label: l10n.chatMenuRules,
                  color: theme.text,
                  onTap: () => Navigator.of(sheetContext).pop('rules'),
                ),
              if (!entry.isTombstone)
                _menuItem(
                  keyName: 'sg-chat-menu-delete',
                  icon: 'trash',
                  label: l10n.chatMenuDelete,
                  color: theme.danger,
                  onTap: () => Navigator.of(sheetContext).pop('delete'),
                ),
            ],
          ),
        ),
      ),
    );
    if (action == null || !mounted) return;
    switch (action) {
      case 'reply':
        _controller.selectReply(entry);
      case 'thread':
        unawaited(_openThread(entry));
      case 'edits':
        unawaited(_openEditHistory(entry));
      case 'keep':
        unawaited(_openKeep(entry));
      case 'link':
        unawaited(_openMessageLink(entry));
      case 'edit':
        _controller.beginEdit(entry);
      case 'rules':
        if (rules != null) {
          unawaited(
            showSgMessageRulesSheet(
              context,
              controller: rules,
              chatId: widget.chatId,
              messageId: entry.id,
            ),
          );
        }
      case 'delete':
        unawaited(_controller.deleteMessage(entry));
      case 'react':
        unawaited(_openReactionPicker(entry));
      case 'quote':
        unawaited(_openQuoteSelection(entry));
      case 'forward':
        unawaited(_openForwardPicker(entry));
      case 'copy':
        unawaited(_copyPlainText(entry));
      case 'contact':
        unawaited(_openContactCardPicker());
      case 'star':
        unawaited(_controller.toggleStar(entry));
      case 'pin':
        unawaited(_controller.togglePin(entry));
      case 'save':
        unawaited(_saveToSaved(entry));
      case 'remind':
        unawaited(_openReminder(entry));
      case 'info':
        unawaited(_openMessageInfo(entry));
    }
  }

  Widget _menuItem({
    required String keyName,
    required String icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SgPressable(
      key: ValueKey(keyName),
      onTap: onTap,
      semanticLabel: label,
      borderRadius: BorderRadius.circular(SgTokens.radius['button']!),
      builder: (context, state) {
        final pressed = state == SgPressableState.pressed;
        final theme = SgTheme.of(context);
        return Container(
          constraints: BoxConstraints(minHeight: SgTokens.target.min),
          padding: EdgeInsets.symmetric(horizontal: SgTokens.space[2]),
          decoration: BoxDecoration(
            color: pressed ? theme.s3 : Colors.transparent,
            borderRadius: BorderRadius.circular(SgTokens.radius['button']!),
          ),
          child: Row(
            children: [
              SgIcon(icon, size: SgTokens.space[5], color: color),
              SizedBox(width: SgTokens.space[2]),
              Expanded(
                child: SgBidiText(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: color),
                  direction: Directionality.of(context),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openReactionPicker(SgTimelineEntry entry) async {
    final allowed = _allowedReactions;
    final emoji = await showSgReactionPickerSheet(
      context,
      chosenEmoji: entry.myReactions.isEmpty ? null : entry.myReactions.first,
      recents: List<String>.unmodifiable(_recentReactions),
      favourites: _reactionFavourites
          .where((reaction) => !reaction.startsWith('sticker:'))
          .toList(growable: false),
      loader: allowed == null
          ? null
          : () async => sgEmojiCatalog
                .where((item) => allowed.contains(item.emoji))
                .toList(growable: false),
    );
    if (emoji == null || !mounted) return;
    setState(() {
      _recentReactions.remove(emoji);
      _recentReactions.insert(0, emoji);
      if (_recentReactions.length > 6) _recentReactions.removeLast();
    });
    unawaited(_controller.toggleReaction(entry.id, emoji));
  }

  void _onComposerTextChanged(String text) {
    _controller.onTextChanged(text);
    if (text.trim().isNotEmpty) {
      _controller.onComposerActivity(SgActivityKind.typing);
    } else {
      unawaited(_controller.stopComposerActivity(SgActivityKind.typing));
    }
  }

  Widget _richToolbar(SgLocalizations l10n) {
    final theme = SgTheme.of(context);
    Widget button(
      String glyph,
      String label,
      SgMarkupCommand command,
      String key,
    ) {
      return Padding(
        padding: EdgeInsets.only(right: SgTokens.space[1]),
        child: SgPressable(
          key: ValueKey(key),
          semanticLabel: label,
          onTap: () => _applyMarkup(command),
          borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
          builder: (context, state) {
            final pressed = state == SgPressableState.pressed;
            return Container(
              constraints: BoxConstraints(minHeight: SgTokens.target.min),
              padding: EdgeInsets.symmetric(horizontal: SgTokens.space[2]),
              decoration: BoxDecoration(
                color: pressed ? theme.s3 : theme.s2,
                borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
                border: Border.all(color: theme.line),
              ),
              alignment: Alignment.center,
              child: Text(
                glyph,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: theme.text),
              ),
            );
          },
        ),
      );
    }

    return Container(
      key: const ValueKey('sg-rich-toolbar'),
      width: double.infinity,
      color: theme.s1,
      padding: EdgeInsets.symmetric(
        horizontal: SgTokens.space[2],
        vertical: SgTokens.space[0],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            button('B', l10n.richBold, SgMarkupCommand.bold, 'sg-rich-bold'),
            button(
              'I',
              l10n.richItalic,
              SgMarkupCommand.italic,
              'sg-rich-italic',
            ),
            button(
              '</>',
              l10n.richMonospace,
              SgMarkupCommand.monospace,
              'sg-rich-monospace',
            ),
            button(
              'S',
              l10n.richStrikethrough,
              SgMarkupCommand.strikethrough,
              'sg-rich-strike',
            ),
            button('>', l10n.richQuote, SgMarkupCommand.quote, 'sg-rich-quote'),
            button(
              '||',
              l10n.richSpoiler,
              SgMarkupCommand.spoiler,
              'sg-rich-spoiler',
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _setGlobalReceipts(bool value) async {
    final bridge = _controller.bridge;
    if (bridge != null) await sgWriteReadReceiptsGlobal(bridge, value);
    _controller.applyGlobalReceipts(value);
  }

  void _sendFromComposer(String text) {
    unawaited(_controller.send(text));
    _composer.clear();
    _controller.onTextChanged('');
    unawaited(_controller.stopComposerActivity(SgActivityKind.typing));
  }

  /// Sends the composer text with the Whisper rule set and offers the one-tap
  /// chat default. SG:MSG-17
  void _sendWhisperFromComposer(String text) {
    unawaited(_controller.send(text, whisper: true));
    _composer.clear();
    _controller.onTextChanged('');
    unawaited(_controller.stopComposerActivity(SgActivityKind.typing));
    final l10n = SgLocalizations.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.whisperDefaultAction),
        action: SnackBarAction(
          key: const ValueKey('sg-whisper-default-action'),
          label: l10n.whisperDefaultSetAction,
          onPressed: () => unawaited(_setWhisperDefault(true)),
        ),
      ),
    );
  }

  Future<void> _setWhisperDefault(bool value) async {
    await _controller.setChatWhisperDefault(value);
    if (!mounted) return;
    final l10n = SgLocalizations.of(context);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(value ? l10n.whisperDefaultOn : l10n.whisperDefaultOff),
      ),
    );
  }

  /// Starts recording a voice-first reply. SG:MSG-38
  Future<void> _startVoiceReply() async {
    if (_recordingVoice) return;
    _controller.onComposerActivity(SgActivityKind.recording);
    try {
      await _recorder.start();
      if (!mounted) return;
      setState(() => _recordingVoice = true);
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(SgLocalizations.of(context).voiceFailed)),
      );
    }
  }

  Future<void> _finishVoiceReply() async {
    if (!_recordingVoice) return;
    setState(() => _recordingVoice = false);
    unawaited(_controller.stopComposerActivity(SgActivityKind.recording));
    final l10n = SgLocalizations.of(context);
    try {
      final voice = await _recorder.stop();
      if (voice == null) {
        if (mounted) {
          ScaffoldMessenger.maybeOf(context)
              ?.showSnackBar(SnackBar(content: Text(l10n.voiceFailed)));
        }
        return;
      }
      if (voice.base64.length > sgMaxVoiceNoteBytes * 2 ||
          voice.durationMs > sgMaxVoiceNoteMs) {
        if (mounted) {
          ScaffoldMessenger.maybeOf(context)
              ?.showSnackBar(SnackBar(content: Text(l10n.voiceTooLarge)));
        }
        return;
      }
      await _controller.sendVoiceNote(
        base64: voice.base64,
        durationMs: voice.durationMs,
      );
    } on Object {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(l10n.voiceFailed)));
      }
    }
  }

  Future<void> _cancelVoiceReply() async {
    if (!_recordingVoice) return;
    setState(() => _recordingVoice = false);
    unawaited(_controller.stopComposerActivity(SgActivityKind.recording));
    try {
      await _recorder.cancel();
    } on Object {
      // Nothing was recorded.
    }
  }

  Future<void> _playVoice(String base64) async {
    if (_playingVoice) {
      await _recorder.stopPlay();
      if (mounted) setState(() => _playingVoice = false);
      return;
    }
    try {
      await _recorder.play(base64);
      if (mounted) setState(() => _playingVoice = true);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(SgLocalizations.of(context).voiceFailed)),
        );
      }
    }
  }

  /// Voice-first reply strip shown while replying: hold the mic, release to
  /// send a voice note that quotes the replied message. SG:MSG-38
  Widget _voiceReplyStrip(SgLocalizations l10n) {
    final theme = SgTheme.of(context);
    return Container(
      key: const ValueKey('sg-voice-reply-strip'),
      width: double.infinity,
      color: theme.s1,
      padding: EdgeInsets.symmetric(
        horizontal: SgTokens.space[2],
        vertical: SgTokens.space[1],
      ),
      child: Row(
        children: [
          SgIcon(
            _recordingVoice ? 'microphone-stage' : 'microphone',
            size: SgTokens.space[5],
            color: _recordingVoice ? theme.danger : theme.accentFill,
          ),
          SizedBox(width: SgTokens.space[2]),
          Expanded(
            child: SgBidiText(
              _recordingVoice ? l10n.voiceRecording : l10n.voiceHoldToRecord,
              key: const ValueKey('sg-voice-reply-label'),
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: theme.text),
              direction: Directionality.of(context),
            ),
          ),
          GestureDetector(
            key: const ValueKey('sg-composer-hold-mic'),
            behavior: HitTestBehavior.opaque,
            onLongPressStart: (_) => unawaited(_startVoiceReply()),
            onLongPressEnd: (_) => unawaited(_finishVoiceReply()),
            onLongPressCancel: () => unawaited(_cancelVoiceReply()),
            child: Semantics(
              button: true,
              label: l10n.voiceHoldToRecord,
              child: Container(
                constraints: BoxConstraints(
                  minWidth: SgTokens.target.min,
                  minHeight: SgTokens.target.min,
                ),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _recordingVoice ? theme.danger : theme.s2,
                  borderRadius: BorderRadius.circular(SgTokens.target.min),
                  border: Border.all(color: theme.line),
                ),
                child: SgIcon(
                  'microphone',
                  size: SgTokens.space[5],
                  color: _recordingVoice ? theme.onVault : theme.accentFill,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _applyMention(String username) {
    final next = _controller.applyMention(_composer.text, username);
    _composer.text = next;
    _composer.selection = TextSelection.collapsed(offset: next.length);
    _controller.onTextChanged(next);
    unawaited(_controller.recordMention(username));
  }

  Widget _mentionBar(SgLocalizations l10n) {
    final suggestions = _controller.mentionSuggestions;
    if (_controller.mentionQuery == null || suggestions.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = SgTheme.of(context);
    return Semantics(
      label: l10n.chatMentionLabel,
      container: true,
      child: Container(
        key: const ValueKey('sg-chat-mentions'),
        width: double.infinity,
        color: theme.s1,
        padding: EdgeInsets.symmetric(
          horizontal: SgTokens.space[2],
          vertical: SgTokens.space[1],
        ),
        child: Wrap(
          spacing: SgTokens.space[1],
          runSpacing: SgTokens.space[1],
          children: [
            for (final name in suggestions)
              SgChip(
                key: ValueKey('sg-mention-$name'),
                label: '@$name',
                variant: SgChipVariant.suggestion,
                onPressed: () => _applyMention(name),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final status = _controller.status;
        final entries = _controller.timeline;
        final replyTarget = _controller.replyTarget;
        final editingTarget = _controller.editingTarget;
        final editing = _controller.editingId != null;
        final quote = _controller.quote;
        final settings = _controller.signals;
        String? theirTimeLine;
        var quietNow = false;
        if (settings.theirTimeVisible && settings.hasTheirTime) {
          final nowMs = DateTime.now().millisecondsSinceEpoch;
          final offset = settings.theirUtcOffsetMin!;
          final local = DateTime.fromMillisecondsSinceEpoch(
            nowMs,
            isUtc: true,
          ).add(Duration(minutes: offset));
          final localizations = MaterialLocalizations.of(context);
          theirTimeLine = localizations.formatTimeOfDay(
            TimeOfDay.fromDateTime(local),
            alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
          );
          quietNow = sgIsQuietHours(
            nowMs,
            SgTimeShare(
              utcOffsetMin: offset,
              quietStartMin: settings.theirQuietStartMin,
              quietEndMin: settings.theirQuietEndMin,
            ),
          );
        }
        Widget content;
        if (status == SgChatStatus.loading) {
          content = const _ChatLoading();
        } else if (status == SgChatStatus.error) {
          content = _ChatStatePanel(
            key: const ValueKey('sg-chat-error'),
            title: l10n.chatError,
            actionLabel: l10n.chatRetry,
            onAction: () => unawaited(_controller.load()),
          );
        } else if (status == SgChatStatus.offline) {
          content = _ChatStatePanel(
            key: const ValueKey('sg-chat-offline'),
            title: l10n.chatOffline,
            actionLabel: l10n.chatRetry,
            onAction: () => unawaited(_controller.load()),
          );
        } else if (status == SgChatStatus.permissionDenied) {
          content = _ChatStatePanel(
            key: const ValueKey('sg-chat-permission'),
            title: l10n.chatPermissionDenied,
          );
        } else {
          content = Column(
            children: [
              if (_controller.offline)
                Padding(
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  child: SgBanner(
                    key: const ValueKey('sg-chat-offline-banner'),
                    variant: SgBannerVariant.warning,
                    message: l10n.chatOffline,
                    actionLabel: l10n.chatRetry,
                    onAction: () => unawaited(_controller.retryNow()),
                  ),
                ),
              if (_controller.permissionDenied)
                Padding(
                  padding: EdgeInsets.all(SgTokens.space[2]),
                  child: SgBanner(
                    key: const ValueKey('sg-chat-permission-banner'),
                    variant: SgBannerVariant.warning,
                    message: l10n.chatPermissionDenied,
                  ),
                ),
              SgPinnedBar(
                controller: _controller,
                onOpenList: () =>
                    unawaited(showSgPinnedSheet(context, _controller)),
              ),
              Expanded(
                child: entries.isEmpty
                    ? Center(
                        child: Padding(
                          padding: EdgeInsets.all(SgTokens.space[4]),
                          child: SgEmptyState(
                            key: const ValueKey('sg-chat-empty'),
                            variant: SgEmptyStateVariant.chat,
                            title: l10n.chatEmptyTitle,
                            message: l10n.chatEmptyBody,
                          ),
                        ),
                      )
                    : NotificationListener<ScrollNotification>(
                        onNotification: (notification) {
                          if (notification.metrics.pixels <= 120) {
                            unawaited(_controller.loadOlder());
                          }
                          return false;
                        },
                        child: ListView.builder(
                          key: const ValueKey('sg-chat-messages'),
                          padding: EdgeInsets.all(SgTokens.space[2]),
                          itemCount:
                              entries.length +
                              (_controller.hasOlder || _controller.loadingOlder
                                  ? 1
                                  : 0),
                          itemBuilder: (context, index) {
                            final older =
                                _controller.hasOlder ||
                                _controller.loadingOlder;
                            if (older && index == 0) {
                              return Padding(
                                key: const ValueKey('sg-chat-older'),
                                padding: EdgeInsets.all(SgTokens.space[2]),
                                child: const SgSkeleton(
                                  variant: SgSkeletonVariant.listRow,
                                ),
                              );
                            }
                            final entry = entries[index - (older ? 1 : 0)];
                            final url =
                                entry.kind == SgMessageKind.text &&
                                    !entry.isTombstone
                                ? sgFirstLinkUrl(entry.text)
                                : null;
                            final rule = _rules?.chatMessageRules[entry.id];
                            final locked =
                                rule?.requireUnlock == true &&
                                !(_rules?.isUnlocked(entry.id) ?? false);
                            return _MessageBubble(
                              key: ValueKey('sg-message-${entry.id}'),
                              entry: entry,
                              controller: _controller,
                              l10n: l10n,
                              settings: settings,
                              linkUrl: url,
                              preview: _controller.previewFor(entry.id),
                              previewLoading: _controller.isPreviewLoading(
                                entry.id,
                              ),
                              highlighted:
                                  _controller.highlightedId == entry.id,
                              rule: rule,
                              whisper:
                                  _controller.isWhisper(entry.id) ||
                                  (rule?.isWhisper ?? false),
                              voicePlaying: _playingVoice,
                              onPlayVoice: _playVoice,
                              nastaliq: _nastaliq,
                              bubbleStyle: (_appearance ?? _controller.appearance)
                                  .effectiveBubbleStyleId,
                              stickerPhrases: _stickersById,
                              onSwipeReply: entry.isTombstone
                                  ? null
                                  : () => _controller.selectReply(entry),
                              onUnlock: locked
                                  ? () => _rules?.unlockMessage(entry.id)
                                  : null,
                              onBadgeSeen: _rules == null
                                  ? null
                                  : () => unawaited(
                                      _rules!.markMessageBadgeSeen(entry.id),
                                    ),
                              onOpenMenu: () => _openMessageMenu(entry),
                              onDoubleTap: () => _openReactionPicker(entry),
                              chatTitle: widget.chatId,
                              threadSummary:
                                  _controller.threadSummaries[entry.id],
                              onOpenThread: () => unawaited(_openThread(entry)),
                            );
                          },
                        ),
                      ),
              ),
              SgTypingIndicatorBar(
                activities: _controller.activeActivities,
                l10n: l10n,
              ),
              _mentionBar(l10n),
              if (replyTarget != null) _voiceReplyStrip(l10n),
              SgPersonaStrip(controller: _controller),
              CallbackShortcuts(
                bindings: <ShortcutActivator, VoidCallback>{
                  const SingleActivator(
                    LogicalKeyboardKey.keyB,
                    control: true,
                  ): () =>
                      _applyMarkup(SgMarkupCommand.bold),
                  const SingleActivator(
                    LogicalKeyboardKey.keyI,
                    control: true,
                  ): () =>
                      _applyMarkup(SgMarkupCommand.italic),
                  const SingleActivator(
                    LogicalKeyboardKey.keyE,
                    control: true,
                  ): () =>
                      _applyMarkup(SgMarkupCommand.monospace),
                  const SingleActivator(
                    LogicalKeyboardKey.keyX,
                    control: true,
                    shift: true,
                  ): () =>
                      _applyMarkup(SgMarkupCommand.strikethrough),
                  const SingleActivator(
                    LogicalKeyboardKey.keyQ,
                    control: true,
                    shift: true,
                  ): () =>
                      _applyMarkup(SgMarkupCommand.quote),
                },
                child: Focus(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_toolbarVisible && _controller.richTextEnabled)
                        _richToolbar(l10n),
                      if (_controller.chatDefaultTemplateId ==
                          sgRuleTemplateWhisper)
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: SgTokens.space[2],
                            vertical: SgTokens.space[0],
                          ),
                          child: SgBidiText(
                            l10n.whisperDefaultOn,
                            key: const ValueKey('sg-whisper-default-active'),
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: SgTheme.of(context).accentFill,
                                ),
                            direction: Directionality.of(context),
                          ),
                        ),
                      SgComposer(
                        key: const ValueKey('sg-chat-composer'),
                        variant: editing
                            ? SgComposerVariant.edit
                            : quote != null || replyTarget != null
                            ? SgComposerVariant.reply
                            : SgComposerVariant.text,
                        controller: _composer,
                        hintText: l10n.chatInputHint,
                        sendLabel: l10n.chatSendLabel,
                        onSend: _sendFromComposer,
                        onChanged: _onComposerTextChanged,
                        onSendLongPress: () => unawaited(
                          showSgSilentSendSheet(context, _controller),
                        ),
                        onWhisperSend: _sendWhisperFromComposer,
                        whisperPreviewLabel: l10n.whisperPreviewLabel,
                        whisperArmedLabel: l10n.whisperSendArmed,
                        whisperHint: l10n.whisperSendHint,
                        contextLabel: editing
                            ? l10n.chatEditLabel
                            : quote != null
                            ? l10n.chatQuoteLabel
                            : l10n.chatReplyLabel,
                        contextText: editing
                            ? (editingTarget?.text ?? '')
                            : quote != null
                            ? quote.text
                            : (replyTarget?.text ?? ''),
                        cancelLabel: l10n.chatCancelLabel,
                        onCancel: editing
                            ? _controller.cancelEdit
                            : quote != null
                            ? _controller.cancelQuote
                            : _controller.cancelReply,
                        undoProgress: _controller.isUndoing
                            ? _controller.undoProgress
                            : null,
                        onUndo: _controller.isUndoing
                            ? () => unawaited(_controller.undoSend())
                            : null,
                        undoLabel: l10n.chatUndoLabel,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }
        final theme = SgTheme.of(context);
        final appearance = _appearance ?? _controller.appearance;
        final accentId = appearance.effectiveAccentId;
        final scaffold = _ChatScaffold(
          chatId: widget.chatId,
          waitingCount: _controller.waitingCount,
          wallpaperId: appearance.effectiveWallpaperId,
          theirTimeLine: theirTimeLine,
          quietNow: quietNow,
          onQueue: () => unawaited(_openQueue()),
          onSettings: () => unawaited(_openSettings()),
          onSearch: () => unawaited(_openSearch()),
          onSchedule: () => unawaited(_openSchedule()),
          onInfo: () => unawaited(_openInfo()),
          ruleCount: _rules?.chatRule?.activeCount ?? 0,
          onRules: () {
            final rules = _rules;
            if (rules != null) unawaited(rules.markChatBadgeSeen());
            unawaited(
              Navigator.of(
                context,
              ).pushNamed('/chats/${Uri.encodeComponent(widget.chatId)}/rules'),
            );
          },
          child: content,
        );
        if (accentId == null || accentId == theme.accentId) return scaffold;
        return Theme(
          data: SgThemeData.resolve(
            themeId: theme.themeId,
            accentId: accentId,
          ).themeData,
          child: scaffold,
        );
      },
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    super.key,
    this.nastaliq = SgNastaliqStyle.off,
    this.bubbleStyle = 'rounded',
    this.stickerPhrases = const <String, SgTextSticker>{},
    required this.entry,
    required this.controller,
    required this.l10n,
    required this.settings,
    required this.onOpenMenu,
    required this.onDoubleTap,
    this.linkUrl,
    this.preview,
    this.previewLoading = false,
    this.highlighted = false,
    this.rule,
    this.onUnlock,
    this.onBadgeSeen,
    this.whisper = false,
    this.onSwipeReply,
    this.voicePlaying = false,
    this.onPlayVoice,
    this.chatTitle = '',
    this.threadSummary,
    this.onOpenThread,
  });

  final SgTimelineEntry entry;
  final SgChatController controller;
  final SgLocalizations l10n;
  final SgSignalSettings settings;
  final String? linkUrl;
  final SgLinkPreview? preview;
  final bool previewLoading;
  final bool highlighted;
  final SgMessageRule? rule;
  final VoidCallback? onUnlock;
  final VoidCallback? onBadgeSeen;
  final VoidCallback onOpenMenu;
  final VoidCallback onDoubleTap;
  final bool whisper;
  final VoidCallback? onSwipeReply;
  final bool voicePlaying;
  final Future<void> Function(String base64)? onPlayVoice;
  final String chatTitle;
  final SgThreadSummary? threadSummary;
  final VoidCallback? onOpenThread;
  final SgNastaliqStyle nastaliq;
  final String bubbleStyle;
  final Map<String, SgTextSticker> stickerPhrases;

  String _timeLabel(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final time = TimeOfDay.fromDateTime(
      DateTime.fromMillisecondsSinceEpoch(entry.timeMs),
    );
    return localizations.formatTimeOfDay(
      time,
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = SgTheme.of(context);
    final outgoing = entry.direction == SgMessageDirection.outgoing;
    final bubbleKind = entry.isTombstone
        ? SgChatBubbleKind.system
        : whisper
        ? SgChatBubbleKind.whisper
        : outgoing
        ? SgChatBubbleKind.outgoing
        : SgChatBubbleKind.incoming;
    final voiceNote = entry.kind == SgMessageKind.voice
        ? SgVoiceNote.decode(entry.text)
        : null;
    final showForwardedMany =
        !entry.isTombstone &&
        !entry.originHidden &&
        entry.forwardCount >= sgForwardManyThreshold;
    final showForwarded =
        !entry.isTombstone &&
        !entry.originHidden &&
        entry.forwardCount > 0 &&
        !showForwardedMany;
    final covered = sgCapsuleCovered(entry.opensAtMs, controller.clockMs());
    final locked = rule?.requireUnlock == true && onUnlock != null;
    final capsuleLabel = covered
        ? l10n.scheduleCapsuleCover(
            MaterialLocalizations.of(context).formatMediumDate(
              DateTime.fromMillisecondsSinceEpoch(entry.opensAtMs!),
            ),
          )
        : null;
    final text = entry.isTombstone
        ? l10n.chatMessageDeleted
        : (capsuleLabel ?? entry.text);
    final reactions = entry.reactions.entries.toList(growable: false);
    final glyph = sgReceiptGlyphFor(
      entry.state.wireValue,
      showDelivered: settings.showDelivered,
      showRead: settings.showRead,
    );
    final outgoingTextStyle = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: outgoing ? theme.onVault : theme.onBubbleIn);
    return Padding(
      padding: EdgeInsets.only(bottom: SgTokens.space[2]),
      child: Column(
        crossAxisAlignment: outgoing
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          if (entry.replyPreview != null)
            Container(
              key: ValueKey('sg-message-reply-${entry.id}'),
              margin: EdgeInsets.only(bottom: SgTokens.space[0]),
              padding: EdgeInsets.symmetric(
                horizontal: SgTokens.space[2],
                vertical: SgTokens.space[1],
              ),
              decoration: BoxDecoration(
                color: theme.s1,
                borderRadius: BorderRadius.circular(SgTokens.radius['chip']!),
                border: BorderDirectional(
                  start: BorderSide(
                    color: theme.accentFill,
                    width: SgTokens.component.composerContextBar,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SgBidiText(
                    l10n.chatReplyLabel,
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: theme.accentFill),
                  ),
                  SgBidiText(
                    entry.replyPreview!,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: theme.text2),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    direction: Directionality.of(context),
                  ),
                ],
              ),
            ),
          if (entry.quoteText != null)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: SgTokens.component.bubbleMaxWidth,
              ),
              child: SgQuoteBlockView(
                messageId: entry.id,
                quoteText: entry.quoteText!,
                quoteChatId: entry.quoteChatId,
                quoteMessageId: entry.quoteId,
              ),
            ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onDoubleTap: onDoubleTap,
            onLongPress: onOpenMenu,
            onHorizontalDragEnd: onSwipeReply == null
                ? null
                : (details) {
                    final velocity = details.primaryVelocity ?? 0;
                    if (velocity.abs() >= 250) onSwipeReply!();
                  },
            child: Container(
              decoration: highlighted
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(
                        SgTokens.radius['bubble']!,
                      ),
                      border: Border.all(color: theme.accentFill),
                    )
                  : null,
              child: SgChatBubble(
                text: text,
                time: _timeLabel(context),
                bubbleStyle: bubbleStyle,
                kind: bubbleKind,
                whisperLabel: whisper ? l10n.whisperBadge : null,
                semanticLabel: locked
                    ? l10n.rulesLockedMessage
                    : entry.isContactCard
                    ? l10n.chatContactCard
                    : covered
                    ? capsuleLabel!
                    : sgPlainTextOf(text, enabled: controller.richTextEnabled),
                body: entry.isTombstone
                    ? null
                    : locked
                    ? Row(
                        key: ValueKey('sg-message-locked-${entry.id}'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SgIcon(
                            'lock-key',
                            size: SgTokens.component.bubbleIcon,
                            color: outgoing ? theme.onVault : theme.onBubbleIn,
                          ),
                          SizedBox(width: SgTokens.space[0]),
                          Flexible(
                            child: SgBidiText(
                              l10n.rulesLockedMessage,
                              style: outgoingTextStyle,
                              direction: Directionality.of(context),
                            ),
                          ),
                          SizedBox(width: SgTokens.space[0]),
                          SgTonalButton(
                            key: ValueKey('sg-message-unlock-${entry.id}'),
                            label: l10n.rulesUnlock,
                            onPressed: onUnlock!,
                          ),
                        ],
                      )
                    : covered
                    ? Row(
                        key: ValueKey('sg-capsule-cover-${entry.id}'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SgIcon(
                            'hourglass',
                            size: SgTokens.component.bubbleIcon,
                            color: outgoing ? theme.onVault : theme.onBubbleIn,
                          ),
                          SizedBox(width: SgTokens.space[0]),
                          Flexible(
                            child: SgBidiText(
                              capsuleLabel!,
                              style: outgoingTextStyle,
                              direction: Directionality.of(context),
                            ),
                          ),
                        ],
                      )
                    : entry.isContactCard
                    ? SgContactCardBubble(
                        messageId: entry.id,
                        rawBody: entry.text,
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (showForwardedMany || showForwarded)
                            SgBidiText(
                              showForwardedMany
                                  ? l10n.forwardedManyTimes
                                  : l10n.forwardedLabel,
                              key: ValueKey('sg-forwarded-label-${entry.id}'),
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: outgoing
                                        ? theme.onVault
                                        : theme.text2,
                                    fontWeight: FontWeight.w600,
                                  ),
                              direction: Directionality.of(context),
                            ),
                          if (voiceNote != null)
                            Row(
                              key: ValueKey('sg-voice-note-${entry.id}'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SgPressable(
                                  key: ValueKey('sg-voice-play-${entry.id}'),
                                  semanticLabel: l10n.voicePlay,
                                  onTap: () => unawaited(
                                    onPlayVoice?.call(voiceNote.base64) ??
                                        Future<void>.value(),
                                  ),
                                  minWidth: SgTokens.target.min,
                                  minHeight: SgTokens.target.min,
                                  builder: (context, state) => SgIcon(
                                    voicePlaying
                                        ? 'microphone-stage'
                                        : 'speaker-high',
                                    size: SgTokens.space[5],
                                    color: outgoing
                                        ? theme.onVault
                                        : theme.onBubbleIn,
                                  ),
                                ),
                                Flexible(
                                  child: SgBidiText(
                                    '${l10n.voiceNoteLabel} · ${(voiceNote.durationMs / 1000).ceil()}s',
                                    style: outgoingTextStyle,
                                    direction: Directionality.of(context),
                                  ),
                                ),
                              ],
                            )
                          else if (entry.stickerStyle != null)
                            SgStickerText(
                              key: ValueKey('sg-sticker-bubble-${entry.id}'),
                              phrase: entry.text,
                              styleId: entry.stickerStyle!,
                              fontSize: 26,
                              color: outgoing ? theme.onVault : theme.onBubbleIn,
                              textAlign: TextAlign.start,
                            )
                          else if (nastaliq != SgNastaliqStyle.off)
                            SgBidiText(
                              entry.text,
                              key: ValueKey('sg-nastaliq-${entry.id}'),
                              style: outgoingTextStyle,
                              nastaliq: nastaliq,
                              direction: Directionality.of(context),
                            )
                          else
                            SgRichTextView(
                              key: ValueKey('sg-rich-${entry.id}'),
                              text: entry.text,
                              style: outgoingTextStyle,
                              enabled: controller.richTextEnabled,
                            ),
                        ],
                      ),
              ),
            ),
          ),
          if (linkUrl != null && settings.linkPreviewsEnabled)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: SgTokens.component.bubbleMaxWidth,
              ),
              child: SgLinkPreviewCard(
                messageId: entry.id,
                url: linkUrl!,
                preview: preview,
                loading: previewLoading,
              ),
            ),
          if (entry.keptCopy && !entry.isTombstone)
            Padding(
              padding: EdgeInsets.only(top: SgTokens.space[0]),
              child: SgKeptBadge(
                key: ValueKey('sg-kept-badge-${entry.id}'),
                label: l10n.keptBadge,
              ),
            ),
          if (threadSummary != null && !entry.isTombstone)
            Padding(
              padding: EdgeInsets.only(top: SgTokens.space[0]),
              child: SgThreadChip(
                summary: threadSummary!,
                l10n: l10n,
                chatTitle: chatTitle,
                onTap: onOpenThread,
              ),
            ),
          if (entry.edited && !entry.isTombstone)
            Padding(
              padding: EdgeInsets.only(top: SgTokens.space[0] / 2),
              child: SgBidiText(
                l10n.chatMessageEdited,
                key: ValueKey('sg-message-edited-${entry.id}'),
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: theme.text2),
                direction: Directionality.of(context),
              ),
            ),
          if (outgoing && !entry.isTombstone)
            Padding(
              padding: EdgeInsets.only(top: SgTokens.space[0] / 2),
              child: Row(
                key: ValueKey('sg-message-status-${entry.id}'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  SgReceiptGlyphView(
                    glyph: glyph,
                    onLongPress: () => unawaited(
                      showSgReceiptTimeline(
                        context,
                        entry: entry,
                        settings: settings,
                      ),
                    ),
                  ),
                  if (entry.silent) ...[
                    SizedBox(width: SgTokens.space[0]),
                    Semantics(
                      label: l10n.silentSendBadge,
                      child: SgIcon(
                        'bell-slash',
                        key: ValueKey('sg-message-silent-${entry.id}'),
                        size: SgTokens.component.bubbleIcon,
                        color: theme.text2,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          if (entry.isTombstone)
            SgGhostButton(
              key: ValueKey('sg-message-tombstone-hide-${entry.id}'),
              label: l10n.chatHideTombstone,
              onPressed: () => unawaited(controller.hideTombstone(entry)),
            ),
          if (rule != null && rule!.hasRules)
            Padding(
              padding: EdgeInsets.only(top: SgTokens.space[0]),
              child: SgRuleBadge(
                key: ValueKey('sg-message-rule-badge-${entry.id}'),
                label: l10n.rulesBadge,
                icon: 'shield-check',
                seen: rule!.badgeSeen,
                onSeen: onBadgeSeen,
              ),
            ),
          if (reactions.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: SgTokens.space[0]),
              child: Wrap(
                spacing: SgTokens.space[0],
                children: [
                  for (final reaction in reactions)
                    SgChip(
                      key: ValueKey(
                        'sg-reaction-chip-${entry.id}-${reaction.key}',
                      ),
                      label:
                          '${sgReactionDisplayText(reaction.key, stickerPhrases)} ${reaction.value}',
                      variant: SgChipVariant.filter,
                      selected: entry.myReactions.contains(reaction.key),
                      onSelected: (_) => unawaited(
                        controller.toggleReaction(entry.id, reaction.key),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
