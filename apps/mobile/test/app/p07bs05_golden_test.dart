// @summary Goldens for P07B-S05: collections screen SCR-045, scheduled screen SCR-043, text sticker and reaction sheet SCR-052 and shared theme sheet SCR-205 in the dusk and amoled themes.
// SG:SCR-043 SCR-045 SCR-052 SCR-205 MSG-26 MSG-27 MSG-28 MSG-29 EXP-09 EXP-11
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_expressions.dart';
import 'package:sargoshi/data/sg_expressions_repository.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/features/chats/application/sg_expressions_controller.dart';
import 'package:sargoshi/features/chats/presentation/collections_screen.dart';
import 'package:sargoshi/features/chats/presentation/expression_sheets.dart';
import 'package:sargoshi/features/chats/presentation/scheduled_screen.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_expression_test_support.dart';

const int _now = 1700000000000;

void _view(WidgetTester tester) {
  tester.view.physicalSize = const Size(420, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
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

FakeExpressionsBackend _collectionsBackend() {
  final backend = FakeExpressionsBackend();
  backend.collections.addAll(<SgCollection>[
    SgCollection(
      id: 'col_1',
      name: 'Trip',
      colorId: 'rose',
      sortOrder: 0,
      createdAtMs: _now,
      updatedAtMs: _now,
      items: const <SgCollectionItem>[
        SgCollectionItem(
          collectionId: 'col_1',
          kind: sgCollectionItemMessage,
          itemId: 'm1',
          sortOrder: 0,
          addedAtMs: _now,
          preview: 'Plan for Friday',
        ),
        SgCollectionItem(
          collectionId: 'col_1',
          kind: sgCollectionItemSaved,
          itemId: 's1',
          sortOrder: 1,
          addedAtMs: _now,
          preview: 'Saved note',
        ),
      ],
    ),
    SgCollection(
      id: 'col_2',
      name: 'Work',
      colorId: 'ocean',
      sortOrder: 1,
      createdAtMs: _now,
      updatedAtMs: _now,
    ),
  ]);
  backend.candidates.add(
    const SgCollectionCandidate(
      kind: sgCollectionItemMessage,
      itemId: 'm2',
      preview: 'Second starred message',
    ),
  );
  return backend;
}

void main() {
  for (final theme in <String>['dusk', 'amoled']) {
    testWidgets('SCR-045 collections golden $theme', (tester) async {
      _view(tester);
      final controller = SgCollectionsController(
        backend: _collectionsBackend(),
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
      final backend = FakeExpressionsBackend();
      await backend.saveRepeating(
        chatId: 'sara',
        body: 'Morning reminder',
        frequency: SgRepeatFrequency.daily,
        hour: 9,
        minute: 30,
        tzOffsetMin: 0,
        nowMs: _now,
      );
      final controller = SgRepeatingController(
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

    testWidgets('SCR-052 expressions sheet golden $theme', (tester) async {
      _view(tester);
      final backend = FakeExpressionsBackend();
      await backend.saveTextSticker(
        phrase: 'Eid Mubarak',
        styleId: 'nastaliq',
        favourite: true,
        nowMs: _now,
      );
      await _openSheet(
        tester,
        theme,
        (context) => showSgExpressionsSheet(
          context,
          backend: backend,
          chatId: 'sara',
          loader: () async => const <SgEmojiMeaning>[
            SgEmojiMeaning(
              emoji: '😂',
              english: <String>['laugh'],
              urdu: <String>[],
              romanUrdu: <String>[],
            ),
            SgEmojiMeaning(
              emoji: '👍',
              english: <String>['thumbs up'],
              urdu: <String>[],
              romanUrdu: <String>[],
            ),
          ],
        ),
      );
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/p07bs05_expressions_$theme.png'),
      );
    });

    testWidgets('SCR-205 shared theme sheet golden $theme', (tester) async {
      _view(tester);
      final backend = FakeExpressionsBackend();
      backend.proposals.add(
        SgSharedThemeProposal(
          id: 'thm_in',
          chatId: 'sara',
          wallpaperId: 'sabz_motif',
          accentId: 'emerald',
          bubbleStyle: 'pill',
          proposedBy: 'other',
          state: sgThemeProposalPending,
          createdAtMs: _now,
        ),
      );
      await _openSheet(
        tester,
        theme,
        (context) => showSgSharedThemeSheet(
          context,
          backend: backend,
          chatId: 'sara',
        ),
      );
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/p07bs05_shared_theme_$theme.png'),
      );
    });
  }
}
