// @summary Widget tests for animated theme switching and inherited tokens without full-tree rebuilds.
// SG:ENG-04
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/app/sargoshi_app.dart';
import 'package:sargoshi/app/sg_shell.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';

import '../../support/sg_test_support.dart';

class _BuildProbe extends StatelessWidget {
  const _BuildProbe({required this.onBuild});

  final VoidCallback onBuild;

  @override
  Widget build(BuildContext context) {
    onBuild();
    return const SizedBox.shrink();
  }
}

void main() {
  testWidgets(
    'theme switch animates over 200 ms and updates inherited tokens',
    (tester) async {
      final controller = SgThemeController(themeId: 'dusk', accentId: 'dawn');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        sgTestScope(child: SargoshiApp(controller: controller)),
      );

      Color? scaffoldColor() => tester
          .widget<Scaffold>(find.byKey(const Key('sg-shell-scaffold')))
          .backgroundColor;
      expect(scaffoldColor(), SgTokens.themes['dusk']!.bg);

      final animation = tester.widget<AnimatedTheme>(
        find.byKey(const ValueKey('sg-theme-animation')),
      );
      expect(animation.duration, SgTokens.motion.standard);
      expect(animation.duration, const Duration(milliseconds: 200));

      controller.select(themeId: 'parchment', accentId: 'ember');
      await tester.pump();
      expect(scaffoldColor(), SgTokens.themes['dusk']!.bg);
      await tester.pump(const Duration(milliseconds: 100));
      final midpoint = scaffoldColor();
      expect(midpoint, isNot(SgTokens.themes['dusk']!.bg));
      expect(midpoint, isNot(SgTokens.themes['parchment']!.bg));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(scaffoldColor(), SgTokens.themes['parchment']!.bg);
      final accent = tester.widget<DecoratedBox>(
        find.byKey(const Key('sg-shell-accent')),
      );
      final decoration = accent.decoration as BoxDecoration;
      expect(decoration.color, SgTokens.accents['ember']!.byTheme['parchment']);
    },
  );

  testWidgets(
    'theme switch does not rebuild subtrees that do not depend on theme tokens',
    (tester) async {
      final controller = SgThemeController(themeId: 'dusk', accentId: 'dawn');
      addTearDown(controller.dispose);
      var probeBuilds = 0;
      final probe = _BuildProbe(onBuild: () => probeBuilds++);

      await tester.pumpWidget(
        sgTestScope(
          child: SgThemeScope(
            controller: controller,
            child: MaterialApp(
              home: SgThemeSurface(
                controller: controller,
                child: Column(
                  children: [
                    const Expanded(child: SgShell()),
                    probe,
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      expect(probeBuilds, 1);

      controller.select(themeId: 'amoled', accentId: 'teal');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(
        probeBuilds,
        1,
        reason: 'only widgets that read the theme tokens should rebuild',
      );
      expect(
        tester
            .widget<Scaffold>(find.byKey(const Key('sg-shell-scaffold')))
            .backgroundColor,
        SgTokens.themes['amoled']!.bg,
      );
    },
  );

  testWidgets('shell card uses inherited surface, line and accent tokens', (
    tester,
  ) async {
    await tester.pumpWidget(
      sgTestScope(
        child: const SargoshiApp(themeId: 'hc-dark', accentId: 'orchid'),
      ),
    );
    final card = tester.widget<DecoratedBox>(
      find.byKey(const Key('sg-shell-card')),
    );
    final decoration = card.decoration as BoxDecoration;
    final theme = SgTokens.themes['hc-dark']!;
    expect(decoration.color, theme.s1);
    expect((decoration.border! as Border).top.color, theme.line);
    final accent = tester.widget<DecoratedBox>(
      find.byKey(const Key('sg-shell-accent')),
    );
    expect(
      (accent.decoration as BoxDecoration).color,
      SgTokens.accents['orchid']!.byTheme['hc-dark'],
    );
  });
}
