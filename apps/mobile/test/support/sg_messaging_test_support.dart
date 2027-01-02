// @summary Test doubles for messaging widget tests: in-memory chat backend, mention recency store and helpers.
// SG:MSG-02 SG:MSG-03 SG:MSG-09 SG:MSG-18 SG:NET-06 SG:SCR-027 SG:SCR-034 SG:PRF-04 SG:MSG-04 SG:MSG-05 SG:MSG-06 SG:MSG-07 SG:MSG-08 SG:MSG-14 SG:MSG-19 SG:MSG-20 SG:MSG-21 SG:MSG-33 SG:MSG-37
// SG:MSG-23 SG:MSG-24 SG:MSG-25 SG:MSG-30 SG:STE-16 SG:STE-17 SG:STE-18 — in-memory keep, edit history, thread and link stubs.
import 'dart:typed_data';

import 'package:sargoshi/data/sg_composer_journal.dart';
import 'package:sargoshi/data/sg_conversation_signals.dart';
import 'package:sargoshi/data/sg_conversation_structure.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/data/sg_messaging_repository.dart';
import 'package:sargoshi/data/sg_outbox_delivery.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

class FakeMentionRecencyStore implements SgMentionRecencyStore {
  FakeMentionRecencyStore([List<String>? initial])
    : items = List<String>.of(initial ?? const <String>[]);

  final List<String> items;

  @override
  Future<List<String>> load() async => List<String>.of(items);

  @override
  Future<void> record(String username) async {
    items.remove(username);
    items.insert(0, username);
  }
}

/// In-memory chat backend used only by widget tests. Real database, transport
/// and crypto behaviour is covered by test/data/messaging_send_test.dart.
class FakeChatBackend implements SgChatBackend {
  FakeChatBackend({
    List<SgStoredMessage>? rows,
    List<SgQueueItem>? queue,
    this.autoDeliver = false,
  }) : rows = List<SgStoredMessage>.of(rows ?? const <SgStoredMessage>[]),
       queue = List<SgQueueItem>.of(queue ?? const <SgQueueItem>[]);

  final List<SgStoredMessage> rows;
  final List<SgQueueItem> queue;
  bool autoDeliver;
  Object? loadMessagesError;
  Object? loadQueueError;
  Object? deliveryError;
  bool deliveryOffline = false;
  bool deliveryPermissionDenied = false;
  int pendingDelayMs = 0;
  final List<String> insertedIds = <String>[];
  final List<String> committedIds = <String>[];
  final List<String> cancelledIds = <String>[];
  final List<SgMessageKind> controlKinds = <SgMessageKind>[];
  final List<List<String>> reorderCalls = <List<String>>[];
  final List<String> cancelledQueueIds = <String>[];
  final List<String> retriedIds = <String>[];
  final List<String> sentNowIds = <String>[];
  final List<String> hiddenIds = <String>[];
  int deliverCalls = 0;
  int _order = 100;

  SgStoredMessage? _find(String id) {
    for (final row in rows) {
      if (row.id == id) return row;
    }
    return null;
  }

  void _replaceRow(SgStoredMessage updated) {
    final index = rows.indexWhere((row) => row.id == updated.id);
    if (index >= 0) rows[index] = updated;
  }

  void _removeFromQueue(String id) {
    queue.removeWhere((item) => item.messageId == id);
  }

  @override
  Future<List<SgStoredMessage>> loadMessages(String chatId) async {
    final error = loadMessagesError;
    if (error != null) throw error;
    return rows.where((row) => row.chatId == chatId).toList(growable: false);
  }

  @override
  Future<SgMessagePage> loadMessagePage(
    String chatId, {
    int? beforeCreatedAtMs,
    String? beforeId,
    int limit = sgMessagePageSize,
  }) async {
    final error = loadMessagesError;
    if (error != null) throw error;
    final all = rows.where((row) => row.chatId == chatId).toList()
      ..sort((a, b) {
        final byTime = a.createdAtMs.compareTo(b.createdAtMs);
        return byTime != 0 ? byTime : a.id.compareTo(b.id);
      });
    final older = all
        .where((row) {
          if (beforeCreatedAtMs == null || beforeId == null) return true;
          return row.createdAtMs < beforeCreatedAtMs ||
              (row.createdAtMs == beforeCreatedAtMs &&
                  row.id.compareTo(beforeId) < 0);
        })
        .toList(growable: false);
    final start = older.length > limit ? older.length - limit : 0;
    return SgMessagePage(rows: older.sublist(start), hasMore: start > 0);
  }

  @override
  Future<void> insertOptimistic(SgStoredMessage message) async {
    if (pendingDelayMs > 0) {
      await Future<void>.delayed(Duration(milliseconds: pendingDelayMs));
    }
    insertedIds.add(message.id);
    rows.add(message);
    if (message.threadRootId != null) {
      _recordFakeThread(message, incoming: false);
    }
  }

  SgQueueItem _queueFor(SgStoredMessage row, {bool wifiOnly = false}) =>
      SgQueueItem(
        messageId: row.id,
        chatId: row.chatId,
        preview: row.body,
        kind: row.kind,
        messageState: row.state,
        attempts: 0,
        nextAttemptAtMs: row.createdAtMs,
        createdAtMs: row.createdAtMs,
        sortOrder: _order++,
        wifiOnly: wifiOnly,
        isLarge: wifiOnly,
      );

  @override
  Future<void> commitOutgoing(String messageId, {required int nowMs}) async {
    committedIds.add(messageId);
    final row = _find(messageId);
    if (row == null) return;
    final updated = row.copyWith(state: SgMessageState.pending);
    _replaceRow(updated);
    final payloadSize = updated.toWireBytes().length;
    queue.add(_queueFor(updated, wifiOnly: payloadSize >= sgLargeItemBytes));
  }

  @override
  Future<void> cancelOutgoing(String messageId) async {
    cancelledIds.add(messageId);
    rows.removeWhere((row) => row.id == messageId);
    _removeFromQueue(messageId);
  }

  @override
  Future<void> sendControl(
    SgStoredMessage control, {
    required int nowMs,
  }) async {
    controlKinds.add(control.kind);
    rows.add(control);
    queue.add(_queueFor(control));
  }

  @override
  Future<void> hideTombstone(String messageId) async {
    hiddenIds.add(messageId);
    final row = _find(messageId);
    if (row != null) _replaceRow(row.copyWith(hidden: true));
  }

  @override
  Future<List<SgQueueItem>> loadQueue() async {
    final error = loadQueueError;
    if (error != null) throw error;
    return List<SgQueueItem>.of(queue);
  }

  @override
  Future<void> reorderQueue(List<String> messageIds) async {
    reorderCalls.add(List<String>.of(messageIds));
    final byId = <String, SgQueueItem>{
      for (final item in queue) item.messageId: item,
    };
    final perChat = <String, int>{};
    final reordered = <SgQueueItem>[];
    for (final id in messageIds) {
      final item = byId[id];
      if (item == null) continue;
      final next = perChat[item.chatId] ?? _order;
      perChat[item.chatId] = next + 1;
      _order = next + 101;
      reordered.add(
        SgQueueItem(
          messageId: item.messageId,
          chatId: item.chatId,
          preview: item.preview,
          kind: item.kind,
          messageState: item.messageState,
          attempts: item.attempts,
          nextAttemptAtMs: item.nextAttemptAtMs,
          createdAtMs: item.createdAtMs,
          sortOrder: next,
          wifiOnly: item.wifiOnly,
          isLarge: item.isLarge,
        ),
      );
    }
    queue
      ..clear()
      ..addAll(reordered);
  }

  @override
  Future<void> cancelQueued(String messageId) async {
    cancelledQueueIds.add(messageId);
    _removeFromQueue(messageId);
    final row = _find(messageId);
    if (row != null) _replaceRow(row.copyWith(state: SgMessageState.cancelled));
  }

  @override
  Future<void> retryQueued(String messageId, {required int nowMs}) async {
    retriedIds.add(messageId);
    final index = queue.indexWhere((item) => item.messageId == messageId);
    if (index < 0) return;
    final item = queue[index];
    queue[index] = SgQueueItem(
      messageId: item.messageId,
      chatId: item.chatId,
      preview: item.preview,
      kind: item.kind,
      messageState: item.messageState,
      attempts: 0,
      nextAttemptAtMs: nowMs,
      createdAtMs: item.createdAtMs,
      sortOrder: item.sortOrder,
      wifiOnly: item.wifiOnly,
      isLarge: item.isLarge,
    );
  }

  SgDeliveryPass _deliverOne(String messageId) {
    final row = _find(messageId);
    if (row != null) _replaceRow(row.copyWith(state: SgMessageState.sent));
    _removeFromQueue(messageId);
    return const SgDeliveryPass(sent: 1, deferred: 0, failed: 0, expired: 0);
  }

  SgDeliveryPass _deliverAll() {
    var sent = 0;
    for (final item in List<SgQueueItem>.of(queue)) {
      if (item.wifiOnly) continue;
      final row = _find(item.messageId);
      if (row != null) _replaceRow(row.copyWith(state: SgMessageState.sent));
      _removeFromQueue(item.messageId);
      sent++;
    }
    return SgDeliveryPass(sent: sent, deferred: 0, failed: 0, expired: 0);
  }

  @override
  Future<SgDeliveryPass> sendNow(String messageId, {required int nowMs}) async {
    final error = deliveryError;
    if (error != null) throw error;
    sentNowIds.add(messageId);
    return _deliverOne(messageId);
  }

  @override
  Future<void> setWifiOnly(
    String messageId,
    bool wifiOnly, {
    required int nowMs,
  }) async {
    final index = queue.indexWhere((item) => item.messageId == messageId);
    if (index < 0) return;
    final item = queue[index];
    queue[index] = SgQueueItem(
      messageId: item.messageId,
      chatId: item.chatId,
      preview: item.preview,
      kind: item.kind,
      messageState: item.messageState,
      attempts: item.attempts,
      nextAttemptAtMs: nowMs,
      createdAtMs: item.createdAtMs,
      sortOrder: item.sortOrder,
      wifiOnly: wifiOnly,
      isLarge: item.isLarge,
    );
  }

  @override
  Future<SgDeliveryPass> deliverDue() async {
    deliverCalls++;
    final error = deliveryError;
    if (error != null) throw error;
    if (deliveryOffline) {
      return SgDeliveryPass(
        sent: 0,
        deferred: queue.length,
        failed: 0,
        expired: 0,
        lastTransientReason: 'offline',
      );
    }
    if (deliveryPermissionDenied) {
      return SgDeliveryPass(
        sent: 0,
        deferred: 0,
        failed: queue.length,
        expired: 0,
        lastPermanentStatus: 403,
      );
    }
    if (!autoDeliver) {
      return const SgDeliveryPass(sent: 0, deferred: 0, failed: 0, expired: 0);
    }
    return _deliverAll();
  }

  @override
  Future<void> applyIncomingEnvelope({
    required String chatId,
    required String senderUsername,
    required String senderDeviceId,
    required Uint8List envelope,
  }) async {
    throw UnsupportedError('Not used by widget tests');
  }

  @override
  Future<void> finalizeExpiredUndo(int nowMs) async {}

  // P07B-S04 in-memory stubs. SG:MSG-23 SG:MSG-24 SG:MSG-25 SG:MSG-30
  final Map<String, List<SgEditVersion>> editVersions =
      <String, List<SgEditVersion>>{};
  final List<SgKeepRequest> keepRequests = <SgKeepRequest>[];
  final Map<String, SgThreadSummary> threads = <String, SgThreadSummary>{};
  final Map<String, bool> editHistoryFlags = <String, bool>{};
  final Map<String, bool> keepAskFlags = <String, bool>{};
  bool threadsOn = true;
  bool accessible = true;
  Object? editHistoryError;
  Object? threadLoadError;
  Object? threadInboxError;

  void _recordFakeThread(SgStoredMessage message, {required bool incoming}) {
    final rootId = message.threadRootId;
    if (rootId == null) return;
    final root = _find(rootId);
    final existing = threads[rootId];
    final actor = incoming ? message.actor : 'self';
    final participants = existing == null
        ? <String>[]
        : List<String>.of(existing.participants);
    if (!participants.contains(actor)) participants.add(actor);
    threads[rootId] = SgThreadSummary(
      rootMessageId: rootId,
      chatId: message.chatId,
      rootAuthor: existing?.rootAuthor ?? root?.actor ?? actor,
      rootPreview: existing?.rootPreview ?? root?.body ?? '',
      followed: existing?.followed ?? true,
      unreadCount: (existing?.unreadCount ?? 0) + (incoming ? 1 : 0),
      replyCount: (existing?.replyCount ?? 0) + 1,
      participants: participants,
      createdAtMs: existing?.createdAtMs ?? message.createdAtMs,
      updatedAtMs: message.createdAtMs,
    );
  }

  @override
  Future<bool> editHistoryEnabled(String chatId) async =>
      editHistoryFlags[chatId] ?? SgEditHistorySetting.defaultValue;

  @override
  Future<void> setEditHistoryEnabled(String chatId, bool value) async {
    editHistoryFlags[chatId] = value;
  }

  @override
  Future<bool> keepRequestsAskSender(String chatId) async =>
      keepAskFlags[chatId] ?? SgKeepRequestsSetting.defaultValue;

  @override
  Future<void> setKeepRequestsAskSender(String chatId, bool value) async {
    keepAskFlags[chatId] = value;
  }

  @override
  Future<bool> threadsEnabled() async => threadsOn;

  @override
  Future<void> setThreadsEnabled(bool value) async {
    threadsOn = value;
  }

  @override
  Future<List<SgEditVersion>> loadEditHistory(String messageId) async {
    final error = editHistoryError;
    if (error != null) throw error;
    return List<SgEditVersion>.of(
      editVersions[messageId] ?? const <SgEditVersion>[],
    );
  }

  @override
  Future<List<SgKeepRequest>> loadKeepRequests(
    String chatId, {
    required int nowMs,
  }) async {
    for (var i = 0; i < keepRequests.length; i++) {
      final r = keepRequests[i];
      if (r.chatId == chatId && r.isExpiredAt(nowMs)) {
        keepRequests[i] = r.copyWith(status: SgKeepRequestStatus.expired);
      }
    }
    return keepRequests
        .where((r) => r.chatId == chatId)
        .toList(growable: false);
  }

  @override
  Future<void> saveKeepRequest(SgKeepRequest request) async {
    final index = keepRequests.indexWhere((r) => r.id == request.id);
    if (index >= 0) {
      keepRequests[index] = request;
    } else {
      keepRequests.add(request);
    }
  }

  @override
  Future<SgKeepRequest?> decideKeepRequest(
    String requestId, {
    required bool approve,
    required int nowMs,
  }) async {
    final index = keepRequests.indexWhere((r) => r.id == requestId);
    if (index < 0) return null;
    final request = keepRequests[index];
    if (!request.isPending) return request;
    String? keptId;
    if (approve) {
      final original = _find(request.messageId);
      if (original == null) return request;
      final id = 'kept_${original.id}_$nowMs';
      keptId = id;
      rows.add(
        SgStoredMessage(
          id: id,
          chatId: original.chatId,
          direction: original.direction,
          kind: original.kind,
          body: original.body,
          state: SgMessageState.sent,
          createdAtMs: nowMs,
          actor: original.actor,
          keptFromId: original.id,
        ),
      );
    }
    final updated = request.copyWith(
      status: approve
          ? SgKeepRequestStatus.approved
          : SgKeepRequestStatus.declined,
      decidedAtMs: nowMs,
      keptMessageId: keptId,
    );
    keepRequests[index] = updated;
    return updated;
  }

  @override
  Future<Map<String, SgThreadSummary>> loadThreadSummaries(
    String chatId,
  ) async => <String, SgThreadSummary>{
    for (final entry in threads.entries)
      if (entry.value.chatId == chatId) entry.key: entry.value,
  };

  @override
  Future<List<SgStoredMessage>> loadThread(String chatId, String rootId) async {
    final error = threadLoadError;
    if (error != null) throw error;
    return rows
        .where(
          (row) =>
              row.chatId == chatId &&
              (row.id == rootId || row.threadRootId == rootId),
        )
        .toList(growable: false);
  }

  @override
  Future<void> markThreadRead(
    String chatId,
    String rootId, {
    required int nowMs,
    bool follow = true,
  }) async {
    final error = threadLoadError;
    if (error != null) throw error;
    final existing = threads[rootId];
    if (existing == null) return;
    threads[rootId] = SgThreadSummary(
      rootMessageId: existing.rootMessageId,
      chatId: existing.chatId,
      rootAuthor: existing.rootAuthor,
      rootPreview: existing.rootPreview,
      followed: follow ? true : existing.followed,
      unreadCount: 0,
      replyCount: existing.replyCount,
      participants: existing.participants,
      createdAtMs: existing.createdAtMs,
      updatedAtMs: existing.updatedAtMs,
    );
  }

  @override
  Future<List<SgThreadSummary>> loadThreadsInbox() async {
    final error = threadInboxError;
    if (error != null) throw error;
    final list = threads.values.where((t) => t.followed).toList()
      ..sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
    return list;
  }

  @override
  Future<bool> canAccessChat(String chatId) async => accessible;

  @override
  Future<void> close() async {}

  // P07A-S03 signal doubles.
  final Map<String, SgComposerDraft> drafts = <String, SgComposerDraft>{};
  final Map<String, SgSignalSettings> signalSettings =
      <String, SgSignalSettings>{};
  final Map<String, SgLinkPreview> previews = <String, SgLinkPreview>{};
  final List<SgStoredMessage> ephemeralControls = <SgStoredMessage>[];
  final List<SgStoredMessage> receiptControls = <SgStoredMessage>[];
  final List<String> markedReadChats = <String>[];
  final List<SgStoredMessage> forwarded = <SgStoredMessage>[];
  final Map<String, List<SgStoredMessage>> controlRows =
      <String, List<SgStoredMessage>>{};

  @override
  Future<SgComposerDraft?> loadDraft(String chatId) async => drafts[chatId];

  @override
  Future<void> saveDraft(SgComposerDraft draft) async {
    drafts[draft.chatId] = draft;
  }

  @override
  Future<void> clearDraft(String chatId) async {
    drafts.remove(chatId);
  }

  final Map<String, Map<String, String>> signalOverrides =
      <String, Map<String, String>>{};

  @override
  Future<SgSignalSettings> loadSignalSettings(String chatId) async {
    var settings = signalSettings[chatId] ?? const SgSignalSettings();
    final overrides = signalOverrides[chatId];
    if (overrides != null) {
      final typing = overrides[SgSettingKeys.typingIndicator];
      if (typing != null) {
        settings = settings.copyWith(typingEnabled: typing == 'on');
      }
      final link = overrides[SgSettingKeys.linkPreviews];
      if (link != null) {
        settings = settings.copyWith(linkPreviewsEnabled: link == 'on');
      }
      final time = overrides[SgSettingKeys.showTheirTime];
      if (time != null) {
        settings = settings.copyWith(theirTimeVisible: time == 'on');
      }
      final activity = overrides[SgSettingKeys.activityIndicators];
      if (activity != null) {
        settings = settings.copyWith(
          activity: SgActivityPrefs.decode(activity),
        );
      }
    }
    return settings;
  }

  @override
  Future<void> saveSignalOverride(
    String chatId,
    String key,
    String? value,
  ) async {
    final overrides = signalOverrides.putIfAbsent(chatId, () => {});
    if (value == null) {
      overrides.remove(key);
    } else {
      overrides[key] = value;
    }
  }

  @override
  Future<void> saveChatSignalSettings(
    String chatId, {
    bool? showDelivered,
    bool? showRead,
    bool clearDelivered = false,
    bool clearRead = false,
    bool? silentSend,
    bool? forwardBlocked,
    bool? shareLocalTime,
    int? theirUtcOffsetMin,
    int? theirQuietStartMin,
    int? theirQuietEndMin,
    bool? contactShowDelivered,
    bool? contactShowRead,
  }) async {
    var next = signalSettings[chatId] ?? const SgSignalSettings();
    next = next.copyWith(
      chatShowDelivered: showDelivered,
      chatShowRead: showRead,
      silentSend: silentSend,
      forwardBlocked: forwardBlocked,
      shareLocalTime: shareLocalTime,
      theirUtcOffsetMin: theirUtcOffsetMin,
      contactShowDelivered: contactShowDelivered,
      contactShowRead: contactShowRead,
    );
    if (clearDelivered) next = next.copyWith(clearChatShowDelivered: true);
    if (clearRead) next = next.copyWith(clearChatShowRead: true);
    signalSettings[chatId] = next;
  }

  @override
  Future<void> setReceiptState(
    String messageId, {
    required String state,
    int? stampMs,
  }) async {
    final row = _find(messageId);
    if (row == null) return;
    _replaceRow(
      row.copyWith(
        state: SgMessageStateWire.fromWire(state),
        deliveredAtMs: state == 'delivered' ? stampMs : null,
        readAtMs: state == 'read' ? stampMs : null,
      ),
    );
  }

  @override
  Future<void> markChatRead(String chatId) async {
    markedReadChats.add(chatId);
  }

  @override
  Future<void> sendReceiptControl(
    String chatId,
    String messageId, {
    required int nowMs,
  }) async {
    receiptControls.add(
      SgStoredMessage(
        id: 'rcpt-$messageId',
        chatId: chatId,
        direction: SgMessageDirection.outgoing,
        kind: SgMessageKind.receipt,
        body: 'read',
        state: SgMessageState.pending,
        createdAtMs: nowMs,
        targetId: messageId,
      ),
    );
  }

  @override
  Future<bool> sendEphemeralControl(SgStoredMessage control) async {
    ephemeralControls.add(control);
    return true;
  }

  @override
  Future<List<SgStoredMessage>> recentControls(
    String chatId, {
    required int sinceMs,
  }) async => (controlRows[chatId] ?? const <SgStoredMessage>[])
      .where((row) => row.createdAtMs >= sinceMs)
      .toList(growable: false);

  @override
  Future<SgLinkPreview?> cachedLinkPreview(String url) async => previews[url];

  @override
  Future<void> cacheLinkPreview(SgLinkPreview preview) async {
    previews[preview.url] = preview;
  }

  @override
  Future<void> forwardMessage(
    SgStoredMessage message, {
    required int nowMs,
  }) async {
    forwarded.add(message);
    rows.add(message);
    queue.add(_queueFor(message));
  }

  /// Message ids blocked from forwarding by message or chat rules. SG:MSG-35
  final Set<String> forwardBlockedIds = <String>{};

  /// Chat ids whose chat rule blocks forwarding. SG:RSL-02
  final Set<String> forwardingBlockedChats = <String>{};

  /// Read recorder: peeking must never touch these lists. SG:MSG-34
  final List<String> peekedChats = <String>[];

  @override
  Future<bool> canForwardMessage(String messageId) async =>
      !forwardBlockedIds.contains(messageId);

  @override
  Future<Set<String>> chatsBlockingForwarding(Iterable<String> chatIds) async =>
      forwardingBlockedChats.where(chatIds.contains).toSet();

  @override
  Future<SgStoredMessage?> peekLatestMessage(String chatId) async {
    peekedChats.add(chatId);
    final matching = rows.where((row) => row.chatId == chatId).toList()
      ..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));
    if (matching.isEmpty) return null;
    return matching.first;
  }
}
