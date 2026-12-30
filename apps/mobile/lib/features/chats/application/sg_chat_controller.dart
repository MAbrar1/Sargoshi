// @summary Chat and waiting-queue controllers for P07A-S01: optimistic send, undo countdown, edit, delete, reactions, replies, mentions, sealed delivery and queue actions.
// SG:JNY-02 — send and receive journey: offline send, out-of-order and duplicate delivery, edit and delete after delivery.
// SG:MSG-02 — replies, reactions and mention autocomplete ranked by recency.
// SG:MSG-03 — edit and delete travel as messages; tombstone hide updates the local store.
// SG:MSG-18 — optimistic bubble appears at once; undo cancels before the network request leaves.
// SG:MSG-09 — outbox retry state, manual retry, Wi-Fi-only large items and Not sent state.
// SG:NET-06 — queue reorder, cancel, send-now and waiting count.
// SG:SCR-027 — reaction picker state and favourites/recents.
// SG:SCR-034 — waiting-to-send queue view states and actions.
// SG:PRF-04 — messages load in cursor pages; older pages load on scroll near the top.
// SG:MSG-05 — drafts restore text, cursor, selection and reply target and save on each change.
// SG:MSG-06 — receipts show as one glyph with delivery and read times.
// SG:MSG-07 — typing signals send at most once per three seconds.
// SG:MSG-08 — link previews use the sender-phone service and the Link previews setting.
// SG:MSG-33 — activity indicators follow the per-chat switches.
// SG:MSG-37 — chat header shows the peer local time and quiet-hours hint.
import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../data/sg_conversation_settings.dart';
import '../../../data/sg_gateway_http.dart';
import '../../../data/sg_link_preview.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../data/sg_messaging_repository.dart';
import '../../../data/sg_outbox_delivery.dart';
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
    List<int>.generate(4, (_) => chars.codeUnitAt(random.nextInt(chars.length))),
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
    this.linkPreviews,
    this.localUtcOffsetMin,
    this.localQuietStartMin,
    this.localQuietEndMin,
    this.typingMinIntervalMs = 3000,
    this.sendingPersonaId,
    Random? random,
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
  final SgLinkPreviewService? linkPreviews;
  final int? localUtcOffsetMin;
  final int? localQuietStartMin;
  final int? localQuietEndMin;
  final int typingMinIntervalMs;
  final Random _random;

  /// SG:PER-01 — persona id attached to outgoing messages in this chat.
  String? sendingPersonaId;

  // SG:MSG-05 — draft state restored into the composer.
  SgStoredDraft? _draft;
  String get draftText => _draft?.text ?? '';
  String? get draftReplyToId => _draft?.replyToId;
  List<String> get draftAttachments => _draft?.attachments ?? const <String>[];
  int get draftCursorOffset => _draft?.cursorOffset ?? 0;
  int get draftSelectionBase => _draft?.selectionBase ?? 0;
  int get draftSelectionExtent => _draft?.selectionExtent ?? 0;
  Future<void> _draftWrites = Future<void>.value();

  // SG:MSG-06 SG:MSG-07 SG:MSG-08 SG:MSG-33 SG:MSG-37 — resolved switches.
  bool linkPreviewsEnabled = true;
  bool readReceiptsEnabled = true;
  bool typingEnabled = true;
  bool localTimeEnabled = true;
  bool activityTypingEnabled = true;
  bool activityRecordingEnabled = true;
  bool activityChoosingMediaEnabled = true;
  SgConversationInfo conversationInfo = const SgConversationInfo();
  List<SgChatActivity> activities = const <SgChatActivity>[];
  SgLinkPreview? linkPreview;
  int _lastTypingSentMs = -1000000000;

  /// True when the receipt glyph is shown for outgoing messages.
  bool get showReceipts => readReceiptsEnabled && conversationInfo.receiptsEnabled;

  /// Names of people typing now, max two for display. SG:MSG-07
  List<String> typingNamesAt(int nowMs) {
    if (!typingEnabled || !activityTypingEnabled) return const <String>[];
    final names = <String>[];
    for (final activity in activities) {
      if (activity.kind != 'typing' || activity.expiresAtMs <= nowMs) continue;
      if (!names.contains(activity.actor)) names.add(activity.actor);
    }
    return names.take(2).toList(growable: false);
  }

  List<String> get typingNames => typingNamesAt(clockMs());

  /// Latest non-typing activity kind allowed by the switches. SG:MSG-33
  String? activityKindAt(int nowMs) {
    for (final activity in activities) {
      if (activity.expiresAtMs <= nowMs) continue;
      if (activity.kind == 'recording' && activityRecordingEnabled) {
        return 'recording';
      }
      if (activity.kind == 'choosing_media' && activityChoosingMediaEnabled) {
        return 'choosing_media';
      }
    }
    return null;
  }

  String? get activityKind => activityKindAt(clockMs());

  /// Peer local time label, or null when off or not shared. SG:MSG-37
  String? peerLocalTimeLabel(int nowMs, {bool use24h = false}) {
    final offset = conversationInfo.peerUtcOffsetMin;
    if (!localTimeEnabled || offset == null) return null;
    return sgPeerLocalTimeLabel(
      nowMs: nowMs,
      utcOffsetMin: offset,
      use24h: use24h,
    );
  }

  /// Quiet-hours hint flag from the peer share. SG:MSG-37
  bool peerQuietNow(int nowMs) {
    final offset = conversationInfo.peerUtcOffsetMin;
    if (!localTimeEnabled || offset == null) return false;
    return sgPeerInQuietHours(
      nowMs: nowMs,
      utcOffsetMin: offset,
      quietStartMin: conversationInfo.peerQuietStartMin,
      quietEndMin: conversationInfo.peerQuietEndMin,
    );
  }

  SgChatStatus _status = SgChatStatus.loading;
  SgChatStatus get status => _status;

  List<SgStoredMessage> _rows = <SgStoredMessage>[];
  bool _hasOlder = false;
  bool get hasOlder => _hasOlder;
  bool _loadingOlder = false;
  bool get loadingOlder => _loadingOlder;
  List<SgQueueItem> _queue = <SgQueueItem>[];
  List<SgTimelineEntry> get timeline => sgBuildTimeline(_rows);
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
      if (bridge != null) {
        _undoChoice = await sgReadUndoSendSetting(bridge!);
      }
      if (mentionStore != null) {
        _recency = await mentionStore!.load();
      }
      await _loadConversationSettings();
      try {
        await backend.finalizeExpiredUndo(clockMs());
      } on Object {
        // Stale undo rows stay in place and the next commit retries them.
      }
      await _loadLatestPage();
      _queue = await backend.loadQueue();
      _draft = await backend.loadDraft(chatId);
      if (_draft != null && _draft!.replyToId != null) {
        _replyToId = _draft!.replyToId;
      }
      activities = await backend.loadActivity(chatId, nowMs: clockMs());
      await _refreshLinkPreview();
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

  Future<void> _loadConversationSettings() async {
    conversationInfo = await backend.loadConversationInfo(chatId);
    final globalLink = await sgReadConversationFlag(
      bridge,
      SgConversationKey.linkPreviews,
    );
    final globalReceipts = await sgReadConversationFlag(
      bridge,
      SgConversationKey.readReceipts,
    );
    final globalTyping = await sgReadConversationFlag(
      bridge,
      SgConversationKey.typing,
    );
    final globalTime = await sgReadConversationFlag(
      bridge,
      SgConversationKey.localTime,
    );
    final globalActivityTyping = await sgReadConversationFlag(
      bridge,
      SgConversationKey.activityTyping,
    );
    final globalActivityRecording = await sgReadConversationFlag(
      bridge,
      SgConversationKey.activityRecording,
    );
    final globalActivityMedia = await sgReadConversationFlag(
      bridge,
      SgConversationKey.activityChoosingMedia,
    );
    Future<bool> resolved(SgConversationKey key, bool global) =>
        backend.resolveConversationFlag(
          key,
          globalValue: global,
          chatId: chatId,
          contactUsername: chatId,
        );
    linkPreviewsEnabled = await resolved(
      SgConversationKey.linkPreviews,
      globalLink,
    );
    readReceiptsEnabled = await resolved(
      SgConversationKey.readReceipts,
      globalReceipts,
    );
    typingEnabled = await resolved(SgConversationKey.typing, globalTyping);
    localTimeEnabled = await resolved(SgConversationKey.localTime, globalTime);
    activityTypingEnabled = await resolved(
      SgConversationKey.activityTyping,
      globalActivityTyping,
    );
    activityRecordingEnabled = await resolved(
      SgConversationKey.activityRecording,
      globalActivityRecording,
    );
    activityChoosingMediaEnabled = await resolved(
      SgConversationKey.activityChoosingMedia,
      globalActivityMedia,
    );
  }

  /// Saves one per-chat setting switch through the real override store.
  /// SG:MSG-06 SG:MSG-07 SG:MSG-33 SG:MSG-37 STB-08 STB-25 STE-42
  Future<void> setConversationFlag(
    SgConversationKey key,
    bool value,
  ) async {
    switch (key) {
      case SgConversationKey.linkPreviews:
        linkPreviewsEnabled = value;
      case SgConversationKey.readReceipts:
        readReceiptsEnabled = value;
      case SgConversationKey.typing:
        typingEnabled = value;
      case SgConversationKey.localTime:
        localTimeEnabled = value;
      case SgConversationKey.activityTyping:
        activityTypingEnabled = value;
      case SgConversationKey.activityRecording:
        activityRecordingEnabled = value;
      case SgConversationKey.activityChoosingMedia:
        activityChoosingMediaEnabled = value;
    }
    _notify();
    try {
      await backend.saveConversationOverride(
        scope: 'chat',
        targetId: chatId,
        key: key,
        value: value,
      );
    } on Object catch (error) {
      _applyError(error);
      _notify();
    }
    if (key == SgConversationKey.linkPreviews) {
      if (!value) {
        linkPreview = null;
        _notify();
      } else {
        await _refreshLinkPreview();
      }
    }
  }

  Future<void> _refreshLinkPreview() async {
    final service = linkPreviews;
    if (service == null) return;
    if (!linkPreviewsEnabled) {
      linkPreview = null;
      return;
    }
    final entries = timeline;
    String? candidate;
    for (final entry in entries.reversed) {
      if (!entry.isTombstone && sgFirstLink(entry.text) != null) {
        candidate = entry.text;
        break;
      }
    }
    final source = candidate ?? _draft?.text ?? '';
    if (sgFirstLink(source) == null) {
      linkPreview = null;
      return;
    }
    final preview = await service.previewFor(
      source,
      enabled: linkPreviewsEnabled,
    );
    linkPreview = preview;
    _notify();
  }

  /// Refreshes the link preview for the composer text. SG:MSG-08
  Future<void> refreshPreviewFor(String text) async {
    final service = linkPreviews;
    if (service == null) return;
    if (!linkPreviewsEnabled) {
      linkPreview = null;
      _notify();
      return;
    }
    if (sgFirstLink(text) == null) return;
    final preview = await service.previewFor(
      text,
      enabled: linkPreviewsEnabled,
    );
    linkPreview = preview;
    _notify();
  }

  /// Saves the draft with cursor and selection. SG:MSG-05
  Future<void> onDraftChanged({
    required String text,
    required int cursorOffset,
    required int selectionBase,
    required int selectionExtent,
    List<String> attachments = const <String>[],
  }) {
    final nowMs = clockMs();
    final empty = text.trim().isEmpty && attachments.isEmpty;
    _draft = empty
        ? null
        : SgStoredDraft(
            chatId: chatId,
            text: text,
            replyToId: _replyToId,
            attachments: attachments.isEmpty
                ? (_draft?.attachments ?? const <String>[])
                : attachments,
            cursorOffset: cursorOffset,
            selectionBase: selectionBase,
            selectionExtent: selectionExtent,
            updatedAtMs: nowMs,
          );
    final draft = _draft;
    _draftWrites = _draftWrites.then((_) async {
      try {
        if (draft == null) {
          await backend.clearDraft(chatId);
        } else {
          await backend.saveDraft(draft);
        }
      } on Object catch (error) {
        _applyError(error);
      }
    });
    return _draftWrites;
  }

  /// Waits for pending draft writes. SG:MSG-05
  Future<void> flushDraft() => _draftWrites;

  /// Sends one typing signal at most once per [typingMinIntervalMs].
  /// SG:MSG-07
  Future<void> notifyTyping() async {
    if (!typingEnabled || !activityTypingEnabled) return;
    final nowMs = clockMs();
    if (nowMs - _lastTypingSentMs < typingMinIntervalMs) return;
    _lastTypingSentMs = nowMs;
    try {
      await backend.sendTyping(chatId, nowMs: nowMs);
    } on Object {
      // Typing signals are best effort and never block typing.
    }
  }

  /// Records the last typing send time for tests. SG:MSG-07
  int get lastTypingSentMs => _lastTypingSentMs;

  /// Loads the newest message page. SG:PRF-04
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
        final earlier = row.createdAtMs < oldest.createdAtMs ||
            (row.createdAtMs == oldest.createdAtMs && row.id.compareTo(oldest.id) < 0);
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
    _undoChoice = enabled
        ? SgUndoSendChoice.fiveSeconds
        : SgUndoSendChoice.off;
    if (bridge != null) {
      await sgWriteUndoSendSetting(bridge!, _undoChoice);
    }
    _notify();
  }

  int _windowFor(SgUndoSendChoice choice) =>
      undoWindowOverrideMs ?? choice.windowMs;

  /// Optimistic send: bubble appears before any database or network work.
  /// SG:MSG-18
  Future<void> send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    if (_editingId != null) {
      await saveEdit(trimmed);
      return;
    }
    final now = clockMs();
    final id = _nextId(now);
    final choice = _undoChoice;
    final window = _windowFor(choice);
    final state = window > 0 ? SgMessageState.undo : SgMessageState.pending;
    final message = SgStoredMessage(
      id: id,
      chatId: chatId,
      direction: SgMessageDirection.outgoing,
      kind: SgMessageKind.text,
      body: trimmed,
      state: state,
      createdAtMs: now,
      replyToId: _replyToId,
      actor: 'self',
      personaId: sendingPersonaId,
      timeSharing: _timeShare(),
    );
    _rows = <SgStoredMessage>[..._rows, message];
    _replyToId = null;
    if (_status != SgChatStatus.ready) _status = SgChatStatus.ready;
    _notify();
    try {
      await backend.insertOptimistic(message);
      await _clearDraft();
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

  Map<String, Object?> _timeShare() {
    final offset = localUtcOffsetMin;
    if (offset == null || !localTimeEnabled) return const <String, Object?>{};
    return <String, Object?>{
      'utc_offset_min': offset,
      if (localQuietStartMin != null) 'quiet_start_min': localQuietStartMin,
      if (localQuietEndMin != null) 'quiet_end_min': localQuietEndMin,
    };
  }

  Future<void> _clearDraft() async {
    _draft = null;
    _draftWrites = _draftWrites.then((_) async {
      try {
        await backend.clearDraft(chatId);
      } on Object catch (error) {
        _applyError(error);
      }
    });
    await _draftWrites;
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
    _notify();
  }

  void cancelReply() {
    _replyToId = null;
    _notify();
  }

  /// Reloads recent activity rows and the updated peer time share. SG:MSG-07 SG:MSG-37
  Future<void> refreshSignals() async {
    activities = await backend.loadActivity(chatId, nowMs: clockMs());
    conversationInfo = await backend.loadConversationInfo(chatId);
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
    _recency = <String>[
      clean,
      ..._recency.where((name) => name != clean),
    ];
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
      if (pass.lastPermanentStatus == 401 ||
          pass.lastPermanentStatus == 403) {
        _permissionDenied = true;
      }
      await _refresh();
    } on Object catch (error) {
      _applyError(error);
      _notify();
    }
  }

  Future<void> _refresh() async {
    // Reload only the loaded window plus one page, so a 100,000-message chat
    // never loads the whole history on send or retry.
    final page = await backend.loadMessagePage(
      chatId,
      limit: _rows.length + sgMessagePageSize,
    );
    final fresh = page.rows;
    final byId = <String, SgStoredMessage>{for (final row in fresh) row.id: row};
    final known = _rows.map((row) => row.id).toSet();
    final merged = <SgStoredMessage>[
      for (final row in _rows) byId.remove(row.id) ?? row,
    ];
    for (final row in fresh) {
      if (!known.contains(row.id)) merged.add(row);
    }
    _rows = merged;
    if (page.hasMore) _hasOlder = true;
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
}

/// Drives the waiting-to-send queue screen /chats/queue. SG:NET-06
class SgWaitingQueueController extends ChangeNotifier {
  SgWaitingQueueController({
    required this.backend,
    int Function()? clockMs,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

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
    if (pass.lastPermanentStatus == 401 ||
        pass.lastPermanentStatus == 403) {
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
