// @summary Chat list domain models for P07A-S02: density, pin, mute, archive, folder, Space, unread and swipe models with settings metadata and paging cursors.
// SG:PRF-04 — cursor paging models for the chat list and message list.
// SG:ORG-13 — Compact, Comfortable and Cards density with a global and per-Space choice.
// SG:ORG-01 — pin up to five chats, mute presets with until-I-read, archive and mention unarchive.
// SG:ORG-02 — folders with icons, colours, unread counts and auto-rules.
// SG:ORG-05 — swappable swipe actions with first-use preview and accessible alternatives.
// SG:ORG-07 — mark as unread and label colour for the unread dot.
// SG:ORG-08 — many colour labels per chat: label ids and dot colours on each summary, label smart-folder rule.
// SG:STE-12 — Archived chats setting metadata and persisted value.
// SG:STE-13 — Chat folders setting metadata.
// SG:STF-03 — Mute setting metadata and presets.
// SG:STE-30 — Chat list density setting metadata and persisted value.
import '../platform/sg_platform_bridge.dart';

/// Maximum number of pinned chats. SG:ORG-01
const int sgPinLimit = 5;

/// Default number of chats read per page. SG:PRF-04
const int sgChatPageSize = 30;

/// Space that every chat starts in. SPC-01 arrives later with more Spaces.
const String sgDefaultSpaceId = 'personal';

/// Chat list density modes from STE-30. SG:ORG-13
enum SgChatDensity { compact, comfortable, cards }

extension SgChatDensityWire on SgChatDensity {
  String get wireValue => name;
  String get labelKey => switch (this) {
    SgChatDensity.compact => 'densityCompact',
    SgChatDensity.comfortable => 'densityComfortable',
    SgChatDensity.cards => 'densityCards',
  };

  static SgChatDensity fromWire(String? value) {
    for (final item in SgChatDensity.values) {
      if (item.name == value) return item;
    }
    return SgDensitySetting.defaultValue;
  }
}

/// Metadata for `Chat list density` from settings.csv. SG:STE-30 SG:ORG-13
abstract final class SgDensitySetting {
  static const String id = 'STE-30';
  static const String groupLetter = 'E';
  static const String group = 'Chats';
  static const String labelKey = 'ste30Label';
  static const String scope = 'G, P';
  static const String featureId = 'ORG-13';
  static const String settingText = 'Chat list density';
  static const String optionsText = 'Compact, Comfortable, Cards';
  static const String defaultValueText = 'Comfortable';
  static const SgChatDensity defaultValue = SgChatDensity.comfortable;
  static const List<SgChatDensity> options = <SgChatDensity>[
    SgChatDensity.compact,
    SgChatDensity.comfortable,
    SgChatDensity.cards,
  ];
}

Future<SgChatDensity> sgReadChatDensityGlobal(SgPlatformBridge bridge) async {
  try {
    final raw = await bridge.readSetting(SgSettingKeys.chatListDensity);
    return SgChatDensityWire.fromWire(raw);
  } on Object {
    return SgDensitySetting.defaultValue;
  }
}

Future<void> sgWriteChatDensityGlobal(
  SgPlatformBridge bridge,
  SgChatDensity density,
) => bridge.writeSetting(SgSettingKeys.chatListDensity, density.wireValue);

/// Mute choices for one chat from STF-03 plus the until-I-read option. SG:ORG-01
enum SgMuteChoice { off, oneHour, eightHours, oneWeek, always, untilRead }

extension SgMuteChoiceWire on SgMuteChoice {
  String get wireValue => switch (this) {
    SgMuteChoice.off => 'off',
    SgMuteChoice.oneHour => '1h',
    SgMuteChoice.eightHours => '8h',
    SgMuteChoice.oneWeek => '1w',
    SgMuteChoice.always => 'always',
    SgMuteChoice.untilRead => 'until_read',
  };

  String get labelKey => switch (this) {
    SgMuteChoice.off => 'chatMuteOff',
    SgMuteChoice.oneHour => 'chatMuteOneHour',
    SgMuteChoice.eightHours => 'chatMuteEightHours',
    SgMuteChoice.oneWeek => 'chatMuteOneWeek',
    SgMuteChoice.always => 'chatMuteAlways',
    SgMuteChoice.untilRead => 'chatMuteUntilRead',
  };

  int? get durationMs => switch (this) {
    SgMuteChoice.oneHour => 3600000,
    SgMuteChoice.eightHours => 8 * 3600000,
    SgMuteChoice.oneWeek => 7 * 86400000,
    _ => null,
  };
}

/// Metadata for `Mute` from settings.csv. SG:STF-03 SG:ORG-01
abstract final class SgMuteSetting {
  static const String id = 'STF-03';
  static const String groupLetter = 'F';
  static const String group = 'Notifications';
  static const String labelKey = 'stf03Label';
  static const String scope = 'C';
  static const String featureId = 'ORG-01';
  static const String settingText = 'Mute';
  static const String optionsText = '1 hour, 8 hours, 1 week, Always';
  static const String defaultValueText = 'Off';
  static const SgMuteChoice defaultValue = SgMuteChoice.off;
  static const List<SgMuteChoice> options = <SgMuteChoice>[
    SgMuteChoice.off,
    SgMuteChoice.oneHour,
    SgMuteChoice.eightHours,
    SgMuteChoice.oneWeek,
    SgMuteChoice.always,
    SgMuteChoice.untilRead,
  ];
}

/// Stored mute state of one chat. A value of -1 means muted with no end time.
class SgChatMuteState {
  const SgChatMuteState({required this.muteUntilMs, required this.muteUntilRead});
  const SgChatMuteState.none() : muteUntilMs = 0, muteUntilRead = false;

  final int muteUntilMs;
  final bool muteUntilRead;

  bool isMutedAt(int nowMs) =>
      muteUntilRead || muteUntilMs < 0 || (muteUntilMs > 0 && muteUntilMs > nowMs);
}

SgChatMuteState sgMuteStateFor(SgMuteChoice choice, {required int nowMs}) {
  if (choice == SgMuteChoice.off) return const SgChatMuteState.none();
  if (choice == SgMuteChoice.untilRead) {
    return const SgChatMuteState(muteUntilMs: 0, muteUntilRead: true);
  }
  if (choice == SgMuteChoice.always) {
    return const SgChatMuteState(muteUntilMs: -1, muteUntilRead: false);
  }
  return SgChatMuteState(
    muteUntilMs: nowMs + (choice.durationMs ?? 0),
    muteUntilRead: false,
  );
}

/// Archive behaviour options from STE-12. SG:ORG-01
enum SgArchiveBehavior { stayArchived, unarchiveOnMessage }

extension SgArchiveBehaviorWire on SgArchiveBehavior {
  String get wireValue => switch (this) {
    SgArchiveBehavior.stayArchived => 'stay_archived',
    SgArchiveBehavior.unarchiveOnMessage => 'unarchive_on_message',
  };
  String get labelKey => switch (this) {
    SgArchiveBehavior.stayArchived => 'archiveStay',
    SgArchiveBehavior.unarchiveOnMessage => 'archiveUnarchiveOnMessage',
  };

  static SgArchiveBehavior fromWire(String? value) {
    for (final item in SgArchiveBehavior.values) {
      if (item.wireValue == value) return item;
    }
    return SgArchiveSetting.defaultValue;
  }
}

/// Metadata for `Archived chats` from settings.csv. SG:STE-12 SG:ORG-01
abstract final class SgArchiveSetting {
  static const String id = 'STE-12';
  static const String groupLetter = 'E';
  static const String group = 'Chats';
  static const String labelKey = 'ste12Label';
  static const String scope = 'G';
  static const String featureId = 'ORG-01';
  static const String settingText = 'Archived chats';
  static const String optionsText = 'Stay archived, Unarchive on new message';
  static const String defaultValueText = 'Stay archived';
  static const SgArchiveBehavior defaultValue = SgArchiveBehavior.stayArchived;
  static const List<SgArchiveBehavior> options = <SgArchiveBehavior>[
    SgArchiveBehavior.stayArchived,
    SgArchiveBehavior.unarchiveOnMessage,
  ];
}

Future<SgArchiveBehavior> sgReadArchiveBehavior(SgPlatformBridge? bridge) async {
  if (bridge == null) return SgArchiveSetting.defaultValue;
  try {
    final raw = await bridge.readSetting(SgSettingKeys.archivedChats);
    return SgArchiveBehaviorWire.fromWire(raw);
  } on Object {
    return SgArchiveSetting.defaultValue;
  }
}

Future<void> sgWriteArchiveBehavior(
  SgPlatformBridge bridge,
  SgArchiveBehavior value,
) => bridge.writeSetting(SgSettingKeys.archivedChats, value.wireValue);

/// Auto-rule of a chat folder. Manual folders hold assigned chats only. SG:ORG-02 ORG-08
enum SgFolderRule { manual, unread, muted, pinned, label }

extension SgFolderRuleWire on SgFolderRule {
  String get wireValue => name;
  String get labelKey => switch (this) {
    SgFolderRule.manual => 'folderRuleManual',
    SgFolderRule.unread => 'folderRuleUnread',
    SgFolderRule.muted => 'folderRuleMuted',
    SgFolderRule.pinned => 'folderRulePinned',
    SgFolderRule.label => 'folderRuleLabel',
  };

  static SgFolderRule fromWire(String? value) {
    for (final item in SgFolderRule.values) {
      if (item.name == value) return item;
    }
    return SgFolderRule.manual;
  }
}

/// Metadata for `Chat folders` from settings.csv. SG:STE-13 SG:ORG-02
abstract final class SgFolderSetting {
  static const String id = 'STE-13';
  static const String groupLetter = 'E';
  static const String group = 'Chats';
  static const String labelKey = 'ste13Label';
  static const String scope = 'G';
  static const String featureId = 'ORG-02';
  static const String settingText = 'Chat folders';
  static const String optionsText = 'Create, order, auto-rules';
  static const String defaultValueText = 'None';
}

/// Folder icon choices, all from the icon table. SG:ORG-02
const List<String> sgFolderIconIds = <String>[
  'star',
  'push-pin',
  'users-three',
  'bell-slash',
  'chat-circle-dots',
  'archive',
];

/// Folder and label colour ids mapped to theme colours in the presentation layer.
/// SG:ORG-02 SG:ORG-07
const List<String> sgLabelColorIds = <String>[
  'accent',
  'info',
  'success',
  'warning',
  'danger',
  'vault',
];

/// One chat folder with icon, colour, order and auto-rule. SG:ORG-02
class SgChatFolder {
  const SgChatFolder({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.sortOrder,
    required this.rule,
    this.labelId,
    this.spaceId = sgDefaultSpaceId,
    required this.createdAtMs,
    required this.updatedAtMs,
  });

  final String id;
  final String name;
  final String icon;
  final String color;
  final int sortOrder;
  final SgFolderRule rule;

  /// Label matched by the label smart-folder rule. SG:ORG-08
  final String? labelId;
  final String spaceId;
  final int createdAtMs;
  final int updatedAtMs;

  SgChatFolder copyWith({
    String? name,
    String? icon,
    String? color,
    int? sortOrder,
    SgFolderRule? rule,
    String? labelId,
    bool clearLabel = false,
  }) => SgChatFolder(
    id: id,
    name: name ?? this.name,
    icon: icon ?? this.icon,
    color: color ?? this.color,
    sortOrder: sortOrder ?? this.sortOrder,
    rule: rule ?? this.rule,
    labelId: clearLabel ? null : (labelId ?? this.labelId),
    spaceId: spaceId,
    createdAtMs: createdAtMs,
    updatedAtMs: updatedAtMs,
  );
}

/// One chat row in the chat list. SG:ORG-01 SG:ORG-02 SG:ORG-07 PRF-04
class SgChatSummary {
  const SgChatSummary({
    required this.chatId,
    required this.title,
    required this.lastPreview,
    required this.lastMessageAtMs,
    required this.updatedAtMs,
    this.pinnedAtMs,
    this.pinOrder = 0,
    this.muteUntilMs = 0,
    this.muteUntilRead = false,
    this.archived = false,
    this.markedUnread = false,
    this.unreadCount = 0,
    this.labelColor,
    this.labelIds = const <String>[],
    this.labelColors = const <String>[],
    this.folderId,
    this.spaceId = sgDefaultSpaceId,
    this.spaceIds = const <String>[],
    this.hasDraft = false,
    this.forwardBlocked = false,
  });

  final String chatId;
  final String? title;
  final String lastPreview;
  final int lastMessageAtMs;
  final int updatedAtMs;
  final int? pinnedAtMs;
  final int pinOrder;
  final int muteUntilMs;
  final bool muteUntilRead;
  final bool archived;
  final bool markedUnread;
  final int unreadCount;
  final String? labelColor;

  /// Many-label ids linked to this chat. SG:ORG-08
  final List<String> labelIds;

  /// Colour ids of the linked labels, drawn as small dots. SG:ORG-08
  final List<String> labelColors;
  final String? folderId;
  final String spaceId;

  /// Additional Spaces beyond the primary [spaceId]. SG:SPC-01
  final List<String> spaceIds;

  /// True when the chat belongs to [target], directly or through multi-Space
  /// membership. SG:SPC-01 STE-31
  bool belongsToSpace(String target) =>
      spaceId == target || spaceIds.contains(target);

  /// True when the composer has an unsent draft for this chat. SG:MSG-05
  final bool hasDraft;

  /// True when this chat blocks forwarding. SG:MSG-04
  final bool forwardBlocked;

  bool get isPinned => pinnedAtMs != null;
  bool get isUnread => unreadCount > 0 || markedUnread;
  bool isMutedAt(int nowMs) =>
      muteUntilRead || muteUntilMs < 0 || (muteUntilMs > 0 && muteUntilMs > nowMs);
  String get displayTitle => (title == null || title!.isEmpty) ? chatId : title!;

  SgChatSummary copyWith({
    String? lastPreview,
    int? lastMessageAtMs,
    int? updatedAtMs,
    int? pinnedAtMs,
    bool clearPinned = false,
    int? pinOrder,
    int? muteUntilMs,
    bool? muteUntilRead,
    bool? archived,
    bool? markedUnread,
    int? unreadCount,
    String? labelColor,
    List<String>? labelIds,
    List<String>? labelColors,
    String? folderId,
    bool clearFolder = false,
    List<String>? spaceIds,
    bool? hasDraft,
    bool? forwardBlocked,
  }) => SgChatSummary(
    chatId: chatId,
    title: title,
    lastPreview: lastPreview ?? this.lastPreview,
    lastMessageAtMs: lastMessageAtMs ?? this.lastMessageAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    pinnedAtMs: clearPinned ? null : (pinnedAtMs ?? this.pinnedAtMs),
    pinOrder: pinOrder ?? this.pinOrder,
    muteUntilMs: muteUntilMs ?? this.muteUntilMs,
    muteUntilRead: muteUntilRead ?? this.muteUntilRead,
    archived: archived ?? this.archived,
    markedUnread: markedUnread ?? this.markedUnread,
    unreadCount: unreadCount ?? this.unreadCount,
    labelColor: labelColor ?? this.labelColor,
    labelIds: labelIds ?? this.labelIds,
    labelColors: labelColors ?? this.labelColors,
    folderId: clearFolder ? null : (folderId ?? this.folderId),
    spaceId: spaceId,
    spaceIds: spaceIds ?? this.spaceIds,
    hasDraft: hasDraft ?? this.hasDraft,
    forwardBlocked: forwardBlocked ?? this.forwardBlocked,
  );
}

/// True when [body] mentions @[username] (direct chats use the peer username).
/// SG:ORG-01
bool sgBodyMentions(String body, String username) {
  final clean = username.trim().toLowerCase();
  if (clean.isEmpty) return false;
  final lower = body.toLowerCase();
  final needle = '@$clean';
  var start = 0;
  while (true) {
    final index = lower.indexOf(needle, start);
    if (index < 0) return false;
    final end = index + needle.length;
    final next = end < lower.length ? lower.codeUnitAt(end) : 0;
    final isWordChar =
        (next >= 0x30 && next <= 0x39) ||
        (next >= 0x61 && next <= 0x7a) ||
        next == 0x5f;
    if (!isWordChar) return true;
    start = end;
  }
}

/// True when [chat] belongs in a folder with [rule] at [nowMs]. SG:ORG-02
bool sgFolderMatches(
  SgFolderRule rule,
  SgChatSummary chat, {
  required int nowMs,
  String? folderId,
  String? labelId,
}) => switch (rule) {
  SgFolderRule.manual => folderId != null && chat.folderId == folderId,
  SgFolderRule.unread => chat.isUnread,
  SgFolderRule.muted => chat.isMutedAt(nowMs),
  SgFolderRule.pinned => chat.isPinned,
  SgFolderRule.label => labelId != null && chat.labelIds.contains(labelId),
};

/// Chat list filters applied by the paged query. SG:PRF-04 SG:ORG-02 ORG-05
class SgChatListFilter {
  const SgChatListFilter({
    this.archived = false,
    this.unreadOnly = false,
    this.spaceId = sgDefaultSpaceId,
    this.folderId,
    this.folderRule,
    this.folderLabelId,
  });

  final bool archived;
  final bool unreadOnly;
  final String spaceId;
  final String? folderId;
  final SgFolderRule? folderRule;

  /// Label id for the label smart-folder rule. SG:ORG-08
  final String? folderLabelId;
}

/// Keyset cursor for the unpinned chat page. SG:PRF-04
class SgChatCursor {
  const SgChatCursor({required this.updatedAtMs, required this.chatId});
  final int updatedAtMs;
  final String chatId;

  String encode() => '$updatedAtMs|$chatId';

  static SgChatCursor? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final split = raw.indexOf('|');
    if (split <= 0) return null;
    final time = int.tryParse(raw.substring(0, split));
    if (time == null) return null;
    return SgChatCursor(
      updatedAtMs: time,
      chatId: raw.substring(split + 1),
    );
  }
}

/// One page of the chat list: pinned chats stay on top and the rest page by cursor.
/// SG:PRF-04 SG:ORG-01
class SgChatPage {
  const SgChatPage({
    this.pinned = const <SgChatSummary>[],
    this.items = const <SgChatSummary>[],
    this.nextCursor,
    this.hasMore = false,
  });

  final List<SgChatSummary> pinned;
  final List<SgChatSummary> items;
  final SgChatCursor? nextCursor;
  final bool hasMore;
}

/// Swipe actions for one chat row. SG:ORG-05
enum SgSwipeAction { archive, pin, mute, markUnread, none }

extension SgSwipeActionWire on SgSwipeAction {
  String get wireValue => switch (this) {
    SgSwipeAction.archive => 'archive',
    SgSwipeAction.pin => 'pin',
    SgSwipeAction.mute => 'mute',
    SgSwipeAction.markUnread => 'mark_unread',
    SgSwipeAction.none => 'none',
  };
  String get labelKey => switch (this) {
    SgSwipeAction.archive => 'swipeArchive',
    SgSwipeAction.pin => 'swipePin',
    SgSwipeAction.mute => 'swipeMute',
    SgSwipeAction.markUnread => 'swipeMarkUnread',
    SgSwipeAction.none => 'swipeNone',
  };
  String get icon => switch (this) {
    SgSwipeAction.archive => 'archive',
    SgSwipeAction.pin => 'push-pin',
    SgSwipeAction.mute => 'bell-slash',
    SgSwipeAction.markUnread => 'chat-circle-dots',
    SgSwipeAction.none => 'circle-dashed',
  };

  static SgSwipeAction fromWire(String? value) {
    for (final item in SgSwipeAction.values) {
      if (item.wireValue == value) return item;
    }
    return SgSwipeAction.none;
  }
}

/// Remappable swipe mapping: right swipe (start to end) and left swipe (end to start).
/// SG:ORG-05
class SgSwipeMapping {
  const SgSwipeMapping({required this.startToEnd, required this.endToStart});

  const SgSwipeMapping.defaults()
    : startToEnd = SgSwipeAction.archive,
      endToStart = SgSwipeAction.markUnread;

  final SgSwipeAction startToEnd;
  final SgSwipeAction endToStart;

  SgSwipeMapping copyWith({
    SgSwipeAction? startToEnd,
    SgSwipeAction? endToStart,
  }) => SgSwipeMapping(
    startToEnd: startToEnd ?? this.startToEnd,
    endToStart: endToStart ?? this.endToStart,
  );

  String encode() => '${startToEnd.wireValue},${endToStart.wireValue}';

  static SgSwipeMapping decode(String? raw) {
    const defaults = SgSwipeMapping.defaults();
    if (raw == null) return defaults;
    final parts = raw.split(',');
    if (parts.length != 2) return defaults;
    final right = SgSwipeActionWire.fromWire(parts[0]);
    final left = SgSwipeActionWire.fromWire(parts[1]);
    return SgSwipeMapping(
      startToEnd: right == SgSwipeAction.none ? defaults.startToEnd : right,
      endToStart: left == SgSwipeAction.none ? defaults.endToStart : left,
    );
  }
}

/// Reads the swipe mapping and the first-use preview flag through the bridge.
/// SG:ORG-05
class SgChatListPrefs {
  const SgChatListPrefs(this._bridge);
  final SgPlatformBridge _bridge;

  Future<SgSwipeMapping> loadSwipeMapping() async {
    try {
      return SgSwipeMapping.decode(
        await _bridge.readSetting(SgSettingKeys.chatSwipeActions),
      );
    } on Object {
      return const SgSwipeMapping.defaults();
    }
  }

  Future<void> saveSwipeMapping(SgSwipeMapping mapping) =>
      _bridge.writeSetting(SgSettingKeys.chatSwipeActions, mapping.encode());

  Future<bool> swipePreviewed() async {
    try {
      return await _bridge.readSetting(SgSettingKeys.chatSwipePreviewed) ==
          'true';
    } on Object {
      return false;
    }
  }

  Future<void> markSwipePreviewed() =>
      _bridge.writeSetting(SgSettingKeys.chatSwipePreviewed, 'true');
}
