// @summary Golden tests for SgPaneScaffold at 360, 412, 600, 840 and 1280 dp plus Parchment, AMOLED and High-contrast Dark.
// SG:ENG-06
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/adaptive/sg_pane_scaffold.dart';
import 'package:sargoshi/core/adaptive/sg_window_class.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';
import 'package:sargoshi/shared/sg_icon.dart';

import '../../support/sg_test_support.dart';

Widget _paneBody(String label, String icon) {
  return Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SgIcon(icon, size: 24),
        const SizedBox(height: 8),
        Text(label),
      ],
    ),
  );
}

Widget _app({required String themeId, required Size size}) {
  final controller = SgThemeController(themeId: themeId);
  addTearDown(controller.dispose);
  final resolved = SgThemeData.resolve(themeId: themeId, accentId: 'dawn');
  return sgTestScope(
    child: SgThemeScope(
      controller: controller,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: resolved.themeData,
        home: MediaQuery(
          data: MediaQueryData(size: size),
          child: SgPaneScaffold(
            list: _paneBody('Chats', 'chat-circle-dots'),
            detail: _paneBody('Conversation', 'user-circle'),
            info: _paneBody('Info', 'gear'),
            navigation: const SizedBox(key: Key('sg-test-nav'), width: 72),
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
    testWidgets('pane scaffold golden at ${entry.key} dp', (tester) async {
      tester.view.physicalSize = entry.value;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_app(themeId: 'dusk', size: entry.value));
      await expectLater(
        find.byType(SgPaneScaffold),
        matchesGoldenFile('goldens/sg_pane_${entry.key}.png'),
      );
    });
  }

  for (final theme in ['parchment', 'amoled', 'hc-dark']) {
    testWidgets('pane scaffold golden at 840 dp in $theme', (tester) async {
      tester.view.physicalSize = const Size(840, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_app(themeId: theme, size: const Size(840, 640)));
      await expectLater(
        find.byType(SgPaneScaffold),
        matchesGoldenFile('goldens/sg_pane_840_$theme.png'),
      );
    });
  }

  test('pane widths fit every window class at the golden widths', () {
    expect(SgAdaptiveSpec.of(windowClassForWidth(360)).listPaneWidth, isNull);
    expect(SgAdaptiveSpec.of(windowClassForWidth(600)).listPaneWidth, 340);
    expect(SgAdaptiveSpec.of(windowClassForWidth(840)).infoPaneWidth, 320);
    expect(
      SgAdaptiveSpec.of(windowClassForWidth(1280)).navigation,
      SgNavigationStyle.expandableRail,
    );
  });
}
