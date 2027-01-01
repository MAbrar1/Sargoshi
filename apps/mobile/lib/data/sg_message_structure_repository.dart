// @summary SQLCipher repository for P07B-S04: Keep this message requests and decisions, edit history versions and recording, side threads with reply counts and unread state, private message links and the STE-16/STE-17 per-chat settings.
// SG:MSG-23 — keep requests, approval, decline and the kept copy flag that survives expiry and delete-after-read.
// SG:MSG-24 — edit history versions recorded before each edit and loaded for the diff sheet.
// SG:MSG-25 — side threads, replies, follow state, unread dots, participants and the Threads inbox.
// SG:MSG-30 — private link tokens created per message and resolved only on devices that hold the chat.
// SG:STE-16 — Edit history per-chat override in setting_overrides.
// SG:STE-17 — Keep this message per-chat override in setting_overrides.
import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';

import 'sg_database.dart';
import 'sg_message_structure.dart';
import 'sg_messaging_models.dart';

/// Typed structure errors shown by screens. SG:MSG-23 SG:MSG-30
class SgStructureException implements Exception {
  const SgStructureException(this.code);
  final String code;
  @override
  String toString() => 'SgStructureException($code)';
}

/// Backend used by the structure controller, thread screens and sheets. The
/// real code uses [SgMessageStructureRepository]; tests use in-memory doubles.
abstract interface class SgMessageStructureBackend {
  Future<bool> editHistoryEnabled(String chatId);
  Future<void> setEditHistoryEnabled(String chatId, bool value);
  Future<bool> keepAllowed(String chatId);
  Future<void> setKeepAllowed(String chatId, bool value);

  Future<List<SgMessageEdit>> loadEdits(String messageId);
  Future<Map<String, SgThreadSummary>> loadThreadSummaries(String chatId);
  Future<SgThreadView?> loadThread(String chatId, String rootMessageId);
  Future<SgStoredMessage> sendThreadReply(
    String chatId,
    String rootMessageId,
    String body, {
    required int nowMs,
  });
  Future<void> followThread(
    String chatId,
    String rootMessageId,
    bool followed, {
    required int nowMs,
  });
  Future<void> markThreadRead(
    String chatId,
    String rootMessageId, {
    required int nowMs,
  });
  Future<List<SgThreadInboxItem>> listFollowedThreads();

  Future<SgKeepRequest> requestKeep({
    required String chatId,
    required String messageId,
    required int durationSeconds,
    required int nowMs,
    bool fromOther,
  });
  Future<SgKeepRequest?> decideKeep(
    String requestId, {
    required bool approve,
    required int nowMs,
  });
  Future<SgKeepRequest?> recordKeepDecision(
    String messageId, {
    required bool approve,
    required int nowMs,
  });
  Future<SgKeepRequest?> loadKeepRequest(String messageId);
  Future<SgMessageLink> createMessageLink(
    String chatId,
    String messageId, {
    required int nowMs,
  });
  Future<SgMessageLink?> resolveMessageLink(String token);
}

/// Records the previous body as an edit-history version before a message body
/// changes. Called by the messaging repository on outgoing and incoming edits.
/// SG:MSG-24
Future<void> sgRecordMessageEditVersion(
  SgDatabase db, {
  required String messageId,
  required String newBody,
  required int nowMs,
}) async {
  final row = await (db.select(
    db.messages,
  )..where((t) => t.id.equals(messageId))).getSingleOrNull();
  if (row == null || row.body == newBody) return;
  final existing = await (db.select(
    db.messageEdits,
  )..where((t) => t.messageId.equals(messageId))).get();
  var version = 1;
  for (final edit in existing) {
    if (edit.version >= version) version = edit.version + 1;
  }
  await db
      .into(db.messageEdits)
      .insert(
        MessageEditsCompanion.insert(
          messageId: messageId,
          chatId: row.chatId,
          version: version,
          body: row.body,
          editedAtMs: nowMs,
        ),
        mode: InsertMode.insertOrIgnore,
      );
}

/// Real structure repository over the encrypted database.
/// SG:MSG-23 SG:MSG-24 SG:MSG-25 SG:MSG-30 SG:STE-16 SG:STE-17
class SgMessageStructureRepository implements SgMessageStructureBackend {
  SgMessageStructureRepository({
    required this.openDatabase,
    int Function()? clockMs,
    Random? random,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch),
       _random = random ?? Random.secure();

  final Future<SgDatabase> Function() openDatabase;
  final int Function() clockMs;
  final Random _random;
  Future<SgDatabase>? _dbFuture;

  Future<SgDatabase> _db() => _dbFuture ??= openDatabase();

  SgStoredMessage _fromRow(Message row) => SgStoredMessage(
    id: row.id,
    chatId: row.chatId,
    direction: SgMessageDirectionWire.fromWire(row.direction),
    kind: SgMessageKindWire.fromWire(row.kind),
    body: row.body,
    state: SgMessageStateWire.fromWire(row.state),
    createdAtMs: row.createdAt,
    editedAtMs: row.editedAt,
    replyToId: row.replyToId,
    targetId: row.targetId,
    actor: row.actor,
    hidden: row.hidden,
    payload: row.payload,
    deliveredAtMs: row.deliveredAt,
    readAtMs: row.readAt,
    quoteText: row.quoteText,
    quoteId: row.quoteId,
    quoteChatId: row.quoteChatId,
    silent: row.silent,
    opensAtMs: row.opensAtMs,
    forwardCount: row.forwardCount,
    originHidden: row.originHidden,
    threadRootId: row.threadRootId,
    keptCopy: row.keptCopy,
  );

  @override
  Future<bool> editHistoryEnabled(String chatId) async {
    final db = await _db();
    final map = await db.settingOverridesFor(
      SgEditHistorySetting.scope,
      chatId,
    );
    return map[SgEditHistorySetting.key] == 'on';
  }

  @override
  Future<void> setEditHistoryEnabled(String chatId, bool value) async {
    final db = await _db();
    await db.saveSettingOverride(
      scope: SgEditHistorySetting.scope,
      targetId: chatId,
      key: SgEditHistorySetting.key,
      value: value ? 'on' : 'off',
    );
  }

  @override
  Future<bool> keepAllowed(String chatId) async {
    final db = await _db();
    final map = await db.settingOverridesFor(SgKeepMessageSetting.scope, chatId);
    return map[SgKeepMessageSetting.key] != SgKeepMessageSetting.never;
  }

  @override
  Future<void> setKeepAllowed(String chatId, bool value) async {
    final db = await _db();
    await db.saveSettingOverride(
      scope: SgKeepMessageSetting.scope,
      targetId: chatId,
      key: SgKeepMessageSetting.key,
      value: value
          ? SgKeepMessageSetting.askSender
          : SgKeepMessageSetting.never,
    );
  }

  @override
  Future<List<SgMessageEdit>> loadEdits(String messageId) async {
    final db = await _db();
    final rows =
        await (db.select(db.messageEdits)
              ..where((t) => t.messageId.equals(messageId))
              ..orderBy([(t) => OrderingTerm.asc(t.version)]))
            .get();
    return rows
        .map(
          (row) => SgMessageEdit(
            messageId: row.messageId,
            chatId: row.chatId,
            version: row.version,
            body: row.body,
            editedAtMs: row.editedAtMs,
          ),
        )
        .toList(growable: false);
  }

  Future<List<String>> _participants(
    SgDatabase db,
    List<Message> rows,
  ) async =>
      <String>{
        for (final row in rows)
          row.direction == 'outgoing' ? 'self' : row.chatId,
      }.toList(growable: false);

  Future<MessageThread?> _threadRow(
    SgDatabase db,
    String rootMessageId,
  ) => (db.select(
    db.messageThreads,
  )..where((t) => t.rootMessageId.equals(rootMessageId))).getSingleOrNull();

  Future<void> _writeThread(
    SgDatabase db, {
    required String chatId,
    required String rootMessageId,
    required int nowMs,
    bool? followed,
    int? lastReadAtMs,
    bool create = false,
  }) async {
    final existing = await _threadRow(db, rootMessageId);
    if (existing == null) {
      if (!create) return;
      await db
          .into(db.messageThreads)
          .insert(
            MessageThreadsCompanion.insert(
              rootMessageId: rootMessageId,
              chatId: chatId,
              followed: Value(followed ?? true),
              lastReadAtMs: Value(lastReadAtMs ?? 0),
              createdAtMs: nowMs,
              updatedAtMs: nowMs,
            ),
            mode: InsertMode.insertOrIgnore,
          );
      return;
    }
    await (db.update(
      db.messageThreads,
    )..where((t) => t.rootMessageId.equals(rootMessageId))).write(
      MessageThreadsCompanion(
        followed: followed == null ? const Value.absent() : Value(followed),
        lastReadAtMs: lastReadAtMs == null
            ? const Value.absent()
            : Value(lastReadAtMs),
        updatedAtMs: Value(nowMs),
      ),
    );
  }

  @override
  Future<Map<String, SgThreadSummary>> loadThreadSummaries(
    String chatId,
  ) async {
    final db = await _db();
    final replies =
        await (db.select(db.messages)
              ..where(
                (t) =>
                    t.chatId.equals(chatId) &
                    t.threadRootId.isNotNull() &
                    t.hidden.equals(false),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
            .get();
    final states =
        await (db.select(
          db.messageThreads,
        )..where((t) => t.chatId.equals(chatId))).get();
    final byRoot = <String, List<Message>>{};
    for (final row in replies) {
      final root = row.threadRootId;
      if (root == null) continue;
      byRoot.putIfAbsent(root, () => <Message>[]).add(row);
    }
    final result = <String, SgThreadSummary>{};
    final roots = <String>{...byRoot.keys, for (final s in states) s.rootMessageId};
    for (final rootId in roots) {
      final threadReplies = byRoot[rootId] ?? const <Message>[];
      final state = states
          .where((s) => s.rootMessageId == rootId)
          .firstOrNull;
      final followed = state?.followed ?? true;
      final lastRead = state?.lastReadAtMs ?? 0;
      final rootRow = await (db.select(
        db.messages,
      )..where((t) => t.id.equals(rootId))).getSingleOrNull();
      final unread = threadReplies.any(
        (row) =>
            row.direction == 'incoming' &&
            row.createdAt > lastRead &&
            !row.hidden,
      );
      var lastReply = 0;
      for (final row in threadReplies) {
        if (row.createdAt > lastReply) lastReply = row.createdAt;
      }
      final participantRows = <Message>[?rootRow, ...threadReplies];
      result[rootId] = SgThreadSummary(
        rootMessageId: rootId,
        chatId: chatId,
        replyCount: threadReplies.length,
        participants: await _participants(db, participantRows),
        unread: unread,
        followed: followed,
        lastReplyAtMs: lastReply,
      );
    }
    return result;
  }

  @override
  Future<SgThreadView?> loadThread(String chatId, String rootMessageId) async {
    final db = await _db();
    final rootRow = await (db.select(
      db.messages,
    )..where((t) => t.id.equals(rootMessageId))).getSingleOrNull();
    if (rootRow == null || rootRow.chatId != chatId) return null;
    final replies =
        await (db.select(db.messages)
              ..where(
                (t) =>
                    t.chatId.equals(chatId) &
                    t.threadRootId.equals(rootMessageId) &
                    t.hidden.equals(false),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
            .get();
    final state = await _threadRow(db, rootMessageId);
    final lastRead = state?.lastReadAtMs ?? 0;
    final unread = replies.any(
      (row) => row.direction == 'incoming' && row.createdAt > lastRead,
    );
    final visibleRoot = rootRow.hidden ? null : _fromRow(rootRow);
    return SgThreadView(
      chatId: chatId,
      rootMessageId: rootMessageId,
      root: visibleRoot,
      replies: replies.map(_fromRow).toList(growable: false),
      followed: state?.followed ?? true,
      lastReadAtMs: lastRead,
      participants: await _participants(db, <Message>[
        rootRow,
        ...replies,
      ]),
      unread: unread,
    );
  }

  @override
  Future<SgStoredMessage> sendThreadReply(
    String chatId,
    String rootMessageId,
    String body, {
    required int nowMs,
  }) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) {
      throw const SgStructureException('empty_reply');
    }
    final db = await _db();
    final root = await (db.select(
      db.messages,
    )..where((t) => t.id.equals(rootMessageId))).getSingleOrNull();
    if (root == null || root.chatId != chatId || root.hidden) {
      throw const SgStructureException('thread_not_found');
    }
    final suffix = _random.nextInt(1 << 30).toRadixString(36);
    final messageId = 'th_${rootMessageId}_${nowMs}_$suffix';
    final stored = SgStoredMessage(
      id: messageId,
      chatId: chatId,
      direction: SgMessageDirection.outgoing,
      kind: SgMessageKind.text,
      body: trimmed,
      state: SgMessageState.pending,
      createdAtMs: nowMs,
      actor: 'self',
      threadRootId: rootMessageId,
    );
    final payload = stored.toWireBytes();
    await db.transaction(() async {
      await db
          .into(db.messages)
          .insert(
            MessagesCompanion.insert(
              id: messageId,
              chatId: chatId,
              payload: payload,
              state: stored.state.wireValue,
              createdAt: nowMs,
              direction: Value(stored.direction.wireValue),
              kind: Value(stored.kind.wireValue),
              body: Value(trimmed),
              actor: const Value('self'),
              threadRootId: Value(rootMessageId),
            ),
            mode: InsertMode.insertOrIgnore,
          );
      final sortRow = await db
          .customSelect(
            'SELECT COALESCE(MAX(sort_order), -1) + 1 AS next '
            'FROM outbox_entries WHERE chat_id = ?',
            variables: <Variable<Object>>[Variable<String>(chatId)],
          )
          .getSingle();
      final sortOrder = sortRow.data['next'] as int? ?? 0;
      await db
          .into(db.outboxEntries)
          .insert(
            OutboxEntriesCompanion.insert(
              messageId: messageId,
              chatId: chatId,
              payload: payload,
              nextAttemptAt: nowMs,
              createdAt: nowMs,
              sortOrder: Value(sortOrder),
            ),
            mode: InsertMode.insertOrIgnore,
          );
      await _writeThread(
        db,
        chatId: chatId,
        rootMessageId: rootMessageId,
        nowMs: nowMs,
        followed: true,
        lastReadAtMs: nowMs,
        create: true,
      );
    });
    return stored;
  }

  @override
  Future<void> followThread(
    String chatId,
    String rootMessageId,
    bool followed, {
    required int nowMs,
  }) async {
    final db = await _db();
    await _writeThread(
      db,
      chatId: chatId,
      rootMessageId: rootMessageId,
      nowMs: nowMs,
      followed: followed,
      create: true,
    );
  }

  @override
  Future<void> markThreadRead(
    String chatId,
    String rootMessageId, {
    required int nowMs,
  }) async {
    final db = await _db();
    await _writeThread(
      db,
      chatId: chatId,
      rootMessageId: rootMessageId,
      nowMs: nowMs,
      lastReadAtMs: nowMs,
      create: true,
    );
  }

  @override
  Future<List<SgThreadInboxItem>> listFollowedThreads() async {
    final db = await _db();
    final states =
        await (db.select(db.messageThreads)
              ..where((t) => t.followed.equals(true))
              ..orderBy([(t) => OrderingTerm.desc(t.updatedAtMs)]))
            .get();
    final items = <SgThreadInboxItem>[];
    for (final state in states) {
      final replies =
          await (db.select(db.messages)
                ..where(
                  (t) =>
                      t.chatId.equals(state.chatId) &
                      t.threadRootId.equals(state.rootMessageId) &
                      t.hidden.equals(false),
                )
                ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
              .get();
      final rootRow = await (db.select(
        db.messages,
      )..where((t) => t.id.equals(state.rootMessageId))).getSingleOrNull();
      final unread = replies.any(
        (row) => row.direction == 'incoming' && row.createdAt > state.lastReadAtMs,
      );
      var updated = state.updatedAtMs;
      for (final row in replies) {
        if (row.createdAt > updated) updated = row.createdAt;
      }
      final chatRow = await (db.select(
        db.chats,
      )..where((t) => t.id.equals(state.chatId))).getSingleOrNull();
      items.add(
        SgThreadInboxItem(
          chatId: state.chatId,
          chatTitle: chatRow?.title ?? state.chatId,
          rootMessageId: state.rootMessageId,
          rootPreview: rootRow == null || rootRow.hidden
              ? ''
              : rootRow.body,
          replyCount: replies.length,
          participants: await _participants(db, <Message>[
            ?rootRow,
            ...replies,
          ]),
          unread: unread,
          followed: state.followed,
          updatedAtMs: updated,
        ),
      );
    }
    return items;
  }

  @override
  Future<SgKeepRequest> requestKeep({
    required String chatId,
    required String messageId,
    required int durationSeconds,
    required int nowMs,
    bool fromOther = false,
  }) async {
    final db = await _db();
    if (!fromOther && !await keepAllowed(chatId)) {
      throw const SgStructureException('keep_disabled');
    }
    final message = await (db.select(
      db.messages,
    )..where((t) => t.id.equals(messageId))).getSingleOrNull();
    if (message == null || message.chatId != chatId) {
      throw const SgStructureException('message_not_found');
    }
    final existing =
        await (db.select(db.keepRequests)..where(
              (t) =>
                  t.messageId.equals(messageId) &
                  t.state.equals('pending'),
            ))
            .getSingleOrNull();
    if (existing != null) return SgKeepRequest.fromRow(existing);
    final suffix = _random.nextInt(1 << 30).toRadixString(36);
    final id = 'kr_${messageId}_${nowMs}_$suffix';
    final expiresAt = durationSeconds > 0
        ? nowMs + durationSeconds * 1000
        : 0;
    final row = KeepRequestsCompanion.insert(
      id: id,
      messageId: messageId,
      chatId: chatId,
      askedBy: fromOther ? 'other' : 'self',
      durationSeconds: durationSeconds,
      askedAtMs: nowMs,
      expiresAtMs: expiresAt,
      state: 'pending',
    );
    await db.into(db.keepRequests).insert(row);
    final created = await (db.select(
      db.keepRequests,
    )..where((t) => t.id.equals(id))).getSingle();
    return SgKeepRequest.fromRow(created);
  }

  @override
  Future<SgKeepRequest?> decideKeep(
    String requestId, {
    required bool approve,
    required int nowMs,
  }) async {
    final db = await _db();
    final row = await (db.select(
      db.keepRequests,
    )..where((t) => t.id.equals(requestId))).getSingleOrNull();
    if (row == null) return null;
    final state = approve ? 'approved' : 'declined';
    await db.transaction(() async {
      await (db.update(db.keepRequests)..where((t) => t.id.equals(requestId)))
          .write(
            KeepRequestsCompanion(
              state: Value(state),
              decidedAtMs: Value(nowMs),
            ),
          );
      if (approve) {
        await (db.update(db.messages)
              ..where((t) => t.id.equals(row.messageId)))
            .write(
              MessagesCompanion(
                keptCopy: const Value(true),
                hidden: const Value(false),
              ),
            );
      } else {
        // A declined request leaves the message as it was.
      }
    });
    final updated = await (db.select(
      db.keepRequests,
    )..where((t) => t.id.equals(requestId))).getSingle();
    return SgKeepRequest.fromRow(updated);
  }

  @override
  Future<SgKeepRequest?> recordKeepDecision(
    String messageId, {
    required bool approve,
    required int nowMs,
  }) async {
    final db = await _db();
    final row =
        await (db.select(db.keepRequests)
              ..where(
                (t) =>
                    t.messageId.equals(messageId) &
                    t.state.equals('pending'),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.askedAtMs)])
              ..limit(1))
            .getSingleOrNull();
    if (row == null) return null;
    return decideKeep(row.id, approve: approve, nowMs: nowMs);
  }

  @override
  Future<SgKeepRequest?> loadKeepRequest(String messageId) async {
    final db = await _db();
    final row =
        await (db.select(db.keepRequests)
              ..where((t) => t.messageId.equals(messageId))
              ..orderBy([(t) => OrderingTerm.desc(t.askedAtMs)])
              ..limit(1))
            .getSingleOrNull();
    return row == null ? null : SgKeepRequest.fromRow(row);
  }

  @override
  Future<SgMessageLink> createMessageLink(
    String chatId,
    String messageId, {
    required int nowMs,
  }) async {
    final db = await _db();
    final message = await (db.select(
      db.messages,
    )..where((t) => t.id.equals(messageId))).getSingleOrNull();
    if (message == null || message.chatId != chatId) {
      throw const SgStructureException('message_not_found');
    }
    final existing = await (db.select(
      db.messageLinks,
    )..where((t) => t.messageId.equals(messageId))).getSingleOrNull();
    if (existing != null) {
      return SgMessageLink(
        token: existing.token,
        chatId: existing.chatId,
        messageId: existing.messageId,
        createdAtMs: existing.createdAtMs,
      );
    }
    final bytes = Uint8List.fromList(
      List<int>.generate(16, (_) => _random.nextInt(256)),
    );
    final token = base64Url.encode(bytes).replaceAll('=', '');
    await db
        .into(db.messageLinks)
        .insert(
          MessageLinksCompanion.insert(
            token: token,
            chatId: chatId,
            messageId: messageId,
            createdBy: 'self',
            createdAtMs: nowMs,
          ),
        );
    return SgMessageLink(
      token: token,
      chatId: chatId,
      messageId: messageId,
      createdAtMs: nowMs,
    );
  }

  @override
  Future<SgMessageLink?> resolveMessageLink(String token) async {
    if (token.isEmpty) return null;
    final db = await _db();
    final link = await (db.select(
      db.messageLinks,
    )..where((t) => t.token.equals(token))).getSingleOrNull();
    if (link == null) return null;
    final message = await (db.select(
      db.messages,
    )..where((t) => t.id.equals(link.messageId))).getSingleOrNull();
    final chat = await (db.select(
      db.chats,
    )..where((t) => t.id.equals(link.chatId))).getSingleOrNull();
    if (message == null || message.hidden || chat == null) return null;
    return SgMessageLink(
      token: link.token,
      chatId: link.chatId,
      messageId: link.messageId,
      createdAtMs: link.createdAtMs,
    );
  }
}

