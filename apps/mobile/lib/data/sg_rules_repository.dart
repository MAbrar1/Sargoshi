// @summary Rules repository over the encrypted database: per-message and per-chat rules, editable templates, default template setting, badge first-sight marks and real enforcement helpers for forward, copy, search, AI, expiry, delete-after-read, export and auto-download.
// SG:RSL-01 — message rules are stored per message and enforced for forward, copy, search, AI, expiry, delete-after-read and unlock.
// SG:RSL-02 — chat rules are stored per chat and enforced for export, auto-download, AI, forwarding and mutual agreement.
// SG:RSL-03 — badge-seen flags persist so badges animate only on first sight.
// SG:RSL-04 — templates are editable, shareable and assignable per Space; STE-03 stores the default template.
// SG:STE-02 — chat rule toggles match the four chat rule options.
// SG:STE-03 — the default template is persisted in setting overrides.
import 'package:drift/drift.dart';

import 'sg_database.dart';
import 'sg_rules_models.dart';

/// Typed rule errors shown by screens. SG:RSL-01 SG:RSL-02
class SgRulesException implements Exception {
  const SgRulesException(this.code);
  final String code;
  @override
  String toString() => 'SgRulesException($code)';
}

/// Backend used by the rules controller. The real code uses
/// [SgRulesRepository]; widget tests use an in-memory double.
abstract interface class SgRulesBackend {
  Future<List<SgRuleTemplate>> loadTemplates({required int nowMs});
  Future<void> saveTemplate(SgRuleTemplate template);
  Future<void> deleteTemplate(String id);
  Future<SgRuleTemplate?> templateById(String id);
  Future<String?> loadDefaultTemplateId();
  Future<void> saveDefaultTemplateId(String? id);
  Future<SgMessageRule?> loadMessageRule(String messageId);
  Future<Map<String, SgMessageRule>> loadMessageRulesForChat(String chatId);
  Future<void> saveMessageRule(SgMessageRule rule);
  Future<SgChatRule> loadChatRule(String chatId);
  Future<void> saveChatRule(SgChatRule rule);
  Future<void> applyTemplateToChat(
    String chatId,
    SgRuleTemplate template, {
    required int nowMs,
  });
  Future<void> applyTemplateToMessage(
    String messageId,
    String chatId,
    SgRuleTemplate template, {
    required int nowMs,
  });
  Future<void> markMessageBadgeSeen(String messageId, {required int nowMs});
  Future<void> markChatBadgeSeen(String chatId, {required int nowMs});
  Future<bool> canForwardMessage(String messageId);
  Future<bool> canCopyMessage(String messageId);
  Future<bool> isHiddenFromSearchMessage(String messageId);
  Future<bool> isEligibleForAi(String messageId, {String? chatId});
  Future<bool> chatBlocks(String chatId, String rule);
  Future<int> enforceExpiry({required int nowMs, String? chatId});
  Future<int> enforceDeleteAfterRead({String? chatId});
}

/// Real repository over the encrypted database. SG:RSL-01 SG:RSL-02 SG:RSL-04
class SgRulesRepository implements SgRulesBackend {
  SgRulesRepository({
    required this.openDatabase,
    int Function()? clockMs,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final Future<SgDatabase> Function() openDatabase;
  final int Function() clockMs;
  Future<SgDatabase>? _dbFuture;

  Future<SgDatabase> _db() => _dbFuture ??= openDatabase();

  SgMessageRule _messageRuleFromRow(MessageRule row) => SgMessageRule(
    messageId: row.messageId,
    chatId: row.chatId,
    allowForward: row.allowForward,
    allowCopy: row.allowCopy,
    hideFromSearch: row.hideFromSearch,
    hideFromAi: row.hideFromAi,
    expireAfterSeconds: row.expireAfterSeconds,
    deleteAfterRead: row.deleteAfterRead,
    requireUnlock: row.requireUnlock,
    templateId: row.templateId,
    badgeSeen: row.badgeSeen,
    createdAtMs: row.createdAtMs,
    updatedAtMs: row.updatedAtMs,
  );

  SgChatRule _chatRuleFromRow(ChatRule row) => SgChatRule(
    chatId: row.chatId,
    blockExport: row.blockExport,
    blockAutoDownload: row.blockAutoDownload,
    blockAi: row.blockAi,
    blockForwarding: row.blockForwarding,
    mutualAgreement: row.mutualAgreement,
    agreedByOther: row.agreedByOther,
    templateId: row.templateId,
    badgeSeen: row.badgeSeen,
    updatedAtMs: row.updatedAtMs,
  );

  SgRuleTemplate _templateFromRow(RuleTemplate row) => SgRuleTemplate(
    id: row.id,
    name: row.name,
    allowForward: row.allowForward,
    allowCopy: row.allowCopy,
    hideFromSearch: row.hideFromSearch,
    hideFromAi: row.hideFromAi,
    expireAfterSeconds: row.expireAfterSeconds,
    deleteAfterRead: row.deleteAfterRead,
    requireUnlock: row.requireUnlock,
    blockExport: row.blockExport,
    blockAutoDownload: row.blockAutoDownload,
    blockAi: row.blockAi,
    blockForwarding: row.blockForwarding,
    builtin: row.builtin,
    spaceId: row.spaceId,
    createdAtMs: row.createdAtMs,
    updatedAtMs: row.updatedAtMs,
  );

  RuleTemplatesCompanion _templateCompanion(SgRuleTemplate template) =>
      RuleTemplatesCompanion.insert(
        id: template.id,
        name: template.name,
        allowForward: Value(template.allowForward),
        allowCopy: Value(template.allowCopy),
        hideFromSearch: Value(template.hideFromSearch),
        hideFromAi: Value(template.hideFromAi),
        expireAfterSeconds: Value(template.expireAfterSeconds),
        deleteAfterRead: Value(template.deleteAfterRead),
        requireUnlock: Value(template.requireUnlock),
        blockExport: Value(template.blockExport),
        blockAutoDownload: Value(template.blockAutoDownload),
        blockAi: Value(template.blockAi),
        blockForwarding: Value(template.blockForwarding),
        builtin: Value(template.builtin),
        spaceId: Value(template.spaceId),
        createdAtMs: template.createdAtMs,
        updatedAtMs: template.updatedAtMs,
      );

  @override
  Future<List<SgRuleTemplate>> loadTemplates({required int nowMs}) async {
    final db = await _db();
    final existing = await db.select(db.ruleTemplates).get();
    if (existing.isEmpty) {
      await db.transaction(() async {
        for (final template in sgBuiltInRuleTemplates(nowMs)) {
          await db
              .into(db.ruleTemplates)
              .insert(templateCompanionFor(template), mode: InsertMode.insertOrIgnore);
        }
      });
    }
    final rows = await (db.select(
      db.ruleTemplates,
    )..orderBy([(t) => OrderingTerm.asc(t.createdAtMs)])).get();
    return rows.map(_templateFromRow).toList(growable: false);
  }

  RuleTemplatesCompanion templateCompanionFor(SgRuleTemplate template) =>
      _templateCompanion(template);

  @override
  Future<void> saveTemplate(SgRuleTemplate template) async {
    final db = await _db();
    await db
        .into(db.ruleTemplates)
        .insertOnConflictUpdate(_templateCompanion(template));
  }

  @override
  Future<void> deleteTemplate(String id) async {
    final db = await _db();
    final row = await (db.select(
      db.ruleTemplates,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return;
    if (row.builtin) {
      throw const SgRulesException('builtin_template');
    }
    await (db.delete(db.ruleTemplates)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<SgRuleTemplate?> templateById(String id) async {
    final db = await _db();
    final row = await (db.select(
      db.ruleTemplates,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _templateFromRow(row);
  }

  @override
  Future<String?> loadDefaultTemplateId() async {
    final db = await _db();
    final map = await db.settingOverridesFor(
      sgRuleDefaultTemplateScope,
      sgRuleDefaultTemplateTarget,
    );
    final value = map[sgRuleDefaultTemplateKey];
    if (value == null || value.isEmpty || value == sgRuleDefaultTemplateNone) {
      return null;
    }
    return value;
  }

  @override
  Future<void> saveDefaultTemplateId(String? id) async {
    final db = await _db();
    if (id == null || id.isEmpty) {
      await db.saveSettingOverride(
        scope: sgRuleDefaultTemplateScope,
        targetId: sgRuleDefaultTemplateTarget,
        key: sgRuleDefaultTemplateKey,
        value: sgRuleDefaultTemplateNone,
      );
      return;
    }
    await db.saveSettingOverride(
      scope: sgRuleDefaultTemplateScope,
      targetId: sgRuleDefaultTemplateTarget,
      key: sgRuleDefaultTemplateKey,
      value: id,
    );
  }

  @override
  Future<SgMessageRule?> loadMessageRule(String messageId) async {
    final db = await _db();
    final row = await (db.select(
      db.messageRules,
    )..where((t) => t.messageId.equals(messageId))).getSingleOrNull();
    return row == null ? null : _messageRuleFromRow(row);
  }

  @override
  Future<Map<String, SgMessageRule>> loadMessageRulesForChat(String chatId) async {
    final db = await _db();
    final rows = await (db.select(
      db.messageRules,
    )..where((t) => t.chatId.equals(chatId))).get();
    return <String, SgMessageRule>{
      for (final row in rows) row.messageId: _messageRuleFromRow(row),
    };
  }

  @override
  Future<void> saveMessageRule(SgMessageRule rule) async {
    final db = await _db();
    await db
        .into(db.messageRules)
        .insertOnConflictUpdate(
          MessageRulesCompanion.insert(
            messageId: rule.messageId,
            chatId: rule.chatId,
            allowForward: Value(rule.allowForward),
            allowCopy: Value(rule.allowCopy),
            hideFromSearch: Value(rule.hideFromSearch),
            hideFromAi: Value(rule.hideFromAi),
            expireAfterSeconds: Value(rule.expireAfterSeconds),
            deleteAfterRead: Value(rule.deleteAfterRead),
            requireUnlock: Value(rule.requireUnlock),
            templateId: Value(rule.templateId),
            badgeSeen: Value(rule.badgeSeen),
            createdAtMs: rule.createdAtMs,
            updatedAtMs: rule.updatedAtMs,
          ),
        );
  }

  @override
  Future<SgChatRule> loadChatRule(String chatId) async {
    final db = await _db();
    final row = await (db.select(
      db.chatRules,
    )..where((t) => t.chatId.equals(chatId))).getSingleOrNull();
    if (row == null) {
      return SgChatRule(chatId: chatId, updatedAtMs: 0);
    }
    return _chatRuleFromRow(row);
  }

  @override
  Future<void> saveChatRule(SgChatRule rule) async {
    final db = await _db();
    await db
        .into(db.chatRules)
        .insertOnConflictUpdate(
          ChatRulesCompanion.insert(
            chatId: rule.chatId,
            blockExport: Value(rule.blockExport),
            blockAutoDownload: Value(rule.blockAutoDownload),
            blockAi: Value(rule.blockAi),
            blockForwarding: Value(rule.blockForwarding),
            mutualAgreement: Value(rule.mutualAgreement),
            agreedByOther: Value(rule.agreedByOther),
            templateId: Value(rule.templateId),
            badgeSeen: Value(rule.badgeSeen),
            updatedAtMs: rule.updatedAtMs,
          ),
        );
  }

  @override
  Future<void> applyTemplateToChat(
    String chatId,
    SgRuleTemplate template, {
    required int nowMs,
  }) async {
    final current = await loadChatRule(chatId);
    final next = current.copyWith(
      blockExport: template.blockExport,
      blockAutoDownload: template.blockAutoDownload,
      blockAi: template.blockAi,
      blockForwarding: template.blockForwarding,
      templateId: template.id,
      updatedAtMs: nowMs,
    );
    await saveChatRule(next);
  }

  @override
  Future<void> applyTemplateToMessage(
    String messageId,
    String chatId,
    SgRuleTemplate template, {
    required int nowMs,
  }) async {
    final existing = await loadMessageRule(messageId);
    final rule = SgMessageRule(
      messageId: messageId,
      chatId: chatId,
      allowForward: template.allowForward,
      allowCopy: template.allowCopy,
      hideFromSearch: template.hideFromSearch,
      hideFromAi: template.hideFromAi,
      expireAfterSeconds: template.expireAfterSeconds,
      deleteAfterRead: template.deleteAfterRead,
      requireUnlock: template.requireUnlock,
      templateId: template.id,
      createdAtMs: existing?.createdAtMs ?? nowMs,
      updatedAtMs: nowMs,
    );
    await saveMessageRule(rule);
  }

  @override
  Future<void> markMessageBadgeSeen(String messageId, {required int nowMs}) async {
    final db = await _db();
    await (db.update(db.messageRules)..where((t) => t.messageId.equals(messageId)))
        .write(
          MessageRulesCompanion(
            badgeSeen: const Value(true),
            updatedAtMs: Value(nowMs),
          ),
        );
  }

  @override
  Future<void> markChatBadgeSeen(String chatId, {required int nowMs}) async {
    final db = await _db();
    await (db.update(db.chatRules)..where((t) => t.chatId.equals(chatId)))
        .write(
          ChatRulesCompanion(
            badgeSeen: const Value(true),
            updatedAtMs: Value(nowMs),
          ),
        );
  }

  @override
  Future<bool> canForwardMessage(String messageId) async {
    final db = await _db();
    final message = await (db.select(db.messages)
          ..where((t) => t.id.equals(messageId)))
        .getSingleOrNull();
    if (message == null) return false;
    final chat = await (db.select(db.chats)
          ..where((t) => t.id.equals(message.chatId)))
        .getSingleOrNull();
    if (chat != null && chat.forwardBlocked) return false;
    final chatRule = await loadChatRule(message.chatId);
    if (chatRule.blockForwarding) return false;
    final rule = await loadMessageRule(messageId);
    if (rule != null && !rule.allowForward) return false;
    return true;
  }

  @override
  Future<bool> canCopyMessage(String messageId) async {
    final rule = await loadMessageRule(messageId);
    if (rule != null && !rule.allowCopy) return false;
    return true;
  }

  @override
  Future<bool> isHiddenFromSearchMessage(String messageId) async {
    final rule = await loadMessageRule(messageId);
    return rule?.hideFromSearch ?? false;
  }

  @override
  Future<bool> isEligibleForAi(String messageId, {String? chatId}) async {
    final db = await _db();
    final rule = await loadMessageRule(messageId);
    if (rule != null && rule.hideFromAi) return false;
    var targetChat = chatId ?? rule?.chatId;
    if (targetChat == null) {
      final message = await (db.select(db.messages)
            ..where((t) => t.id.equals(messageId)))
          .getSingleOrNull();
      targetChat = message?.chatId;
    }
    if (targetChat == null) return true;
    final chatRule = await loadChatRule(targetChat);
    if (chatRule.blockAi) return false;
    return true;
  }

  @override
  Future<bool> chatBlocks(String chatId, String rule) async {
    final chatRule = await loadChatRule(chatId);
    return switch (rule) {
      'export' => chatRule.blockExport,
      'auto_download' => chatRule.blockAutoDownload,
      'ai' => chatRule.blockAi,
      'forwarding' => chatRule.blockForwarding,
      _ => false,
    };
  }

  @override
  Future<int> enforceExpiry({required int nowMs, String? chatId}) async {
    final db = await _db();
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
          'AND m.hidden = 0 '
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

  @override
  Future<int> enforceDeleteAfterRead({String? chatId}) async {
    final db = await _db();
    final chatClause = chatId == null ? '' : 'AND r.chat_id = ?';
    final variables = <Variable<Object>>[
      if (chatId != null) Variable<String>(chatId),
    ];
    final rows = await db
        .customSelect(
          'SELECT m.id AS id FROM message_rules r '
          'JOIN messages m ON m.id = r.message_id '
          'WHERE r.delete_after_read = 1 AND m.hidden = 0 '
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
}
