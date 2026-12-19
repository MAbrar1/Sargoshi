// @summary WCAG contrast maths, nearest passing tone correction and runtime guard for Sargoshi themes.
// SG:ENG-04 — runtime contrast guard: text 4.5:1, UI 3:1, corrected or refused with a plain message.
import 'package:material_ui/material_ui.dart';

import 'generated/sargoshi_tokens.g.dart';

/// WCAG endpoints used only for contrast correction maths, never as UI palette colours.
const Color _wcagWhite = Color(0xFFFFFFFF);
const Color _wcagBlack = Color(0xFF000000);

enum SgContrastUse {
  text(4.5),
  ui(3.0);

  const SgContrastUse(this.minRatio);

  final double minRatio;
}

enum SgContrastFailure {
  pairRefused,
  accentUnreachable,
  accentWhiteUnreachable,
  themeFails,
}

/// Structured contrast failure. User-facing copy is resolved with `SgContrastMessages`.
class SgContrastException implements Exception {
  const SgContrastException({
    required this.kind,
    this.label = '',
    this.ratio,
    this.requiredRatio,
    this.accentId,
    this.themeId,
  });

  final SgContrastFailure kind;
  final String label;
  final double? ratio;
  final double? requiredRatio;
  final String? accentId;
  final String? themeId;

  @override
  String toString() =>
      'SgContrastException(${kind.name}'
      '${label.isEmpty ? '' : ', $label'}'
      '${ratio == null ? '' : ', ratio: ${ratio!.toStringAsFixed(2)}'}'
      '${requiredRatio == null ? '' : ', required: $requiredRatio'})';
}

/// Result of checking one foreground/background pair.
class SgContrastResult {
  const SgContrastResult({
    required this.foreground,
    required this.background,
    required this.ratio,
    required this.requiredRatio,
    required this.use,
    this.label = '',
    this.correctedForeground,
  });

  final Color foreground;
  final Color background;
  final double ratio;
  final double requiredRatio;
  final SgContrastUse use;
  final String label;
  final Color? correctedForeground;

  bool get passes => ratio + 1e-9 >= requiredRatio;
}

double sgContrastRatio(Color first, Color second) {
  final a = first.computeLuminance();
  final b = second.computeLuminance();
  final lighter = a > b ? a : b;
  final darker = a > b ? b : a;
  return (lighter + 0.05) / (darker + 0.05);
}

double _lowestRatio(Color foreground, List<Color> backgrounds) {
  var lowest = double.infinity;
  for (final background in backgrounds) {
    final ratio = sgContrastRatio(foreground, background);
    if (ratio < lowest) lowest = ratio;
  }
  return lowest;
}

/// Returns [foreground] when it passes. Otherwise blends it toward white or black
/// and returns the smallest passing step, or null when no passing tone exists.
Color? nearestPassingTone({
  required Color foreground,
  required List<Color> backgrounds,
  double minRatio = 4.5,
}) {
  if (backgrounds.isEmpty) {
    throw ArgumentError.value(
      backgrounds,
      'backgrounds',
      'At least one background is required',
    );
  }
  if (_lowestRatio(foreground, backgrounds) + 1e-9 >= minRatio) {
    return foreground;
  }
  Color? best;
  var bestStep = 2.0;
  for (final target in const [_wcagWhite, _wcagBlack]) {
    for (var step = 1; step <= 100; step++) {
      final t = step / 100;
      if (t >= bestStep) break;
      final candidate = Color.lerp(foreground, target, t)!;
      if (_lowestRatio(candidate, backgrounds) + 1e-9 >= minRatio) {
        best = candidate;
        bestStep = t;
        break;
      }
    }
  }
  return best;
}

/// Runtime guard used by custom themes and the live theme builder (SET-22).
abstract final class SgContrastGuard {
  static SgContrastResult check({
    required Color foreground,
    required Color background,
    SgContrastUse use = SgContrastUse.text,
    String label = '',
  }) {
    final ratio = sgContrastRatio(foreground, background);
    if (ratio + 1e-9 >= use.minRatio) {
      return SgContrastResult(
        foreground: foreground,
        background: background,
        ratio: ratio,
        requiredRatio: use.minRatio,
        use: use,
        label: label,
      );
    }
    final corrected = nearestPassingTone(
      foreground: foreground,
      backgrounds: [background],
      minRatio: use.minRatio,
    );
    return SgContrastResult(
      foreground: foreground,
      background: background,
      ratio: ratio,
      requiredRatio: use.minRatio,
      use: use,
      label: label,
      correctedForeground: corrected,
    );
  }

  /// Corrects [foreground] to the nearest passing tone. Throws when no tone passes.
  static Color correct({
    required Color foreground,
    required Color background,
    SgContrastUse use = SgContrastUse.text,
    String label = '',
  }) {
    final result = check(
      foreground: foreground,
      background: background,
      use: use,
      label: label,
    );
    if (result.passes) return foreground;
    final corrected = result.correctedForeground;
    if (corrected == null) {
      throw SgContrastException(
        kind: SgContrastFailure.pairRefused,
        label: result.label,
        ratio: result.ratio,
        requiredRatio: result.requiredRatio,
      );
    }
    return corrected;
  }

  /// Refuses the pair when it is below the threshold; no correction is applied.
  static SgContrastResult requirePass({
    required Color foreground,
    required Color background,
    SgContrastUse use = SgContrastUse.text,
    String label = '',
  }) {
    final result = check(
      foreground: foreground,
      background: background,
      use: use,
      label: label,
    );
    if (!result.passes) {
      throw SgContrastException(
        kind: SgContrastFailure.pairRefused,
        label: result.label,
        ratio: result.ratio,
        requiredRatio: result.requiredRatio,
      );
    }
    return result;
  }
}

/// Checks every required token pair for a surface theme and accent.
abstract final class SgThemeGuard {
  static List<SgContrastResult> validate({
    required SgThemeTokens tokens,
    required SgAccentTokens accent,
    Color? accentInk,
    Color? accentFill,
  }) {
    final issues = <SgContrastResult>[];
    final highContrast = tokens.id.startsWith('hc-');
    final textMin = highContrast ? 7.0 : 4.5;
    final secondaryMin = highContrast ? 7.0 : 4.5;
    final ink = accentInk ?? accent.byTheme[tokens.id] ?? accent.fill;
    final fill = accentFill ?? accent.fill;

    void check(Color fg, Color bg, double minRatio, String label) {
      final ratio = sgContrastRatio(fg, bg);
      if (ratio + 1e-9 < minRatio) {
        final use = minRatio >= 4.5 ? SgContrastUse.text : SgContrastUse.ui;
        issues.add(
          SgContrastResult(
            foreground: fg,
            background: bg,
            ratio: ratio,
            requiredRatio: minRatio,
            use: use,
            label: label,
            correctedForeground: nearestPassingTone(
              foreground: fg,
              backgrounds: [bg],
              minRatio: minRatio,
            ),
          ),
        );
      }
    }

    final surfaces = {
      'bg': tokens.bg,
      's1': tokens.s1,
      's2': tokens.s2,
      's3': tokens.s3,
    };
    for (final entry in surfaces.entries) {
      check(
        tokens.text,
        entry.value,
        textMin,
        '${tokens.id} text on ${entry.key}',
      );
      check(
        tokens.text2,
        entry.value,
        secondaryMin,
        '${tokens.id} text2 on ${entry.key}',
      );
      check(ink, entry.value, 4.5, '${tokens.id} accent on ${entry.key}');
    }
    check(
      tokens.onBubbleIn,
      tokens.bubbleIn,
      textMin,
      '${tokens.id} onBubbleIn on bubbleIn',
    );
    check(tokens.success, tokens.bg, 4.5, '${tokens.id} success on bg');
    check(tokens.warning, tokens.bg, 4.5, '${tokens.id} warning on bg');
    check(tokens.danger, tokens.bg, 4.5, '${tokens.id} danger on bg');
    check(tokens.info, tokens.bg, 4.5, '${tokens.id} info on bg');
    check(tokens.success, tokens.s3, 4.5, '${tokens.id} success on s3');
    check(tokens.warning, tokens.s3, 4.5, '${tokens.id} warning on s3');
    check(tokens.danger, tokens.s3, 4.5, '${tokens.id} danger on s3');
    check(tokens.info, tokens.s3, 4.5, '${tokens.id} info on s3');
    check(tokens.vaultInk, tokens.bg, 4.5, '${tokens.id} vaultInk on bg');
    check(tokens.onVault, tokens.vault, 4.5, '${tokens.id} onVault on vault');
    check(tokens.outline, tokens.bg, 3.0, '${tokens.id} outline on bg');
    check(tokens.onVault, fill, 4.5, '${tokens.id} white on accent fill');
    return issues;
  }

  /// Corrects a dynamic accent to the nearest passing tones; throws a plain refusal when impossible.
  static Color ensureAccentInk({
    required SgThemeTokens tokens,
    required Color candidate,
  }) {
    final backgroundList = [tokens.bg, tokens.s1, tokens.s2, tokens.s3];
    final corrected = nearestPassingTone(
      foreground: candidate,
      backgrounds: backgroundList,
      minRatio: 4.5,
    );
    if (corrected == null) {
      throw const SgContrastException(
        kind: SgContrastFailure.accentUnreachable,
      );
    }
    return corrected;
  }

  static Color ensureAccentFill({
    required SgAccentTokens accent,
    required SgThemeTokens tokens,
    required Color candidate,
  }) {
    final white = tokens.onVault;
    final corrected = nearestPassingTone(
      foreground: candidate,
      backgrounds: [white],
      minRatio: 4.5,
    );
    if (corrected == null) {
      throw SgContrastException(
        kind: SgContrastFailure.accentWhiteUnreachable,
        accentId: accent.id,
      );
    }
    return corrected;
  }
}
