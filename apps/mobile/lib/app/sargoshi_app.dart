// @summary Root Sargoshi app widget: wires generated design tokens into the Flutter shell.
// SG:ENG-03 — app shell with generated design tokens.
// SG:PRF-01 — shell keeps startup and frame work minimal; budgets live in perf/budgets.json and tools/perf-gate.mjs.
import 'package:material_ui/material_ui.dart';

import '../core/theme/generated/sargoshi_tokens.g.dart';
import 'sg_shell.dart';

class SargoshiApp extends StatelessWidget {
  const SargoshiApp({super.key, this.themeId = 'dusk', this.accentId = 'dawn'});

  final String themeId;
  final String accentId;

  @override
  Widget build(BuildContext context) {
    final theme = SgTokens.themes[themeId];
    final accent = SgTokens.accents[accentId];
    if (theme == null) {
      throw ArgumentError.value(themeId, 'themeId', 'Unknown design token theme');
    }
    if (accent == null) {
      throw ArgumentError.value(accentId, 'accentId', 'Unknown design token accent');
    }
    final brightness = theme.scheme == 'dark' ? Brightness.dark : Brightness.light;
    final accentColor = accent.byTheme[themeId] ?? accent.fill;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: brightness,
        scaffoldBackgroundColor: theme.bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: accentColor,
          brightness: brightness,
        ).copyWith(
          surface: theme.bg,
          onSurface: theme.text,
          error: theme.danger,
        ),
      ),
      home: SgShell(theme: theme, accentColor: accentColor),
    );
  }
}
