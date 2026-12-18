// @summary Sargoshi shell screen: renders the brand mark and surface card using inherited theme tokens.
// SG:ENG-03
// SG:ENG-04 — reads inherited tokens from the theme engine instead of hard-coded colours.
import 'package:material_ui/material_ui.dart';

import '../core/theme/generated/sargoshi_tokens.g.dart';
import '../core/theme/sg_theme.dart';

class SgShell extends StatelessWidget {
  const SgShell({super.key});

  @override
  Widget build(BuildContext context) {
    final sg = SgTheme.of(context);
    final markSize = SgTokens.space[8];
    final accentSize = SgTokens.space[2];
    final gap = SgTokens.space[3];
    final cardRadius = SgTokens.radius['card']!;
    final padding = EdgeInsets.all(SgTokens.space[5]);
    return Scaffold(
      key: const Key('sg-shell-scaffold'),
      backgroundColor: sg.bg,
      body: SafeArea(
        child: Center(
          child: DecoratedBox(
            key: const Key('sg-shell-card'),
            decoration: BoxDecoration(
              color: sg.s1,
              border: Border.all(color: sg.line),
              borderRadius: BorderRadius.all(Radius.circular(cardRadius)),
            ),
            child: Padding(
              padding: padding,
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
                      color: sg.accentInk,
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox.square(dimension: accentSize),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
