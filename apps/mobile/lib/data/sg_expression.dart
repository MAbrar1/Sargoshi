// SG:MSG-26 MSG-27 MSG-28 MSG-29 EXP-09 EXP-11
// @summary Models, settings metadata and pure helpers for P07B-S05: saved collections with colour and drag order, repeating scheduled messages, 24 text sticker styles, custom reactions with favourites, Nastaliq message style and shared chat theme consent.
// SG:MSG-26 — saved collections of starred messages and saved items, colour, order, read-only chat share and offline export.
// SG:MSG-27 — repeating scheduled messages (daily, weekly, monthly) with end date, next three send times, skip-next and pause.
// SG:MSG-28 — text stickers with 24 typographic styles including Nastaliq and Naskh, live preview and favourites.
// SG:MSG-29 — custom reactions from any emoji or sticker with favourites and per-chat allowed sets.
// SG:EXP-09 — Nastaliq message style options and Naskh fallback for small sizes.
// SG:EXP-11 — shared chat theme proposal, consent setting and switch off by either side.
// SG:STE-19 — Repeating scheduled messages metadata (scope C).
// SG:STE-20 — Saved collections metadata (scope G).
// SG:STE-21 — Custom reactions metadata (scope G).
// SG:STE-39 — Nastaliq message style metadata (scope G, C, default Off).
// SG:STE-40 — Shared chat theme metadata (scope G, C, default Ask).
import 'dart:math' as math;

/// STE-19 per-chat setting: repeating scheduled messages. SG:MSG-27
abstract final class SgRepeatingSetting {
  static const String id = 'STE-19';
  static const String key = 'repeating_scheduled';
  static const String defaultValue = 'view_edit';
}

/// STE-20 global setting: saved collections. SG:MSG-26
abstract final class SgCollectionsSetting {
  static const String id = 'STE-20';
  static const String key = 'saved_collections';
  static const String defaultValue = 'create_edit';
}

/// STE-21 global setting: custom reactions. SG:MSG-29
abstract final class SgCustomReactionsSetting {
  static const String id = 'STE-21';
  static const String key = 'custom_reactions';
  static const String defaultFavourites = '❤️ 😂 👍 🔥 🎉 🙏';
  static const String allowedKeyPrefix = 'allowed_reactions:';
}

/// STE-39 setting: Nastaliq message style (scope G, C; default Off). SG:EXP-09
abstract final class SgNastaliqSetting {
  static const String id = 'STE-39';
  static const String key = 'nastaliq_style';
  static const SgNastaliqStyle defaultValue = SgNastaliqStyle.off;
}

/// STE-40 setting: shared chat theme (scope G, C; default Ask). SG:EXP-11
abstract final class SgSharedThemeSetting {
  static const String id = 'STE-40';
  static const String key = 'shared_theme_consent';
  static const SgSharedThemeConsent defaultValue = SgSharedThemeConsent.ask;
}

/// Off, Urdu only or Everywhere. SG:EXP-09
enum SgNastaliqStyle { off, urduOnly, everywhere }

extension SgNastaliqStyleWire on SgNastaliqStyle {
  String get wireValue => switch (this) {
    SgNastaliqStyle.off => 'off',
    SgNastaliqStyle.urduOnly => 'urdu_only',
    SgNastaliqStyle.everywhere => 'everywhere',
  };

  static SgNastaliqStyle fromWire(String? value) => switch (value) {
    'urdu_only' => SgNastaliqStyle.urduOnly,
    'everywhere' => SgNastaliqStyle.everywhere,
    _ => SgNastaliqStyle.off,
  };
}

/// Ask, Auto-accept from contacts or Off. SG:EXP-11
enum SgSharedThemeConsent { ask, autoAcceptContacts, off }

extension SgSharedThemeConsentWire on SgSharedThemeConsent {
  String get wireValue => switch (this) {
    SgSharedThemeConsent.ask => 'ask',
    SgSharedThemeConsent.autoAcceptContacts => 'auto_contacts',
    SgSharedThemeConsent.off => 'off',
  };

  static SgSharedThemeConsent fromWire(String? value) => switch (value) {
    'auto_contacts' => SgSharedThemeConsent.autoAcceptContacts,
    'off' => SgSharedThemeConsent.off,
    _ => SgSharedThemeConsent.ask,
  };
}

/// One saved collection. SG:MSG-26
class SgCollection {
  const SgCollection({
    required this.id,
    required this.name,
    required this.colorId,
    required this.sortOrder,
    required this.createdAtMs,
    required this.updatedAtMs,
    this.itemCount = 0,
  });

  final String id;
  final String name;
  final String colorId;
  final int sortOrder;
  final int createdAtMs;
  final int updatedAtMs;
  final int itemCount;

  SgCollection copyWith({int? sortOrder, int? itemCount}) => SgCollection(
    id: id,
    name: name,
    colorId: colorId,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAtMs: createdAtMs,
    updatedAtMs: updatedAtMs,
    itemCount: itemCount ?? this.itemCount,
  );
}

/// Item kind inside a collection. SG:MSG-26
abstract final class SgCollectionItemKind {
  static const String message = 'message';
  static const String savedItem = 'saved_item';
}

/// One item inside a collection with a preview. SG:MSG-26
class SgCollectionItem {
  const SgCollectionItem({
    required this.collectionId,
    required this.kind,
    required this.refId,
    required this.addedAtMs,
    required this.preview,
  });

  final String collectionId;
  final String kind;
  final String refId;
  final int addedAtMs;
  final String preview;
}

/// Read-only collection share link scoped to one chat. SG:MSG-26
class SgCollectionShare {
  const SgCollectionShare({
    required this.token,
    required this.collectionId,
    required this.chatId,
    required this.createdBy,
    required this.createdAtMs,
    required this.revoked,
  });

  final String token;
  final String collectionId;
  final String chatId;
  final String createdBy;
  final int createdAtMs;
  final bool revoked;

  String get url => 'https://sargoshi.app/col/${Uri.encodeComponent(token)}';
}

/// Colour ids offered by the collection editor. SG:MSG-26
const List<String> sgCollectionColors = <String>[
  'saffron',
  'rose',
  'teal',
  'ocean',
  'orchid',
];

/// Repeat rules for scheduled messages. SG:MSG-27
enum SgRepeatRule { none, daily, weekly, monthly }

extension SgRepeatRuleWire on SgRepeatRule {
  String get wireValue => name;

  static SgRepeatRule fromWire(String? value) => switch (value) {
    'daily' => SgRepeatRule.daily,
    'weekly' => SgRepeatRule.weekly,
    'monthly' => SgRepeatRule.monthly,
    _ => SgRepeatRule.none,
  };
}

int _daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

/// Next occurrence after [fromMs] for [rule]. Monthly keeps the original day
/// of month, clamped to the last day of shorter months. SG:MSG-27
int sgNextOccurrenceMs(int fromMs, SgRepeatRule rule) {
  final local = DateTime.fromMillisecondsSinceEpoch(fromMs);
  switch (rule) {
    case SgRepeatRule.none:
      return fromMs;
    case SgRepeatRule.daily:
      return DateTime(
        local.year,
        local.month,
        local.day + 1,
        local.hour,
        local.minute,
        local.second,
      ).millisecondsSinceEpoch;
    case SgRepeatRule.weekly:
      return DateTime(
        local.year,
        local.month,
        local.day + 7,
        local.hour,
        local.minute,
        local.second,
      ).millisecondsSinceEpoch;
    case SgRepeatRule.monthly:
      final year = local.month == 12 ? local.year + 1 : local.year;
      final month = local.month == 12 ? 1 : local.month + 1;
      final day = math.min(local.day, _daysInMonth(year, month));
      return DateTime(
        year,
        month,
        day,
        local.hour,
        local.minute,
        local.second,
      ).millisecondsSinceEpoch;
  }
}

/// Next [count] send times after [startMs], stopping at [endAtMs] when set.
/// SG:MSG-27
List<int> sgNextRepeatTimes(
  int startMs,
  SgRepeatRule rule, {
  int count = 3,
  int? endAtMs,
}) {
  if (rule == SgRepeatRule.none) return const <int>[];
  final times = <int>[];
  var next = startMs;
  for (var i = 0; i < count; i++) {
    next = sgNextOccurrenceMs(next, rule);
    if (endAtMs != null && endAtMs > 0 && next > endAtMs) break;
    times.add(next);
  }
  return times;
}

/// One scheduled or repeating scheduled message. SG:MSG-27
class SgRepeatingSchedule {
  const SgRepeatingSchedule({
    required this.id,
    required this.chatId,
    required this.body,
    required this.releaseAtMs,
    required this.rule,
    required this.repeatEndAtMs,
    required this.paused,
    required this.skippedCount,
    required this.state,
    required this.createdAtMs,
  });

  final String id;
  final String chatId;
  final String body;
  final int releaseAtMs;
  final SgRepeatRule rule;
  final int? repeatEndAtMs;
  final bool paused;
  final int skippedCount;
  final String state;
  final int createdAtMs;

  bool get repeats => rule != SgRepeatRule.none;
  bool get isPaused => paused;
  bool get isDone => state == 'sent' || state == 'completed';

  /// Next three send times shown by SCR-043. SG:MSG-27
  List<int> get nextTimes => repeats
      ? sgNextRepeatTimes(
          releaseAtMs,
          rule,
          endAtMs: repeatEndAtMs,
        )
      : <int>[releaseAtMs];
}

/// One text sticker style. SG:MSG-28
class SgTextStickerStyle {
  const SgTextStickerStyle({
    required this.id,
    required this.labelKey,
    this.script = 'latin',
    this.weight = 600,
    this.italic = false,
    this.uppercase = false,
    this.letterSpacing = 0,
    this.boxed = false,
    this.stickerFill = false,
    this.underline = false,
  });

  final String id;
  final String labelKey;
  final String script;
  final int weight;
  final bool italic;
  final bool uppercase;
  final double letterSpacing;
  final bool boxed;
  final bool stickerFill;
  final bool underline;

  bool get usesNastaliq => script == 'nastaliq';
  bool get usesNaskh => script == 'naskh';
}

/// 24 typographic styles including Nastaliq and Naskh. SG:MSG-28
const List<SgTextStickerStyle> sgTextStickerStyles = <SgTextStickerStyle>[
  SgTextStickerStyle(id: 'clean', labelKey: 'stickerStyleClean'),
  SgTextStickerStyle(id: 'bold', labelKey: 'stickerStyleBold', weight: 800),
  SgTextStickerStyle(id: 'light', labelKey: 'stickerStyleLight', weight: 400),
  SgTextStickerStyle(id: 'italic', labelKey: 'stickerStyleItalic', italic: true),
  SgTextStickerStyle(
    id: 'caps',
    labelKey: 'stickerStyleCaps',
    uppercase: true,
    letterSpacing: 1.5,
  ),
  SgTextStickerStyle(
    id: 'wide',
    labelKey: 'stickerStyleWide',
    letterSpacing: 3,
  ),
  SgTextStickerStyle(
    id: 'under',
    labelKey: 'stickerStyleUnder',
    underline: true,
  ),
  SgTextStickerStyle(
    id: 'boxed',
    labelKey: 'stickerStyleBoxed',
    boxed: true,
  ),
  SgTextStickerStyle(
    id: 'badge',
    labelKey: 'stickerStyleBadge',
    boxed: true,
    stickerFill: true,
    uppercase: true,
  ),
  SgTextStickerStyle(
    id: 'mono',
    labelKey: 'stickerStyleMono',
    weight: 600,
    letterSpacing: 0.5,
  ),
  SgTextStickerStyle(id: 'serif', labelKey: 'stickerStyleSerif', weight: 400),
  SgTextStickerStyle(
    id: 'heavy',
    labelKey: 'stickerStyleHeavy',
    weight: 800,
    uppercase: true,
  ),
  SgTextStickerStyle(id: 'nastaliq', labelKey: 'stickerStyleNastaliq', script: 'nastaliq'),
  SgTextStickerStyle(id: 'nastaliqBold', labelKey: 'stickerStyleNastaliqBold', script: 'nastaliq', weight: 700),
  SgTextStickerStyle(id: 'nastaliqBoxed', labelKey: 'stickerStyleNastaliqBoxed', script: 'nastaliq', boxed: true),
  SgTextStickerStyle(id: 'nastaliqBadge', labelKey: 'stickerStyleNastaliqBadge', script: 'nastaliq', boxed: true, stickerFill: true),
  SgTextStickerStyle(id: 'naskh', labelKey: 'stickerStyleNaskh', script: 'naskh'),
  SgTextStickerStyle(id: 'naskhBold', labelKey: 'stickerStyleNaskhBold', script: 'naskh', weight: 700),
  SgTextStickerStyle(id: 'naskhBoxed', labelKey: 'stickerStyleNaskhBoxed', script: 'naskh', boxed: true),
  SgTextStickerStyle(id: 'naskhBadge', labelKey: 'stickerStyleNaskhBadge', script: 'naskh', boxed: true, stickerFill: true),
  SgTextStickerStyle(id: 'urduWide', labelKey: 'stickerStyleUrduWide', script: 'naskh', letterSpacing: 2),
  SgTextStickerStyle(id: 'urduUnder', labelKey: 'stickerStyleUrduUnder', script: 'naskh', underline: true),
  SgTextStickerStyle(id: 'air', labelKey: 'stickerStyleAir', weight: 400, letterSpacing: 2),
  SgTextStickerStyle(id: 'punch', labelKey: 'stickerStylePunch', weight: 800, italic: true),
];

SgTextStickerStyle sgTextStickerStyleById(String id) {
  for (final style in sgTextStickerStyles) {
    if (style.id == id) return style;
  }
  return sgTextStickerStyles.first;
}

/// One saved text sticker. SG:MSG-28
class SgTextSticker {
  const SgTextSticker({
    required this.id,
    required this.phrase,
    required this.styleId,
    required this.favourite,
    required this.createdAtMs,
  });

  final String id;
  final String phrase;
  final String styleId;
  final bool favourite;
  final int createdAtMs;
}

/// One custom reaction: an emoji, a sticker or both. SG:MSG-29
class SgCustomReaction {
  const SgCustomReaction({
    required this.id,
    required this.emoji,
    required this.stickerId,
    required this.favourite,
    required this.createdAtMs,
  });

  final String id;
  final String emoji;
  final String? stickerId;
  final bool favourite;
  final int createdAtMs;
}

/// Agreed shared chat theme both sides see. SG:EXP-11
class SgSharedTheme {
  const SgSharedTheme({
    required this.chatId,
    required this.wallpaper,
    required this.accent,
    required this.bubbleStyle,
    required this.agreedBy,
    required this.updatedAtMs,
  });

  final String chatId;
  final String wallpaper;
  final String accent;
  final String bubbleStyle;
  final String agreedBy;
  final int updatedAtMs;
}

/// State of one shared theme proposal. SG:EXP-11
enum SgThemeProposalState { pending, accepted, declined }

SgThemeProposalState _proposalState(String value) => switch (value) {
  'accepted' => SgThemeProposalState.accepted,
  'declined' => SgThemeProposalState.declined,
  _ => SgThemeProposalState.pending,
};

/// One shared chat theme proposal waiting for consent or decided. SG:EXP-11
class SgThemeProposal {
  const SgThemeProposal({
    required this.id,
    required this.chatId,
    required this.wallpaper,
    required this.accent,
    required this.bubbleStyle,
    required this.proposedBy,
    required this.state,
    required this.createdAtMs,
    this.decidedAtMs,
  });

  final String id;
  final String chatId;
  final String wallpaper;
  final String accent;
  final String bubbleStyle;
  final String proposedBy;
  final SgThemeProposalState state;
  final int createdAtMs;
  final int? decidedAtMs;

  bool get isPending => state == SgThemeProposalState.pending;
  bool get isAccepted => state == SgThemeProposalState.accepted;
  bool get proposedBySelf => proposedBy == 'self';

  factory SgThemeProposal.fromValues({
    required String id,
    required String chatId,
    required String wallpaper,
    required String accent,
    required String bubbleStyle,
    required String proposedBy,
    required String state,
    required int createdAtMs,
    int? decidedAtMs,
  }) => SgThemeProposal(
    id: id,
    chatId: chatId,
    wallpaper: wallpaper,
    accent: accent,
    bubbleStyle: bubbleStyle,
    proposedBy: proposedBy,
    state: _proposalState(state),
    createdAtMs: createdAtMs,
    decidedAtMs: decidedAtMs,
  );
}

/// Theme options offered by SCR-205. SG:EXP-11
const List<String> sgSharedThemeWallpapers = <String>[
  'none',
  'dawn',
  'garden',
  'night',
];
const List<String> sgSharedThemeAccents = <String>[
  'dawn',
  'teal',
  'rose',
  'ocean',
];
const List<String> sgSharedThemeBubbleStyles = <String>[
  'rounded',
  'compact',
  'wide',
];

/// Whether [text] contains Urdu script characters. SG:EXP-09
bool sgIsUrduScript(String text) => RegExp(r'[\u0600-\u06FF]').hasMatch(text);

/// Whether [text] should use Nastaliq for [style] at [fontSize]. Small text
/// falls back to Naskh for legibility. SG:EXP-09
bool sgUseNastaliqStyle(
  String text,
  SgNastaliqStyle style, {
  required double fontSize,
}) {
  if (style == SgNastaliqStyle.off) return false;
  if (fontSize < 15) return false;
  if (style == SgNastaliqStyle.everywhere) return true;
  return sgIsUrduScript(text);
}
