// @summary Models and pure helpers for P07B-S05: saved collections, repeating schedules, text sticker styles, custom reactions, Nastaliq style resolution, shared chat theme consent and the STE-19/20/21/39/40 settings metadata.
// SG:MSG-26 — named collections with colours, drag order, shared read-only links and offline export.
// SG:MSG-27 — repeating scheduled messages (daily, weekly, monthly) with end date, next three send times, skip-next and pause.
// SG:MSG-28 — 24 text sticker typographic styles including Nastaliq and Naskh, with saved favourites.
// SG:MSG-29 — custom reactions: any emoji or sticker token, favourites, animated previews and per-chat allowed sets.
// SG:EXP-09 — Nastaliq message style resolution (Off, Urdu only, Everywhere) with Naskh fallback below the small-size threshold.
// SG:EXP-11 — shared chat theme proposals (wallpaper, accent, bubble style) both people see and either can switch off.
// SG:STE-19 — Repeating scheduled messages setting metadata (scope C, default None).
// SG:STE-20 — Saved collections setting metadata (scope G, default None).
// SG:STE-21 — Custom reactions setting metadata (scope G, default Default set).
// SG:STE-39 — Nastaliq message style setting metadata (scope G, C, default Off).
// SG:STE-40 — Shared chat theme setting metadata (scope G, C, default Ask).
import 'sg_wallpapers.dart';

export 'sg_nastaliq.dart';

/// STE-19 per-chat setting: repeating scheduled messages. SG:STE-19
abstract final class SgRepeatingAccessSetting {
  static const String id = 'STE-19';
  static const String key = 'repeating_scheduled';
  static const String scope = 'chat';
  static const List<String> options = <String>['none', 'view_edit'];
  static const String defaultValue = 'none';
}

/// STE-20 global setting: saved collections. SG:STE-20
abstract final class SgCollectionsSetting {
  static const String id = 'STE-20';
  static const String key = 'saved_collections';
  static const String scope = 'global';
  static const List<String> options = <String>['none', 'create_edit'];
  static const String defaultValue = 'none';
}

/// STE-21 global setting: custom reactions. SG:STE-21
abstract final class SgCustomReactionsSetting {
  static const String id = 'STE-21';
  static const String key = 'custom_reactions';
  static const String scope = 'global';
  static const List<String> options = <String>['default_set', 'choose_favourites'];
  static const String defaultValue = 'default_set';
}

/// STE-40 global and per-chat setting: shared chat theme consent.
/// SG:EXP-11 SG:STE-40
abstract final class SgSharedThemeSetting {
  static const String id = 'STE-40';
  static const String key = 'shared_theme_mode';
  static const String scope = 'global_chat';
  static const List<String> options = <String>['ask', 'auto_contacts', 'off'];
  static const String defaultValue = 'ask';
}

/// Wire values of STE-40. SG:EXP-11
const String sgSharedThemeAsk = 'ask';
const String sgSharedThemeAutoContacts = 'auto_contacts';
const String sgSharedThemeOff = 'off';

/// Validates an STE-40 wire value; unknown values fall back to Ask. SG:EXP-11
String sgSharedThemeModeFromWire(String? value) {
  if (value == sgSharedThemeAutoContacts || value == sgSharedThemeOff) {
    return value!;
  }
  return sgSharedThemeAsk;
}

/// One text sticker typographic style. Colours and sizes come from theme
/// tokens at paint time; only the type attributes live here. SG:MSG-28
class SgTextStickerStyle {
  const SgTextStickerStyle({
    required this.id,
    required this.fontFamily,
    required this.weight,
    this.italic = false,
    this.uppercase = false,
    this.letterSpacing = 0,
    this.shadow = false,
  });

  final String id;
  final String fontFamily;
  final int weight;
  final bool italic;
  final bool uppercase;
  final double letterSpacing;
  final bool shadow;
}

const String _sgInter = 'Inter';
const String _sgSoft = 'PlusJakartaSans';
const String _sgNaskh = 'NotoNaskhArabic';
const String _sgNastaliq = 'NotoNastaliqUrdu';

/// The 24 text sticker styles, including Naskh and Nastaliq. SG:MSG-28
const List<SgTextStickerStyle> sgTextStickerStyles = <SgTextStickerStyle>[
  SgTextStickerStyle(id: 'classic', fontFamily: _sgInter, weight: 400),
  SgTextStickerStyle(id: 'bold', fontFamily: _sgInter, weight: 700),
  SgTextStickerStyle(id: 'black', fontFamily: _sgInter, weight: 900),
  SgTextStickerStyle(
    id: 'display',
    fontFamily: _sgSoft,
    weight: 800,
    letterSpacing: 0.5,
  ),
  SgTextStickerStyle(id: 'soft', fontFamily: _sgSoft, weight: 500),
  SgTextStickerStyle(id: 'softBold', fontFamily: _sgSoft, weight: 700),
  SgTextStickerStyle(
    id: 'wide',
    fontFamily: _sgInter,
    weight: 600,
    letterSpacing: 2,
  ),
  SgTextStickerStyle(
    id: 'spaced',
    fontFamily: _sgInter,
    weight: 500,
    letterSpacing: 4,
  ),
  SgTextStickerStyle(
    id: 'tight',
    fontFamily: _sgInter,
    weight: 700,
    letterSpacing: -0.8,
  ),
  SgTextStickerStyle(
    id: 'airy',
    fontFamily: _sgSoft,
    weight: 400,
    letterSpacing: 6,
  ),
  SgTextStickerStyle(
    id: 'upper',
    fontFamily: _sgInter,
    weight: 600,
    uppercase: true,
  ),
  SgTextStickerStyle(
    id: 'upperBold',
    fontFamily: _sgInter,
    weight: 800,
    uppercase: true,
    letterSpacing: 1.5,
  ),
  SgTextStickerStyle(
    id: 'badge',
    fontFamily: _sgSoft,
    weight: 800,
    uppercase: true,
    letterSpacing: 3,
  ),
  SgTextStickerStyle(
    id: 'italic',
    fontFamily: _sgInter,
    weight: 400,
    italic: true,
  ),
  SgTextStickerStyle(
    id: 'italicBold',
    fontFamily: _sgInter,
    weight: 700,
    italic: true,
  ),
  SgTextStickerStyle(
    id: 'impact',
    fontFamily: _sgSoft,
    weight: 900,
    italic: true,
    uppercase: true,
  ),
  SgTextStickerStyle(id: 'naskh', fontFamily: _sgNaskh, weight: 400),
  SgTextStickerStyle(id: 'naskhBold', fontFamily: _sgNaskh, weight: 700),
  SgTextStickerStyle(id: 'nastaliq', fontFamily: _sgNastaliq, weight: 400),
  SgTextStickerStyle(id: 'nastaliqBold', fontFamily: _sgNastaliq, weight: 700),
  SgTextStickerStyle(id: 'small', fontFamily: _sgInter, weight: 400),
  SgTextStickerStyle(id: 'smallBold', fontFamily: _sgInter, weight: 700),
  SgTextStickerStyle(
    id: 'shadow',
    fontFamily: _sgInter,
    weight: 800,
    shadow: true,
  ),
  SgTextStickerStyle(
    id: 'glow',
    fontFamily: _sgSoft,
    weight: 700,
    shadow: true,
    letterSpacing: 1,
  ),
];

/// Looks up a text sticker style; unknown ids fall back to the first style.
/// SG:MSG-28
SgTextStickerStyle sgTextStickerStyleById(String? id) {
  for (final style in sgTextStickerStyles) {
    if (style.id == id) return style;
  }
  return sgTextStickerStyles.first;
}

/// Maximum phrase length of a text sticker. SG:MSG-28
const int sgTextStickerMaxChars = 48;

/// Saved text sticker row. SG:MSG-28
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

/// Collection item kinds. SG:MSG-26
const String sgCollectionItemMessage = 'message';
const String sgCollectionItemSaved = 'saved';

/// Collection colour ids from the accent palette. SG:MSG-26
const List<String> sgCollectionColorIds = <String>[
  'slate',
  'rose',
  'amber',
  'emerald',
  'ocean',
  'violet',
];

/// Validates a collection colour id. SG:MSG-26
String sgCollectionColorOr(String? id) =>
    id != null && sgCollectionColorIds.contains(id) ? id : 'slate';

/// One saved collection with its ordered items. SG:MSG-26
class SgCollection {
  const SgCollection({
    required this.id,
    required this.name,
    required this.colorId,
    required this.sortOrder,
    required this.createdAtMs,
    required this.updatedAtMs,
    this.shareToken,
    this.sharedChatId,
    this.items = const <SgCollectionItem>[],
  });

  final String id;
  final String name;
  final String colorId;
  final int sortOrder;
  final int createdAtMs;
  final int updatedAtMs;
  final String? shareToken;
  final String? sharedChatId;
  final List<SgCollectionItem> items;

  int get itemCount => items.length;

  bool get isShared => shareToken != null && shareToken!.isNotEmpty;

  SgCollection copyWith({
    String? name,
    String? colorId,
    int? sortOrder,
    String? shareToken,
    String? sharedChatId,
    List<SgCollectionItem>? items,
  }) => SgCollection(
    id: id,
    name: name ?? this.name,
    colorId: colorId ?? this.colorId,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAtMs: createdAtMs,
    updatedAtMs: updatedAtMs,
    shareToken: shareToken ?? this.shareToken,
    sharedChatId: sharedChatId ?? this.sharedChatId,
    items: items ?? this.items,
  );
}

/// One item in a saved collection. [preview] is the display text from the
/// starred message or saved item. SG:MSG-26
class SgCollectionItem {
  const SgCollectionItem({
    required this.collectionId,
    required this.kind,
    required this.itemId,
    required this.sortOrder,
    required this.addedAtMs,
    this.preview = '',
  });

  final String collectionId;
  final String kind;
  final String itemId;
  final int sortOrder;
  final int addedAtMs;
  final String preview;
}

/// Export file format version for offline collection export. SG:MSG-26
const int sgCollectionExportVersion = 1;

/// Offline export payload for one collection. SG:MSG-26
Map<String, Object?> sgCollectionExportJson(SgCollection collection) =>
    <String, Object?>{
      'version': sgCollectionExportVersion,
      'id': collection.id,
      'name': collection.name,
      'color': collection.colorId,
      'exportedAtMs': DateTime.now().millisecondsSinceEpoch,
      'items': <Map<String, Object?>>[
        for (final item in collection.items)
          <String, Object?>{
            'kind': item.kind,
            'id': item.itemId,
            'preview': item.preview,
            'order': item.sortOrder,
          },
      ],
    };

/// Repeating schedule frequencies. SG:MSG-27
enum SgRepeatFrequency { daily, weekly, monthly }

/// Parses a stored frequency; unknown values fall back to daily. SG:MSG-27
SgRepeatFrequency sgRepeatFrequencyFromWire(String? value) => switch (value) {
  'weekly' => SgRepeatFrequency.weekly,
  'monthly' => SgRepeatFrequency.monthly,
  _ => SgRepeatFrequency.daily,
};

/// Wire value of a frequency. SG:MSG-27
String sgRepeatFrequencyToWire(SgRepeatFrequency frequency) =>
    switch (frequency) {
      SgRepeatFrequency.daily => 'daily',
      SgRepeatFrequency.weekly => 'weekly',
      SgRepeatFrequency.monthly => 'monthly',
    };

/// A repeating scheduled message. Times are stored as UTC milliseconds; the
/// schedule keeps the sender's UTC offset so wall-clock times stay stable
/// across daylight-saving changes. SG:MSG-27
class SgRepeatingSchedule {
  const SgRepeatingSchedule({
    required this.id,
    required this.chatId,
    required this.body,
    required this.frequency,
    required this.hour,
    required this.minute,
    required this.startAtMs,
    required this.nextAtMs,
    required this.tzOffsetMin,
    required this.paused,
    required this.createdAtMs,
    required this.updatedAtMs,
    this.weekday,
    this.dayOfMonth,
    this.endAtMs,
  });

  final String id;
  final String chatId;
  final String body;
  final SgRepeatFrequency frequency;
  final int hour;
  final int minute;
  final int? weekday;
  final int? dayOfMonth;
  final int startAtMs;
  final int nextAtMs;
  final int? endAtMs;
  final int tzOffsetMin;
  final bool paused;
  final int createdAtMs;
  final int updatedAtMs;

  bool get hasEnded => endAtMs != null && nextAtMs > endAtMs!;
}

DateTime _wallClock(int ms, int tzOffsetMin) => DateTime.fromMillisecondsSinceEpoch(
  ms + tzOffsetMin * 60000,
  isUtc: true,
);

int _fromWallClock(DateTime wall, int tzOffsetMin) =>
    wall.millisecondsSinceEpoch - tzOffsetMin * 60000;

/// Adds one frequency step in wall-clock time. Monthly keeps [dayOfMonth]
/// and clamps to the last day of shorter months. SG:MSG-27
int sgRepeatingStepMs({
  required int fromMs,
  required SgRepeatFrequency frequency,
  required int tzOffsetMin,
  int? dayOfMonth,
}) {
  final wall = _wallClock(fromMs, tzOffsetMin);
  switch (frequency) {
    case SgRepeatFrequency.daily:
      return _fromWallClock(wall.add(const Duration(days: 1)), tzOffsetMin);
    case SgRepeatFrequency.weekly:
      return _fromWallClock(wall.add(const Duration(days: 7)), tzOffsetMin);
    case SgRepeatFrequency.monthly:
      final targetDay = dayOfMonth ?? wall.day;
      final year = wall.year;
      final month = wall.month + 1;
      final firstOfNext = DateTime.utc(
        month > 12 ? year + 1 : year,
        month > 12 ? 1 : month,
      );
      final lastDay = DateTime.utc(
        firstOfNext.year,
        firstOfNext.month + 1,
        0,
      ).day;
      final day = targetDay > lastDay ? lastDay : targetDay;
      return _fromWallClock(
        DateTime.utc(
          firstOfNext.year,
          firstOfNext.month,
          day,
          wall.hour,
          wall.minute,
        ),
        tzOffsetMin,
      );
  }
}

/// First send time at or after [fromMs] matching the schedule's wall clock.
/// SG:MSG-27
int sgRepeatingFirstAt({
  required DateTime startLocal,
  required SgRepeatFrequency frequency,
  required int hour,
  required int minute,
  int? weekday,
  int? dayOfMonth,
}) {
  var candidate = DateTime(
    startLocal.year,
    startLocal.month,
    startLocal.day,
    hour,
    minute,
  );
  if (candidate.isBefore(startLocal)) {
    candidate = candidate.add(const Duration(days: 1));
  }
  switch (frequency) {
    case SgRepeatFrequency.daily:
      break;
    case SgRepeatFrequency.weekly:
      final target = weekday ?? startLocal.weekday;
      while (candidate.weekday != target) {
        candidate = candidate.add(const Duration(days: 1));
      }
    case SgRepeatFrequency.monthly:
      final targetDay = dayOfMonth ?? startLocal.day;
      var lastDay = DateTime(candidate.year, candidate.month + 1, 0).day;
      var day = targetDay > lastDay ? lastDay : targetDay;
      candidate = DateTime(candidate.year, candidate.month, day, hour, minute);
      if (candidate.isBefore(startLocal)) {
        final nextMonth = DateTime(candidate.year, candidate.month + 1);
        lastDay = DateTime(nextMonth.year, nextMonth.month + 1, 0).day;
        day = targetDay > lastDay ? lastDay : targetDay;
        candidate = DateTime(
          nextMonth.year,
          nextMonth.month,
          day,
          hour,
          minute,
        );
      }
  }
  return candidate.millisecondsSinceEpoch;
}

/// The next send times from [schedule.nextAtMs], at most [count]. Ended
/// schedules return an empty list. SG:MSG-27
List<int> sgRepeatingNextTimes(SgRepeatingSchedule schedule, {int count = 3}) {
  final times = <int>[];
  if (schedule.hasEnded) return times;
  var cursor = schedule.nextAtMs;
  while (times.length < count) {
    if (schedule.endAtMs != null && cursor > schedule.endAtMs!) break;
    times.add(cursor);
    cursor = sgRepeatingStepMs(
      fromMs: cursor,
      frequency: schedule.frequency,
      tzOffsetMin: schedule.tzOffsetMin,
      dayOfMonth: schedule.dayOfMonth,
    );
  }
  return times;
}

/// Moves a schedule to its next occurrence after [schedule.nextAtMs],
/// respecting the end date. Used by skip-next and after a send. SG:MSG-27
SgRepeatingSchedule sgRepeatingAdvance(
  SgRepeatingSchedule schedule, {
  required int nowMs,
  bool countSkipped = false,
}) {
  var next = sgRepeatingStepMs(
    fromMs: schedule.nextAtMs,
    frequency: schedule.frequency,
    tzOffsetMin: schedule.tzOffsetMin,
    dayOfMonth: schedule.dayOfMonth,
  );
  var guard = 0;
  while (next <= nowMs && guard < 500) {
    next = sgRepeatingStepMs(
      fromMs: next,
      frequency: schedule.frequency,
      tzOffsetMin: schedule.tzOffsetMin,
      dayOfMonth: schedule.dayOfMonth,
    );
    guard++;
  }
  return SgRepeatingSchedule(
    id: schedule.id,
    chatId: schedule.chatId,
    body: schedule.body,
    frequency: schedule.frequency,
    hour: schedule.hour,
    minute: schedule.minute,
    weekday: schedule.weekday,
    dayOfMonth: schedule.dayOfMonth,
    startAtMs: schedule.startAtMs,
    nextAtMs: next,
    endAtMs: schedule.endAtMs,
    tzOffsetMin: schedule.tzOffsetMin,
    paused: schedule.paused,
    createdAtMs: schedule.createdAtMs,
    updatedAtMs: countSkipped ? nowMs : schedule.updatedAtMs,
  );
}

/// Default reaction favourites. SG:MSG-29
const List<String> sgDefaultReactionFavourites = <String>[
  '❤️',
  '😂',
  '👍',
  '😮',
  '😢',
  '🙏',
];

/// Sticker reaction token prefix. A reaction like `sticker:<textStickerId>`
/// resolves to the saved text sticker. SG:MSG-29
const String sgStickerReactionPrefix = 'sticker:';

/// True when [reaction] is a text sticker reaction token. SG:MSG-29
bool sgIsStickerReaction(String reaction) =>
    reaction.startsWith(sgStickerReactionPrefix);

/// Builds a sticker reaction token for [stickerId]. SG:MSG-29
String sgStickerReactionToken(String stickerId) =>
    '$sgStickerReactionPrefix$stickerId';

/// Maximum length of one custom reaction token. SG:MSG-29
const int sgReactionMaxLength = 64;

/// Normalizes and validates a custom reaction. Returns null when empty, too
/// long or containing control characters. SKIN-tone aware. SG:MSG-29
String? sgNormalizeReaction(String? raw) {
  if (raw == null) return null;
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  if (trimmed.length > sgReactionMaxLength) return null;
  if (trimmed.codeUnits.any((unit) => unit < 0x20 && unit != 0x200D)) {
    return null;
  }
  return trimmed;
}

/// Banner/bar display text for a reaction; sticker tokens show a marker
/// replaced by the sticker phrase in the UI. SG:MSG-29
String sgReactionDisplayText(
  String reaction,
  Map<String, SgTextSticker> stickers,
) {
  if (!sgIsStickerReaction(reaction)) return reaction;
  final id = reaction.substring(sgStickerReactionPrefix.length);
  final sticker = stickers[id];
  if (sticker == null) return '🏷️';
  return sticker.phrase;
}

/// Chat bubble styles offered by the shared theme. SG:EXP-11
enum SgChatBubbleStyle { rounded, compact, pill }

/// Parses a bubble style; unknown values return rounded. SG:EXP-11
SgChatBubbleStyle sgBubbleStyleFromWire(String? value) => switch (value) {
  'compact' => SgChatBubbleStyle.compact,
  'pill' => SgChatBubbleStyle.pill,
  _ => SgChatBubbleStyle.rounded,
};

/// Wire value of a bubble style. SG:EXP-11
String sgBubbleStyleToWire(SgChatBubbleStyle style) => switch (style) {
  SgChatBubbleStyle.rounded => 'rounded',
  SgChatBubbleStyle.compact => 'compact',
  SgChatBubbleStyle.pill => 'pill',
};

/// Shared theme proposal states. SG:EXP-11
const String sgThemeProposalPending = 'pending';
const String sgThemeProposalAccepted = 'accepted';
const String sgThemeProposalDeclined = 'declined';
const String sgThemeProposalOff = 'off';

/// One shared chat theme proposal. SG:EXP-11
class SgSharedThemeProposal {
  const SgSharedThemeProposal({
    required this.id,
    required this.chatId,
    required this.wallpaperId,
    required this.accentId,
    required this.bubbleStyle,
    required this.proposedBy,
    required this.state,
    required this.createdAtMs,
    this.decidedAtMs,
  });

  final String id;
  final String chatId;
  final String wallpaperId;
  final String accentId;
  final String bubbleStyle;
  final String proposedBy;
  final String state;
  final int createdAtMs;
  final int? decidedAtMs;

  bool get isPending => state == sgThemeProposalPending;
  bool get isAccepted => state == sgThemeProposalAccepted;
  bool get fromSelf => proposedBy == 'self';

  SgChatBubbleStyle get parsedBubbleStyle =>
      sgBubbleStyleFromWire(bubbleStyle);
}

/// Validates a shared theme proposal against the known preset and accent
/// lists. Returns null when any value is unknown. SG:EXP-11
SgSharedThemeProposal? sgValidatedThemeProposal({
  required String id,
  required String chatId,
  required String? wallpaperId,
  required String? accentId,
  required String? bubbleStyle,
  required String proposedBy,
  required String state,
  required int createdAtMs,
  int? decidedAtMs,
}) {
  final wallpaper = sgWallpaperById(wallpaperId).id;
  final accent = accentId ?? '';
  if (!sgIsKnownAccent(accent)) return null;
  final styleWire = sgBubbleStyleToWire(sgBubbleStyleFromWire(bubbleStyle));
  return SgSharedThemeProposal(
    id: id,
    chatId: chatId,
    wallpaperId: wallpaper,
    accentId: accent,
    bubbleStyle: styleWire,
    proposedBy: proposedBy,
    state: state,
    createdAtMs: createdAtMs,
    decidedAtMs: decidedAtMs,
  );
}
