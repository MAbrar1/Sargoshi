// @summary Widget tests for SgBidiText: mixed Urdu and English with numbers and a username, direction, isolation and per-run fonts.
// SG:ENG-07 SG:LOC-01
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/bidi/sg_bidi.dart';
import 'package:sargoshi/core/bidi/sg_urdu_typography.dart';
import 'package:sargoshi/shared/sg_bidi_text.dart';

Widget _host(String text, {TextDirection? direction}) {
  return MaterialApp(
    home: Directionality(
      textDirection: direction ?? TextDirection.rtl,
      child: Center(
        child: SgBidiText(
          text,
          direction: direction,
          style: SgUrduTypography.urduBody(color: const Color(0xFFFFFFFF)),
        ),
      ),
    ),
  );
}

TextSpan _rootSpan(WidgetTester tester) {
  final rich = tester.widget<RichText>(
    find.descendant(
      of: find.byType(SgBidiText),
      matching: find.byType(RichText),
    ),
  );
  return rich.text as TextSpan;
}

List<String?> _runFonts(TextSpan span) {
  final fonts = <String?>[];
  span.visitChildren((child) {
    if (child is TextSpan && child.text != null && child.text!.isNotEmpty) {
      fonts.add(child.style?.fontFamily);
    }
    return true;
  });
  return fonts;
}

void main() {
  testWidgets(
    'mixed Urdu and English text isolates numbers, username and link and uses RTL',
    (tester) async {
      const text = 'سلام @ali_99 کل 250 روپے، https://sargoshi.app پر';
      await tester.pumpWidget(_host(text));
      final rich = tester.widget<RichText>(
        find.descendant(
          of: find.byType(SgBidiText),
          matching: find.byType(RichText),
        ),
      );
      expect(rich.textDirection, TextDirection.rtl);
      final plain = _rootSpan(tester).toPlainText();
      expect(plain, contains('\u2068@ali_99\u2069'));
      expect(plain, contains('\u2068250\u2069'));
      expect(plain, contains('\u2068https://sargoshi.app\u2069'));
      final fonts = _runFonts(_rootSpan(tester));
      expect(fonts, contains('NotoNaskhArabic'));
      expect(fonts, contains('Inter'));
    },
  );

  testWidgets('English-first mixed text renders left to right', (tester) async {
    await tester.pumpWidget(
      _host('Hello @ali_99, balance 250', direction: TextDirection.ltr),
    );
    final rich = tester.widget<RichText>(
      find.descendant(
        of: find.byType(SgBidiText),
        matching: find.byType(RichText),
      ),
    );
    expect(rich.textDirection, TextDirection.ltr);
    expect(_rootSpan(tester).toPlainText(), contains('\u2068@ali_99\u2069'));
    expect(_rootSpan(tester).toPlainText(), contains('\u2068250\u2069'));
  });

  testWidgets('explicit direction overrides first-strong detection', (
    tester,
  ) async {
    await tester.pumpWidget(_host('سلام', direction: TextDirection.ltr));
    final rich = tester.widget<RichText>(
      find.descendant(
        of: find.byType(SgBidiText),
        matching: find.byType(RichText),
      ),
    );
    expect(rich.textDirection, TextDirection.ltr);
    expect(SgBidi.scriptRuns('سلام').single.isArabic, isTrue);
  });

  testWidgets('semantic label keeps the original text without bidi controls', (
    tester,
  ) async {
    const text = 'سلام @ali_99 250';
    await tester.pumpWidget(_host(text));
    final semantics = tester.getSemantics(find.byType(SgBidiText));
    expect(semantics.label, text);
  });
}
