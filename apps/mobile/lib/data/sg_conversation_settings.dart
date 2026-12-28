// @summary Conversation signal settings for P07A-S03: metadata and persisted reads/writes for link previews (STB-08), activity indicators (STB-25), local time (STE-42), read receipts (STB-06) and typing (STB-07).
// SG:STB-08 — Link previews setting metadata and persisted value.
// SG:STB-25 — Activity indicators setting metadata for typing, recording and choosing media.
// SG:STE-42 — Show their local time setting metadata and persisted value.
// SG:MSG-06 — read receipts switch metadata and persisted value.
// SG:MSG-07 — typing indicator switch metadata and persisted value.
import 'package:drift/drift.dart';

import '../platform/sg_platform_bridge.dart';
import 'sg_database.dart';

/// On/off setting metadata matching one settings.csv row.
class SgConversationFlagSetting {
  const SgConversationFlagSetting({
    required this.id,
    required this.groupLetter,
    required this.group,
    required this.labelKey,
    required this.scope,
    required this.featureId,
    required this.settingText,
    required this.defaultValue,
  });

  final String id;
  final String groupLetter;
  final String group;
  final String labelKey;
  final String scope;
  final String featureId;
  final String settingText;
  final bool defaultValue;

  String get optionsText => 'On, Off';
  String get defaultValueText => defaultValue ? 'On' : 'Off';
}

/// Link previews STB-08. SG:STB-08 MSG-08
const SgConversationFlagSetting sgLinkPreviewSetting = SgConversationFlagSetting(
  id: 'STB-08',
  groupLetter: 'B',
  group: 'Privacy',
  labelKey: 'stb08Label',
  scope: 'G',
  featureId: 'MSG-08',
  settingText: 'Link previews',
  defaultValue: true,
);

/// Read receipts STB-06. SG:MSG-06
const SgConversationFlagSetting sgReadReceiptsSetting =
    SgConversationFlagSetting(
      id: 'STB-06',
      groupLetter: 'B',
      group: 'Privacy',
      labelKey: 'stb06Label',
      scope: 'G, C',
      featureId: 'MSG-06',
      settingText: 'Read receipts',
      defaultValue: true,
    );

/// Typing indicator STB-07. SG:MSG-07
const SgConversationFlagSetting sgTypingSetting = SgConversationFlagSetting(
  id: 'STB-07',
  groupLetter: 'B',
  group: 'Privacy',
  labelKey: 'stb07Label',
  scope: 'G, C',
  featureId: 'MSG-07',
  settingText: 'Typing indicator',
  defaultValue: true,
);

/// Their local time STE-42. SG:STE-42 MSG-37
const SgConversationFlagSetting sgLocalTimeSetting = SgConversationFlagSetting(
  id: 'STE-42',
  groupLetter: 'E',
  group: 'Chats',
  labelKey: 'ste42Label',
  scope: 'G, C',
  featureId: 'MSG-37',
  settingText: 'Show their local time',
  defaultValue: true,
);

/// Activity indicators STB-25: typing, recording and choosing media. SG:STB-25 MSG-33
abstract final class SgActivityIndicatorSetting {
  static const String id = 'STB-25';
  static const String groupLetter = 'B';
  static const String group = 'Privacy';
  static const String scope = 'G, C';
  static const String featureId = 'MSG-33';
  static const String settingText = 'Activity indicators';
  static const String optionsText =
      'Typing, Recording, Choosing media: each On or Off';
  static const String defaultValueText = 'On';
  static const List<String> keys = <String>[
    'activity_typing',
    'activity_recording',
    'activity_choosing_media',
  ];
}

/// Setting keys used by mirror records; the real platform keys live in
/// [SgSettingKeys].
enum SgConversationKey {
  linkPreviews(SgSettingKeys.linkPreviews, sgLinkPreviewSetting),
  readReceipts(SgSettingKeys.readReceipts, sgReadReceiptsSetting),
  typing(SgSettingKeys.typingIndicator, sgTypingSetting),
  localTime(SgSettingKeys.showLocalTime, sgLocalTimeSetting),
  activityTyping(SgSettingKeys.activityTyping, null),
  activityRecording(SgSettingKeys.activityRecording, null),
  activityChoosingMedia(SgSettingKeys.activityChoosingMedia, null);

  const SgConversationKey(this.platformKey, this.setting);
  final String platformKey;
  final SgConversationFlagSetting? setting;
}

/// Reads one global on/off value from the bridge, using its default on error.
Future<bool> sgReadConversationFlag(
  SgPlatformBridge? bridge,
  SgConversationKey key,
) async {
  if (bridge == null) return key.setting?.defaultValue ?? true;
  try {
    final raw = await bridge.readSetting(key.platformKey);
    if (raw == 'off') return false;
    if (raw == 'on') return true;
    if (raw == null || raw.isEmpty) {
      return key.setting?.defaultValue ?? true;
    }
  } on Object {
    // A missing bridge value falls back to the documented default.
  }
  return key.setting?.defaultValue ?? true;
}

Future<void> sgWriteConversationFlag(
  SgPlatformBridge bridge,
  SgConversationKey key,
  bool value,
) => bridge.writeSetting(key.platformKey, value ? 'on' : 'off');

/// Effective flag: per-contact override > per-chat override > global.
/// SG:MSG-06 SG:MSG-07 SG:MSG-33 SG:MSG-37
Future<bool> sgResolveConversationFlag({
  required SgDatabase db,
  required SgConversationKey key,
  required bool globalValue,
  String? chatId,
  String? contactUsername,
}) async {
  Future<bool?> overrideFor(String scope, String targetId) async {
    final rows = await db.settingOverridesFor(scope, targetId);
    final raw = rows[key.platformKey];
    if (raw == 'on') return true;
    if (raw == 'off') return false;
    return null;
  }

  if (contactUsername != null && contactUsername.isNotEmpty) {
    final contact = await overrideFor('contact', contactUsername);
    if (contact != null) return contact;
  }
  if (chatId != null && chatId.isNotEmpty) {
    final chat = await overrideFor('chat', chatId);
    if (chat != null) return chat;
  }
  return globalValue;
}

/// Records a per-chat or per-contact override. [value] null clears it.
Future<void> sgSaveConversationOverride({
  required SgDatabase db,
  required String scope,
  required String targetId,
  required SgConversationKey key,
  required bool? value,
}) async {
  if (value == null) {
    await db.clearSettingOverride(
      scope: scope,
      targetId: targetId,
      key: key.platformKey,
    );
    return;
  }
  await db.saveSettingOverride(
    scope: scope,
    targetId: targetId,
    key: key.platformKey,
    value: value ? 'on' : 'off',
  );
}

/// Stores a draft row with cursor and selection. SG:MSG-05
Future<void> sgPersistDraftWithCursor(
  SgDatabase db, {
  required String chatId,
  required String text,
  required String? replyToId,
  required String attachmentsJson,
  required int nowMs,
  required int cursorOffset,
  required int selectionBase,
  required int selectionExtent,
}) => db.saveComposerDraft(
  chatId: chatId,
  text: text,
  replyToId: replyToId,
  attachmentsJson: attachmentsJson,
  nowMs: nowMs,
  cursorOffset: cursorOffset,
  selectionBase: selectionBase,
  selectionExtent: selectionExtent,
);

/// Removes a setting override. SG:MSG-06 SG:MSG-33
Future<void> sgDeleteConversationOverride({
  required SgDatabase db,
  required String scope,
  required String targetId,
  required SgConversationKey key,
}) => db.clearSettingOverride(
  scope: scope,
  targetId: targetId,
  key: key.platformKey,
);

/// Local time formatting and quiet-hours helpers for MSG-37.
String sgPeerLocalTimeLabel({
  required int nowMs,
  required int utcOffsetMin,
  bool use24h = false,
}) {
  final local = DateTime.fromMillisecondsSinceEpoch(
    nowMs + utcOffsetMin * 60000,
    isUtc: true,
  );
  final hour = local.hour;
  final minute = local.minute.toString().padLeft(2, '0');
  if (use24h) {
    return '${hour.toString().padLeft(2, '0')}:$minute';
  }
  final suffix = hour >= 12 ? 'PM' : 'AM';
  final hour12 = hour % 12 == 0 ? 12 : hour % 12;
  return '$hour12:$minute $suffix';
}

/// True when [nowMs] falls inside the peer's quiet hours (inclusive start,
/// exclusive end; start > end wraps over midnight). SG:MSG-37
bool sgPeerInQuietHours({
  required int nowMs,
  required int utcOffsetMin,
  required int? quietStartMin,
  required int? quietEndMin,
}) {
  if (quietStartMin == null || quietEndMin == null) return false;
  if (quietStartMin == quietEndMin) return false;
  final local = DateTime.fromMillisecondsSinceEpoch(
    nowMs + utcOffsetMin * 60000,
    isUtc: true,
  );
  final minutes = local.hour * 60 + local.minute;
  if (quietStartMin < quietEndMin) {
    return minutes >= quietStartMin && minutes < quietEndMin;
  }
  return minutes >= quietStartMin || minutes < quietEndMin;
}

/// Chat-companion helper used in tests and settings rows. SG:MSG-06
ChatsCompanion sgChatReceiptsCompanion(bool enabled) =>
    ChatsCompanion(receiptsEnabled: Value(enabled));

/// Chat-companion helper for the typing switch. SG:MSG-07
ChatsCompanion sgChatTypingCompanion(bool enabled) =>
    ChatsCompanion(typingEnabled: Value(enabled));
