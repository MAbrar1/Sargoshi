// @summary Chat management models for P07B-S06: light chat lock, smart folder AND/OR rules, mentions and replies filter, needs-reply markers with local habit learning, bulk chat actions with undo, clean-up rules with undo and the STE-22/23/24/25/43 settings.
// SG:ORG-09 SG:ORG-10 SG:ORG-11 SG:ORG-12 SG:ORG-14 SG:ORG-15 SG:STE-22 SG:STE-23 SG:STE-24 SG:STE-25 SG:STE-43 SG:SCR-050 SG:SCR-051 SG:SCR-209 SG:SCR-210
import 'dart:convert';

/// Idle minutes before biometrics are asked again for a light-locked chat.
/// 0 follows the app lock idle time. SG:ORG-09 STE-22
const List<int> sgChatLockIdleOptions = <int>[0, 1, 5, 15, 30];

/// Metadata for `Chat lock (light)` from settings.csv. SG:STE-22 ORG-09
abstract final class SgChatLockSetting {
  static const String id = 'STE-22';
  static const String groupLetter = 'E';
  static const String group = 'Chats';
  static const String labelKey = 'ste22Label';
  static const String scope = 'C';
  static const String featureId = 'ORG-09';
  static const String settingText = 'Chat lock (light)';
  static const String optionsText = 'Off, On per chat';
  static const String defaultValueText = 'Off';
  static const bool defaultValue = false;
}

/// Metadata for `Smart folders` from settings.csv. SG:STE-23 ORG-10
abstract final class SgSmartFolderSetting {
  static const String id = 'STE-23';
  static const String groupLetter = 'E';
  static const String group = 'Chats';
  static const String labelKey = 'ste23Label';
  static const String scope = 'G';
  static const String featureId = 'ORG-10';
  static const String settingText = 'Smart folders';
  static const String optionsText = 'Create, rules';
  static const String defaultValueText = 'None';
}

/// Metadata for `Mentions and replies filter`. SG:STE-24 ORG-11
abstract final class SgMentionsFilterSetting {
  static const String id = 'STE-24';
  static const String groupLetter = 'E';
  static const String group = 'Chats';
  static const String labelKey = 'ste24Label';
  static const String scope = 'G';
  static const String featureId = 'ORG-11';
  static const String settingText = 'Mentions and replies filter';
  static const String optionsText = 'On, Off';
  static const String defaultValueText = 'On';
  static const bool defaultValue = true;
}

/// Metadata for `Needs-reply markers`. SG:STE-25 ORG-12
abstract final class SgNeedsReplySetting {
  static const String id = 'STE-25';
  static const String groupLetter = 'E';
  static const String group = 'Chats';
  static const String labelKey = 'ste25Label';
  static const String scope = 'G';
  static const String featureId = 'ORG-12';
  static const String settingText = 'Needs-reply markers';
  static const String optionsText = 'On, Off';
  static const String defaultValueText = 'On';
  static const bool defaultValue = true;
}

/// Metadata for `Auto-archive inactive chats`. SG:STE-43 ORG-15
abstract final class SgAutoArchiveSetting {
  static const String id = 'STE-43';
  static const String groupLetter = 'E';
  static const String group = 'Chats';
  static const String labelKey = 'ste43Label';
  static const String scope = 'G';
  static const String featureId = 'ORG-15';
  static const String settingText = 'Auto-archive inactive chats';
  static const String optionsText = 'Off, 30, 90, 180 days';
  static const String defaultValueText = 'Off';
  static const int defaultValue = 0;
  static const List<int> options = <int>[0, 30, 90, 180];
}

/// Setting keys stored in `setting_overrides` under scope `global`.
/// SG:STE-24 STE-25 STE-43 ORG-12
abstract final class SgChatManagementKeys {
  static const String mentionsFilter = 'chat_mentions_filter';
  static const String needsReply = 'chat_needs_reply';
  static const String autoArchiveDays = 'chat_auto_archive_days';
  static const String needsReplyHabits = 'needs_reply_habits_ms';
  static const String needsReplyQuickReplies = 'needs_reply_quick_replies';
}

/// Light lock state of one chat. Locks hide the chat behind app unlock and
/// biometrics without moving it to the Vault. SG:ORG-09 STE-22
class SgChatLock {
  const SgChatLock({
    required this.chatId,
    required this.locked,
    this.idleMinutes = 0,
    this.neutralRow = false,
    this.unlockedAtMs = 0,
  });

  final String chatId;
  final bool locked;
  final int idleMinutes;
  final bool neutralRow;
  final int unlockedAtMs;

  /// True when the lock is active and the unlocked window has expired, so a
  /// biometric check is needed before the chat opens. SG:ORG-09
  bool needsReauthAt(int nowMs) {
    if (!locked) return false;
    if (idleMinutes <= 0) return false;
    if (unlockedAtMs <= 0) return true;
    return nowMs - unlockedAtMs >= idleMinutes * 60 * 1000;
  }
}

/// Rule match mode for smart folders: all (AND) or any (OR). SG:ORG-10
enum SgSmartRuleMatch { all, any }

/// Facts the smart folder rules test against one chat. SG:ORG-10
class SgSmartChatFacts {
  const SgSmartChatFacts({
    required this.chatId,
    this.unread = false,
    this.mentions = false,
    this.isGroup = false,
    this.isPerson = false,
    this.labelIds = const <String>[],
  });

  final String chatId;
  final bool unread;
  final bool mentions;
  final bool isGroup;
  final bool isPerson;
  final List<String> labelIds;
}

/// AND/OR smart folder rule over unread, mentions, groups, people and labels.
/// SG:ORG-10 STE-23
class SgSmartRule {
  const SgSmartRule({
    this.match = SgSmartRuleMatch.all,
    this.fields = const <String>[],
    this.labelIds = const <String>[],
  });

  static const List<String> fieldIds = <String>[
    'unread',
    'mentions',
    'groups',
    'people',
    'labels',
  ];

  final SgSmartRuleMatch match;
  final List<String> fields;
  final List<String> labelIds;

  bool get isEmpty => fields.isEmpty;

  bool matches(SgSmartChatFacts facts) {
    if (fields.isEmpty) return false;
    bool test(String field) => switch (field) {
      'unread' => facts.unread,
      'mentions' => facts.mentions,
      'groups' => facts.isGroup,
      'people' => facts.isPerson,
      'labels' =>
        labelIds.isNotEmpty &&
            labelIds.any((id) => facts.labelIds.contains(id)),
      _ => false,
    };
    if (match == SgSmartRuleMatch.all) return fields.every(test);
    return fields.any(test);
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'match': match.name,
    'fields': fields,
    'labelIds': labelIds,
  };

  String encode() => jsonEncode(toJson());

  static SgSmartRule? decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final data = jsonDecode(raw);
      if (data is! Map<String, Object?>) return null;
      final matchName = data['match'] as String? ?? 'all';
      final fields = (data['fields'] as List<Object?>? ?? const <Object?>[])
          .whereType<String>()
          .where(fieldIds.contains)
          .toList();
      final labels = (data['labelIds'] as List<Object?>? ?? const <Object?>[])
          .whereType<String>()
          .toList();
      return SgSmartRule(
        match: matchName == 'any' ? SgSmartRuleMatch.any : SgSmartRuleMatch.all,
        fields: fields,
        labelIds: labels,
      );
    } on Object {
      return null;
    }
  }
}

/// Smart folder saved in `chat_folders` with its rule, preview count and
/// Today pin. SG:ORG-10 SCR-050
class SgSmartFolder {
  const SgSmartFolder({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.sortOrder,
    required this.rule,
    required this.pinnedToToday,
    required this.createdAtMs,
    required this.updatedAtMs,
  });

  final String id;
  final String name;
  final String icon;
  final String color;
  final int sortOrder;
  final SgSmartRule rule;
  final bool pinnedToToday;
  final int createdAtMs;
  final int updatedAtMs;
}

/// One row of the mentions and replies filter with its jump target.
/// SG:ORG-11
class SgMentionReplyItem {
  const SgMentionReplyItem({
    required this.messageId,
    required this.chatId,
    required this.chatTitle,
    required this.isMention,
    required this.isReply,
    required this.body,
    required this.createdAtMs,
  });

  final String messageId;
  final String chatId;
  final String chatTitle;
  final bool isMention;
  final bool isReply;
  final String body;
  final int createdAtMs;

  String get preview => body.trim().isEmpty ? chatTitle : body.trim();
}

/// One chat that waits for your reply. SG:ORG-12
class SgNeedsReplyItem {
  const SgNeedsReplyItem({
    required this.chatId,
    required this.chatTitle,
    required this.preview,
    required this.lastMessageAtMs,
    required this.waitedMs,
    required this.dueNow,
  });

  final String chatId;
  final String chatTitle;
  final String preview;
  final int lastMessageAtMs;
  final int waitedMs;
  final bool dueNow;
}

/// Default learned threshold before a needs-reply marker appears: 2 hours.
/// SG:ORG-12
const int sgNeedsReplyDefaultMs = 2 * 60 * 60 * 1000;
const int sgNeedsReplyMinMs = 5 * 60 * 1000;
const int sgNeedsReplyMaxMs = 24 * 60 * 60 * 1000;

/// Learns a local reply threshold from recorded reply delays. Median of the
/// samples, clamped between 5 minutes and 24 hours. SG:ORG-12
int sgLearnedReplyDelayMs(Iterable<int> samples) {
  final sorted = samples.where((value) => value > 0).toList()..sort();
  if (sorted.isEmpty) return sgNeedsReplyDefaultMs;
  final middle = sorted.length ~/ 2;
  final median = sorted.length.isOdd
      ? sorted[middle]
      : (sorted[middle - 1] + sorted[middle]) ~/ 2;
  return median.clamp(sgNeedsReplyMinMs, sgNeedsReplyMaxMs);
}

List<int> sgDecodeHabits(String? raw) {
  if (raw == null || raw.trim().isEmpty) return <int>[];
  return raw
      .split(',')
      .map((part) => int.tryParse(part.trim()))
      .whereType<int>()
      .toList();
}

String sgEncodeHabits(Iterable<int> samples) =>
    samples.take(20).join(',');

/// Actions offered by the bulk chat action bar. SG:ORG-14 SCR-209
enum SgBulkAction { archive, unarchive, mute, unmute, markRead, label, moveFolder }

/// Previous state of one chat so a bulk action can be undone. SG:ORG-14
class SgChatBulkUndo {
  const SgChatBulkUndo({
    required this.action,
    required this.previous,
  });

  final SgBulkAction action;
  final Map<String, SgChatBulkState> previous;
}

class SgChatBulkState {
  const SgChatBulkState({
    required this.archived,
    required this.muteUntilMs,
    required this.muteUntilRead,
    required this.markedUnread,
    required this.unreadCount,
    required this.folderId,
    required this.labelIds,
  });

  final bool archived;
  final int muteUntilMs;
  final bool muteUntilRead;
  final bool markedUnread;
  final int unreadCount;
  final String? folderId;
  final List<String> labelIds;
}

/// One clean-up suggestion: an inactive chat or a large media item.
/// SG:ORG-15 SCR-210
class SgCleanupSuggestion {
  const SgCleanupSuggestion({
    required this.kind,
    required this.id,
    required this.chatId,
    required this.title,
    required this.detailMs,
    this.sizeBytes = 0,
  });

  /// `chat` for an inactive chat, `media` for a large attachment.
  final String kind;
  final String id;
  final String chatId;
  final String title;
  final int detailMs;
  final int sizeBytes;
}

/// Snapshot that makes an auto-archive or media clean-up undoable.
/// SG:ORG-15
class SgCleanupUndo {
  const SgCleanupUndo({
    this.archivedChatIds = const <String>[],
    this.clearedMedia = const <SgClearedMedia>[],
  });

  final List<String> archivedChatIds;
  final List<SgClearedMedia> clearedMedia;
}

class SgClearedMedia {
  const SgClearedMedia({
    required this.id,
    required this.chatId,
    required this.messageId,
    required this.kind,
    required this.name,
    required this.path,
    required this.sizeBytes,
    required this.durationMs,
    required this.createdAtMs,
  });

  final String id;
  final String chatId;
  final String? messageId;
  final String kind;
  final String name;
  final String? path;
  final int sizeBytes;
  final int? durationMs;
  final int createdAtMs;
}

/// Large media threshold for clean-up suggestions (25 MB). SG:ORG-15
const int sgLargeMediaThresholdBytes = 25 * 1024 * 1024;

/// Formats a byte size for clean-up rows. SG:ORG-15 SCR-210
String sgFormatBytes(int bytes) {
  if (bytes >= 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
  if (bytes >= 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  if (bytes >= 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '$bytes B';
}
