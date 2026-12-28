// @summary Messaging repository over the encrypted database and outbox: optimistic send, undo, edit, delete, reactions, replies, sealed delivery, incoming apply and queue operations.
// SG:MSG-02 — reactions, replies and mention data stay in SQLCipher message rows.
// SG:MSG-03 — edit and delete travel as sealed message rows and build the timeline.
// SG:MSG-18 — optimistic rows wait in the undo state; commit writes the outbox entry, cancel removes it before any network request.
// SG:MSG-09 — outbox entries retry with exponential backoff, large items default to Wi-Fi only and permanent failures stay Not sent.
// SG:NET-06 — queue rows support reorder, cancel, manual retry, Wi-Fi toggle and send-now.
import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';

import 'sg_database.dart';
import 'sg_messaging_models.dart';
import 'sg_outbox_delivery.dart';
import 'sg_ratchet_sealer.dart';
import 'sg_transport.dart';

/// Chat backend used by the chat controller and queue screen. Production code
/// uses [SgMessagingRepository]; tests use their own double.
abstract interface class SgChatBackend {
  Future<List<SgStoredMessage>> loadMessages(String chatId);
  Future<void> insertOptimistic(SgStoredMessage message);
  Future<void> commitOutgoing(String messageId, {required int nowMs});
  Future<void> cancelOutgoing(String messageId);
  Future<void> sendControl(SgStoredMessage control, {required int nowMs});
  Future<void> hideTombstone(String messageId);
  Future<List<SgQueueItem>> loadQueue();
  Future<void> reorderQueue(List<String> messageIds);
  Future<void> cancelQueued(String messageId);
  Future<void> retryQueued(String messageId, {required int nowMs});
  Future<SgDeliveryPass> sendNow(String messageId, {required int nowMs});
  Future<void> setWifiOnly(String messageId, bool wifiOnly, {required int nowMs});
  Future<SgDeliveryPass> deliverDue();
  Future<void> applyIncomingEnvelope({
    required String chatId,
    required String senderUsername,
    required String senderDeviceId,
    required Uint8List envelope,
  });
  Future<void> finalizeExpiredUndo(int nowMs);
  Future<void> close();
}

class SgMessagingRepository implements SgChatBackend {
  SgMessagingRepository({
    required this.openDatabase,
    required this.sender,
    required this.targetResolver,
    required this.sealer,
    int Function()? clockMs,
    this.backoff = const SgBackoffPolicy(),
    this.isWifi,
    this.random,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final Future<SgDatabase> Function() openDatabase;
  final SgOutboxTargetResolver targetResolver;
  final SgEnvelopeSealer sealer;
  final SgRelaySender sender;
  final int Function() clockMs;
  final SgBackoffPolicy backoff;
  final bool Function()? isWifi;
  final Random? random;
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
  );

  Future<void> _ensureChat(SgDatabase db, String chatId, int nowMs) =>
      db.into(db.chats).insert(
        ChatsCompanion.insert(id: chatId, createdAt: nowMs, updatedAt: nowMs),
        mode: InsertMode.insertOrIgnore,
      );

  Future<int> _nextSortOrder(SgDatabase db, String chatId) async {
    final rows = await (db.select(
      db.outboxEntries,
    )..where((t) => t.chatId.equals(chatId))).get();
    var next = 0;
    for (final row in rows) {
      if (row.sortOrder >= next) next = row.sortOrder + 1;
    }
    return next;
  }

  Future<void> _insertOutbox(
    SgDatabase db, {
    required Message row,
    required int nowMs,
    required bool large,
    required bool wifiOnly,
  }) async {
    final sortOrder = await _nextSortOrder(db, row.chatId);
    await db
        .into(db.outboxEntries)
        .insert(
          OutboxEntriesCompanion.insert(
            messageId: row.id,
            chatId: row.chatId,
            payload: row.payload,
            nextAttemptAt: nowMs,
            createdAt: row.createdAt,
            sortOrder: Value(sortOrder),
            wifiOnly: Value(wifiOnly),
            isLarge: Value(large),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }

  @override
  Future<List<SgStoredMessage>> loadMessages(String chatId) async {
    final db = await _db();
    final rows = await (db.select(db.messages)
          ..where((t) => t.chatId.equals(chatId))
          ..orderBy([
            (t) => OrderingTerm.asc(t.createdAt),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
    return rows.map(_fromRow).toList(growable: false);
  }

  @override
  Future<void> insertOptimistic(SgStoredMessage message) async {
    final db = await _db();
    await db.transaction(() async {
      await _ensureChat(db, message.chatId, message.createdAtMs);
      final payload = message.payload.isEmpty
          ? message.toWireBytes()
          : Uint8List.fromList(message.payload);
      await db
          .into(db.messages)
          .insert(
            MessagesCompanion.insert(
              id: message.id,
              chatId: message.chatId,
              payload: payload,
              state: message.state.wireValue,
              createdAt: message.createdAtMs,
              direction: Value(message.direction.wireValue),
              kind: Value(message.kind.wireValue),
              body: Value(message.body),
              replyToId: Value(message.replyToId),
              actor: Value(message.actor),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    });
  }

  @override
  Future<void> commitOutgoing(String messageId, {required int nowMs}) async {
    final db = await _db();
    await db.transaction(() async {
      final row =
          await (db.select(db.messages)
                ..where((t) => t.id.equals(messageId)))
              .getSingleOrNull();
      if (row == null) return;
      await (db.update(db.messages)..where((t) => t.id.equals(messageId)))
          .write(const MessagesCompanion(state: Value('pending')));
      final bytes = Uint8List.fromList(row.payload);
      final large = bytes.length >= sgLargeItemBytes;
      await _insertOutbox(
        db,
        row: row,
        nowMs: nowMs,
        large: large,
        wifiOnly: large,
      );
    });
  }

  @override
  Future<void> cancelOutgoing(String messageId) async {
    final db = await _db();
    await db.transaction(() async {
      await (db.delete(
        db.outboxEntries,
      )..where((t) => t.messageId.equals(messageId))).go();
      await (db.delete(db.messages)..where((t) => t.id.equals(messageId))).go();
    });
  }

  @override
  Future<void> sendControl(
    SgStoredMessage control, {
    required int nowMs,
  }) async {
    final db = await _db();
    await db.transaction(() async {
      await _ensureChat(db, control.chatId, nowMs);
      final payload = control.payload.isEmpty
          ? control.toWireBytes()
          : Uint8List.fromList(control.payload);
      await db
          .into(db.messages)
          .insert(
            MessagesCompanion.insert(
              id: control.id,
              chatId: control.chatId,
              payload: payload,
              state: control.state.wireValue,
              createdAt: control.createdAtMs,
              direction: Value(control.direction.wireValue),
              kind: Value(control.kind.wireValue),
              body: Value(control.body),
              targetId: Value(control.targetId),
              actor: Value(control.actor),
            ),
            mode: InsertMode.insertOrIgnore,
          );
      final row = await (db.select(
        db.messages,
      )..where((t) => t.id.equals(control.id))).getSingleOrNull();
      if (row == null) return;
      await _insertOutbox(
        db,
        row: row,
        nowMs: nowMs,
        large: false,
        wifiOnly: false,
      );
    });
  }

  @override
  Future<void> hideTombstone(String messageId) async {
    final db = await _db();
    await (db.update(db.messages)..where((t) => t.id.equals(messageId))).write(
      const MessagesCompanion(hidden: Value(true)),
    );
  }

  @override
  Future<List<SgQueueItem>> loadQueue() async {
    final db = await _db();
    final entries = await (db.select(db.outboxEntries)..orderBy([
          (t) => OrderingTerm.asc(t.chatId),
          (t) => OrderingTerm.asc(t.sortOrder),
          (t) => OrderingTerm.asc(t.createdAt),
        ]))
        .get();
    final items = <SgQueueItem>[];
    for (final entry in entries) {
      final row =
          await (db.select(db.messages)
                ..where((t) => t.id.equals(entry.messageId)))
              .getSingleOrNull();
      if (row == null) continue;
      items.add(
        SgQueueItem(
          messageId: entry.messageId,
          chatId: entry.chatId,
          preview: row.body,
          kind: SgMessageKindWire.fromWire(row.kind),
          messageState: SgMessageStateWire.fromWire(row.state),
          attempts: entry.attempts,
          nextAttemptAtMs: entry.nextAttemptAt,
          createdAtMs: entry.createdAt,
          sortOrder: entry.sortOrder,
          wifiOnly: entry.wifiOnly,
          isLarge: entry.isLarge,
        ),
      );
    }
    return items;
  }

  @override
  Future<void> reorderQueue(List<String> messageIds) async {
    final db = await _db();
    await db.transaction(() async {
      final entries = await db.select(db.outboxEntries).get();
      final byId = <String, OutboxEntry>{
        for (final entry in entries) entry.messageId: entry,
      };
      final perChatIndex = <String, int>{};
      for (final id in messageIds) {
        final entry = byId[id];
        if (entry == null) continue;
        final next = perChatIndex[entry.chatId] ?? 0;
        perChatIndex[entry.chatId] = next + 1;
        await (db.update(
          db.outboxEntries,
        )..where((t) => t.messageId.equals(id))).write(
          OutboxEntriesCompanion(sortOrder: Value(next)),
        );
      }
    });
  }

  @override
  Future<void> cancelQueued(String messageId) async {
    final db = await _db();
    await db.transaction(() async {
      await (db.delete(
        db.outboxEntries,
      )..where((t) => t.messageId.equals(messageId))).go();
      await (db.update(db.messages)..where((t) => t.id.equals(messageId)))
          .write(const MessagesCompanion(state: Value('cancelled')));
    });
  }

  @override
  Future<void> retryQueued(String messageId, {required int nowMs}) async {
    final db = await _db();
    await (db.update(db.outboxEntries)
          ..where((t) => t.messageId.equals(messageId)))
        .write(OutboxEntriesCompanion(attempts: const Value(0), nextAttemptAt: Value(nowMs)));
  }

  @override
  Future<SgDeliveryPass> sendNow(String messageId, {required int nowMs}) async {
    final db = await _db();
    await (db.update(db.outboxEntries)
          ..where((t) => t.messageId.equals(messageId)))
        .write(
          OutboxEntriesCompanion(
            attempts: const Value(0),
            nextAttemptAt: Value(nowMs),
            wifiOnly: const Value(false),
          ),
        );
    return deliverDue();
  }

  @override
  Future<void> setWifiOnly(
    String messageId,
    bool wifiOnly, {
    required int nowMs,
  }) async {
    final db = await _db();
    await (db.update(db.outboxEntries)
          ..where((t) => t.messageId.equals(messageId)))
        .write(
          OutboxEntriesCompanion(
            wifiOnly: Value(wifiOnly),
            nextAttemptAt: Value(nowMs),
          ),
        );
  }

  @override
  Future<SgDeliveryPass> deliverDue() async {
    final db = await _db();
    final delivery = SgOutboxDelivery(
      db: db,
      sender: SgSealedRelaySender(sealer: sealer, sender: sender),
      targetResolver: targetResolver,
      clockMs: clockMs,
      backoff: backoff,
      isWifi: isWifi,
      random: random,
    );
    return delivery.deliverDue();
  }

  @override
  Future<void> applyIncomingEnvelope({
    required String chatId,
    required String senderUsername,
    required String senderDeviceId,
    required Uint8List envelope,
  }) async {
    final plaintext = await sealer.open(
      peerUsername: senderUsername,
      peerDeviceId: senderDeviceId,
      envelope: envelope,
    );
    final decoded = jsonDecode(utf8.decode(plaintext));
    if (decoded is! Map) {
      throw const FormatException('Incoming payload must be a JSON object');
    }
    final message = SgStoredMessage.fromWireJson(
      decoded.cast<String, Object?>(),
      chatId: chatId,
      senderUsername: senderUsername,
      nowMs: clockMs(),
    );
    final db = await _db();
    await db.transaction(() async {
      await _ensureChat(db, chatId, message.createdAtMs);
      await db
          .into(db.messages)
          .insert(
            MessagesCompanion.insert(
              id: message.id,
              chatId: chatId,
              payload: Uint8List.fromList(plaintext),
              state: message.state.wireValue,
              createdAt: message.createdAtMs,
              direction: Value(message.direction.wireValue),
              kind: Value(message.kind.wireValue),
              body: Value(message.body),
              editedAt: Value(message.editedAtMs),
              replyToId: Value(message.replyToId),
              targetId: Value(message.targetId),
              actor: Value(message.actor),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    });
  }

  @override
  Future<void> finalizeExpiredUndo(int nowMs) async {
    final db = await _db();
    final rows = await (db.select(db.messages)
          ..where(
            (t) =>
                t.state.equals(SgMessageState.undo.wireValue) &
                t.createdAt.isSmallerOrEqualValue(nowMs - sgUndoSendWindowMs),
          ))
        .get();
    for (final row in rows) {
      await commitOutgoing(row.id, nowMs: nowMs);
    }
  }

  @override
  Future<void> close() async {
    await sender.close();
    final future = _dbFuture;
    if (future != null) {
      try {
        final db = await future;
        await db.close();
      } on Object {
        // Nothing to close when the database never opened.
      }
    }
  }
}
