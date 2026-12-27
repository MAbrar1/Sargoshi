// @summary Welcome screen SCR-001 at /welcome: three intro pages with skip and get-started actions before secure setup.
// SG:SCR-001 — three-page welcome screen at /welcome.
// SG:JNY-01 — first-run journey starts with the welcome pages.
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/generated/sargoshi_tokens.g.dart';
import '../../../core/theme/sg_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/sg_bidi_text.dart';
import '../../../shared/sg_buttons.dart';
import '../../../shared/sg_icon.dart';

class SgWelcomeScreen extends StatefulWidget {
  const SgWelcomeScreen({super.key});

  @override
  State<SgWelcomeScreen> createState() => _SgWelcomeScreenState();
}

class _SgWelcomeScreenState extends State<SgWelcomeScreen> {
  int _page = 0;

  List<(String, String, String)> _pages(SgLocalizations l10n) =>
      <(String, String, String)>[
        (l10n.welcomeTitle1, l10n.welcomeBody1, 'chat-circle-dots'),
        (l10n.welcomeTitle2, l10n.welcomeBody2, 'shield-check'),
        (l10n.welcomeTitle3, l10n.welcomeBody3, 'bell'),
      ];

  void _next() {
    if (_page < 2) {
      setState(() => _page++);
      return;
    }
    Navigator.of(context).pushReplacementNamed('/setup');
  }

  void _skip() {
    Navigator.of(context).pushReplacementNamed('/signup');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    final pages = _pages(l10n);
    final (title, body, icon) = pages[_page];
    return Scaffold(
      key: const Key('sg-welcome-scaffold'),
      backgroundColor: sg.bg,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(SgTokens.space[5]),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: SgGhostButton(
                  key: const Key('sg-welcome-skip'),
                  label: l10n.welcomeSkip,
                  onPressed: _skip,
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      key: Key('sg-welcome-page-$_page'),
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        SgIcon(
                          icon,
                          size: SgTokens.space[8],
                          color: sg.accentInk,
                          semanticLabel: title,
                        ),
                        SizedBox(height: SgTokens.space[4]),
                        SgBidiText(
                          title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: sg.text,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        SizedBox(height: SgTokens.space[3]),
                        SgBidiText(
                          body,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(color: sg.text2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Semantics(
                label: l10n.welcomePageLabel('${_page + 1}', '3'),
                child: Row(
                  key: const Key('sg-welcome-dots'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    for (var index = 0; index < pages.length; index++)
                      Container(
                        width: index == _page
                            ? SgTokens.space[4]
                            : SgTokens.space[2],
                        height: SgTokens.space[2],
                        margin: EdgeInsets.symmetric(
                          horizontal: SgTokens.space[1] / 2,
                        ),
                        decoration: BoxDecoration(
                          color: index == _page ? sg.accentInk : sg.line,
                          borderRadius: BorderRadius.circular(
                            SgTokens.radius['bubble']!,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: SgTokens.space[4]),
              SgPrimaryButton(
                key: const Key('sg-welcome-primary'),
                label: _page < 2 ? l10n.welcomeNext : l10n.welcomeStart,
                icon: 'arrow-bend-up-right',
                onPressed: _next,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
