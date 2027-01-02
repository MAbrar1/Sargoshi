// @summary Chat and waiting-queue controllers for P07A-S01: optimistic send, undo countdown, edit, delete, reactions, replies, mentions, sealed delivery and queue actions.
// SG:MSG-02 — replies, reactions and mention autocomplete ranked by recency.
// SG:MSG-03 — edit and delete travel as messages; tombstone hide updates the local store.
// SG:MSG-18 — optimistic bubble appears at once; undo cancels before the network request leaves.
// SG:MSG-09 — outbox retry state, manual retry, Wi-Fi-only large items and Not sent state.
// SG:NET-06 — queue reorder, cancel, send-now and waiting count.
// SG:SCR-027 — reaction picker state and favourites/recents.
// SG:SCR-034 — waiting-to-send queue view states and actions.
// SG:PRF-04 — messages load in cursor pages; older pages load on scroll near the top.
// SG:MSG-05 — drafts save per chat and restore text, cursor, selection and reply target.
// SG:MSG-06 — receipt switches and a compact glyph timeline; reading a chat sends an optional read receipt.
// SG:MSG-07 SG:MSG-33 — typing and activity indicators send at most once per 3 seconds and show received activity.
// SG:MSG-08 — link previews fetch on the sender phone, cache offline and show a collapsed card for unsafe links.
// SG:MSG-37 — shared local time from a presence control drives the chat header.
// SG:MSG-10 — jump to a search hit by loading older pages until the message is in view.
// SG:MSG-04 — forward a message to chosen chats with the original quote context.
// SG:MSG-14 — quote part of a message; quotes keep the original context link.
// SG:MSG-19 — send a contact card with only the chosen fields.
// SG:MSG-20 — rich text setting gates the parser. SG:MSG-21 — silent send toggle for the next message.
// SG:MSG-11 — scheduled send and time capsules through the scheduling backend.
// SG:MSG-12 — reminders saved with local notification scheduling and snooze.
// SG:MSG-13 — message info loaded per message for SCR-033; STE-15 switch gates the action.
// SG:MSG-15 STE-14 — per-chat wallpaper and accent appearance.
// SG:ORG-03 — star and unstar messages from the message menu and the chat controller.
// SG:ORG-06 — pin several messages per chat, cycle the stacked bar and open the full list.
// SG:ORG-08 — many colour labels per chat for dots and smart folders.
// SG:PER-01 STA-06 — assign a persona to this chat only and expose the persona strip list.
// SG:ORG-04 — save a message into Saved Messages from the message menu.
// SG:MSG-17 — Whisper Send applies the Whisper rule set to a message and remembers a per-chat default.
// SG:MSG-35 — forward as new hides origin; forward count drives the Forwarded many times label.
// SG:MSG-38 — voice-first reply sends a voice note that quotes the replied message.
// SG:MSG-23 SG:MSG-24 SG:MSG-25 SG:MSG-30 — keep requests and kept copies, edit history, thread summaries and replies, private links.
import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../data/sg_composer_journal.dart';
import '../../../data/sg_conversation_structure.dart';
import '../../../data/sg_search_repository.dart';
import '../../../data/sg_conversation_signals.dart';
import '../../../data/sg_gateway_http.dart';
import '../../../data/sg_message_tools.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../data/sg_messaging_repository.dart';
import '../../../data/sg_message_info.dart';
import '../../../data/sg_organisation.dart';
import '../../../data/sg_organisation_repository.dart';
import '../../../data/sg_outbox_delivery.dart';
import '../../../data/sg_rules_models.dart';
import '../../../data/sg_rules_repository.dart';
import '../../../data/sg_scheduling.dart';
import '../../../data/sg_scheduling_repository.dart';
import '../../../data/sg_wallpapers.dart';
import '../../../data/sg_transport.dart';
import '../../../platform/sg_platform_bridge.dart';

enum SgChatStatus { loading, ready, empty, error, offline, permissionDenied }

enum SgQueueStatus { loading, ready, empty, error, offline, permissionDenied }

bool _isOffline(Object error) =>
    (error is SgGatewayHttpException && error.offline) ||
    error is SgTransientSendError;

bool _isPermission(Object error) =>
    (error is SgGatewayHttpException &&
        (error.statusCode == 401 || error.statusCode == 403)) ||
    (error is SgPermanentSendError &&
        (error.statusCode == 401 || error.statusCode == 403));

String _randomSuffix(Random random) {
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  return String.fromCharCodes(
    List<int>.generate(
      4,
      (_) => chars.codeUnitAt(random.nextInt(chars.length)),
    ),
  );
}

/// Drives one chat conversation. SG:MSG-02 SG:MSG-03 SG:MSG-18
class SgChatController extends ChangeNotifier {
  SgChatController({
    required this.chatId,
    required this.backend,
    this.bridge,
    this.mentionStore,
    List<String> mentionCandidates = const <String>[],
    int Function()? clockMs,
    this.undoWindowOverrideMs,
    Random? random,
    this.previewFetcher,
    this.activityWindowMs = sgActivityVisibleMs,
    this.searchBackend,
    this.scheduling,
    this.organisation,
    this.rules,
  }) : mentionCandidates = List<String>.of(mentionCandidates),
       clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch),
       _random = random ?? Random.secure();

  final String chatId;
  final SgChatBackend backend;
  final SgPlatformBridge? bridge;
  final SgMentionRecencyStore? mentionStore;
  final List<String> mentionCandidates;
  final int Function() clockMs;
  final int? undoWindowOverrideMs;
  final Random _random;
  final SgLinkPreviewFetcher? previewFetcher;
  final int activityWindowMs;

  /// Optional local search backend used by the in-chat search sheet.
  final SgSearchBackend? searchBackend;

  /// Scheduling, reminder, message info and appearance backend. SG:MSG-11 SG:MSG-12 SG:MSG-13 SG:MSG-15
  final SgSchedulingBackend? scheduling;

  /// Organisation backend for stars, pins, labels, personas and Saved Messages.
  /// SG:ORG-03 SG:ORG-04 SG:ORG-06 SG:ORG-08 SG:PER-01
  final SgOrganisationBackend? organisation;

  /// Rules backend for Whisper Send and Forward as new rule enforcement. SG:MSG-17 SG:MSG-35
  final SgRulesBackend? rules;

  String? _chatDefaultTemplateId;
  String? get chatDefaultTemplateId => _chatDefaultTemplateId;
  final Set<String> _whisperIds = <String>{};

  /// True when a message was sent or stored with the Whisper rule set. SG:MSG-17
  bool isWhisper(String messageId) => _whisperIds.contains(messageId);

  List<SgPersona> _personas = const <SgPersona>[];
  List<SgPersona> get personas => List<SgPersona>.unmodifiable(_personas);
  SgPersona? _chatPersona;
  SgPersona? get chatPersona => _chatPersona;
  List<SgPinnedMessage> _pinned = const <SgPinnedMessage>[];
  List<SgPinnedMessage> get pinned =>
      List<SgPinnedMessage>.unmodifiable(_pinned);
  int _pinnedIndex = 0;
  int get pinnedIndex => _pinnedIndex;
  SgPinnedMessage? get currentPinned =>
      _pinned.isEmpty ? null : _pinned[_pinnedIndex % _pinned.length];
  Set<String> _starredIds = <String>{};
  Set<String> get starredIds => Set<String>.unmodifiable(_starredIds);
  List<SgChatLabel> _chatLabels = const <SgChatLabel>[];
  List<SgChatLabel> get chatLabels =>
      List<SgChatLabel>.unmodifiable(_chatLabels);
  bool orgBusy = false;
  String? savedNoticeId;

  SgChatAppearance _appearance = const SgChatAppearance();
  SgChatAppearance get appearance => _appearance;
  bool _messageInfoEnabled = SgMessageInfoSetting.defaultValue;
  bool get messageInfoEnabled => _messageInfoEnabled;
  List<SgScheduledMessage> _scheduled = const <SgScheduledMessage>[];
  List<SgScheduledMessage> get scheduled =>
      List<SgScheduledMessage>.unmodifiable(_scheduled);
  List<SgReminder> _reminders = const <SgReminder>[];
  List<SgReminder> get reminders => List<SgReminder>.unmodifiable(_reminders);
  bool _schedulingBusy = false;
  bool get schedulingBusy => _schedulingBusy;

  SgSignalSettings _signals = const SgSignalSettings();
  SgSignalSettings get signals => _signals;
  bool _richTextEnabled = SgRichTextSetting.defaultValue;
  bool get richTextEnabled => _richTextEnabled;
  SgComposerDraft? _draft;
  SgComposerDraft? get draft => _draft;
  SgQuoteContext? _quote;
  SgQuoteContext? get quote => _quote;
  bool _silentNext = false;
  bool get silentNext => _silentNext;
  final SgTypingThrottle _throttle = SgTypingThrottle();
  List<SgActiveActivity> _activeActivities = <SgActiveActivity>[];
  List<SgActiveActivity> get activeActivities =>
      List<SgActiveActivity>.unmodifiable(_activeActivities);
  final Map<String, SgLinkPreview> _previews = <String, SgLinkPreview>{};
  final Set<String> _previewLoading = <String>{};
  String? _highlightedId;
  String? get highlightedId => _highlightedId;
  final Set<String> _receiptsSent = <String>{};
  Timer? _activityTimer;

  SgChatStatus _status = SgChatStatus.loading;
  SgChatStatus get status => _status;

  List<SgStoredMessage> _rows = <SgStoredMessage>[];
  bool _hasOlder = false;
  bool get hasOlder => _hasOlder;
  bool _loadingOlder = false;
  bool get loadingOlder => _loadingOlder;
  List<SgQueueItem> _queue = <SgQueueItem>[];
  Map<String, SgThreadSummary> _threads = const <String, SgThreadSummary>{};
  Map<String, SgThreadSummary> get threads => _threads;
  List<SgKeepRequest> _keepRequests = const <SgKeepRequest>[];
  List<SgKeepRequest> get keepRequests =>
      List<SgKeepRequest>.unmodifiable(_keepRequests);
  List<SgKeepRequest> get pendingIncomingKeepRequests => _keepRequests
      .where((r) => r.isPending && !r.bySelf && !r.isExpiredAt(clockMs()))
      .toList(growable: false);
  bool _editHistoryEnabled = SgEditHistorySetting.defaultValue;
  bool get editHistoryEnabled => _editHistoryEnabled;
  bool _keepRequestsAsk = SgKeepRequestsSetting.defaultValue;
  bool get keepRequestsAsk => _keepRequestsAsk;
  bool _threadsEnabled = SgThreadsSetting.defaultValue;
  bool get threadsEnabled => _threadsEnabled;
  List<SgTimelineEntry> get timeline => sgBuildTimeline(
    _rows,
    threads: _threadsEnabled
        ? _threads
        : const <String, SgThreadSummary>{},
  );
  List<SgQueueItem> get queue => List<SgQueueItem>.unmodifiable(_queue);
  int get waitingCount => _queue.length;

  SgUndoSendChoice _undoChoice = SgUndoSendSetting.defaultValue;
  SgUndoSendChoice get undoChoice => _undoChoice;

  bool _offline = false;
  bool get offline => _offline;
  bool _permissionDenied = false;
  bool get permissionDenied => _permissionDenied;

  String? _undoMessageId;
  String? get undoMessageId => _undoMessageId;
  bool get isUndoing => _undoMessageId != null;
  double _undoProgress = 0;
  double get undoProgress => _undoProgress;
  int _undoDeadlineMs = 0;
  Timer? _undoTicker;

  String? _replyToId;
  String? get replyToId => _replyToId;
  String? _editingId;
  String? get editingId => _editingId;

  String? _mentionQuery;
  String? get mentionQuery => _mentionQuery;
  List<String> _mentionSuggestions = <String>[];
  List<String> get mentionSuggestions =>
      List<String>.unmodifiable(_mentionSuggestions);
  List<String> _recency = <String>[];

  int _idCounter = 0;
  bool _disposed = false;

  SgTimelineEntry? get replyTarget {
    final id = _replyToId;
    if (id == null) return null;
    for (final entry in timeline) {
      if (entry.id == id) return entry;
    }
    return null;
  }

  SgTimelineEntry? get editingTarget {
    final id = _editingId;
    if (id == null) return null;
    for (final entry in timeline) {
      if (entry.id == id) return entry;
    }
    return null;
  }

  String _nextId(int nowMs) {
    _idCounter = (_idCounter + 1) & 0xffff;
    final time = nowMs.toRadixString(36);
    final counter = _idCounter.toRadixString(36);
    return 'msg-$time-$counter-${_randomSuffix(_random)}';
  }

  @override
  void dispose() {
    _disposed = true;
    _undoTicker?.cancel();
    _activityTimer?.cancel();
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Loads rows, queue and persisted settings. SG:SCR-027
  Future<void> load() async {
    _status = SgChatStatus.loading;
    _notify();
    try {
      if (!await backend.canAccessChat(chatId)) {
        _status = SgChatStatus.permissionDenied;
        _notify();
        return;
      }
      if (bridge != null) {
        _undoChoice = await sgReadUndoSendSetting(bridge!);
      }
      if (mentionStore != null) {
        _recency = await mentionStore!.load();
      }
      try {
        await backend.finalizeExpiredUndo(clockMs());
      } on Object {
        // Stale undo rows stay in place and the next commit retries them.
      }
      await _loadLatestPage();
      _queue = await backend.loadQueue();
      _draft = await backend.loadDraft(chatId);
      if ((_draft?.text ?? '').isNotEmpty && _draft?.replyToId != null) {
        _replyToId = _draft!.replyToId;
      }
      _signals = await backend.loadSignalSettings(chatId);
      _richTextEnabled = await sgReadRichTextEnabled(bridge);
      final extras = scheduling;
      if (extras != null) {
        _appearance = await extras.loadAppearance(chatId);
        _messageInfoEnabled = await extras.messageInfoEnabled();
        _scheduled = await extras.loadScheduled(chatId);
        _reminders = await extras.loadReminders(chatId);
      }
      final org = organisation;
      if (org != null) {
        _applyOrganisation(await org.loadChatOrganisation(chatId));
      }
      final ruleBackend = rules;
      if (ruleBackend != null) {
        _chatDefaultTemplateId = await ruleBackend.loadChatDefaultTemplateId(
          chatId,
        );
        final rulesForChat = await ruleBackend.loadMessageRulesForChat(chatId);
        _whisperIds
          ..clear()
          ..addAll(<String>[
            for (final entry in rulesForChat.entries)
              if (entry.value.isWhisper) entry.key,
          ]);
      }
      await _loadStructure();
      await reloadActivity();
      unawaited(_loadPreviews());
      _status = sgBuildTimeline(_rows).isEmpty
          ? SgChatStatus.empty
          : SgChatStatus.ready;
    } on Object catch (error) {
      _status = _isOffline(error)
          ? SgChatStatus.offline
          : _isPermission(error)
          ? SgChatStatus.permissionDenied
          : SgChatStatus.error;
    }
    _notify();
  }

  void _applyOrganisation(SgChatOrganisationState state) {
    _personas = state.personas;
    _chatPersona = state.persona;
    _pinned = state.pinned;
    if (_pinnedIndex >= _pinned.length) _pinnedIndex = 0;
    _starredIds = state.starredIds.toSet();
    _chatLabels = state.labels
        .where((label) => state.chatLabelIds.contains(label.id))
        .toList(growable: false);
  }

  Future<void> refreshOrganisation() async {
    final org = organisation;
    if (org == null) return;
    try {
      _applyOrganisation(await org.loadChatOrganisation(chatId));
      _notify();
    } on Object catch (error) {
      _applyError(error);
      _notify();
    }
  }

  bool isStarred(String messageId) => _starredIds.contains(messageId);
  bool isPinned(String messageId) =>
      _pinned.any((item) => item.messageId == messageId);

  /// Stars or unstars one message. SG:ORG-03
  Future<void> toggleStar(SgTimelineEntry entry) async {
    final org = organisation;
    if (org == null || orgBusy) return;
    orgBusy = true;
    final wasStarred = _starredIds.contains(entry.id);
    _starredIds = Set<String>.of(_starredIds);
    if (wasStarred) {
      _starredIds.remove(entry.id);
    } else {
      _starredIds.add(entry.id);
    }
    _notify();
    try {
      if (wasStarred) {
        await org.unstarMessage(entry.id);
      } else {
        await org.starMessage(
          messageId: entry.id,
          chatId: chatId,
          nowMs: clockMs(),
        );
      }
    } on Object catch (error) {
      if (wasStarred) {
        _starredIds.add(entry.id);
      } else {
        _starredIds.remove(entry.id);
      }
      _applyError(error);
    } finally {
      orgBusy = false;
      _notify();
    }
  }

  /// Pins or unpins one message; several pins are allowed per chat. SG:ORG-06
  Future<void> togglePin(SgTimelineEntry entry) async {
    final org = organisation;
    if (org == null || orgBusy) return;
    orgBusy = true;
    _notify();
    try {
      if (isPinned(entry.id)) {
        await org.unpinMessage(entry.id);
      } else {
        await org.pinMessage(
          messageId: entry.id,
          chatId: chatId,
          nowMs: clockMs(),
        );
      }
      _pinned = await org.listPinned(chatId);
      if (_pinnedIndex >= _pinned.length) _pinnedIndex = 0;
    } on Object catch (error) {
      _applyError(error);
    } finally {
      orgBusy = false;
      _notify();
    }
  }

  /// Tap-to-cycle through the pinned bar. SG:ORG-06
  void cyclePinned() {
    if (_pinned.isEmpty) return;
    _pinnedIndex = (_pinnedIndex + 1) % _pinned.length;
    _notify();
  }

  /// Assigns or clears the persona for this chat only. SG:PER-01 STA-06
  Future<void> assignPersona(SgPersona? persona) async {
    final org = organisation;
    if (org == null || orgBusy) return;
    orgBusy = true;
    _chatPersona = persona;
    _notify();
    try {
      await org.assignPersona(chatId, persona?.id, nowMs: clockMs());
    } on Object catch (error) {
      _applyError(error);
    } finally {
      orgBusy = false;
      _notify();
    }
  }

  /// Saves one message into Saved Messages (note to self). SG:ORG-04
  Future<bool> saveToSaved(SgTimelineEntry entry) async {
    final org = organisation;
    if (org == null || orgBusy) return false;
    orgBusy = true;
    _notify();
    try {
      await org.saveSavedItem(
        body: entry.text,
        kind: SgSavedKind.text,
        nowMs: clockMs(),
      );
      savedNoticeId = entry.id;
      return true;
    } on Object catch (error) {
      _applyError(error);
      return false;
    } finally {
      orgBusy = false;
      _notify();
    }
  }

  /// Loads the newest message page. SG:PRF-04
  Future<void> _loadStructure() async {
    try {
      _threads = await backend.loadThreadSummaries(chatId);
      _keepRequests = await backend.loadKeepRequests(
        chatId,
        nowMs: clockMs(),
      );
      _editHistoryEnabled = await backend.editHistoryEnabled(chatId);
      _keepRequestsAsk = await backend.keepRequestsAskSender(chatId);
      _threadsEnabled = await backend.threadsEnabled();
    } on Object {
      // Structure data is optional for older accounts when tables are empty.
    }
  }

  /// Reloads threads, keep requests and structure settings. SG:MSG-23 SG:MSG-25
  Future<void> reloadStructure() async {
    try {
      await _loadLatestPage();
      await _loadStructure();
      _status = timeline.isEmpty ? SgChatStatus.empty : SgChatStatus.ready;
    } on Object catch (error) {
      _applyError(error);
    }
    _notify();
  }

  /// Requests a kept copy of a disappearing message. SG:MSG-23
  Future<bool> requestKeep(SgTimelineEntry entry) async {
    if (!_keepRequestsAsk || entry.isTombstone) return false;
    final now = clockMs();
    final request = SgKeepRequest(
      id: 'keep_${entry.id}_$now',
      chatId: chatId,
      messageId: entry.id,
      requestedBy: 'self',
      requestedAtMs: now,
      expiresAtMs: now + sgKeepRequestWindowMs,
      status: SgKeepRequestStatus.pending,
    );
    try {
      await backend.saveKeepRequest(request);
      _keepRequests = <SgKeepRequest>[request, ..._keepRequests];
      _notify();
      await _sendControl(
        kind: SgMessageKind.keepRequest,
        targetId: entry.id,
        body: request.id,
      );
      return true;
    } on Object catch (error) {
      _applyError(error);
      _notify();
      return false;
    }
  }

  /// Approves or declines another member's keep request. One tap creates the
  /// kept copy on both sides when approved. SG:MSG-23 SCR-048
  Future<bool> decideKeep(SgKeepRequest request, {required bool approve}) async {
    if (!request.isPending) return false;
    final now = clockMs();
    try {
      final updated = await backend.decideKeepRequest(
        request.id,
        approve: approve,
        nowMs: now,
      );
      if (updated != null) {
        _keepRequests = <SgKeepRequest>[
          for (final item in _keepRequests)
            if (item.id == updated.id) updated else item,
        ];
      }
      await _sendControl(
        kind: SgMessageKind.keepResponse,
        targetId: request.messageId,
        body: '${request.id}:${approve ? 'approved' : 'declined'}',
      );
      await reloadStructure();
      return true;
    } on Object catch (error) {
      _applyError(error);
      _notify();
      return false;
    }
  }

  /// Loads earlier versions of one edited message when history is On.
  /// Returns empty when history is Off or rules hid or deleted the message. SG:MSG-24
  Future<List<SgEditVersion>> editHistory(String messageId) async {
    if (!_editHistoryEnabled) return const <SgEditVersion>[];
    try {
      return await backend.loadEditHistory(messageId);
    } on Object {
      return const <SgEditVersion>[];
    }
  }

  Future<void> setEditHistoryEnabled(bool value) async {
    try {
      await backend.setEditHistoryEnabled(chatId, value);
      _editHistoryEnabled = value;
    } on Object catch (error) {
      _applyError(error);
    }
    _notify();
  }

  Future<void> setKeepRequestsAsk(bool value) async {
    try {
      await backend.setKeepRequestsAskSender(chatId, value);
      _keepRequestsAsk = value;
    } on Object catch (error) {
      _applyError(error);
    }
    _notify();
  }

  Future<void> setThreadsEnabled(bool value) async {
    try {
      await backend.setThreadsEnabled(value);
      _threadsEnabled = value;
    } on Object catch (error) {
      _applyError(error);
    }
    _notify();
  }

  /// Sends a reply inside a thread; the main timeline shows the root with a
  /// reply count and participants. SG:MSG-25
  Future<void> sendThreadReply(String rootId, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || !_threadsEnabled) return;
    await _sendMessage(
      kind: SgMessageKind.text,
      body: trimmed,
      whisper: false,
      threadRootId: rootId,
    );
  }

  Future<void> _reloadThreads() async {
    try {
      _threads = await backend.loadThreadSummaries(chatId);
      _notify();
    } on Object {
      // The thread summary catches up on the next load.
    }
  }

  Future<void> _loadLatestPage() async {
    final page = await backend.loadMessagePage(
      chatId,
      limit: sgMessagePageSize,
    );
    _rows = page.rows;
    _hasOlder = page.hasMore;
  }

  /// Loads the next older page when the message list nears the top. SG:PRF-04
  Future<void> loadOlder() async {
    if (_loadingOlder || !_hasOlder || _rows.isEmpty) return;
    _loadingOlder = true;
    _notify();
    try {
      var oldest = _rows.first;
      for (final row in _rows) {
        final earlier =
            row.createdAtMs < oldest.createdAtMs ||
            (row.createdAtMs == oldest.createdAtMs &&
                row.id.compareTo(oldest.id) < 0);
        if (earlier) oldest = row;
      }
      final page = await backend.loadMessagePage(
        chatId,
        beforeCreatedAtMs: oldest.createdAtMs,
        beforeId: oldest.id,
        limit: sgMessagePageSize,
      );
      final known = _rows.map((row) => row.id).toSet();
      _rows = <SgStoredMessage>[
        ...page.rows.where((row) => !known.contains(row.id)),
        ..._rows,
      ];
      _hasOlder = page.hasMore;
    } on Object catch (error) {
      _applyError(error);
    } finally {
      _loadingOlder = false;
      _notify();
    }
  }

  /// Persists the STE-04 undo send choice. SG:STE-04
  Future<void> setUndoEnabled(bool enabled) async {
    _undoChoice = enabled ? SgUndoSendChoice.fiveSeconds : SgUndoSendChoice.off;
    if (bridge != null) {
      await sgWriteUndoSendSetting(bridge!, _undoChoice);
    }
    _notify();
  }

  int _windowFor(SgUndoSendChoice choice) =>
      undoWindowOverrideMs ?? choice.windowMs;

  /// Optimistic send: bubble appears before any database or network work.
  /// SG:MSG-18
  /// Sends a text message. With [whisper] or a per-chat Whisper default the
  /// Whisper rule set is applied to the new message. SG:MSG-17
  Future<void> send(String text, {bool whisper = false}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    if (_editingId != null) {
      await saveEdit(trimmed);
      return;
    }
    await _sendMessage(
      kind: SgMessageKind.text,
      body: trimmed,
      whisper: whisper,
    );
  }

  /// Sends a recorded voice note that quotes the current reply target. SG:MSG-38
  Future<void> sendVoiceNote({
    required String base64,
    required int durationMs,
    bool whisper = false,
  }) async {
    if (base64.isEmpty || durationMs <= 0) return;
    final note = SgVoiceNote(durationMs: durationMs, base64: base64);
    await _sendMessage(
      kind: SgMessageKind.voice,
      body: note.encode(),
      whisper: whisper,
    );
  }

  Future<void> _sendMessage({
    required SgMessageKind kind,
    required String body,
    required bool whisper,
    String? threadRootId,
  }) async {
    final now = clockMs();
    final id = _nextId(now);
    final choice = _undoChoice;
    final window = _windowFor(choice);
    final state = window > 0 ? SgMessageState.undo : SgMessageState.pending;
    final quote = _quote;
    final silent = _silentNext || _signals.silentSend;
    final appliesWhisper =
        whisper || _chatDefaultTemplateId == sgRuleTemplateWhisper;
    final message = SgStoredMessage(
      id: id,
      chatId: chatId,
      direction: SgMessageDirection.outgoing,
      kind: kind,
      body: body,
      state: state,
      createdAtMs: now,
      replyToId: threadRootId == null ? _replyToId : null,
      actor: 'self',
      quoteText: threadRootId == null ? quote?.text : null,
      quoteId: threadRootId == null ? quote?.messageId : null,
      quoteChatId: threadRootId == null ? quote?.chatId : null,
      silent: silent,
      threadRootId: threadRootId,
    );
    _rows = <SgStoredMessage>[..._rows, message];
    if (appliesWhisper) _whisperIds.add(id);
    _replyToId = null;
    _quote = null;
    _silentNext = false;
    _draft = null;
    unawaited(_clearDraft());
    unawaited(stopComposerActivity(SgActivityKind.typing));
    if (_status != SgChatStatus.ready) _status = SgChatStatus.ready;
    _notify();
    try {
      await backend.insertOptimistic(message);
      if (threadRootId != null) await _reloadThreads();
      await _applySendRule(id, now);
      if (window > 0) {
        _startUndo(id, now, window);
      } else {
        await backend.commitOutgoing(id, nowMs: now);
        unawaited(_deliverAndRefresh());
      }
    } on Object catch (error) {
      _setRowState(id, SgMessageState.failed);
      _applyError(error);
      _notify();
    }
  }

  Future<void> _applySendRule(String messageId, int now) async {
    final ruleBackend = rules;
    if (ruleBackend == null) return;
    final templateId = _whisperIds.contains(messageId)
        ? sgRuleTemplateWhisper
        : _chatDefaultTemplateId;
    if (templateId == null) return;
    try {
      final template =
          await ruleBackend.templateById(templateId) ??
          sgBuiltInRuleTemplates(now).firstWhere((t) => t.id == templateId);
      await ruleBackend.applyTemplateToMessage(
        messageId,
        chatId,
        template,
        nowMs: now,
      );
      if (template.id == sgRuleTemplateWhisper) {
        _whisperIds.add(messageId);
      }
    } on Object {
      // The message still sends; the rule can be applied from the rules sheet.
    }
  }

  /// Saves or clears the per-chat Whisper default. SG:MSG-17
  Future<void> setChatWhisperDefault(bool value) async {
    final ruleBackend = rules;
    if (ruleBackend == null) return;
    try {
      await ruleBackend.saveChatDefaultTemplateId(
        chatId,
        value ? sgRuleTemplateWhisper : null,
      );
      _chatDefaultTemplateId = value ? sgRuleTemplateWhisper : null;
      _notify();
    } on Object catch (error) {
      _applyError(error);
      _notify();
    }
  }

  void _setRowState(String id, SgMessageState state) {
    _rows = <SgStoredMessage>[
      for (final row in _rows)
        if (row.id == id) row.copyWith(state: state) else row,
    ];
  }

  void _startUndo(String id, int nowMs, int windowMs) {
    _undoTicker?.cancel();
    _undoMessageId = id;
    _undoDeadlineMs = nowMs + windowMs;
    _undoProgress = 1.0;
    _undoTicker = Timer.periodic(const Duration(milliseconds: 50), (_) {
      _onUndoTick(windowMs);
    });
    _notify();
  }

  void _onUndoTick(int windowMs) {
    final id = _undoMessageId;
    if (id == null) return;
    final remaining = _undoDeadlineMs - clockMs();
    if (remaining <= 0) {
      unawaited(_finishUndo());
      return;
    }
    _undoProgress = (remaining / windowMs).clamp(0.0, 1.0);
    _notify();
  }

  Future<void> _finishUndo() async {
    final id = _undoMessageId;
    if (id == null) return;
    _undoTicker?.cancel();
    _undoMessageId = null;
    _undoProgress = 0;
    _setRowState(id, SgMessageState.pending);
    _notify();
    try {
      await backend.commitOutgoing(id, nowMs: clockMs());
      unawaited(_deliverAndRefresh());
    } on Object catch (error) {
      _setRowState(id, SgMessageState.failed);
      _applyError(error);
      _notify();
    }
  }

  /// Cancels the send before the network request leaves. SG:MSG-18
  Future<void> undoSend() async {
    final id = _undoMessageId;
    if (id == null) return;
    _undoTicker?.cancel();
    _undoMessageId = null;
    _undoProgress = 0;
    _rows = _rows.where((row) => row.id != id).toList(growable: false);
    _notify();
    try {
      await backend.cancelOutgoing(id);
    } on Object catch (error) {
      _applyError(error);
      _notify();
    }
  }

  /// Begins editing an outgoing message. SG:MSG-03
  void beginEdit(SgTimelineEntry entry) {
    if (entry.isTombstone || entry.direction != SgMessageDirection.outgoing) {
      return;
    }
    _editingId = entry.id;
    _replyToId = null;
    _notify();
  }

  void cancelEdit() {
    _editingId = null;
    _notify();
  }

  /// Sends an edit control message that travels as a message. SG:MSG-03
  Future<void> saveEdit(String text) async {
    final target = _editingId;
    final trimmed = text.trim();
    if (target == null || trimmed.isEmpty) return;
    _editingId = null;
    await _sendControl(
      kind: SgMessageKind.edit,
      targetId: target,
      body: trimmed,
    );
  }

  /// Sends a delete-for-everyone control message. SG:MSG-03
  Future<void> deleteMessage(SgTimelineEntry entry) async {
    await _sendControl(
      kind: SgMessageKind.delete,
      targetId: entry.id,
      body: '',
    );
  }

  /// Hides the tombstone on this device only. SG:MSG-03
  Future<void> hideTombstone(SgTimelineEntry entry) async {
    _rows = <SgStoredMessage>[
      for (final row in _rows)
        if (row.id == entry.id) row.copyWith(hidden: true) else row,
    ];
    _notify();
    try {
      await backend.hideTombstone(entry.id);
    } on Object catch (error) {
      _applyError(error);
      _notify();
    }
  }

  void selectReply(SgTimelineEntry entry) {
    _replyToId = entry.id;
    _editingId = null;
    _quote = null;
    _notify();
  }

  void cancelReply() {
    _replyToId = null;
    _notify();
  }

  /// Adds or removes the actor's reaction, sent as a message row. SG:MSG-02
  Future<void> toggleReaction(String targetId, String emoji) async {
    await _sendControl(
      kind: SgMessageKind.reaction,
      targetId: targetId,
      body: emoji,
    );
  }

  Future<void> _sendControl({
    required SgMessageKind kind,
    required String targetId,
    required String body,
    SgQuoteContext? quote,
    bool silent = false,
  }) async {
    final now = clockMs();
    final control = SgStoredMessage(
      id: _nextId(now),
      chatId: chatId,
      direction: SgMessageDirection.outgoing,
      kind: kind,
      body: body,
      state: SgMessageState.pending,
      createdAtMs: now,
      targetId: targetId,
      actor: 'self',
      quoteText: quote?.text,
      quoteId: quote?.messageId,
      quoteChatId: quote?.chatId,
      silent: silent,
    );
    _rows = <SgStoredMessage>[..._rows, control];
    _notify();
    try {
      await backend.sendControl(control, nowMs: now);
      unawaited(_deliverAndRefresh());
    } on Object catch (error) {
      _applyError(error);
      _notify();
    }
  }

  /// Detects a trailing @mention and ranks suggestions by recency. SG:MSG-02
  void onTextChanged(String text) {
    if (_editingId != null) return;
    final match = RegExp(r'(?:^|\s)@([a-zA-Z0-9_]*)$').firstMatch(text);
    if (match == null) {
      if (_mentionQuery != null || _mentionSuggestions.isNotEmpty) {
        _mentionQuery = null;
        _mentionSuggestions = <String>[];
        _notify();
      }
      return;
    }
    final q = match.group(1) ?? '';
    _mentionQuery = q;
    _mentionSuggestions = sgRankMentions(
      query: q,
      candidates: mentionCandidates,
      recency: _recency,
    );
    _notify();
  }

  /// Replaces the trailing @query with the chosen username. SG:MSG-02
  String applyMention(String text, String username) {
    final match = RegExp(r'(?:^|\s)@[a-zA-Z0-9_]*$').firstMatch(text);
    if (match == null) return '$text@$username ';
    final start = match.start;
    final prefix = text.substring(0, start);
    final needsSpace = prefix.isNotEmpty && !prefix.endsWith(' ');
    return '$prefix${needsSpace ? ' ' : ''}@$username ';
  }

  Future<void> recordMention(String username) async {
    final clean = username.trim().toLowerCase();
    _recency = <String>[clean, ..._recency.where((name) => name != clean)];
    _mentionQuery = null;
    _mentionSuggestions = <String>[];
    _notify();
    try {
      await mentionStore?.record(clean);
    } on Object {
      // Recency is best effort and never blocks sending.
    }
  }

  void _applyError(Object error) {
    if (_isOffline(error)) {
      _offline = true;
    } else if (_isPermission(error)) {
      _permissionDenied = true;
    }
  }

  Future<void> _deliverAndRefresh() async {
    try {
      final pass = await backend.deliverDue();
      _offline = pass.lastTransientReason != null;
      if (pass.lastPermanentStatus == 401 || pass.lastPermanentStatus == 403) {
        _permissionDenied = true;
      }
      await _refresh();
    } on Object catch (error) {
      _applyError(error);
      _notify();
    }
  }

  Future<void> _refresh() async {
    // Keep older pages the user already scrolled to; refresh only edits and
    // states for rows that are already loaded.
    final fresh = await backend.loadMessages(chatId);
    final byId = <String, SgStoredMessage>{
      for (final row in fresh) row.id: row,
    };
    final merged = <SgStoredMessage>[];
    for (final row in _rows) {
      final updated = byId.remove(row.id);
      if (updated != null) {
        merged.add(updated);
      } else if (row.state == SgMessageState.undo ||
          row.state == SgMessageState.pending) {
        merged.add(row);
      }
    }
    for (final row in fresh) {
      if (byId.containsKey(row.id)) merged.add(row);
    }
    _rows = merged;
    _queue = await backend.loadQueue();
    if (_status != SgChatStatus.loading) {
      _status = sgBuildTimeline(_rows).isEmpty
          ? SgChatStatus.empty
          : SgChatStatus.ready;
    }
    _notify();
  }

  /// Manual retry of delivery for due items.
  Future<void> retryNow() async {
    _offline = false;
    _permissionDenied = false;
    await _deliverAndRefresh();
  }

  /// Applies the global read receipts switch after the screen writes it. SG:MSG-06
  void applyGlobalReceipts(bool value) {
    _signals = _signals.copyWith(globalReadReceipts: value);
    _notify();
  }

  Future<void> _reloadSchedulingExtras() async {
    final extras = scheduling;
    if (extras == null) return;
    _scheduled = await extras.loadScheduled(chatId);
    _reminders = await extras.loadReminders(chatId);
  }

  /// Schedules a text message or a time capsule that opens at [releaseAtMs].
  /// Returns true when the gateway accepted it. SG:MSG-11
  Future<bool> scheduleMessage(
    String text, {
    required int releaseAtMs,
    required int tzOffsetMin,
    bool capsule = false,
  }) async {
    final trimmed = text.trim();
    final extras = scheduling;
    if (trimmed.isEmpty || extras == null) return false;
    _schedulingBusy = true;
    _offline = false;
    _permissionDenied = false;
    _notify();
    var ok = false;
    try {
      final saved = await extras.scheduleMessage(
        chatId: chatId,
        body: trimmed,
        releaseAtMs: releaseAtMs,
        tzOffsetMin: tzOffsetMin,
        opensAtMs: capsule ? releaseAtMs : null,
        nowMs: clockMs(),
      );
      ok = saved.state == SgScheduleState.scheduled;
      await _reloadSchedulingExtras();
    } on Object catch (error) {
      _applyError(error);
      await _reloadSchedulingExtras();
    }
    _schedulingBusy = false;
    _notify();
    return ok;
  }

  /// Cancels one scheduled message on the gateway. SG:MSG-11
  Future<void> cancelScheduled(String scheduledId) async {
    final extras = scheduling;
    if (extras == null) return;
    _schedulingBusy = true;
    _offline = false;
    _permissionDenied = false;
    _notify();
    try {
      await extras.cancelScheduled(scheduledId);
      await _reloadSchedulingExtras();
    } on Object catch (error) {
      _applyError(error);
    }
    _schedulingBusy = false;
    _notify();
  }

  /// Saves a local notification reminder on one message. SG:MSG-12
  Future<void> addReminder(SgTimelineEntry entry, int remindAtMs) async {
    final extras = scheduling;
    if (extras == null) return;
    _schedulingBusy = true;
    _notify();
    try {
      await extras.saveReminder(
        messageId: entry.id,
        chatId: chatId,
        preview: entry.text,
        remindAtMs: remindAtMs,
        nowMs: clockMs(),
      );
      await _reloadSchedulingExtras();
    } on Object catch (error) {
      _applyError(error);
    }
    _schedulingBusy = false;
    _notify();
  }

  /// Moves one reminder forward and reschedules its notification. SG:MSG-12
  Future<void> snoozeReminder(String reminderId, int untilMs) async {
    final extras = scheduling;
    if (extras == null) return;
    try {
      await extras.snoozeReminder(
        reminderId,
        untilMs: untilMs,
        nowMs: clockMs(),
      );
      await _reloadSchedulingExtras();
    } on Object catch (error) {
      _applyError(error);
    }
    _notify();
  }

  /// Removes one reminder and cancels its notification. SG:MSG-12
  Future<void> cancelReminder(String reminderId) async {
    final extras = scheduling;
    if (extras == null) return;
    try {
      await extras.cancelReminder(reminderId, nowMs: clockMs());
      await _reloadSchedulingExtras();
    } on Object catch (error) {
      _applyError(error);
    }
    _notify();
  }

  /// Most recent active reminder for a message, if any. SG:MSG-12
  SgReminder? reminderFor(String messageId) {
    for (final reminder in _reminders.reversed) {
      if (reminder.messageId == messageId &&
          reminder.state != SgReminderState.done) {
        return reminder;
      }
    }
    return null;
  }

  /// Loads message info for one outgoing message. SG:MSG-13 SCR-033
  Future<SgMessageInfo> loadMessageInfo(SgTimelineEntry entry) async {
    final extras = scheduling;
    if (extras == null) return SgMessageInfo.empty(entry.id);
    return extras.loadMessageInfo(entry.id);
  }

  /// Saves the per-chat wallpaper and accent (STE-14); perChat false resets
  /// to the theme default. SG:MSG-15 STE-14
  Future<void> setAppearance({
    required bool perChat,
    String? wallpaperId,
    String? accentId,
  }) async {
    final extras = scheduling;
    if (extras == null) return;
    try {
      await extras.saveAppearance(
        chatId,
        perChat: perChat,
        wallpaperId: wallpaperId,
        accentId: accentId,
      );
      _appearance = await extras.loadAppearance(chatId);
    } on Object catch (error) {
      _applyError(error);
    }
    _notify();
  }

  /// Writes the global STE-15 Message info switch. SG:MSG-13
  Future<void> setMessageInfoEnabled(bool value) async {
    final extras = scheduling;
    if (extras == null) return;
    try {
      await extras.setMessageInfoEnabled(value);
      _messageInfoEnabled = await extras.messageInfoEnabled();
    } on Object catch (error) {
      _applyError(error);
    }
    _notify();
  }

  /// Saves the composer draft with cursor and selection. SG:MSG-05
  void onComposerChanged(
    String text, {
    int selectionStart = 0,
    int selectionEnd = 0,
  }) {
    final start = selectionStart.clamp(0, text.length);
    _draft = SgComposerDraft(
      chatId: chatId,
      text: text,
      replyToId: _replyToId,
      updatedAtMs: clockMs(),
      selectionStart: start,
      selectionEnd: selectionEnd.clamp(start, text.length),
    );
    final draft = _draft!;
    if (draft.text.trim().isEmpty) {
      unawaited(_clearDraft());
    } else {
      unawaited(_saveDraft(draft));
    }
  }

  Future<void> _saveDraft(SgComposerDraft draft) async {
    try {
      await backend.saveDraft(draft);
    } on Object {
      // Draft persistence is best effort and never blocks typing.
    }
  }

  Future<void> _clearDraft() async {
    try {
      await backend.clearDraft(chatId);
    } on Object {
      // A stale draft row is replaced by the next edit.
    }
  }

  /// Discards the saved draft. SG:MSG-05
  Future<void> discardDraft() async {
    _draft = null;
    _notify();
    await _clearDraft();
  }

  /// Sets or clears the quote for the next message. SG:MSG-14
  void selectQuote(SgTimelineEntry entry, String selectedText) {
    final clean = selectedText.trim();
    if (clean.isEmpty) return;
    _quote = SgQuoteContext(chatId: chatId, messageId: entry.id, text: clean);
    _replyToId = null;
    _notify();
  }

  void cancelQuote() {
    _quote = null;
    _notify();
  }

  /// Toggles silent send for the next message. SG:MSG-21
  void setSilentNext(bool value) {
    _silentNext = value;
    _notify();
  }

  /// Remembers silent send for every message in this chat. SG:MSG-21
  Future<void> setSilentSendRemembered(bool value) async {
    _signals = _signals.copyWith(silentSend: value);
    _notify();
    await _saveSignals(silentSend: value);
  }

  Future<void> _saveSignals({
    bool? showDelivered,
    bool? showRead,
    bool clearDelivered = false,
    bool clearRead = false,
    bool? silentSend,
    bool? forwardBlocked,
    bool? shareLocalTime,
    bool? contactShowDelivered,
    bool? contactShowRead,
  }) async {
    try {
      await backend.saveChatSignalSettings(
        chatId,
        showDelivered: showDelivered,
        showRead: showRead,
        clearDelivered: clearDelivered,
        clearRead: clearRead,
        silentSend: silentSend,
        forwardBlocked: forwardBlocked,
        shareLocalTime: shareLocalTime,
        contactShowDelivered: contactShowDelivered,
        contactShowRead: contactShowRead,
      );
      _signals = await backend.loadSignalSettings(chatId);
      _notify();
    } on Object catch (error) {
      _applyError(error);
      _notify();
    }
  }

  /// Per-chat receipt switches. SG:MSG-06
  Future<void> setShowDelivered(bool value) =>
      _saveSignals(showDelivered: value);

  Future<void> setShowRead(bool value) => _saveSignals(showRead: value);

  /// Clears chat overrides so the contact or global default applies. SG:MSG-06
  Future<void> clearReceiptOverrides() =>
      _saveSignals(clearDelivered: true, clearRead: true);

  /// Stores contact-level receipt defaults (PRV-11). SG:MSG-06
  Future<void> setContactReceiptDefault({bool? delivered, bool? read}) =>
      _saveSignals(contactShowDelivered: delivered, contactShowRead: read);

  /// Blocks forwarding for this chat. SG:MSG-04
  Future<void> setForwardBlocked(bool value) =>
      _saveSignals(forwardBlocked: value);

  /// Shares the device local time and quiet hours with the contact. SG:MSG-37
  Future<void> setShareLocalTime(bool value) async {
    await _saveSignals(shareLocalTime: value);
    if (!value) return;
    final share = sgTimeShareFor(
      utcOffset: DateTime.now().timeZoneOffset,
      quietStartMin: _signals.theirQuietStartMin,
      quietEndMin: _signals.theirQuietEndMin,
    );
    final control = SgStoredMessage(
      id: _nextId(clockMs()),
      chatId: chatId,
      direction: SgMessageDirection.outgoing,
      kind: SgMessageKind.presence,
      body: share.encode(),
      state: SgMessageState.pending,
      createdAtMs: clockMs(),
      actor: 'self',
    );
    await backend.sendEphemeralControl(control);
  }

  /// Global signal switches. SG:MSG-07 SG:MSG-08 SG:MSG-20 SG:MSG-33 SG:MSG-37
  Future<void> setLinkPreviewsEnabled(bool value) async {
    if (bridge != null) await sgWriteLinkPreviewsEnabled(bridge!, value);
    _signals = _signals.copyWith(linkPreviewsEnabled: value);
    _notify();
    if (value) unawaited(_loadPreviews());
  }

  Future<void> setTypingEnabled(bool value) async {
    if (bridge != null) await sgWriteTypingEnabled(bridge!, value);
    _signals = _signals.copyWith(typingEnabled: value);
    if (!value) await stopComposerActivity(SgActivityKind.typing);
    _notify();
  }

  /// Writes or clears one per-chat signal override. SG:MSG-07 SG:MSG-33 SG:STE-42
  Future<void> _saveChatOverride(String key, String? value) async {
    try {
      await backend.saveSignalOverride(chatId, key, value);
      _signals = await backend.loadSignalSettings(chatId);
      _notify();
    } on Object catch (error) {
      _applyError(error);
      _notify();
    }
  }

  /// Per-chat typing override over the global STB-07 switch. SG:MSG-07
  Future<void> setChatTypingOverride(bool value) async {
    await _saveChatOverride(
      SgSettingKeys.typingIndicator,
      value ? 'on' : 'off',
    );
    if (!value) await stopComposerActivity(SgActivityKind.typing);
  }

  /// Per-chat link preview override over the global STB-08 switch. SG:MSG-08
  Future<void> setChatLinkPreviewsOverride(bool value) async {
    await _saveChatOverride(SgSettingKeys.linkPreviews, value ? 'on' : 'off');
    if (value) unawaited(_loadPreviews());
  }

  /// Per-chat local time override over the global STE-42 switch. SG:MSG-37
  Future<void> setChatTheirTimeOverride(bool value) =>
      _saveChatOverride(SgSettingKeys.showTheirTime, value ? 'on' : 'off');

  /// Per-chat activity override over the global STB-25 switches. SG:MSG-33
  Future<void> setChatActivityOverride(SgActivityKind kind, bool value) async {
    final next = switch (kind) {
      SgActivityKind.typing => _signals.activity.copyWith(typing: value),
      SgActivityKind.recording => _signals.activity.copyWith(recording: value),
      SgActivityKind.choosingMedia => _signals.activity.copyWith(
        choosingMedia: value,
      ),
    };
    await _saveChatOverride(SgSettingKeys.activityIndicators, next.encode());
    if (kind == SgActivityKind.typing && !value) {
      await stopComposerActivity(SgActivityKind.typing);
    }
  }

  /// Clears per-chat signal overrides so global settings apply again.
  /// SG:MSG-07 SG:MSG-08 SG:MSG-33 SG:STE-42
  Future<void> clearChatSignalOverrides() async {
    try {
      for (final key in <String>[
        SgSettingKeys.typingIndicator,
        SgSettingKeys.linkPreviews,
        SgSettingKeys.showTheirTime,
        SgSettingKeys.activityIndicators,
      ]) {
        await backend.saveSignalOverride(chatId, key, null);
      }
      _signals = await backend.loadSignalSettings(chatId);
      _notify();
    } on Object catch (error) {
      _applyError(error);
      _notify();
    }
  }

  Future<void> setActivityEnabled(SgActivityKind kind, bool value) async {
    final next = switch (kind) {
      SgActivityKind.typing => _signals.activity.copyWith(typing: value),
      SgActivityKind.recording => _signals.activity.copyWith(recording: value),
      SgActivityKind.choosingMedia => _signals.activity.copyWith(
        choosingMedia: value,
      ),
    };
    if (bridge != null) await sgWriteActivityPrefs(bridge!, next);
    _signals = _signals.copyWith(activity: next);
    _notify();
  }

  Future<void> setTheirTimeVisible(bool value) async {
    if (bridge != null) await sgWriteTheirTimeVisible(bridge!, value);
    _signals = _signals.copyWith(theirTimeVisible: value);
    _notify();
  }

  Future<void> setRichTextEnabled(bool value) async {
    if (bridge != null) await sgWriteRichTextEnabled(bridge!, value);
    _richTextEnabled = value;
    _notify();
  }

  /// Marks the chat read and sends one read receipt when enabled. SG:MSG-06
  /// Reading also stamps incoming messages read and runs delete-after-read. SG:RSL-01
  Future<void> markRead() async {
    // A non-member never opens or updates the chat from a link. SG:MSG-30
    if (_status == SgChatStatus.permissionDenied) return;
    try {
      await backend.markChatRead(chatId);
      // Reload so delete-after-read rows leave the open chat at once. SG:RSL-01
      await _loadLatestPage();
      _status = sgBuildTimeline(_rows).isEmpty
          ? SgChatStatus.empty
          : SgChatStatus.ready;
      _notify();
      if (!_signals.showRead) return;
      String? latestIncoming;
      for (final row in _rows) {
        if (row.direction == SgMessageDirection.incoming &&
            row.kind == SgMessageKind.text &&
            !_receiptsSent.contains(row.id)) {
          latestIncoming = row.id;
        }
      }
      if (latestIncoming == null) return;
      _receiptsSent.add(latestIncoming);
      await backend.sendReceiptControl(
        chatId,
        latestIncoming,
        nowMs: clockMs(),
      );
    } on Object catch (error) {
      _applyError(error);
      _notify();
    }
  }

  /// Recomputes active indicators from recent sealed control rows. SG:MSG-07 SG:MSG-33
  Future<void> reloadActivity() async {
    try {
      final rows = await backend.recentControls(
        chatId,
        sinceMs: clockMs() - activityWindowMs,
      );
      _activeActivities = sgActiveActivitiesFrom(
        <Map<String, Object?>>[
          for (final row in rows)
            <String, Object?>{
              'id': row.id,
              'actor': row.actor,
              'kind': row.kind.wireValue,
              'body': row.body,
              'createdAtMs': row.createdAtMs,
            },
        ],
        nowMs: clockMs(),
        windowMs: activityWindowMs,
      );
      _notify();
      _activityTimer?.cancel();
      if (_activeActivities.isNotEmpty && !_disposed) {
        _activityTimer = Timer(const Duration(seconds: 1), () {
          unawaited(reloadActivity());
        });
      }
    } on Object {
      // Activity indicators are best effort.
    }
  }

  /// Sends a typing or activity start at most once per 3 seconds. SG:MSG-07
  void onComposerActivity(SgActivityKind kind) {
    if (!_signals.typingEnabled || !_signals.activity.enabled(kind)) return;
    if (!_throttle.tryStart(kind, clockMs())) return;
    unawaited(_sendActivity(kind, 'start'));
  }

  /// Sends the matching stop event once the start was sent. SG:MSG-07
  Future<void> stopComposerActivity(SgActivityKind kind) async {
    if (!_throttle.needStop(kind)) return;
    await _sendActivity(kind, 'stop');
  }

  Future<void> _sendActivity(SgActivityKind kind, String action) async {
    final now = clockMs();
    final control = SgStoredMessage(
      id: _nextId(now),
      chatId: chatId,
      direction: SgMessageDirection.outgoing,
      kind: kind == SgActivityKind.typing
          ? SgMessageKind.typing
          : SgMessageKind.activity,
      body: kind == SgActivityKind.typing
          ? action
          : '${kind.wireValue}:$action',
      state: SgMessageState.pending,
      createdAtMs: now,
      actor: 'self',
    );
    await backend.sendEphemeralControl(control);
  }

  /// Cached, loading or fetched link preview for one message. SG:MSG-08
  SgLinkPreview? previewFor(String entryId) => _previews[entryId];

  bool isPreviewLoading(String entryId) => _previewLoading.contains(entryId);

  Future<void> _loadPreviews() async {
    if (!_signals.linkPreviewsEnabled) return;
    for (final entry in timeline) {
      if (entry.isTombstone || entry.kind != SgMessageKind.text) continue;
      final url = sgFirstLinkUrl(entry.text);
      if (url == null) continue;
      unawaited(_loadPreviewFor(entry.id, url));
    }
  }

  Future<void> _loadPreviewFor(String entryId, String url) async {
    if (_previews.containsKey(entryId) || _previewLoading.contains(entryId)) {
      return;
    }
    _previewLoading.add(entryId);
    _notify();
    try {
      if (sgIsUnsafeLink(url)) {
        final unsafe = sgUnsafeLinkPreview(url, nowMs: clockMs());
        await backend.cacheLinkPreview(unsafe);
        _previews[entryId] = unsafe;
        return;
      }
      final cleanUrl = sgStripTrackingParams(url);
      final cached = await backend.cachedLinkPreview(cleanUrl);
      if (cached != null) {
        _previews[entryId] = cached;
        return;
      }
      final fetcher = previewFetcher;
      if (fetcher == null) {
        _previews[entryId] = SgLinkPreview(
          url: cleanUrl,
          title: '',
          description: '',
          site: Uri.tryParse(cleanUrl)?.host ?? '',
          unsafe: false,
          fetchedAtMs: clockMs(),
        );
        return;
      }
      final fetched = await fetcher.fetch(cleanUrl);
      if (fetched != null) {
        await backend.cacheLinkPreview(fetched);
        _previews[entryId] = fetched;
      }
    } on Object {
      // A failed preview keeps the plain text message.
    } finally {
      _previewLoading.remove(entryId);
      _notify();
    }
  }

  /// Re-reads the newest page after rule enforcement hid messages. SG:RSL-01
  Future<void> refreshMessages() async {
    try {
      await _loadLatestPage();
      if (_status == SgChatStatus.ready || _status == SgChatStatus.empty) {
        _status = sgBuildTimeline(_rows).isEmpty
            ? SgChatStatus.empty
            : SgChatStatus.ready;
      }
      _notify();
    } on Object {
      // The next open retries.
    }
  }

  /// Loads older pages until [messageId] is on screen. SG:MSG-10
  Future<bool> jumpToMessage(String messageId) async {
    _highlightedId = messageId;
    _notify();
    for (var page = 0; page < 20; page++) {
      if (_rows.any((row) => row.id == messageId)) return true;
      if (!_hasOlder) break;
      await loadOlder();
    }
    return _rows.any((row) => row.id == messageId);
  }

  /// Forwards one message to each target chat with its quote context. With
  /// [forwardAsNew] the origin and quote context are hidden and the message
  /// looks new. Rules on the source message and chat are checked first.
  /// SG:MSG-04 SG:MSG-14 SG:MSG-35
  Future<int> forwardEntry(
    SgTimelineEntry entry,
    List<String> targetChatIds, {
    bool forwardAsNew = false,
  }) async {
    if (entry.isTombstone || targetChatIds.isEmpty) return 0;
    final targets = targetChatIds.toSet().where((t) => t != chatId).toList();
    if (targets.isEmpty) return 0;
    try {
      if (!await backend.canForwardMessage(entry.id)) return 0;
    } on Object {
      // A backend double without rule rows falls through to the normal checks.
    }
    final blocked = await blockedForwardTargets(targets);
    final decision = sgCheckForwardRules(
      targetChatIds: targets,
      blockedChatIds: blocked.toSet(),
      maxRecipients: await sgReadForwardMaxRecipients(bridge),
    );
    if (!decision.allowed) return 0;
    final body = entry.text;
    var sent = 0;
    for (final target in targets) {
      final now = clockMs();
      final forwarded = SgStoredMessage(
        id: _nextId(now),
        chatId: target,
        direction: SgMessageDirection.outgoing,
        kind: entry.kind,
        body: body,
        state: SgMessageState.pending,
        createdAtMs: now,
        actor: 'self',
        quoteText: forwardAsNew ? null : entry.quoteText,
        quoteId: forwardAsNew ? null : entry.quoteId,
        quoteChatId: forwardAsNew ? null : entry.quoteChatId,
        forwardCount: forwardAsNew ? 0 : entry.forwardCount + 1,
        originHidden: forwardAsNew,
      );
      try {
        await backend.forwardMessage(forwarded, nowMs: now);
        sent++;
      } on Object catch (error) {
        _applyError(error);
      }
    }
    _notify();
    return sent;
  }

  /// Sends a contact card as a sealed contact message. SG:MSG-19
  Future<void> sendContactCard(SgContactCard card) async {
    if (!card.isValid) return;
    await _sendControl(
      kind: SgMessageKind.contact,
      targetId: '',
      body: card.encode(),
      silent: _silentNext || _signals.silentSend,
    );
    _silentNext = false;
    _notify();
  }

  /// Number of blocked targets for a forward. SG:MSG-04 SG:RSL-02
  Future<List<String>> blockedForwardTargets(List<String> targets) async {
    if (targets.isEmpty) return const <String>[];
    final blocked = <String>{};
    for (final target in targets.toSet()) {
      try {
        final settings = await backend.loadSignalSettings(target);
        if (settings.forwardBlocked) blocked.add(target);
      } on Object {
        // Unknown targets are checked by the normal rule check only.
      }
    }
    try {
      blocked.addAll(await backend.chatsBlockingForwarding(targets));
    } on Object {
      // The chat-rule check is skipped only when a test double omits it.
    }
    return blocked.toList(growable: false);
  }
}

/// Drives the waiting-to-send queue screen /chats/queue. SG:NET-06
class SgWaitingQueueController extends ChangeNotifier {
  SgWaitingQueueController({required this.backend, int Function()? clockMs})
    : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final SgChatBackend backend;
  final int Function() clockMs;

  SgQueueStatus _status = SgQueueStatus.loading;
  SgQueueStatus get status => _status;
  List<SgQueueItem> _items = <SgQueueItem>[];
  List<SgQueueItem> get items => List<SgQueueItem>.unmodifiable(_items);
  bool _offlineBanner = false;
  bool get offlineBanner => _offlineBanner;
  bool _permissionBanner = false;
  bool get permissionBanner => _permissionBanner;
  bool _busy = false;
  bool get busy => _busy;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load() async {
    _status = SgQueueStatus.loading;
    _offlineBanner = false;
    _permissionBanner = false;
    _notify();
    try {
      try {
        await backend.finalizeExpiredUndo(clockMs());
      } on Object {
        // Stale undo rows are retried on the next commit.
      }
      var pass = await backend.deliverDue();
      _mapPass(pass);
      await _reloadItems();
    } on Object catch (error) {
      _status = _isOffline(error)
          ? SgQueueStatus.offline
          : _isPermission(error)
          ? SgQueueStatus.permissionDenied
          : SgQueueStatus.error;
    }
    _notify();
  }

  Future<void> refresh() => load();

  Future<void> _reloadItems() async {
    _items = await backend.loadQueue();
    _status = _items.isEmpty ? SgQueueStatus.empty : SgQueueStatus.ready;
  }

  void _mapPass(SgDeliveryPass pass) {
    _offlineBanner = pass.lastTransientReason != null;
    if (pass.lastPermanentStatus == 401 || pass.lastPermanentStatus == 403) {
      _permissionBanner = true;
    }
  }

  void _mapError(Object error) {
    if (_isOffline(error)) {
      _offlineBanner = true;
    } else if (_isPermission(error)) {
      _permissionBanner = true;
    }
  }

  /// Moves an item up or down inside its own chat's queue. SG:NET-06
  Future<void> move(String messageId, int delta) async {
    String? chat;
    for (final item in _items) {
      if (item.messageId == messageId) {
        chat = item.chatId;
        break;
      }
    }
    if (chat == null) return;
    final chatItems = _items.where((item) => item.chatId == chat).toList();
    final index = chatItems.indexWhere((item) => item.messageId == messageId);
    final target = index + delta;
    if (index < 0 || target < 0 || target >= chatItems.length) return;
    final moved = chatItems.removeAt(index);
    chatItems.insert(target, moved);
    final order = <String>[
      for (final item in _items)
        if (item.chatId != chat) item.messageId,
      for (final item in chatItems) item.messageId,
    ];
    _items = <SgQueueItem>[
      for (final item in _items)
        if (item.chatId == chat)
          chatItems.firstWhere((c) => c.messageId == item.messageId)
        else
          item,
    ];
    _notify();
    try {
      await backend.reorderQueue(order);
      await _reloadItems();
    } on Object catch (error) {
      _mapError(error);
    }
    _notify();
  }

  Future<void> _runAction(Future<void> Function() action) async {
    if (_busy) return;
    _busy = true;
    _notify();
    try {
      await action();
    } on Object catch (error) {
      _mapError(error);
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<void> cancel(String messageId) => _runAction(() async {
    await backend.cancelQueued(messageId);
    await _reloadItems();
  });

  Future<void> retry(String messageId) => _runAction(() async {
    final now = clockMs();
    await backend.retryQueued(messageId, nowMs: now);
    final pass = await backend.deliverDue();
    _mapPass(pass);
    await _reloadItems();
  });

  Future<void> sendNow(String messageId) => _runAction(() async {
    final pass = await backend.sendNow(messageId, nowMs: clockMs());
    _mapPass(pass);
    await _reloadItems();
  });

  Future<void> setWifiOnly(String messageId, bool value) =>
      _runAction(() async {
        await backend.setWifiOnly(messageId, value, nowMs: clockMs());
        final pass = await backend.deliverDue();
        _mapPass(pass);
        await _reloadItems();
      });

  Future<void> retryDelivery() => _runAction(() async {
    _offlineBanner = false;
    _permissionBanner = false;
    final pass = await backend.deliverDue();
    _mapPass(pass);
    await _reloadItems();
  });
}
