// @summary Database-level rule queries shared by the rules repository and the messaging repository: forward checks, expiry, delete-after-read, read stamping on incoming messages, next expiry time and per-chat default template.
// SG:RSL-01 — expiry and delete-after-read trigger from message read and time events as well as chat open.
// SG:RSL-02 — chat export, auto-download, AI and forwarding gates read the same rows everywhere.
// SG:MSG-35 — forwarding checks per-message and per-chat rules before a forward leaves.
// SG:MSG-17 — the per-chat default rule template stores the Whisper default for one chat.
import 'package:drift/drift.dart';

import 'sg_database.dart';
import 'sg_messaging_models.dart';
import 'sg_rules_models.dart';

/// Setting-overrides key for the default rule template of one chat. SG:MSG-17
const String sgChatDefaultTemplateKey = 'chat_default_rule_template';
const String sgChatDefaultTemplateScope = 'chat';

/// True when a message can be forwarded: chat legacy flag off, chat rule off,
/// message rule allows forward. SG:RSL-02 SG:MSG-35
Future<bool> sgMessageAllowsForward(SgDatabase db, String messageId) async {
  final message = await (db.select(
    db.messages,
  )..where((t) => t.id.equals(messageId))).getSingleOrNull();
  if (message == null) return false;
  final chat = await (db.select(
    db.chats,
  )..where((t) => t.id.equals(message.chatId))).getSingleOrNull();
  if (chat != null && chat.forwardBlocked) return false;
  final chatRule = await (db.select(
    db.chatRules,
  )..where((t) => t.chatId.equals(message.chatId))).getSingleOrNull();
  if (chatRule != null && chatRule.blockForwarding) return false;
  final rule = await (db.select(
    db.messageRules,
  )..where((t) => t.messageId.equals(messageId))).getSingleOrNull();
  if (rule != null && !rule.allowForward) return false;
  return true;
}

/// True when a chat rule blocks the named action. SG:RSL-02
Future<bool> sgChatRuleBlocks(SgDatabase db, String chatId, String rule) async {
  final row = await (db.select(
    db.chatRules,
  )..where((t) => t.chatId.equals(chatId))).getSingleOrNull();
  if (row == null) return false;
  return switch (rule) {
    'export' => row.blockExport,
    'auto_download' => row.blockAutoDownload,
    'ai' => row.blockAi,
    'forwarding' => row.blockForwarding,
    _ => false,
  };
}

/// Chat ids whose chat rule blocks forwarding. SG:MSG-35
Future<Set<String>> sgChatsBlockingForwarding(
  SgDatabase db,
  Iterable<String> chatIds,
) async {
  final ids = chatIds.toSet();
  if (ids.isEmpty) return const <String>{};
  final rows = await (db.select(
    db.chatRules,
  )..where((t) => t.chatId.isIn(ids))).get();
  return <String>{
    for (final row in rows)
      if (row.blockForwarding) row.chatId,
  };
}

/// Clears the kept-copy flag once an approved keep duration has ended. A
/// forever keep (duration 0) is never cleared. SG:MSG-23
Future<int> sgExpireKeptCopies(
  SgDatabase db, {
  required int nowMs,
  String? chatId,
}) async {
  final chatClause = chatId == null ? '' : 'AND kr.chat_id = ?';
  final variables = <Variable<Object>>[
    Variable<int>(nowMs),
    if (chatId != null) Variable<String>(chatId),
  ];
  final rows = await db
      .customSelect(
        'SELECT m.id AS id FROM keep_requests kr '
        'JOIN messages m ON m.id = kr.message_id '
        "WHERE kr.state = 'approved' AND kr.duration_seconds > 0 "
        'AND m.kept_copy = 1 '
        'AND (COALESCE(kr.decided_at_ms, kr.asked_at_ms) + '
        'kr.duration_seconds * 1000) <= ? '
        '$chatClause',
        variables: variables,
      )
      .get();
  if (rows.isEmpty) return 0;
  await db.transaction(() async {
    for (final row in rows) {
      final id = row.read<String>('id');
      await (db.update(db.messages)..where((t) => t.id.equals(id))).write(
        const MessagesCompanion(keptCopy: Value(false)),
      );
    }
  });
  return rows.length;
}

/// Hides every expired message (optionally only in one chat). SG:RSL-01
Future<int> sgEnforceExpiry(
  SgDatabase db, {
  required int nowMs,
  String? chatId,
}) async {
  await sgExpireKeptCopies(db, nowMs: nowMs, chatId: chatId);
  final chatClause = chatId == null ? '' : 'AND r.chat_id = ?';
  final variables = <Variable<Object>>[
    if (chatId != null) Variable<String>(chatId),
    Variable<int>(nowMs),
  ];
  final rows = await db
      .customSelect(
        'SELECT m.id AS id FROM message_rules r '
        'JOIN messages m ON m.id = r.message_id '
        'WHERE r.expire_after_seconds IS NOT NULL '
        'AND r.expire_after_seconds > 0 '
        'AND m.hidden = 0 AND m.kept_copy = 0 '
        '$chatClause '
        'AND (m.created_at + r.expire_after_seconds * 1000) <= ?',
        variables: variables,
      )
      .get();
  if (rows.isEmpty) return 0;
  await db.transaction(() async {
    for (final row in rows) {
      final id = row.read<String>('id');
      await (db.update(db.messages)..where((t) => t.id.equals(id))).write(
        const MessagesCompanion(hidden: Value(true)),
      );
    }
  });
  return rows.length;
}

/// Earliest expiry moment for visible ruled messages in a chat. SG:RSL-01
Future<int?> sgNextRuleExpiryMs(SgDatabase db, String chatId) async {
  final row = await db
      .customSelect(
        'SELECT MIN(deadline) AS next_ms FROM ('
        'SELECT m.created_at + r.expire_after_seconds * 1000 AS deadline '
        'FROM message_rules r JOIN messages m ON m.id = r.message_id '
        'WHERE r.chat_id = ? AND r.expire_after_seconds IS NOT NULL '
        'AND r.expire_after_seconds > 0 AND m.hidden = 0 AND m.kept_copy = 0 '
        'UNION ALL '
        'SELECT COALESCE(kr.decided_at_ms, kr.asked_at_ms) + '
        'kr.duration_seconds * 1000 AS deadline '
        'FROM keep_requests kr JOIN messages m ON m.id = kr.message_id '
        "WHERE kr.chat_id = ? AND kr.state = 'approved' "
        'AND kr.duration_seconds > 0 AND m.kept_copy = 1)',
        variables: <Variable<Object>>[
          Variable<String>(chatId),
          Variable<String>(chatId),
        ],
      )
      .getSingleOrNull();
  if (row == null) return null;
  final value = row.data['next_ms'];
  return value is int ? value : null;
}

/// Hides every read message whose rule says delete after read. SG:RSL-01
Future<int> sgEnforceDeleteAfterRead(SgDatabase db, {String? chatId}) async {
  final chatClause = chatId == null ? '' : 'AND r.chat_id = ?';
  final variables = <Variable<Object>>[
    if (chatId != null) Variable<String>(chatId),
  ];
  final rows = await db
      .customSelect(
        'SELECT m.id AS id FROM message_rules r '
        'JOIN messages m ON m.id = r.message_id '
        'WHERE r.delete_after_read = 1 AND m.hidden = 0 AND m.kept_copy = 0 '
        'AND m.read_at IS NOT NULL '
        '$chatClause',
        variables: variables,
      )
      .get();
  if (rows.isEmpty) return 0;
  await db.transaction(() async {
    for (final row in rows) {
      final id = row.read<String>('id');
      await (db.update(db.messages)..where((t) => t.id.equals(id))).write(
        const MessagesCompanion(hidden: Value(true)),
      );
    }
  });
  return rows.length;
}

/// Hides one message when it has a delete-after-read rule. Used when a read
/// receipt lands for an outgoing message. SG:RSL-01
Future<int> sgHideIfDeleteAfterRead(SgDatabase db, String messageId) async {
  final rule = await (db.select(
    db.messageRules,
  )..where((t) => t.messageId.equals(messageId))).getSingleOrNull();
  if (rule == null || !rule.deleteAfterRead) return 0;
  final changed =
      await (db.update(db.messages)
            ..where((t) => t.id.equals(messageId) & t.hidden.equals(false)))
          .write(const MessagesCompanion(hidden: Value(true)));
  return changed;
}

/// Stamps incoming messages in a chat as read and returns the count. Runs when
/// the chat is opened or read, before delete-after-read enforcement. SG:RSL-01
Future<int> sgMarkChatMessagesRead(
  SgDatabase db,
  String chatId, {
  required int nowMs,
}) async {
  final rows = await db
      .customSelect(
        "SELECT id FROM messages WHERE chat_id = ? AND direction = 'incoming' "
        "AND kind IN ('text', 'contact', 'voice') "
        'AND read_at IS NULL AND hidden = 0 '
        "AND state NOT IN ('failed', 'cancelled')",
        variables: <Variable<Object>>[Variable<String>(chatId)],
      )
      .get();
  if (rows.isEmpty) return 0;
  await db.transaction(() async {
    for (final row in rows) {
      final id = row.read<String>('id');
      await (db.update(db.messages)..where((t) => t.id.equals(id))).write(
        MessagesCompanion(
          readAt: Value(nowMs),
          state: const Value('read'),
        ),
      );
    }
  });
  return rows.length;
}

/// Reads the newest visible message in a chat for the Peek overlay without
/// any write, read stamp or receipt. SG:MSG-34
Future<SgStoredMessage?> sgPeekLatestMessage(
  SgDatabase db,
  String chatId,
) async {
  final rows =
      await (db.select(db.messages)
            ..where(
              (t) =>
                  t.chatId.equals(chatId) &
                  t.hidden.equals(false) &
                  t.kind.isIn(const <String>['text', 'contact', 'voice']),
            )
            ..orderBy([
              (t) => OrderingTerm.desc(t.createdAt),
              (t) => OrderingTerm.desc(t.id),
            ])
            ..limit(1))
          .get();
  if (rows.isEmpty) return null;
  final row = rows.first;
  return SgStoredMessage(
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
  );
}

/// Loads the per-chat default rule template id. SG:MSG-17
Future<String?> sgLoadChatDefaultTemplateId(
  SgDatabase db,
  String chatId,
) async {
  final map = await db.settingOverridesFor(sgChatDefaultTemplateScope, chatId);
  final value = map[sgChatDefaultTemplateKey];
  if (value == null || value.isEmpty || value == sgRuleDefaultTemplateNone) {
    return null;
  }
  return value;
}

/// Saves the per-chat default rule template id. SG:MSG-17
Future<void> sgSaveChatDefaultTemplateId(
  SgDatabase db,
  String chatId,
  String? id,
) async {
  await db.saveSettingOverride(
    scope: sgChatDefaultTemplateScope,
    targetId: chatId,
    key: sgChatDefaultTemplateKey,
    value: id == null || id.isEmpty ? sgRuleDefaultTemplateNone : id,
  );
}
