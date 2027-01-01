// @summary Message and chat rule models for P07B-S01: per-message rules, chat rules, editable templates, presets, expiry options, honesty lines and the template share file codec.
// SG:RSL-01 — per-message rule toggles, expiry choices and honest stop lines.
// SG:RSL-02 — per-chat rule toggles, default rules and the mutual-agreement gate.
// SG:RSL-03 — rule badges and the "what this does and does not stop" honesty rows.
// SG:RSL-04 — editable, nameable rule templates that share as a theme-style file and bind per Space.
// SG:STE-02 — chat rule option names match the settings catalogue.
// SG:STE-03 — default rule template names match the settings catalogue.
import 'dart:convert';

/// Expiry choices for per-message rules: 30 seconds up to 4 weeks. SG:RSL-01
const List<int> sgRuleExpirySeconds = <int>[
  30,
  5 * 60,
  60 * 60,
  24 * 60 * 60,
  7 * 24 * 60 * 60,
  28 * 24 * 60 * 60,
];

/// Stable template ids for the four built-in templates. SG:RSL-04
const String sgRuleTemplateWhisper = 'whisper';
const String sgRuleTemplateConfidential = 'confidential';
const String sgRuleTemplateEphemeral = 'ephemeral';
const String sgRuleTemplateCustom = 'custom';

/// Default template key stored for STE-03. `none` means no default rules.
const String sgRuleDefaultTemplateKey = 'default_rule_template';
const String sgRuleDefaultTemplateScope = 'global';
const String sgRuleDefaultTemplateTarget = 'default';
const String sgRuleDefaultTemplateNone = 'none';

/// One per-message rule row. SG:RSL-01
class SgMessageRule {
  const SgMessageRule({
    required this.messageId,
    required this.chatId,
    this.allowForward = true,
    this.allowCopy = true,
    this.hideFromSearch = false,
    this.hideFromAi = false,
    this.expireAfterSeconds,
    this.deleteAfterRead = false,
    this.requireUnlock = false,
    this.templateId,
    this.badgeSeen = false,
    required this.createdAtMs,
    required this.updatedAtMs,
  });

  final String messageId;
  final String chatId;
  final bool allowForward;
  final bool allowCopy;
  final bool hideFromSearch;
  final bool hideFromAi;
  final int? expireAfterSeconds;
  final bool deleteAfterRead;
  final bool requireUnlock;
  final String? templateId;
  final bool badgeSeen;
  final int createdAtMs;
  final int updatedAtMs;

  /// True when at least one restriction is active and a badge is warranted.
  bool get hasRules =>
      !allowForward ||
      !allowCopy ||
      hideFromSearch ||
      hideFromAi ||
      expireAfterSeconds != null ||
      deleteAfterRead ||
      requireUnlock;

  /// True when this message carries the Whisper rule set. SG:MSG-17
  bool get isWhisper => templateId == sgRuleTemplateWhisper;

  /// Expiry moment for a message created at [createdAtMs], or null. SG:RSL-01
  int? expiresAtMs(int createdAtMs) {
    final seconds = expireAfterSeconds;
    if (seconds == null || seconds <= 0) return null;
    return createdAtMs + seconds * 1000;
  }

  SgMessageRule copyWith({
    bool? allowForward,
    bool? allowCopy,
    bool? hideFromSearch,
    bool? hideFromAi,
    int? expireAfterSeconds,
    bool clearExpireAfter = false,
    bool? deleteAfterRead,
    bool? requireUnlock,
    String? templateId,
    bool clearTemplate = false,
    bool? badgeSeen,
    int? updatedAtMs,
  }) => SgMessageRule(
    messageId: messageId,
    chatId: chatId,
    allowForward: allowForward ?? this.allowForward,
    allowCopy: allowCopy ?? this.allowCopy,
    hideFromSearch: hideFromSearch ?? this.hideFromSearch,
    hideFromAi: hideFromAi ?? this.hideFromAi,
    expireAfterSeconds: clearExpireAfter
        ? null
        : (expireAfterSeconds ?? this.expireAfterSeconds),
    deleteAfterRead: deleteAfterRead ?? this.deleteAfterRead,
    requireUnlock: requireUnlock ?? this.requireUnlock,
    templateId: clearTemplate ? null : (templateId ?? this.templateId),
    badgeSeen: badgeSeen ?? this.badgeSeen,
    createdAtMs: createdAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
}

/// One per-chat rule row. SG:RSL-02
class SgChatRule {
  const SgChatRule({
    required this.chatId,
    this.blockExport = false,
    this.blockAutoDownload = false,
    this.blockAi = false,
    this.blockForwarding = false,
    this.mutualAgreement = false,
    this.agreedByOther = false,
    this.templateId,
    this.badgeSeen = false,
    required this.updatedAtMs,
  });

  final String chatId;
  final bool blockExport;
  final bool blockAutoDownload;
  final bool blockAi;
  final bool blockForwarding;

  /// When true, tightening a rule waits for the other side to agree. SG:RSL-02
  final bool mutualAgreement;
  final bool agreedByOther;
  final String? templateId;
  final bool badgeSeen;
  final int updatedAtMs;

  /// Number of active chat restrictions shown on the pinned header chip.
  int get activeCount =>
      (blockExport ? 1 : 0) +
      (blockAutoDownload ? 1 : 0) +
      (blockAi ? 1 : 0) +
      (blockForwarding ? 1 : 0);

  bool get hasRules => activeCount > 0;

  /// Tightening is blocked while mutual agreement is on and the other side has
  /// not agreed yet. Loosening a rule is always allowed. SG:RSL-02
  bool tighteningAllowed(SgChatRule next) {
    if (!mutualAgreement || agreedByOther) return true;
    bool loosened(bool before, bool after) => before && !after;
    if (loosened(blockExport, next.blockExport)) return true;
    if (loosened(blockAutoDownload, next.blockAutoDownload)) return true;
    if (loosened(blockAi, next.blockAi)) return true;
    if (loosened(blockForwarding, next.blockForwarding)) return true;
    // No rule got tighter either, so treat as allowed.
    return !(next.blockExport ||
            next.blockAutoDownload ||
            next.blockAi ||
            next.blockForwarding) ||
        (blockExport == next.blockExport &&
            blockAutoDownload == next.blockAutoDownload &&
            blockAi == next.blockAi &&
            blockForwarding == next.blockForwarding &&
            mutualAgreement == next.mutualAgreement);
  }

  SgChatRule copyWith({
    bool? blockExport,
    bool? blockAutoDownload,
    bool? blockAi,
    bool? blockForwarding,
    bool? mutualAgreement,
    bool? agreedByOther,
    String? templateId,
    bool clearTemplate = false,
    bool? badgeSeen,
    int? updatedAtMs,
  }) => SgChatRule(
    chatId: chatId,
    blockExport: blockExport ?? this.blockExport,
    blockAutoDownload: blockAutoDownload ?? this.blockAutoDownload,
    blockAi: blockAi ?? this.blockAi,
    blockForwarding: blockForwarding ?? this.blockForwarding,
    mutualAgreement: mutualAgreement ?? this.mutualAgreement,
    agreedByOther: agreedByOther ?? this.agreedByOther,
    templateId: clearTemplate ? null : (templateId ?? this.templateId),
    badgeSeen: badgeSeen ?? this.badgeSeen,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
}

/// An editable, nameable rule template. SG:RSL-04
class SgRuleTemplate {
  const SgRuleTemplate({
    required this.id,
    required this.name,
    this.allowForward = true,
    this.allowCopy = true,
    this.hideFromSearch = false,
    this.hideFromAi = false,
    this.expireAfterSeconds,
    this.deleteAfterRead = false,
    this.requireUnlock = false,
    this.blockExport = false,
    this.blockAutoDownload = false,
    this.blockAi = false,
    this.blockForwarding = false,
    this.builtin = false,
    this.spaceId,
    required this.createdAtMs,
    required this.updatedAtMs,
  });

  final String id;
  final String name;
  final bool allowForward;
  final bool allowCopy;
  final bool hideFromSearch;
  final bool hideFromAi;
  final int? expireAfterSeconds;
  final bool deleteAfterRead;
  final bool requireUnlock;
  final bool blockExport;
  final bool blockAutoDownload;
  final bool blockAi;
  final bool blockForwarding;
  final bool builtin;
  final String? spaceId;
  final int createdAtMs;
  final int updatedAtMs;

  SgRuleTemplate copyWith({
    String? name,
    bool? allowForward,
    bool? allowCopy,
    bool? hideFromSearch,
    bool? hideFromAi,
    int? expireAfterSeconds,
    bool clearExpireAfter = false,
    bool? deleteAfterRead,
    bool? requireUnlock,
    bool? blockExport,
    bool? blockAutoDownload,
    bool? blockAi,
    bool? blockForwarding,
    String? spaceId,
    bool clearSpace = false,
    int? updatedAtMs,
  }) => SgRuleTemplate(
    id: id,
    name: name ?? this.name,
    allowForward: allowForward ?? this.allowForward,
    allowCopy: allowCopy ?? this.allowCopy,
    hideFromSearch: hideFromSearch ?? this.hideFromSearch,
    hideFromAi: hideFromAi ?? this.hideFromAi,
    expireAfterSeconds: clearExpireAfter
        ? null
        : (expireAfterSeconds ?? this.expireAfterSeconds),
    deleteAfterRead: deleteAfterRead ?? this.deleteAfterRead,
    requireUnlock: requireUnlock ?? this.requireUnlock,
    blockExport: blockExport ?? this.blockExport,
    blockAutoDownload: blockAutoDownload ?? this.blockAutoDownload,
    blockAi: blockAi ?? this.blockAi,
    blockForwarding: blockForwarding ?? this.blockForwarding,
    builtin: builtin,
    spaceId: clearSpace ? null : (spaceId ?? this.spaceId),
    createdAtMs: createdAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
}

/// One honest "stops / does not stop" row for SCR-041. SG:RSL-03
class SgRuleHonestyItem {
  const SgRuleHonestyItem({
    required this.id,
    required this.stopsKey,
    required this.doesNotStopKey,
    required this.exampleKey,
  });

  final String id;
  final String stopsKey;
  final String doesNotStopKey;
  final String exampleKey;
}

/// Honest rows covering every rule plus screenshots and cameras. SG:RSL-03
const List<SgRuleHonestyItem> sgRuleHonestyItems = <SgRuleHonestyItem>[
  SgRuleHonestyItem(
    id: 'forward',
    stopsKey: 'ruleHonestyForwardStops',
    doesNotStopKey: 'ruleHonestyForwardDoesNotStop',
    exampleKey: 'ruleHonestyForwardExample',
  ),
  SgRuleHonestyItem(
    id: 'copy',
    stopsKey: 'ruleHonestyCopyStops',
    doesNotStopKey: 'ruleHonestyCopyDoesNotStop',
    exampleKey: 'ruleHonestyCopyExample',
  ),
  SgRuleHonestyItem(
    id: 'search_ai',
    stopsKey: 'ruleHonestySearchAiStops',
    doesNotStopKey: 'ruleHonestySearchAiDoesNotStop',
    exampleKey: 'ruleHonestySearchAiExample',
  ),
  SgRuleHonestyItem(
    id: 'expiry',
    stopsKey: 'ruleHonestyExpiryStops',
    doesNotStopKey: 'ruleHonestyExpiryDoesNotStop',
    exampleKey: 'ruleHonestyExpiryExample',
  ),
  SgRuleHonestyItem(
    id: 'export',
    stopsKey: 'ruleHonestyExportStops',
    doesNotStopKey: 'ruleHonestyExportDoesNotStop',
    exampleKey: 'ruleHonestyExportExample',
  ),
  SgRuleHonestyItem(
    id: 'auto_download',
    stopsKey: 'ruleHonestyAutoDownloadStops',
    doesNotStopKey: 'ruleHonestyAutoDownloadDoesNotStop',
    exampleKey: 'ruleHonestyAutoDownloadExample',
  ),
  SgRuleHonestyItem(
    id: 'unlock',
    stopsKey: 'ruleHonestyUnlockStops',
    doesNotStopKey: 'ruleHonestyUnlockDoesNotStop',
    exampleKey: 'ruleHonestyUnlockExample',
  ),
  SgRuleHonestyItem(
    id: 'screenshots',
    stopsKey: 'ruleHonestyScreenshotStops',
    doesNotStopKey: 'ruleHonestyScreenshotDoesNotStop',
    exampleKey: 'ruleHonestyScreenshotExample',
  ),
  SgRuleHonestyItem(
    id: 'camera',
    stopsKey: 'ruleHonestyCameraStops',
    doesNotStopKey: 'ruleHonestyCameraDoesNotStop',
    exampleKey: 'ruleHonestyCameraExample',
  ),
];

/// Pretty label key for an expiry choice in seconds. SG:RSL-01
String sgRuleExpiryLabelKey(int seconds) {
  if (seconds == 30) return 'ruleExpiry30s';
  if (seconds == 300) return 'ruleExpiry5m';
  if (seconds == 3600) return 'ruleExpiry1h';
  if (seconds == 86400) return 'ruleExpiry1d';
  if (seconds == 7 * 86400) return 'ruleExpiry1w';
  return 'ruleExpiry4w';
}

/// Built-in templates seeded into a fresh database. SG:RSL-04
List<SgRuleTemplate> sgBuiltInRuleTemplates(int nowMs) => <SgRuleTemplate>[
  SgRuleTemplate(
    id: sgRuleTemplateWhisper,
    name: 'Whisper',
    allowForward: false,
    allowCopy: false,
    hideFromSearch: true,
    hideFromAi: true,
    expireAfterSeconds: 24 * 60 * 60,
    deleteAfterRead: true,
    requireUnlock: true,
    blockExport: true,
    blockAutoDownload: true,
    blockAi: true,
    blockForwarding: true,
    builtin: true,
    createdAtMs: nowMs,
    updatedAtMs: nowMs,
  ),
  SgRuleTemplate(
    id: sgRuleTemplateConfidential,
    name: 'Confidential',
    allowForward: false,
    allowCopy: false,
    hideFromSearch: true,
    hideFromAi: true,
    blockExport: true,
    blockAi: true,
    blockForwarding: true,
    builtin: true,
    createdAtMs: nowMs,
    updatedAtMs: nowMs,
  ),
  SgRuleTemplate(
    id: sgRuleTemplateEphemeral,
    name: 'Ephemeral',
    expireAfterSeconds: 30,
    deleteAfterRead: true,
    builtin: true,
    createdAtMs: nowMs,
    updatedAtMs: nowMs,
  ),
  SgRuleTemplate(
    id: sgRuleTemplateCustom,
    name: 'Custom',
    builtin: true,
    createdAtMs: nowMs,
    updatedAtMs: nowMs,
  ),
];

/// Encodes a template as a theme-style JSON share file. SG:RSL-04
String sgRuleTemplateToFile(SgRuleTemplate template) {
  return const JsonEncoder.withIndent('  ').convert(<String, Object?>{
    'kind': 'sargoshi.rule-template.v1',
    'name': template.name,
    'allow_forward': template.allowForward,
    'allow_copy': template.allowCopy,
    'hide_from_search': template.hideFromSearch,
    'hide_from_ai': template.hideFromAi,
    'expire_after_seconds': template.expireAfterSeconds,
    'delete_after_read': template.deleteAfterRead,
    'require_unlock': template.requireUnlock,
    'block_export': template.blockExport,
    'block_auto_download': template.blockAutoDownload,
    'block_ai': template.blockAi,
    'block_forwarding': template.blockForwarding,
    'space_id': template.spaceId,
  });
}

/// Decodes a shared template file, throwing [FormatException] on bad input.
/// SG:RSL-04
SgRuleTemplate sgRuleTemplateFromFile(String raw, {required int nowMs}) {
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    throw const FormatException('Not valid JSON');
  }
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('Template file must be an object');
  }
  final Map<String, Object?> map = decoded;
  if (map['kind'] != 'sargoshi.rule-template.v1') {
    throw const FormatException('Unsupported template file');
  }
  final name = map['name'];
  if (name is! String || name.trim().isEmpty) {
    throw const FormatException('Template name is required');
  }
  bool flag(String key, bool fallback) {
    final value = map[key];
    return value is bool ? value : fallback;
  }

  final expire = map['expire_after_seconds'];
  if (expire != null &&
      (expire is! int || !sgRuleExpirySeconds.contains(expire))) {
    throw const FormatException('Unsupported expiry value');
  }
  final seconds = expire is int ? expire : null;
  final space = map['space_id'];
  return SgRuleTemplate(
    id: 'import-${nowMs.toRadixString(36)}',
    name: name.trim(),
    allowForward: flag('allow_forward', true),
    allowCopy: flag('allow_copy', true),
    hideFromSearch: flag('hide_from_search', false),
    hideFromAi: flag('hide_from_ai', false),
    expireAfterSeconds: seconds,
    deleteAfterRead: flag('delete_after_read', false),
    requireUnlock: flag('require_unlock', false),
    blockExport: flag('block_export', false),
    blockAutoDownload: flag('block_auto_download', false),
    blockAi: flag('block_ai', false),
    blockForwarding: flag('block_forwarding', false),
    builtin: false,
    spaceId: space is String ? space : null,
    createdAtMs: nowMs,
    updatedAtMs: nowMs,
  );
}
