// @summary RTL golden tests for every shared component: SgIcon mirroring, SgLogo and SgBidiText.
// SG:ENG-07 SG:LOC-01
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/bidi/sg_urdu_typography.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';
import 'package:sargoshi/shared/sg_bidi_text.dart';
import 'package:sargoshi/shared/sg_icon.dart';
import 'package:sargoshi/shared/sg_logo.dart';

import '../support/sg_test_support.dart';

Widget _rtlHarness({required Widget child, required Size size}) {
  final controller = SgThemeController(themeId: 'dusk', accentId: 'dawn');
  addTearDown(controller.dispose);
  final resolved = SgThemeData.resolve(themeId: 'dusk', accentId: 'dawn');
  return sgTestScope(
    child: SgThemeScope(
      controller: controller,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: resolved.themeData,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: MediaQuery(
            data: MediaQueryData(size: size),
            child: ColoredBox(
              color: SgTokens.themes['dusk']!.bg,
              child: Center(child: child),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'RTL golden for SgIcon: directional icons mirror and listed icons do not',
    (tester) async {
      tester.view.physicalSize = const Size(280, 120);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _rtlHarness(
          size: const Size(280, 120),
          child: RepaintBoundary(
            key: const ValueKey('rtl-icon-golden'),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                KeyedSubtree(
                  key: Key('icon-mirror'),
                  child: SgIcon('paper-plane-tilt', size: 32),
                ),
                SizedBox(width: 12),
                KeyedSubtree(
                  key: Key('icon-export'),
                  child: SgIcon('export', size: 32),
                ),
                SizedBox(width: 12),
                KeyedSubtree(
                  key: Key('icon-phone'),
                  child: SgIcon('phone', size: 32),
                ),
                SizedBox(width: 12),
                KeyedSubtree(
                  key: Key('icon-clock'),
                  child: SgIcon('clock-counter-clockwise', size: 32),
                ),
              ],
            ),
          ),
        ),
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('icon-mirror')),
          matching: find.byType(Transform),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('icon-export')),
          matching: find.byType(Transform),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('icon-phone')),
          matching: find.byType(Transform),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('icon-clock')),
          matching: find.byType(Transform),
        ),
        findsNothing,
      );
      await expectLater(
        find.byKey(const ValueKey('rtl-icon-golden')),
        matchesGoldenFile('goldens/rtl_sg_icon.png'),
      );
    },
  );

  testWidgets('RTL golden for SgLogo keeps the mark unmirrored', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(160, 160);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _rtlHarness(
        size: const Size(160, 160),
        child: const RepaintBoundary(
          key: ValueKey('rtl-logo-golden'),
          child: SgLogo(size: 96),
        ),
      ),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('rtl-logo-golden')),
      matchesGoldenFile('goldens/rtl_sg_logo.png'),
    );
  });

  testWidgets(
    'RTL golden for SgBidiText with Urdu, English, number and username',
    (tester) async {
      tester.view.physicalSize = const Size(360, 160);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final textColor = SgTokens.themes['dusk']!.text;
      await tester.pumpWidget(
        _rtlHarness(
          size: const Size(360, 160),
          child: RepaintBoundary(
            key: const ValueKey('rtl-bidi-text-golden'),
            child: SizedBox(
              width: 320,
              child: SgBidiText(
                'سلام علیکم @ali_99 کل 250 روپے ہیں',
                style: SgUrduTypography.urduBody(color: textColor),
              ),
            ),
          ),
        ),
      );
      await expectLater(
        find.byKey(const ValueKey('rtl-bidi-text-golden')),
        matchesGoldenFile('goldens/rtl_sg_bidi_text.png'),
      );
    },
  );
}
