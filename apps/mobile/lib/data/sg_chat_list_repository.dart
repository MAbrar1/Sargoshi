// @summary Chat list repository over the encrypted database: cursor-paged chats, pin, mute, archive, unread, folders, Spaces, unread counts and density.
// SG:PRF-04 — the chat list is cursor-paged from SQLCipher; pinned chats stay on top.
// SG:ORG-01 — pin up to five chats, reorder pins, mute presets with until-I-read, archive and mention unarchive.
// SG:ORG-02 — folder create, reorder, delete, auto-rules and unread counts per folder.
// SG:ORG-07 — mark chat as unread, mark read and label colour for the unread dot.
// SG:ORG-13 — per-Space density stored in the encrypted database.
import 'package:drift/drift.dart';

import 'sg_chat_list_models.dart';
import 'sg_database.dart';

/// Chat list operations used by the chat list, folders and archived screens.
abstract interface class SgChatListBackend {
  Future<SgChatPage> loadChats(
    SgChatListFilter filter, {
    SgChatCursor? cursor,
    int limit,
  });
  Future<List<SgChatFolder>> listFolders({String spaceId});
  Future<void> saveFolder(SgChatFolder folder);
  Future<void> deleteFolder(String folderId);
  Future<void> reorderFolders(List<String> folderIds, {required int nowMs});
  Future<Map<String, int>> folderUnreadCounts({String spaceId});
  Future<void> pinChat(String chatId, {required int nowMs});
  Future<void> unpinChat(String chatId);
  Future<void> reorderPins(List<String> chatIds);
  Future<void> muteChat(String chatId, SgMuteChoice choice, {required int nowMs});
  Future<void> archiveChat(String chatId, bool archived, {required int nowMs});
  Future<void> markUnread(String chatId, {required bool unread});
  Future<void> markRead(String chatId);
  Future<void> assignFolder(String chatId, String? folderId);
  Future<void> setLabelColor(String chatId, String? colorId);
  Future<SgChatDensity?> readSpaceDensity(String spaceId);
  Future<void> writeSpaceDensity(
    String spaceId,
    SgChatDensity density, {
    required int nowMs,
  });
  Future<void> close();
}

class SgChatListRepository implements SgChatListBackend {
  SgChatListRepository({
    required this.openDatabase,
    int Function()? clockMs,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final Future<SgDatabase> Function() openDatabase;
  final int Function() clockMs;
  Future<SgDatabase>? _dbFuture;

  Future<SgDatabase> _db() => _dbFuture ??= openDatabase();

  SgChatSummary _fromRow(
    Chat row, {
    List<String> labelColors = const <String>[],
  }) => SgChatSummary(
    chatId: row.id,
    title: row.title,
    lastPreview: row.lastPreview,
    lastMessageAtMs: row.lastMessageAtMs,
    updatedAtMs: row.updatedAt,
    pinnedAtMs: row.pinnedAt,
    pinOrder: row.pinOrder,
    muteUntilMs: row.muteUntilMs,
    muteUntilRead: row.muteUntilRead,
    archived: row.archived,
    markedUnread: row.markedUnread,
    unreadCount: row.unreadCount,
    labelColor: row.labelColor,
    folderId: row.folderId,
    spaceId: row.spaceId,
    forwardBlocked: row.forwardBlocked,
    labelColors: labelColors,
  );

  /// Marks chats that have a saved encrypted draft. SG:MSG-05
  Future<List<SgChatSummary>> _withDrafts(List<SgChatSummary> chats) async {
    if (chats.isEmpty) return chats;
    final db = await _db();
    final journals = await db.select(db.composerJournals).get();
    final drafts = <String>{
      for (final journal in journals)
        if (journal.body.trim().isNotEmpty) journal.chatId,
    };
    if (drafts.isEmpty) return chats;
    return chats
        .map((chat) => drafts.contains(chat.chatId)
            ? chat.copyWith(hasDraft: true)
            : chat)
        .toList(growable: false);
  }

  /// Loads label colour ids per chat for the visible page. SG:ORG-08
  Future<Map<String, List<String>>> _labelColorsFor(
    SgDatabase db,
    Iterable<String> chatIds,
  ) async {
    final ids = chatIds.toSet();
    if (ids.isEmpty) return const <String, List<String>>{};
    final links = await db.select(db.chatLabelLinks).get();
    final labels = await db.select(db.chatLabels).get();
    final colorById = <String, String>{
      for (final label in labels) label.id: label.color,
    };
    final result = <String, List<String>>{};
    for (final link in links) {
      if (!ids.contains(link.chatId)) continue;
      final color = colorById[link.labelId];
      if (color != null) {
        result.putIfAbsent(link.chatId, () => <String>[]).add(color);
      }
    }
    return result;
  }

  SgChatFolder _folderFromRow(ChatFolder row) => SgChatFolder(
    id: row.id,
    name: row.name,
    icon: row.icon,
    color: row.color,
    sortOrder: row.sortOrder,
    rule: SgFolderRuleWire.fromWire(row.autoRule),
    spaceId: row.spaceId,
    createdAtMs: row.createdAtMs,
    updatedAtMs: row.updatedAtMs,
  );

  Expression<bool> _unreadClause($ChatsTable t) =>
      t.unreadCount.isBiggerThanValue(0) | t.markedUnread.equals(true);

  Expression<bool> _mutedClause($ChatsTable t, int nowMs) =>
      t.muteUntilRead.equals(true) |
      t.muteUntilMs.isSmallerThanValue(0) |
      t.muteUntilMs.isBiggerThanValue(nowMs);

  Expression<bool> _filterClause(
    $ChatsTable t,
    SgChatListFilter filter, {
    required int nowMs,
  }) {
    var clause =
        t.archived.equals(filter.archived) & t.spaceId.equals(filter.spaceId);
    if (filter.unreadOnly) {
      clause = clause & _unreadClause(t);
    }
    final folderId = filter.folderId;
    final rule = filter.folderRule;
    if (folderId != null && rule != null) {
      clause = switch (rule) {
        SgFolderRule.manual => clause & t.folderId.equals(folderId),
        SgFolderRule.unread => clause & _unreadClause(t),
        SgFolderRule.muted => clause & _mutedClause(t, nowMs),
        SgFolderRule.pinned => clause & t.pinnedAt.isNotNull(),
      };
    }
    return clause;
  }

  @override
  Future<SgChatPage> loadChats(
    SgChatListFilter filter, {
    SgChatCursor? cursor,
    int limit = sgChatPageSize,
  }) async {
    final db = await _db();
    final nowMs = clockMs();
    final pinnedQuery = db.select(db.chats)
      ..where(
        (t) =>
            _filterClause(t, filter, nowMs: nowMs) & t.pinnedAt.isNotNull(),
      )
      ..orderBy([
        (t) => OrderingTerm.asc(t.pinOrder),
        (t) => OrderingTerm.desc(t.updatedAt),
        (t) => OrderingTerm.asc(t.id),
      ])
      ..limit(sgPinLimit);
    final pinnedRows = await pinnedQuery.get();
    final pinnedColors = await _labelColorsFor(
      db,
      pinnedRows.map((row) => row.id),
    );
    final pinned = await _withDrafts(
      pinnedRows
          .map(
            (row) => _fromRow(
              row,
              labelColors: pinnedColors[row.id] ?? const <String>[],
            ),
          )
          .toList(growable: false),
    );
    if (filter.folderId != null &&
        filter.folderRule == SgFolderRule.pinned) {
      return SgChatPage(pinned: pinned);
    }
    final unpinnedQuery = db.select(db.chats)
      ..where((t) {
        var clause =
            _filterClause(t, filter, nowMs: nowMs) & t.pinnedAt.isNull();
        if (cursor != null) {
          clause =
              clause &
              (t.updatedAt.isSmallerThanValue(cursor.updatedAtMs) |
                  (t.updatedAt.equals(cursor.updatedAtMs) &
                      t.id.isBiggerThanValue(cursor.chatId)));
        }
        return clause;
      })
      ..orderBy([
        (t) => OrderingTerm.desc(t.updatedAt),
        (t) => OrderingTerm.asc(t.id),
      ])
      ..limit(limit + 1);
    final rows = await unpinnedQuery.get();
    final hasMore = rows.length > limit;
    final pageRows = hasMore ? rows.sublist(0, limit) : rows;
    final pageColors = await _labelColorsFor(
      db,
      pageRows.map((row) => row.id),
    );
    final items = await _withDrafts(
      pageRows
          .map(
            (row) => _fromRow(
              row,
              labelColors: pageColors[row.id] ?? const <String>[],
            ),
          )
          .toList(growable: false),
    );
    final last = items.isEmpty ? null : items.last;
    return SgChatPage(
      pinned: pinned,
      items: items,
      hasMore: hasMore,
      nextCursor: hasMore && last != null
          ? SgChatCursor(updatedAtMs: last.updatedAtMs, chatId: last.chatId)
          : null,
    );
  }

  @override
  Future<List<SgChatFolder>> listFolders({
    String spaceId = sgDefaultSpaceId,
  }) async {
    final db = await _db();
    final rows = await (db.select(db.chatFolders)
          ..where((t) => t.spaceId.equals(spaceId))
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.createdAtMs),
          ]))
        .get();
    return rows.map(_folderFromRow).toList(growable: false);
  }

  @override
  Future<void> saveFolder(SgChatFolder folder) async {
    final db = await _db();
    await db
        .into(db.chatFolders)
        .insertOnConflictUpdate(
          ChatFoldersCompanion.insert(
            id: folder.id,
            name: folder.name,
            icon: folder.icon,
            color: folder.color,
            sortOrder: Value(folder.sortOrder),
            autoRule: Value(folder.rule.wireValue),
            spaceId: Value(folder.spaceId),
            createdAtMs: folder.createdAtMs,
            updatedAtMs: folder.updatedAtMs,
          ),
        );
  }

  @override
  Future<void> deleteFolder(String folderId) async {
    final db = await _db();
    await db.transaction(() async {
      await (db.update(db.chats)..where((t) => t.folderId.equals(folderId)))
          .write(const ChatsCompanion(folderId: Value(null)));
      await (db.delete(
        db.chatFolders,
      )..where((t) => t.id.equals(folderId))).go();
    });
  }

  @override
  Future<void> reorderFolders(
    List<String> folderIds, {
    required int nowMs,
  }) async {
    final db = await _db();
    await db.transaction(() async {
      for (var index = 0; index < folderIds.length; index++) {
        await (db.update(
          db.chatFolders,
        )..where((t) => t.id.equals(folderIds[index]))).write(
          ChatFoldersCompanion(
            sortOrder: Value(index),
            updatedAtMs: Value(nowMs),
          ),
        );
      }
    });
  }

  @override
  Future<Map<String, int>> folderUnreadCounts({
    String spaceId = sgDefaultSpaceId,
  }) async {
    final db = await _db();
    final folders = await listFolders(spaceId: spaceId);
    if (folders.isEmpty) return const <String, int>{};
    final chats = await (db.select(
      db.chats,
    )..where((t) => t.archived.equals(false) & t.spaceId.equals(spaceId)))
        .get();
    final summaries = chats.map(_fromRow).toList(growable: false);
    final nowMs = clockMs();
    final counts = <String, int>{};
    for (final folder in folders) {
      var count = 0;
      for (final chat in summaries) {
        if (!chat.isUnread) continue;
        if (sgFolderMatches(
          folder.rule,
          chat,
          nowMs: nowMs,
          folderId: folder.id,
        )) {
          count++;
        }
      }
      counts[folder.id] = count;
    }
    return counts;
  }

  @override
  Future<void> pinChat(String chatId, {required int nowMs}) async {
    final db = await _db();
    await db.transaction(() async {
      final pinned = await (db.select(
        db.chats,
      )..where((t) => t.pinnedAt.isNotNull())).get();
      if (pinned.any((row) => row.id == chatId)) return;
      if (pinned.length >= sgPinLimit) {
        throw StateError('Pin limit reached');
      }
      var nextOrder = 0;
      for (final row in pinned) {
        if (row.pinOrder >= nextOrder) nextOrder = row.pinOrder + 1;
      }
      await (db.update(db.chats)..where((t) => t.id.equals(chatId))).write(
        ChatsCompanion(
          pinnedAt: Value(nowMs),
          pinOrder: Value(nextOrder),
          stateUpdatedAtMs: Value(nowMs),
        ),
      );
    });
  }

  @override
  Future<void> unpinChat(String chatId) async {
    final db = await _db();
    final nowMs = clockMs();
    await (db.update(db.chats)..where((t) => t.id.equals(chatId))).write(
      ChatsCompanion(
        pinnedAt: const Value(null),
        pinOrder: const Value(0),
        stateUpdatedAtMs: Value(nowMs),
      ),
    );
  }

  @override
  Future<void> reorderPins(List<String> chatIds) async {
    final db = await _db();
    final nowMs = clockMs();
    await db.transaction(() async {
      for (var index = 0; index < chatIds.length; index++) {
        await (db.update(
          db.chats,
        )..where((t) => t.id.equals(chatIds[index]))).write(
          ChatsCompanion(
            pinOrder: Value(index),
            stateUpdatedAtMs: Value(nowMs),
          ),
        );
      }
    });
  }

  @override
  Future<void> muteChat(
    String chatId,
    SgMuteChoice choice, {
    required int nowMs,
  }) async {
    final db = await _db();
    final state = sgMuteStateFor(choice, nowMs: nowMs);
    await (db.update(db.chats)..where((t) => t.id.equals(chatId))).write(
      ChatsCompanion(
        muteUntilMs: Value(state.muteUntilMs),
        muteUntilRead: Value(state.muteUntilRead),
        stateUpdatedAtMs: Value(nowMs),
      ),
    );
  }

  @override
  Future<void> archiveChat(
    String chatId,
    bool archived, {
    required int nowMs,
  }) async {
    final db = await _db();
    await (db.update(db.chats)..where((t) => t.id.equals(chatId))).write(
      ChatsCompanion(
        archived: Value(archived),
        updatedAt: Value(nowMs),
        stateUpdatedAtMs: Value(nowMs),
      ),
    );
  }

  @override
  Future<void> markUnread(String chatId, {required bool unread}) async {
    final db = await _db();
    await (db.update(db.chats)..where((t) => t.id.equals(chatId))).write(
      ChatsCompanion(
        markedUnread: Value(unread),
        stateUpdatedAtMs: Value(clockMs()),
      ),
    );
  }

  @override
  Future<void> markRead(String chatId) async {
    final db = await _db();
    await (db.update(db.chats)..where((t) => t.id.equals(chatId))).write(
      ChatsCompanion(
        unreadCount: const Value(0),
        markedUnread: const Value(false),
        muteUntilRead: const Value(false),
        stateUpdatedAtMs: Value(clockMs()),
      ),
    );
  }

  @override
  Future<void> assignFolder(String chatId, String? folderId) async {
    final db = await _db();
    await (db.update(db.chats)..where((t) => t.id.equals(chatId))).write(
      ChatsCompanion(folderId: Value(folderId)),
    );
  }

  @override
  Future<void> setLabelColor(String chatId, String? colorId) async {
    final db = await _db();
    await (db.update(db.chats)..where((t) => t.id.equals(chatId))).write(
      ChatsCompanion(labelColor: Value(colorId)),
    );
  }

  @override
  Future<SgChatDensity?> readSpaceDensity(String spaceId) async {
    final db = await _db();
    final row = await (db.select(
      db.spacePrefs,
    )..where((t) => t.spaceId.equals(spaceId))).getSingleOrNull();
    if (row == null) return null;
    return SgChatDensityWire.fromWire(row.density);
  }

  @override
  Future<void> writeSpaceDensity(
    String spaceId,
    SgChatDensity density, {
    required int nowMs,
  }) async {
    final db = await _db();
    await db
        .into(db.spacePrefs)
        .insertOnConflictUpdate(
          SpacePrefsCompanion.insert(
            spaceId: spaceId,
            density: density.wireValue,
            updatedAtMs: nowMs,
          ),
        );
  }

  @override
  Future<void> close() async {
    final future = _dbFuture;
    if (future == null) return;
    try {
      final db = await future;
      await db.close();
    } on Object {
      // Nothing to close when the database never opened.
    }
  }
}
