// @summary Widget tests for the Sargoshi shell and generated token wiring.
// SG:ENG-03 SG:ENG-05
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/app/sargoshi_app.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';
import 'package:sargoshi/shared/sg_logo.dart';

import '../support/sg_test_support.dart';

void main() {
  testWidgets('shell renders on the Dusk surface with the bundled brand mark', (
    tester,
  ) async {
    await tester.pumpWidget(sgTestScope(child: const SargoshiApp()));
    final scaffold = tester.widget<Scaffold>(
      find.byKey(const Key('sg-shell-scaffold')),
    );
    expect(scaffold.backgroundColor, SgTokens.themes['dusk']!.bg);
    final mark = tester.widget<SgLogo>(find.byType(SgLogo));
    expect(mark.size, SgTokens.space[7]);
    expect(mark.variant, SgLogoVariant.gradient);
  });

  testWidgets(
    'shell renders on the Parchment surface and uses the selected accent',
    (tester) async {
      await tester.pumpWidget(
        sgTestScope(
          child: const SargoshiApp(themeId: 'parchment', accentId: 'ember'),
        ),
      );
      final scaffold = tester.widget<Scaffold>(
        find.byKey(const Key('sg-shell-scaffold')),
      );
      expect(scaffold.backgroundColor, SgTokens.themes['parchment']!.bg);
      final accent = tester.widget<DecoratedBox>(
        find.byKey(const Key('sg-shell-accent')),
      );
      final decoration = accent.decoration as BoxDecoration;
      expect(decoration.color, SgTokens.accents['ember']!.byTheme['parchment']);
    },
  );

  testWidgets('unknown theme id is rejected instead of falling back silently', (
    tester,
  ) async {
    await tester.pumpWidget(
      sgTestScope(child: const SargoshiApp(themeId: 'missing')),
    );
    expect(tester.takeException(), isA<ArgumentError>());
  });

  testWidgets(
    'unknown accent id is rejected instead of falling back silently',
    (tester) async {
      await tester.pumpWidget(
        sgTestScope(child: const SargoshiApp(accentId: 'missing')),
      );
      expect(tester.takeException(), isA<ArgumentError>());
    },
  );
}
