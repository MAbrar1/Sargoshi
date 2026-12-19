// @summary RTL golden tests for SgPaneScaffold at 360, 412, 600, 840 and 1280 dp with mirrored Urdu text and rail.
// SG:LOC-01 SG:ENG-07
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/adaptive/sg_pane_scaffold.dart';
import 'package:sargoshi/core/bidi/sg_urdu_typography.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';
import 'package:sargoshi/shared/sg_bidi_text.dart';
import 'package:sargoshi/shared/sg_icon.dart';

import '../../support/sg_test_support.dart';

Widget _label(String text) {
  return Center(
    child: SgBidiText(
      text,
      style: SgUrduTypography.urduBody(color: SgTokens.themes['dusk']!.text),
    ),
  );
}

Widget _app(Size size) {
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
            child: SgPaneScaffold(
              list: _label('گفتگو @ali_99 250'),
              detail: _label('پیغام 250'),
              info: _label('تفصیل'),
              navigation: const SizedBox(key: Key('sg-test-nav'), width: 72),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  for (final entry in const <String, Size>{
    '360': Size(360, 640),
    '412': Size(412, 640),
    '600': Size(600, 640),
    '840': Size(840, 640),
    '1280': Size(1280, 720),
  }.entries) {
    testWidgets('RTL pane scaffold golden at ${entry.key} dp', (tester) async {
      tester.view.physicalSize = entry.value;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_app(entry.value));
      if (entry.key == '360' || entry.key == '600' || entry.key == '840') {
        await tester.pumpAndSettle();
        final scaffoldContext = tester.element(find.byType(SgPaneScaffold));
        expect(Directionality.of(scaffoldContext), TextDirection.rtl);
        expect(find.byType(SgIcon), findsNothing);
      }
      await expectLater(
        find.byType(SgPaneScaffold),
        matchesGoldenFile('goldens/sg_pane_rtl_${entry.key}.png'),
      );
    });
  }
}
