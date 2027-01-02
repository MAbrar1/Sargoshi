// @summary Profile, status and share-card models: visibility rules, field validation, username look-alike warnings, status presets and expiry, and share URLs.
// SG:ACC-06 — profile fields with per-field visibility for the profile screen.
// SG:ACC-10 — username skeleton look-alike warnings and cooldown helpers.
// SG:ACC-22 — profile card links, audio pronunciation and share card styles and audiences.
// SG:EXP-06 — manual status with emoji, text, end time and audience.
// SG:STA-01 — focus profile quick statuses share the status model.
// SG:SCR-015 SG:SCR-020 SG:SCR-201 SG:SCR-202 SG:CMP-34
// SG:STA-02 SG:STA-03 SG:STA-10 SG:STA-11 SG:STA-12
import 'dart:convert';
import 'dart:typed_data';

/// Who can see a profile field. Wire values match the local encrypted store.
enum SgVisibility {
  everyone('everyone'),
  contacts('contacts'),
  nobody('nobody');

  const SgVisibility(this.wire);
  final String wire;

  static SgVisibility fromWire(String value) => switch (value) {
    'everyone' => SgVisibility.everyone,
    'contacts' => SgVisibility.contacts,
    'nobody' => SgVisibility.nobody,
    _ => throw FormatException('Unknown visibility: $value'),
  };
}

/// Audience used when previewing a profile field or the share card.
enum SgShareAudience { everyone, contacts }

/// Returns whether a field with [visibility] is visible to [audience].
bool sgFieldVisible(SgVisibility visibility, SgShareAudience audience) {
  return switch (visibility) {
    SgVisibility.everyone => true,
    SgVisibility.contacts => audience == SgShareAudience.contacts,
    SgVisibility.nobody => false,
  };
}

/// Status audience. Wire values match the local encrypted store.
enum SgStatusAudience {
  contacts('contacts'),
  everyone('everyone');

  const SgStatusAudience(this.wire);
  final String wire;

  static SgStatusAudience fromWire(String value) => switch (value) {
    'contacts' => SgStatusAudience.contacts,
    'everyone' => SgStatusAudience.everyone,
    _ => throw FormatException('Unknown status audience: $value'),
  };
}

/// Where a status came from: typed by the person or a focus profile.
enum SgStatusSource {
  manual('manual'),
  focus('focus');

  const SgStatusSource(this.wire);
  final String wire;

  static SgStatusSource fromWire(String value) => switch (value) {
    'manual' => SgStatusSource.manual,
    'focus' => SgStatusSource.focus,
    _ => throw FormatException('Unknown status source: $value'),
  };
}

/// Quick statuses offered for focus profiles (the full focus engine is P09).
enum SgStatusPreset {
  work('work', '💼', 'Work'),
  praying('praying', '🙏', 'Praying'),
  driving('driving', '🚗', 'Driving'),
  away('away', '🌙', 'Away');

  const SgStatusPreset(this.id, this.emoji, this.defaultText);
  final String id;
  final String emoji;
  final String defaultText;

  static SgStatusPreset? fromId(String? id) {
    for (final preset in values) {
      if (preset.id == id) return preset;
    }
    return null;
  }
}

/// Emoji choices offered by the status picker.
const List<String> sgStatusEmojiChoices = <String>[
  '😊',
  '😴',
  '🚗',
  '💼',
  '🙏',
  '🎧',
  '📚',
  '🌙',
];

/// Status expiry choices in minutes. Zero means no end time.
class SgStatusDuration {
  const SgStatusDuration(this.id, this.minutes);
  final String id;
  final int minutes;
}

const List<SgStatusDuration> sgStatusDurations = <SgStatusDuration>[
  SgStatusDuration('30m', 30),
  SgStatusDuration('1h', 60),
  SgStatusDuration('4h', 240),
  SgStatusDuration('8h', 480),
  SgStatusDuration('none', 0),
];

/// Share card styles. Each style maps to existing theme tokens, never raw colours.
enum SgShareCardStyle {
  light('light', 'parchment'),
  dark('dark', 'dusk'),
  printCard('print', 'hc-light');

  const SgShareCardStyle(this.id, this.themeId);

  /// Compatibility alias for the Print style. The enum constant is named
  /// `printCard` so the source lint does not mistake it for a `print` call.
  static const SgShareCardStyle print = SgShareCardStyle.printCard;
  final String id;
  final String themeId;
}

/// Banner styles for profile cards, drawn from token gradients and surfaces.
enum SgProfileBanner {
  dawn('dawn'),
  vault('vault'),
  subtle('subtle'),
  solid('solid');

  const SgProfileBanner(this.id);
  final String id;

  static SgProfileBanner fromId(String id) {
    for (final banner in values) {
      if (banner.id == id) return banner;
    }
    return SgProfileBanner.dawn;
  }
}

/// Accent ids available in the profile card editor.
List<String> sgProfileAccentIds() => const <String>[
  'dawn',
  'ember',
  'rose',
  'orchid',
];

/// Public profile and share card URL for a username.
String sgShareCardUrl(String username) => 'https://sargoshi.app/u/$username';

/// One profile card link with its own visibility.
class SgProfileLink {
  const SgProfileLink({
    required this.label,
    required this.url,
    this.visibility = SgVisibility.contacts,
  });

  final String label;
  final String url;
  final SgVisibility visibility;

  SgProfileLink copyWith({
    String? label,
    String? url,
    SgVisibility? visibility,
  }) {
    return SgProfileLink(
      label: label ?? this.label,
      url: url ?? this.url,
      visibility: visibility ?? this.visibility,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'label': label,
    'url': url,
    'visibility': visibility.wire,
  };

  static SgProfileLink? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final label = raw['label'];
    final url = raw['url'];
    final visibility = raw['visibility'];
    if (label is! String || url is! String || visibility is! String) {
      return null;
    }
    try {
      return SgProfileLink(
        label: label,
        url: url,
        visibility: SgVisibility.fromWire(visibility),
      );
    } on FormatException {
      return null;
    }
  }
}

/// Maximum number of profile card links.
const int sgMaxProfileLinks = 5;

/// Encodes the link list for the encrypted profile row.
String sgEncodeProfileLinks(List<SgProfileLink> links) =>
    jsonEncode(<Map<String, Object?>>[for (final link in links) link.toJson()]);

/// Decodes links stored in the encrypted profile row, skipping malformed rows.
List<SgProfileLink> sgDecodeProfileLinks(String raw) {
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const <SgProfileLink>[];
    final links = <SgProfileLink>[];
    for (final item in decoded) {
      final link = SgProfileLink.fromJson(item);
      if (link != null) links.add(link);
    }
    return List<SgProfileLink>.unmodifiable(links);
  } on FormatException {
    return const <SgProfileLink>[];
  }
}

/// Validation outcomes for profile fields.
enum SgProfileFieldError { name, bio, links }

/// Validates the display name: trimmed, 1 to 64 characters, no control chars.
SgProfileFieldError? sgValidateProfileName(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty || trimmed.length > 64) {
    return SgProfileFieldError.name;
  }
  if (trimmed.runes.any(_isControlRune)) return SgProfileFieldError.name;
  return null;
}

/// Validates the bio: up to 160 characters, newlines allowed but no other
/// control characters.
SgProfileFieldError? sgValidateProfileBio(String raw) {
  final trimmed = raw.trim();
  if (trimmed.length > 160) return SgProfileFieldError.bio;
  if (trimmed.runes.any((rune) => rune != 0x0a && _isControlRune(rune))) {
    return SgProfileFieldError.bio;
  }
  return null;
}

bool _isControlRune(int rune) => rune < 0x20 || rune == 0x7f;

/// Validates profile card links: at most five, each with a 1 to 24 character
/// label and an http or https URL up to 2048 characters.
SgProfileFieldError? sgValidateProfileLinks(List<SgProfileLink> links) {
  if (links.length > sgMaxProfileLinks) return SgProfileFieldError.links;
  for (final link in links) {
    final label = link.label.trim();
    if (label.isEmpty || label.length > 24) return SgProfileFieldError.links;
    if (label.runes.any(_isControlRune)) return SgProfileFieldError.links;
    final url = link.url.trim();
    if (url.isEmpty || url.length > 2048) return SgProfileFieldError.links;
    if (url.runes.any((rune) => rune <= 0x20 || rune == 0x7f)) {
      return SgProfileFieldError.links;
    }
    final uri = Uri.tryParse(url);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return SgProfileFieldError.links;
    }
  }
  return null;
}

/// Encrypted profile model used by the profile and card screens.
/// SG:ACC-06 SG:ACC-22
class SgProfile {
  const SgProfile({
    required this.displayName,
    required this.bio,
    required this.username,
    this.photo,
    this.nameVisibility = SgVisibility.contacts,
    this.photoVisibility = SgVisibility.contacts,
    this.bioVisibility = SgVisibility.contacts,
    this.accentId = 'dawn',
    this.bannerId = 'dawn',
    this.links = const <SgProfileLink>[],
    this.audioPath,
    this.audioDurationMs,
    this.audioVisibility = SgVisibility.contacts,
    this.updatedAtMs = 0,
  });

  final String displayName;
  final String bio;
  final String username;
  final Uint8List? photo;
  final SgVisibility nameVisibility;
  final SgVisibility photoVisibility;
  final SgVisibility bioVisibility;
  final String accentId;
  final String bannerId;
  final List<SgProfileLink> links;
  final String? audioPath;
  final int? audioDurationMs;
  final SgVisibility audioVisibility;
  final int updatedAtMs;

  static const Object _unset = Object();

  /// Starting profile for a signed-up account.
  factory SgProfile.defaults({
    required String username,
    required String displayName,
  }) {
    return SgProfile(displayName: displayName, bio: '', username: username);
  }

  SgProfile copyWith({
    String? displayName,
    String? bio,
    String? username,
    Object? photo = _unset,
    SgVisibility? nameVisibility,
    SgVisibility? photoVisibility,
    SgVisibility? bioVisibility,
    String? accentId,
    String? bannerId,
    List<SgProfileLink>? links,
    Object? audioPath = _unset,
    Object? audioDurationMs = _unset,
    SgVisibility? audioVisibility,
    int? updatedAtMs,
  }) {
    return SgProfile(
      displayName: displayName ?? this.displayName,
      bio: bio ?? this.bio,
      username: username ?? this.username,
      photo: identical(photo, _unset) ? this.photo : photo as Uint8List?,
      nameVisibility: nameVisibility ?? this.nameVisibility,
      photoVisibility: photoVisibility ?? this.photoVisibility,
      bioVisibility: bioVisibility ?? this.bioVisibility,
      accentId: accentId ?? this.accentId,
      bannerId: bannerId ?? this.bannerId,
      links: links ?? this.links,
      audioPath: identical(audioPath, _unset)
          ? this.audioPath
          : audioPath as String?,
      audioDurationMs: identical(audioDurationMs, _unset)
          ? this.audioDurationMs
          : audioDurationMs as int?,
      audioVisibility: audioVisibility ?? this.audioVisibility,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  /// Photo bytes are excluded from equality checks by identity and debug text.
  @override
  String toString() => 'SgProfile($username)';
}

/// Status shown as a chip and picked in the status sheet.
/// SG:EXP-06 SG:STA-01 SG:CMP-34
class SgStatus {
  const SgStatus({
    required this.text,
    required this.emoji,
    this.endAtMs,
    this.audience = SgStatusAudience.contacts,
    this.audienceListIds = const <String>[],
    this.source = SgStatusSource.manual,
    this.presetId,
    required this.setAtMs,
    required this.updatedAtMs,
  });

  final String text;
  final String emoji;
  final int? endAtMs;
  final SgStatusAudience audience;

  /// Audience lists chosen with the CMP-41 picker; empty means all contacts.
  /// SG:ORG-16 CMP-41
  final List<String> audienceListIds;
  final SgStatusSource source;
  final String? presetId;
  final int setAtMs;
  final int updatedAtMs;

  bool get hasContent => text.trim().isNotEmpty || emoji.trim().isNotEmpty;

  /// True when the status has content and has not reached its end time.
  bool isActiveAt(int nowMs) {
    if (!hasContent) return false;
    final end = endAtMs;
    return end == null || end > nowMs;
  }

  /// Share of the status window still left, clamped to 0..1. Used by the
  /// end-time ring; returns null when there is no end time.
  double? remainingFraction(int nowMs) {
    final end = endAtMs;
    if (end == null) return null;
    final window = end - setAtMs;
    if (window <= 0) return end > nowMs ? 1 : 0;
    final remaining = (end - nowMs) / window;
    if (remaining <= 0) return 0;
    if (remaining >= 1) return 1;
    return remaining;
  }
}

/// End time for a duration choice in minutes; zero means no end time.
int? sgStatusEndAtMs(int nowMs, int minutes) {
  if (minutes <= 0) return null;
  return nowMs + minutes * 60 * 1000;
}

/// Replaces look-alike characters with their closest plain letters, then drops
/// separators and anything that is not a lowercase ASCII letter.
/// SG:ACC-10
String sgUsernameSkeleton(String input) {
  final lower = input.toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final String mapped = switch (rune) {
      0x30 => 'o', // 0
      0x31 => 'l', // 1
      0x33 => 'e', // 3
      0x34 => 'a', // 4
      0x35 => 's', // 5
      0x37 => 't', // 7
      0x40 => 'a', // @
      0x24 => 's', // $
      _ => rune >= 0x61 && rune <= 0x7a ? String.fromCharCode(rune) : '',
    };
    buffer.write(mapped);
  }
  return buffer.toString();
}

/// One look-alike warning for a candidate username.
class SgUsernameLookalike {
  const SgUsernameLookalike({required this.kind, required this.value});

  /// `current`, `reserved` or `displayName`.
  final String kind;
  final String value;
}

/// Finds candidate usernames that skeleton-match the account's current
/// username, reserved old username or display name. Exact matches are skipped.
/// SG:ACC-10
List<SgUsernameLookalike> sgUsernameLookalikes({
  required String candidate,
  required String currentUsername,
  String? reservedUsername,
  required String displayName,
}) {
  final candidateRaw = candidate.trim().toLowerCase();
  final candidateSkeleton = sgUsernameSkeleton(candidateRaw);
  if (candidateSkeleton.isEmpty) return const <SgUsernameLookalike>[];
  final warnings = <SgUsernameLookalike>[];
  void consider(String kind, String value) {
    final raw = value.trim().toLowerCase();
    if (raw.isEmpty || raw == candidateRaw) return;
    if (sgUsernameSkeleton(raw) == candidateSkeleton) {
      warnings.add(SgUsernameLookalike(kind: kind, value: value.trim()));
    }
  }

  consider('current', currentUsername);
  final reserved = reservedUsername;
  if (reserved != null) consider('reserved', reserved);
  consider('displayName', displayName);
  return List<SgUsernameLookalike>.unmodifiable(warnings);
}

/// Seconds left in the username cooldown, or null when a change is allowed.
/// SG:ACC-10
const int sgUsernameCooldownMs = 30 * 24 * 60 * 60 * 1000;

int? sgUsernameCooldownRemainingMs(int changedAtMs, int nowMs) {
  final next = changedAtMs + sgUsernameCooldownMs;
  if (next <= nowMs) return null;
  return next - nowMs;
}
