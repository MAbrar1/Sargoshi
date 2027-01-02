// @summary Goldens for P07B-S05: saved collections SCR-045, scheduled and repeating SCR-043, text sticker and reactions sheet SCR-052 and shared chat theme sheet SCR-205 in the dusk and amoled themes.
// SG:MSG-26 SG:MSG-27 SG:MSG-28 SG:MSG-29 SG:EXP-11 SG:SCR-043 SG:SCR-045 SG:SCR-052 SG:SCR-205
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_expression.dart';
import 'package:sargoshi/features/chats/application/sg_expression_controller.dart';
import 'package:sargoshi/features/chats/presentation/collections_screen.dart';
import 'package:sargoshi/features/chats/presentation/expression_widgets.dart';
import 'package:sargoshi/features/chats/presentation/scheduled_screen.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_expression_test_support.dart';

const int _now = 1700000000000;

void _view(WidgetTester tester) {
  tester.view.physicalSize = const Size(420, 1100);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Future<FakeExpressionBackend> _seeded() async {
  final backend = FakeExpressionBackend();
  final col = await backend.saveCollection(
    name: 'Trips',
    colorId: 'teal',
    nowMs: _now,
  );
  await backend.addCollectionItem(
    col.id,
    SgCollectionItemKind.message,
    'm1',
    nowMs: _now,
  );
  await backend.saveRepeating(
    chatId: 'sara',
    body: 'Drink water',
    releaseAtMs: _now,
    rule: SgRepeatRule.daily,
    repeatEndAtMs: _now + 30 * 24 * 60 * 60 * 1000,
    nowMs: _now,
  );
  await backend.saveTextSticker(
    phrase: 'Shabash',
    styleId: 'nastaliq',
    nowMs: _now,
  );
  await backend.addCustomReaction(emoji: '🔥', nowMs: _now);
  return backend;
}

Future<void> _openSheet(
  WidgetTester tester,
  String theme,
  Future<void> Function(BuildContext context) open,
) async {
  await tester.pumpWidget(
    sgLockTestApp(
      themeId: theme,
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              key: const ValueKey('open-sheet'),
              onPressed: () => open(context),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('open-sheet')));
  await tester.pumpAndSettle();
}

void main() {
  for (final theme in <String>['dusk', 'amoled']) {
    testWidgets('SCR-045 collections golden $theme', (tester) async {
      _view(tester);
      final backend = await _seeded();
      final controller = SgCollectionsController(
        backend: backend,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          home: SgCollectionsScreen(controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/p07bs05_collections_$theme.png'),
      );
    });

    testWidgets('SCR-043 scheduled golden $theme', (tester) async {
      _view(tester);
      final backend = await _seeded();
      final controller = SgScheduledController(
        backend: backend,
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          home: SgScheduledScreen(chatId: 'sara', controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/p07bs05_scheduled_$theme.png'),
      );
    });

    testWidgets('SCR-052 expression sheet golden $theme', (tester) async {
      _view(tester);
      final backend = await _seeded();
      final controller = SgExpressionController(
        backend: backend,
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await _openSheet(
        tester,
        theme,
        (context) => showSgExpressionSheet(context, controller: controller),
      );
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/p07bs05_expression_sheet_$theme.png'),
      );
    });

    testWidgets('SCR-205 shared theme sheet golden $theme', (tester) async {
      _view(tester);
      final backend = await _seeded();
      final controller = SgExpressionController(
        backend: backend,
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await _openSheet(
        tester,
        theme,
        (context) => showSgSharedThemeSheet(context, controller: controller),
      );
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/p07bs05_shared_theme_sheet_$theme.png'),
      );
    });
  }
}
