// @summary Widget tests for the Sargoshi shell and generated token wiring.
// SG:ENG-03
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/app/sargoshi_app.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';

void main() {
  testWidgets('shell renders on the Dusk surface with the Dawn gradient mark', (tester) async {
    await tester.pumpWidget(const SargoshiApp());
    final scaffold = tester.widget<Scaffold>(find.byKey(const Key('sg-shell-scaffold')));
    expect(scaffold.backgroundColor, SgTokens.themes['dusk']!.bg);
    final mark = tester.widget<DecoratedBox>(find.byKey(const Key('sg-shell-mark')));
    final decoration = mark.decoration as BoxDecoration;
    final gradient = decoration.gradient! as LinearGradient;
    expect(gradient.colors, SgTokens.brand.dawnGradient);
    expect(decoration.borderRadius, BorderRadius.all(Radius.circular(SgTokens.radius['card']!)));
  });

  testWidgets('shell renders on the Parchment surface and uses the selected accent', (tester) async {
    await tester.pumpWidget(const SargoshiApp(themeId: 'parchment', accentId: 'ember'));
    final scaffold = tester.widget<Scaffold>(find.byKey(const Key('sg-shell-scaffold')));
    expect(scaffold.backgroundColor, SgTokens.themes['parchment']!.bg);
    final accent = tester.widget<DecoratedBox>(find.byKey(const Key('sg-shell-accent')));
    final decoration = accent.decoration as BoxDecoration;
    expect(decoration.color, SgTokens.accents['ember']!.byTheme['parchment']);
  });

  testWidgets('unknown theme id is rejected instead of falling back silently', (tester) async {
    await tester.pumpWidget(const SargoshiApp(themeId: 'missing'));
    expect(tester.takeException(), isA<ArgumentError>());
  });

  testWidgets('unknown accent id is rejected instead of falling back silently', (tester) async {
    await tester.pumpWidget(const SargoshiApp(accentId: 'missing'));
    expect(tester.takeException(), isA<ArgumentError>());
  });
}
