// @summary Root Sargoshi app widget: wires the theme engine and inherited tokens into the Flutter shell.
// SG:ENG-03 — app shell with generated design tokens.
// SG:ENG-04 — theme engine with animated inherited tokens, contrast guard and schedule hook.
// SG:PRF-01 — shell keeps startup and frame work minimal; budgets live in perf/budgets.json and tools/perf-gate.mjs.
import 'package:material_ui/material_ui.dart';

import '../core/adaptive/sg_lite_ui.dart';
import '../core/theme/generated/sargoshi_tokens.g.dart';
import '../core/theme/sg_theme.dart';
import 'sg_shell.dart';

class SargoshiApp extends StatefulWidget {
  const SargoshiApp({
    super.key,
    this.themeId = 'dusk',
    this.accentId = 'dawn',
    this.controller,
  });

  final String themeId;
  final String accentId;
  final SgThemeController? controller;

  @override
  State<SargoshiApp> createState() => _SargoshiAppState();
}

class _SargoshiAppState extends State<SargoshiApp> {
  late final SgThemeController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        SgThemeController(themeId: widget.themeId, accentId: widget.accentId);
  }

  @override
  void didUpdateWidget(covariant SargoshiApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller == null &&
        _ownsController &&
        (oldWidget.themeId != widget.themeId ||
            oldWidget.accentId != widget.accentId)) {
      _controller.select(themeId: widget.themeId, accentId: widget.accentId);
    }
  }

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SgThemeScope(
      controller: _controller,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: SgThemeData.resolve(
          themeId: _controller.themeId,
          accentId: _controller.accentId,
        ).themeData,
        themeAnimationDuration: SgTokens.motion.standard,
        builder: (context, child) => SgThemeSurface(
          controller: _controller,
          child: SgLiteProfileBinder(child: child ?? const SizedBox.shrink()),
        ),
        home: const SgShell(),
      ),
    );
  }
}
