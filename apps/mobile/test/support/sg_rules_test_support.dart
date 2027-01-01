// @summary In-memory rules backend used only by widget tests for P07B-S01: message rules, chat rules, templates, default template, badges and enforcement counters.
// SG:RSL-01 SG:RSL-02 SG:RSL-03 SG:RSL-04 SG:STE-02 SG:STE-03
import 'package:sargoshi/data/sg_rules_models.dart';
import 'package:sargoshi/data/sg_rules_repository.dart';

class FakeRulesBackend implements SgRulesBackend {
  FakeRulesBackend({
    List<SgRuleTemplate>? templates,
    this.defaultTemplateId,
    Map<String, SgMessageRule>? messageRules,
    Map<String, SgChatRule>? chatRules,
    Map<String, int>? messageCreatedAtMs,
    Set<String>? messageRead,
  }) : templates = List<SgRuleTemplate>.of(
         templates ?? const <SgRuleTemplate>[],
       ),
       messageRules = <String, SgMessageRule>{...?messageRules},
       chatRules = <String, SgChatRule>{...?chatRules},
       messageCreatedAtMs = <String, int>{...?messageCreatedAtMs},
       messageRead = <String>{...?messageRead};

  List<SgRuleTemplate> templates;
  String? defaultTemplateId;
  final Map<String, String?> chatDefaultTemplates = <String, String?>{};
  Map<String, SgMessageRule> messageRules;
  Map<String, SgChatRule> chatRules;
  Map<String, int> messageCreatedAtMs;
  Set<String> messageRead;
  final Set<String> hiddenMessageIds = <String>{};
  final Set<String> seenMessages = <String>{};
  final Set<String> seenChats = <String>{};
  Object? loadError;
  Object? saveError;

  void _check() {
    final error = loadError;
    if (error != null) throw error;
  }

  @override
  Future<List<SgRuleTemplate>> loadTemplates({required int nowMs}) async {
    _check();
    if (templates.isEmpty) {
      templates = List<SgRuleTemplate>.of(sgBuiltInRuleTemplates(nowMs));
    }
    return List<SgRuleTemplate>.of(templates);
  }

  @override
  Future<void> saveTemplate(SgRuleTemplate template) async {
    templates.removeWhere((item) => item.id == template.id);
    templates.add(template);
  }

  @override
  Future<void> deleteTemplate(String id) async {
    templates.removeWhere((item) => item.id == id);
  }

  @override
  Future<SgRuleTemplate?> templateById(String id) async {
    for (final template in templates) {
      if (template.id == id) return template;
    }
    return null;
  }

  @override
  Future<String?> loadDefaultTemplateId() async {
    _check();
    return defaultTemplateId;
  }

  @override
  Future<void> saveDefaultTemplateId(String? id) async {
    defaultTemplateId = id;
  }

  @override
  Future<SgMessageRule?> loadMessageRule(String messageId) async {
    _check();
    return messageRules[messageId];
  }

  @override
  Future<Map<String, SgMessageRule>> loadMessageRulesForChat(
    String chatId,
  ) async {
    _check();
    return <String, SgMessageRule>{
      for (final entry in messageRules.entries)
        if (entry.value.chatId == chatId) entry.key: entry.value,
    };
  }

  @override
  Future<void> saveMessageRule(SgMessageRule rule) async {
    final error = saveError;
    if (error != null) throw error;
    messageRules[rule.messageId] = rule;
  }

  @override
  Future<SgChatRule> loadChatRule(String chatId) async {
    _check();
    return chatRules[chatId] ?? SgChatRule(chatId: chatId, updatedAtMs: 0);
  }

  @override
  Future<void> saveChatRule(SgChatRule rule) async {
    final error = saveError;
    if (error != null) throw error;
    chatRules[rule.chatId] = rule;
  }

  @override
  Future<void> applyTemplateToChat(
    String chatId,
    SgRuleTemplate template, {
    required int nowMs,
  }) async {
    final current =
        chatRules[chatId] ?? SgChatRule(chatId: chatId, updatedAtMs: 0);
    chatRules[chatId] = current.copyWith(
      blockExport: template.blockExport,
      blockAutoDownload: template.blockAutoDownload,
      blockAi: template.blockAi,
      blockForwarding: template.blockForwarding,
      templateId: template.id,
      updatedAtMs: nowMs,
    );
  }

  @override
  Future<void> applyTemplateToMessage(
    String messageId,
    String chatId,
    SgRuleTemplate template, {
    required int nowMs,
  }) async {
    final existing = messageRules[messageId];
    messageRules[messageId] = SgMessageRule(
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
  }

  @override
  Future<void> markMessageBadgeSeen(
    String messageId, {
    required int nowMs,
  }) async {
    seenMessages.add(messageId);
    final rule = messageRules[messageId];
    if (rule != null) {
      messageRules[messageId] = rule.copyWith(
        badgeSeen: true,
        updatedAtMs: nowMs,
      );
    }
  }

  @override
  Future<void> markChatBadgeSeen(String chatId, {required int nowMs}) async {
    seenChats.add(chatId);
    final rule = chatRules[chatId];
    if (rule != null) {
      chatRules[chatId] = rule.copyWith(badgeSeen: true, updatedAtMs: nowMs);
    }
  }

  String? _chatForMessage(String messageId) => messageRules[messageId]?.chatId;

  @override
  Future<bool> canForwardMessage(String messageId) async {
    final rule = messageRules[messageId];
    if (rule != null && !rule.allowForward) return false;
    final chatId = _chatForMessage(messageId);
    if (chatId != null && (chatRules[chatId]?.blockForwarding ?? false)) {
      return false;
    }
    return true;
  }

  @override
  Future<bool> canCopyMessage(String messageId) async {
    final rule = messageRules[messageId];
    if (rule != null && !rule.allowCopy) return false;
    return true;
  }

  @override
  Future<bool> isHiddenFromSearchMessage(String messageId) async =>
      messageRules[messageId]?.hideFromSearch ?? false;

  @override
  Future<bool> isEligibleForAi(String messageId, {String? chatId}) async {
    final rule = messageRules[messageId];
    if (rule != null && rule.hideFromAi) return false;
    final target = chatId ?? rule?.chatId;
    if (target != null && (chatRules[target]?.blockAi ?? false)) return false;
    return true;
  }

  @override
  Future<bool> chatBlocks(String chatId, String rule) async {
    final cr = chatRules[chatId];
    if (cr == null) return false;
    return switch (rule) {
      'export' => cr.blockExport,
      'auto_download' => cr.blockAutoDownload,
      'ai' => cr.blockAi,
      'forwarding' => cr.blockForwarding,
      _ => false,
    };
  }

  @override
  Future<int?> nextExpiryMs(String chatId) async {
    int? earliest;
    for (final rule in messageRules.values) {
      if (rule.chatId != chatId) continue;
      final seconds = rule.expireAfterSeconds;
      final created = messageCreatedAtMs[rule.messageId];
      if (seconds == null || created == null) continue;
      if (hiddenMessageIds.contains(rule.messageId)) continue;
      final at = created + seconds * 1000;
      if (earliest == null || at < earliest) earliest = at;
    }
    return earliest;
  }

  @override
  Future<String?> loadChatDefaultTemplateId(String chatId) async =>
      chatDefaultTemplates[chatId];

  @override
  Future<void> saveChatDefaultTemplateId(String chatId, String? id) async {
    chatDefaultTemplates[chatId] = id;
  }

  @override
  Future<int> enforceExpiry({required int nowMs, String? chatId}) async {
    var count = 0;
    for (final rule in messageRules.values) {
      if (chatId != null && rule.chatId != chatId) continue;
      final seconds = rule.expireAfterSeconds;
      final created = messageCreatedAtMs[rule.messageId];
      if (seconds == null || created == null) continue;
      if (created + seconds * 1000 <= nowMs &&
          hiddenMessageIds.add(rule.messageId)) {
        count++;
      }
    }
    return count;
  }

  @override
  Future<int> enforceDeleteAfterRead({String? chatId}) async {
    var count = 0;
    for (final rule in messageRules.values) {
      if (chatId != null && rule.chatId != chatId) continue;
      if (!rule.deleteAfterRead) continue;
      if (!messageRead.contains(rule.messageId)) continue;
      if (hiddenMessageIds.add(rule.messageId)) count++;
    }
    return count;
  }
}
