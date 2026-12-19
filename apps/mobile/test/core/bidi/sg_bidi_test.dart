// @summary Tests for bidi direction, isolation, mirroring helpers, the non-mirrored icon list and Urdu type roles.
// SG:ENG-07 SG:LOC-01
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/bidi/sg_bidi.dart';
import 'package:sargoshi/core/bidi/sg_urdu_typography.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';
import 'package:sargoshi/shared/generated/sargoshi_icons.g.dart';

void main() {
  test('direction follows the first strong character', () {
    expect(SgBidi.directionForText('سلام علیکم'), TextDirection.rtl);
    expect(SgBidi.directionForText('سلام 250 روپے'), TextDirection.rtl);
    expect(SgBidi.directionForText('Hello 250'), TextDirection.ltr);
    expect(SgBidi.directionForText('Hello سلام'), TextDirection.ltr);
    expect(
      SgBidi.directionForText('   ', fallback: TextDirection.rtl),
      TextDirection.rtl,
    );
    expect(SgBidi.isRtlLocale(const Locale('ur')), isTrue);
    expect(SgBidi.isRtlLocale(const Locale('en')), isFalse);
  });

  test('numbers, usernames, emails and links are isolated without touching plain words', () {
    const mixed = 'سلام @ali_99 کل 250 روپے، https://sargoshi.app پر';
    final isolated = SgBidi.isolate(mixed);
    expect(isolated, contains('\u2068@ali_99\u2069'));
    expect(isolated, contains('\u2068250\u2069'));
    expect(isolated, contains('\u2068https://sargoshi.app\u2069'));
    expect(isolated, isNot(contains('\u2068سلام\u2069')));
    expect(SgBidi.isolate(isolated), isolated);
    expect(
      SgBidi.isolate('ای میل ali@example.com پر'),
      contains('\u2068ali@example.com\u2069'),
    );
    expect(
      SgBidi.isolate('www.sargoshi.app'),
      contains('\u2068www.sargoshi.app\u2069'),
    );
    expect(
      SgBidi.isolate('سلام \u2068@ali_99\u2069 کل 250'),
      'سلام \u2068@ali_99\u2069 کل \u2068250\u2069',
    );
  });

  test('script runs separate Arabic from Latin runs for per-run fonts', () {
    final runs = SgBidi.scriptRuns('سلام hello 123');
    expect(runs.length, greaterThanOrEqualTo(2));
    expect(runs.first.text, 'سلام');
    expect(runs.first.isArabic, isTrue);
    expect(runs.last.isArabic, isFalse);
    expect(runs.map((r) => r.text).join(), 'سلام hello 123');
    expect(SgBidi.scriptRuns(''), isEmpty);
  });

  test(
    'only the listed directional icons mirror and non-mirrored icons never do',
    () {
      expect(SgIcons.mirrored, {
        'paper-plane-tilt',
        'arrow-bend-up-left',
        'arrow-bend-up-right',
        'export',
      });
      expect(SgIcons.mirrored.intersection(SgBidi.nonMirroredIcons), isEmpty);
      for (final name in SgBidi.nonMirroredIcons) {
        expect(
          SgIcons.lookup(name),
          isNotNull,
          reason: '$name must exist in the icon table',
        );
        expect(SgBidi.shouldMirrorIcon(name, TextDirection.rtl), isFalse);
      }
      expect(
        SgBidi.shouldMirrorIcon('paper-plane-tilt', TextDirection.rtl),
        isTrue,
      );
      expect(
        SgBidi.shouldMirrorIcon('paper-plane-tilt', TextDirection.ltr),
        isFalse,
      );
      expect(
        SgBidi.shouldMirrorIcon('chat-circle-dots', TextDirection.rtl),
        isFalse,
      );
    },
  );

  test('RTL mirroring helpers cover progress, drag, offsets and alignment', () {
    expect(SgBidi.mirrorProgress(0.25, TextDirection.ltr), 0.25);
    expect(SgBidi.mirrorProgress(0.25, TextDirection.rtl), 0.75);
    expect(
      () => SgBidi.mirrorProgress(1.5, TextDirection.rtl),
      throwsArgumentError,
    );
    expect(SgBidi.mirrorDragDelta(-12, TextDirection.rtl), 12);
    expect(SgBidi.mirrorDragDelta(-12, TextDirection.ltr), -12);
    expect(SgBidi.mirroredOffset(20, 100, TextDirection.rtl), 80);
    expect(SgBidi.mirroredOffset(20, 100, TextDirection.ltr), 20);
    expect(
      SgBidi.mirroredAlignment(Alignment.centerLeft, TextDirection.rtl),
      Alignment.centerRight,
    );
    expect(
      SgBidi.mirroredAlignment(Alignment.centerLeft, TextDirection.ltr),
      Alignment.centerLeft,
    );
  });

  test('Urdu type roles use Naskh body and Nastaliq display with token line heights and fallbacks', () {
    final body = SgUrduTypography.urduBody();
    final message = SgUrduTypography.urduMessage();
    final display = SgUrduTypography.urduDisplay();
    expect(body.fontFamily, SgTokens.type['urduBody']!.fontFamily);
    expect(body.fontFamily, 'NotoNaskhArabic');
    expect(body.fontSize, SgTokens.type['urduBody']!.fontSize);
    expect(
      body.height,
      SgTokens.type['urduBody']!.lineHeight /
          SgTokens.type['urduBody']!.fontSize,
    );
    expect(body.fontFamilyFallback, contains('Inter'));
    expect(message.fontFamily, 'NotoNastaliqUrdu');
    expect(
      message.height,
      SgTokens.type['urduMessage']!.lineHeight /
          SgTokens.type['urduMessage']!.fontSize,
    );
    expect(display.fontFamily, 'NotoNastaliqUrdu');
    expect(display.fontSize, SgTokens.type['urduDisplay']!.fontSize);
    expect(
      display.height,
      SgTokens.type['urduDisplay']!.lineHeight /
          SgTokens.type['urduDisplay']!.fontSize,
    );
    expect(display.height, greaterThan(1.8));
    expect(display.fontFamilyFallback, contains('NotoNaskhArabic'));
    expect(() => SgUrduTypography.style('body'), throwsArgumentError);
  });
}
