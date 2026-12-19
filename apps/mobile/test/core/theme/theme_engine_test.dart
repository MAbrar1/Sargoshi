// @summary Tests for the 11x12 theme engine, contrast guard, dynamic accents and schedule hook.
// SG:ENG-04
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';
import 'package:sargoshi/core/theme/sg_contrast.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';

void main() {
  test('every theme and accent resolves to token-mapped ThemeData that passes the guard', () {
    expect(SgTokens.themes.length, 11);
    expect(SgTokens.accents.length, 12);
    var combinations = 0;
    for (final themeId in SgTokens.themes.keys) {
      final tokens = SgTokens.themes[themeId]!;
      for (final accentId in SgTokens.accents.keys) {
        final accent = SgTokens.accents[accentId]!;
        final resolved = SgThemeData.resolve(
          themeId: themeId,
          accentId: accentId,
        );
        combinations++;
        expect(
          resolved.accentCorrected,
          isFalse,
          reason: '$themeId/$accentId tokens are pre-validated',
        );
        expect(resolved.accentFill, accent.fill);
        expect(resolved.accentInk, accent.byTheme[themeId]);
        expect(resolved.tokenTheme.bg, tokens.bg);
        expect(resolved.tokenTheme.s1, tokens.s1);
        expect(resolved.tokenTheme.s2, tokens.s2);
        expect(resolved.tokenTheme.s3, tokens.s3);
        expect(resolved.tokenTheme.line, tokens.line);
        expect(resolved.tokenTheme.outline, tokens.outline);
        expect(resolved.tokenTheme.text, tokens.text);
        expect(resolved.tokenTheme.text2, tokens.text2);
        expect(resolved.tokenTheme.bubbleIn, tokens.bubbleIn);
        expect(resolved.tokenTheme.onBubbleIn, tokens.onBubbleIn);
        expect(resolved.tokenTheme.scrim, tokens.scrim);
        expect(resolved.tokenTheme.success, tokens.success);
        expect(resolved.tokenTheme.warning, tokens.warning);
        expect(resolved.tokenTheme.danger, tokens.danger);
        expect(resolved.tokenTheme.info, tokens.info);
        expect(resolved.tokenTheme.vault, tokens.vault);
        expect(resolved.tokenTheme.vaultInk, tokens.vaultInk);
        expect(resolved.tokenTheme.onVault, tokens.onVault);
        expect(
          resolved.themeData.extension<SgTokenTheme>(),
          same(resolved.tokenTheme),
        );
        expect(
          resolved.themeData.brightness,
          tokens.scheme == 'dark' ? Brightness.dark : Brightness.light,
        );
        expect(resolved.themeData.colorScheme.primary, accent.fill);
        expect(resolved.themeData.colorScheme.onPrimary, tokens.onVault);
        expect(
          resolved.themeData.colorScheme.secondary,
          accent.byTheme[themeId],
        );
        expect(resolved.themeData.colorScheme.surface, tokens.bg);
        expect(resolved.themeData.colorScheme.onSurface, tokens.text);
        expect(resolved.themeData.colorScheme.onSurfaceVariant, tokens.text2);
        expect(resolved.themeData.colorScheme.outline, tokens.outline);
        expect(resolved.themeData.colorScheme.outlineVariant, tokens.line);
        expect(resolved.themeData.colorScheme.error, tokens.danger);
        expect(
          resolved.themeData.colorScheme.surfaceContainerHighest,
          tokens.s3,
        );
        expect(
          SgThemeGuard.validate(tokens: tokens, accent: accent),
          isEmpty,
          reason: '$themeId/$accentId',
        );
      }
    }
    expect(combinations, 132);
  });

  test(
    'high-contrast themes are marked and use high-contrast token values',
    () {
      final dark = SgThemeData.resolve(themeId: 'hc-dark', accentId: 'dawn');
      final light = SgThemeData.resolve(themeId: 'hc-light', accentId: 'dawn');
      final dusk = SgThemeData.resolve(themeId: 'dusk', accentId: 'dawn');
      expect(dark.tokenTheme.isHighContrast, isTrue);
      expect(light.tokenTheme.isHighContrast, isTrue);
      expect(dusk.tokenTheme.isHighContrast, isFalse);
      expect(dark.themeData.brightness, Brightness.dark);
      expect(light.themeData.brightness, Brightness.light);
      expect(dark.tokenTheme.bg, SgTokens.themes['hc-dark']!.bg);
      expect(light.tokenTheme.text, SgTokens.themes['hc-light']!.text);
      expect(
        sgContrastRatio(dark.tokenTheme.text, dark.tokenTheme.bg),
        greaterThanOrEqualTo(7.0),
      );
      expect(
        sgContrastRatio(light.tokenTheme.text, light.tokenTheme.bg),
        greaterThanOrEqualTo(7.0),
      );
    },
  );

  test('text styles come from the type tokens', () {
    final resolved = SgThemeData.resolve(themeId: 'dusk', accentId: 'dawn');
    final body = resolved.themeData.textTheme.bodyMedium!;
    expect(body.fontFamily, SgTokens.type['body']!.fontFamily);
    expect(body.fontSize, SgTokens.type['body']!.fontSize);
    expect(
      body.height,
      closeTo(
        SgTokens.type['body']!.lineHeight / SgTokens.type['body']!.fontSize,
        0.0001,
      ),
    );
    expect(body.color, SgTokens.themes['dusk']!.text);
    final title = resolved.themeData.textTheme.titleLarge!;
    expect(title.fontFamily, SgTokens.type['title']!.fontFamily);
    expect(title.fontWeight, FontWeight.w600);
  });

  test('contrast guard corrects failing pairs and refuses below threshold with a plain message', () {
    const background = Color(0xFF000000);
    const lowText = Color(0xFF666666);
    final failed = SgContrastGuard.check(
      foreground: lowText,
      background: background,
    );
    expect(failed.passes, isFalse);
    expect(failed.ratio, lessThan(4.5));
    expect(failed.correctedForeground, isNotNull);
    expect(
      sgContrastRatio(failed.correctedForeground!, background),
      greaterThanOrEqualTo(4.5),
    );

    final corrected = SgContrastGuard.correct(
      foreground: lowText,
      background: background,
    );
    expect(sgContrastRatio(corrected, background), greaterThanOrEqualTo(4.5));

    final uiPass = SgContrastGuard.check(
      foreground: lowText,
      background: background,
      use: SgContrastUse.ui,
    );
    expect(
      uiPass.passes,
      isTrue,
      reason: '3:1 UI threshold is lower than 4.5:1 text threshold',
    );
    expect(uiPass.requiredRatio, 3.0);

    expect(
      () => SgContrastGuard.requirePass(
        foreground: lowText,
        background: background,
        label: 'Input outline',
      ),
      throwsA(
        isA<SgContrastException>()
            .having((e) => e.kind, 'kind', SgContrastFailure.pairRefused)
            .having((e) => e.label, 'label', 'Input outline')
            .having((e) => e.ratio, 'ratio', lessThan(4.5)),
      ),
    );
    expect(
      () => SgContrastGuard.requirePass(
        foreground: lowText,
        background: background,
      ),
      throwsA(
        isA<SgContrastException>().having(
          (e) => e.kind,
          'kind',
          SgContrastFailure.pairRefused,
        ),
      ),
    );
  });

  test('theme guard reports a failing custom accent', () {
    final dusk = SgTokens.themes['dusk']!;
    final dawn = SgTokens.accents['dawn']!;
    final issues = SgThemeGuard.validate(
      tokens: dusk,
      accent: dawn,
      accentInk: dusk.bg,
    );
    expect(issues, isNotEmpty);
    expect(issues.first.passes, isFalse);
    expect(issues.first.label, contains('accent on bg'));
  });

  test(
    'dynamic accent is corrected to the nearest passing tone for ink and fill',
    () {
      final dusk = SgTokens.themes['dusk']!;
      final resolved = SgThemeData.resolve(
        themeId: 'dusk',
        accentId: 'dawn',
        dynamicAccent: dusk.s2,
      );
      expect(resolved.accentCorrected, isTrue);
      expect(resolved.tokenTheme.accentCorrected, isTrue);
      for (final surface in [dusk.bg, dusk.s1, dusk.s2, dusk.s3]) {
        expect(
          sgContrastRatio(resolved.accentInk, surface),
          greaterThanOrEqualTo(4.5),
        );
      }
      expect(
        sgContrastRatio(dusk.onVault, resolved.accentFill),
        greaterThanOrEqualTo(4.5),
      );

      final lightTheme = SgTokens.themes['parchment']!;
      final light = SgThemeData.resolve(
        themeId: 'parchment',
        accentId: 'dawn',
        dynamicAccent: const Color(0xFFFFE0E0),
      );
      expect(light.accentCorrected, isTrue);
      for (final surface in [
        lightTheme.bg,
        lightTheme.s1,
        lightTheme.s2,
        lightTheme.s3,
      ]) {
        expect(
          sgContrastRatio(light.accentInk, surface),
          greaterThanOrEqualTo(4.5),
        );
      }
      expect(
        sgContrastRatio(lightTheme.onVault, light.accentFill),
        greaterThanOrEqualTo(4.5),
      );
    },
  );

  test(
    'schedule hook applies a selection at the given time and ignores null',
    () {
      final controller = SgThemeController(themeId: 'dusk', accentId: 'dawn');
      addTearDown(controller.dispose);
      SgThemeSelection? evening(DateTime now) => now.hour >= 19
          ? const SgThemeSelection(themeId: 'amoled', accentId: 'ember')
          : null;
      expect(
        controller.applySchedule(evening, DateTime(2026, 12, 18, 12)),
        isFalse,
      );
      expect(controller.themeId, 'dusk');
      expect(
        controller.applySchedule(evening, DateTime(2026, 12, 18, 20)),
        isTrue,
      );
      expect(controller.themeId, 'amoled');
      expect(controller.accentId, 'ember');
      expect(
        controller.applySchedule(evening, DateTime(2026, 12, 18, 21)),
        isFalse,
      );
    },
  );

  test('unknown theme or accent is rejected', () {
    final controller = SgThemeController();
    addTearDown(controller.dispose);
    expect(() => controller.setTheme('missing'), throwsArgumentError);
    expect(() => controller.setAccent('missing'), throwsArgumentError);
    expect(
      () => SgThemeData.resolve(themeId: 'dusk', accentId: 'missing'),
      throwsArgumentError,
    );
  });
}
