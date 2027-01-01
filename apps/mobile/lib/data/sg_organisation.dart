// @summary Organisation and identity models for P07A-S06: stars, pins, labels, Saved Messages, media items, personas and burner usernames with a real gateway client.
// SG:ORG-03 — starred message models and chat-and-date grouping with search.
// SG:ORG-04 — Saved Messages items with tags, voice, file and quick capture helpers.
// SG:ORG-06 — pinned message models for the stacked bar and full list sheet.
// SG:ORG-08 — colour labels: many per chat, small dots and folder label rule.
// SG:PER-01 STA-06 — persona models, colour rings, validation and speaking-as rules.
// SG:PER-02 STA-05 — burner username models, countdown, one-time extend, revoke and expiry helpers.
// SG:SCR-032 — media gallery item models for one chat.
import 'dart:convert';
import 'dart:typed_data';

import 'sg_gateway_http.dart';

/// Chat id of Saved Messages (note to self). SG:ORG-04
const String sgSavedChatId = 'saved';

/// Shortest burner username lifetime the gateway accepts. SG:PER-02
const int sgBurnerMinTtlSeconds = 60;

/// Longest burner username lifetime the gateway accepts (30 days). SG:PER-02
const int sgBurnerMaxTtlSeconds = 30 * 24 * 3600;

/// Burner usernames with at most this much time left are auto-extended once.
/// SG:PER-02
const int sgBurnerAutoExtendWindowMs = 3600 * 1000;

/// Preset lifetimes shown in the burner create form, in seconds. SG:PER-02
const List<int> sgBurnerTtlPresetsSeconds = <int>[
  3600,
  24 * 3600,
  7 * 24 * 3600,
  30 * 24 * 3600,
];

/// Metadata for `Burner usernames` from settings.csv. SG:STA-05
abstract final class SgBurnerSetting {
  static const String id = 'STA-05';
  static const String groupLetter = 'A';
  static const String group = 'Account and profile';
  static const String labelKey = 'sta05Label';
  static const String scope = 'G';
  static const String featureId = 'PER-02';
  static const String settingText = 'Burner usernames';
  static const String optionsText = 'Create, set end date, revoke';
  static const String defaultValueText = 'None';
}

/// Metadata for `Personas` from settings.csv. SG:STA-06
abstract final class SgPersonaSetting {
  static const String id = 'STA-06';
  static const String groupLetter = 'A';
  static const String group = 'Account and profile';
  static const String labelKey = 'sta06Label';
  static const String scope = 'C';
  static const String featureId = 'PER-01';
  static const String settingText = 'Personas';
  static const String optionsText = 'Create, assign to a chat or group';
  static const String defaultValueText = 'None';
}

/// Colour ring ids for personas, all mapped to theme tokens. SG:PER-01
const List<String> sgPersonaColorRings = <String>[
  'accent',
  'info',
  'success',
  'warning',
  'danger',
  'vault',
];

/// Longest persona name and bio accepted locally. SG:PER-01
const int sgPersonaNameMax = 40;
const int sgPersonaBioMax = 120;

/// Longest label name and saved tag accepted locally. SG:ORG-08 ORG-04
const int sgLabelNameMax = 24;
const int sgSavedTagMax = 20;

/// A colour label that can sit on many chats. SG:ORG-08
class SgChatLabel {
  const SgChatLabel({
    required this.id,
    required this.name,
    required this.color,
    required this.createdAtMs,
  });

  final String id;
  final String name;
  final String color;
  final int createdAtMs;

  SgChatLabel copyWith({String? name, String? color}) => SgChatLabel(
    id: id,
    name: name ?? this.name,
    color: color ?? this.color,
    createdAtMs: createdAtMs,
  );
}

/// True when [name] is a valid label name. SG:ORG-08
bool sgValidLabelName(String name) {
  final trimmed = name.trim();
  return trimmed.isNotEmpty && trimmed.length <= sgLabelNameMax;
}

/// A persona with its own name, bio, photo and colour ring. SG:PER-01
class SgPersona {
  const SgPersona({
    required this.id,
    required this.name,
    required this.bio,
    required this.colorRing,
    this.photo,
    required this.createdAtMs,
    required this.updatedAtMs,
  });

  final String id;
  final String name;
  final String bio;
  final String colorRing;
  final Uint8List? photo;
  final int createdAtMs;
  final int updatedAtMs;

  SgPersona copyWith({
    String? name,
    String? bio,
    String? colorRing,
    Uint8List? photo,
    bool clearPhoto = false,
    int? updatedAtMs,
  }) => SgPersona(
    id: id,
    name: name ?? this.name,
    bio: bio ?? this.bio,
    colorRing: colorRing ?? this.colorRing,
    photo: clearPhoto ? null : (photo ?? this.photo),
    createdAtMs: createdAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
}

/// True when a persona name and bio pass the local rules. SG:PER-01
bool sgValidPersonaName(String name) {
  final trimmed = name.trim();
  return trimmed.isNotEmpty && trimmed.length <= sgPersonaNameMax;
}

bool sgValidPersonaBio(String bio) => bio.trim().length <= sgPersonaBioMax;

/// A starred message with the chat title for grouping. SG:ORG-03
class SgStarredItem {
  const SgStarredItem({
    required this.messageId,
    required this.chatId,
    required this.chatTitle,
    required this.body,
    required this.starredAtMs,
    required this.createdAtMs,
  });

  final String messageId;
  final String chatId;
  final String chatTitle;
  final String body;
  final int starredAtMs;
  final int createdAtMs;

  String get displayChat => chatTitle.trim().isEmpty ? chatId : chatTitle.trim();
}

/// One group of starred messages: same chat and same local calendar day.
/// SG:ORG-03
class SgStarredGroup {
  const SgStarredGroup({
    required this.chatId,
    required this.chatTitle,
    required this.dayMs,
    required this.items,
  });

  final String chatId;
  final String chatTitle;
  final int dayMs;
  final List<SgStarredItem> items;
}

/// Local midnight for the calendar day of [timeMs] in the device time zone.
/// SG:ORG-03
int sgLocalDayStartMs(int timeMs) {
  final local = DateTime.fromMillisecondsSinceEpoch(timeMs);
  return DateTime(local.year, local.month, local.day).millisecondsSinceEpoch;
}

/// Groups starred messages by chat and then by local calendar day, newest
/// first. SG:ORG-03
List<SgStarredGroup> sgGroupStarred(List<SgStarredItem> items) {
  final ordered = List<SgStarredItem>.of(items)
    ..sort((a, b) {
      final byTime = b.starredAtMs.compareTo(a.starredAtMs);
      return byTime != 0 ? byTime : b.messageId.compareTo(a.messageId);
    });
  final groups = <String, SgStarredGroup>{};
  for (final item in ordered) {
    final dayMs = sgLocalDayStartMs(item.starredAtMs);
    final key = '${item.chatId}|$dayMs';
    final existing = groups[key];
    if (existing == null) {
      groups[key] = SgStarredGroup(
        chatId: item.chatId,
        chatTitle: item.displayChat,
        dayMs: dayMs,
        items: <SgStarredItem>[item],
      );
    } else {
      existing.items.add(item);
    }
  }
  return groups.values.toList(growable: false);
}

/// Filters starred items by chat title, chat id or message body. SG:ORG-03
List<SgStarredItem> sgFilterStarred(List<SgStarredItem> items, String query) {
  final clean = query.trim().toLowerCase();
  if (clean.isEmpty) return items;
  return items
      .where(
        (item) =>
            item.body.toLowerCase().contains(clean) ||
            item.chatTitle.toLowerCase().contains(clean) ||
            item.chatId.toLowerCase().contains(clean),
      )
      .toList(growable: false);
}

/// A pinned message inside one chat. SG:ORG-06
class SgPinnedMessage {
  const SgPinnedMessage({
    required this.messageId,
    required this.chatId,
    required this.body,
    required this.pinnedAtMs,
    required this.createdAtMs,
  });

  final String messageId;
  final String chatId;
  final String body;
  final int pinnedAtMs;
  final int createdAtMs;
}

/// Kind of a Saved Messages entry. SG:ORG-04
enum SgSavedKind { text, voice, file }

extension SgSavedKindWire on SgSavedKind {
  String get wireValue => name;
  static SgSavedKind fromWire(String? value) {
    for (final item in SgSavedKind.values) {
      if (item.name == value) return item;
    }
    return SgSavedKind.text;
  }
}

/// One Saved Messages entry: text, voice note or file, with tags. SG:ORG-04
class SgSavedItem {
  const SgSavedItem({
    required this.id,
    required this.body,
    required this.kind,
    required this.createdAtMs,
    this.attachmentName,
    this.attachmentPath,
    this.durationMs,
    this.tags = const <String>[],
  });

  final String id;
  final String body;
  final SgSavedKind kind;
  final int createdAtMs;
  final String? attachmentName;
  final String? attachmentPath;
  final int? durationMs;
  final List<String> tags;

  SgSavedItem copyWith({List<String>? tags}) => SgSavedItem(
    id: id,
    body: body,
    kind: kind,
    createdAtMs: createdAtMs,
    attachmentName: attachmentName,
    attachmentPath: attachmentPath,
    durationMs: durationMs,
    tags: tags ?? this.tags,
  );
}

/// Trims, lowercases and de-duplicates a saved tag list. SG:ORG-04
List<String> sgNormalizeSavedTags(Iterable<String> tags) {
  final result = <String>[];
  for (final raw in tags) {
    final tag = raw.trim().toLowerCase();
    if (tag.isEmpty || tag.length > sgSavedTagMax) continue;
    if (!result.contains(tag)) result.add(tag);
  }
  return result;
}

/// Kind of a media or file attachment shown in the chat gallery. SG:SCR-032
enum SgMediaKind { image, video, voice, file }

extension SgMediaKindWire on SgMediaKind {
  String get wireValue => name;
  String get icon => switch (this) {
    SgMediaKind.image => 'image',
    SgMediaKind.video => 'video',
    SgMediaKind.voice => 'microphone',
    SgMediaKind.file => 'file-text',
  };
  static SgMediaKind fromWire(String? value) {
    for (final item in SgMediaKind.values) {
      if (item.name == value) return item;
    }
    return SgMediaKind.file;
  }
}

/// One attachment record in the chat media gallery. SG:SCR-032
class SgMediaItem {
  const SgMediaItem({
    required this.id,
    required this.chatId,
    required this.kind,
    required this.name,
    required this.createdAtMs,
    this.messageId,
    this.path,
    this.sizeBytes = 0,
    this.durationMs,
  });

  final String id;
  final String chatId;
  final String? messageId;
  final SgMediaKind kind;
  final String name;
  final String? path;
  final int sizeBytes;
  final int? durationMs;
  final int createdAtMs;
}

/// Human file size for a gallery item. SG:SCR-032
String sgMediaSizeLabel(int bytes) {
  if (bytes <= 0) return '';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

/// Lifecycle state of a burner username at one instant. SG:PER-02
enum SgBurnerState { active, expired, revoked }

/// One burner username with its end date and one-time extend state.
/// SG:PER-02 STA-05
class SgBurnerUsername {
  const SgBurnerUsername({
    required this.username,
    required this.createdAtMs,
    required this.expiresAtMs,
    this.extendedOnce = false,
    this.revokedAtMs,
    this.chatsArchived = false,
  });

  final String username;
  final int createdAtMs;
  final int expiresAtMs;
  final bool extendedOnce;
  final int? revokedAtMs;
  final bool chatsArchived;

  SgBurnerState stateAt(int nowMs) {
    if (revokedAtMs != null) return SgBurnerState.revoked;
    if (expiresAtMs <= nowMs) return SgBurnerState.expired;
    return SgBurnerState.active;
  }

  bool isActiveAt(int nowMs) => stateAt(nowMs) == SgBurnerState.active;

  int remainingMs(int nowMs) {
    final left = expiresAtMs - nowMs;
    return left < 0 ? 0 : left;
  }

  bool canExtendAt(int nowMs) => stateAt(nowMs) == SgBurnerState.active && !extendedOnce;

  /// True when the burner is active, not yet extended and inside the auto
  /// extend window. SG:PER-02
  bool needsAutoExtendAt(int nowMs) =>
      canExtendAt(nowMs) && remainingMs(nowMs) <= sgBurnerAutoExtendWindowMs;

  SgBurnerUsername copyWith({
    int? expiresAtMs,
    bool? extendedOnce,
    int? revokedAtMs,
    bool? chatsArchived,
  }) => SgBurnerUsername(
    username: username,
    createdAtMs: createdAtMs,
    expiresAtMs: expiresAtMs ?? this.expiresAtMs,
    extendedOnce: extendedOnce ?? this.extendedOnce,
    revokedAtMs: revokedAtMs ?? this.revokedAtMs,
    chatsArchived: chatsArchived ?? this.chatsArchived,
  );
}

/// Local validation for a burner username: lowercase letters, digits and
/// underscores, 3 to 30 characters, starting with a letter. SG:PER-02
bool sgValidBurnerUsername(String username) {
  return RegExp(r'^[a-z][a-z0-9_]{2,29}$').hasMatch(username);
}

/// True when [ttlSeconds] is inside the gateway burner lifetime range.
/// SG:PER-02
bool sgValidBurnerTtl(int ttlSeconds) =>
    ttlSeconds >= sgBurnerMinTtlSeconds && ttlSeconds <= sgBurnerMaxTtlSeconds;

/// Countdown parts for a burner chip: days, hours and minutes remaining.
/// SG:PER-02
({int days, int hours, int minutes}) sgBurnerCountdown(int remainingMs) {
  final totalMinutes = remainingMs <= 0 ? 0 : remainingMs ~/ 60000;
  return (
    days: totalMinutes ~/ (24 * 60),
    hours: (totalMinutes ~/ 60) % 24,
    minutes: totalMinutes % 60,
  );
}

/// Gateway client for burner usernames. SG:PER-02 STA-05
abstract interface class SgBurnerApi {
  Future<List<SgBurnerUsername>> list();
  Future<SgBurnerUsername> create({
    required String username,
    required int ttlSeconds,
    required int nowMs,
  });
  Future<SgBurnerUsername> extendOnce({
    required String username,
    required int nowMs,
  });
  Future<void> revoke(String username, {required int nowMs});
}

/// Real HTTP client over the gateway burner endpoints. SG:PER-02
class SgGatewayBurnerApi implements SgBurnerApi {
  SgGatewayBurnerApi({
    required this.baseUri,
    required this.accessToken,
    SgGatewayHttp? http,
  }) : _http = http ?? SgGatewayHttp(baseUri: baseUri);

  final Uri baseUri;
  final String accessToken;
  final SgGatewayHttp _http;
  int _keySeq = 0;

  String _nextKey(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_keySeq++}';

  SgBurnerUsername _fromJson(Map<String, Object?> json) {
    final username = json['username'];
    final createdAt = json['created_at'];
    final expiresAt = json['expires_at'];
    if (username is! String || username.isEmpty) {
      throw const FormatException('Burner row needs a username');
    }
    final created = createdAt is num ? createdAt.toInt() : 0;
    final expires = expiresAt is num ? expiresAt.toInt() : 0;
    final revoked = json['revoked'] == true;
    final extended = json['extended'] == true;
    return SgBurnerUsername(
      username: username,
      createdAtMs: created * 1000,
      expiresAtMs: expires * 1000,
      extendedOnce: extended,
      revokedAtMs: revoked ? created * 1000 : null,
    );
  }

  @override
  Future<List<SgBurnerUsername>> list() async {
    final json = await _http.send(
      'GET',
      '/v1/accounts/burners',
      token: accessToken,
    );
    final rows = json?['burners'];
    if (rows is! List) return const <SgBurnerUsername>[];
    return rows
        .whereType<Map>()
        .map((row) => _fromJson(row.cast<String, Object?>()))
        .toList(growable: false);
  }

  @override
  Future<SgBurnerUsername> create({
    required String username,
    required int ttlSeconds,
    required int nowMs,
  }) async {
    final json = await _http.send(
      'POST',
      '/v1/accounts/burners',
      token: accessToken,
      idempotencyKey: _nextKey('burner-create'),
      body: <String, Object?>{
        'username': username,
        'ttl_seconds': ttlSeconds,
      },
    );
    if (json == null) throw const FormatException('Burner create returned no body');
    return _fromJson(json);
  }

  @override
  Future<SgBurnerUsername> extendOnce({
    required String username,
    required int nowMs,
  }) async {
    final json = await _http.send(
      'POST',
      '/v1/accounts/burners/$username/extend',
      token: accessToken,
      idempotencyKey: _nextKey('burner-extend'),
      body: const <String, Object?>{},
    );
    if (json == null) throw const FormatException('Burner extend returned no body');
    final parsed = _fromJson(json);
    return parsed.copyWith(extendedOnce: true);
  }

  @override
  Future<void> revoke(String username, {required int nowMs}) async {
    await _http.send(
      'DELETE',
      '/v1/accounts/burners/$username',
      token: accessToken,
    );
  }

  void close() => _http.close();
}

/// Encodes a burner username for a URL path segment. SG:PER-02
String sgBurnerPathSegment(String username) => Uri.encodeComponent(username);

/// Decodes an optional quick-capture payload shared into the app. SG:ORG-04
class SgQuickCapture {
  const SgQuickCapture({required this.kind, this.text, this.path, this.name});

  final SgSavedKind kind;
  final String? text;
  final String? path;
  final String? name;

  static SgQuickCapture? decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final kind = SgSavedKindWire.fromWire(decoded['kind'] as String?);
      final text = decoded['text'];
      final path = decoded['path'];
      final name = decoded['name'];
      if (kind == SgSavedKind.text && (text is! String || text.trim().isEmpty)) {
        return null;
      }
      if (kind != SgSavedKind.text && (path is! String || path.isEmpty)) {
        return null;
      }
      return SgQuickCapture(
        kind: kind,
        text: text is String ? text : null,
        path: path is String ? path : null,
        name: name is String && name.isNotEmpty ? name : null,
      );
    } on FormatException {
      return null;
    }
  }
}
