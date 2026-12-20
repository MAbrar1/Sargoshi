// @summary Golden test harness: renders any Sargoshi widget at standard widths, directions, themes and text scales, and registers golden matrices for later slices.
// SG:ENG-08 — golden harness at 360, 412, 600, 840 and 1280 dp in LTR and RTL with selectable text scale and theme.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';

/// The five standard widths for Sargoshi layout and golden checks.
const List<double> sgGoldenWidths = <double>[360, 412, 600, 840, 1280];

/// Both text directions for every harness run.
const List<bool> sgGoldenDirections = <bool>[false, true];

/// Key on the repaint boundary that golden files capture.
const Key sgGoldenRootKey = ValueKey<String>('sg-golden-root');

/// Default viewport height while the boundary captures the widget's full height.
const double sgGoldenViewportHeight = 800;

/// Builds a golden-ready widget tree for [child] at [width] in [themeId].
Widget sgGoldenHarness({
  required Widget child,
  required double width,
  String themeId = 'dusk',
  String accentId = 'dawn',
  bool rtl = false,
  double textScale = 1,
}) {
  final resolved = SgThemeData.resolve(themeId: themeId, accentId: accentId);
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: resolved.themeData,
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: app ?? const SizedBox.shrink(),
    ),
    home: Scaffold(
      backgroundColor: resolved.tokenTheme.bg,
      body: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Align(
            alignment: Alignment.topCenter,
            child: RepaintBoundary(
              key: sgGoldenRootKey,
              child: SizedBox(
                width: width,
                child: ColoredBox(color: resolved.tokenTheme.bg, child: child),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Pumps [child] through the golden harness with the requested viewport settings.
Future<void> pumpSgGolden(
  WidgetTester tester, {
  required Widget child,
  required double width,
  String themeId = 'dusk',
  String accentId = 'dawn',
  bool rtl = false,
  double textScale = 1,
  double viewportHeight = sgGoldenViewportHeight,
}) async {
  await tester.binding.setSurfaceSize(Size(width, viewportHeight));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    sgGoldenHarness(
      child: child,
      width: width,
      themeId: themeId,
      accentId: accentId,
      rtl: rtl,
      textScale: textScale,
    ),
  );
  await tester.pump();
}

/// Compares the harness boundary against [goldenPath].
Future<void> expectSgGolden(WidgetTester tester, String goldenPath) {
  return expectLater(
    find.byKey(sgGoldenRootKey),
    matchesGoldenFile(goldenPath),
  );
}

/// Registers a golden test for every combination of theme, width, direction and text scale.
void sgGoldenMatrix({
  required String name,
  required Widget Function(bool rtl) childBuilder,
  List<double> widths = sgGoldenWidths,
  List<bool> directions = sgGoldenDirections,
  List<String> themes = const <String>['dusk'],
  double textScale = 1,
  String goldenDirectory = 'goldens',
}) {
  for (final themeId in themes) {
    for (final width in widths) {
      for (final rtl in directions) {
        final direction = rtl ? 'rtl' : 'ltr';
        final scale = textScale == 1 ? '' : '_${(textScale * 100).round()}';
        final file =
            '$goldenDirectory/${name}_${themeId}_${width.toInt()}_$direction$scale.png';
        testWidgets(
          '$name golden $themeId ${width.toInt()}dp ${direction.toUpperCase()} ${(textScale * 100).round()}%',
          (tester) async {
            await pumpSgGolden(
              tester,
              child: childBuilder(rtl),
              width: width,
              themeId: themeId,
              rtl: rtl,
              textScale: textScale,
            );
            await expectSgGolden(tester, file);
          },
        );
      }
    }
  }
}
