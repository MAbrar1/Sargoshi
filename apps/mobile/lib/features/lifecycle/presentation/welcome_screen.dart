// @summary Welcome screen SCR-001 at /welcome: three intro pages with Skip, Next, Back, Create account and Sign in actions for the first-run journey JNY-01.
// SG:SCR-001 — welcome screen with three pages and route actions.
// SG:JNY-01 — first run: install, welcome, permissions, sign-up, username choice, first contact.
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
  final PageController _pages = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    if (index < 0 || index > 2) return;
    setState(() => _index = index);
    _pages.animateToPage(
      index,
      duration: SgTokens.motion.standard,
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SgLocalizations.of(context);
    final sg = SgTheme.of(context);
    final pages = <({String title, String body, String icon})>[
      (title: l10n.welcomeTitle, body: l10n.welcomeBody, icon: 'shield-check'),
      (
        title: l10n.welcomePage2Title,
        body: l10n.welcomePage2Body,
        icon: 'lock-key',
      ),
      (
        title: l10n.welcomePage3Title,
        body: l10n.welcomePage3Body,
        icon: 'hard-drives',
      ),
    ];
    final last = _index == 2;
    return Scaffold(
      key: const Key('sg-welcome-scaffold'),
      backgroundColor: sg.bg,
      appBar: AppBar(
        backgroundColor: sg.bg,
        foregroundColor: sg.text,
        actions: <Widget>[
          TextButton(
            key: const Key('sg-welcome-skip'),
            onPressed: () => Navigator.of(context).pushReplacementNamed('/signup'),
            child: Text(l10n.welcomeSkip),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Expanded(
              child: PageView.builder(
                key: const Key('sg-welcome-pages'),
                controller: _pages,
                itemCount: pages.length,
                onPageChanged: (value) => setState(() => _index = value),
                itemBuilder: (context, index) {
                  final page = pages[index];
                  return Padding(
                    key: Key('sg-welcome-page-$index'),
                    padding: EdgeInsets.all(SgTokens.space[5]),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Semantics(
                          label: page.title,
                          child: SgIcon(page.icon, color: sg.accentInk),
                        ),
                        SizedBox(height: SgTokens.space[4]),
                        SgBidiText(
                          page.title,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(color: sg.text),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: SgTokens.space[3]),
                        SgBidiText(
                          page.body,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: sg.text2),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: EdgeInsets.all(SgTokens.space[4]),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      for (var i = 0; i < 3; i++)
                        Container(
                          key: Key('sg-welcome-dot-$i'),
                          margin: EdgeInsets.symmetric(
                            horizontal: SgTokens.space[1],
                          ),
                          width: i == _index ? 20 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == _index ? sg.accentInk : sg.line,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: SgTokens.space[4]),
                  if (last) ...<Widget>[
                    SgPrimaryButton(
                      key: const Key('sg-welcome-create'),
                      label: l10n.welcomeCreateAccount,
                      icon: 'user-circle',
                      onPressed: () =>
                          Navigator.of(context).pushReplacementNamed('/signup'),
                    ),
                    SizedBox(height: SgTokens.space[2]),
                    SgTonalButton(
                      key: const Key('sg-welcome-signin'),
                      label: l10n.welcomeSignIn,
                      icon: 'key',
                      onPressed: () => Navigator.of(
                        context,
                      ).pushReplacementNamed('/signin/recovery'),
                    ),
                  ] else ...<Widget>[
                    SgPrimaryButton(
                      key: const Key('sg-welcome-next'),
                      label: l10n.welcomeNext,
                      icon: 'arrow-bend-up-right',
                      onPressed: () => _goTo(_index + 1),
                    ),
                    if (_index > 0) ...<Widget>[
                      SizedBox(height: SgTokens.space[2]),
                      SgGhostButton(
                        key: const Key('sg-welcome-back'),
                        label: l10n.welcomeBack,
                        onPressed: () => _goTo(_index - 1),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
