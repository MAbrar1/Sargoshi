// @summary Chat management repository over SQLCipher: light chat locks, smart folders with AND/OR rules and preview counts, mentions and replies filter, needs-reply markers with local habit learning, bulk chat actions with undo, and clean-up rules with undo.
// SG:ORG-09 SG:ORG-10 SG:ORG-11 SG:ORG-12 SG:ORG-14 SG:ORG-15 SG:STE-22 SG:STE-23 SG:STE-24 SG:STE-25 SG:STE-43 SG:SCR-050 SG:SCR-051 SG:SCR-209 SG:SCR-210
import 'package:drift/drift.dart';

import 'sg_chat_management.dart';
import 'sg_database.dart';

/// Operations behind chat lock, smart folders, mentions and replies,
/// needs-reply markers, bulk actions and clean-up. SG:ORG-09..15
abstract interface class SgChatManagementBackend {
  Future<List<SgChatLock>> listLocks();
  Future<void> setLock(
    String chatId, {
    required bool locked,
    required int idleMinutes,
    required bool neutralRow,
    int? unlockedAtMs,
  });
  Future<void> markChatUnlocked(String chatId, int nowMs);

  Future<List<SgSmartFolder>> listSmartFolders();
  Future<void> saveSmartFolder(SgSmartFolder folder);
  Future<void> deleteSmartFolder(String id);
  Future<Map<String, int>> smartFolderCounts(List<SgSmartFolder> folders);

  Future<String?> readSetting(String key);
  Future<void> writeSetting(String key, String value);

  Future<List<SgMentionReplyItem>> listMentionsReplies({
    required String username,
    required int nowMs,
  });
  Future<void> markMentionsRead(Iterable<String> messageIds, int nowMs);

  Future<List<SgNeedsReplyItem>> listNeedsReply(int nowMs);
  Future<void> markNeedsReply(String chatId, bool needs, int nowMs);
  Future<int> recordReply(String chatId, int nowMs);
  Future<int> learnedReplyDelayMs();

  Future<SgChatBulkUndo> bulkApply(
    Iterable<String> chatIds,
    SgBulkAction action, {
    String? labelId,
    String? folderId,
    required int nowMs,
  });
  Future<void> undoBulk(SgChatBulkUndo undo, int nowMs);

  Future<List<SgCleanupSuggestion>> cleanupSuggestions({
    required int inactiveDays,
    required int maxMediaBytes,
    required int nowMs,
  });
  Future<SgCleanupUndo> autoArchiveInactive(int days, int nowMs);
  Future<SgCleanupUndo> clearLargeMedia(
    Iterable<String> mediaIds, {
    required int maxMediaBytes,
  });
  Future<void> undoCleanup(SgCleanupUndo undo, int nowMs);
  Future<void> close();
}

class SgChatManagementRepository implements SgChatManagementBackend {
  SgChatManagementRepository({
    required this.openDatabase,
    int Function()? clockMs,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final Future<SgDatabase> Function() openDatabase;
  final int Function() clockMs;
  Future<SgDatabase>? _dbFuture;

  Future<SgDatabase> _db() => _dbFuture ??= openDatabase();

  @override
  Future<List<SgChatLock>> listLocks() async {
    final db = await _db();
    final rows = await (db.select(
      db.chats,
    )..where((t) => t.lockLight.equals(true))).get();
    return <SgChatLock>[
      for (final row in rows)
        SgChatLock(
          chatId: row.id,
          locked: row.lockLight,
          idleMinutes: row.lockIdleMinutes,
          neutralRow: row.lockNeutralRow,
        ),
    ];
  }

  @override
  Future<void> setLock(
    String chatId, {
    required bool locked,
    required int idleMinutes,
    required bool neutralRow,
    int? unlockedAtMs,
  }) async {
    final db = await _db();
    final allowed = sgChatLockIdleOptions.contains(idleMinutes)
        ? idleMinutes
        : 0;
    await (db.update(db.chats)..where((t) => t.id.equals(chatId))).write(
      ChatsCompanion(
        lockLight: Value(locked),
        lockIdleMinutes: Value(locked ? allowed : 0),
        lockNeutralRow: Value(locked && neutralRow),
        stateUpdatedAtMs: Value(clockMs()),
      ),
    );
  }

  @override
  Future<void> markChatUnlocked(String chatId, int nowMs) async {
    // Unlock time is kept in memory by the controller; the database stores
    // only the lock configuration. Nothing to persist here.
  }

  @override
  Future<List<SgSmartFolder>> listSmartFolders() async {
    final db = await _db();
    final rows = await (db.select(
      db.chatFolders,
    )..orderBy([(t) => OrderingTerm.asc(t.sortOrder)])).get();
    return <SgSmartFolder>[
      for (final row in rows)
        if (SgSmartRule.decode(row.smartRuleJson) != null)
          SgSmartFolder(
            id: row.id,
            name: row.name,
            icon: row.icon,
            color: row.color,
            sortOrder: row.sortOrder,
            rule: SgSmartRule.decode(row.smartRuleJson)!,
            pinnedToToday: row.pinnedToToday,
            createdAtMs: row.createdAtMs,
            updatedAtMs: row.updatedAtMs,
          ),
    ];
  }

  @override
  Future<void> saveSmartFolder(SgSmartFolder folder) async {
    final db = await _db();
    final existing = await (db.select(
      db.chatFolders,
    )..where((t) => t.id.equals(folder.id))).getSingleOrNull();
    if (existing == null) {
      await db.into(db.chatFolders).insert(
        ChatFoldersCompanion.insert(
          id: folder.id,
          name: folder.name,
          icon: folder.icon,
          color: folder.color,
          sortOrder: Value(folder.sortOrder),
          autoRule: const Value('manual'),
          smartRuleJson: Value(folder.rule.encode()),
          pinnedToToday: Value(folder.pinnedToToday),
          createdAtMs: folder.createdAtMs,
          updatedAtMs: folder.updatedAtMs,
        ),
      );
    } else {
      await (db.update(
        db.chatFolders,
      )..where((t) => t.id.equals(folder.id))).write(
        ChatFoldersCompanion(
          name: Value(folder.name),
          icon: Value(folder.icon),
          color: Value(folder.color),
          sortOrder: Value(folder.sortOrder),
          smartRuleJson: Value(folder.rule.encode()),
          pinnedToToday: Value(folder.pinnedToToday),
          updatedAtMs: Value(folder.updatedAtMs),
        ),
      );
    }
  }

  @override
  Future<void> deleteSmartFolder(String id) async {
    final db = await _db();
    await (db.delete(db.chatFolders)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<Map<String, int>> smartFolderCounts(
    List<SgSmartFolder> folders,
  ) async {
    if (folders.isEmpty) return <String, int>{};
    final db = await _db();
    final chats = await db.select(db.chats).get();
    final contacts = await db.select(db.contacts).get();
    final contactIds = contacts.map((row) => row.username).toSet();
    final links = await db.select(db.chatLabelLinks).get();
    final labelByChat = <String, List<String>>{};
    for (final link in links) {
      labelByChat.putIfAbsent(link.chatId, () => <String>[]).add(link.labelId);
    }
    final mentionRows = await (db.select(db.messages)..where(
          (t) =>
              t.direction.equals('incoming') &
              t.readAt.isNull() &
              t.body.contains('@'),
        ))
        .get();
    final mentionChats = mentionRows.map((row) => row.chatId).toSet();
    final facts = <SgSmartChatFacts>[
      for (final chat in chats)
        SgSmartChatFacts(
          chatId: chat.id,
          unread: chat.unreadCount > 0 || chat.markedUnread,
          mentions: mentionChats.contains(chat.id),
          isGroup: !contactIds.contains(chat.id),
          isPerson: contactIds.contains(chat.id),
          labelIds: labelByChat[chat.id] ?? const <String>[],
        ),
    ];
    return <String, int>{
      for (final folder in folders)
        folder.id: facts.where(folder.rule.matches).length,
    };
  }

  @override
  Future<String?> readSetting(String key) async {
    final db = await _db();
    final row = await (db.select(db.settingOverrides)..where(
          (t) =>
              t.scope.equals('global') &
              t.targetId.equals('global') &
              t.key.equals(key),
        ))
        .getSingleOrNull();
    return row?.value;
  }

  @override
  Future<void> writeSetting(String key, String value) async {
    final db = await _db();
    await db
        .into(db.settingOverrides)
        .insertOnConflictUpdate(
          SettingOverridesCompanion.insert(
            scope: 'global',
            targetId: 'global',
            key: key,
            value: value,
          ),
        );
  }

  @override
  Future<List<SgMentionReplyItem>> listMentionsReplies({
    required String username,
    required int nowMs,
  }) async {
    final db = await _db();
    final clean = username.trim();
    final rows = await (db.select(db.messages)
          ..where(
            (t) =>
                t.direction.equals('incoming') &
                t.hidden.equals(false) &
                t.readAt.isNull() &
                (t.replyToId.isNotNull() |
                    t.body.like('%@$clean%')),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
          ..limit(50))
        .get();
    if (rows.isEmpty) return const <SgMentionReplyItem>[];
    final titles = <String, String>{};
    for (final row in await db.select(db.chats).get()) {
      titles[row.id] = row.title ?? row.id;
    }
    return <SgMentionReplyItem>[
      for (final row in rows)
        SgMentionReplyItem(
          messageId: row.id,
          chatId: row.chatId,
          chatTitle: titles[row.chatId] ?? row.chatId,
          isMention: clean.isNotEmpty && row.body.contains('@$clean'),
          isReply: row.replyToId != null,
          body: row.body,
          createdAtMs: row.createdAt,
        ),
    ];
  }

  @override
  Future<void> markMentionsRead(Iterable<String> messageIds, int nowMs) async {
    final ids = messageIds.toList();
    if (ids.isEmpty) return;
    final db = await _db();
    await (db.update(db.messages)..where((t) => t.id.isIn(ids))).write(
      MessagesCompanion(readAt: Value(nowMs)),
    );
  }

  Future<int> _habitThreshold(SgDatabase db) async {
    final row = await (db.select(db.settingOverrides)..where(
          (t) =>
              t.scope.equals('global') &
              t.targetId.equals('global') &
              t.key.equals(SgChatManagementKeys.needsReplyHabits),
        ))
        .getSingleOrNull();
    return sgLearnedReplyDelayMs(sgDecodeHabits(row?.value));
  }

  @override
  Future<int> learnedReplyDelayMs() async {
    final db = await _db();
    return _habitThreshold(db);
  }

  @override
  Future<List<SgNeedsReplyItem>> listNeedsReply(int nowMs) async {
    final db = await _db();
    final threshold = await _habitThreshold(db);
    final rows = await (db.select(
      db.chats,
    )..where((t) => t.needsReply.equals(true))).get();
    final items = <SgNeedsReplyItem>[
      for (final row in rows)
        () {
          final since = row.needsReplyAtMs ?? row.lastMessageAtMs;
          final waited = nowMs > since ? nowMs - since : 0;
          return SgNeedsReplyItem(
            chatId: row.id,
            chatTitle: row.title ?? row.id,
            preview: row.lastPreview,
            lastMessageAtMs: since,
            waitedMs: waited,
            dueNow: waited >= threshold,
          );
        }(),
    ]..sort((a, b) => b.waitedMs.compareTo(a.waitedMs));
    return items;
  }

  @override
  Future<void> markNeedsReply(String chatId, bool needs, int nowMs) async {
    final db = await _db();
    final row = await (db.select(
      db.chats,
    )..where((t) => t.id.equals(chatId))).getSingleOrNull();
    if (row == null) return;
    if (needs) {
      await (db.update(db.chats)..where((t) => t.id.equals(chatId))).write(
        ChatsCompanion(
          needsReply: const Value(true),
          needsReplyAtMs: Value(row.needsReplyAtMs ?? nowMs),
        ),
      );
    } else {
      await (db.update(db.chats)..where((t) => t.id.equals(chatId))).write(
        const ChatsCompanion(
          needsReply: Value(false),
          needsReplyAtMs: Value(null),
        ),
      );
    }
  }

  @override
  Future<int> recordReply(String chatId, int nowMs) async {
    final db = await _db();
    final row = await (db.select(
      db.chats,
    )..where((t) => t.id.equals(chatId))).getSingleOrNull();
    if (row == null) return _habitThreshold(db);
    final since = row.needsReplyAtMs;
    final existing = await (db.select(db.settingOverrides)..where(
          (t) =>
              t.scope.equals('global') &
              t.targetId.equals('global') &
              t.key.equals(SgChatManagementKeys.needsReplyHabits),
        ))
        .getSingleOrNull();
    final samples = sgDecodeHabits(existing?.value);
    if (row.needsReply && since != null && nowMs > since) {
      samples.add(nowMs - since);
    }
    final value = sgEncodeHabits(samples.reversed);
    await writeSetting(SgChatManagementKeys.needsReplyHabits, value);
    await (db.update(db.chats)..where((t) => t.id.equals(chatId))).write(
      const ChatsCompanion(
        needsReply: Value(false),
        needsReplyAtMs: Value(null),
      ),
    );
    return sgLearnedReplyDelayMs(samples);
  }

  @override
  Future<SgChatBulkUndo> bulkApply(
    Iterable<String> chatIds,
    SgBulkAction action, {
    String? labelId,
    String? folderId,
    required int nowMs,
  }) async {
    final db = await _db();
    final ids = chatIds.toList();
    final previous = <String, SgChatBulkState>{};
    if (ids.isEmpty) {
      return SgChatBulkUndo(action: action, previous: previous);
    }
    await db.transaction(() async {
      final rows = await (db.select(
        db.chats,
      )..where((t) => t.id.isIn(ids))).get();
      final links = await (db.select(
        db.chatLabelLinks,
      )..where((t) => t.chatId.isIn(ids))).get();
      final labelsByChat = <String, List<String>>{};
      for (final link in links) {
        labelsByChat
            .putIfAbsent(link.chatId, () => <String>[])
            .add(link.labelId);
      }
      for (final row in rows) {
        previous[row.id] = SgChatBulkState(
          archived: row.archived,
          muteUntilMs: row.muteUntilMs,
          muteUntilRead: row.muteUntilRead,
          markedUnread: row.markedUnread,
          unreadCount: row.unreadCount,
          folderId: row.folderId,
          labelIds: labelsByChat[row.id] ?? const <String>[],
        );
        switch (action) {
          case SgBulkAction.archive:
            await (db.update(db.chats)..where((t) => t.id.equals(row.id)))
                .write(
                  ChatsCompanion(
                    archived: const Value(true),
                    stateUpdatedAtMs: Value(nowMs),
                  ),
                );
          case SgBulkAction.unarchive:
            await (db.update(db.chats)..where((t) => t.id.equals(row.id)))
                .write(
                  ChatsCompanion(
                    archived: const Value(false),
                    stateUpdatedAtMs: Value(nowMs),
                  ),
                );
          case SgBulkAction.mute:
            await (db.update(db.chats)..where((t) => t.id.equals(row.id)))
                .write(
                  ChatsCompanion(
                    muteUntilMs: const Value(-1),
                    muteUntilRead: const Value(false),
                    stateUpdatedAtMs: Value(nowMs),
                  ),
                );
          case SgBulkAction.unmute:
            await (db.update(db.chats)..where((t) => t.id.equals(row.id)))
                .write(
                  ChatsCompanion(
                    muteUntilMs: const Value(0),
                    muteUntilRead: const Value(false),
                    stateUpdatedAtMs: Value(nowMs),
                  ),
                );
          case SgBulkAction.markRead:
            await (db.update(db.chats)..where((t) => t.id.equals(row.id)))
                .write(
                  ChatsCompanion(
                    unreadCount: const Value(0),
                    markedUnread: const Value(false),
                    needsReply: const Value(false),
                    needsReplyAtMs: const Value(null),
                    stateUpdatedAtMs: Value(nowMs),
                  ),
                );
          case SgBulkAction.label:
            if (labelId != null && labelId.isNotEmpty) {
              await db.into(db.chatLabelLinks).insertOnConflictUpdate(
                ChatLabelLinksCompanion.insert(
                  labelId: labelId,
                  chatId: row.id,
                ),
              );
            }
          case SgBulkAction.moveFolder:
            await (db.update(db.chats)..where((t) => t.id.equals(row.id)))
                .write(
                  ChatsCompanion(
                    folderId: Value(folderId),
                    stateUpdatedAtMs: Value(nowMs),
                  ),
                );
        }
      }
    });
    return SgChatBulkUndo(action: action, previous: previous);
  }

  @override
  Future<void> undoBulk(SgChatBulkUndo undo, int nowMs) async {
    final db = await _db();
    await db.transaction(() async {
      for (final entry in undo.previous.entries) {
        await (db.update(db.chats)..where((t) => t.id.equals(entry.key)))
            .write(
              ChatsCompanion(
                archived: Value(entry.value.archived),
                muteUntilMs: Value(entry.value.muteUntilMs),
                muteUntilRead: Value(entry.value.muteUntilRead),
                markedUnread: Value(entry.value.markedUnread),
                unreadCount: Value(entry.value.unreadCount),
                folderId: Value(entry.value.folderId),
                stateUpdatedAtMs: Value(nowMs),
              ),
            );
        if (undo.action == SgBulkAction.label) {
          await (db.delete(
            db.chatLabelLinks,
          )..where((t) => t.chatId.equals(entry.key))).go();
          for (final labelId in entry.value.labelIds) {
            await db.into(db.chatLabelLinks).insertOnConflictUpdate(
              ChatLabelLinksCompanion.insert(
                labelId: labelId,
                chatId: entry.key,
              ),
            );
          }
        }
      }
    });
  }

  @override
  Future<List<SgCleanupSuggestion>> cleanupSuggestions({
    required int inactiveDays,
    required int maxMediaBytes,
    required int nowMs,
  }) async {
    final db = await _db();
    final out = <SgCleanupSuggestion>[];
    if (inactiveDays > 0) {
      final cutoff = nowMs - inactiveDays * 24 * 60 * 60 * 1000;
      final rows = await (db.select(db.chats)
            ..where((t) => t.archived.equals(false))
            ..orderBy([(t) => OrderingTerm.asc(t.lastMessageAtMs)]))
          .get();
      for (final row in rows) {
        final last = row.lastMessageAtMs > 0
            ? row.lastMessageAtMs
            : row.updatedAt;
        if (last < cutoff) {
          out.add(
            SgCleanupSuggestion(
              kind: 'chat',
              id: row.id,
              chatId: row.id,
              title: row.title ?? row.id,
              detailMs: last,
            ),
          );
        }
      }
    }
    final media = await (db.select(db.mediaAttachments)
          ..where((t) => t.sizeBytes.isBiggerOrEqualValue(maxMediaBytes))
          ..orderBy([(t) => OrderingTerm.desc(t.sizeBytes)]))
        .get();
    for (final row in media) {
      out.add(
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
    return out;
  }

  @override
  Future<SgCleanupUndo> autoArchiveInactive(int days, int nowMs) async {
    if (days <= 0) return const SgCleanupUndo();
    final db = await _db();
    final cutoff = nowMs - days * 24 * 60 * 60 * 1000;
    final ids = <String>[];
    await db.transaction(() async {
      final rows = await (db.select(
        db.chats,
      )..where((t) => t.archived.equals(false))).get();
      for (final row in rows) {
        final last = row.lastMessageAtMs > 0
            ? row.lastMessageAtMs
            : row.updatedAt;
        if (last < cutoff) {
          ids.add(row.id);
          await (db.update(db.chats)..where((t) => t.id.equals(row.id)))
              .write(
                ChatsCompanion(
                  archived: const Value(true),
                  stateUpdatedAtMs: Value(nowMs),
                ),
              );
        }
      }
    });
    return SgCleanupUndo(archivedChatIds: ids);
  }

  @override
  Future<SgCleanupUndo> clearLargeMedia(
    Iterable<String> mediaIds, {
    required int maxMediaBytes,
  }) async {
    final db = await _db();
    final ids = mediaIds.toList();
    final rows = await (db.select(db.mediaAttachments)..where(
          (t) => t.id.isIn(ids) & t.sizeBytes.isBiggerOrEqualValue(maxMediaBytes),
        ))
        .get();
    final cleared = <SgClearedMedia>[
      for (final row in rows)
        SgClearedMedia(
          id: row.id,
          chatId: row.chatId,
          messageId: row.messageId,
          kind: row.kind,
          name: row.name,
          path: row.path,
          sizeBytes: row.sizeBytes,
          durationMs: row.durationMs,
          createdAtMs: row.createdAtMs,
        ),
    ];
    if (cleared.isEmpty) return const SgCleanupUndo();
    await db.transaction(() async {
      await (db.delete(
        db.mediaAttachments,
      )..where((t) => t.id.isIn(cleared.map((row) => row.id).toList()))).go();
    });
    return SgCleanupUndo(clearedMedia: cleared);
  }

  @override
  Future<void> undoCleanup(SgCleanupUndo undo, int nowMs) async {
    final db = await _db();
    await db.transaction(() async {
      for (final id in undo.archivedChatIds) {
        await (db.update(db.chats)..where((t) => t.id.equals(id))).write(
          ChatsCompanion(
            archived: const Value(false),
            stateUpdatedAtMs: Value(nowMs),
          ),
        );
      }
      for (final row in undo.clearedMedia) {
        await db.into(db.mediaAttachments).insertOnConflictUpdate(
          MediaAttachmentsCompanion.insert(
            id: row.id,
            chatId: row.chatId,
            messageId: Value(row.messageId),
            kind: row.kind,
            name: row.name,
            path: Value(row.path),
            sizeBytes: Value(row.sizeBytes),
            durationMs: Value(row.durationMs),
            createdAtMs: row.createdAtMs,
          ),
        );
      }
    });
  }

  @override
  Future<void> close() async {
    final future = _dbFuture;
    if (future == null) return;
    _dbFuture = null;
    try {
      final db = await future;
      await db.close();
    } on Object {
      // Nothing to close when the database never opened.
    }
  }
}
