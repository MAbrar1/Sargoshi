// @summary Root Sargoshi app widget: wires localisation, the theme engine and inherited tokens into the Flutter shell.
// SG:ENG-03 — app shell with generated design tokens.
// SG:ENG-04 — theme engine with animated inherited tokens, contrast guard and schedule hook.
// SG:PRF-01 — shell keeps startup and frame work minimal; budgets live in perf/budgets.json and tools/perf-gate.mjs.
// SG:ENG-07 — English and Urdu localisations, locale resolution and first-frame app title.
// SG:LOC-01 — the selected locale sets text direction for the whole app, including RTL Urdu.
// SG:STL-01 — app language choice is read from the persisted provider.
// SG:PRF-08 — every route page sits in an error boundary with retry and report actions.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/adaptive/sg_lite_ui.dart';
import '../core/l10n/sg_language.dart';
import '../core/theme/generated/sargoshi_tokens.g.dart';
import '../core/theme/sg_theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../shared/sg_error_boundary.dart';
import 'sg_shell.dart';

class SargoshiApp extends ConsumerStatefulWidget {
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
  ConsumerState<SargoshiApp> createState() => _SargoshiAppState();
}

class _SargoshiAppState extends ConsumerState<SargoshiApp>
    with WidgetsBindingObserver {
  late final SgThemeController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
  void didChangeLocales(List<Locale>? locales) {
    if (mounted) ref.invalidate(sgSystemLocaleProvider);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(sgResolvedLocaleProvider);
    return SgThemeScope(
      controller: _controller,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: locale,
        supportedLocales: SgLocalizations.supportedLocales,
        localizationsDelegates: SgLocalizations.localizationsDelegates,
        onGenerateTitle: (context) => SgLocalizations.of(context).appTitle,
        theme: SgThemeData.resolve(
          themeId: _controller.themeId,
          accentId: _controller.accentId,
        ).themeData,
        themeAnimationDuration: SgTokens.motion.standard,
        builder: (context, child) => SgThemeSurface(
          controller: _controller,
          child: SgLiteProfileBinder(child: child ?? const SizedBox.shrink()),
        ),
        home: Builder(
          builder: (context) {
            final l10n = SgLocalizations.of(context);
            return SgErrorBoundary(
              title: l10n.errorBoundaryTitle,
              message: l10n.errorBoundaryMessage,
              retryLabel: l10n.actionRetry,
              reportLabel: l10n.actionReport,
              child: const SgShell(),
            );
          },
        ),
      ),
    );
  }
}
