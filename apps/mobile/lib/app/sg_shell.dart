// @summary Sargoshi shell screen: renders the brand mark on the active token surface.
// SG:ENG-03
import 'package:material_ui/material_ui.dart';

import '../core/theme/generated/sargoshi_tokens.g.dart';

class SgShell extends StatelessWidget {
  const SgShell({super.key, required this.theme, required this.accentColor});

  final SgThemeTokens theme;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final markSize = SgTokens.space[10];
    final accentSize = SgTokens.space[2];
    final gap = SgTokens.space[3];
    final cardRadius = SgTokens.radius['card']!;
    return Scaffold(
      key: const Key('sg-shell-scaffold'),
      backgroundColor: theme.bg,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                key: const Key('sg-shell-mark'),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: SgTokens.brand.dawnGradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.all(Radius.circular(cardRadius)),
                ),
                child: SizedBox.square(dimension: markSize),
              ),
              SizedBox(height: gap),
              DecoratedBox(
                key: const Key('sg-shell-accent'),
                decoration: BoxDecoration(
                  color: accentColor,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(dimension: accentSize),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
