// @summary Organisation repository over the encrypted database: stars, pins, labels, Saved Messages, media attachments, personas, burner caches and expiry archiving.
// SG:ORG-03 — star and unstar messages; the Starred view lists them grouped by chat and day.
// SG:ORG-04 — Saved Messages items keep text, voice and file entries with tags and media rows.
// SG:ORG-06 — several pinned messages per chat, newest first.
// SG:ORG-08 — many colour labels per chat stored in chat_label_links.
// SG:PER-01 STA-06 — persona create, edit, delete and per-chat assignment.
// SG:PER-02 STA-05 — burner caches, one-time extend state and chat archiving on expiry.
// SG:SCR-032 — per-chat media attachment listing for the gallery.
import 'package:drift/drift.dart';

import 'sg_database.dart';
import 'sg_organisation.dart';

/// Per-chat organisation state loaded by the chat controller. SG:ORG-03 ORG-06 ORG-08 PER-01
class SgChatOrganisationState {
  const SgChatOrganisationState({
    this.personas = const <SgPersona>[],
    this.persona,
    this.pinned = const <SgPinnedMessage>[],
    this.starredIds = const <String>{},
    this.labels = const <SgChatLabel>[],
    this.chatLabelIds = const <String>{},
  });

  final List<SgPersona> personas;
  final SgPersona? persona;
  final List<SgPinnedMessage> pinned;
  final Set<String> starredIds;
  final List<SgChatLabel> labels;
  final Set<String> chatLabelIds;
}

/// Data shown on the chat info screen (SCR-031). SG:SCR-031
class SgChatInfoData {
  const SgChatInfoData({
    required this.chatId,
    required this.title,
    this.persona,
    this.labels = const <SgChatLabel>[],
    this.pinned = const <SgPinnedMessage>[],
    this.mediaCount = 0,
    this.starredCount = 0,
  });

  final String chatId;
  final String title;
  final SgPersona? persona;
  final List<SgChatLabel> labels;
  final List<SgPinnedMessage> pinned;
  final int mediaCount;
  final int starredCount;

  String get displayTitle => title.trim().isEmpty ? chatId : title.trim();
}

/// Organisation operations used by chat, starred, saved, persona and info screens.
abstract interface class SgOrganisationBackend {
  Future<SgChatOrganisationState> loadChatOrganisation(String chatId);
  Future<List<SgStarredItem>> listStarred();
  Future<void> starMessage({
    required String messageId,
    required String chatId,
    required int nowMs,
  });
  Future<void> unstarMessage(String messageId);
  Future<void> unstarMessages(Iterable<String> messageIds);
  Future<List<SgPinnedMessage>> listPinned(String chatId);
  Future<void> pinMessage({
    required String messageId,
    required String chatId,
    required int nowMs,
  });
  Future<void> unpinMessage(String messageId);

  Future<List<SgChatLabel>> listLabels();
  Future<void> saveLabel(SgChatLabel label);
  Future<void> deleteLabel(String labelId);
  Future<void> setChatLabels(String chatId, Set<String> labelIds);

  Future<List<SgPersona>> listPersonas();
  Future<void> savePersona(SgPersona persona);
  Future<void> deletePersona(String personaId);
  Future<void> assignPersona(String chatId, String? personaId, {required int nowMs});

  Future<List<SgSavedItem>> listSaved();
  Future<SgSavedItem> saveSavedItem({
    required String body,
    required SgSavedKind kind,
    String? attachmentName,
    String? attachmentPath,
    int? durationMs,
    required int nowMs,
  });
  Future<void> deleteSavedItem(String id);
  Future<void> setSavedTags(String itemId, List<String> tags);

  Future<List<SgMediaItem>> listMedia(String chatId);

  Future<List<SgBurnerUsername>> listBurners();
  Future<void> saveBurner(SgBurnerUsername burner);
  Future<int> expireBurnerChats(int nowMs);
  Future<void> setChatBurner(String chatId, String? username);

  Future<SgChatInfoData> chatInfo(String chatId);
  Future<void> close();
}

class SgOrganisationRepository implements SgOrganisationBackend {
  SgOrganisationRepository({
    required this.openDatabase,
    int Function()? clockMs,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final Future<SgDatabase> Function() openDatabase;
  final int Function() clockMs;
  Future<SgDatabase>? _dbFuture;
  int _savedSeq = 0;

  Future<SgDatabase> _db() => _dbFuture ??= openDatabase();

  SgChatLabel _labelFromRow(ChatLabel row) => SgChatLabel(
    id: row.id,
    name: row.name,
    color: row.color,
    createdAtMs: row.createdAtMs,
  );

  SgPersona _personaFromRow(Persona row) => SgPersona(
    id: row.id,
    name: row.name,
    bio: row.bio,
    colorRing: row.colorRing,
    photo: row.photo,
    createdAtMs: row.createdAtMs,
    updatedAtMs: row.updatedAtMs,
  );

  SgBurnerUsername _burnerFromRow(BurnerUsername row) => SgBurnerUsername(
    username: row.username,
    createdAtMs: row.createdAtMs,
    expiresAtMs: row.expiresAtMs,
    extendedOnce: row.extendedOnce,
    revokedAtMs: row.revokedAtMs,
    chatsArchived: row.chatsArchived,
  );

  SgSavedItem _savedFromRow(SavedItem row, List<String> tags) => SgSavedItem(
    id: row.id,
    body: row.body,
    kind: SgSavedKindWire.fromWire(row.kind),
    createdAtMs: row.createdAtMs,
    attachmentName: row.attachmentName,
    attachmentPath: row.attachmentPath,
    durationMs: row.durationMs,
    tags: tags,
  );

  SgMediaItem _mediaFromRow(MediaAttachment row) => SgMediaItem(
    id: row.id,
    chatId: row.chatId,
    messageId: row.messageId,
    kind: SgMediaKindWire.fromWire(row.kind),
    name: row.name,
    path: row.path,
    sizeBytes: row.sizeBytes,
    durationMs: row.durationMs,
    createdAtMs: row.createdAtMs,
  );

  @override
  Future<SgChatOrganisationState> loadChatOrganisation(String chatId) async {
    final db = await _db();
    final personas = await listPersonas();
    final assignment = await (db.select(
      db.chatPersonas,
    )..where((t) => t.chatId.equals(chatId))).getSingleOrNull();
    SgPersona? persona;
    if (assignment != null) {
      for (final item in personas) {
        if (item.id == assignment.personaId) persona = item;
      }
    }
    final pinned = await listPinned(chatId);
    final stars = await (db.select(
      db.messageStars,
    )..where((t) => t.chatId.equals(chatId))).get();
    final links = await (db.select(
      db.chatLabelLinks,
    )..where((t) => t.chatId.equals(chatId))).get();
    final labels = await listLabels();
    return SgChatOrganisationState(
      personas: personas,
      persona: persona,
      pinned: pinned,
      starredIds: stars.map((row) => row.messageId).toSet(),
      labels: labels,
      chatLabelIds: links.map((row) => row.labelId).toSet(),
    );
  }

  @override
  Future<List<SgStarredItem>> listStarred() async {
    final db = await _db();
    final rows = await db
        .customSelect(
          'SELECT s.message_id AS message_id, s.chat_id AS chat_id, '
          'COALESCE(c.title, \'\') AS title, m.body AS body, '
          's.starred_at_ms AS starred_at_ms, m.created_at AS created_at '
          'FROM message_stars s '
          'JOIN messages m ON m.id = s.message_id '
          'LEFT JOIN chats c ON c.id = s.chat_id '
          'WHERE NOT EXISTS (SELECT 1 FROM messages d '
          'WHERE d.kind = \'delete\' AND d.target_id = s.message_id) '
          'ORDER BY s.starred_at_ms DESC, s.message_id DESC LIMIT 500',
        )
        .get();
    return rows
        .map(
          (row) => SgStarredItem(
            messageId: row.read<String>('message_id'),
            chatId: row.read<String>('chat_id'),
            chatTitle: row.read<String>('title'),
            body: row.read<String>('body'),
            starredAtMs: row.read<int>('starred_at_ms'),
            createdAtMs: row.read<int>('created_at'),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> starMessage({
    required String messageId,
    required String chatId,
    required int nowMs,
  }) async {
    final db = await _db();
    await db
        .into(db.messageStars)
        .insertOnConflictUpdate(
          MessageStarsCompanion.insert(
            messageId: messageId,
            chatId: chatId,
            starredAtMs: nowMs,
          ),
        );
  }

  @override
  Future<void> unstarMessage(String messageId) async {
    final db = await _db();
    await (db.delete(
      db.messageStars,
    )..where((t) => t.messageId.equals(messageId))).go();
  }

  @override
  Future<void> unstarMessages(Iterable<String> messageIds) async {
    final db = await _db();
    final ids = messageIds.toList(growable: false);
    if (ids.isEmpty) return;
    await (db.delete(
      db.messageStars,
    )..where((t) => t.messageId.isIn(ids))).go();
  }

  @override
  Future<List<SgPinnedMessage>> listPinned(String chatId) async {
    final db = await _db();
    final rows = await db
        .customSelect(
          'SELECT p.message_id AS message_id, p.chat_id AS chat_id, '
          'm.body AS body, p.pinned_at_ms AS pinned_at_ms, '
          'm.created_at AS created_at '
          'FROM pinned_messages p JOIN messages m ON m.id = p.message_id '
          'WHERE p.chat_id = ? '
          'ORDER BY p.pinned_at_ms DESC, p.message_id DESC',
          variables: <Variable<Object>>[Variable<String>(chatId)],
        )
        .get();
    return rows
        .map(
          (row) => SgPinnedMessage(
            messageId: row.read<String>('message_id'),
            chatId: row.read<String>('chat_id'),
            body: row.read<String>('body'),
            pinnedAtMs: row.read<int>('pinned_at_ms'),
            createdAtMs: row.read<int>('created_at'),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> pinMessage({
    required String messageId,
    required String chatId,
    required int nowMs,
  }) async {
    final db = await _db();
    await db
        .into(db.pinnedMessages)
        .insertOnConflictUpdate(
          PinnedMessagesCompanion.insert(
            messageId: messageId,
            chatId: chatId,
            pinnedAtMs: nowMs,
          ),
        );
  }

  @override
  Future<void> unpinMessage(String messageId) async {
    final db = await _db();
    await (db.delete(
      db.pinnedMessages,
    )..where((t) => t.messageId.equals(messageId))).go();
  }

  @override
  Future<List<SgChatLabel>> listLabels() async {
    final db = await _db();
    final rows = await (db.select(
      db.chatLabels,
    )..orderBy([(t) => OrderingTerm.asc(t.createdAtMs)])).get();
    return rows.map(_labelFromRow).toList(growable: false);
  }

  @override
  Future<void> saveLabel(SgChatLabel label) async {
    final db = await _db();
    await db
        .into(db.chatLabels)
        .insertOnConflictUpdate(
          ChatLabelsCompanion.insert(
            id: label.id,
            name: label.name,
            color: label.color,
            createdAtMs: label.createdAtMs,
          ),
        );
  }

  @override
  Future<void> deleteLabel(String labelId) async {
    final db = await _db();
    await db.transaction(() async {
      await (db.update(db.chatFolders)
            ..where((t) => t.labelId.equals(labelId)))
          .write(const ChatFoldersCompanion(labelId: Value(null)));
      await (db.delete(
        db.chatLabelLinks,
      )..where((t) => t.labelId.equals(labelId))).go();
      await (db.delete(db.chatLabels)..where((t) => t.id.equals(labelId))).go();
    });
  }

  @override
  Future<void> setChatLabels(String chatId, Set<String> labelIds) async {
    final db = await _db();
    await db.transaction(() async {
      await (db.delete(
        db.chatLabelLinks,
      )..where((t) => t.chatId.equals(chatId))).go();
      for (final labelId in labelIds) {
        await db
            .into(db.chatLabelLinks)
            .insert(
              ChatLabelLinksCompanion.insert(labelId: labelId, chatId: chatId),
              mode: InsertMode.insertOrIgnore,
            );
      }
    });
  }

  @override
  Future<List<SgPersona>> listPersonas() async {
    final db = await _db();
    final rows = await (db.select(
      db.personas,
    )..orderBy([(t) => OrderingTerm.asc(t.createdAtMs)])).get();
    return rows.map(_personaFromRow).toList(growable: false);
  }

  @override
  Future<void> savePersona(SgPersona persona) async {
    final db = await _db();
    await db
        .into(db.personas)
        .insertOnConflictUpdate(
          PersonasCompanion.insert(
            id: persona.id,
            name: persona.name,
            bio: persona.bio,
            colorRing: persona.colorRing,
            photo: Value(persona.photo),
            createdAtMs: persona.createdAtMs,
            updatedAtMs: persona.updatedAtMs,
          ),
        );
  }

  @override
  Future<void> deletePersona(String personaId) async {
    final db = await _db();
    await db.transaction(() async {
      await (db.delete(
        db.chatPersonas,
      )..where((t) => t.personaId.equals(personaId))).go();
      await (db.delete(db.personas)..where((t) => t.id.equals(personaId))).go();
    });
  }

  @override
  Future<void> assignPersona(
    String chatId,
    String? personaId, {
    required int nowMs,
  }) async {
    final db = await _db();
    await db
        .into(db.chats)
        .insert(
          ChatsCompanion.insert(id: chatId, createdAt: nowMs, updatedAt: nowMs),
          mode: InsertMode.insertOrIgnore,
        );
    if (personaId == null) {
      await (db.delete(
        db.chatPersonas,
      )..where((t) => t.chatId.equals(chatId))).go();
      return;
    }
    await db
        .into(db.chatPersonas)
        .insertOnConflictUpdate(
          ChatPersonasCompanion.insert(
            chatId: chatId,
            personaId: personaId,
            assignedAtMs: nowMs,
          ),
        );
  }

  @override
  Future<List<SgSavedItem>> listSaved() async {
    final db = await _db();
    final rows = await (db.select(
      db.savedItems,
    )..orderBy([(t) => OrderingTerm.desc(t.createdAtMs)])).get();
    final tags = await db.select(db.savedItemTags).get();
    final byItem = <String, List<String>>{};
    for (final tag in tags) {
      byItem.putIfAbsent(tag.itemId, () => <String>[]).add(tag.tag);
    }
    return rows
        .map((row) => _savedFromRow(row, byItem[row.id] ?? const <String>[]))
        .toList(growable: false);
  }

  @override
  Future<SgSavedItem> saveSavedItem({
    required String body,
    required SgSavedKind kind,
    String? attachmentName,
    String? attachmentPath,
    int? durationMs,
    required int nowMs,
  }) async {
    final db = await _db();
    _savedSeq = (_savedSeq + 1) & 0xffff;
    final id = 'saved-${nowMs.toRadixString(36)}-$_savedSeq';
    final trimmed = body.trim();
    await db.transaction(() async {
      await db
          .into(db.savedItems)
          .insert(
            SavedItemsCompanion.insert(
              id: id,
              body: Value(trimmed),
              kind: Value(kind.wireValue),
              attachmentName: Value(attachmentName),
              attachmentPath: Value(attachmentPath),
              durationMs: Value(durationMs),
              createdAtMs: nowMs,
            ),
          );
      if (kind != SgSavedKind.text) {
        await db
            .into(db.mediaAttachments)
            .insert(
              MediaAttachmentsCompanion.insert(
                id: 'saved-media-$id',
                chatId: sgSavedChatId,
                kind: kind == SgSavedKind.voice ? 'voice' : 'file',
                name: attachmentName ?? (kind == SgSavedKind.voice ? 'voice' : 'file'),
                path: Value(attachmentPath),
                durationMs: Value(durationMs),
                createdAtMs: nowMs,
              ),
            );
      } else {
        // Text captures also appear in the Saved Messages media list as notes
        // only when they carry files; text itself stays in saved_items.
      }
    });
    return SgSavedItem(
      id: id,
      body: trimmed,
      kind: kind,
      createdAtMs: nowMs,
      attachmentName: attachmentName,
      attachmentPath: attachmentPath,
      durationMs: durationMs,
    );
  }

  @override
  Future<void> deleteSavedItem(String id) async {
    final db = await _db();
    await db.transaction(() async {
      await (db.delete(
        db.mediaAttachments,
      )..where((t) => t.id.equals('saved-media-$id'))).go();
      await (db.delete(db.savedItems)..where((t) => t.id.equals(id))).go();
    });
  }

  @override
  Future<void> setSavedTags(String itemId, List<String> tags) async {
    final db = await _db();
    final clean = sgNormalizeSavedTags(tags);
    await db.transaction(() async {
      await (db.delete(
        db.savedItemTags,
      )..where((t) => t.itemId.equals(itemId))).go();
      for (final tag in clean) {
        await db
            .into(db.savedItemTags)
            .insert(
              SavedItemTagsCompanion.insert(itemId: itemId, tag: tag),
              mode: InsertMode.insertOrIgnore,
            );
      }
    });
  }

  @override
  Future<List<SgMediaItem>> listMedia(String chatId) async {
    final db = await _db();
    final rows = await (db.select(db.mediaAttachments)
          ..where((t) => t.chatId.equals(chatId))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAtMs)]))
        .get();
    return rows.map(_mediaFromRow).toList(growable: false);
  }

  @override
  Future<List<SgBurnerUsername>> listBurners() async {
    final db = await _db();
    final rows = await (db.select(
      db.burnerUsernames,
    )..orderBy([(t) => OrderingTerm.desc(t.createdAtMs)])).get();
    return rows.map(_burnerFromRow).toList(growable: false);
  }

  @override
  Future<void> saveBurner(SgBurnerUsername burner) async {
    final db = await _db();
    await db
        .into(db.burnerUsernames)
        .insertOnConflictUpdate(
          BurnerUsernamesCompanion.insert(
            username: burner.username,
            createdAtMs: burner.createdAtMs,
            expiresAtMs: burner.expiresAtMs,
            extendedOnce: Value(burner.extendedOnce),
            revokedAtMs: Value(burner.revokedAtMs),
            chatsArchived: Value(burner.chatsArchived),
          ),
        );
  }

  @override
  Future<int> expireBurnerChats(int nowMs) async {
    final db = await _db();
    final burners = await listBurners();
    var archivedTotal = 0;
    for (final burner in burners) {
      if (burner.chatsArchived) continue;
      final gone =
          burner.revokedAtMs != null || burner.expiresAtMs <= nowMs;
      if (!gone) continue;
      final updated =
          await (db.update(db.chats)
                ..where(
                  (t) =>
                      t.burnerUsername.equals(burner.username) &
                      t.archived.equals(false),
                ))
              .write(
                ChatsCompanion(
                  archived: const Value(true),
                  updatedAt: Value(nowMs),
                  stateUpdatedAtMs: Value(nowMs),
                ),
              );
      archivedTotal += updated;
      await (db.update(db.burnerUsernames)
            ..where((t) => t.username.equals(burner.username)))
          .write(const BurnerUsernamesCompanion(chatsArchived: Value(true)));
    }
    return archivedTotal;
  }

  @override
  Future<void> setChatBurner(String chatId, String? username) async {
    final db = await _db();
    await db
        .into(db.chats)
        .insert(
          ChatsCompanion.insert(
            id: chatId,
            createdAt: clockMs(),
            updatedAt: clockMs(),
          ),
          mode: InsertMode.insertOrIgnore,
        );
    await (db.update(db.chats)..where((t) => t.id.equals(chatId))).write(
      ChatsCompanion(burnerUsername: Value(username)),
    );
  }

  @override
  Future<SgChatInfoData> chatInfo(String chatId) async {
    final db = await _db();
    final chat = await (db.select(
      db.chats,
    )..where((t) => t.id.equals(chatId))).getSingleOrNull();
    final state = await loadChatOrganisation(chatId);
    final media = await listMedia(chatId);
    final stars = await (db.select(
      db.messageStars,
    )..where((t) => t.chatId.equals(chatId))).get();
    final activeLabels = state.labels
        .where((label) => state.chatLabelIds.contains(label.id))
        .toList(growable: false);
    return SgChatInfoData(
      chatId: chatId,
      title: chat?.title ?? '',
      persona: state.persona,
      labels: activeLabels,
      pinned: state.pinned,
      mediaCount: media.length,
      starredCount: stars.length,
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
