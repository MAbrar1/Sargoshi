// @summary Tests for the generated icon table, SgIcon styles, RTL mirroring and accessibility labels.
// SG:ENG-05
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';
import 'package:sargoshi/shared/generated/sargoshi_icons.g.dart';
import 'package:sargoshi/shared/sg_icon.dart';

Widget wrap(Widget child, {TextDirection direction = TextDirection.ltr}) {
  final theme = SgThemeData.resolve(themeId: 'dusk', accentId: 'dawn').themeData;
  return MaterialApp(
    theme: theme,
    home: Directionality(
      textDirection: direction,
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  test('the generated icon table has all 96 unique spec icons', () {
    expect(SgIcons.count, 96);
    expect(SgIcons.byName.length, 96);
    for (final entry in SgIcons.byName.values) {
      expect(entry.function.trim(), isNotEmpty);
      expect(entry.regular.codePoint, greaterThan(0));
      expect(entry.fill.codePoint, greaterThan(0));
      expect(entry.duotone.codePoint, greaterThan(0));
      expect(entry.regular.matchTextDirection, isFalse, reason: 'SgIcon mirrors only the listed directional icons');
      expect(entry.duotoneSecondary.codePoint, greaterThan(0));
    }
    for (final name in ['paper-plane-tilt', 'arrow-bend-up-left', 'arrow-bend-up-right', 'export']) {
      expect(SgIcons.mirrored, contains(name));
      expect(SgIcons.byName, contains(name));
    }
    expect(SgIcons.mirrored.length, 4);
  });

  testWidgets('every icon name resolves to an icon widget', (tester) async {
    for (final name in SgIcons.byName.keys) {
      await tester.pumpWidget(wrap(SgIcon(name)));
      expect(tester.takeException(), isNull, reason: name);
      expect(find.byType(Icon), findsOneWidget, reason: name);
    }
  });

  testWidgets('unknown icon name is rejected instead of falling back', (tester) async {
    await tester.pumpWidget(wrap(const SgIcon('not-in-the-table')));
    expect(tester.takeException(), isA<ArgumentError>());
  });

  testWidgets('active icons use the Phosphor Fill data and regular rest uses Regular', (tester) async {
    final entry = SgIcons.byName['gear']!;
    await tester.pumpWidget(wrap(const SgIcon('gear')));
    expect(tester.widget<Icon>(find.byType(Icon)).icon!.codePoint, entry.regular.codePoint);

    await tester.pumpWidget(wrap(const SgIcon('gear', active: true)));
    expect(tester.widget<Icon>(find.byType(Icon)).icon!.codePoint, entry.fill.codePoint);
  });

  testWidgets('only mirrored icons flip in right-to-left direction', (tester) async {
    final flip = Matrix4.diagonal3Values(-1, 1, 1);

    await tester.pumpWidget(wrap(const SgIcon('paper-plane-tilt'), direction: TextDirection.rtl));
    final mirrored = tester.widget<Transform>(
      find.descendant(of: find.byType(SgIcon), matching: find.byType(Transform)),
    );
    expect(mirrored.transform.storage, flip.storage);

    await tester.pumpWidget(wrap(const SgIcon('gear'), direction: TextDirection.rtl));
    expect(find.descendant(of: find.byType(SgIcon), matching: find.byType(Transform)), findsNothing);

    await tester.pumpWidget(wrap(const SgIcon('paper-plane-tilt')));
    expect(find.descendant(of: find.byType(SgIcon), matching: find.byType(Transform)), findsNothing);
  });

  testWidgets('icon size, colour token and screen-reader label are applied', (tester) async {
    final theme = SgThemeData.resolve(themeId: 'dusk', accentId: 'dawn').tokenTheme;
    await tester.pumpWidget(wrap(const SgIcon('gear', semanticLabel: 'Settings')));
    final icon = tester.widget<Icon>(find.byType(Icon));
    expect(icon.size, 24);
    expect(icon.color, theme.text);
    expect(icon.semanticLabel, 'Settings');
  });

  testWidgets('duotone is limited to 64 to 96 dp empty-state art', (tester) async {
    await tester.pumpWidget(wrap(const SgIcon('gear', style: SgIconStyle.duotone, size: 64)));
    expect(tester.takeException(), isNull);
    expect(find.byType(Opacity), findsOneWidget);

    await tester.pumpWidget(wrap(const SgIcon('gear', style: SgIconStyle.duotone, size: 48)));
    expect(tester.takeException(), isA<ArgumentError>());
  });
}
