// @summary Messaging repository over the encrypted database and outbox: optimistic send, undo, edit, delete, reactions, replies, sealed delivery, incoming apply and queue operations.
// SG:MSG-02 — reactions, replies and mention data stay in SQLCipher message rows.
// SG:MSG-03 — edit and delete travel as sealed message rows and build the timeline.
// SG:MSG-18 — optimistic rows wait in the undo state; commit writes the outbox entry, cancel removes it before any network request.
// SG:MSG-09 — outbox entries retry with exponential backoff, large items default to Wi-Fi only and permanent failures stay Not sent.
// SG:NET-06 — queue rows support reorder, cancel, manual retry, Wi-Fi toggle and send-now.
// SG:PRF-04 — messages are read in cursor pages newest first for the virtualised message list.
// SG:ORG-01 — incoming messages update the chat preview, unread count and archive rule.
// SG:MSG-05 — drafts persist with cursor, selection, reply target and attachments per chat.
// SG:MSG-06 — receipt switches resolve per chat, contact and global; delivery and read stamps drive the glyph timeline.
// SG:MSG-07 SG:MSG-33 — typing, activity and presence controls travel as sealed control envelopes and stay out of the outbox.
// SG:MSG-08 — link previews cache inside SQLCipher.
// SG:MSG-14 SG:MSG-21 — quote context and the silent flag travel in sealed messages and stored columns.
// SG:MSG-19 — contact cards travel as sealed contact messages.
// SG:MSG-04 — forwarded messages insert straight into the outbox for each target chat.
// SG:JNY-02 — journey send and receive: send message offline, receive when app is closed, duplicate or out-of-order delivery, edit or delete after delivery.
// SG:RSL-01 — markChatRead stamps incoming messages read and hides delete-after-read rows; read receipts hide delete-after-read outgoing rows; incoming rows run expiry.
// SG:MSG-35 — forwarding checks per-message and per-chat rules and stores forward count and hidden origin.
// SG:MSG-34 — peekLatestMessage reads the latest message without writes or receipts.
// SG:MSG-38 — voice note messages share the sealed message path and preview marker.
// SG:MSG-23 SG:MSG-24 SG:MSG-25 SG:MSG-30 — keep requests, kept copies, edit history, threads and member-only message links.
import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';

import '../platform/sg_platform_bridge.dart';
import 'sg_chat_list_models.dart';
import 'sg_composer_journal.dart';
import 'sg_conversation_signals.dart';
import 'sg_conversation_structure.dart';
import 'sg_database.dart';
import 'sg_messaging_models.dart';
import 'sg_notifications.dart';
import 'sg_outbox_delivery.dart';
import 'sg_ratchet_sealer.dart';
import 'sg_rule_queries.dart';
import 'sg_transport.dart';

/// Chat backend used by the chat controller and queue screen. Production code
/// uses [SgMessagingRepository]; tests use their own double.
abstract interface class SgChatBackend {
  Future<List<SgStoredMessage>> loadMessages(String chatId);
  Future<SgMessagePage> loadMessagePage(
    String chatId, {
    int? beforeCreatedAtMs,
    String? beforeId,
    int limit,
  });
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
  Future<void> setWifiOnly(
    String messageId,
    bool wifiOnly, {
    required int nowMs,
  });
  Future<SgDeliveryPass> deliverDue();
  Future<void> applyIncomingEnvelope({
    required String chatId,
    required String senderUsername,
    required String senderDeviceId,
    required Uint8List envelope,
  });
  Future<void> finalizeExpiredUndo(int nowMs);
  Future<void> close();

  // P07A-S03 conversation signals. SG:MSG-05 SG:MSG-06 SG:MSG-07 SG:MSG-08 SG:MSG-33 SG:MSG-37
  Future<SgComposerDraft?> loadDraft(String chatId);
  Future<void> saveDraft(SgComposerDraft draft);
  Future<void> clearDraft(String chatId);
  Future<SgSignalSettings> loadSignalSettings(String chatId);

  // P07B-S04 keep, edit history, threads and links.
  // SG:MSG-23 SG:MSG-24 SG:MSG-25 SG:MSG-30 SG:STE-16 SG:STE-17 SG:STE-18
  Future<bool> editHistoryEnabled(String chatId);
  Future<void> setEditHistoryEnabled(String chatId, bool value);
  Future<bool> keepRequestsAskSender(String chatId);
  Future<void> setKeepRequestsAskSender(String chatId, bool value);
  Future<bool> threadsEnabled();
  Future<void> setThreadsEnabled(bool value);
  Future<List<SgEditVersion>> loadEditHistory(String messageId);
  Future<List<SgKeepRequest>> loadKeepRequests(
    String chatId, {
    required int nowMs,
  });
  Future<void> saveKeepRequest(SgKeepRequest request);
  Future<SgKeepRequest?> decideKeepRequest(
    String requestId, {
    required bool approve,
    required int nowMs,
  });
  Future<Map<String, SgThreadSummary>> loadThreadSummaries(String chatId);
  Future<List<SgStoredMessage>> loadThread(String chatId, String rootId);
  Future<void> markThreadRead(
    String chatId,
    String rootId, {
    required int nowMs,
    bool follow = true,
  });
  Future<List<SgThreadSummary>> loadThreadsInbox();
  Future<bool> canAccessChat(String chatId);

  /// Writes or clears one per-chat signal override (null clears). SG:MSG-07 SG:MSG-33 SG:STE-42
  Future<void> saveSignalOverride(String chatId, String key, String? value);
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
  });
  Future<void> setReceiptState(
    String messageId, {
    required String state,
    int? stampMs,
  });
  Future<void> markChatRead(String chatId);
  Future<void> sendReceiptControl(
    String chatId,
    String messageId, {
    required int nowMs,
  });
  Future<bool> sendEphemeralControl(SgStoredMessage control);
  Future<List<SgStoredMessage>> recentControls(
    String chatId, {
    required int sinceMs,
  });
  Future<SgLinkPreview?> cachedLinkPreview(String url);
  Future<void> cacheLinkPreview(SgLinkPreview preview);

  // P07A-S04 message tools. SG:MSG-04
  Future<void> forwardMessage(SgStoredMessage message, {required int nowMs});

  // P07B rules and quick tools. SG:RSL-01 SG:RSL-02 SG:MSG-34 SG:MSG-35
  Future<bool> canForwardMessage(String messageId);
  Future<Set<String>> chatsBlockingForwarding(Iterable<String> chatIds);
  Future<SgStoredMessage?> peekLatestMessage(String chatId);
}

const String _controlKindsIn = "('typing','activity')";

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
    this.bridge,
    this.selfUsername = '',
    this.messageNotifier,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final Future<SgDatabase> Function() openDatabase;
  final SgOutboxTargetResolver targetResolver;
  final SgEnvelopeSealer sealer;
  final SgRelaySender sender;
  final int Function() clockMs;
  final SgBackoffPolicy backoff;
  final bool Function()? isWifi;
  final Random? random;

  /// Bridge for the STE-12 archive rule; tests may omit it. SG:ORG-01
  final SgPlatformBridge? bridge;

  /// Local username used to detect mentions for archive unarchive. SG:ORG-01
  final String selfUsername;

  /// Local notifier for incoming content messages. The Space notification
  /// profile decides whether a notification is shown. SG:SPC-01 STE-32
  final SgMessageNotifier? messageNotifier;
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
    keptFromId: row.keptFromId,
  );

  Future<void> _ensureChat(SgDatabase db, String chatId, int nowMs) => db
      .into(db.chats)
      .insert(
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
    final rows =
        await (db.select(db.messages)
              ..where((t) => t.chatId.equals(chatId))
              ..orderBy([
                (t) => OrderingTerm.asc(t.createdAt),
                (t) => OrderingTerm.asc(t.id),
              ]))
            .get();
    return rows.map(_fromRow).toList(growable: false);
  }

  @override
  Future<SgMessagePage> loadMessagePage(
    String chatId, {
    int? beforeCreatedAtMs,
    String? beforeId,
    int limit = sgMessagePageSize,
  }) async {
    final db = await _db();
    final query = db.select(db.messages)
      ..where((t) {
        var clause = t.chatId.equals(chatId);
        if (beforeCreatedAtMs != null && beforeId != null) {
          clause =
              clause &
              (t.createdAt.isSmallerThanValue(beforeCreatedAtMs) |
                  (t.createdAt.equals(beforeCreatedAtMs) &
                      t.id.isSmallerThanValue(beforeId)));
        }
        return clause;
      })
      ..orderBy([
        (t) => OrderingTerm.desc(t.createdAt),
        (t) => OrderingTerm.desc(t.id),
      ])
      ..limit(limit + 1);
    final rows = await query.get();
    final hasMore = rows.length > limit;
    final pageRows = hasMore ? rows.sublist(0, limit) : rows;
    return SgMessagePage(
      rows: pageRows.reversed.map(_fromRow).toList(growable: false),
      hasMore: hasMore,
    );
  }

  /// Keeps the chat list preview and update time current. SG:ORG-01 SG:PRF-04
  Future<void> _touchChat(
    SgDatabase db, {
    required String chatId,
    required String preview,
    required int nowMs,
    required bool incoming,
    required String body,
  }) async {
    final existing = await (db.select(
      db.chats,
    )..where((t) => t.id.equals(chatId))).getSingleOrNull();
    if (existing == null) return;
    final mentions = sgBodyMentions(body, selfUsername);
    var archived = existing.archived;
    if (incoming && archived) {
      final behavior = await sgReadArchiveBehavior(bridge);
      if (mentions || behavior == SgArchiveBehavior.unarchiveOnMessage) {
        archived = false;
      }
    }
    await (db.update(db.chats)..where((t) => t.id.equals(chatId))).write(
      ChatsCompanion(
        lastPreview: Value(preview),
        lastMessageAtMs: Value(nowMs),
        updatedAt: Value(nowMs),
        unreadCount: Value(
          incoming ? existing.unreadCount + 1 : existing.unreadCount,
        ),
        archived: Value(archived),
      ),
    );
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
              quoteText: Value(message.quoteText),
              quoteId: Value(message.quoteId),
              quoteChatId: Value(message.quoteChatId),
              silent: Value(message.silent),
              opensAtMs: Value(message.opensAtMs),
              forwardCount: Value(message.forwardCount),
              originHidden: Value(message.originHidden),
              threadRootId: Value(message.threadRootId),
              keptFromId: Value(message.keptFromId),
            ),
            mode: InsertMode.insertOrIgnore,
          );
      if (message.threadRootId != null) {
        await _recordThreadReply(
          db,
          message: message,
          rootId: message.threadRootId!,
          incoming: false,
        );
      }
      if (message.kind == SgMessageKind.text ||
          message.kind == SgMessageKind.contact ||
          message.kind == SgMessageKind.voice) {
        await _touchChat(
          db,
          chatId: message.chatId,
          preview: message.kind == SgMessageKind.contact
              ? sgContactPreviewMarker
              : message.kind == SgMessageKind.voice
              ? sgVoicePreviewMarker
              : message.body,
          nowMs: message.createdAtMs,
          incoming: message.direction == SgMessageDirection.incoming,
          body: message.body,
        );
      }
    });
  }

  @override
  Future<void> commitOutgoing(String messageId, {required int nowMs}) async {
    final db = await _db();
    await db.transaction(() async {
      final row = await (db.select(
        db.messages,
      )..where((t) => t.id.equals(messageId))).getSingleOrNull();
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
              quoteText: Value(control.quoteText),
              quoteId: Value(control.quoteId),
              quoteChatId: Value(control.quoteChatId),
              silent: Value(control.silent),
            ),
            mode: InsertMode.insertOrIgnore,
          );
      final row = await (db.select(
        db.messages,
      )..where((t) => t.id.equals(control.id))).getSingleOrNull();
      if (row == null) return;
      final target = control.targetId;
      if (target != null) {
        if (control.kind == SgMessageKind.edit) {
          // Edit rows update the stored text so search and previews show the
          // latest wording. Keep the earlier wording for edit history. SG:MSG-24
          final targetRow = await (db.select(
            db.messages,
          )..where((t) => t.id.equals(target))).getSingleOrNull();
          if (targetRow != null &&
              targetRow.body.isNotEmpty &&
              targetRow.body != control.body) {
            await db.into(db.messageEdits).insert(
              MessageEditsCompanion.insert(
                messageId: target,
                chatId: control.chatId,
                body: targetRow.body,
                editedAtMs: control.createdAtMs,
                editor: Value('self'),
                createdAtMs: nowMs,
              ),
            );
          }
          await (db.update(db.messages)..where((t) => t.id.equals(target)))
              .write(
                MessagesCompanion(
                  body: Value(control.body),
                  editedAt: Value(control.createdAtMs),
                ),
              );
        } else if (control.kind == SgMessageKind.delete) {
          // Deleted text leaves the search index at once.
          await (db.update(db.messages)..where((t) => t.id.equals(target)))
              .write(const MessagesCompanion(body: Value('')));
        }
      }
      if (control.kind == SgMessageKind.receipt ||
          control.kind == SgMessageKind.typing ||
          control.kind == SgMessageKind.activity ||
          control.kind == SgMessageKind.keepRequest ||
          control.kind == SgMessageKind.keepResponse) {
        // Receipt and activity controls still travel through the outbox but
        // never change the chat preview or unread count.
        await _insertOutbox(
          db,
          row: row,
          nowMs: nowMs,
          large: false,
          wifiOnly: false,
        );
        return;
      }
      if (control.kind == SgMessageKind.text ||
          control.kind == SgMessageKind.contact ||
          control.kind == SgMessageKind.voice) {
        await _touchChat(
          db,
          chatId: control.chatId,
          preview: control.kind == SgMessageKind.contact
              ? sgContactPreviewMarker
              : control.kind == SgMessageKind.voice
              ? sgVoicePreviewMarker
              : control.body,
          nowMs: nowMs,
          incoming: false,
          body: control.body,
        );
      }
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
    final entries =
        await (db.select(db.outboxEntries)..orderBy([
              (t) => OrderingTerm.asc(t.chatId),
              (t) => OrderingTerm.asc(t.sortOrder),
              (t) => OrderingTerm.asc(t.createdAt),
            ]))
            .get();
    final items = <SgQueueItem>[];
    for (final entry in entries) {
      final row = await (db.select(
        db.messages,
      )..where((t) => t.id.equals(entry.messageId))).getSingleOrNull();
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
        await (db.update(db.outboxEntries)
              ..where((t) => t.messageId.equals(id)))
            .write(OutboxEntriesCompanion(sortOrder: Value(next)));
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
    await (db.update(
      db.outboxEntries,
    )..where((t) => t.messageId.equals(messageId))).write(
      OutboxEntriesCompanion(
        attempts: const Value(0),
        nextAttemptAt: Value(nowMs),
      ),
    );
  }

  @override
  Future<SgDeliveryPass> sendNow(String messageId, {required int nowMs}) async {
    final db = await _db();
    await (db.update(
      db.outboxEntries,
    )..where((t) => t.messageId.equals(messageId))).write(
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
    await (db.update(
      db.outboxEntries,
    )..where((t) => t.messageId.equals(messageId))).write(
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
    final pass = await delivery.deliverDue();
    if (pass.sent > 0) {
      // Relay acceptance moves the message from Sent to Delivered once.
      // SG:MSG-06
      final now = clockMs();
      await db.customStatement(
        "UPDATE messages SET state = 'delivered', delivered_at = COALESCE(delivered_at, ?) WHERE state = 'sent' AND direction = 'outgoing'",
        <Object>[now],
      );
    }
    return pass;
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
    final now = clockMs();
    final db = await _db();
    final alreadyStored =
        await (db.select(
              db.messages,
            )..where((t) => t.id.equals(message.id)))
            .getSingleOrNull() !=
        null;
    await db.transaction(() async {
      await _ensureChat(db, chatId, message.createdAtMs);
      if (message.kind == SgMessageKind.presence) {
        // A shared local time updates the chat header and is not stored as a
        // message. SG:MSG-37
        final share = SgTimeShare.decode(message.body);
        if (share != null) {
          await (db.update(db.chats)..where((t) => t.id.equals(chatId))).write(
            ChatsCompanion(
              theirUtcOffsetMin: Value(share.utcOffsetMin),
              theirQuietStartMin: Value(share.quietStartMin),
              theirQuietEndMin: Value(share.quietEndMin),
            ),
          );
        }
        return;
      }
      if (message.kind == SgMessageKind.receipt) {
        // A read receipt updates the target message and never touches previews.
        final targetId = message.targetId;
        if (targetId != null && message.body == 'read') {
          await (db.update(
            db.messages,
          )..where((t) => t.id.equals(targetId))).write(
            MessagesCompanion(state: const Value('read'), readAt: Value(now)),
          );
          // Delete-after-read hides the outgoing message when the reader reads it. SG:RSL-01
          await sgHideIfDeleteAfterRead(db, targetId);
          return;
        }
        return;
      }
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
              quoteText: Value(message.quoteText),
              quoteId: Value(message.quoteId),
              quoteChatId: Value(message.quoteChatId),
              silent: Value(message.silent),
              opensAtMs: Value(message.opensAtMs),
              forwardCount: Value(message.forwardCount),
              originHidden: Value(message.originHidden),
              threadRootId: Value(message.threadRootId),
              keptFromId: Value(message.keptFromId),
            ),
            mode: InsertMode.insertOrIgnore,
          );
      if (message.threadRootId != null) {
        await _recordThreadReply(
          db,
          message: message,
          rootId: message.threadRootId!,
          incoming: true,
        );
      }
      if (message.kind == SgMessageKind.text ||
          message.kind == SgMessageKind.contact ||
          message.kind == SgMessageKind.voice) {
        // New incoming content can be due for expiry at once when a rule exists. SG:RSL-01
        await sgEnforceExpiry(db, nowMs: now, chatId: chatId);
      }
      if (message.kind == SgMessageKind.typing ||
          message.kind == SgMessageKind.activity) {
        // Activity rows are ephemeral: keep only the last hour. SG:MSG-07
        await db.customStatement(
          "DELETE FROM messages WHERE chat_id = ? AND kind IN $_controlKindsIn AND created_at < ?",
          <Object>[chatId, now - 3600000],
        );
        return;
      }
      if (message.kind == SgMessageKind.text ||
          message.kind == SgMessageKind.contact ||
          message.kind == SgMessageKind.voice) {
        await _touchChat(
          db,
          chatId: chatId,
          preview: message.kind == SgMessageKind.contact
              ? sgContactPreviewMarker
              : message.kind == SgMessageKind.voice
              ? sgVoicePreviewMarker
              : message.body,
          nowMs: message.createdAtMs,
          incoming: true,
          body: message.body,
        );
      } else if (message.kind == SgMessageKind.edit &&
          message.targetId != null) {
        final targetRow = await (db.select(
          db.messages,
        )..where((t) => t.id.equals(message.targetId!))).getSingleOrNull();
        if (targetRow != null &&
            targetRow.body.isNotEmpty &&
            targetRow.body != message.body) {
          await db.into(db.messageEdits).insert(
            MessageEditsCompanion.insert(
              messageId: message.targetId!,
              chatId: chatId,
              body: targetRow.body,
              editedAtMs: message.editedAtMs ?? message.createdAtMs,
              editor: Value(message.actor),
              createdAtMs: now,
            ),
          );
        }
        await (db.update(db.messages)
              ..where((t) => t.id.equals(message.targetId!)))
            .write(
              MessagesCompanion(
                body: Value(message.body),
                editedAt: Value(message.editedAtMs ?? message.createdAtMs),
              ),
            );
      } else if (message.kind == SgMessageKind.keepRequest) {
        await _applyIncomingKeepRequest(db, message, chatId);
      } else if (message.kind == SgMessageKind.keepResponse) {
        await _applyIncomingKeepResponse(db, message, chatId);
      } else if (message.kind == SgMessageKind.delete &&
          message.targetId != null) {
        await (db.update(db.messages)
              ..where((t) => t.id.equals(message.targetId!)))
            .write(const MessagesCompanion(body: Value('')));
      }
    });
    final notifier = messageNotifier;
    if (!alreadyStored &&
        notifier != null &&
        !message.hidden &&
        (message.kind == SgMessageKind.text ||
            message.kind == SgMessageKind.contact ||
            message.kind == SgMessageKind.voice)) {
      try {
        await sgDeliverIncomingNotification(
          db: db,
          notifier: notifier,
          chatId: chatId,
          message: message,
          senderUsername: senderUsername,
          nowMs: now,
        );
      } on Object {
        // A notification failure never loses or blocks a stored message.
      }
    }
  }

  Future<void> _recordThreadReply(
    SgDatabase db, {
    required SgStoredMessage message,
    required String rootId,
    required bool incoming,
  }) async {
    final root = await (db.select(
      db.messages,
    )..where((t) => t.id.equals(rootId))).getSingleOrNull();
    final existing = await (db.select(
      db.messageThreads,
    )..where((t) => t.rootMessageId.equals(rootId))).getSingleOrNull();
    final actor = incoming ? message.actor : 'self';
    final participants = existing == null
        ? <String>[]
        : List<String>.of(
            SgThreadSummary.decodeParticipants(existing.participants),
          );
    if (!participants.contains(actor)) participants.add(actor);
    final follow =
        existing?.followed ??
        (!incoming || root?.direction == SgMessageDirection.outgoing.wireValue);
    final row = MessageThreadsCompanion(
      rootMessageId: Value(rootId),
      chatId: Value(message.chatId),
      rootAuthor: Value(existing?.rootAuthor ?? root?.actor ?? actor),
      rootPreview: Value(existing?.rootPreview ?? root?.body ?? ''),
      followed: Value(follow),
      unreadCount: Value((existing?.unreadCount ?? 0) + (incoming ? 1 : 0)),
      replyCount: Value((existing?.replyCount ?? 0) + 1),
      participants: Value(jsonEncode(participants)),
      createdAtMs: Value(
        existing?.createdAtMs ?? root?.createdAt ?? message.createdAtMs,
      ),
      updatedAtMs: Value(message.createdAtMs),
    );
    await db.into(db.messageThreads).insertOnConflictUpdate(row);
  }

  Future<String?> _createKeptCopy(
    SgDatabase db, {
    required String messageId,
    required int nowMs,
  }) async {
    final original = await (db.select(
      db.messages,
    )..where((t) => t.id.equals(messageId))).getSingleOrNull();
    if (original == null) return null;
    final newId = 'kept_${original.id}_$nowMs';
    await db
        .into(db.messages)
        .insert(
          MessagesCompanion.insert(
            id: newId,
            chatId: original.chatId,
            payload: original.payload,
            state: original.state,
            createdAt: nowMs,
            direction: Value(original.direction),
            kind: Value(original.kind),
            body: Value(original.body),
            replyToId: Value(original.replyToId),
            actor: Value(original.actor),
            quoteText: Value(original.quoteText),
            quoteId: Value(original.quoteId),
            quoteChatId: Value(original.quoteChatId),
            silent: Value(original.silent),
            keptFromId: Value(original.id),
          ),
          mode: InsertMode.insertOrIgnore,
        );
    await _touchChat(
      db,
      chatId: original.chatId,
      preview: original.body,
      nowMs: nowMs,
      incoming: original.direction == SgMessageDirection.incoming.wireValue,
      body: original.body,
    );
    return newId;
  }

  Future<void> _applyIncomingKeepRequest(
    SgDatabase db,
    SgStoredMessage message,
    String chatId,
  ) async {
    final targetId = message.targetId;
    if (targetId == null) return;
    final requestId = message.body.trim().isEmpty
        ? message.id
        : message.body.trim();
    final existing = await (db.select(
      db.messageKeepRequests,
    )..where((t) => t.id.equals(requestId))).getSingleOrNull();
    if (existing != null) return;
    await db.into(db.messageKeepRequests).insert(
      MessageKeepRequestsCompanion.insert(
        id: requestId,
        chatId: chatId,
        messageId: targetId,
        requestedBy: Value(message.actor.isEmpty ? 'peer' : message.actor),
        requestedAtMs: message.createdAtMs,
        expiresAtMs: message.createdAtMs + sgKeepRequestWindowMs,
      ),
      mode: InsertMode.insertOrIgnore,
    );
  }

  Future<void> _applyIncomingKeepResponse(
    SgDatabase db,
    SgStoredMessage message,
    String chatId,
  ) async {
    final targetId = message.targetId;
    if (targetId == null) return;
    final body = message.body;
    final sep = body.lastIndexOf(':');
    if (sep <= 0) return;
    final requestId = body.substring(0, sep);
    final approved = body.substring(sep + 1) == 'approved';
    final existing = await (db.select(
      db.messageKeepRequests,
    )..where((t) => t.id.equals(requestId))).getSingleOrNull();
    if (existing == null || existing.status != 'pending') return;
    String? keptId;
    if (approved) {
      keptId = await _createKeptCopy(
        db,
        messageId: targetId,
        nowMs: message.createdAtMs,
      );
    }
    await (db.update(db.messageKeepRequests)
          ..where((t) => t.id.equals(requestId)))
        .write(
          MessageKeepRequestsCompanion(
            status: Value(approved ? 'approved' : 'declined'),
            decidedAtMs: Value(message.createdAtMs),
            keptMessageId: Value(keptId),
          ),
        );
  }

  @override
  Future<bool> editHistoryEnabled(String chatId) async {
    final db = await _db();
    return sgReadChatStructureFlag(
      db: db,
      chatId: chatId,
      key: sgKeyEditHistory,
      fallback: SgEditHistorySetting.defaultValue,
    );
  }

  @override
  Future<void> setEditHistoryEnabled(String chatId, bool value) async {
    final db = await _db();
    await db.saveSettingOverride(
      scope: sgOverrideScopeChat,
      targetId: chatId,
      key: sgKeyEditHistory,
      value: value ? 'on' : 'off',
    );
  }

  @override
  Future<bool> keepRequestsAskSender(String chatId) async {
    final db = await _db();
    return sgReadChatStructureFlag(
      db: db,
      chatId: chatId,
      key: sgKeyKeepRequests,
      fallback: SgKeepRequestsSetting.defaultValue,
    );
  }

  @override
  Future<void> setKeepRequestsAskSender(String chatId, bool value) async {
    final db = await _db();
    await db.saveSettingOverride(
      scope: sgOverrideScopeChat,
      targetId: chatId,
      key: sgKeyKeepRequests,
      value: value ? 'on' : 'off',
    );
  }

  @override
  Future<bool> threadsEnabled() async {
    final db = await _db();
    return sgReadGlobalStructureFlag(
      db: db,
      key: sgKeyThreads,
      fallback: SgThreadsSetting.defaultValue,
    );
  }

  @override
  Future<void> setThreadsEnabled(bool value) async {
    final db = await _db();
    await db.saveSettingOverride(
      scope: sgGlobalOverrideScope,
      targetId: sgGlobalOverrideTarget,
      key: sgKeyThreads,
      value: value ? 'on' : 'off',
    );
  }

  @override
  Future<List<SgEditVersion>> loadEditHistory(String messageId) async {
    final db = await _db();
    final message = await (db.select(
      db.messages,
    )..where((t) => t.id.equals(messageId))).getSingleOrNull();
    if (message == null || message.hidden || message.body.isEmpty) {
      return const <SgEditVersion>[];
    }
    final edits =
        await (db.select(db.messageEdits)
              ..where((t) => t.messageId.equals(messageId))
              ..orderBy([
                (t) => OrderingTerm.asc(t.editedAtMs),
                (t) => OrderingTerm.asc(t.id),
              ]))
            .get();
    return edits
        .map(
          (row) => SgEditVersion(
            body: row.body,
            editedAtMs: row.editedAtMs,
            editor: row.editor,
            createdAtMs: row.createdAtMs,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<List<SgKeepRequest>> loadKeepRequests(
    String chatId, {
    required int nowMs,
  }) async {
    final db = await _db();
    await (db.update(db.messageKeepRequests)..where(
          (t) =>
              t.chatId.equals(chatId) &
              t.status.equals('pending') &
              t.expiresAtMs.isSmallerThanValue(nowMs),
        ))
        .write(const MessageKeepRequestsCompanion(status: Value('expired')));
    final rows =
        await (db.select(db.messageKeepRequests)
              ..where((t) => t.chatId.equals(chatId))
              ..orderBy([(t) => OrderingTerm.desc(t.requestedAtMs)]))
            .get();
    return rows.map(_keepFromRow).toList(growable: false);
  }

  SgKeepRequest _keepFromRow(MessageKeepRequest row) => SgKeepRequest(
    id: row.id,
    chatId: row.chatId,
    messageId: row.messageId,
    requestedBy: row.requestedBy,
    requestedAtMs: row.requestedAtMs,
    expiresAtMs: row.expiresAtMs,
    status: SgKeepRequestStatusWire.fromWire(row.status),
    decidedAtMs: row.decidedAtMs,
    keptMessageId: row.keptMessageId,
  );

  @override
  Future<void> saveKeepRequest(SgKeepRequest request) async {
    final db = await _db();
    await db.into(db.messageKeepRequests).insertOnConflictUpdate(
      MessageKeepRequestsCompanion.insert(
        id: request.id,
        chatId: request.chatId,
        messageId: request.messageId,
        requestedBy: Value(request.requestedBy),
        requestedAtMs: request.requestedAtMs,
        expiresAtMs: request.expiresAtMs,
        status: Value(request.status.wireValue),
        decidedAtMs: Value(request.decidedAtMs),
        keptMessageId: Value(request.keptMessageId),
      ),
    );
  }

  @override
  Future<SgKeepRequest?> decideKeepRequest(
    String requestId, {
    required bool approve,
    required int nowMs,
  }) async {
    final db = await _db();
    SgKeepRequest? result;
    await db.transaction(() async {
      final row = await (db.select(
        db.messageKeepRequests,
      )..where((t) => t.id.equals(requestId))).getSingleOrNull();
      if (row == null) return;
      if (row.status != 'pending') {
        result = _keepFromRow(row);
        return;
      }
      String? keptId;
      if (approve) {
        keptId = await _createKeptCopy(
          db,
          messageId: row.messageId,
          nowMs: nowMs,
        );
      }
      await (db.update(db.messageKeepRequests)
            ..where((t) => t.id.equals(requestId)))
          .write(
            MessageKeepRequestsCompanion(
              status: Value(approve ? 'approved' : 'declined'),
              decidedAtMs: Value(nowMs),
              keptMessageId: Value(keptId),
            ),
          );
      final updated = await (db.select(
        db.messageKeepRequests,
      )..where((t) => t.id.equals(requestId))).getSingle();
      result = _keepFromRow(updated);
    });
    return result;
  }

  SgThreadSummary _threadFromRow(MessageThread row) => SgThreadSummary(
    rootMessageId: row.rootMessageId,
    chatId: row.chatId,
    rootAuthor: row.rootAuthor,
    rootPreview: row.rootPreview,
    followed: row.followed,
    unreadCount: row.unreadCount,
    replyCount: row.replyCount,
    participants: SgThreadSummary.decodeParticipants(row.participants),
    createdAtMs: row.createdAtMs,
    updatedAtMs: row.updatedAtMs,
  );

  @override
  Future<Map<String, SgThreadSummary>> loadThreadSummaries(
    String chatId,
  ) async {
    final db = await _db();
    final rows = await (db.select(
      db.messageThreads,
    )..where((t) => t.chatId.equals(chatId))).get();
    return <String, SgThreadSummary>{
      for (final row in rows) row.rootMessageId: _threadFromRow(row),
    };
  }

  @override
  Future<List<SgStoredMessage>> loadThread(String chatId, String rootId) async {
    final db = await _db();
    final rows =
        await (db.select(db.messages)
              ..where(
                (t) =>
                    t.chatId.equals(chatId) &
                    (t.id.equals(rootId) | t.threadRootId.equals(rootId)),
              )
              ..orderBy([
                (t) => OrderingTerm.asc(t.createdAt),
                (t) => OrderingTerm.asc(t.id),
              ]))
            .get();
    return rows.map(_fromRow).toList(growable: false);
  }

  @override
  Future<void> markThreadRead(
    String chatId,
    String rootId, {
    required int nowMs,
    bool follow = true,
  }) async {
    final db = await _db();
    final existing = await (db.select(
      db.messageThreads,
    )..where((t) => t.rootMessageId.equals(rootId))).getSingleOrNull();
    if (existing != null) {
      await (db.update(db.messageThreads)
            ..where((t) => t.rootMessageId.equals(rootId)))
          .write(
            MessageThreadsCompanion(
              unreadCount: const Value(0),
              followed: Value(follow ? true : existing.followed),
            ),
          );
      return;
    }
    final root = await (db.select(
      db.messages,
    )..where((t) => t.id.equals(rootId))).getSingleOrNull();
    if (root == null) return;
    await db.into(db.messageThreads).insertOnConflictUpdate(
      MessageThreadsCompanion.insert(
        rootMessageId: rootId,
        chatId: chatId,
        rootAuthor: Value(root.actor),
        rootPreview: Value(root.body),
        followed: Value(follow),
        unreadCount: const Value(0),
        replyCount: const Value(0),
        createdAtMs: root.createdAt,
        updatedAtMs: nowMs,
      ),
    );
  }

  @override
  Future<List<SgThreadSummary>> loadThreadsInbox() async {
    final db = await _db();
    final rows =
        await (db.select(db.messageThreads)
              ..where((t) => t.followed.equals(true))
              ..orderBy([(t) => OrderingTerm.desc(t.updatedAtMs)]))
            .get();
    return rows.map(_threadFromRow).toList(growable: false);
  }

  @override
  Future<bool> canAccessChat(String chatId) async {
    final db = await _db();
    final row = await (db.select(
      db.chats,
    )..where((t) => t.id.equals(chatId))).getSingleOrNull();
    return row != null;
  }

  @override
  Future<void> finalizeExpiredUndo(int nowMs) async {
    final db = await _db();
    final rows =
        await (db.select(db.messages)..where(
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
  Future<SgComposerDraft?> loadDraft(String chatId) async {
    final db = await _db();
    final row = await db.composerDraft(chatId);
    return row == null ? null : SgComposerDraft.fromRow(row);
  }

  @override
  Future<void> saveDraft(SgComposerDraft draft) async {
    final db = await _db();
    await db.saveComposerDraft(
      chatId: draft.chatId,
      text: draft.text,
      replyToId: draft.replyToId,
      attachmentsJson: jsonEncode(draft.attachments),
      nowMs: draft.updatedAtMs,
      selectionStart: draft.selectionStart,
      selectionEnd: draft.selectionEnd,
    );
  }

  @override
  Future<void> clearDraft(String chatId) async {
    final db = await _db();
    await db.clearComposerDraft(chatId);
  }

  @override
  Future<SgSignalSettings> loadSignalSettings(String chatId) async {
    final db = await _db();
    final chat = await (db.select(
      db.chats,
    )..where((t) => t.id.equals(chatId))).getSingleOrNull();
    final contact = await (db.select(
      db.contacts,
    )..where((t) => t.username.equals(chatId))).getSingleOrNull();
    final globalReceipts = await sgReadReadReceiptsGlobal(bridge);
    final globalTyping = await sgReadTypingEnabled(bridge);
    final globalLink = await sgReadLinkPreviewsEnabled(bridge);
    final globalTime = await sgReadTheirTimeVisible(bridge);
    final globalActivity = await sgReadActivityPrefs(bridge);
    return SgSignalSettings(
      globalReadReceipts: globalReceipts,
      typingEnabled: await sgResolveConversationFlag(
        db: db,
        key: SgSettingKeys.typingIndicator,
        globalValue: globalTyping,
        chatId: chatId,
        contactUsername: chatId,
      ),
      linkPreviewsEnabled: await sgResolveConversationFlag(
        db: db,
        key: SgSettingKeys.linkPreviews,
        globalValue: globalLink,
        chatId: chatId,
        contactUsername: chatId,
      ),
      theirTimeVisible: await sgResolveConversationFlag(
        db: db,
        key: SgSettingKeys.showTheirTime,
        globalValue: globalTime,
        chatId: chatId,
        contactUsername: chatId,
      ),
      activity: await sgResolveActivityPrefs(
        db: db,
        globalValue: globalActivity,
        chatId: chatId,
        contactUsername: chatId,
      ),
      chatShowDelivered: chat?.showDelivered,
      chatShowRead: chat?.showRead,
      contactShowDelivered: contact?.showDelivered,
      contactShowRead: contact?.showRead,
      silentSend: chat?.silentSend ?? false,
      forwardBlocked: chat?.forwardBlocked ?? false,
      shareLocalTime: chat?.shareLocalTime ?? false,
      theirUtcOffsetMin: chat?.theirUtcOffsetMin,
      theirQuietStartMin: chat?.theirQuietStartMin,
      theirQuietEndMin: chat?.theirQuietEndMin,
    );
  }

  @override
  Future<void> saveSignalOverride(
    String chatId,
    String key,
    String? value,
  ) async {
    final db = await _db();
    await sgSaveConversationOverride(
      db: db,
      scope: sgOverrideScopeChat,
      targetId: chatId,
      key: key,
      value: value,
    );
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
    final db = await _db();
    await _ensureChat(db, chatId, clockMs());
    await (db.update(db.chats)..where((t) => t.id.equals(chatId))).write(
      ChatsCompanion(
        showDelivered: clearDelivered
            ? const Value(null)
            : showDelivered == null
            ? const Value.absent()
            : Value(showDelivered),
        showRead: clearRead
            ? const Value(null)
            : showRead == null
            ? const Value.absent()
            : Value(showRead),
        silentSend: silentSend == null
            ? const Value.absent()
            : Value(silentSend),
        forwardBlocked: forwardBlocked == null
            ? const Value.absent()
            : Value(forwardBlocked),
        shareLocalTime: shareLocalTime == null
            ? const Value.absent()
            : Value(shareLocalTime),
        theirUtcOffsetMin: theirUtcOffsetMin == null
            ? const Value.absent()
            : Value(theirUtcOffsetMin),
        theirQuietStartMin: theirQuietStartMin == null
            ? const Value.absent()
            : Value(theirQuietStartMin),
        theirQuietEndMin: theirQuietEndMin == null
            ? const Value.absent()
            : Value(theirQuietEndMin),
      ),
    );
    if (contactShowDelivered != null || contactShowRead != null) {
      await (db.update(
        db.contacts,
      )..where((t) => t.username.equals(chatId))).write(
        ContactsCompanion(
          showDelivered: contactShowDelivered == null
              ? const Value.absent()
              : Value(contactShowDelivered),
          showRead: contactShowRead == null
              ? const Value.absent()
              : Value(contactShowRead),
        ),
      );
    }
  }

  @override
  Future<void> setReceiptState(
    String messageId, {
    required String state,
    int? stampMs,
  }) async {
    final db = await _db();
    final stamp = stampMs ?? clockMs();
    await (db.update(db.messages)..where((t) => t.id.equals(messageId))).write(
      MessagesCompanion(
        state: Value(state),
        deliveredAt: state == 'delivered' ? Value(stamp) : const Value.absent(),
        readAt: state == 'read' ? Value(stamp) : const Value.absent(),
      ),
    );
  }

  @override
  Future<void> markChatRead(String chatId) async {
    final db = await _db();
    final now = clockMs();
    await db.transaction(() async {
      await (db.update(db.chats)..where((t) => t.id.equals(chatId))).write(
        const ChatsCompanion(
          unreadCount: Value(0),
          markedUnread: Value(false),
          muteUntilRead: Value(false),
          muteUntilMs: Value(0),
        ),
      );
      // Reading a chat stamps incoming messages read, then delete-after-read
      // hides the rows that qualify. SG:RSL-01
      await sgMarkChatMessagesRead(db, chatId, nowMs: now);
      await sgEnforceDeleteAfterRead(db, chatId: chatId);
    });
  }

  @override
  Future<void> sendReceiptControl(
    String chatId,
    String messageId, {
    required int nowMs,
  }) async {
    final control = SgStoredMessage(
      id: 'rcpt-${nowMs.toRadixString(36)}-$messageId',
      chatId: chatId,
      direction: SgMessageDirection.outgoing,
      kind: SgMessageKind.receipt,
      body: 'read',
      state: SgMessageState.pending,
      createdAtMs: nowMs,
      targetId: messageId,
      actor: 'self',
    );
    await sendControl(control, nowMs: nowMs);
  }

  @override
  Future<bool> sendEphemeralControl(SgStoredMessage control) async {
    // Typing, activity and presence controls are best effort and never enter
    // the outbox or the message table. SG:MSG-07 SG:MSG-33
    try {
      final target = await targetResolver(control.chatId);
      if (target == null) return false;
      final envelope = await sealer.seal(
        peerUsername: target.username,
        peerDeviceId: target.deviceId,
        plaintext: control.toWireBytes(),
      );
      await sender.sendEnvelope(
        username: target.username,
        deviceId: target.deviceId,
        messageId: control.id,
        payload: envelope,
      );
      return true;
    } on Object {
      return false;
    }
  }

  @override
  Future<List<SgStoredMessage>> recentControls(
    String chatId, {
    required int sinceMs,
  }) async {
    final db = await _db();
    final rows =
        await (db.select(db.messages)
              ..where(
                (t) =>
                    t.chatId.equals(chatId) &
                    t.createdAt.isBiggerOrEqualValue(sinceMs) &
                    t.kind.isIn(const <String>['typing', 'activity']),
              )
              ..orderBy([
                (t) => OrderingTerm.asc(t.createdAt),
                (t) => OrderingTerm.asc(t.id),
              ]))
            .get();
    return rows.map(_fromRow).toList(growable: false);
  }

  @override
  Future<SgLinkPreview?> cachedLinkPreview(String url) async {
    final db = await _db();
    final row = await (db.select(
      db.linkPreviews,
    )..where((t) => t.url.equals(url))).getSingleOrNull();
    if (row == null) return null;
    return SgLinkPreview(
      url: row.url,
      title: row.title,
      description: row.description,
      site: row.site,
      unsafe: row.unsafe,
      fetchedAtMs: row.fetchedAtMs,
    );
  }

  @override
  Future<void> cacheLinkPreview(SgLinkPreview preview) async {
    final db = await _db();
    await db
        .into(db.linkPreviews)
        .insertOnConflictUpdate(
          LinkPreviewsCompanion.insert(
            url: preview.url,
            title: preview.title,
            description: preview.description,
            site: preview.site,
            unsafe: Value(preview.unsafe),
            fetchedAtMs: preview.fetchedAtMs,
          ),
        );
  }

  @override
  Future<void> forwardMessage(
    SgStoredMessage message, {
    required int nowMs,
  }) async {
    final db = await _db();
    await db.transaction(() async {
      await _ensureChat(db, message.chatId, nowMs);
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
              state: 'pending',
              createdAt: message.createdAtMs,
              direction: Value(message.direction.wireValue),
              kind: Value(message.kind.wireValue),
              body: Value(message.body),
              quoteText: Value(message.quoteText),
              quoteId: Value(message.quoteId),
              quoteChatId: Value(message.quoteChatId),
              silent: Value(message.silent),
              actor: Value(message.actor),
              forwardCount: Value(message.forwardCount),
              originHidden: Value(message.originHidden),
            ),
            mode: InsertMode.insertOrIgnore,
          );
      final row = await (db.select(
        db.messages,
      )..where((t) => t.id.equals(message.id))).getSingleOrNull();
      if (row == null) return;
      await _touchChat(
        db,
        chatId: message.chatId,
        preview: message.kind == SgMessageKind.voice
            ? sgVoicePreviewMarker
            : message.body,
        nowMs: nowMs,
        incoming: false,
        body: message.body,
      );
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
  Future<bool> canForwardMessage(String messageId) async {
    final db = await _db();
    return sgMessageAllowsForward(db, messageId);
  }

  @override
  Future<Set<String>> chatsBlockingForwarding(Iterable<String> chatIds) async {
    final db = await _db();
    return sgChatsBlockingForwarding(db, chatIds);
  }

  /// Reads the newest visible message in a chat for the Peek overlay. Never
  /// writes, never marks read and never sends a receipt. SG:MSG-34
  @override
  Future<SgStoredMessage?> peekLatestMessage(String chatId) async {
    final db = await _db();
    return sgPeekLatestMessage(db, chatId);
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
