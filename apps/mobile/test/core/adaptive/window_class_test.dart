// @summary Tests for window classes, token thresholds and the adaptive layout spec per class.
// SG:ENG-06
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/core/adaptive/sg_window_class.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';

void main() {
  test('window classes follow the generated token thresholds', () {
    expect(windowClassForWidth(360), SgWindowClass.compact);
    expect(windowClassForWidth(412), SgWindowClass.compact);
    expect(windowClassForWidth(599.9), SgWindowClass.compact);
    expect(
      windowClassForWidth(SgTokens.windowClasses['medium']!),
      SgWindowClass.medium,
    );
    expect(windowClassForWidth(839), SgWindowClass.medium);
    expect(
      windowClassForWidth(SgTokens.windowClasses['expanded']!),
      SgWindowClass.expanded,
    );
    expect(windowClassForWidth(1199), SgWindowClass.expanded);
    expect(
      windowClassForWidth(SgTokens.windowClasses['large']!),
      SgWindowClass.large,
    );
    expect(windowClassForWidth(1599), SgWindowClass.large);
    expect(
      windowClassForWidth(SgTokens.windowClasses['extraLarge']!),
      SgWindowClass.extraLarge,
    );
    expect(windowClassForWidth(1280), SgWindowClass.large);
  });

  test('invalid widths are rejected instead of guessed', () {
    expect(() => windowClassForWidth(-1), throwsArgumentError);
    expect(() => windowClassForWidth(double.nan), throwsArgumentError);
    expect(() => windowClassForWidth(double.infinity), throwsArgumentError);
  });

  test(
    'each window class has the blueprint pane, navigation and grid spec',
    () {
      final compact = SgAdaptiveSpec.of(SgWindowClass.compact);
      expect(compact.columns, 4);
      expect(compact.paneCount, 1);
      expect(compact.navigation, SgNavigationStyle.bottomBar);
      expect(compact.margin, SgTokens.space[4]);
      expect(compact.gutter, SgTokens.space[2]);
      expect(compact.maxContentWidth, isNull);

      final medium = SgAdaptiveSpec.of(SgWindowClass.medium);
      expect(medium.columns, 8);
      expect(medium.paneCount, 2);
      expect(medium.navigation, SgNavigationStyle.rail);
      expect(medium.listPaneWidth, 340);
      expect(medium.railWidth, 72);
      expect(medium.infoPaneWidth, isNull);

      final expanded = SgAdaptiveSpec.of(SgWindowClass.expanded);
      expect(expanded.columns, 12);
      expect(expanded.paneCount, 3);
      expect(expanded.navigation, SgNavigationStyle.rail);
      expect(expanded.infoPaneWidth, 320);
      expect(expanded.maxContentWidth, 560);
      expect(expanded.margin, SgTokens.space[7]);

      final large = SgAdaptiveSpec.of(SgWindowClass.large);
      expect(large.navigation, SgNavigationStyle.expandableRail);
      expect(large.margin, SgTokens.space[8]);
      expect(large.gutter, SgTokens.space[6]);

      final extraLarge = SgAdaptiveSpec.of(SgWindowClass.extraLarge);
      expect(extraLarge.navigation, SgNavigationStyle.expandableRail);
      expect(extraLarge.contentCentered, isTrue);
      expect(extraLarge.margin, SgTokens.space[9]);
    },
  );
}
