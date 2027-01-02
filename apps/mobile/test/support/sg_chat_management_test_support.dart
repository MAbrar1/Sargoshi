// @summary Test double for P07B-S06: in-memory chat management backend with locks, smart folders, settings, mentions and replies, needs-reply habits, bulk undo and clean-up undo.
// SG:ORG-09 SG:ORG-10 SG:ORG-11 SG:ORG-12 SG:ORG-14 SG:ORG-15 SG:STE-22 SG:STE-23 SG:STE-24 SG:STE-25 SG:STE-43 SG:SCR-050 SG:SCR-051 SG:SCR-209 SG:SCR-210
import 'package:sargoshi/data/sg_chat_management.dart';
import 'package:sargoshi/data/sg_chat_management_repository.dart';

class FakeChatManagementBackend implements SgChatManagementBackend {
  final Map<String, SgChatLock> locks = <String, SgChatLock>{};
  final List<SgSmartFolder> smartFolders = <SgSmartFolder>[];
  final Map<String, String> settings = <String, String>{};
  final Map<String, SgSmartChatFacts> facts = <String, SgSmartChatFacts>{};
  final List<SgMentionReplyItem> mentions = <SgMentionReplyItem>[];
  final Map<String, SgNeedsReplyItem> needsReply =
      <String, SgNeedsReplyItem>{};
  final List<int> habitSamples = <int>[];
  final Map<String, SgChatBulkState> chats = <String, SgChatBulkState>{};
  final Map<String, int> chatLastMessageAtMs = <String, int>{};
  final Map<String, List<String>> labels = <String, List<String>>{};
  final List<SgCleanupSuggestion> media = <SgCleanupSuggestion>[];
  final List<String> calls = <String>[];
  Object? error;
  int _seq = 0;

  Future<void> _check() async {
    final failure = error;
    if (failure != null) throw failure;
  }

  @override
  Future<List<SgChatLock>> listLocks() async {
    await _check();
    calls.add('listLocks');
    return locks.values.toList();
  }

  @override
  Future<void> setLock(
    String chatId, {
    required bool locked,
    required int idleMinutes,
    required bool neutralRow,
    int? unlockedAtMs,
  }) async {
    await _check();
    final existing = locks[chatId];
    locks[chatId] = SgChatLock(
      chatId: chatId,
      locked: locked,
      idleMinutes: locked ? idleMinutes : 0,
      neutralRow: locked && neutralRow,
      unlockedAtMs: unlockedAtMs ?? existing?.unlockedAtMs ?? 0,
    );
    calls.add('setLock:$chatId:$locked:$idleMinutes:$neutralRow');
  }

  @override
  Future<void> markChatUnlocked(String chatId, int nowMs) async {
    final lock = locks[chatId];
    if (lock == null) return;
    locks[chatId] = SgChatLock(
      chatId: lock.chatId,
      locked: lock.locked,
      idleMinutes: lock.idleMinutes,
      neutralRow: lock.neutralRow,
      unlockedAtMs: nowMs,
    );
  }

  @override
  Future<List<SgSmartFolder>> listSmartFolders() async {
    await _check();
    final copy = List<SgSmartFolder>.of(smartFolders)
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return copy;
  }

  @override
  Future<void> saveSmartFolder(SgSmartFolder folder) async {
    await _check();
    smartFolders.removeWhere((item) => item.id == folder.id);
    smartFolders.add(folder);
    calls.add('saveSmartFolder:${folder.id}');
  }

  @override
  Future<void> deleteSmartFolder(String id) async {
    await _check();
    smartFolders.removeWhere((item) => item.id == id);
    calls.add('deleteSmartFolder:$id');
  }

  @override
  Future<Map<String, int>> smartFolderCounts(
    List<SgSmartFolder> folders,
  ) async {
    await _check();
    return <String, int>{
      for (final folder in folders)
        folder.id: facts.values.where(folder.rule.matches).length,
    };
  }

  @override
  Future<String?> readSetting(String key) async {
    await _check();
    return settings[key];
  }

  @override
  Future<void> writeSetting(String key, String value) async {
    await _check();
    settings[key] = value;
    calls.add('writeSetting:$key=$value');
  }

  @override
  Future<List<SgMentionReplyItem>> listMentionsReplies({
    required String username,
    required int nowMs,
  }) async {
    await _check();
    return List<SgMentionReplyItem>.of(mentions);
  }

  @override
  Future<void> markMentionsRead(Iterable<String> messageIds, int nowMs) async {
    await _check();
    final ids = messageIds.toSet();
    mentions.removeWhere((item) => ids.contains(item.messageId));
    calls.add('markMentionsRead:${ids.join(",")}');
  }

  @override
  Future<int> learnedReplyDelayMs() async {
    await _check();
    return sgLearnedReplyDelayMs(habitSamples);
  }

  @override
  Future<List<SgNeedsReplyItem>> listNeedsReply(int nowMs) async {
    await _check();
    return needsReply.values.toList()
      ..sort((a, b) => b.waitedMs.compareTo(a.waitedMs));
  }

  @override
  Future<void> markNeedsReply(String chatId, bool needs, int nowMs) async {
    await _check();
    if (needs) {
      needsReply.putIfAbsent(
        chatId,
        () => SgNeedsReplyItem(
          chatId: chatId,
          chatTitle: chatId,
          preview: 'Hi',
          lastMessageAtMs: nowMs,
          waitedMs: 0,
          dueNow: false,
        ),
      );
    } else {
      needsReply.remove(chatId);
    }
    calls.add('markNeedsReply:$chatId:$needs');
  }

  @override
  Future<int> recordReply(String chatId, int nowMs) async {
    await _check();
    final item = needsReply[chatId];
    if (item != null && nowMs > item.lastMessageAtMs) {
      habitSamples.add(nowMs - item.lastMessageAtMs);
    }
    needsReply.remove(chatId);
    calls.add('recordReply:$chatId');
    return sgLearnedReplyDelayMs(habitSamples);
  }

  @override
  Future<SgChatBulkUndo> bulkApply(
    Iterable<String> chatIds,
    SgBulkAction action, {
    String? labelId,
    String? folderId,
    required int nowMs,
  }) async {
    await _check();
    final ids = chatIds.toList();
    final previous = <String, SgChatBulkState>{
      for (final id in ids)
        if (chats[id] != null) id: chats[id]!,
    };
    for (final id in ids) {
      final before = chats[id];
      if (before == null) continue;
      switch (action) {
        case SgBulkAction.archive:
          chats[id] = SgChatBulkState(
            archived: true,
            muteUntilMs: before.muteUntilMs,
            muteUntilRead: before.muteUntilRead,
            markedUnread: before.markedUnread,
            unreadCount: before.unreadCount,
            folderId: before.folderId,
            labelIds: before.labelIds,
          );
        case SgBulkAction.unarchive:
          chats[id] = SgChatBulkState(
            archived: false,
            muteUntilMs: before.muteUntilMs,
            muteUntilRead: before.muteUntilRead,
            markedUnread: before.markedUnread,
            unreadCount: before.unreadCount,
            folderId: before.folderId,
            labelIds: before.labelIds,
          );
        case SgBulkAction.mute:
          chats[id] = SgChatBulkState(
            archived: before.archived,
            muteUntilMs: -1,
            muteUntilRead: false,
            markedUnread: before.markedUnread,
            unreadCount: before.unreadCount,
            folderId: before.folderId,
            labelIds: before.labelIds,
          );
        case SgBulkAction.unmute:
          chats[id] = SgChatBulkState(
            archived: before.archived,
            muteUntilMs: 0,
            muteUntilRead: false,
            markedUnread: before.markedUnread,
            unreadCount: before.unreadCount,
            folderId: before.folderId,
            labelIds: before.labelIds,
          );
        case SgBulkAction.markRead:
          chats[id] = SgChatBulkState(
            archived: before.archived,
            muteUntilMs: before.muteUntilMs,
            muteUntilRead: before.muteUntilRead,
            markedUnread: false,
            unreadCount: 0,
            folderId: before.folderId,
            labelIds: before.labelIds,
          );
          needsReply.remove(id);
        case SgBulkAction.label:
          final next = <String>{...before.labelIds, ?labelId};
          chats[id] = SgChatBulkState(
            archived: before.archived,
            muteUntilMs: before.muteUntilMs,
            muteUntilRead: before.muteUntilRead,
            markedUnread: before.markedUnread,
            unreadCount: before.unreadCount,
            folderId: before.folderId,
            labelIds: next.toList(),
          );
          labels[id] = next.toList();
        case SgBulkAction.moveFolder:
          chats[id] = SgChatBulkState(
            archived: before.archived,
            muteUntilMs: before.muteUntilMs,
            muteUntilRead: before.muteUntilRead,
            markedUnread: before.markedUnread,
            unreadCount: before.unreadCount,
            folderId: folderId,
            labelIds: before.labelIds,
          );
      }
    }
    calls.add('bulkApply:${action.name}:${ids.length}');
    return SgChatBulkUndo(action: action, previous: previous);
  }

  @override
  Future<void> undoBulk(SgChatBulkUndo undo, int nowMs) async {
    await _check();
    for (final entry in undo.previous.entries) {
      chats[entry.key] = entry.value;
      if (undo.action == SgBulkAction.label) {
        labels[entry.key] = List<String>.of(entry.value.labelIds);
      }
    }
    calls.add('undoBulk:${undo.action.name}');
  }

  @override
  Future<List<SgCleanupSuggestion>> cleanupSuggestions({
    required int inactiveDays,
    required int maxMediaBytes,
    required int nowMs,
  }) async {
    await _check();
    final out = <SgCleanupSuggestion>[];
    if (inactiveDays > 0) {
      final cutoff = nowMs - inactiveDays * 24 * 60 * 60 * 1000;
      for (final entry in chats.entries) {
        if (entry.value.archived) continue;
        final last = chatLastMessageAtMs[entry.key] ?? 0;
        if (last < cutoff) {
          out.add(
            SgCleanupSuggestion(
              kind: 'chat',
              id: entry.key,
              chatId: entry.key,
              title: entry.key,
              detailMs: last,
            ),
          );
        }
      }
    }
    out.addAll(media.where((item) => item.sizeBytes >= maxMediaBytes));
    return out;
  }

  @override
  Future<SgCleanupUndo> autoArchiveInactive(int days, int nowMs) async {
    await _check();
    if (days <= 0) return const SgCleanupUndo();
    final cutoff = nowMs - days * 24 * 60 * 60 * 1000;
    final ids = <String>[];
    for (final entry in chats.entries) {
      if (entry.value.archived) continue;
      final last = chatLastMessageAtMs[entry.key] ?? 0;
      if (last < cutoff) {
        ids.add(entry.key);
        final before = entry.value;
        chats[entry.key] = SgChatBulkState(
          archived: true,
          muteUntilMs: before.muteUntilMs,
          muteUntilRead: before.muteUntilRead,
          markedUnread: before.markedUnread,
          unreadCount: before.unreadCount,
          folderId: before.folderId,
          labelIds: before.labelIds,
        );
      }
    }
    calls.add('autoArchive:${ids.length}');
    return SgCleanupUndo(archivedChatIds: ids);
  }

  @override
  Future<SgCleanupUndo> clearLargeMedia(
    Iterable<String> mediaIds, {
    required int maxMediaBytes,
  }) async {
    await _check();
    final ids = mediaIds.toSet();
    final cleared = <SgCleanupSuggestion>[];
    media.removeWhere((item) {
      final match = ids.contains(item.id) && item.sizeBytes >= maxMediaBytes;
      if (match) cleared.add(item);
      return match;
    });
    calls.add('clearLargeMedia:${cleared.length}');
    return SgCleanupUndo(
      clearedMedia: <SgClearedMedia>[
        for (final item in cleared)
          SgClearedMedia(
            id: item.id,
            chatId: item.chatId,
            messageId: null,
            kind: 'file',
            name: item.title,
            path: null,
            sizeBytes: item.sizeBytes,
            durationMs: null,
            createdAtMs: item.detailMs,
          ),
      ],
    );
  }

  @override
  Future<void> undoCleanup(SgCleanupUndo undo, int nowMs) async {
    await _check();
    for (final id in undo.archivedChatIds) {
      final before = chats[id];
      if (before == null) continue;
      chats[id] = SgChatBulkState(
        archived: false,
        muteUntilMs: before.muteUntilMs,
        muteUntilRead: before.muteUntilRead,
        markedUnread: before.markedUnread,
        unreadCount: before.unreadCount,
        folderId: before.folderId,
        labelIds: before.labelIds,
      );
    }
    for (final row in undo.clearedMedia) {
      media.add(
        SgCleanupSuggestion(
          kind: 'media',
          id: row.id,
          chatId: row.chatId,
          title: row.name,
          detailMs: row.createdAtMs,
          sizeBytes: row.sizeBytes,
        ),
      );
    }
    calls.add('undoCleanup');
  }

  @override
  Future<void> close() async {}

  String seedSmartFolder({
    required String name,
    required SgSmartRule rule,
    bool pinnedToToday = false,
  }) {
    _seq++;
    final now = 1700000000000;
    final folder = SgSmartFolder(
      id: 'smart-seed-$_seq',
      name: name,
      icon: 'funnel',
      color: 'accent',
      sortOrder: _seq,
      rule: rule,
      pinnedToToday: pinnedToToday,
      createdAtMs: now,
      updatedAtMs: now,
    );
    smartFolders.add(folder);
    return folder.id;
  }

  void seedChat(String id, {bool unread = false, int lastMessageAtMs = 0}) {
    chats[id] = SgChatBulkState(
      archived: false,
      muteUntilMs: 0,
      muteUntilRead: false,
      markedUnread: unread,
      unreadCount: unread ? 1 : 0,
      folderId: null,
      labelIds: const <String>[],
    );
    chatLastMessageAtMs[id] = lastMessageAtMs;
    facts[id] = SgSmartChatFacts(chatId: id, unread: unread);
  }
}
