// @summary Window classes from the design tokens and the layout spec for each class: navigation, panes, grid, margins and readable widths.
// SG:ENG-06 — five window classes (compact, medium, expanded, large, extra-large) drive panes, rail and widths.
import '../theme/generated/sargoshi_tokens.g.dart';

enum SgWindowClass { compact, medium, expanded, large, extraLarge }

enum SgNavigationStyle { bottomBar, rail, expandableRail }

/// Maps a window width in logical pixels to its window class using the generated token thresholds.
SgWindowClass windowClassForWidth(double width) {
  if (!width.isFinite || width < 0) {
    throw ArgumentError.value(
      width,
      'width',
      'Window width must be a finite non-negative number',
    );
  }
  final thresholds = SgTokens.windowClasses;
  if (width >= thresholds['extraLarge']!) return SgWindowClass.extraLarge;
  if (width >= thresholds['large']!) return SgWindowClass.large;
  if (width >= thresholds['expanded']!) return SgWindowClass.expanded;
  if (width >= thresholds['medium']!) return SgWindowClass.medium;
  return SgWindowClass.compact;
}

/// Blueprint 6.11 layout values for one window class. Spacing uses the token scale; pane widths come from the blueprint.
class SgAdaptiveSpec {
  const SgAdaptiveSpec({
    required this.windowClass,
    required this.columns,
    required this.margin,
    required this.gutter,
    required this.navigation,
    required this.paneCount,
    required this.listPaneWidth,
    required this.infoPaneWidth,
    required this.railWidth,
    required this.maxContentWidth,
    required this.contentCentered,
  });

  final SgWindowClass windowClass;
  final int columns;
  final double margin;
  final double gutter;
  final SgNavigationStyle navigation;
  final int paneCount;
  final double? listPaneWidth;
  final double? infoPaneWidth;
  final double? railWidth;
  final double? maxContentWidth;
  final bool contentCentered;

  static const double rail = 72;
  static const double list = 340;
  static const double inspector = 320;
  static const double chatReadable = 560;

  static SgAdaptiveSpec of(SgWindowClass windowClass) {
    final space = SgTokens.space;
    return switch (windowClass) {
      SgWindowClass.compact => SgAdaptiveSpec(
        windowClass: windowClass,
        columns: 4,
        margin: space[4],
        gutter: space[2],
        navigation: SgNavigationStyle.bottomBar,
        paneCount: 1,
        listPaneWidth: null,
        infoPaneWidth: null,
        railWidth: null,
        maxContentWidth: null,
        contentCentered: false,
      ),
      SgWindowClass.medium => SgAdaptiveSpec(
        windowClass: windowClass,
        columns: 8,
        margin: space[6],
        gutter: space[4],
        navigation: SgNavigationStyle.rail,
        paneCount: 2,
        listPaneWidth: list,
        infoPaneWidth: null,
        railWidth: rail,
        maxContentWidth: null,
        contentCentered: false,
      ),
      SgWindowClass.expanded => SgAdaptiveSpec(
        windowClass: windowClass,
        columns: 12,
        margin: space[7],
        gutter: space[4],
        navigation: SgNavigationStyle.rail,
        paneCount: 3,
        listPaneWidth: list,
        infoPaneWidth: inspector,
        railWidth: rail,
        maxContentWidth: chatReadable,
        contentCentered: false,
      ),
      SgWindowClass.large => SgAdaptiveSpec(
        windowClass: windowClass,
        columns: 12,
        margin: space[8],
        gutter: space[6],
        navigation: SgNavigationStyle.expandableRail,
        paneCount: 3,
        listPaneWidth: list,
        infoPaneWidth: inspector,
        railWidth: rail,
        maxContentWidth: chatReadable,
        contentCentered: false,
      ),
      SgWindowClass.extraLarge => SgAdaptiveSpec(
        windowClass: windowClass,
        columns: 12,
        margin: space[9],
        gutter: space[6],
        navigation: SgNavigationStyle.expandableRail,
        paneCount: 3,
        listPaneWidth: list,
        infoPaneWidth: inspector,
        railWidth: rail,
        maxContentWidth: chatReadable,
        contentCentered: true,
      ),
    };
  }
}
