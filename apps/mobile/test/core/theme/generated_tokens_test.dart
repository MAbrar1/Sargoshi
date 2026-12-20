// @summary Verifies generated design tokens match docs/blueprint/design-tokens.json.
// SG:ENG-03
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';

int _argb(String hex) => 0xFF000000 | int.parse(hex.substring(1), radix: 16);

void main() {
  late Map<String, dynamic> source;

  setUpAll(() {
    final file = File('../../docs/blueprint/design-tokens.json');
    expect(
      file.existsSync(),
      isTrue,
      reason: 'blueprint tokens must exist next to apps/mobile',
    );
    source = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  });

  test('all 11 themes match design-tokens.json token for token', () {
    final themes = source['themes'] as Map<String, dynamic>;
    expect(SgTokens.themes.length, 11);
    expect(SgTokens.themes.keys.toSet(), themes.keys.toSet());
    for (final entry in themes.entries) {
      final generated = SgTokens.themes[entry.key]!;
      final expected = entry.value as Map<String, dynamic>;
      expect(generated.name, expected['name'], reason: '${entry.key}.name');
      expect(
        generated.scheme,
        expected['scheme'],
        reason: '${entry.key}.scheme',
      );
      expect(
        generated.bg.toARGB32(),
        _argb(expected['bg'] as String),
        reason: '${entry.key}.bg',
      );
      expect(
        generated.s1.toARGB32(),
        _argb(expected['s1'] as String),
        reason: '${entry.key}.s1',
      );
      expect(
        generated.s2.toARGB32(),
        _argb(expected['s2'] as String),
        reason: '${entry.key}.s2',
      );
      expect(
        generated.s3.toARGB32(),
        _argb(expected['s3'] as String),
        reason: '${entry.key}.s3',
      );
      expect(
        generated.line.toARGB32(),
        _argb(expected['line'] as String),
        reason: '${entry.key}.line',
      );
      expect(
        generated.outline.toARGB32(),
        _argb(expected['outline'] as String),
        reason: '${entry.key}.outline',
      );
      expect(
        generated.text.toARGB32(),
        _argb(expected['text'] as String),
        reason: '${entry.key}.text',
      );
      expect(
        generated.text2.toARGB32(),
        _argb(expected['text2'] as String),
        reason: '${entry.key}.text2',
      );
      expect(
        generated.bubbleIn.toARGB32(),
        _argb(expected['bubbleIn'] as String),
        reason: '${entry.key}.bubbleIn',
      );
      expect(
        generated.onBubbleIn.toARGB32(),
        _argb(expected['onBubbleIn'] as String),
        reason: '${entry.key}.onBubbleIn',
      );
      expect(
        generated.scrim.toARGB32(),
        _argb(expected['scrim'] as String),
        reason: '${entry.key}.scrim',
      );
      expect(
        generated.success.toARGB32(),
        _argb(expected['success'] as String),
        reason: '${entry.key}.success',
      );
      expect(
        generated.warning.toARGB32(),
        _argb(expected['warning'] as String),
        reason: '${entry.key}.warning',
      );
      expect(
        generated.danger.toARGB32(),
        _argb(expected['danger'] as String),
        reason: '${entry.key}.danger',
      );
      expect(
        generated.info.toARGB32(),
        _argb(expected['info'] as String),
        reason: '${entry.key}.info',
      );
      expect(
        generated.vault.toARGB32(),
        _argb(expected['vault'] as String),
        reason: '${entry.key}.vault',
      );
      expect(
        generated.vaultInk.toARGB32(),
        _argb(expected['vaultInk'] as String),
        reason: '${entry.key}.vaultInk',
      );
      expect(
        generated.onVault.toARGB32(),
        _argb(expected['onVault'] as String),
        reason: '${entry.key}.onVault',
      );
    }
  });

  test('all 12 accents match design-tokens.json for every theme', () {
    final accents = source['accents'] as Map<String, dynamic>;
    expect(SgTokens.accents.length, 12);
    expect(SgTokens.accents.keys.toSet(), accents.keys.toSet());
    for (final entry in accents.entries) {
      final generated = SgTokens.accents[entry.key]!;
      final expected = entry.value as Map<String, dynamic>;
      expect(generated.name, expected['name'], reason: '${entry.key}.name');
      expect(
        generated.fill.toARGB32(),
        _argb(expected['fill'] as String),
        reason: '${entry.key}.fill',
      );
      for (final themeId in SgTokens.themes.keys) {
        expect(
          generated.byTheme[themeId]!.toARGB32(),
          _argb(expected[themeId] as String),
          reason: '${entry.key}.$themeId',
        );
      }
    }
  });

  test('brand, spacing, radius, motion, type, window, target and scale tokens match', () {
    final brand = source['brand'] as Map<String, dynamic>;
    expect(SgTokens.brand.ember.toARGB32(), _argb(brand['ember'] as String));
    expect(SgTokens.brand.rose.toARGB32(), _argb(brand['rose'] as String));
    expect(SgTokens.brand.orchid.toARGB32(), _argb(brand['orchid'] as String));
    final gradients = brand['gradient'] as Map<String, dynamic>;
    expect(
      SgTokens.brand.dawnGradient.map((c) => c.toARGB32()).toList(),
      (gradients['dawn'] as List<dynamic>)
          .map((h) => _argb(h as String))
          .toList(),
    );
    expect(
      SgTokens.brand.vaultGradient.map((c) => c.toARGB32()).toList(),
      (gradients['vault'] as List<dynamic>)
          .map((h) => _argb(h as String))
          .toList(),
    );
    expect(
      SgTokens.space,
      (source['space'] as List<dynamic>)
          .map((v) => (v as num).toDouble())
          .toList(),
    );
    final radius = source['radius'] as Map<String, dynamic>;
    expect(
      SgTokens.radius,
      radius.map((k, v) => MapEntry(k, (v as num).toDouble())),
    );
    expect(
      SgTokens.elevation,
      Map<String, String>.from(source['elevation'] as Map<String, dynamic>),
    );
    final motion = source['motion'] as Map<String, dynamic>;
    expect(
      SgTokens.motion.micro,
      Duration(milliseconds: motion['micro'] as int),
    );
    expect(
      SgTokens.motion.standard,
      Duration(milliseconds: motion['standard'] as int),
    );
    expect(
      SgTokens.motion.screen,
      Duration(milliseconds: motion['screen'] as int),
    );
    expect(
      SgTokens.motion.emphasis,
      Duration(milliseconds: motion['emphasis'] as int),
    );
    final spring = motion['springSheet'] as Map<String, dynamic>;
    expect(
      SgTokens.motion.springStiffness,
      (spring['stiffness'] as num).toDouble(),
    );
    expect(
      SgTokens.motion.springDamping,
      (spring['damping'] as num).toDouble(),
    );
    expect(SgTokens.motion.reduceGuidance, motion['reduce'] as String);
    final types = source['type'] as Map<String, dynamic>;
    expect(SgTokens.type.keys.toSet(), types.keys.toSet());
    for (final entry in types.entries) {
      final generated = SgTokens.type[entry.key]!;
      final expected = entry.value as List<dynamic>;
      expect(
        generated.fontFamily,
        expected[0] as String,
        reason: '${entry.key}.family',
      );
      expect(
        generated.fontWeight,
        (expected[1] as num).toInt(),
        reason: '${entry.key}.weight',
      );
      expect(
        generated.fontSize,
        (expected[2] as num).toDouble(),
        reason: '${entry.key}.size',
      );
      expect(
        generated.lineHeight,
        (expected[3] as num).toDouble(),
        reason: '${entry.key}.lineHeight',
      );
    }
    final windows = source['windowClasses'] as Map<String, dynamic>;
    expect(
      SgTokens.windowClasses,
      windows.map((k, v) => MapEntry(k, (v as num).toDouble())),
    );
    final target = source['target'] as Map<String, dynamic>;
    expect(SgTokens.target.min, (target['min'] as num).toDouble());
    expect(
      SgTokens.target.comfortable,
      (target['comfortable'] as num).toDouble(),
    );
    final fontScale = source['fontScale'] as Map<String, dynamic>;
    expect(SgTokens.fontScale.min, (fontScale['min'] as num).toDouble());
    expect(SgTokens.fontScale.max, (fontScale['max'] as num).toDouble());
  });

  test(
    'component dimensions, fractions and durations match design-tokens.json',
    () {
      final component = source['component'] as Map<String, dynamic>;
      expect(component, isNotEmpty);
      final generated = <String, dynamic>{
        'avatarSizes': SgTokens.component.avatarSizes,
        'avatarPaddingFactor': SgTokens.component.avatarPaddingFactor,
        'avatarFontFactor': SgTokens.component.avatarFontFactor,
        'badgeHeight': SgTokens.component.badgeHeight,
        'badgeDot': SgTokens.component.badgeDot,
        'listTileOneLine': SgTokens.component.listTileOneLine,
        'listTileTwoLine': SgTokens.component.listTileTwoLine,
        'listTileThreeLine': SgTokens.component.listTileThreeLine,
        'listTileLeading': SgTokens.component.listTileLeading,
        'cardAlertEdge': SgTokens.component.cardAlertEdge,
        'ruleBadgeIcon': SgTokens.component.ruleBadgeIcon,
        'reactionVisual': SgTokens.component.reactionVisual,
        'reactionDoubleTapMs': SgTokens.component.reactionDoubleTapMs,
        'bubblePaddingX': SgTokens.component.bubblePaddingX,
        'bubblePaddingY': SgTokens.component.bubblePaddingY,
        'bubbleMaxWidth': SgTokens.component.bubbleMaxWidth,
        'bubbleOutgoingFraction': SgTokens.component.bubbleOutgoingFraction,
        'bubbleWhisperFraction': SgTokens.component.bubbleWhisperFraction,
        'bubbleWhisperOpacity': SgTokens.component.bubbleWhisperOpacity,
        'bubbleIcon': SgTokens.component.bubbleIcon,
        'composerContextBar': SgTokens.component.composerContextBar,
        'composerSendVisual': SgTokens.component.composerSendVisual,
        'composerQuickActionHeight':
            SgTokens.component.composerQuickActionHeight,
        'topBarHeight': SgTokens.component.topBarHeight,
        'topBarLargeHeight': SgTokens.component.topBarLargeHeight,
        'topBarCollapseRange': SgTokens.component.topBarCollapseRange,
        'bottomNavHeight': SgTokens.component.bottomNavHeight,
        'navIndicatorWidth': SgTokens.component.navIndicatorWidth,
        'navIndicatorHeight': SgTokens.component.navIndicatorHeight,
        'navRailWidth': SgTokens.component.navRailWidth,
        'navRailExpandedWidth': SgTokens.component.navRailExpandedWidth,
        'textFieldSearchHeight': SgTokens.component.textFieldSearchHeight,
        'controlBorderWidth': SgTokens.component.controlBorderWidth,
        'controlStrongBorderWidth': SgTokens.component.controlStrongBorderWidth,
        'controlSelectedBorderWidth':
            SgTokens.component.controlSelectedBorderWidth,
        'focusRingWidth': SgTokens.component.focusRingWidth,
        'toggleWidth': SgTokens.component.toggleWidth,
        'toggleHeight': SgTokens.component.toggleHeight,
        'toggleThumb': SgTokens.component.toggleThumb,
        'togglePadding': SgTokens.component.togglePadding,
        'sliderTrackHeight': SgTokens.component.sliderTrackHeight,
        'sliderThumb': SgTokens.component.sliderThumb,
        'sliderOverlay': SgTokens.component.sliderOverlay,
        'checkboxSize': SgTokens.component.checkboxSize,
        'checkStroke': SgTokens.component.checkStroke,
        'buttonLoadingSize': SgTokens.component.buttonLoadingSize,
        'loadingStroke': SgTokens.component.loadingStroke,
        'fabShadowBlur': SgTokens.component.fabShadowBlur,
        'fabShadowOffsetY': SgTokens.component.fabShadowOffsetY,
        'chipHeight': SgTokens.component.chipHeight,
        'chipIcon': SgTokens.component.chipIcon,
        'segmentHeight': SgTokens.component.segmentHeight,
        'sheetHandleWidth': SgTokens.component.sheetHandleWidth,
        'sheetHandleHeight': SgTokens.component.sheetHandleHeight,
        'sheetMaxHeightFraction': SgTokens.component.sheetMaxHeightFraction,
        'dialogMaxWidth': SgTokens.component.dialogMaxWidth,
        'snackbarDurationMs': SgTokens.component.snackbarDurationMs,
        'alertCardCompactHeight': SgTokens.component.alertCardCompactHeight,
        'alertCardTallHeight': SgTokens.component.alertCardTallHeight,
        'alertIcon': SgTokens.component.alertIcon,
        'pinKey': SgTokens.component.pinKey,
        'pinGap': SgTokens.component.pinGap,
        'statRingSmall': SgTokens.component.statRingSmall,
        'statRingLarge': SgTokens.component.statRingLarge,
        'statRingStrokeMin': SgTokens.component.statRingStrokeMin,
        'statRingStrokeMax': SgTokens.component.statRingStrokeMax,
        'progressThin': SgTokens.component.progressThin,
        'progressThick': SgTokens.component.progressThick,
        'progressRingSize': SgTokens.component.progressRingSize,
        'skeletonListRowHeight': SgTokens.component.skeletonListRowHeight,
        'skeletonCardHeight': SgTokens.component.skeletonCardHeight,
        'skeletonLineHeight': SgTokens.component.skeletonLineHeight,
        'skeletonLineShortWidth': SgTokens.component.skeletonLineShortWidth,
        'skeletonCircle': SgTokens.component.skeletonCircle,
        'skeletonDelayMs': SgTokens.component.skeletonDelayMs,
        'emptyIconMin': SgTokens.component.emptyIconMin,
        'emptyIconMax': SgTokens.component.emptyIconMax,
        'emptyIconDefault': SgTokens.component.emptyIconDefault,
        'errorCardMaxWidth': SgTokens.component.errorCardMaxWidth,
      };
      expect(generated.keys.toSet(), component.keys.toSet());
      for (final entry in component.entries) {
        if (entry.value is List<dynamic>) {
          expect(
            generated[entry.key],
            (entry.value as List<dynamic>)
                .map((v) => (v as num).toDouble())
                .toList(),
            reason: 'component.${entry.key}',
          );
        } else {
          expect(
            generated[entry.key],
            (entry.value as num).toDouble(),
            reason: 'component.${entry.key}',
          );
        }
      }
    },
  );

  test('semantic opacity tokens match design-tokens.json', () {
    final opacity = source['opacity'] as Map<String, dynamic>;
    expect(opacity, isNotEmpty);
    final generated = <String, double>{
      'pressed': SgTokens.opacity.pressed,
      'sliderOverlay': SgTokens.opacity.sliderOverlay,
      'tint': SgTokens.opacity.tint,
      'softTint': SgTokens.opacity.softTint,
      'selectedTint': SgTokens.opacity.selectedTint,
      'edgeStroke': SgTokens.opacity.edgeStroke,
      'disabled': SgTokens.opacity.disabled,
      'duotone': SgTokens.opacity.duotone,
      'shadow': SgTokens.opacity.shadow,
      'metaOnFill': SgTokens.opacity.metaOnFill,
    };
    expect(generated.keys.toSet(), opacity.keys.toSet());
    for (final entry in opacity.entries) {
      expect(
        generated[entry.key],
        (entry.value as num).toDouble(),
        reason: 'opacity.${entry.key}',
      );
    }
  });
}
