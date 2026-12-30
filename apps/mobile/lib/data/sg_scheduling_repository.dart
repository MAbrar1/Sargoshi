// @summary Scheduling repository for P07A-S05 over the encrypted database: scheduled send and time capsules through the sealed gateway endpoint, reminders with real local notification scheduling, message receipts and per-chat appearance.
// SG:MSG-11 — seals the scheduled payload on the worker isolate, uploads with an Idempotency-Key, stores the server id and cancels through DELETE /v1/scheduled/{id}.
// SG:MSG-12 — stores reminders in SQLCipher and schedules, snoozes and cancels the real local notification.
// SG:MSG-13 — stores per-member delivery and read receipts for message info.
// SG:MSG-15 STE-14 — resolves and saves per-chat wallpaper and accent through setting overrides; STE-15 Message info reads the global switch.
import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';

import '../platform/sg_platform_bridge.dart';
import 'sg_database.dart';
import 'sg_message_info.dart';
import 'sg_messaging_models.dart';
import 'sg_outbox_delivery.dart';
import 'sg_ratchet_sealer.dart';
import 'sg_reminder_scheduler.dart';
import 'sg_transport.dart' show SgPermanentSendError;
import 'sg_scheduling.dart';
import 'sg_wallpapers.dart';

/// Scheduling, reminders, message info and appearance backend used by the
/// chat controller. SG:MSG-11 SG:MSG-12 SG:MSG-13 SG:MSG-15
abstract interface class SgSchedulingBackend {
  Future<List<SgScheduledMessage>> loadScheduled(String chatId);
  Future<SgScheduledMessage> scheduleMessage({
    required String chatId,
    required String body,
    required int releaseAtMs,
    required int tzOffsetMin,
    int? opensAtMs,
    required int nowMs,
  });
  Future<void> cancelScheduled(String scheduledId);

  Future<List<SgReminder>> loadReminders(String chatId);
  Future<List<SgReminder>> upcomingReminders({
    required int fromMs,
    int limit = 50,
  });
  Future<SgReminder> saveReminder({
    required String messageId,
    required String chatId,
    required String preview,
    required int remindAtMs,
    required int nowMs,
  });
  Future<void> snoozeReminder(
    String reminderId, {
    required int untilMs,
    required int nowMs,
  });
  Future<void> cancelReminder(String reminderId, {required int nowMs});

  Future<SgMessageInfo> loadMessageInfo(
    String messageId, {
    List<String> members = const <String>[],
  });
  Future<void> recordReceipt({
    required String messageId,
    required String memberId,
    int? deliveredAtMs,
    int? readAtMs,
  });

  Future<SgChatAppearance> loadAppearance(String chatId);
  Future<void> saveAppearance(
    String chatId, {
    required bool perChat,
    String? wallpaperId,
    String? accentId,
  });
  Future<bool> messageInfoEnabled();
  Future<void> setMessageInfoEnabled(bool value);
  Future<void> close();
}

class SgSchedulingRepository implements SgSchedulingBackend {
  SgSchedulingRepository({
    required this.openDatabase,
    required this.sealer,
    required this.targetResolver,
    required this.api,
    required this.scheduler,
    this.bridge,
    int Function()? clockMs,
    Random? random,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch),
       _random = random ?? Random.secure();

  final Future<SgDatabase> Function() openDatabase;
  final SgEnvelopeSealer sealer;
  final SgOutboxTargetResolver targetResolver;
  final SgScheduleApi api;
  final SgReminderScheduler scheduler;
  final SgPlatformBridge? bridge;
  final int Function() clockMs;
  final Random _random;
  Future<SgDatabase>? _dbFuture;

  Future<SgDatabase> _db() => _dbFuture ??= openDatabase();

  String _newId(String prefix, int nowMs) {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final suffix = String.fromCharCodes(
      List<int>.generate(
        4,
        (_) => chars.codeUnitAt(_random.nextInt(chars.length)),
      ),
    );
    final stamp = nowMs.toRadixString(36);
    return '$prefix-$stamp-$suffix';
  }

  SgScheduledMessage _scheduledFromRow(ScheduledMessage row) =>
      SgScheduledMessage(
        id: row.id,
        chatId: row.chatId,
        body: row.body,
        payload: row.payload,
        releaseAtMs: row.releaseAtMs,
        tzOffsetMin: row.tzOffsetMin,
        capsule: row.capsule,
        opensAtMs: row.opensAtMs,
        serverId: row.serverId,
        state: SgScheduleStateWire.fromWire(row.state),
        createdAtMs: row.createdAtMs,
      );

  SgReminder _reminderFromRow(MessageReminder row) => SgReminder(
    id: row.id,
    messageId: row.messageId,
    chatId: row.chatId,
    preview: row.preview,
    remindAtMs: row.remindAtMs,
    state: SgReminderStateWire.fromWire(row.state),
    createdAtMs: row.createdAtMs,
    updatedAtMs: row.updatedAtMs,
  );

  @override
  Future<List<SgScheduledMessage>> loadScheduled(String chatId) async {
    final db = await _db();
    final rows = await (db.select(db.scheduledMessages)
          ..where((t) => t.chatId.equals(chatId))
          ..orderBy([(t) => OrderingTerm.asc(t.releaseAtMs)]))
        .get();
    return rows.map(_scheduledFromRow).toList(growable: false);
  }

  Future<void> _upsertScheduled(
    SgDatabase db,
    SgScheduledMessage message,
  ) async {
    await db
        .into(db.scheduledMessages)
        .insertOnConflictUpdate(
          ScheduledMessagesCompanion.insert(
            id: message.id,
            chatId: message.chatId,
            body: message.body,
            payload: message.payload,
            releaseAtMs: message.releaseAtMs,
            tzOffsetMin: Value(message.tzOffsetMin),
            capsule: Value(message.capsule),
            opensAtMs: Value(message.opensAtMs),
            serverId: Value(message.serverId),
            state: message.state.wireValue,
            createdAtMs: message.createdAtMs,
          ),
        );
  }

  @override
  Future<SgScheduledMessage> scheduleMessage({
    required String chatId,
    required String body,
    required int releaseAtMs,
    required int tzOffsetMin,
    int? opensAtMs,
    required int nowMs,
  }) async {
    final db = await _db();
    final target = await targetResolver(chatId);
    if (target == null) throw const SgPermanentSendError(404, 'no_target');
    final id = _newId('sch', nowMs);
    final capsule = opensAtMs != null;
    final effectiveRelease = capsule ? nowMs : releaseAtMs;
    final wire = SgStoredMessage(
      id: id,
      chatId: chatId,
      direction: SgMessageDirection.outgoing,
      kind: SgMessageKind.text,
      body: body,
      state: SgMessageState.pending,
      createdAtMs: nowMs,
      opensAtMs: capsule ? opensAtMs : null,
    );
    final sealed = await sealer.seal(
      peerUsername: target.username,
      peerDeviceId: target.deviceId,
      plaintext: wire.toWireBytes(),
    );
    final releaseSec = (effectiveRelease + 999) ~/ 1000;
    final base = SgScheduledMessage(
      id: id,
      chatId: chatId,
      body: body,
      payload: sealed,
      releaseAtMs: effectiveRelease,
      tzOffsetMin: tzOffsetMin,
      capsule: capsule,
      opensAtMs: capsule ? opensAtMs : null,
      state: SgScheduleState.failed,
      createdAtMs: nowMs,
    );
    try {
      final upload = await api.create(
        username: target.username,
        idempotencyKey: id,
        envelopes: <Map<String, Object?>>[
          <String, Object?>{
            'device_id': target.deviceId,
            'bytes': base64Encode(sealed),
            'class': 'message',
          },
        ],
        releaseAtSec: releaseSec,
      );
      final saved = SgScheduledMessage(
        id: id,
        chatId: chatId,
        body: body,
        payload: sealed,
        releaseAtMs: upload.releaseAtMs,
        tzOffsetMin: tzOffsetMin,
        capsule: capsule,
        opensAtMs: capsule ? opensAtMs : null,
        serverId: upload.serverId,
        state: SgScheduleState.scheduled,
        createdAtMs: nowMs,
      );
      await _upsertScheduled(db, saved);
      await sealer.confirmDelivered(
        peerUsername: target.username,
        peerDeviceId: target.deviceId,
      );
      return saved;
    } on Object {
      await _upsertScheduled(db, base);
      rethrow;
    }
  }

  @override
  Future<void> cancelScheduled(String scheduledId) async {
    final db = await _db();
    final row =
        await (db.select(
              db.scheduledMessages,
            )..where((t) => t.id.equals(scheduledId)))
            .getSingleOrNull();
    if (row == null) return;
    final serverId = row.serverId;
    if (serverId != null && serverId.isNotEmpty) {
      await api.cancel(scheduleId: serverId);
    }
    await (db.update(db.scheduledMessages)
          ..where((t) => t.id.equals(scheduledId)))
        .write(
          const ScheduledMessagesCompanion(
            state: Value('cancelled'),
            serverId: Value(null),
          ),
        );
  }

  @override
  Future<List<SgReminder>> loadReminders(String chatId) async {
    final db = await _db();
    final rows = await (db.select(db.messageReminders)
          ..where((t) => t.chatId.equals(chatId))
          ..orderBy([(t) => OrderingTerm.asc(t.remindAtMs)]))
        .get();
    return rows.map(_reminderFromRow).toList(growable: false);
  }

  @override
  Future<List<SgReminder>> upcomingReminders({
    required int fromMs,
    int limit = 50,
  }) async {
    final db = await _db();
    final rows = await (db.select(db.messageReminders)
          ..where(
            (t) =>
                t.state.isIn(<String>['pending', 'snoozed']) &
                t.remindAtMs.isBiggerOrEqualValue(fromMs),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.remindAtMs)])
          ..limit(limit))
        .get();
    return rows.map(_reminderFromRow).toList(growable: false);
  }

  @override
  Future<SgReminder> saveReminder({
    required String messageId,
    required String chatId,
    required String preview,
    required int remindAtMs,
    required int nowMs,
  }) async {
    final db = await _db();
    final id = _newId('rem', nowMs);
    final clipped = preview.length > 140 ? preview.substring(0, 140) : preview;
    await db
        .into(db.messageReminders)
        .insert(
          MessageRemindersCompanion.insert(
            id: id,
            messageId: messageId,
            chatId: chatId,
            preview: Value(clipped),
            remindAtMs: remindAtMs,
            state: SgReminderState.pending.wireValue,
            createdAtMs: nowMs,
            updatedAtMs: nowMs,
          ),
        );
    final reminder = SgReminder(
      id: id,
      messageId: messageId,
      chatId: chatId,
      preview: clipped,
      remindAtMs: remindAtMs,
      state: SgReminderState.pending,
      createdAtMs: nowMs,
      updatedAtMs: nowMs,
    );
    await scheduler.schedule(reminder);
    return reminder;
  }

  Future<SgReminder?> _reminder(SgDatabase db, String reminderId) async {
    final row =
        await (db.select(
              db.messageReminders,
            )..where((t) => t.id.equals(reminderId)))
            .getSingleOrNull();
    return row == null ? null : _reminderFromRow(row);
  }

  @override
  Future<void> snoozeReminder(
    String reminderId, {
    required int untilMs,
    required int nowMs,
  }) async {
    final db = await _db();
    final current = await _reminder(db, reminderId);
    if (current == null) return;
    await (db.update(db.messageReminders)
          ..where((t) => t.id.equals(reminderId)))
        .write(
          MessageRemindersCompanion(
            remindAtMs: Value(untilMs),
            state: Value(SgReminderState.snoozed.wireValue),
            updatedAtMs: Value(nowMs),
          ),
        );
    await scheduler.schedule(
      SgReminder(
        id: current.id,
        messageId: current.messageId,
        chatId: current.chatId,
        preview: current.preview,
        remindAtMs: untilMs,
        state: SgReminderState.snoozed,
        createdAtMs: current.createdAtMs,
        updatedAtMs: nowMs,
      ),
    );
  }

  @override
  Future<void> cancelReminder(String reminderId, {required int nowMs}) async {
    final db = await _db();
    final current = await _reminder(db, reminderId);
    if (current == null) return;
    await (db.update(db.messageReminders)
          ..where((t) => t.id.equals(reminderId)))
        .write(
          MessageRemindersCompanion(
            state: Value(SgReminderState.done.wireValue),
            updatedAtMs: Value(nowMs),
          ),
        );
    await scheduler.cancel(reminderId);
  }

  @override
  Future<SgMessageInfo> loadMessageInfo(
    String messageId, {
    List<String> members = const <String>[],
  }) async {
    final db = await _db();
    final message =
        await (db.select(db.messages)..where((t) => t.id.equals(messageId)))
            .getSingleOrNull();
    if (message == null) return SgMessageInfo.empty(messageId);
    final rows = await (db.select(
      db.messageReceipts,
    )..where((t) => t.messageId.equals(messageId))).get();
    final byMember = <String, MessageReceipt>{
      for (final row in rows) row.memberId: row,
    };
    final ids = members.isNotEmpty
        ? List<String>.of(members)
        : byMember.keys.toList();
    if (ids.isEmpty) {
      ids.add(message.chatId);
    }
    final receipts = <String, SgMemberReceipt>{
      for (final id in ids)
        id: SgMemberReceipt(
          memberId: id,
          deliveredAtMs: byMember[id]?.deliveredAtMs,
          readAtMs: byMember[id]?.readAtMs,
        ),
    };
    if (ids.length == 1) {
      final id = ids.first;
      final member = receipts[id]!;
      receipts[id] = SgMemberReceipt(
        memberId: id,
        deliveredAtMs: member.deliveredAtMs ?? message.deliveredAt,
        readAtMs: member.readAtMs ?? message.readAt,
      );
    }
    return sgBuildMessageInfo(
      messageId: messageId,
      sentAtMs: message.createdAt,
      deliveredAtMs: message.deliveredAt,
      readAtMs: message.readAt,
      members: receipts.values.toList(growable: false),
      totalMembers: ids.length,
    );
  }

  @override
  Future<void> recordReceipt({
    required String messageId,
    required String memberId,
    int? deliveredAtMs,
    int? readAtMs,
  }) async {
    final db = await _db();
    final existing =
        await (db.select(db.messageReceipts)..where(
              (t) =>
                  t.messageId.equals(messageId) & t.memberId.equals(memberId),
            ))
            .getSingleOrNull();
    await db
        .into(db.messageReceipts)
        .insertOnConflictUpdate(
          MessageReceiptsCompanion.insert(
            messageId: messageId,
            memberId: memberId,
            deliveredAtMs: Value(
              deliveredAtMs ?? existing?.deliveredAtMs,
            ),
            readAtMs: Value(readAtMs ?? existing?.readAtMs),
          ),
        );
  }

  @override
  Future<SgChatAppearance> loadAppearance(String chatId) async {
    final db = await _db();
    return sgResolveChatAppearance(db: db, chatId: chatId);
  }

  @override
  Future<void> saveAppearance(
    String chatId, {
    required bool perChat,
    String? wallpaperId,
    String? accentId,
  }) async {
    final db = await _db();
    await sgSaveChatAppearance(
      db: db,
      chatId: chatId,
      perChat: perChat,
      wallpaperId: wallpaperId,
      accentId: accentId,
    );
  }

  @override
  Future<bool> messageInfoEnabled() =>
      sgReadMessageInfoEnabled(bridge);

  @override
  Future<void> setMessageInfoEnabled(bool value) async {
    final current = bridge;
    if (current == null) return;
    await sgWriteMessageInfoEnabled(current, value);
  }

  @override
  Future<void> close() async {
    api.close();
  }
}
