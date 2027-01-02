// @summary Test double for SgMessageStructureBackend: in-memory edit history, side threads, keep requests, message links and settings for P07B-S04 widget and controller tests.
// SG:MSG-23 SG:MSG-24 SG:MSG-25 SG:MSG-30 SG:STE-16 SG:STE-17 SG:STE-18
import 'dart:async';

import 'package:sargoshi/data/sg_message_structure.dart';
import 'package:sargoshi/data/sg_message_structure_repository.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';

class FakeStructureBackend implements SgMessageStructureBackend {
  final Map<String, bool> editHistory = <String, bool>{};
  final Map<String, bool> keepEnabled = <String, bool>{};
  final Map<String, List<SgMessageEdit>> edits = <String, List<SgMessageEdit>>{};
  final Map<String, SgThreadView> threads = <String, SgThreadView>{};
  final Map<String, SgKeepRequest> keepByMessage = <String, SgKeepRequest>{};
  final Map<String, SgMessageLink> links = <String, SgMessageLink>{};
  final List<String> calls = <String>[];
  final List<String> linkTokens = <String>[];

  Object? loadEditsError;
  Object? loadThreadError;
  Object? listError;
  Object? keepError;
  Object? linkError;
  Object? sendError;
  Object? settingsError;
  Completer<void>? loadThreadGate;
  Completer<void>? sendGate;
  int nextId = 0;

  String _threadKey(String chatId, String rootId) => '$chatId|$rootId';

  void putThread({
    required String chatId,
    required String rootMessageId,
    SgStoredMessage? root,
    List<SgStoredMessage> replies = const <SgStoredMessage>[],
    bool followed = false,
    int lastReadAtMs = 0,
  }) {
    final unread = replies.any(
      (reply) =>
          reply.direction == SgMessageDirection.incoming &&
          reply.createdAtMs > lastReadAtMs,
    );
    threads[_threadKey(chatId, rootMessageId)] = SgThreadView(
      chatId: chatId,
      rootMessageId: rootMessageId,
      root: root,
      replies: List<SgStoredMessage>.of(replies),
      followed: followed,
      lastReadAtMs: lastReadAtMs,
      participants: <String>['self', chatId],
      unread: unread,
    );
  }

  @override
  Future<bool> editHistoryEnabled(String chatId) async =>
      editHistory[chatId] ?? SgEditHistorySetting.defaultValue;

  @override
  Future<void> setEditHistoryEnabled(String chatId, bool value) async {
    calls.add('editHistory:$chatId=$value');
    final error = settingsError;
    if (error != null) throw error;
    editHistory[chatId] = value;
  }

  @override
  Future<bool> keepAllowed(String chatId) async {
    final allowed = keepEnabled[chatId] ?? true;
    return allowed;
  }

  @override
  Future<void> setKeepAllowed(String chatId, bool value) async {
    calls.add('keepAllowed:$chatId=$value');
    final error = settingsError;
    if (error != null) throw error;
    keepEnabled[chatId] = value;
  }

  @override
  Future<List<SgMessageEdit>> loadEdits(String messageId) async {
    calls.add('loadEdits:$messageId');
    final error = loadEditsError;
    if (error != null) throw error;
    return List<SgMessageEdit>.of(edits[messageId] ?? const <SgMessageEdit>[]);
  }

  @override
  Future<Map<String, SgThreadSummary>> loadThreadSummaries(String chatId) async {
    final result = <String, SgThreadSummary>{};
    for (final view in threads.values) {
      if (view.chatId != chatId) continue;
      var lastReply = 0;
      for (final reply in view.replies) {
        if (reply.createdAtMs > lastReply) lastReply = reply.createdAtMs;
      }
      result[view.rootMessageId] = SgThreadSummary(
        rootMessageId: view.rootMessageId,
        chatId: view.chatId,
        replyCount: view.replies.length,
        participants: view.participants,
        unread: view.unread,
        followed: view.followed,
        lastReplyAtMs: lastReply,
      );
    }
    return result;
  }

  @override
  Future<SgThreadView?> loadThread(String chatId, String rootMessageId) async {
    calls.add('loadThread:$chatId|$rootMessageId');
    final error = loadThreadError;
    if (error != null) throw error;
    final gate = loadThreadGate;
    if (gate != null) await gate.future;
    return threads[_threadKey(chatId, rootMessageId)];
  }

  @override
  Future<SgStoredMessage> sendThreadReply(
    String chatId,
    String rootMessageId,
    String body, {
    required int nowMs,
  }) async {
    calls.add('sendReply:$chatId|$rootMessageId');
    final error = sendError;
    if (error != null) throw error;
    final gate = sendGate;
    if (gate != null) await gate.future;
    final view = threads[_threadKey(chatId, rootMessageId)];
    if (view == null) throw const SgStructureException('thread_not_found');
    nextId++;
    final reply = SgStoredMessage(
      id: 'th_$nextId',
      chatId: chatId,
      direction: SgMessageDirection.outgoing,
      kind: SgMessageKind.text,
      body: body,
      state: SgMessageState.pending,
      createdAtMs: nowMs,
      threadRootId: rootMessageId,
    );
    putThread(
      chatId: chatId,
      rootMessageId: rootMessageId,
      root: view.root,
      replies: <SgStoredMessage>[...view.replies, reply],
      followed: true,
      lastReadAtMs: nowMs,
    );
    return reply;
  }

  @override
  Future<void> followThread(
    String chatId,
    String rootMessageId,
    bool followed, {
    required int nowMs,
  }) async {
    calls.add('follow:$chatId|$rootMessageId=$followed');
    final view = threads[_threadKey(chatId, rootMessageId)];
    if (view == null) return;
    putThread(
      chatId: chatId,
      rootMessageId: rootMessageId,
      root: view.root,
      replies: view.replies,
      followed: followed,
      lastReadAtMs: view.lastReadAtMs,
    );
  }

  @override
  Future<void> markThreadRead(
    String chatId,
    String rootMessageId, {
    required int nowMs,
  }) async {
    calls.add('markRead:$chatId|$rootMessageId');
    final view = threads[_threadKey(chatId, rootMessageId)];
    if (view == null) return;
    putThread(
      chatId: chatId,
      rootMessageId: rootMessageId,
      root: view.root,
      replies: view.replies,
      followed: view.followed,
      lastReadAtMs: nowMs,
    );
  }

  @override
  Future<List<SgThreadInboxItem>> listFollowedThreads() async {
    calls.add('listFollowed');
    final error = listError;
    if (error != null) throw error;
    final result = <SgThreadInboxItem>[];
    for (final view in threads.values) {
      if (!view.followed) continue;
      var updated = 0;
      for (final reply in view.replies) {
        if (reply.createdAtMs > updated) updated = reply.createdAtMs;
      }
      result.add(
        SgThreadInboxItem(
          chatId: view.chatId,
          chatTitle: view.chatId,
          rootMessageId: view.rootMessageId,
          rootPreview: view.root?.body ?? '',
          replyCount: view.replies.length,
          participants: view.participants,
          unread: view.unread,
          followed: view.followed,
          updatedAtMs: updated,
        ),
      );
    }
    result.sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
    return result;
  }

  @override
  Future<SgKeepRequest> requestKeep({
    required String chatId,
    required String messageId,
    required int durationSeconds,
    required int nowMs,
    bool fromOther = false,
  }) async {
    calls.add('requestKeep:$messageId:$durationSeconds:$fromOther');
    final error = keepError;
    if (error != null) throw error;
    nextId++;
    final request = SgKeepRequest(
      id: 'kr_$nextId',
      messageId: messageId,
      chatId: chatId,
      askedBy: fromOther ? 'other' : 'self',
      durationSeconds: durationSeconds,
      askedAtMs: nowMs,
      expiresAtMs: durationSeconds > 0 ? nowMs + durationSeconds * 1000 : 0,
      state: SgKeepRequestState.pending,
    );
    keepByMessage[messageId] = request;
    return request;
  }

  @override
  Future<SgKeepRequest?> decideKeep(
    String requestId, {
    required bool approve,
    required int nowMs,
  }) async {
    calls.add('decideKeep:$requestId=$approve');
    final error = keepError;
    if (error != null) throw error;
    SgKeepRequest? found;
    for (final request in keepByMessage.values) {
      if (request.id == requestId) found = request;
    }
    if (found == null) return null;
    final updated = SgKeepRequest(
      id: found.id,
      messageId: found.messageId,
      chatId: found.chatId,
      askedBy: found.askedBy,
      durationSeconds: found.durationSeconds,
      askedAtMs: found.askedAtMs,
      expiresAtMs: found.expiresAtMs,
      state: approve ? SgKeepRequestState.approved : SgKeepRequestState.declined,
      decidedAtMs: nowMs,
    );
    keepByMessage[found.messageId] = updated;
    return updated;
  }

  @override
  Future<SgKeepRequest?> recordKeepDecision(
    String messageId, {
    required bool approve,
    required int nowMs,
  }) async {
    final request = keepByMessage[messageId];
    if (request == null) return null;
    return decideKeep(request.id, approve: approve, nowMs: nowMs);
  }

  @override
  Future<SgKeepRequest?> loadKeepRequest(String messageId) async {
    calls.add('loadKeep:$messageId');
    final error = keepError;
    if (error != null) throw error;
    return keepByMessage[messageId];
  }

  @override
  Future<SgMessageLink> createMessageLink(
    String chatId,
    String messageId, {
    required int nowMs,
  }) async {
    calls.add('createLink:$chatId|$messageId');
    final error = linkError;
    if (error != null) throw error;
    final token = 'tok${links.length + 1}';
    final link = SgMessageLink(
      token: token,
      chatId: chatId,
      messageId: messageId,
      createdAtMs: nowMs,
    );
    links[token] = link;
    linkTokens.add(token);
    return link;
  }

  @override
  Future<SgMessageLink?> resolveMessageLink(String token) async {
    calls.add('resolve:$token');
    final error = linkError;
    if (error != null) throw error;
    return links[token];
  }
}
