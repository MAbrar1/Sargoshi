// @summary Emoji and sticker search depth for P07B-S03: meaning search in English, Urdu and Roman Urdu, recents, skin-tone memory and the sticker meaning model.
// SG:EXP-05 — emoji and sticker search by meaning in English, Urdu and Roman Urdu with recents and skin-tone memory.
import '../platform/sg_platform_bridge.dart';
import 'sg_messaging_models.dart';

/// Skin-tone memory choices. Order matches the standard modifier order.
/// SG:EXP-05
enum SgEmojiSkinTone {
  defaultTone,
  light,
  mediumLight,
  medium,
  mediumDark,
  dark,
}

extension SgEmojiSkinToneWire on SgEmojiSkinTone {
  String get wireValue => switch (this) {
    SgEmojiSkinTone.defaultTone => 'default',
    SgEmojiSkinTone.light => 'light',
    SgEmojiSkinTone.mediumLight => 'mediumLight',
    SgEmojiSkinTone.medium => 'medium',
    SgEmojiSkinTone.mediumDark => 'mediumDark',
    SgEmojiSkinTone.dark => 'dark',
  };

  String get modifier => switch (this) {
    SgEmojiSkinTone.defaultTone => '',
    SgEmojiSkinTone.light => '\u{1F3FB}',
    SgEmojiSkinTone.mediumLight => '\u{1F3FC}',
    SgEmojiSkinTone.medium => '\u{1F3FD}',
    SgEmojiSkinTone.mediumDark => '\u{1F3FE}',
    SgEmojiSkinTone.dark => '\u{1F3FF}',
  };

  static SgEmojiSkinTone fromWire(String? value) {
    for (final tone in SgEmojiSkinTone.values) {
      if (tone.wireValue == value) return tone;
    }
    return SgEmojiSkinTone.defaultTone;
  }
}

const Set<String> _skinToneBaseEmojis = <String>{
  '👍',
  '👎',
  '👏',
  '🙏',
  '🤝',
  '👋',
  '🙌',
  '👌',
  '✌️',
  '🤞',
  '👊',
  '✊',
  '🤛',
  '🤜',
  '🤟',
  '🤘',
  '👈',
  '👉',
  '👆',
  '👇',
  '☝️',
  '✋',
  '🤚',
  '🖐️',
  '🖖',
};

/// True when [emoji] accepts a skin-tone modifier. Already toned emojis keep
/// their own tone. SG:EXP-05
bool sgEmojiSupportsSkinTone(String emoji) =>
    _skinToneBaseEmojis.contains(emoji);

/// Applies the remembered skin tone to a base emoji. SG:EXP-05
String sgApplySkinTone(String emoji, SgEmojiSkinTone tone) {
  if (tone == SgEmojiSkinTone.defaultTone) return emoji;
  if (!sgEmojiSupportsSkinTone(emoji)) return emoji;
  if (emoji.runes.any((rune) => rune >= 0x1F3FB && rune <= 0x1F3FF)) {
    return emoji;
  }
  return '$emoji${tone.modifier}';
}

/// One sticker in an installed pack with meaning keywords in three languages.
/// Sticker packs themselves arrive with EXP-03 in P08; the search works on any
/// installed catalog. SG:EXP-05
class SgStickerMeaning {
  const SgStickerMeaning({
    required this.id,
    required this.packId,
    required this.preview,
    required this.english,
    required this.urdu,
    required this.romanUrdu,
  });

  final String id;
  final String packId;
  final String preview;
  final List<String> english;
  final List<String> urdu;
  final List<String> romanUrdu;
}

/// Searches stickers by English, Urdu or Roman Urdu meaning. Empty query lists
/// all. SG:EXP-05
List<SgStickerMeaning> sgSearchStickersIn(
  List<SgStickerMeaning> catalog,
  String query,
) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return List<SgStickerMeaning>.unmodifiable(catalog);
  bool hit(String value) {
    final lower = value.toLowerCase();
    return lower.contains(q) || lower.startsWith(q);
  }

  return catalog
      .where(
        (entry) =>
            entry.english.any(hit) ||
            entry.urdu.any(hit) ||
            entry.romanUrdu.any(hit),
      )
      .toList(growable: false);
}

/// Nearest matching emoji list for a meaning query. Thin alias kept so the
/// picker and tests share one meaning search. SG:EXP-05
List<SgEmojiMeaning> sgSearchEmojiMeanings(String query) =>
    sgSearchEmojis(query);

/// Recents stay newest first and capped. SG:EXP-05
List<String> sgRecordEmojiRecent(
  List<String> current,
  String emoji, {
  int max = 24,
}) {
  final next = List<String>.of(current)..remove(emoji);
  next.insert(0, emoji);
  if (next.length > max) next.removeRange(max, next.length);
  return List<String>.unmodifiable(next);
}

/// Persistence for recents and skin-tone memory. The production store uses the
/// existing Android settings channel; widget and data tests use a fake.
/// SG:EXP-05
abstract interface class SgEmojiPrefsStore {
  Future<List<String>> loadRecents();
  Future<void> saveRecents(List<String> recents);
  Future<SgEmojiSkinTone> loadSkinTone();
  Future<void> saveSkinTone(SgEmojiSkinTone tone);
}

class SgBridgeEmojiPrefsStore implements SgEmojiPrefsStore {
  const SgBridgeEmojiPrefsStore(this.bridge);

  final SgPlatformBridge bridge;

  @override
  Future<List<String>> loadRecents() async {
    try {
      final raw = await bridge.readSetting(SgSettingKeys.emojiRecents);
      if (raw == null || raw.trim().isEmpty) return const <String>[];
      return raw
          .split(',')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false);
    } on Object {
      return const <String>[];
    }
  }

  @override
  Future<void> saveRecents(List<String> recents) async {
    try {
      await bridge.writeSetting(
        SgSettingKeys.emojiRecents,
        recents.take(24).join(','),
      );
    } on Object {
      // Recents are best effort and never block picking an emoji.
    }
  }

  @override
  Future<SgEmojiSkinTone> loadSkinTone() async {
    try {
      return SgEmojiSkinToneWire.fromWire(
        await bridge.readSetting(SgSettingKeys.emojiSkinTone),
      );
    } on Object {
      return SgEmojiSkinTone.defaultTone;
    }
  }

  @override
  Future<void> saveSkinTone(SgEmojiSkinTone tone) async {
    try {
      await bridge.writeSetting(SgSettingKeys.emojiSkinTone, tone.wireValue);
    } on Object {
      // The remembered tone is best effort; the picker still works.
    }
  }
}
