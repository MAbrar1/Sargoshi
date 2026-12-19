// @summary Theme engine: resolves 11 surface themes x 12 accents into ThemeData, inherited tokens and animated switching.
// SG:ENG-04 — ThemeData factory per theme and accent, dynamic colour mapping, high-contrast themes and schedule hook.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../adaptive/sg_lite_ui.dart';
import 'generated/sargoshi_tokens.g.dart';
import 'sg_contrast.dart';

/// A theme surface + accent pair.
class SgThemeSelection {
  const SgThemeSelection({required this.themeId, required this.accentId});

  final String themeId;
  final String accentId;

  @override
  bool operator ==(Object other) =>
      other is SgThemeSelection &&
      other.themeId == themeId &&
      other.accentId == accentId;

  @override
  int get hashCode => Object.hash(themeId, accentId);
}

/// Hook used by the later theme schedule feature (SET-23): return a selection for [now], or null to keep the current one.
typedef SgThemeScheduleHook = SgThemeSelection? Function(DateTime now);

/// Inherited token values in the same names as design-tokens.json. AnimatedTheme lerps them over 200 ms.
class SgTokenTheme extends ThemeExtension<SgTokenTheme> {
  const SgTokenTheme({
    required this.themeId,
    required this.accentId,
    required this.tokens,
    required this.accent,
    required this.accentFill,
    required this.accentInk,
    required this.accentCorrected,
    this.guardMessage,
  });

  final String themeId;
  final String accentId;
  final SgThemeTokens tokens;
  final SgAccentTokens accent;
  final Color accentFill;
  final Color accentInk;
  final bool accentCorrected;
  final String? guardMessage;

  bool get isHighContrast => themeId.startsWith('hc-');

  Color get bg => tokens.bg;
  Color get s1 => tokens.s1;
  Color get s2 => tokens.s2;
  Color get s3 => tokens.s3;
  Color get line => tokens.line;
  Color get outline => tokens.outline;
  Color get text => tokens.text;
  Color get text2 => tokens.text2;
  Color get bubbleIn => tokens.bubbleIn;
  Color get onBubbleIn => tokens.onBubbleIn;
  Color get scrim => tokens.scrim;
  Color get success => tokens.success;
  Color get warning => tokens.warning;
  Color get danger => tokens.danger;
  Color get info => tokens.info;
  Color get vault => tokens.vault;
  Color get vaultInk => tokens.vaultInk;
  Color get onVault => tokens.onVault;

  @override
  SgTokenTheme copyWith({
    String? themeId,
    String? accentId,
    SgThemeTokens? tokens,
    SgAccentTokens? accent,
    Color? accentFill,
    Color? accentInk,
    bool? accentCorrected,
    String? guardMessage,
  }) {
    return SgTokenTheme(
      themeId: themeId ?? this.themeId,
      accentId: accentId ?? this.accentId,
      tokens: tokens ?? this.tokens,
      accent: accent ?? this.accent,
      accentFill: accentFill ?? this.accentFill,
      accentInk: accentInk ?? this.accentInk,
      accentCorrected: accentCorrected ?? this.accentCorrected,
      guardMessage: guardMessage ?? this.guardMessage,
    );
  }

  @override
  SgTokenTheme lerp(ThemeExtension<SgTokenTheme>? other, double t) {
    if (other is! SgTokenTheme) return this;
    final a = tokens;
    final b = other.tokens;
    final lerpedTokens = SgThemeTokens(
      id: t < 0.5 ? a.id : b.id,
      name: t < 0.5 ? a.name : b.name,
      scheme: t < 0.5 ? a.scheme : b.scheme,
      bg: Color.lerp(a.bg, b.bg, t)!,
      s1: Color.lerp(a.s1, b.s1, t)!,
      s2: Color.lerp(a.s2, b.s2, t)!,
      s3: Color.lerp(a.s3, b.s3, t)!,
      line: Color.lerp(a.line, b.line, t)!,
      outline: Color.lerp(a.outline, b.outline, t)!,
      text: Color.lerp(a.text, b.text, t)!,
      text2: Color.lerp(a.text2, b.text2, t)!,
      bubbleIn: Color.lerp(a.bubbleIn, b.bubbleIn, t)!,
      onBubbleIn: Color.lerp(a.onBubbleIn, b.onBubbleIn, t)!,
      scrim: Color.lerp(a.scrim, b.scrim, t)!,
      success: Color.lerp(a.success, b.success, t)!,
      warning: Color.lerp(a.warning, b.warning, t)!,
      danger: Color.lerp(a.danger, b.danger, t)!,
      info: Color.lerp(a.info, b.info, t)!,
      vault: Color.lerp(a.vault, b.vault, t)!,
      vaultInk: Color.lerp(a.vaultInk, b.vaultInk, t)!,
      onVault: Color.lerp(a.onVault, b.onVault, t)!,
    );
    return SgTokenTheme(
      themeId: t < 0.5 ? themeId : other.themeId,
      accentId: t < 0.5 ? accentId : other.accentId,
      tokens: lerpedTokens,
      accent: t < 0.5 ? accent : other.accent,
      accentFill: Color.lerp(accentFill, other.accentFill, t)!,
      accentInk: Color.lerp(accentInk, other.accentInk, t)!,
      accentCorrected: t < 0.5 ? accentCorrected : other.accentCorrected,
      guardMessage: t < 0.5 ? guardMessage : other.guardMessage,
    );
  }
}

/// Resolved tokens plus the Material ThemeData built only from those tokens.
class SgResolvedTheme {
  const SgResolvedTheme({
    required this.themeId,
    required this.accentId,
    required this.tokens,
    required this.accent,
    required this.accentFill,
    required this.accentInk,
    required this.accentCorrected,
    required this.guardMessage,
    required this.tokenTheme,
    required this.themeData,
  });

  final String themeId;
  final String accentId;
  final SgThemeTokens tokens;
  final SgAccentTokens accent;
  final Color accentFill;
  final Color accentInk;
  final bool accentCorrected;
  final String? guardMessage;
  final SgTokenTheme tokenTheme;
  final ThemeData themeData;
}

abstract final class SgThemeData {
  static SgResolvedTheme resolve({
    required String themeId,
    required String accentId,
    Color? dynamicAccent,
  }) {
    final tokens = SgTokens.themes[themeId];
    if (tokens == null) {
      throw ArgumentError.value(
        themeId,
        'themeId',
        'Unknown design token theme',
      );
    }
    final accent = SgTokens.accents[accentId];
    if (accent == null) {
      throw ArgumentError.value(
        accentId,
        'accentId',
        'Unknown design token accent',
      );
    }

    Color accentInk;
    Color accentFill;
    var corrected = false;
    String? guardMessage;
    if (dynamicAccent == null) {
      accentInk = accent.byTheme[themeId] ?? accent.fill;
      accentFill = accent.fill;
      final issues = SgThemeGuard.validate(
        tokens: tokens,
        accent: accent,
        accentInk: accentInk,
        accentFill: accentFill,
      );
      if (issues.isNotEmpty) {
        throw SgContrastException(
          'Theme $themeId with accent $accentId fails contrast: ${issues.first.message}',
        );
      }
    } else {
      final guardedInk = SgThemeGuard.ensureAccentInk(
        tokens: tokens,
        candidate: dynamicAccent,
      );
      final guardedFill = SgThemeGuard.ensureAccentFill(
        accent: accent,
        tokens: tokens,
        candidate: dynamicAccent,
      );
      corrected =
          guardedInk.toARGB32() != dynamicAccent.toARGB32() ||
          guardedFill.toARGB32() != dynamicAccent.toARGB32();
      accentInk = guardedInk;
      accentFill = guardedFill;
      guardMessage = corrected
          ? 'Contrast guard corrected the dynamic accent to reach 4.5:1 on this theme.'
          : null;
    }

    final tokenTheme = SgTokenTheme(
      themeId: themeId,
      accentId: accentId,
      tokens: tokens,
      accent: accent,
      accentFill: accentFill,
      accentInk: accentInk,
      accentCorrected: corrected,
      guardMessage: guardMessage,
    );
    final brightness = tokens.scheme == 'dark'
        ? Brightness.dark
        : Brightness.light;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: accentFill,
      onPrimary: tokens.onVault,
      primaryContainer: tokens.s2,
      onPrimaryContainer: tokens.text,
      secondary: accentInk,
      onSecondary: tokens.bg,
      secondaryContainer: tokens.s2,
      onSecondaryContainer: tokens.text,
      tertiary: tokens.vault,
      onTertiary: tokens.onVault,
      tertiaryContainer: tokens.s2,
      onTertiaryContainer: tokens.text,
      error: tokens.danger,
      onError: tokens.bg,
      errorContainer: tokens.s2,
      onErrorContainer: tokens.text,
      surface: tokens.bg,
      onSurface: tokens.text,
      onSurfaceVariant: tokens.text2,
      surfaceDim: tokens.bg,
      surfaceBright: tokens.s3,
      surfaceContainerLowest: tokens.bg,
      surfaceContainerLow: tokens.s1,
      surfaceContainer: tokens.s1,
      surfaceContainerHigh: tokens.s2,
      surfaceContainerHighest: tokens.s3,
      outline: tokens.outline,
      outlineVariant: tokens.line,
      shadow: tokens.scrim,
      scrim: tokens.scrim,
      inverseSurface: tokens.text,
      onInverseSurface: tokens.bg,
      inversePrimary: accentInk,
      surfaceTint: tokens.bg,
    );

    TextStyle styleOf(String role) {
      final type = SgTokens.type[role];
      if (type == null) {
        throw ArgumentError.value(role, 'role', 'Unknown type role');
      }
      return TextStyle(
        fontFamily: type.fontFamily,
        fontWeight: FontWeight.values[(type.fontWeight ~/ 100) - 1],
        fontSize: type.fontSize,
        height: type.lineHeight / type.fontSize,
        color: tokens.text,
      );
    }

    final textTheme = TextTheme(
      displayLarge: styleOf('displayL'),
      displayMedium: styleOf('display'),
      displaySmall: styleOf('headline'),
      headlineLarge: styleOf('headline'),
      headlineMedium: styleOf('headline'),
      headlineSmall: styleOf('title'),
      titleLarge: styleOf('title'),
      titleMedium: styleOf('titleS'),
      titleSmall: styleOf('titleS'),
      bodyLarge: styleOf('bodyL'),
      bodyMedium: styleOf('body'),
      bodySmall: styleOf('caption'),
      labelLarge: styleOf('label'),
      labelMedium: styleOf('label'),
      labelSmall: styleOf('caption'),
    );

    final data = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: tokens.bg,
      canvasColor: tokens.bg,
      dividerColor: tokens.line,
      disabledColor: tokens.text2,
      textTheme: textTheme,
      extensions: [tokenTheme],
    );

    return SgResolvedTheme(
      themeId: themeId,
      accentId: accentId,
      tokens: tokens,
      accent: accent,
      accentFill: accentFill,
      accentInk: accentInk,
      accentCorrected: corrected,
      guardMessage: guardMessage,
      tokenTheme: tokenTheme,
      themeData: data,
    );
  }
}

/// Reads the inherited tokens for the nearest AnimatedTheme.
abstract final class SgTheme {
  static SgTokenTheme of(BuildContext context) {
    final tokens = Theme.of(context).extension<SgTokenTheme>();
    if (tokens == null) {
      throw FlutterError('SgTokenTheme is not available above this context.');
    }
    return tokens;
  }
}

/// Holds the active surface theme and accent. Notifies only theme dependents.
class SgThemeController extends ChangeNotifier {
  SgThemeController({String themeId = 'dusk', String accentId = 'dawn'}) {
    _themeId = _requireTheme(themeId);
    _accentId = _requireAccent(accentId);
  }

  late String _themeId;
  late String _accentId;

  String get themeId => _themeId;
  String get accentId => _accentId;
  SgThemeSelection get selection =>
      SgThemeSelection(themeId: _themeId, accentId: _accentId);

  static String _requireTheme(String id) {
    if (!SgTokens.themes.containsKey(id)) {
      throw ArgumentError.value(id, 'themeId', 'Unknown design token theme');
    }
    return id;
  }

  static String _requireAccent(String id) {
    if (!SgTokens.accents.containsKey(id)) {
      throw ArgumentError.value(id, 'accentId', 'Unknown design token accent');
    }
    return id;
  }

  void setTheme(String themeId) {
    final next = _requireTheme(themeId);
    if (next == _themeId) return;
    _themeId = next;
    notifyListeners();
  }

  void setAccent(String accentId) {
    final next = _requireAccent(accentId);
    if (next == _accentId) return;
    _accentId = next;
    notifyListeners();
  }

  void select({String? themeId, String? accentId}) {
    final nextTheme = themeId == null ? _themeId : _requireTheme(themeId);
    final nextAccent = accentId == null ? _accentId : _requireAccent(accentId);
    if (nextTheme == _themeId && nextAccent == _accentId) return;
    _themeId = nextTheme;
    _accentId = nextAccent;
    notifyListeners();
  }

  /// Schedule hook (SET-23): applies the hook's selection for [now] when it returns one.
  bool applySchedule(SgThemeScheduleHook hook, DateTime now) {
    final next = hook(now);
    if (next == null) return false;
    final nextTheme = _requireTheme(next.themeId);
    final nextAccent = _requireAccent(next.accentId);
    if (nextTheme == _themeId && nextAccent == _accentId) return false;
    _themeId = nextTheme;
    _accentId = nextAccent;
    notifyListeners();
    return true;
  }
}

/// Makes the theme controller available to descendant controls without rebuilding the app root.
class SgThemeScope extends InheritedNotifier<SgThemeController> {
  const SgThemeScope({
    super.key,
    required SgThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  static SgThemeController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SgThemeScope>();
    final controller = scope?.notifier;
    if (controller == null) {
      throw FlutterError('SgThemeScope is not available above this context.');
    }
    return controller;
  }
}

/// Animates token changes over the normal 200 ms token duration or the 150 ms Lite UI duration, and keeps non-theme subtrees from rebuilding.
class SgThemeSurface extends ConsumerWidget {
  const SgThemeSurface({
    super.key,
    required this.controller,
    required this.child,
  });

  final SgThemeController controller;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final duration = ref.watch(sgLiteUiProfileProvider).transitionDuration;
    return ListenableBuilder(
      listenable: controller,
      child: child,
      builder: (context, child) {
        final resolved = SgThemeData.resolve(
          themeId: controller.themeId,
          accentId: controller.accentId,
        );
        return AnimatedTheme(
          key: const ValueKey('sg-theme-animation'),
          data: resolved.themeData,
          duration: duration,
          curve: Curves.easeOut,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
