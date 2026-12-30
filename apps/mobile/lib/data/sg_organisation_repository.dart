// @summary Organisation repository over the encrypted database: starred and pinned messages, labels, saved notes, personas, burner usernames, chat info and media gallery queries.
// SG:ORG-03 — stars live on encrypted message rows and the starred query groups by chat and date.
// SG:ORG-04 — saved notes with tags live inside SQLCipher.
// SG:ORG-06 — up to many pinned messages per chat with order.
// SG:ORG-08 — many labels per chat plus the single unread-dot colour mirror.
// SG:PER-01 — personas and per-chat persona assignment in SQLCipher.
// SG:PER-02 — burner usernames use the real gateway endpoint and archive their chats on expiry.
// SG:SCR-031 — chat info reads real counts from the database.
// SG:SCR-032 — media gallery reads cached link preview images and media message kinds.
import 'dart:convert';

import 'package:drift/drift.dart';

import 'sg_database.dart';
import 'sg_gateway_http.dart';
import 'sg_organisation_models.dart';

/// Typed organisation errors so screens can show offline and permission states.
class SgOrganisationOfflineException implements Exception {
  const SgOrganisationOfflineException();
}

class SgOrganisationPermissionException implements Exception {
  const SgOrganisationPermissionException();
}

class SgOrganisationException implements Exception {
  const SgOrganisationException(this.message);
  final String message;
  @override
  String toString() => 'SgOrganisationException($message)';
}

/// Gateway client for burner username create and revoke. SG:PER-02
abstract interface class SgBurnerNamesClient {
  Future<int> create({
    required String username,
    required int ttlSeconds,
    required String idempotencyKey,
  });
  Future<void> revoke(String username);
}

/// Real HTTP client over the existing `/v1/accounts/burners` routes. SG:PER-02
class SgGatewayBurnerNamesClient implements SgBurnerNamesClient {
  SgGatewayBurnerNamesClient({
    required this.accessToken,
    Uri? baseUri,
    Duration timeout = const Duration(seconds: 20),
    SgGatewayHttp? http,
  }) : _http = http ?? SgGatewayHttp(baseUri: baseUri, timeout: timeout);

  final String accessToken;
  final SgGatewayHttp _http;

  Object _map(Object error) {
    if (error is SgGatewayHttpException) {
      if (error.offline) return const SgOrganisationOfflineException();
      if (error.statusCode == 401 || error.statusCode == 403) {
        return const SgOrganisationPermissionException();
      }
      if (error.code == 'username_taken') {
        return const SgOrganisationException('username_taken');
      }
      if (error.code == 'invalid_burner_ttl') {
        return const SgOrganisationException('invalid_burner_ttl');
      }
    }
    return const SgOrganisationException('gateway');
  }

  @override
  Future<int> create({
    required String username,
    required int ttlSeconds,
    required String idempotencyKey,
  }) async {
    try {
      final response = await _http.send(
        'POST',
        '/v1/accounts/burners',
        token: accessToken,
        idempotencyKey: idempotencyKey,
        body: <String, Object?>{
          'username': username,
          'ttl_seconds': ttlSeconds,
        },
      );
      final expires = response?['expires_at'];
      if (expires is num) return expires.toInt() * 1000;
      throw const SgOrganisationException('invalid_response');
    } on SgOrganisationException {
      rethrow;
    } on Object catch (error) {
      throw _map(error);
    }
  }

  @override
  Future<void> revoke(String username) async {
    try {
      await _http.send(
        'DELETE',
        '/v1/accounts/burners/${Uri.encodeComponent(username)}',
        token: accessToken,
      );
    } on Object catch (error) {
      if (error is SgGatewayHttpException && error.statusCode == 404) {
        // Already gone on the server; treat as revoked locally.
        return;
      }
      throw _map(error);
    }
  }

  void close() => _http.close();
}

/// Backend used by organisation controllers. Real code uses
/// [SgOrganisationRepository]; widget tests use an in-memory double.
abstract interface class SgOrganisationBackend {
  Future<List<SgStarredEntry>> loadStarred({String query = ''});
  Future<void> setStarred(String messageId, bool starred, {required int nowMs});
  Future<bool> isStarredMessage(String messageId);
  Future<bool> isPinnedMessage(String messageId);
  Future<List<SgPinnedMessage>> loadPinned(String chatId);
  Future<void> setPinned(
    String chatId,
    String messageId,
    bool pinned, {
    required int nowMs,
  });
  Future<List<SgChatLabel>> loadLabels();
  Future<void> saveLabel(SgChatLabel label);
  Future<void> deleteLabel(String labelId);
  Future<Map<String, List<String>>> loadChatLabels();
  Future<void> setChatLabels(String chatId, List<String> labelIds);
  Future<List<SgSavedNote>> loadSavedNotes();
  Future<void> saveSavedNote(SgSavedNote note);
  Future<void> deleteSavedNote(String noteId);
  Future<List<SgPersona>> loadPersonas();
  Future<void> savePersona(SgPersona persona);
  Future<void> deletePersona(String personaId);
  Future<Map<String, String>> loadChatPersonas();
  Future<void> assignPersona(
    String chatId,
    String? personaId, {
    required int nowMs,
  });
  Future<SgChatInfo?> loadChatInfo(String chatId);
  Future<List<SgMediaItem>> loadMedia(String chatId);
  Future<List<SgBurnerName>> loadBurners({int? nowMs});
  Future<SgBurnerName> createBurner({
    required String username,
    required int endAtMs,
    required String idempotencyKey,
  });
  Future<void> revokeBurner(String username, {required int nowMs});
  Future<void> extendBurner(String username, {required int nowMs});
  Future<int> expireBurners({required int nowMs});
}

/// Real repository over the encrypted database. SG:ORG-03 SG:ORG-04 SG:ORG-06
/// SG:ORG-08 SG:PER-01 SG:PER-02
class SgOrganisationRepository implements SgOrganisationBackend {
  SgOrganisationRepository({
    required this.openDatabase,
    this.burnerClient,
    int Function()? clockMs,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final Future<SgDatabase> Function() openDatabase;
  final SgBurnerNamesClient? burnerClient;
  final int Function() clockMs;
  Future<SgDatabase>? _dbFuture;

  Future<SgDatabase> _db() => _dbFuture ??= openDatabase();

  List<String> _tags(String json) {
    try {
      final decoded = jsonDecode(json);
      if (decoded is List) return decoded.whereType<String>().toList();
    } on FormatException {
      // Ignore malformed tag JSON and show the note without tags.
    }
    return const <String>[];
  }

  String _like(String query) {
    final escaped = query
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
    return '%$escaped%';
  }

  @override
  Future<List<SgStarredEntry>> loadStarred({String query = ''}) async {
    final db = await _db();
    final trimmed = query.trim();
    final rows = trimmed.isEmpty
        ? await db
              .customSelect(
                'SELECT m.id AS id, m.chat_id AS chat_id, '
                "COALESCE(NULLIF(c.title, ''), m.chat_id) AS title, "
                'm.body AS body, m.direction AS direction, m.kind AS kind, '
                'm.created_at AS created_at, m.starred_at AS starred_at '
                'FROM messages m LEFT JOIN chats c ON c.id = m.chat_id '
                'WHERE m.starred_at IS NOT NULL AND m.hidden = 0 '
                "AND m.kind = 'text' "
                'ORDER BY m.starred_at DESC, m.id DESC',
              )
              .get()
        : await db
              .customSelect(
                'SELECT m.id AS id, m.chat_id AS chat_id, '
                "COALESCE(NULLIF(c.title, ''), m.chat_id) AS title, "
                'm.body AS body, m.direction AS direction, m.kind AS kind, '
                'm.created_at AS created_at, m.starred_at AS starred_at '
                'FROM messages m LEFT JOIN chats c ON c.id = m.chat_id '
                'WHERE m.starred_at IS NOT NULL AND m.hidden = 0 '
                "AND m.kind = 'text' "
                "AND (LOWER(m.body) LIKE LOWER(?) ESCAPE '\\' "
                "OR LOWER(COALESCE(c.title, m.chat_id)) LIKE LOWER(?) ESCAPE '\\') "
                'ORDER BY m.starred_at DESC, m.id DESC',
                variables: <Variable<Object>>[
                  Variable<String>(_like(trimmed)),
                  Variable<String>(_like(trimmed)),
                ],
              )
              .get();
    return rows
        .map(
          (row) => SgStarredEntry(
            messageId: row.read<String>('id'),
            chatId: row.read<String>('chat_id'),
            chatTitle: row.read<String>('title'),
            body: row.read<String>('body'),
            direction: row.read<String>('direction'),
            kind: row.read<String>('kind'),
            createdAtMs: row.read<int>('created_at'),
            starredAtMs: row.read<int>('starred_at'),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> setStarred(
    String messageId,
    bool starred, {
    required int nowMs,
  }) async {
    final db = await _db();
    await (db.update(db.messages)..where((t) => t.id.equals(messageId))).write(
      MessagesCompanion(starredAt: Value(starred ? nowMs : null)),
    );
  }

  @override
  Future<bool> isStarredMessage(String messageId) async {
    final db = await _db();
    final row = await (db.select(db.messages)
          ..where((t) => t.id.equals(messageId)))
        .getSingleOrNull();
    return row?.starredAt != null;
  }

  @override
  Future<bool> isPinnedMessage(String messageId) async {
    final db = await _db();
    final row = await (db.select(db.messages)
          ..where((t) => t.id.equals(messageId)))
        .getSingleOrNull();
    return row?.pinnedAt != null;
  }

  @override
  Future<List<SgPinnedMessage>> loadPinned(String chatId) async {
    final db = await _db();
    final rows =
        await (db.select(db.messages)
              ..where(
                (t) =>
                    t.chatId.equals(chatId) &
                    t.pinnedAt.isNotNull() &
                    t.hidden.equals(false),
              )
              ..orderBy([
                (t) => OrderingTerm.asc(t.pinOrder),
                (t) => OrderingTerm.asc(t.pinnedAt),
              ]))
            .get();
    return rows
        .map(
          (row) => SgPinnedMessage(
            messageId: row.id,
            chatId: row.chatId,
            body: row.body,
            direction: row.direction,
            createdAtMs: row.createdAt,
            pinnedAtMs: row.pinnedAt ?? 0,
            pinOrder: row.pinOrder,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> setPinned(
    String chatId,
    String messageId,
    bool pinned, {
    required int nowMs,
  }) async {
    final db = await _db();
    if (!pinned) {
      await (db.update(db.messages)..where((t) => t.id.equals(messageId))).write(
        const MessagesCompanion(
          pinnedAt: Value(null),
          pinOrder: Value(0),
        ),
      );
      return;
    }
    final existing = await loadPinned(chatId);
    final nextOrder = existing.fold<int>(
      0,
      (max, item) => item.pinOrder > max ? item.pinOrder : max,
    );
    await (db.update(db.messages)..where((t) => t.id.equals(messageId))).write(
      MessagesCompanion(
        pinnedAt: Value(nowMs),
        pinOrder: Value(nextOrder + 1),
      ),
    );
  }

  @override
  Future<List<SgChatLabel>> loadLabels() async {
    final db = await _db();
    final rows = await (db.select(
      db.chatLabels,
    )..orderBy([(t) => OrderingTerm.asc(t.sortOrder)])).get();
    return rows
        .map(
          (row) => SgChatLabel(
            id: row.id,
            name: row.name,
            color: row.color,
            sortOrder: row.sortOrder,
            createdAtMs: row.createdAtMs,
            updatedAtMs: row.updatedAtMs,
          ),
        )
        .toList(growable: false);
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
            sortOrder: Value(label.sortOrder),
            createdAtMs: label.createdAtMs,
            updatedAtMs: label.updatedAtMs,
          ),
        );
  }

  @override
  Future<void> deleteLabel(String labelId) async {
    final db = await _db();
    await db.transaction(() async {
      await (db.delete(
        db.chatLabelLinks,
      )..where((t) => t.labelId.equals(labelId))).go();
      await (db.delete(db.chatLabels)..where((t) => t.id.equals(labelId))).go();
      // Keep the single unread-dot mirror in step with remaining labels.
      final remaining = await loadLabels();
      for (final chat in await db.select(db.chats).get()) {
        final links = await (db.select(db.chatLabelLinks)
              ..where((t) => t.chatId.equals(chat.id))).get();
        String? firstColor;
        for (final link in links) {
          for (final label in remaining) {
            if (label.id == link.labelId) {
              firstColor = label.color;
              break;
            }
          }
          if (firstColor != null) break;
        }
        if (chat.labelColor != firstColor) {
          await (db.update(db.chats)..where((t) => t.id.equals(chat.id)))
              .write(ChatsCompanion(labelColor: Value(firstColor)));
        }
      }
    });
  }

  @override
  Future<Map<String, List<String>>> loadChatLabels() async {
    final db = await _db();
    final rows = await (db.select(
      db.chatLabelLinks,
    )..orderBy([(t) => OrderingTerm.asc(t.labelId)])).get();
    final map = <String, List<String>>{};
    for (final row in rows) {
      map.putIfAbsent(row.chatId, () => <String>[]).add(row.labelId);
    }
    return map;
  }

  @override
  Future<void> setChatLabels(String chatId, List<String> labelIds) async {
    final db = await _db();
    await db.transaction(() async {
      await (db.delete(
        db.chatLabelLinks,
      )..where((t) => t.chatId.equals(chatId))).go();
      for (final labelId in labelIds.toSet()) {
        await db
            .into(db.chatLabelLinks)
            .insert(
              ChatLabelLinksCompanion.insert(
                chatId: chatId,
                labelId: labelId,
              ),
            );
      }
      final labels = await loadLabels();
      String? firstColor;
      for (final label in labels) {
        if (labelIds.contains(label.id)) {
          firstColor = label.color;
          break;
        }
      }
      await (db.update(db.chats)..where((t) => t.id.equals(chatId))).write(
        ChatsCompanion(
          labelColor: Value(firstColor),
          stateUpdatedAtMs: Value(clockMs()),
        ),
      );
    });
  }

  @override
  Future<List<SgSavedNote>> loadSavedNotes() async {
    final db = await _db();
    final rows = await (db.select(
      db.savedNotes,
    )..orderBy([(t) => OrderingTerm.desc(t.createdAtMs)])).get();
    return rows
        .map(
          (row) => SgSavedNote(
            id: row.id,
            body: row.body,
            tags: _tags(row.tagsJson),
            kind: row.kind,
            attachmentName: row.attachmentName,
            createdAtMs: row.createdAtMs,
            updatedAtMs: row.updatedAtMs,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> saveSavedNote(SgSavedNote note) async {
    final db = await _db();
    await db
        .into(db.savedNotes)
        .insertOnConflictUpdate(
          SavedNotesCompanion.insert(
            id: note.id,
            body: note.body,
            tagsJson: jsonEncode(note.tags),
            kind: Value(note.kind),
            attachmentName: Value(note.attachmentName),
            createdAtMs: note.createdAtMs,
            updatedAtMs: note.updatedAtMs,
          ),
        );
  }

  @override
  Future<void> deleteSavedNote(String noteId) async {
    final db = await _db();
    await (db.delete(db.savedNotes)..where((t) => t.id.equals(noteId))).go();
  }

  @override
  Future<List<SgPersona>> loadPersonas() async {
    final db = await _db();
    final rows = await (db.select(
      db.personas,
    )..orderBy([(t) => OrderingTerm.asc(t.createdAtMs)])).get();
    return rows
        .map(
          (row) => SgPersona(
            id: row.id,
            name: row.name,
            bio: row.bio,
            ringColor: row.ringColor,
            photo: row.photo,
            createdAtMs: row.createdAtMs,
            updatedAtMs: row.updatedAtMs,
          ),
        )
        .toList(growable: false);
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
            ringColor: persona.ringColor,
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
  Future<Map<String, String>> loadChatPersonas() async {
    final db = await _db();
    final rows = await db.select(db.chatPersonas).get();
    return <String, String>{
      for (final row in rows) row.chatId: row.personaId,
    };
  }

  @override
  Future<void> assignPersona(
    String chatId,
    String? personaId, {
    required int nowMs,
  }) async {
    final db = await _db();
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
            updatedAtMs: nowMs,
          ),
        );
  }

  @override
  Future<SgChatInfo?> loadChatInfo(String chatId) async {
    final db = await _db();
    final chat = await db.chatById(chatId);
    if (chat == null) return null;
    final counts = await db
        .customSelect(
          'SELECT COUNT(*) AS total, '
          'SUM(CASE WHEN starred_at IS NOT NULL THEN 1 ELSE 0 END) AS starred, '
          'SUM(CASE WHEN pinned_at IS NOT NULL THEN 1 ELSE 0 END) AS pinned '
          "FROM messages WHERE chat_id = ? AND hidden = 0 AND kind = 'text'",
          variables: <Variable<Object>>[Variable<String>(chatId)],
        )
        .getSingle();
    final labelRows = await (db.select(db.chatLabelLinks)
          ..where((t) => t.chatId.equals(chatId))
          ..orderBy([(t) => OrderingTerm.asc(t.labelId)]))
        .get();
    final persona = await (db.select(
      db.chatPersonas,
    )..where((t) => t.chatId.equals(chatId))).getSingleOrNull();
    final now = clockMs();
    final muted =
        chat.muteUntilRead ||
        chat.muteUntilMs < 0 ||
        chat.muteUntilMs > now;
    return SgChatInfo(
      chatId: chat.id,
      title: (chat.title == null || chat.title!.isEmpty)
          ? chat.id
          : chat.title!,
      lastPreview: chat.lastPreview,
      messageCount: counts.data['total'] as int? ?? 0,
      starredCount: counts.data['starred'] as int? ?? 0,
      pinnedCount: counts.data['pinned'] as int? ?? 0,
      labelIds: labelRows.map((row) => row.labelId).toList(growable: false),
      personaId: persona?.personaId,
      burnerUsername: chat.burnerUsername,
      archived: chat.archived,
      muted: muted,
      unreadCount: chat.unreadCount,
    );
  }

  @override
  Future<List<SgMediaItem>> loadMedia(String chatId) async {
    final db = await _db();
    final rows = await db
        .customSelect(
          'SELECT m.id AS id, m.kind AS kind, m.body AS body, '
          'm.created_at AS created_at, lp.url AS url, lp.title AS title, '
          'lp.image_url AS image_url '
          'FROM messages m JOIN link_previews lp '
          'ON instr(m.body, lp.url) > 0 '
          'WHERE m.chat_id = ? AND m.hidden = 0 '
          'AND lp.image_url IS NOT NULL '
          'ORDER BY m.created_at DESC LIMIT 200',
          variables: <Variable<Object>>[Variable<String>(chatId)],
        )
        .get();
    final items = rows
        .map(
          (row) => SgMediaItem(
            messageId: row.read<String>('id'),
            kind: 'link',
            url: row.read<String>('url'),
            title: row.read<String>('title'),
            imageUrl: row.read<String?>('image_url'),
            createdAtMs: row.read<int>('created_at'),
          ),
        )
        .toList();
    final fileRows =
        await (db.select(db.messages)
              ..where(
                (t) =>
                    t.chatId.equals(chatId) &
                    t.hidden.equals(false) &
                    t.body.isNotValue('') &
                    t.kind.isIn(const <String>['file', 'voice', 'image']),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
              ..limit(200))
            .get();
    for (final row in fileRows) {
      items.add(
        SgMediaItem(
          messageId: row.id,
          kind: row.kind,
          url: '',
          title: row.body,
          createdAtMs: row.createdAt,
        ),
      );
    }
    return items;
  }

  @override
  Future<List<SgBurnerName>> loadBurners({int? nowMs}) async {
    final db = await _db();
    await expireBurners(nowMs: nowMs ?? clockMs());
    final rows = await (db.select(
      db.burnerNames,
    )..orderBy([(t) => OrderingTerm.desc(t.createdAtMs)])).get();
    return rows
        .map(
          (row) => SgBurnerName(
            username: row.username,
            endAtMs: row.endAtMs,
            autoExtended: row.autoExtended,
            createdAtMs: row.createdAtMs,
            revokedAtMs: row.revokedAtMs,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<SgBurnerName> createBurner({
    required String username,
    required int endAtMs,
    required String idempotencyKey,
  }) async {
    final db = await _db();
    final now = clockMs();
    final ttl = ((endAtMs - now) / 1000).round();
    if (ttl < 60 || ttl > 30 * 86400) {
      throw const SgOrganisationException('invalid_burner_ttl');
    }
    final client = burnerClient;
    if (client == null) throw const SgOrganisationPermissionException();
    final expiresMs = await client.create(
      username: username,
      ttlSeconds: ttl,
      idempotencyKey: idempotencyKey,
    );
    final burner = SgBurnerName(
      username: username,
      endAtMs: expiresMs,
      autoExtended: false,
      createdAtMs: now,
    );
    await db
        .into(db.burnerNames)
        .insertOnConflictUpdate(
          BurnerNamesCompanion.insert(
            username: burner.username,
            endAtMs: burner.endAtMs,
            autoExtended: const Value(false),
            revokedAtMs: const Value(null),
            createdAtMs: burner.createdAtMs,
          ),
        );
    return burner;
  }

  @override
  Future<void> revokeBurner(String username, {required int nowMs}) async {
    final client = burnerClient;
    if (client == null) throw const SgOrganisationPermissionException();
    await client.revoke(username);
    final db = await _db();
    await db.transaction(() async {
      await (db.update(db.burnerNames)..where((t) => t.username.equals(username)))
          .write(BurnerNamesCompanion(revokedAtMs: Value(nowMs)));
      await (db.update(db.chats)..where((t) => t.burnerUsername.equals(username)))
          .write(const ChatsCompanion(archived: Value(true)));
    });
  }

  @override
  Future<void> extendBurner(String username, {required int nowMs}) async {
    final db = await _db();
    final row = await (db.select(
      db.burnerNames,
    )..where((t) => t.username.equals(username))).getSingleOrNull();
    if (row == null || row.revokedAtMs != null || row.autoExtended) {
      throw const SgOrganisationException('auto_extend_unavailable');
    }
    final remaining = row.endAtMs - nowMs;
    if (remaining <= 0) {
      throw const SgOrganisationException('burner_expired');
    }
    // Extends the displayed countdown once. The gateway has no extend route,
    // so server expiry stays at the original date (D-97).
    await (db.update(db.burnerNames)..where((t) => t.username.equals(username)))
        .write(
          BurnerNamesCompanion(
            endAtMs: Value(row.endAtMs + remaining),
            autoExtended: const Value(true),
          ),
        );
  }

  @override
  Future<int> expireBurners({required int nowMs}) async {
    final db = await _db();
    var archived = 0;
    await db.transaction(() async {
      final active = await (db.select(db.burnerNames)
            ..where(
              (t) =>
                  t.revokedAtMs.isNull() & t.endAtMs.isSmallerOrEqualValue(nowMs),
            ))
          .get();
      for (final burner in active) {
        final rows = await (db.update(db.chats)
              ..where(
                (t) =>
                    t.burnerUsername.equals(burner.username) &
                    t.archived.equals(false),
              ))
            .write(const ChatsCompanion(archived: Value(true)));
        archived += rows;
      }
    });
    return archived;
  }
}
