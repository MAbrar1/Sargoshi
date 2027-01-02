// @summary Chat wallpaper presets and per-chat appearance resolution for P07A-S05 (MSG-15, STE-14): static token-only presets, dim-on-dark, Urdu-legibility patterns and contact-over-chat override resolution.
// SG:MSG-15 — static wallpaper presets: soft gradient presets, Urdu-legibility patterns, dim-on-dark overlay and no animation for battery-friendly static mode.
// SG:STE-14 — Wallpaper and accent is per chat when set, otherwise the theme default applies.
import '../core/theme/generated/sargoshi_tokens.g.dart';
import 'sg_conversation_signals.dart';
import 'sg_database.dart';

/// Kinds of static wallpaper painting. All are static; Lite UI removes blur
/// effects, so the blurred presets are painted as soft layered gradients.
/// SG:MSG-15
enum SgWallpaperKind { none, gradientBlur, urduPattern, plainTint }

/// One static wallpaper preset. Colours come from the resolved theme tokens
/// and accent at paint time, never from hard-coded colours. SG:MSG-15
class SgWallpaperPreset {
  const SgWallpaperPreset({
    required this.id,
    required this.kind,
    required this.dimOnDark,
  });

  final String id;
  final SgWallpaperKind kind;

  /// Adds a dim overlay on dark themes so message text keeps contrast. SG:MSG-15
  final bool dimOnDark;
}

/// Theme default wallpaper id. SG:MSG-15
const String sgWallpaperDefaultId = 'default';

/// Static wallpaper presets. SG:MSG-15
const List<SgWallpaperPreset> sgWallpaperPresets = <SgWallpaperPreset>[
  SgWallpaperPreset(
    id: sgWallpaperDefaultId,
    kind: SgWallpaperKind.none,
    dimOnDark: false,
  ),
  SgWallpaperPreset(
    id: 'dusk_blur',
    kind: SgWallpaperKind.gradientBlur,
    dimOnDark: true,
  ),
  SgWallpaperPreset(
    id: 'harbor_blur',
    kind: SgWallpaperKind.gradientBlur,
    dimOnDark: true,
  ),
  SgWallpaperPreset(
    id: 'parchment_grain',
    kind: SgWallpaperKind.plainTint,
    dimOnDark: false,
  ),
  SgWallpaperPreset(
    id: 'sabz_motif',
    kind: SgWallpaperKind.urduPattern,
    dimOnDark: false,
  ),
  SgWallpaperPreset(
    id: 'amoled_dim',
    kind: SgWallpaperKind.plainTint,
    dimOnDark: true,
  ),
];

/// Looks up a wallpaper preset; unknown ids return the theme default. SG:MSG-15
SgWallpaperPreset sgWallpaperById(String? id) {
  if (id == null || id.isEmpty) return sgWallpaperPresets.first;
  for (final preset in sgWallpaperPresets) {
    if (preset.id == id) return preset;
  }
  return sgWallpaperPresets.first;
}

/// Per-chat appearance keys stored in setting_overrides. SG:MSG-15 STE-14
const String sgKeyWallpaperAccent = 'wallpaper_accent';
const String sgKeyWallpaperId = 'wallpaper_id';
const String sgKeyAccentId = 'accent_id';

/// Per-chat bubble style key set by the shared chat theme. SG:EXP-11
const String sgKeyBubbleStyle = 'bubble_style';
const String sgWallpaperPerChatValue = 'per_chat';

/// True for an accent id from accents.csv. SG:MSG-15
bool sgIsKnownAccent(String id) => SgTokens.accents.containsKey(id);

/// Effective appearance of one chat. Null values mean the theme default.
/// SG:MSG-15 STE-14
class SgChatAppearance {
  const SgChatAppearance({
    this.perChat = false,
    this.wallpaperId,
    this.accentId,
    this.bubbleStyleId,
  });

  final bool perChat;
  final String? wallpaperId;
  final String? accentId;

  /// Bubble style wire value from a shared chat theme. SG:EXP-11
  final String? bubbleStyleId;

  String get effectiveWallpaperId => perChat
      ? (wallpaperId ?? sgWallpaperDefaultId)
      : sgWallpaperDefaultId;

  String? get effectiveAccentId => perChat ? accentId : null;

  /// Effective bubble style; rounded when no shared theme is active.
  /// SG:EXP-11
  String get effectiveBubbleStyleId =>
      perChat ? (bubbleStyleId ?? 'rounded') : 'rounded';
}

/// Resolves the chat appearance: STE-14 must be Per chat, then the wallpaper
/// and accent values resolve contact over chat. SG:MSG-15 STE-14
Future<SgChatAppearance> sgResolveChatAppearance({
  required SgDatabase db,
  required String chatId,
}) async {
  final enabled = await sgResolveOverrideValue(
    db: db,
    key: sgKeyWallpaperAccent,
    chatId: chatId,
    contactUsername: chatId,
  );
  if (enabled != sgWallpaperPerChatValue) return const SgChatAppearance();
  final wallpaper = await sgResolveOverrideValue(
    db: db,
    key: sgKeyWallpaperId,
    chatId: chatId,
    contactUsername: chatId,
  );
  final accent = await sgResolveOverrideValue(
    db: db,
    key: sgKeyAccentId,
    chatId: chatId,
    contactUsername: chatId,
  );
  final bubble = await sgResolveOverrideValue(
    db: db,
    key: sgKeyBubbleStyle,
    chatId: chatId,
    contactUsername: chatId,
  );
  final knownWallpaper = sgWallpaperById(wallpaper).id;
  return SgChatAppearance(
    perChat: true,
    wallpaperId: wallpaper == null
        ? null
        : (knownWallpaper == sgWallpaperDefaultId ? null : knownWallpaper),
    accentId: accent != null && sgIsKnownAccent(accent) ? accent : null,
    bubbleStyleId: bubble == 'compact' || bubble == 'pill' ? bubble : null,
  );
}

/// Saves the chat appearance. Per chat off clears the keys so the theme
/// default applies. Unknown wallpaper or accent ids are ignored. SG:MSG-15 STE-14
Future<void> sgSaveChatAppearance({
  required SgDatabase db,
  required String chatId,
  required bool perChat,
  String? wallpaperId,
  String? accentId,
  String? bubbleStyleId,
}) async {
  if (!perChat) {
    for (final key in <String>[
      sgKeyWallpaperAccent,
      sgKeyWallpaperId,
      sgKeyAccentId,
      sgKeyBubbleStyle,
    ]) {
      await db.clearSettingOverride(
        scope: sgOverrideScopeChat,
        targetId: chatId,
        key: key,
      );
    }
    return;
  }
  await db.saveSettingOverride(
    scope: sgOverrideScopeChat,
    targetId: chatId,
    key: sgKeyWallpaperAccent,
    value: sgWallpaperPerChatValue,
  );
  final preset = sgWallpaperById(wallpaperId);
  if (preset.id == sgWallpaperDefaultId) {
    await db.clearSettingOverride(
      scope: sgOverrideScopeChat,
      targetId: chatId,
      key: sgKeyWallpaperId,
    );
  } else {
    await db.saveSettingOverride(
      scope: sgOverrideScopeChat,
      targetId: chatId,
      key: sgKeyWallpaperId,
      value: preset.id,
    );
  }
  if (accentId != null && sgIsKnownAccent(accentId)) {
    await db.saveSettingOverride(
      scope: sgOverrideScopeChat,
      targetId: chatId,
      key: sgKeyAccentId,
      value: accentId,
    );
  } else {
    await db.clearSettingOverride(
      scope: sgOverrideScopeChat,
      targetId: chatId,
      key: sgKeyAccentId,
    );
  }
  if (bubbleStyleId != null &&
      (bubbleStyleId == 'compact' || bubbleStyleId == 'pill')) {
    await db.saveSettingOverride(
      scope: sgOverrideScopeChat,
      targetId: chatId,
      key: sgKeyBubbleStyle,
      value: bubbleStyleId,
    );
  } else if (bubbleStyleId == 'rounded') {
    await db.clearSettingOverride(
      scope: sgOverrideScopeChat,
      targetId: chatId,
      key: sgKeyBubbleStyle,
    );
  }
}
