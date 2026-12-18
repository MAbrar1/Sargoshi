// @summary Golden tests for the Sargoshi shell in Dusk and Parchment.
// SG:ENG-03
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/app/sargoshi_app.dart';

void main() {
  for (final theme in ['dusk', 'parchment']) {
    testWidgets('shell golden in $theme theme', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(SargoshiApp(themeId: theme));
      await expectLater(
        find.byType(SargoshiApp),
        matchesGoldenFile('goldens/sg_shell_$theme.png'),
      );
    });
  }
}
