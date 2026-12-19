// @summary Sargoshi shell screen: renders the brand mark and surface card using inherited theme tokens.
// SG:ENG-03
// SG:ENG-04 — reads inherited tokens from the theme engine instead of hard-coded colours.
// SG:ENG-05 — brand mark draws from the bundled SVG logo kit through SgLogo.
import 'package:material_ui/material_ui.dart';

import '../core/theme/generated/sargoshi_tokens.g.dart';
import '../core/theme/sg_theme.dart';
import '../shared/sg_logo.dart';
import '../superwall_setup.dart';

class SgShell extends StatelessWidget {
  const SgShell({super.key});

  @override
  Widget build(BuildContext context) {
    final sg = SgTheme.of(context);
    final markSize = SgTokens.space[7];
    final accentSize = SgTokens.space[2];
    final gap = SgTokens.space[3];
    final cardRadius = SgTokens.radius['card']!;
    final padding = EdgeInsets.all(SgTokens.space[5]);
    return Scaffold(
      key: const Key('sg-shell-scaffold'),
      backgroundColor: sg.bg,
      appBar: AppBar(actions: const [SuperwallUpgradeButton()]),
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
                  KeyedSubtree(
                    key: const Key('sg-shell-mark'),
                    child: SgLogo(size: markSize),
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
