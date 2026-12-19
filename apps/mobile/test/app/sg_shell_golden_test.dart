// @summary Golden tests for the Sargoshi shell in all 11 surface themes.
// SG:ENG-03 SG:ENG-04
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/app/sargoshi_app.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';

import '../support/sg_test_support.dart';

void main() {
  for (final theme in SgTokens.themes.keys) {
    testWidgets('shell golden in $theme theme', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(sgTestScope(child: SargoshiApp(themeId: theme)));
      await expectLater(
        find.byType(SargoshiApp),
        matchesGoldenFile('goldens/sg_shell_$theme.png'),
      );
    });
  }
}
