// @summary Widget tests for SgPaneScaffold: pane sets per window class, RTL rail, 200% text reflow and foldable postures.
// SG:ENG-06
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/adaptive/sg_pane_scaffold.dart';
import 'package:sargoshi/core/adaptive/sg_posture.dart';
import 'package:sargoshi/core/adaptive/sg_window_class.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';
import 'package:sargoshi/shared/sg_icon.dart';

import '../../support/sg_test_support.dart';

Widget paneHarness({
  required Widget child,
  String themeId = 'dusk',
  Size size = const Size(840, 640),
  List<DisplayFeature> features = const [],
  double textScale = 1.0,
  bool rtl = false,
}) {
  final controller = SgThemeController(themeId: themeId);
  addTearDown(controller.dispose);
  final resolved = SgThemeData.resolve(themeId: themeId, accentId: 'dawn');
  return sgTestScope(
    child: SgThemeScope(
      controller: controller,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: resolved.themeData,
        home: Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: MediaQuery(
            data: MediaQueryData(
              size: size,
              displayFeatures: features,
              textScaler: TextScaler.linear(textScale),
            ),
            child: child,
          ),
        ),
      ),
    ),
  );
}

Widget paneBody(String label, String icon) {
  return Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SgIcon(icon, size: 24),
        const SizedBox(height: 8),
        Text(label),
      ],
    ),
  );
}

SgPaneScaffold scaffold() {
  return SgPaneScaffold(
    list: paneBody('Chats', 'chat-circle-dots'),
    detail: paneBody('Conversation', 'user-circle'),
    info: paneBody('Info', 'gear'),
    navigation: const SizedBox(key: Key('sg-test-nav'), width: 72),
  );
}

void main() {
  test('layout resolution matches window classes and text scale', () {
    expect(
      SgPaneScaffold.resolveLayout(
        windowClass: SgWindowClass.compact,
        posture: SgFoldPosture.flat,
        hasDetail: true,
        hasInfo: true,
        textScale: 1,
      ),
      SgPaneLayoutMode.single,
    );
    expect(
      SgPaneScaffold.resolveLayout(
        windowClass: SgWindowClass.medium,
        posture: SgFoldPosture.flat,
        hasDetail: true,
        hasInfo: true,
        textScale: 1,
      ),
      SgPaneLayoutMode.twoPane,
    );
    expect(
      SgPaneScaffold.resolveLayout(
        windowClass: SgWindowClass.expanded,
        posture: SgFoldPosture.flat,
        hasDetail: true,
        hasInfo: true,
        textScale: 1,
      ),
      SgPaneLayoutMode.threePane,
    );
    expect(
      SgPaneScaffold.resolveLayout(
        windowClass: SgWindowClass.extraLarge,
        posture: SgFoldPosture.flat,
        hasDetail: true,
        hasInfo: false,
        textScale: 1,
      ),
      SgPaneLayoutMode.twoPane,
    );
    expect(
      SgPaneScaffold.resolveLayout(
        windowClass: SgWindowClass.expanded,
        posture: SgFoldPosture.flat,
        hasDetail: true,
        hasInfo: true,
        textScale: 2,
      ),
      SgPaneLayoutMode.single,
    );
    expect(
      SgPaneScaffold.resolveLayout(
        windowClass: SgWindowClass.expanded,
        posture: SgFoldPosture.tabletop,
        hasDetail: true,
        hasInfo: true,
        textScale: 1,
      ),
      SgPaneLayoutMode.tabletopSplit,
    );
  });

  testWidgets('compact width shows one pane and bottom navigation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      paneHarness(child: scaffold(), size: const Size(360, 640)),
    );

    expect(find.byKey(const Key('sg-pane-list')), findsOneWidget);
    expect(find.byKey(const Key('sg-pane-detail')), findsNothing);
    expect(find.byKey(const Key('sg-pane-info')), findsNothing);
    expect(find.byKey(const Key('sg-nav-rail')), findsNothing);
    expect(find.byKey(const Key('sg-test-nav')), findsOneWidget);
  });

  testWidgets('medium shows list and detail with a 72 dp rail', (tester) async {
    tester.view.physicalSize = const Size(600, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      paneHarness(child: scaffold(), size: const Size(600, 640)),
    );

    expect(find.byKey(const Key('sg-pane-list')), findsOneWidget);
    expect(find.byKey(const Key('sg-pane-detail')), findsOneWidget);
    expect(find.byKey(const Key('sg-pane-info')), findsNothing);
    expect(tester.getSize(find.byKey(const Key('sg-nav-rail'))).width, 72);
    expect(find.byKey(const Key('sg-test-nav')), findsOneWidget);
  });

  testWidgets('expanded and wider windows show list, detail and info panes', (
    tester,
  ) async {
    for (final width in [840.0, 1280.0, 1600.0]) {
      tester.view.physicalSize = Size(width, 720);
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(
        paneHarness(child: scaffold(), size: Size(width, 720)),
      );
      expect(find.byKey(const Key('sg-pane-list')), findsOneWidget);
      expect(find.byKey(const Key('sg-pane-detail')), findsOneWidget);
      expect(find.byKey(const Key('sg-pane-info')), findsOneWidget);
      expect(tester.getSize(find.byKey(const Key('sg-pane-info'))).width, 320);
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('right-to-left moves the rail to the right edge', (tester) async {
    tester.view.physicalSize = const Size(840, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      paneHarness(child: scaffold(), size: const Size(840, 640), rtl: true),
    );
    expect(
      tester.getCenter(find.byKey(const Key('sg-nav-rail'))).dx,
      greaterThan(420),
    );
    expect(find.byKey(const Key('sg-pane-list')), findsOneWidget);
  });

  testWidgets('200% text reflows to one column on an expanded window', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(840, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      paneHarness(
        child: scaffold(),
        size: const Size(840, 640),
        textScale: 2.0,
      ),
    );
    expect(find.byKey(const Key('sg-pane-list')), findsOneWidget);
    expect(find.byKey(const Key('sg-pane-detail')), findsNothing);
    expect(find.byKey(const Key('sg-pane-info')), findsNothing);
  });

  testWidgets('book posture keeps two panes and tabletop posture stacks them', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(840, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const bookFeature = DisplayFeature(
      bounds: Rect.fromLTWH(419, 0, 2, 640),
      type: DisplayFeatureType.hinge,
      state: DisplayFeatureState.unknown,
    );
    await tester.pumpWidget(
      paneHarness(
        child: SgPaneScaffold(
          list: paneBody('Chats', 'chat-circle-dots'),
          detail: paneBody('Conversation', 'user-circle'),
          info: paneBody('Info', 'gear'),
        ),
        size: const Size(840, 640),
        features: const [bookFeature],
      ),
    );
    expect(find.byKey(const Key('sg-pane-list')), findsOneWidget);
    expect(find.byKey(const Key('sg-pane-detail')), findsOneWidget);
    expect(find.byKey(const Key('sg-pane-info')), findsOneWidget);

    const tabletopFeature = DisplayFeature(
      bounds: Rect.fromLTWH(0, 319, 840, 2),
      type: DisplayFeatureType.hinge,
      state: DisplayFeatureState.unknown,
    );
    await tester.pumpWidget(
      paneHarness(
        child: SgPaneScaffold(
          list: paneBody('Chats', 'chat-circle-dots'),
          detail: paneBody('Conversation', 'user-circle'),
          info: paneBody('Info', 'gear'),
        ),
        size: const Size(840, 640),
        features: const [tabletopFeature],
      ),
    );
    expect(find.byKey(const Key('sg-pane-detail')), findsOneWidget);
    expect(find.byKey(const Key('sg-pane-list')), findsOneWidget);
    expect(find.byKey(const Key('sg-pane-info')), findsNothing);
    expect(
      tester.getTopLeft(find.byKey(const Key('sg-pane-detail'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('sg-pane-list'))).dy),
    );
  });

  testWidgets('selected pane decides the single pane on compact width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      paneHarness(
        child: const SgPaneScaffold(
          list: Text('List pane'),
          detail: Text('Detail pane'),
          selected: SgPaneKind.detail,
        ),
        size: const Size(412, 640),
      ),
    );
    expect(find.byKey(const Key('sg-pane-detail')), findsOneWidget);
    expect(find.byKey(const Key('sg-pane-list')), findsNothing);
    expect(find.text('Detail pane'), findsOneWidget);
  });
}
