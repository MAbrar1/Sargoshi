// @summary Recomputes every contrast pair in docs/spec-data/contrast-report.csv from generated tokens.
// SG:ENG-04
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';
import 'package:sargoshi/core/theme/sg_contrast.dart';

int _argb(String hex) => 0xFF000000 | int.parse(hex.substring(1), radix: 16);

void main() {
  test('every contrast-report row matches the generated token pairs and ratios', () {
    final file = File('../../docs/spec-data/contrast-report.csv');
    expect(file.existsSync(), isTrue, reason: 'the blueprint contrast report must exist');
    final lines = file.readAsLinesSync().where((line) => line.trim().isNotEmpty).toList();
    expect(lines.first, 'pair,fg,bg,ratio,required,pass');
    final rows = lines.skip(1).toList();
    expect(rows.length, 367);

    const white = Color(0xFFFFFFFF);
    final seenThemes = <String>{};
    final seenAccents = <String>{};
    var failures = 0;

    Color tokenColor(SgThemeTokens theme, String key) {
      return switch (key) {
        'bg' => theme.bg,
        's1' => theme.s1,
        's2' => theme.s2,
        's3' => theme.s3,
        'line' => theme.line,
        'outline' => theme.outline,
        'text' => theme.text,
        'text2' => theme.text2,
        'bubbleIn' => theme.bubbleIn,
        'onBubbleIn' => theme.onBubbleIn,
        'scrim' => theme.scrim,
        'success' => theme.success,
        'warning' => theme.warning,
        'danger' => theme.danger,
        'info' => theme.info,
        'vault' => theme.vault,
        'vaultInk' => theme.vaultInk,
        'onVault' => theme.onVault,
        'bg/s3' => theme.bg,
        _ => throw StateError('Unknown token in report: $key'),
      };
    }

    for (final line in rows) {
      final cells = line.split(',');
      expect(cells.length, 6, reason: 'row must have 6 columns: $line');
      final pair = cells[0];
      final reportedFg = cells[1];
      final reportedBg = cells[2];
      final reportedRatio = double.parse(cells[3]);
      final required = double.parse(cells[4]);
      final reportedPass = cells[5] == 'True';

      late Color fg;
      late Color bg;
      final themeRow = RegExp(r'^([a-z0-9-]+): (.+) on (.+)$').firstMatch(pair);
      final accentInkRow = RegExp(r'^accent ([a-z]+): ink on ([a-z0-9-]+) \(all surfaces\)$').firstMatch(pair);
      final accentFillRow = RegExp(r'^accent ([a-z]+): white on fill$').firstMatch(pair);
      final dawnStopRow = RegExp(r'^Dawn stop ([123]) white text$').firstMatch(pair);
      if (themeRow != null) {
        final themeId = themeRow.group(1)!;
        final theme = SgTokens.themes[themeId]!;
        seenThemes.add(themeId);
        fg = tokenColor(theme, themeRow.group(2)!);
        bg = tokenColor(theme, themeRow.group(3)!);
      } else if (accentInkRow != null) {
        final accentId = accentInkRow.group(1)!;
        final themeId = accentInkRow.group(2)!;
        seenAccents.add(accentId);
        fg = SgTokens.accents[accentId]!.byTheme[themeId]!;
        bg = SgTokens.themes[themeId]!.s3;
      } else if (accentFillRow != null) {
        final accentId = accentFillRow.group(1)!;
        seenAccents.add(accentId);
        fg = white;
        bg = SgTokens.accents[accentId]!.fill;
      } else if (dawnStopRow != null) {
        final index = int.parse(dawnStopRow.group(1)!) - 1;
        fg = white;
        bg = SgTokens.brand.dawnGradient[index];
      } else {
        fail('Unhandled contrast-report pair: $pair');
      }

      expect(fg.toARGB32(), _argb(reportedFg), reason: '$pair foreground token');
      expect(bg.toARGB32(), _argb(reportedBg), reason: '$pair background token');
      final ratio = sgContrastRatio(fg, bg);
      expect(ratio, closeTo(reportedRatio, 0.0051), reason: '$pair recomputed ratio');
      expect(reportedPass, ratio + 1e-9 >= required, reason: '$pair pass flag');
      if (!reportedPass) failures++;
    }

    expect(failures, 0);
    expect(seenThemes, SgTokens.themes.keys.toSet());
    expect(seenAccents, SgTokens.accents.keys.toSet());
  });
}
