// @summary Conversation signal models for P07A-S03: receipts, typing and activity indicators, shared local time and link previews with tracker stripping and a 5 second fetch budget.
// SG:MSG-06 — delivered and read switches resolve per chat, then contact, then global; one compact glyph with a timeline.
// SG:MSG-07 — typing indicator events travel as sealed control rows; starts are sent at most once per 3 seconds.
// SG:MSG-33 — activity indicators: typing, recording a voice note and choosing media, each optional and per chat.
// SG:MSG-37 — shared local time with offset and quiet-hours hint.
// SG:MSG-08 — link previews: URL extraction, tracker stripping, unsafe classification, HTML parsing, 5 second fetch budget and offline cache.
// SG:STB-06 SG:STB-07 SG:STB-08 SG:STB-25 SG:STE-42 — settings metadata and persisted values.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../platform/sg_platform_bridge.dart';
import 'sg_database.dart';

/// Five-second budget for a link preview fetch. SG:MSG-08
const Duration sgLinkPreviewBudget = Duration(seconds: 5);

/// Response bytes read from a preview page before parsing stops. SG:MSG-08
const int sgLinkPreviewMaxBytes = 256 * 1024;

/// Typing start events are sent at most once in this interval. SG:MSG-07
const int sgTypingIntervalMs = 3000;

/// Incoming activity events stay visible for this long. SG:MSG-33
const int sgActivityVisibleMs = 6000;

bool _onOff(String? raw, bool fallback) {
  if (raw == 'on') return true;
  if (raw == 'off') return false;
  return fallback;
}

Future<bool> _readOnOff(
  SgPlatformBridge? bridge,
  String key, {
  bool fallback = true,
}) async {
  if (bridge == null) return fallback;
  try {
    return _onOff(await bridge.readSetting(key), fallback);
  } on Object {
    return fallback;
  }
}

Future<void> _writeOnOff(
  SgPlatformBridge bridge,
  String key,
  bool value,
) => bridge.writeSetting(key, value ? 'on' : 'off');

/// STB-06 privacy read receipts. SG:MSG-06
abstract final class SgReadReceiptsSetting {
  static const String id = 'STB-06';
  static const String groupLetter = 'B';
  static const String group = 'Privacy';
  static const String scope = 'G, C';
  static const String featureId = 'MSG-06';
  static const String settingText = 'Read receipts';
  static const String optionsText = 'On, Off';
  static const bool defaultValue = true;
}

/// STB-07 privacy typing indicator. SG:MSG-07
abstract final class SgTypingIndicatorSetting {
  static const String id = 'STB-07';
  static const String groupLetter = 'B';
  static const String group = 'Privacy';
  static const String scope = 'G, C';
  static const String featureId = 'MSG-07';
  static const String settingText = 'Typing indicator';
  static const String optionsText = 'On, Off';
  static const bool defaultValue = true;
}

/// STB-08 privacy link previews. SG:MSG-08
abstract final class SgLinkPreviewsSetting {
  static const String id = 'STB-08';
  static const String groupLetter = 'B';
  static const String group = 'Privacy';
  static const String scope = 'G';
  static const String featureId = 'MSG-08';
  static const String settingText = 'Link previews';
  static const String optionsText = 'On, Off';
  static const bool defaultValue = true;
}

/// STB-25 privacy activity indicators. SG:MSG-33
abstract final class SgActivityIndicatorsSetting {
  static const String id = 'STB-25';
  static const String groupLetter = 'B';
  static const String group = 'Privacy';
  static const String scope = 'G, C';
  static const String featureId = 'MSG-33';
  static const String settingText = 'Activity indicators';
  static const String optionsText =
      'Typing, Recording, Choosing media: each On or Off';
  static const String defaultValueText = 'On';
  static const SgActivityPrefs defaultValue = SgActivityPrefs();
}

/// STE-42 chats show their local time. SG:MSG-37
abstract final class SgTheirTimeSetting {
  static const String id = 'STE-42';
  static const String groupLetter = 'E';
  static const String group = 'Chats';
  static const String scope = 'G, C';
  static const String featureId = 'MSG-37';
  static const String settingText = 'Show their local time';
  static const String optionsText = 'Off, On';
  static const bool defaultValue = true;
}

/// One activity that a person can share in a chat. SG:MSG-33
enum SgActivityKind { typing, recording, choosingMedia }

extension SgActivityKindWire on SgActivityKind {
  String get wireValue => switch (this) {
    SgActivityKind.typing => 'typing',
    SgActivityKind.recording => 'recording',
    SgActivityKind.choosingMedia => 'media',
  };

  static SgActivityKind? fromWire(String? value) {
    for (final kind in SgActivityKind.values) {
      if (kind.wireValue == value) return kind;
    }
    return null;
  }
}

/// STB-25 toggles for typing, recording a voice note and choosing media.
class SgActivityPrefs {
  const SgActivityPrefs({
    this.typing = true,
    this.recording = true,
    this.choosingMedia = true,
  });

  final bool typing;
  final bool recording;
  final bool choosingMedia;

  bool enabled(SgActivityKind kind) => switch (kind) {
    SgActivityKind.typing => typing,
    SgActivityKind.recording => recording,
    SgActivityKind.choosingMedia => choosingMedia,
  };

  SgActivityPrefs copyWith({
    bool? typing,
    bool? recording,
    bool? choosingMedia,
  }) => SgActivityPrefs(
    typing: typing ?? this.typing,
    recording: recording ?? this.recording,
    choosingMedia: choosingMedia ?? this.choosingMedia,
  );

  String encode() => [
    typing ? 'on' : 'off',
    recording ? 'on' : 'off',
    choosingMedia ? 'on' : 'off',
  ].join(',');

  static SgActivityPrefs decode(String? raw) {
    final parts = (raw ?? '').split(',');
    if (parts.length != 3) return SgActivityIndicatorsSetting.defaultValue;
    return SgActivityPrefs(
      typing: parts[0] == 'on',
      recording: parts[1] == 'on',
      choosingMedia: parts[2] == 'on',
    );
  }
}

Future<SgActivityPrefs> sgReadActivityPrefs(SgPlatformBridge? bridge) async {
  if (bridge == null) return SgActivityIndicatorsSetting.defaultValue;
  try {
    return SgActivityPrefs.decode(
      await bridge.readSetting(SgSettingKeys.activityIndicators),
    );
  } on Object {
    return SgActivityIndicatorsSetting.defaultValue;
  }
}

Future<void> sgWriteActivityPrefs(
  SgPlatformBridge bridge,
  SgActivityPrefs prefs,
) => bridge.writeSetting(SgSettingKeys.activityIndicators, prefs.encode());

/// All persisted signal settings that affect one conversation. SG:MSG-06 SG:MSG-07 SG:MSG-08 SG:MSG-33 SG:MSG-37
class SgSignalSettings {
  const SgSignalSettings({
    this.globalReadReceipts = SgReadReceiptsSetting.defaultValue,
    this.typingEnabled = SgTypingIndicatorSetting.defaultValue,
    this.linkPreviewsEnabled = SgLinkPreviewsSetting.defaultValue,
    this.theirTimeVisible = SgTheirTimeSetting.defaultValue,
    this.activity = SgActivityIndicatorsSetting.defaultValue,
    this.chatShowDelivered,
    this.chatShowRead,
    this.contactShowDelivered,
    this.contactShowRead,
    this.silentSend = false,
    this.forwardBlocked = false,
    this.shareLocalTime = false,
    this.theirUtcOffsetMin,
    this.theirQuietStartMin,
    this.theirQuietEndMin,
  });

  final bool globalReadReceipts;
  final bool typingEnabled;
  final bool linkPreviewsEnabled;
  final bool theirTimeVisible;
  final SgActivityPrefs activity;
  final bool? chatShowDelivered;
  final bool? chatShowRead;
  final bool? contactShowDelivered;
  final bool? contactShowRead;
  final bool silentSend;
  final bool forwardBlocked;
  final bool shareLocalTime;
  final int? theirUtcOffsetMin;
  final int? theirQuietStartMin;
  final int? theirQuietEndMin;

  /// Chat override, then contact default, then the global STB-06 switch. SG:MSG-06
  bool get showDelivered {
    if (!globalReadReceipts) return false;
    return chatShowDelivered ?? contactShowDelivered ?? true;
  }

  bool get showRead {
    if (!globalReadReceipts) return false;
    return chatShowRead ?? contactShowRead ?? true;
  }

  bool get hasTheirTime => theirUtcOffsetMin != null;

  SgSignalSettings copyWith({
    bool? globalReadReceipts,
    bool? typingEnabled,
    bool? linkPreviewsEnabled,
    bool? theirTimeVisible,
    SgActivityPrefs? activity,
    bool? chatShowDelivered,
    bool? chatShowRead,
    bool clearChatShowDelivered = false,
    bool clearChatShowRead = false,
    bool? contactShowDelivered,
    bool? contactShowRead,
    bool? silentSend,
    bool? forwardBlocked,
    bool? shareLocalTime,
    int? theirUtcOffsetMin,
    int? theirQuietStartMin,
    int? theirQuietEndMin,
  }) => SgSignalSettings(
    globalReadReceipts: globalReadReceipts ?? this.globalReadReceipts,
    typingEnabled: typingEnabled ?? this.typingEnabled,
    linkPreviewsEnabled: linkPreviewsEnabled ?? this.linkPreviewsEnabled,
    theirTimeVisible: theirTimeVisible ?? this.theirTimeVisible,
    activity: activity ?? this.activity,
    chatShowDelivered: clearChatShowDelivered
        ? null
        : (chatShowDelivered ?? this.chatShowDelivered),
    chatShowRead: clearChatShowRead
        ? null
        : (chatShowRead ?? this.chatShowRead),
    contactShowDelivered: contactShowDelivered ?? this.contactShowDelivered,
    contactShowRead: contactShowRead ?? this.contactShowRead,
    silentSend: silentSend ?? this.silentSend,
    forwardBlocked: forwardBlocked ?? this.forwardBlocked,
    shareLocalTime: shareLocalTime ?? this.shareLocalTime,
    theirUtcOffsetMin: theirUtcOffsetMin ?? this.theirUtcOffsetMin,
    theirQuietStartMin: theirQuietStartMin ?? this.theirQuietStartMin,
    theirQuietEndMin: theirQuietEndMin ?? this.theirQuietEndMin,
  );
}

Future<bool> sgReadLinkPreviewsEnabled(SgPlatformBridge? bridge) =>
    _readOnOff(
      bridge,
      SgSettingKeys.linkPreviews,
      fallback: SgLinkPreviewsSetting.defaultValue,
    );

Future<void> sgWriteLinkPreviewsEnabled(
  SgPlatformBridge bridge,
  bool value,
) => _writeOnOff(bridge, SgSettingKeys.linkPreviews, value);

Future<bool> sgReadTypingEnabled(SgPlatformBridge? bridge) =>
    _readOnOff(
      bridge,
      SgSettingKeys.typingIndicator,
      fallback: SgTypingIndicatorSetting.defaultValue,
    );

Future<void> sgWriteTypingEnabled(
  SgPlatformBridge bridge,
  bool value,
) => _writeOnOff(bridge, SgSettingKeys.typingIndicator, value);

Future<bool> sgReadReadReceiptsGlobal(SgPlatformBridge? bridge) =>
    _readOnOff(
      bridge,
      SgSettingKeys.readReceipts,
      fallback: SgReadReceiptsSetting.defaultValue,
    );

Future<void> sgWriteReadReceiptsGlobal(
  SgPlatformBridge bridge,
  bool value,
) => _writeOnOff(bridge, SgSettingKeys.readReceipts, value);

Future<bool> sgReadTheirTimeVisible(SgPlatformBridge? bridge) =>
    _readOnOff(
      bridge,
      SgSettingKeys.showTheirTime,
      fallback: SgTheirTimeSetting.defaultValue,
    );

Future<void> sgWriteTheirTimeVisible(
  SgPlatformBridge bridge,
  bool value,
) => _writeOnOff(bridge, SgSettingKeys.showTheirTime, value);

Future<int> sgReadForwardMaxRecipients(SgPlatformBridge? bridge) async {
  if (bridge == null) return 5;
  try {
    final parsed = int.tryParse(
      await bridge.readSetting(SgSettingKeys.forwardMaxRecipients) ?? '',
    );
    if (parsed == null || parsed < 1 || parsed > 10) return 5;
    return parsed;
  } on Object {
    return 5;
  }
}

/// Scope names for per-chat and per-contact setting overrides. SG:MSG-06
const String sgOverrideScopeChat = 'chat';
const String sgOverrideScopeContact = 'contact';

/// Raw override value for one setting: contact first, then chat, then null.
/// SG:MSG-06 SG:MSG-07 SG:MSG-33 SG:STE-42
Future<String?> sgResolveOverrideValue({
  required SgDatabase db,
  required String key,
  String? chatId,
  String? contactUsername,
}) async {
  if (contactUsername != null && contactUsername.isNotEmpty) {
    final contact = await db.settingOverridesFor(
      sgOverrideScopeContact,
      contactUsername,
    );
    final raw = contact[key];
    if (raw != null) return raw;
  }
  if (chatId != null && chatId.isNotEmpty) {
    final chat = await db.settingOverridesFor(sgOverrideScopeChat, chatId);
    final raw = chat[key];
    if (raw != null) return raw;
  }
  return null;
}

/// Effective on/off flag: contact override, then chat override, then global.
/// SG:MSG-06 SG:MSG-07 SG:MSG-33 SG:STE-42
Future<bool> sgResolveConversationFlag({
  required SgDatabase db,
  required String key,
  required bool globalValue,
  String? chatId,
  String? contactUsername,
}) async {
  final raw = await sgResolveOverrideValue(
    db: db,
    key: key,
    chatId: chatId,
    contactUsername: contactUsername,
  );
  if (raw == 'on') return true;
  if (raw == 'off') return false;
  return globalValue;
}

/// Effective activity switches: contact override, then chat override, then
/// the global preference. SG:MSG-33 STB-25
Future<SgActivityPrefs> sgResolveActivityPrefs({
  required SgDatabase db,
  required SgActivityPrefs globalValue,
  String? chatId,
  String? contactUsername,
}) async {
  final raw = await sgResolveOverrideValue(
    db: db,
    key: SgSettingKeys.activityIndicators,
    chatId: chatId,
    contactUsername: contactUsername,
  );
  return raw == null ? globalValue : SgActivityPrefs.decode(raw);
}

/// Writes one per-chat or per-contact override; null clears it.
/// SG:MSG-06 SG:MSG-07 SG:MSG-33 SG:STE-42
Future<void> sgSaveConversationOverride({
  required SgDatabase db,
  required String scope,
  required String targetId,
  required String key,
  required String? value,
}) async {
  if (value == null) {
    await db.clearSettingOverride(
      scope: scope,
      targetId: targetId,
      key: key,
    );
    return;
  }
  await db.saveSettingOverride(
    scope: scope,
    targetId: targetId,
    key: key,
    value: value,
  );
}

/// Removes one override so the higher scope applies again.
Future<void> sgDeleteConversationOverride({
  required SgDatabase db,
  required String scope,
  required String targetId,
  required String key,
}) => db.clearSettingOverride(scope: scope, targetId: targetId, key: key);

/// Compact receipt glyph state after applying the optional switches. SG:MSG-06
enum SgReceiptGlyph { undo, pending, sent, delivered, read, failed, cancelled }

SgReceiptGlyph sgReceiptGlyphFor(
  String state, {
  required bool showDelivered,
  required bool showRead,
}) {
  switch (state) {
    case 'undo':
      return SgReceiptGlyph.undo;
    case 'pending':
      return SgReceiptGlyph.pending;
    case 'sent':
      return SgReceiptGlyph.sent;
    case 'delivered':
      return showDelivered ? SgReceiptGlyph.delivered : SgReceiptGlyph.sent;
    case 'read':
      if (showRead) return SgReceiptGlyph.read;
      return showDelivered
          ? SgReceiptGlyph.delivered
          : SgReceiptGlyph.sent;
    case 'failed':
      return SgReceiptGlyph.failed;
    case 'cancelled':
      return SgReceiptGlyph.cancelled;
    default:
      return SgReceiptGlyph.pending;
  }
}

/// One row in the long-press receipt timeline. SG:MSG-06
class SgReceiptEvent {
  const SgReceiptEvent({required this.label, required this.atMs});

  final SgReceiptLabel label;
  final int atMs;
}

enum SgReceiptLabel { sent, delivered, read }

/// Builds the timeline from stored timestamps; missing steps are skipped.
List<SgReceiptEvent> sgReceiptTimeline({
  required int sentAtMs,
  int? deliveredAtMs,
  int? readAtMs,
}) {
  final events = <SgReceiptEvent>[
    SgReceiptEvent(label: SgReceiptLabel.sent, atMs: sentAtMs),
  ];
  if (deliveredAtMs != null && deliveredAtMs >= sentAtMs) {
    events.add(
      SgReceiptEvent(label: SgReceiptLabel.delivered, atMs: deliveredAtMs),
    );
  }
  if (readAtMs != null && readAtMs >= sentAtMs) {
    events.add(SgReceiptEvent(label: SgReceiptLabel.read, atMs: readAtMs));
  }
  return events;
}

/// Limits typing and activity start events to one per 3 seconds. SG:MSG-07
class SgTypingThrottle {
  SgTypingThrottle({this.intervalMs = sgTypingIntervalMs});

  final int intervalMs;
  final Map<SgActivityKind, int> _lastSentMs = <SgActivityKind, int>{};
  final Set<SgActivityKind> _active = <SgActivityKind>{};

  bool isActive(SgActivityKind kind) => _active.contains(kind);

  /// Returns true when a start event may leave now. Stop events are always sent
  /// once the matching start was sent.
  bool tryStart(SgActivityKind kind, int nowMs) {
    final last = _lastSentMs[kind];
    if (last != null && nowMs - last < intervalMs) return false;
    _lastSentMs[kind] = nowMs;
    _active.add(kind);
    return true;
  }

  bool needStop(SgActivityKind kind) => _active.remove(kind);
}

/// One active indicator shown above the composer. SG:MSG-33
class SgActiveActivity {
  const SgActiveActivity({required this.actor, required this.kind});

  final String actor;
  final SgActivityKind kind;
}

/// Derives active indicators from recent sealed control rows. SG:MSG-07 SG:MSG-33
List<SgActiveActivity> sgActiveActivitiesFrom(
  List<Map<String, Object?>> controls, {
  required int nowMs,
  int windowMs = sgActivityVisibleMs,
}) {
  final ordered = List<Map<String, Object?>>.of(controls)
    ..sort((a, b) {
      final at = (a['createdAtMs'] as int? ?? 0).compareTo(
        b['createdAtMs'] as int? ?? 0,
      );
      return at != 0 ? at : (a['id'] as String? ?? '').compareTo(
        b['id'] as String? ?? '',
      );
    });
  final active = <String, SgActiveActivity>{};
  for (final row in ordered) {
    final at = row['createdAtMs'] as int? ?? 0;
    if (nowMs - at > windowMs || at > nowMs + 60000) continue;
    final actor = row['actor'] as String? ?? '';
    if (actor.isEmpty) continue;
    final kind = row['kind'] as String? ?? '';
    final action = row['body'] as String? ?? '';
    if (kind == 'typing') {
      final key = '$actor|typing';
      if (action == 'start') {
        active[key] = SgActiveActivity(
          actor: actor,
          kind: SgActivityKind.typing,
        );
      } else {
        active.remove(key);
      }
    } else if (kind == 'activity') {
      final parts = action.split(':');
      final parsed = SgActivityKindWire.fromWire(parts.first);
      if (parsed == null) continue;
      final key = '$actor|${parsed.wireValue}';
      if (parts.length > 1 && parts[1] == 'start') {
        active[key] = SgActiveActivity(actor: actor, kind: parsed);
      } else {
        active.remove(key);
      }
    }
  }
  return active.values.toList(growable: false);
}

/// Shared local time from a contact. Offsets are minutes from UTC. SG:MSG-37
class SgTimeShare {
  const SgTimeShare({
    required this.utcOffsetMin,
    this.quietStartMin,
    this.quietEndMin,
  });

  final int utcOffsetMin;
  final int? quietStartMin;
  final int? quietEndMin;

  Map<String, Object?> toJson() => <String, Object?>{
    'utc_offset_min': utcOffsetMin,
    if (quietStartMin != null) 'quiet_start_min': quietStartMin,
    if (quietEndMin != null) 'quiet_end_min': quietEndMin,
  };

  static SgTimeShare? fromJson(Map<String, Object?> json) {
    final offset = json['utc_offset_min'];
    if (offset is! int || offset < -840 || offset > 840) return null;
    final start = json['quiet_start_min'];
    final end = json['quiet_end_min'];
    final validStart = start is int && start >= 0 && start < 1440;
    final validEnd = end is int && end >= 0 && end < 1440;
    return SgTimeShare(
      utcOffsetMin: offset,
      quietStartMin: validStart ? start : null,
      quietEndMin: validEnd ? end : null,
    );
  }

  String encode() => jsonEncode(toJson());

  static SgTimeShare? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return SgTimeShare.fromJson(decoded.cast<String, Object?>());
    } on Object {
      return null;
    }
  }
}

/// Builds the share payload from the device offset and optional quiet hours.
SgTimeShare sgTimeShareFor({
  required Duration utcOffset,
  int? quietStartMin,
  int? quietEndMin,
}) => SgTimeShare(
  utcOffsetMin: utcOffset.inMinutes,
  quietStartMin: quietStartMin,
  quietEndMin: quietEndMin,
);

/// Minutes since midnight in the contact's local time. SG:MSG-37
int sgContactLocalMinuteOfDay(int nowUtcMs, int utcOffsetMin) {
  final local = DateTime.fromMillisecondsSinceEpoch(
    nowUtcMs,
    isUtc: true,
  ).add(Duration(minutes: utcOffsetMin));
  return local.hour * 60 + local.minute;
}

/// True when the contact's shared quiet hours cover the current moment.
/// Overnight ranges such as 22:00 to 07:00 wrap around midnight.
bool sgIsQuietHours(int nowUtcMs, SgTimeShare share) {
  final start = share.quietStartMin;
  final end = share.quietEndMin;
  if (start == null || end == null || start == end) return false;
  final minute = sgContactLocalMinuteOfDay(nowUtcMs, share.utcOffsetMin);
  if (start < end) return minute >= start && minute < end;
  return minute >= start || minute < end;
}

/// Extracts the first http or https URL from a message body. SG:MSG-08
String? sgFirstLinkUrl(String body) {
  final match = RegExp(
    r"https?://[^\s<>')\]]+",
    caseSensitive: false,
  ).firstMatch(body);
  if (match == null) return null;
  var url = match.group(0) ?? '';
  while (url.isNotEmpty && '.,;:!?'.contains(url[url.length - 1])) {
    url = url.substring(0, url.length - 1);
  }
  return url.isEmpty ? null : url;
}

const Set<String> _trackingParams = <String>{
  'fbclid',
  'gclid',
  'dclid',
  'msclkid',
  'yclid',
  'igshid',
  'mc_cid',
  'mc_eid',
  '_hsenc',
  '_hsmi',
  'mkt_tok',
  'si',
  'spm',
};

/// Removes tracking query parameters and the fragment from a URL. SG:MSG-08
String sgStripTrackingParams(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null) return url;
  final kept = <String, List<String>>{};
  uri.queryParametersAll.forEach((key, values) {
    final lower = key.toLowerCase();
    if (lower.startsWith('utm_') || _trackingParams.contains(lower)) return;
    kept[key] = values;
  });
  final rebuilt = uri.replace(
    queryParameters: kept.isEmpty ? null : kept,
    fragment: null,
  );
  var text = rebuilt.toString();
  if (kept.isEmpty) {
    final index = text.indexOf('?');
    if (index >= 0) text = text.substring(0, index);
  }
  final hash = text.indexOf('#');
  if (hash >= 0) text = text.substring(0, hash);
  return text;
}

final RegExp _ipv4Pattern = RegExp(r'^\d{1,3}(\.\d{1,3}){3}$');

/// Unsafe links show a collapsed card and are never fetched. SG:MSG-08
bool sgIsUnsafeLink(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.hasScheme) return true;
  if (uri.scheme.toLowerCase() != 'https') return true;
  if (uri.host.isEmpty) return true;
  if (uri.userInfo.isNotEmpty) return true;
  if (uri.hasPort && uri.port != 443) return true;
  if (url.length > 2048) return true;
  final host = uri.host.toLowerCase();
  if (host == 'localhost' || host.endsWith('.localhost')) return true;
  if (_ipv4Pattern.hasMatch(host)) return true;
  if (host.contains(':') || host.startsWith('[')) return true;
  if (host.split('.').any((part) => part.startsWith('xn--'))) return true;
  return false;
}

/// One cached preview card for a link. SG:MSG-08
class SgLinkPreview {
  const SgLinkPreview({
    required this.url,
    required this.title,
    required this.description,
    required this.site,
    required this.unsafe,
    required this.fetchedAtMs,
  });

  final String url;
  final String title;
  final String description;
  final String site;
  final bool unsafe;
  final int fetchedAtMs;
}

String _decodeEntities(String input) => input
    .replaceAll('&amp;', '&')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&#x27;', "'")
    .replaceAll('&nbsp;', ' ');

String _cleanText(String input, int maxLength) {
  final withoutTags = input.replaceAll(RegExp(r'<[^>]*>'), ' ');
  final collapsed = withoutTags.replaceAll(RegExp(r'\s+'), ' ').trim();
  final clean = _decodeEntities(collapsed);
  return clean.length <= maxLength ? clean : clean.substring(0, maxLength);
}

String? _metaContent(String html, List<String> names) {
  final metaTags = RegExp(
    r'<meta\b[^>]*>',
    caseSensitive: false,
  ).allMatches(html);
  for (final tag in metaTags) {
    final tagText = tag.group(0) ?? '';
    final nameMatch = RegExp(
      r'''(?:property|name)\s*=\s*["']([^"']+)["']''',
      caseSensitive: false,
    ).firstMatch(tagText);
    if (nameMatch == null) continue;
    if (!names.contains(nameMatch.group(1)!.toLowerCase())) continue;
    final content = RegExp(
      r'''content\s*=\s*["']([^"']*)["']''',
      caseSensitive: false,
    ).firstMatch(tagText);
    if (content == null) continue;
    final value = _cleanText(content.group(1) ?? '', 300);
    if (value.isNotEmpty) return value;
  }
  return null;
}

/// Parses title, description and site name from one HTML page. SG:MSG-08
SgLinkPreview sgParseLinkPreviewHtml(
  String html, {
  required String url,
  required int nowMs,
  bool unsafe = false,
}) {
  final uri = Uri.tryParse(url);
  final site = uri?.host ?? '';
  if (unsafe) {
    return SgLinkPreview(
      url: url,
      title: '',
      description: '',
      site: site,
      unsafe: true,
      fetchedAtMs: nowMs,
    );
  }
  final title =
      _metaContent(html, const <String>['og:title', 'twitter:title']) ??
      (() {
        final match = RegExp(
          r'<title[^>]*>([\s\S]*?)</title>',
          caseSensitive: false,
        ).firstMatch(html);
        return match == null ? '' : _cleanText(match.group(1) ?? '', 200);
      })();
  final description =
      _metaContent(html, const <String>[
        'og:description',
        'twitter:description',
        'description',
      ]) ??
      '';
  final siteName =
      _metaContent(html, const <String>['og:site_name', 'twitter:site']) ??
      site;
  return SgLinkPreview(
    url: url,
    title: title,
    description: description,
    site: siteName,
    unsafe: false,
    fetchedAtMs: nowMs,
  );
}

/// Fetches link previews on the sender phone. Tests supply their own double.
abstract interface class SgLinkPreviewFetcher {
  /// Returns the preview, or null on network or timeout failure.
  Future<SgLinkPreview?> fetch(String url);
}

/// Real HTTP fetcher with a five-second budget, HTML-only responses and unsafe
/// links skipped without any request. SG:MSG-08
class HttpLinkPreviewFetcher implements SgLinkPreviewFetcher {
  HttpLinkPreviewFetcher({int Function()? clockMs, this.client})
    : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final int Function() clockMs;
  final HttpClient? client;

  @override
  Future<SgLinkPreview?> fetch(String url) async {
    if (sgIsUnsafeLink(url)) {
      return SgLinkPreview(
        url: url,
        title: '',
        description: '',
        site: Uri.tryParse(url)?.host ?? '',
        unsafe: true,
        fetchedAtMs: clockMs(),
      );
    }
    final httpClient = client ?? HttpClient();
    final ownsClient = client == null;
    httpClient.connectionTimeout = sgLinkPreviewBudget;
    try {
      return await _fetchWithBudget(
        httpClient,
        url,
      ).timeout(sgLinkPreviewBudget);
    } on Object {
      return null;
    } finally {
      if (ownsClient) httpClient.close(force: true);
    }
  }

  Future<SgLinkPreview?> _fetchWithBudget(
    HttpClient client,
    String url,
  ) async {
    var current = url;
    for (var hop = 0; hop <= 3; hop++) {
      // Every hop, including redirect targets, must pass the unsafe link check.
      if (sgIsUnsafeLink(current)) return null;
      final request = await client.getUrl(Uri.parse(current));
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptHeader, 'text/html');
      final response = await request.close();
      if (response.statusCode >= 300 && response.statusCode < 400) {
        final location = response.headers.value(HttpHeaders.locationHeader);
        await response.drain<void>();
        if (location == null || location.isEmpty || hop == 3) return null;
        final resolved = Uri.tryParse(current)?.resolve(location);
        if (resolved == null || !resolved.hasScheme) return null;
        current = resolved.toString();
        continue;
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        await response.drain<void>();
        return null;
      }
      final contentType = response.headers.contentType?.mimeType ?? '';
      if (contentType.isNotEmpty && contentType != 'text/html') {
        await response.drain<void>();
        return null;
      }
      final bytes = <int>[];
      await for (final chunk in response) {
        bytes.addAll(chunk);
        if (bytes.length >= sgLinkPreviewMaxBytes) break;
      }
      final html = utf8.decode(
        bytes.length > sgLinkPreviewMaxBytes
            ? bytes.sublist(0, sgLinkPreviewMaxBytes)
            : bytes,
        allowMalformed: true,
      );
      return sgParseLinkPreviewHtml(html, url: current, nowMs: clockMs());
    }
    return null;
  }
}

/// Unsafe collapsed card placeholder that is cached without a network request.
SgLinkPreview sgUnsafeLinkPreview(String url, {required int nowMs}) =>
    sgParseLinkPreviewHtml('', url: url, nowMs: nowMs, unsafe: true);
