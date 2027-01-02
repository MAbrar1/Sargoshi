// @summary Spaces and audience list repository over the encrypted database: Space create, edit, reorder, delete, per-Space lock and notifications, multi-Space chat membership, unread counts and audience lists with members and usage flags.
// SG:SPC-01 — Spaces live in SQLCipher with folders, notification profile, lock and accent colour; a chat joins one or more Spaces through chat_spaces.
// SG:ORG-16 — audience lists with members and usage flags for last seen, Moments, calls, Status and Broadcast live in SQLCipher.
// SG:STE-31 — one chat can belong to one or more Spaces; setting memberships keeps the legacy primary Space column in step.
// SG:STE-32 — Spaces can be created, reordered, locked and given a notification profile.
// SG:STB-26 — audience list create, edit and usage flags.
import 'package:drift/drift.dart';

import 'sg_database.dart';
import 'sg_spaces_models.dart';

/// Spaces and audience list operations used by the chat list, Space editor,
/// Space switcher, chat info and audience lists manager.
abstract interface class SgSpacesBackend {
  Future<List<SgSpace>> listSpaces();
  Future<void> saveSpace(SgSpace space);
  Future<void> deleteSpace(String spaceId);
  Future<void> reorderSpaces(List<String> spaceIds, {required int nowMs});
  Future<Map<String, int>> spaceUnreadCounts();
  Future<List<String>> chatSpaces(String chatId);
  Future<void> setChatSpaces(
    String chatId,
    Set<String> spaceIds, {
    required int nowMs,
  });

  /// True when an incoming message in [chatId] may notify at [nowMs].
  /// SG:SPC-01 STE-32
  Future<bool> chatAllowsNotification(String chatId, {required int nowMs});

  Future<List<SgAudienceList>> listAudienceLists();
  Future<void> saveAudienceList(SgAudienceList list);
  Future<void> deleteAudienceList(String listId);
  Future<void> setAudienceListMembers(
    String listId,
    Set<String> usernames, {
    required int nowMs,
  });
  Future<List<String>> audiencePeople();
  Future<void> close();
}

class SgSpacesRepository implements SgSpacesBackend {
  SgSpacesRepository({
    required this.openDatabase,
    int Function()? clockMs,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final Future<SgDatabase> Function() openDatabase;
  final int Function() clockMs;
  Future<SgDatabase>? _dbFuture;

  Future<SgDatabase> _db() => _dbFuture ??= openDatabase();

  SgSpace _spaceFromRow(Space row) => SgSpace(
    id: row.id,
    name: row.name,
    icon: row.icon,
    color: row.color,
    sortOrder: row.sortOrder,
    builtin: row.builtin,
    locked: row.locked,
    notifyProfile: SgSpaceNotifyProfileWire.fromWire(row.notifyProfile),
    quietStartMin: row.quietStartMin,
    quietEndMin: row.quietEndMin,
    createdAtMs: row.createdAtMs,
    updatedAtMs: row.updatedAtMs,
  );

  /// Inserts the built-in Personal Space when an install has none yet.
  /// SG:SPC-01 STE-32
  Future<void> _ensurePersonal(SgDatabase db) async {
    final existing = await (db.select(
      db.spaces,
    )..where((t) => t.id.equals(sgPersonalSpaceId))).getSingleOrNull();
    if (existing != null) return;
    final nowMs = clockMs();
    await db
        .into(db.spaces)
        .insert(
          SpacesCompanion.insert(
            id: sgPersonalSpaceId,
            name: 'Personal',
            icon: 'user-circle',
            color: 'accent',
            sortOrder: const Value(0),
            builtin: const Value(true),
            createdAtMs: nowMs,
            updatedAtMs: nowMs,
          ),
          mode: InsertMode.insertOrIgnore,
        );
    final linked = <String, Set<String>>{};
    for (final link in await db.select(db.chatSpaces).get()) {
      linked.putIfAbsent(link.chatId, () => <String>{}).add(link.spaceId);
    }
    final chats = await db.select(db.chats).get();
    for (final chat in chats) {
      final memberships = linked[chat.id];
      if (chat.spaceId != sgPersonalSpaceId ||
          (memberships?.contains(sgPersonalSpaceId) ?? false)) {
        continue;
      }
      await db
          .into(db.chatSpaces)
          .insert(
            ChatSpacesCompanion.insert(
              chatId: chat.id,
              spaceId: sgPersonalSpaceId,
              assignedAtMs: nowMs,
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }
  }

  @override
  Future<List<SgSpace>> listSpaces() async {
    final db = await _db();
    await _ensurePersonal(db);
    final rows = await (db.select(db.spaces)..orderBy([
          (t) => OrderingTerm.asc(t.sortOrder),
          (t) => OrderingTerm.asc(t.createdAtMs),
          (t) => OrderingTerm.asc(t.id),
        ]))
        .get();
    return rows.map(_spaceFromRow).toList(growable: false);
  }

  @override
  Future<void> saveSpace(SgSpace space) async {
    final db = await _db();
    await db
        .into(db.spaces)
        .insertOnConflictUpdate(
          SpacesCompanion.insert(
            id: space.id,
            name: space.name,
            icon: space.icon,
            color: space.color,
            sortOrder: Value(space.sortOrder),
            builtin: Value(space.builtin),
            locked: Value(space.locked),
            notifyProfile: Value(space.notifyProfile.wireValue),
            quietStartMin: Value(space.quietStartMin),
            quietEndMin: Value(space.quietEndMin),
            createdAtMs: space.createdAtMs,
            updatedAtMs: space.updatedAtMs,
          ),
        );
  }

  /// Removes a Space and its chat links. The built-in Personal Space is kept
  /// and chats that belong to no other Space move back to Personal.
  /// SG:SPC-01 STE-32
  @override
  Future<void> deleteSpace(String spaceId) async {
    final db = await _db();
    await _ensurePersonal(db);
    final row = await (db.select(
      db.spaces,
    )..where((t) => t.id.equals(spaceId))).getSingleOrNull();
    if (row == null || row.builtin || spaceId == sgPersonalSpaceId) return;
    final nowMs = clockMs();
    await db.transaction(() async {
      final links = await (db.select(
        db.chatSpaces,
      )..where((t) => t.spaceId.equals(spaceId))).get();
      final moved = <String>{};
      for (final link in links) {
        moved.add(link.chatId);
        final others = await (db.select(db.chatSpaces)..where(
              (t) =>
                  t.chatId.equals(link.chatId) &
                  t.spaceId.isNotValue(spaceId),
            )).get();
        if (others.isEmpty) {
          await db
              .into(db.chatSpaces)
              .insert(
                ChatSpacesCompanion.insert(
                  chatId: link.chatId,
                  spaceId: sgPersonalSpaceId,
                  assignedAtMs: nowMs,
                ),
                mode: InsertMode.insertOrIgnore,
              );
          await (db.update(
            db.chats,
          )..where((t) => t.id.equals(link.chatId))).write(
            const ChatsCompanion(spaceId: Value(sgPersonalSpaceId)),
          );
        } else {
          await (db.update(db.chats)
                ..where((t) => t.id.equals(link.chatId)))
              .write(ChatsCompanion(spaceId: Value(others.first.spaceId)));
        }
      }
      // Legacy chats can point at the Space without a chat_spaces row. Move
      // them to Personal so no chat is left invisible after the delete.
      final legacy = await (db.select(db.chats)
            ..where((t) => t.spaceId.equals(spaceId)))
          .get();
      for (final chat in legacy) {
        if (moved.contains(chat.id)) continue;
        await db
            .into(db.chatSpaces)
            .insert(
              ChatSpacesCompanion.insert(
                chatId: chat.id,
                spaceId: sgPersonalSpaceId,
                assignedAtMs: nowMs,
              ),
              mode: InsertMode.insertOrIgnore,
            );
        await (db.update(
          db.chats,
        )..where((t) => t.id.equals(chat.id))).write(
          const ChatsCompanion(spaceId: Value(sgPersonalSpaceId)),
        );
      }
      await (db.delete(
        db.chatSpaces,
      )..where((t) => t.spaceId.equals(spaceId))).go();
      await (db.delete(db.spaces)..where((t) => t.id.equals(spaceId))).go();
    });
  }

  @override
  Future<void> reorderSpaces(List<String> spaceIds, {required int nowMs}) async {
    final db = await _db();
    await db.transaction(() async {
      for (var index = 0; index < spaceIds.length; index++) {
        await (db.update(
          db.spaces,
        )..where((t) => t.id.equals(spaceIds[index]))).write(
          SpacesCompanion(
            sortOrder: Value(index),
            updatedAtMs: Value(nowMs),
          ),
        );
      }
    });
  }

  /// Unread chats per Space: a chat counts in every Space it belongs to.
  /// SG:SPC-01 CMP-33
  @override
  Future<Map<String, int>> spaceUnreadCounts() async {
    final db = await _db();
    final spaces = await listSpaces();
    final chats = await (db.select(
      db.chats,
    )..where((t) => t.archived.equals(false))).get();
    final links = await db.select(db.chatSpaces).get();
    final bySpace = <String, Set<String>>{};
    for (final link in links) {
      bySpace.putIfAbsent(link.spaceId, () => <String>{}).add(link.chatId);
    }
    final counts = <String, int>{};
    for (final space in spaces) {
      final members = <String>{
        ...?bySpace[space.id],
        for (final chat in chats)
          if (chat.spaceId == space.id) chat.id,
      };
      var count = 0;
      for (final chat in chats) {
        if (!members.contains(chat.id)) continue;
        if (chat.unreadCount > 0 || chat.markedUnread) count++;
      }
      counts[space.id] = count;
    }
    return counts;
  }

  /// Spaces of one chat. Chats written before multi-Space membership fall
  /// back to their legacy primary Space. SG:SPC-01 STE-31
  @override
  Future<List<String>> chatSpaces(String chatId) async {
    final db = await _db();
    final links = await (db.select(
      db.chatSpaces,
    )..where((t) => t.chatId.equals(chatId))).get();
    if (links.isNotEmpty) {
      return links.map((row) => row.spaceId).toSet().toList(growable: false);
    }
    final chat = await (db.select(
      db.chats,
    )..where((t) => t.id.equals(chatId))).getSingleOrNull();
    return <String>[chat?.spaceId ?? sgPersonalSpaceId];
  }

  /// Replaces the Spaces of one chat. A chat always keeps at least one Space;
  /// the first id becomes the legacy primary Space column. SG:STE-31 SPC-01
  @override
  Future<void> setChatSpaces(
    String chatId,
    Set<String> spaceIds, {
    required int nowMs,
  }) async {
    final db = await _db();
    await _ensurePersonal(db);
    final chat = await (db.select(
      db.chats,
    )..where((t) => t.id.equals(chatId))).getSingleOrNull();
    if (chat == null) return;
    final spaces = await listSpaces();
    final chosen = spaces
        .where((space) => spaceIds.contains(space.id))
        .map((space) => space.id)
        .toList(growable: false);
    final finalIds = chosen.isEmpty ? <String>[sgPersonalSpaceId] : chosen;
    await db.transaction(() async {
      await (db.delete(
        db.chatSpaces,
      )..where((t) => t.chatId.equals(chatId))).go();
      for (final spaceId in finalIds) {
        await db
            .into(db.chatSpaces)
            .insert(
              ChatSpacesCompanion.insert(
                chatId: chatId,
                spaceId: spaceId,
                assignedAtMs: nowMs,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
      await (db.update(db.chats)..where((t) => t.id.equals(chatId))).write(
        ChatsCompanion(spaceId: Value(finalIds.first)),
      );
    });
  }

  SgAudienceList _audienceFromRow(
    AudienceList row,
    List<String> members,
  ) => SgAudienceList(
    id: row.id,
    name: row.name,
    color: row.color,
    useLastSeen: row.useLastSeen,
    useMoments: row.useMoments,
    useCalls: row.useCalls,
    useStatus: row.useStatus,
    useBroadcast: row.useBroadcast,
    members: members,
    createdAtMs: row.createdAtMs,
    updatedAtMs: row.updatedAtMs,
  );

  @override
  Future<List<SgAudienceList>> listAudienceLists() async {
    final db = await _db();
    final rows = await (db.select(db.audienceLists)..orderBy([
          (t) => OrderingTerm.asc(t.createdAtMs),
          (t) => OrderingTerm.asc(t.id),
        ]))
        .get();
    if (rows.isEmpty) return const <SgAudienceList>[];
    final memberRows = await (db.select(db.audienceListMembers)
          ..orderBy([
            (t) => OrderingTerm.asc(t.listId),
            (t) => OrderingTerm.asc(t.addedAtMs),
            (t) => OrderingTerm.asc(t.username),
          ]))
        .get();
    final byList = <String, List<String>>{};
    for (final member in memberRows) {
      byList.putIfAbsent(member.listId, () => <String>[]).add(member.username);
    }
    return rows
        .map((row) => _audienceFromRow(row, byList[row.id] ?? const <String>[]))
        .toList(growable: false);
  }

  @override
  Future<void> saveAudienceList(SgAudienceList list) async {
    final db = await _db();
    await db
        .into(db.audienceLists)
        .insertOnConflictUpdate(
          AudienceListsCompanion.insert(
            id: list.id,
            name: list.name,
            color: list.color,
            useLastSeen: Value(list.useLastSeen),
            useMoments: Value(list.useMoments),
            useCalls: Value(list.useCalls),
            useStatus: Value(list.useStatus),
            useBroadcast: Value(list.useBroadcast),
            createdAtMs: list.createdAtMs,
            updatedAtMs: list.updatedAtMs,
          ),
        );
  }

  @override
  Future<void> deleteAudienceList(String listId) async {
    final db = await _db();
    await db.transaction(() async {
      await (db.delete(
        db.audienceListMembers,
      )..where((t) => t.listId.equals(listId))).go();
      await (db.delete(
        db.statusAudienceLists,
      )..where((t) => t.listId.equals(listId))).go();
      await (db.delete(
        db.audienceLists,
      )..where((t) => t.id.equals(listId))).go();
    });
  }

  @override
  Future<void> setAudienceListMembers(
    String listId,
    Set<String> usernames, {
    required int nowMs,
  }) async {
    final db = await _db();
    final clean = usernames
        .map((name) => name.trim().toLowerCase())
        .where((name) => name.isNotEmpty)
        .toSet();
    await db.transaction(() async {
      await (db.delete(
        db.audienceListMembers,
      )..where((t) => t.listId.equals(listId))).go();
      for (final username in clean) {
        await db
            .into(db.audienceListMembers)
            .insert(
              AudienceListMembersCompanion.insert(
                listId: listId,
                username: username,
                addedAtMs: nowMs,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
    });
  }

  /// Delivery check for one chat: an incoming message notifies when at least
  /// one Space of the chat is not muted at [nowMs]. A chat with no Space falls
  /// back to its legacy primary Space, then Personal. SG:SPC-01 STE-32
  @override
  Future<bool> chatAllowsNotification(
    String chatId, {
    required int nowMs,
  }) async {
    final db = await _db();
    final links = await (db.select(
      db.chatSpaces,
    )..where((t) => t.chatId.equals(chatId))).get();
    final spaceIds = links.isNotEmpty
        ? links.map((link) => link.spaceId).toSet()
        : <String>{
            (await (db.select(
                      db.chats,
                    )..where((t) => t.id.equals(chatId))).getSingleOrNull())
                    ?.spaceId ??
                sgPersonalSpaceId,
          };
    if (spaceIds.isEmpty) return true;
    final rows = await (db.select(
      db.spaces,
    )..where((t) => t.id.isIn(spaceIds))).get();
    final spaces = rows.map(_spaceFromRow).toList(growable: false);
    if (spaces.isEmpty) return true;
    return sgSpacesAllowNotification(spaces, nowMs);
  }

  /// Saved contacts shown in the audience People list; no address book or
  /// network read happens here. SG:CMP-41
  @override
  Future<List<String>> audiencePeople() async {
    final db = await _db();
    final rows = await (db.select(db.contacts)..orderBy([
          (t) => OrderingTerm.asc(t.displayName),
          (t) => OrderingTerm.asc(t.username),
        ]))
        .get();
    return rows.map((row) => row.username).toList(growable: false);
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
