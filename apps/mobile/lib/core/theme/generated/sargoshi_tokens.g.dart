// @summary Generated Sargoshi design tokens from docs/blueprint/design-tokens.json; do not edit by hand.
// GENERATED CODE - DO NOT MODIFY BY HAND.
// Source: docs/blueprint/design-tokens.json (version '6.0').
// Regenerate with: node tools/gen-tokens.mjs
// SG:ENG-03
import 'dart:ui';

class SgThemeTokens {
  const SgThemeTokens({
    required this.id,
    required this.name,
    required this.scheme,
    required this.bg,
    required this.s1,
    required this.s2,
    required this.s3,
    required this.line,
    required this.outline,
    required this.text,
    required this.text2,
    required this.bubbleIn,
    required this.onBubbleIn,
    required this.scrim,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.vault,
    required this.vaultInk,
    required this.onVault,
  });

  final String id;
  final String name;
  final String scheme;
  final Color bg;
  final Color s1;
  final Color s2;
  final Color s3;
  final Color line;
  final Color outline;
  final Color text;
  final Color text2;
  final Color bubbleIn;
  final Color onBubbleIn;
  final Color scrim;
  final Color success;
  final Color warning;
  final Color danger;
  final Color info;
  final Color vault;
  final Color vaultInk;
  final Color onVault;
}

class SgAccentTokens {
  const SgAccentTokens({required this.id, required this.name, required this.fill, required this.byTheme});
  final String id;
  final String name;
  final Color fill;
  final Map<String, Color> byTheme;
}

class SgBrandTokens {
  const SgBrandTokens({required this.ember, required this.rose, required this.orchid, required this.dawnGradient, required this.vaultGradient});
  final Color ember;
  final Color rose;
  final Color orchid;
  final List<Color> dawnGradient;
  final List<Color> vaultGradient;
}

class SgTypeTokens {
  const SgTypeTokens({required this.fontFamily, required this.fontWeight, required this.fontSize, required this.lineHeight});
  final String fontFamily;
  final int fontWeight;
  final double fontSize;
  final double lineHeight;
}

class SgMotionTokens {
  const SgMotionTokens({required this.micro, required this.standard, required this.screen, required this.emphasis, required this.springStiffness, required this.springDamping, required this.reduceGuidance});
  final Duration micro;
  final Duration standard;
  final Duration screen;
  final Duration emphasis;
  final double springStiffness;
  final double springDamping;
  final String reduceGuidance;
}

class SgTargetTokens {
  const SgTargetTokens({required this.min, required this.comfortable});
  final double min;
  final double comfortable;
}

class SgFontScaleTokens {
  const SgFontScaleTokens({required this.min, required this.max});
  final double min;
  final double max;
}

class SgComponentTokens {
  const SgComponentTokens({
    required this.avatarSizes,
    required this.avatarPaddingFactor,
    required this.avatarFontFactor,
    required this.badgeHeight,
    required this.badgeDot,
    required this.listTileOneLine,
    required this.listTileTwoLine,
    required this.listTileThreeLine,
    required this.listTileLeading,
    required this.cardAlertEdge,
    required this.ruleBadgeIcon,
    required this.reactionVisual,
    required this.reactionDoubleTapMs,
    required this.bubblePaddingX,
    required this.bubblePaddingY,
    required this.bubbleMaxWidth,
    required this.bubbleOutgoingFraction,
    required this.bubbleWhisperFraction,
    required this.bubbleWhisperOpacity,
    required this.bubbleIcon,
    required this.composerContextBar,
    required this.composerSendVisual,
    required this.composerQuickActionHeight,
    required this.topBarHeight,
    required this.topBarLargeHeight,
    required this.topBarCollapseRange,
    required this.bottomNavHeight,
    required this.navIndicatorWidth,
    required this.navIndicatorHeight,
    required this.navRailWidth,
    required this.navRailExpandedWidth,
    required this.textFieldSearchHeight,
    required this.controlBorderWidth,
    required this.controlStrongBorderWidth,
    required this.controlSelectedBorderWidth,
    required this.focusRingWidth,
    required this.toggleWidth,
    required this.toggleHeight,
    required this.toggleThumb,
    required this.togglePadding,
    required this.sliderTrackHeight,
    required this.sliderThumb,
    required this.sliderOverlay,
    required this.checkboxSize,
    required this.checkStroke,
    required this.buttonLoadingSize,
    required this.loadingStroke,
    required this.fabShadowBlur,
    required this.fabShadowOffsetY,
    required this.chipHeight,
    required this.chipIcon,
    required this.segmentHeight,
    required this.sheetHandleWidth,
    required this.sheetHandleHeight,
    required this.sheetMaxHeightFraction,
    required this.dialogMaxWidth,
    required this.snackbarDurationMs,
    required this.alertCardCompactHeight,
    required this.alertCardTallHeight,
    required this.alertIcon,
    required this.pinKey,
    required this.pinGap,
    required this.statRingSmall,
    required this.statRingLarge,
    required this.statRingStrokeMin,
    required this.statRingStrokeMax,
    required this.progressThin,
    required this.progressThick,
    required this.progressRingSize,
    required this.skeletonListRowHeight,
    required this.skeletonCardHeight,
    required this.skeletonLineHeight,
    required this.skeletonLineShortWidth,
    required this.skeletonCircle,
    required this.skeletonDelayMs,
    required this.emptyIconMin,
    required this.emptyIconMax,
    required this.emptyIconDefault,
    required this.errorCardMaxWidth,
  });

  final List<double> avatarSizes;
  final double avatarPaddingFactor;
  final double avatarFontFactor;
  final double badgeHeight;
  final double badgeDot;
  final double listTileOneLine;
  final double listTileTwoLine;
  final double listTileThreeLine;
  final double listTileLeading;
  final double cardAlertEdge;
  final double ruleBadgeIcon;
  final double reactionVisual;
  final double reactionDoubleTapMs;
  final double bubblePaddingX;
  final double bubblePaddingY;
  final double bubbleMaxWidth;
  final double bubbleOutgoingFraction;
  final double bubbleWhisperFraction;
  final double bubbleWhisperOpacity;
  final double bubbleIcon;
  final double composerContextBar;
  final double composerSendVisual;
  final double composerQuickActionHeight;
  final double topBarHeight;
  final double topBarLargeHeight;
  final double topBarCollapseRange;
  final double bottomNavHeight;
  final double navIndicatorWidth;
  final double navIndicatorHeight;
  final double navRailWidth;
  final double navRailExpandedWidth;
  final double textFieldSearchHeight;
  final double controlBorderWidth;
  final double controlStrongBorderWidth;
  final double controlSelectedBorderWidth;
  final double focusRingWidth;
  final double toggleWidth;
  final double toggleHeight;
  final double toggleThumb;
  final double togglePadding;
  final double sliderTrackHeight;
  final double sliderThumb;
  final double sliderOverlay;
  final double checkboxSize;
  final double checkStroke;
  final double buttonLoadingSize;
  final double loadingStroke;
  final double fabShadowBlur;
  final double fabShadowOffsetY;
  final double chipHeight;
  final double chipIcon;
  final double segmentHeight;
  final double sheetHandleWidth;
  final double sheetHandleHeight;
  final double sheetMaxHeightFraction;
  final double dialogMaxWidth;
  final double snackbarDurationMs;
  final double alertCardCompactHeight;
  final double alertCardTallHeight;
  final double alertIcon;
  final double pinKey;
  final double pinGap;
  final double statRingSmall;
  final double statRingLarge;
  final double statRingStrokeMin;
  final double statRingStrokeMax;
  final double progressThin;
  final double progressThick;
  final double progressRingSize;
  final double skeletonListRowHeight;
  final double skeletonCardHeight;
  final double skeletonLineHeight;
  final double skeletonLineShortWidth;
  final double skeletonCircle;
  final double skeletonDelayMs;
  final double emptyIconMin;
  final double emptyIconMax;
  final double emptyIconDefault;
  final double errorCardMaxWidth;
}

class SgOpacityTokens {
  const SgOpacityTokens({
    required this.pressed,
    required this.sliderOverlay,
    required this.tint,
    required this.softTint,
    required this.selectedTint,
    required this.edgeStroke,
    required this.disabled,
    required this.duotone,
    required this.shadow,
    required this.metaOnFill,
  });

  final double pressed;
  final double sliderOverlay;
  final double tint;
  final double softTint;
  final double selectedTint;
  final double edgeStroke;
  final double disabled;
  final double duotone;
  final double shadow;
  final double metaOnFill;
}

abstract final class SgTokens {
  static const String version = '6.0';
  static const SgBrandTokens brand = SgBrandTokens(
    ember: Color(0xFFC2410C),
    rose: Color(0xFFBE185D),
    orchid: Color(0xFF6D28D9),
    dawnGradient: <Color>[Color(0xFFC2410C), Color(0xFFBE185D), Color(0xFF6D28D9)],
    vaultGradient: <Color>[Color(0xFF4A3FD6), Color(0xFF2B2397)],
  );

  static const Map<String, SgThemeTokens> themes = <String, SgThemeTokens>{
    'dusk': SgThemeTokens(
      id: 'dusk',
      name: 'Dusk',
      scheme: 'dark',
      bg: Color(0xFF0B0D1A),
      s1: Color(0xFF161A33),
      s2: Color(0xFF20254A),
      s3: Color(0xFF2A3060),
      line: Color(0xFF2E3463),
      outline: Color(0xFF5D63A7),
      text: Color(0xFFEDEBFF),
      text2: Color(0xFFA7A9C7),
      bubbleIn: Color(0xFF20254A),
      onBubbleIn: Color(0xFFEDEBFF),
      scrim: Color(0xFF000000),
      success: Color(0xFF4ADE9C),
      warning: Color(0xFFFFC857),
      danger: Color(0xFFFF7070),
      info: Color(0xFF6EA8FF),
      vault: Color(0xFF4A3FD6),
      vaultInk: Color(0xFFB9B1FF),
      onVault: Color(0xFFFFFFFF),
    ),
    'amoled': SgThemeTokens(
      id: 'amoled',
      name: 'AMOLED',
      scheme: 'dark',
      bg: Color(0xFF000000),
      s1: Color(0xFF0E0F18),
      s2: Color(0xFF181A28),
      s3: Color(0xFF232638),
      line: Color(0xFF2A2E48),
      outline: Color(0xFF585C8D),
      text: Color(0xFFF3F2FF),
      text2: Color(0xFFA9ABC4),
      bubbleIn: Color(0xFF181A28),
      onBubbleIn: Color(0xFFF3F2FF),
      scrim: Color(0xFF000000),
      success: Color(0xFF4ADE9C),
      warning: Color(0xFFFFC857),
      danger: Color(0xFFFF6B6B),
      info: Color(0xFF6EA8FF),
      vault: Color(0xFF4A3FD6),
      vaultInk: Color(0xFFB9B1FF),
      onVault: Color(0xFFFFFFFF),
    ),
    'midnight': SgThemeTokens(
      id: 'midnight',
      name: 'Midnight Sky',
      scheme: 'dark',
      bg: Color(0xFF050A1C),
      s1: Color(0xFF0C1530),
      s2: Color(0xFF132046),
      s3: Color(0xFF1B2C5C),
      line: Color(0xFF26397A),
      outline: Color(0xFF385DC2),
      text: Color(0xFFE8F0FF),
      text2: Color(0xFF9FB1D8),
      bubbleIn: Color(0xFF132046),
      onBubbleIn: Color(0xFFE8F0FF),
      scrim: Color(0xFF000000),
      success: Color(0xFF4ADE9C),
      warning: Color(0xFFFFC857),
      danger: Color(0xFFFF6B6B),
      info: Color(0xFF6EA8FF),
      vault: Color(0xFF4A3FD6),
      vaultInk: Color(0xFFB9B1FF),
      onVault: Color(0xFFFFFFFF),
    ),
    'sabz': SgThemeTokens(
      id: 'sabz',
      name: 'Deep Sabz',
      scheme: 'dark',
      bg: Color(0xFF06110D),
      s1: Color(0xFF0E1D17),
      s2: Color(0xFF16291F),
      s3: Color(0xFF1F382B),
      line: Color(0xFF2A4A39),
      outline: Color(0xFF447160),
      text: Color(0xFFE6F5EC),
      text2: Color(0xFF9BB9A8),
      bubbleIn: Color(0xFF16291F),
      onBubbleIn: Color(0xFFE6F5EC),
      scrim: Color(0xFF000000),
      success: Color(0xFF4ADE9C),
      warning: Color(0xFFFFC857),
      danger: Color(0xFFFF6B6B),
      info: Color(0xFF6EA8FF),
      vault: Color(0xFF4A3FD6),
      vaultInk: Color(0xFFB9B1FF),
      onVault: Color(0xFFFFFFFF),
    ),
    'jamni': SgThemeTokens(
      id: 'jamni',
      name: 'Jamni Night',
      scheme: 'dark',
      bg: Color(0xFF12081A),
      s1: Color(0xFF1E1029),
      s2: Color(0xFF2B1A3A),
      s3: Color(0xFF3A2650),
      line: Color(0xFF4B3369),
      outline: Color(0xFF6F579F),
      text: Color(0xFFF6EBFF),
      text2: Color(0xFFBBA4CF),
      bubbleIn: Color(0xFF2B1A3A),
      onBubbleIn: Color(0xFFF6EBFF),
      scrim: Color(0xFF000000),
      success: Color(0xFF4ADE9C),
      warning: Color(0xFFFFC857),
      danger: Color(0xFFFF6B6B),
      info: Color(0xFF6EA8FF),
      vault: Color(0xFF4A3FD6),
      vaultInk: Color(0xFFB9B1FF),
      onVault: Color(0xFFFFFFFF),
    ),
    'parchment': SgThemeTokens(
      id: 'parchment',
      name: 'Parchment',
      scheme: 'light',
      bg: Color(0xFFFAF7F2),
      s1: Color(0xFFFFFFFF),
      s2: Color(0xFFF1ECE3),
      s3: Color(0xFFE8E1D5),
      line: Color(0xFFDCD3C3),
      outline: Color(0xFF999061),
      text: Color(0xFF1B1D2E),
      text2: Color(0xFF5B5F7E),
      bubbleIn: Color(0xFFF1ECE3),
      onBubbleIn: Color(0xFF1B1D2E),
      scrim: Color(0xFF14182E),
      success: Color(0xFF047353),
      warning: Color(0xFFA04B09),
      danger: Color(0xFFBE2626),
      info: Color(0xFF1D4ED8),
      vault: Color(0xFF4A3FD6),
      vaultInk: Color(0xFF4338CA),
      onVault: Color(0xFFFFFFFF),
    ),
    'chandni': SgThemeTokens(
      id: 'chandni',
      name: 'Chandni',
      scheme: 'light',
      bg: Color(0xFFF4F6FF),
      s1: Color(0xFFFFFFFF),
      s2: Color(0xFFE9EDFB),
      s3: Color(0xFFDDE3F7),
      line: Color(0xFFCBD3EE),
      outline: Color(0xFF6B8BD6),
      text: Color(0xFF14182E),
      text2: Color(0xFF545A7C),
      bubbleIn: Color(0xFFE9EDFB),
      onBubbleIn: Color(0xFF14182E),
      scrim: Color(0xFF14182E),
      success: Color(0xFF047353),
      warning: Color(0xFFA04B09),
      danger: Color(0xFFC22727),
      info: Color(0xFF1D4ED8),
      vault: Color(0xFF4A3FD6),
      vaultInk: Color(0xFF4338CA),
      onVault: Color(0xFFFFFFFF),
    ),
    'sabzazar': SgThemeTokens(
      id: 'sabzazar',
      name: 'Sabzazar',
      scheme: 'light',
      bg: Color(0xFFF2F8F4),
      s1: Color(0xFFFFFFFF),
      s2: Color(0xFFE4F0E8),
      s3: Color(0xFFD6E7DC),
      line: Color(0xFFC2D9C9),
      outline: Color(0xFF659B6C),
      text: Color(0xFF10201A),
      text2: Color(0xFF4A6558),
      bubbleIn: Color(0xFFE4F0E8),
      onBubbleIn: Color(0xFF10201A),
      scrim: Color(0xFF14182E),
      success: Color(0xFF047353),
      warning: Color(0xFFA04B09),
      danger: Color(0xFFC22727),
      info: Color(0xFF1D4ED8),
      vault: Color(0xFF4A3FD6),
      vaultInk: Color(0xFF4338CA),
      onVault: Color(0xFFFFFFFF),
    ),
    'gulab': SgThemeTokens(
      id: 'gulab',
      name: 'Gulab',
      scheme: 'light',
      bg: Color(0xFFFFF5F7),
      s1: Color(0xFFFFFFFF),
      s2: Color(0xFFFCE7EC),
      s3: Color(0xFFF8D7DF),
      line: Color(0xFFEBC4CE),
      outline: Color(0xFFD56C8C),
      text: Color(0xFF2A1219),
      text2: Color(0xFF77505B),
      bubbleIn: Color(0xFFFCE7EC),
      onBubbleIn: Color(0xFF2A1219),
      scrim: Color(0xFF14182E),
      success: Color(0xFF046E4F),
      warning: Color(0xFFA04B09),
      danger: Color(0xFFBE2626),
      info: Color(0xFF1D4ED8),
      vault: Color(0xFF4A3FD6),
      vaultInk: Color(0xFF4338CA),
      onVault: Color(0xFFFFFFFF),
    ),
    'hc-dark': SgThemeTokens(
      id: 'hc-dark',
      name: 'High contrast dark',
      scheme: 'dark',
      bg: Color(0xFF000000),
      s1: Color(0xFF0A0A0A),
      s2: Color(0xFF141414),
      s3: Color(0xFF1E1E1E),
      line: Color(0xFFFFFFFF),
      outline: Color(0xFFFFFFFF),
      text: Color(0xFFFFFFFF),
      text2: Color(0xFFE6E6E6),
      bubbleIn: Color(0xFF141414),
      onBubbleIn: Color(0xFFFFFFFF),
      scrim: Color(0xFF000000),
      success: Color(0xFF4ADE9C),
      warning: Color(0xFFFFC857),
      danger: Color(0xFFFF6B6B),
      info: Color(0xFF6EA8FF),
      vault: Color(0xFF4A3FD6),
      vaultInk: Color(0xFFB9B1FF),
      onVault: Color(0xFFFFFFFF),
    ),
    'hc-light': SgThemeTokens(
      id: 'hc-light',
      name: 'High contrast light',
      scheme: 'light',
      bg: Color(0xFFFFFFFF),
      s1: Color(0xFFFFFFFF),
      s2: Color(0xFFF2F2F2),
      s3: Color(0xFFE6E6E6),
      line: Color(0xFF000000),
      outline: Color(0xFF000000),
      text: Color(0xFF000000),
      text2: Color(0xFF1F1F1F),
      bubbleIn: Color(0xFFF2F2F2),
      onBubbleIn: Color(0xFF000000),
      scrim: Color(0xFF14182E),
      success: Color(0xFF047353),
      warning: Color(0xFFA54D09),
      danger: Color(0xFFC62828),
      info: Color(0xFF1D4ED8),
      vault: Color(0xFF4A3FD6),
      vaultInk: Color(0xFF4338CA),
      onVault: Color(0xFFFFFFFF),
    ),
  };

  static const Map<String, SgAccentTokens> accents = <String, SgAccentTokens>{
    'dawn': SgAccentTokens(
      id: 'dawn',
      name: 'Dawn (brand)',
      fill: Color(0xFFBE185D),
      byTheme: <String, Color>{
        'dusk': Color(0xFFF073A1),
        'amoled': Color(0xFFEC5A92),
        'midnight': Color(0xFFEF699B),
        'sabz': Color(0xFFF073A1),
        'jamni': Color(0xFFEF699B),
        'parchment': Color(0xFFBE185D),
        'chandni': Color(0xFFBE185D),
        'sabzazar': Color(0xFFBE185D),
        'gulab': Color(0xFFBE185D),
        'hc-dark': Color(0xFFE94B89),
        'hc-light': Color(0xFFBE185D),
      },
    ),
    'ember': SgAccentTokens(
      id: 'ember',
      name: 'Ember',
      fill: Color(0xFFC2410C),
      byTheme: <String, Color>{
        'dusk': Color(0xFFF37A49),
        'amoled': Color(0xFFF35E1C),
        'midnight': Color(0xFFF36D35),
        'sabz': Color(0xFFF37644),
        'jamni': Color(0xFFF3703A),
        'parchment': Color(0xFFB33B0C),
        'chandni': Color(0xFFB33B0C),
        'sabzazar': Color(0xFFB33B0C),
        'gulab': Color(0xFFAE390C),
        'hc-dark': Color(0xFFEA510C),
        'hc-light': Color(0xFFB83D0C),
      },
    ),
    'saffron': SgAccentTokens(
      id: 'saffron',
      name: 'Saffron',
      fill: Color(0xFFB45309),
      byTheme: <String, Color>{
        'dusk': Color(0xFFF6791C),
        'amoled': Color(0xFFEB6909),
        'midnight': Color(0xFFF56D09),
        'sabz': Color(0xFFF67617),
        'jamni': Color(0xFFF6700D),
        'parchment': Color(0xFFA04B09),
        'chandni': Color(0xFFA04B09),
        'sabzazar': Color(0xFFA04B09),
        'gulab': Color(0xFFA04B09),
        'hc-dark': Color(0xFFDC6309),
        'hc-light': Color(0xFFA54D09),
      },
    ),
    'rose': SgAccentTokens(
      id: 'rose',
      name: 'Rose',
      fill: Color(0xFFBE185D),
      byTheme: <String, Color>{
        'dusk': Color(0xFFF073A1),
        'amoled': Color(0xFFEC5A92),
        'midnight': Color(0xFFEF699B),
        'sabz': Color(0xFFF073A1),
        'jamni': Color(0xFFEF699B),
        'parchment': Color(0xFFBE185D),
        'chandni': Color(0xFFBE185D),
        'sabzazar': Color(0xFFBE185D),
        'gulab': Color(0xFFBE185D),
        'hc-dark': Color(0xFFE94B89),
        'hc-light': Color(0xFFBE185D),
      },
    ),
    'orchid': SgAccentTokens(
      id: 'orchid',
      name: 'Orchid',
      fill: Color(0xFF7E22CE),
      byTheme: <String, Color>{
        'dusk': Color(0xFFBD87F1),
        'amoled': Color(0xFFB173ED),
        'midnight': Color(0xFFB77DEF),
        'sabz': Color(0xFFBA82F0),
        'jamni': Color(0xFFB77DEF),
        'parchment': Color(0xFF7E22CE),
        'chandni': Color(0xFF7E22CE),
        'sabzazar': Color(0xFF7E22CE),
        'gulab': Color(0xFF7E22CE),
        'hc-dark': Color(0xFFA965EA),
        'hc-light': Color(0xFF7E22CE),
      },
    ),
    'indigo': SgAccentTokens(
      id: 'indigo',
      name: 'Indigo',
      fill: Color(0xFF4F46E5),
      byTheme: <String, Color>{
        'dusk': Color(0xFF9593F3),
        'amoled': Color(0xFF8684F2),
        'midnight': Color(0xFF908EF3),
        'sabz': Color(0xFF9593F3),
        'jamni': Color(0xFF908EF3),
        'parchment': Color(0xFF4F46E5),
        'chandni': Color(0xFF4F46E5),
        'sabzazar': Color(0xFF4F46E5),
        'gulab': Color(0xFF4F46E5),
        'hc-dark': Color(0xFF7C7AF0),
        'hc-light': Color(0xFF4F46E5),
      },
    ),
    'ocean': SgAccentTokens(
      id: 'ocean',
      name: 'Ocean',
      fill: Color(0xFF0369A1),
      byTheme: <String, Color>{
        'dusk': Color(0xFF0CA3FC),
        'amoled': Color(0xFF0393E7),
        'midnight': Color(0xFF039CF6),
        'sabz': Color(0xFF07A1FC),
        'jamni': Color(0xFF039CF6),
        'parchment': Color(0xFF0369A1),
        'chandni': Color(0xFF0369A1),
        'sabzazar': Color(0xFF0369A1),
        'gulab': Color(0xFF03669C),
        'hc-dark': Color(0xFF038DDD),
        'hc-light': Color(0xFF0369A1),
      },
    ),
    'teal': SgAccentTokens(
      id: 'teal',
      name: 'Teal',
      fill: Color(0xFF0F766E),
      byTheme: <String, Color>{
        'dusk': Color(0xFF1DB1A6),
        'amoled': Color(0xFF19A196),
        'midnight': Color(0xFF1BA99E),
        'sabz': Color(0xFF1CADA2),
        'jamni': Color(0xFF1BA99E),
        'parchment': Color(0xFF0E716A),
        'chandni': Color(0xFF0E716A),
        'sabzazar': Color(0xFF0E716A),
        'gulab': Color(0xFF0D6C66),
        'hc-dark': Color(0xFF16958A),
        'hc-light': Color(0xFF0E716A),
      },
    ),
    'emerald': SgAccentTokens(
      id: 'emerald',
      name: 'Emerald',
      fill: Color(0xFF047857),
      byTheme: <String, Color>{
        'dusk': Color(0xFF04B487),
        'amoled': Color(0xFF04A57B),
        'midnight': Color(0xFF04AA7F),
        'sabz': Color(0xFF04AF83),
        'jamni': Color(0xFF04AF83),
        'parchment': Color(0xFF047353),
        'chandni': Color(0xFF047353),
        'sabzazar': Color(0xFF047353),
        'gulab': Color(0xFF046E4F),
        'hc-dark': Color(0xFF049B73),
        'hc-light': Color(0xFF047353),
      },
    ),
    'forest': SgAccentTokens(
      id: 'forest',
      name: 'Forest',
      fill: Color(0xFF15803D),
      byTheme: <String, Color>{
        'dusk': Color(0xFF22B457),
        'amoled': Color(0xFF1EA44F),
        'midnight': Color(0xFF20AC53),
        'sabz': Color(0xFF22B457),
        'jamni': Color(0xFF20AC53),
        'parchment': Color(0xFF127437),
        'chandni': Color(0xFF127437),
        'sabzazar': Color(0xFF127437),
        'gulab': Color(0xFF117035),
        'hc-dark': Color(0xFF1C9C4B),
        'hc-light': Color(0xFF127437),
      },
    ),
    'slate': SgAccentTokens(
      id: 'slate',
      name: 'Slate',
      fill: Color(0xFF475569),
      byTheme: <String, Color>{
        'dusk': Color(0xFF919FB5),
        'amoled': Color(0xFF8290AB),
        'midnight': Color(0xFF8896AF),
        'sabz': Color(0xFF8E9CB3),
        'jamni': Color(0xFF8B99B1),
        'parchment': Color(0xFF475569),
        'chandni': Color(0xFF475569),
        'sabzazar': Color(0xFF475569),
        'gulab': Color(0xFF475569),
        'hc-dark': Color(0xFF7987A5),
        'hc-light': Color(0xFF475569),
      },
    ),
    'mono': SgAccentTokens(
      id: 'mono',
      name: 'Mono',
      fill: Color(0xFF3F3F46),
      byTheme: <String, Color>{
        'dusk': Color(0xFF9C9CAC),
        'amoled': Color(0xFF8D8DA2),
        'midnight': Color(0xFF9696A8),
        'sabz': Color(0xFF9999AA),
        'jamni': Color(0xFF9696A8),
        'parchment': Color(0xFF3F3F46),
        'chandni': Color(0xFF3F3F46),
        'sabzazar': Color(0xFF3F3F46),
        'gulab': Color(0xFF3F3F46),
        'hc-dark': Color(0xFF84849C),
        'hc-light': Color(0xFF3F3F46),
      },
    ),
  };

  static const List<double> space = <double>[4.0, 8.0, 12.0, 16.0, 20.0, 24.0, 32.0, 40.0, 48.0, 64.0, 80.0];

  static const Map<String, double> radius = <String, double>{
    'button': 14.0,
    'card': 16.0,
    'bubble': 18.0,
    'sheet': 28.0,
    'chip': 999.0,
    'fab': 18.0,
    'field': 12.0,
    'avatar': 999.0,
  };

  static const Map<String, String> elevation = <String, String>{
    's0': 'bg',
    's1': 's1',
    's2': 's2',
    's3': 's3',
  };

  static const SgMotionTokens motion = SgMotionTokens(
    micro: Duration(milliseconds: 120),
    standard: Duration(milliseconds: 200),
    screen: Duration(milliseconds: 320),
    emphasis: Duration(milliseconds: 480),
    springStiffness: 400.0,
    springDamping: 0.8,
    reduceGuidance: 'durations 0, no parallax, no bounce',
  );

  static const Map<String, SgTypeTokens> type = <String, SgTypeTokens>{
    'displayL': SgTypeTokens(
      fontFamily: 'PlusJakartaSans',
      fontWeight: 800,
      fontSize: 36.0,
      lineHeight: 44.0,
    ),
    'display': SgTypeTokens(
      fontFamily: 'PlusJakartaSans',
      fontWeight: 700,
      fontSize: 30.0,
      lineHeight: 38.0,
    ),
    'headline': SgTypeTokens(
      fontFamily: 'PlusJakartaSans',
      fontWeight: 700,
      fontSize: 24.0,
      lineHeight: 32.0,
    ),
    'title': SgTypeTokens(
      fontFamily: 'PlusJakartaSans',
      fontWeight: 600,
      fontSize: 20.0,
      lineHeight: 28.0,
    ),
    'titleS': SgTypeTokens(
      fontFamily: 'Inter',
      fontWeight: 600,
      fontSize: 17.0,
      lineHeight: 24.0,
    ),
    'bodyL': SgTypeTokens(
      fontFamily: 'Inter',
      fontWeight: 400,
      fontSize: 16.0,
      lineHeight: 24.0,
    ),
    'message': SgTypeTokens(
      fontFamily: 'Inter',
      fontWeight: 400,
      fontSize: 16.0,
      lineHeight: 22.0,
    ),
    'body': SgTypeTokens(
      fontFamily: 'Inter',
      fontWeight: 400,
      fontSize: 15.0,
      lineHeight: 22.0,
    ),
    'label': SgTypeTokens(
      fontFamily: 'Inter',
      fontWeight: 600,
      fontSize: 13.0,
      lineHeight: 18.0,
    ),
    'caption': SgTypeTokens(
      fontFamily: 'Inter',
      fontWeight: 400,
      fontSize: 12.0,
      lineHeight: 16.0,
    ),
    'mono': SgTypeTokens(
      fontFamily: 'JetBrainsMono',
      fontWeight: 600,
      fontSize: 15.0,
      lineHeight: 22.0,
    ),
    'urduBody': SgTypeTokens(
      fontFamily: 'NotoNaskhArabic',
      fontWeight: 400,
      fontSize: 17.0,
      lineHeight: 30.0,
    ),
    'urduMessage': SgTypeTokens(
      fontFamily: 'NotoNastaliqUrdu',
      fontWeight: 400,
      fontSize: 17.0,
      lineHeight: 34.0,
    ),
    'urduDisplay': SgTypeTokens(
      fontFamily: 'NotoNastaliqUrdu',
      fontWeight: 700,
      fontSize: 26.0,
      lineHeight: 48.0,
    ),
  };

  static const Map<String, double> windowClasses = <String, double>{
    'compact': 0.0,
    'medium': 600.0,
    'expanded': 840.0,
    'large': 1200.0,
    'extraLarge': 1600.0,
  };

  static const SgTargetTokens target = SgTargetTokens(min: 48.0, comfortable: 56.0);
  static const SgFontScaleTokens fontScale = SgFontScaleTokens(min: 0.85, max: 2.0);

  static const SgComponentTokens component = SgComponentTokens(
    avatarSizes: <double>[24.0, 32.0, 38.0, 48.0, 64.0, 96.0],
    avatarPaddingFactor: 0.14,
    avatarFontFactor: 0.36,
    badgeHeight: 22.0,
    badgeDot: 10.0,
    listTileOneLine: 56.0,
    listTileTwoLine: 72.0,
    listTileThreeLine: 88.0,
    listTileLeading: 40.0,
    cardAlertEdge: 5.0,
    ruleBadgeIcon: 15.0,
    reactionVisual: 44.0,
    reactionDoubleTapMs: 300.0,
    bubblePaddingX: 14.0,
    bubblePaddingY: 10.0,
    bubbleMaxWidth: 560.0,
    bubbleOutgoingFraction: 0.78,
    bubbleWhisperFraction: 0.6,
    bubbleWhisperOpacity: 0.78,
    bubbleIcon: 15.0,
    composerContextBar: 3.0,
    composerSendVisual: 44.0,
    composerQuickActionHeight: 48.0,
    topBarHeight: 64.0,
    topBarLargeHeight: 112.0,
    topBarCollapseRange: 48.0,
    bottomNavHeight: 80.0,
    navIndicatorWidth: 56.0,
    navIndicatorHeight: 36.0,
    navRailWidth: 72.0,
    navRailExpandedWidth: 120.0,
    textFieldSearchHeight: 44.0,
    controlBorderWidth: 1.0,
    controlStrongBorderWidth: 1.5,
    controlSelectedBorderWidth: 2.0,
    focusRingWidth: 2.0,
    toggleWidth: 46.0,
    toggleHeight: 26.0,
    toggleThumb: 20.0,
    togglePadding: 3.0,
    sliderTrackHeight: 4.0,
    sliderThumb: 20.0,
    sliderOverlay: 24.0,
    checkboxSize: 24.0,
    checkStroke: 2.5,
    buttonLoadingSize: 16.0,
    loadingStroke: 2.0,
    fabShadowBlur: 20.0,
    fabShadowOffsetY: 2.0,
    chipHeight: 32.0,
    chipIcon: 20.0,
    segmentHeight: 36.0,
    sheetHandleWidth: 36.0,
    sheetHandleHeight: 4.0,
    sheetMaxHeightFraction: 0.92,
    dialogMaxWidth: 360.0,
    snackbarDurationMs: 5000.0,
    alertCardCompactHeight: 84.0,
    alertCardTallHeight: 118.0,
    alertIcon: 24.0,
    pinKey: 52.0,
    pinGap: 12.0,
    statRingSmall: 80.0,
    statRingLarge: 92.0,
    statRingStrokeMin: 9.0,
    statRingStrokeMax: 10.0,
    progressThin: 4.0,
    progressThick: 10.0,
    progressRingSize: 48.0,
    skeletonListRowHeight: 72.0,
    skeletonCardHeight: 84.0,
    skeletonLineHeight: 12.0,
    skeletonLineShortWidth: 64.0,
    skeletonCircle: 40.0,
    skeletonDelayMs: 400.0,
    emptyIconMin: 64.0,
    emptyIconMax: 96.0,
    emptyIconDefault: 80.0,
    errorCardMaxWidth: 480.0,
  );

  static const SgOpacityTokens opacity = SgOpacityTokens(
    pressed: 0.08,
    sliderOverlay: 0.12,
    tint: 0.14,
    softTint: 0.16,
    selectedTint: 0.22,
    edgeStroke: 0.55,
    disabled: 0.38,
    duotone: 0.2,
    shadow: 0.24,
    metaOnFill: 0.82,
  );
}
