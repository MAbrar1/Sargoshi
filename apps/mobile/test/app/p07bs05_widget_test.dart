// @summary Widget and controller tests for P07B-S05: collections screen SCR-045, scheduled screen SCR-043, text sticker and reaction sheet SCR-052, shared theme sheet SCR-205, Nastaliq settings section and Bidi text in Dusk and AMOLED, RTL and 200% text, with loading, empty, error, offline and permission states.
// SG:MSG-26 MSG-27 MSG-28 MSG-29 EXP-09 EXP-11 STE-19 STE-20 STE-21 STE-39 STE-40 SCR-043 SCR-045 SCR-052 SCR-205
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_expressions.dart';
import 'package:sargoshi/data/sg_expressions_repository.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/features/chats/application/sg_expressions_controller.dart';
import 'package:sargoshi/features/chats/presentation/collections_screen.dart';
import 'package:sargoshi/features/chats/presentation/expression_sheets.dart';
import 'package:sargoshi/features/chats/presentation/expression_widgets.dart';
import 'package:sargoshi/features/chats/presentation/reaction_picker_sheet.dart';
import 'package:sargoshi/features/chats/presentation/scheduled_screen.dart';
import 'package:sargoshi/shared/sg_bidi_text.dart';
import 'package:sargoshi/shared/sg_messaging.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_expression_test_support.dart';

const int _now = 1700000000000;

void _view(WidgetTester tester, {Size size = const Size(420, 1400)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Future<void> _enter(WidgetTester tester, Key key, String text) async {
  final editable = find.descendant(
    of: find.byKey(key),
    matching: find.byType(EditableText),
  );
  await tester.enterText(editable.first, text);
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Key key) async {
  final finder = find.byKey(key);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}


List<TextSpan> _allSpans(RichText rich) {
  final out = <TextSpan>[];
  void walk(InlineSpan span) {
    if (span is! TextSpan) return;
    out.add(span);
    for (final child in span.children ?? const <InlineSpan>[]) {
      walk(child);
    }
  }

  walk(rich.text);
  return out;
}

List<RichText> _richTexts(WidgetTester tester, Key key) => tester
    .widgetList<RichText>(
      find.descendant(of: find.byKey(key), matching: find.byType(RichText)),
    )
    .toList(growable: false);

FakeExpressionsBackend _seededBackend() {
  final backend = FakeExpressionsBackend();
  backend.collections.add(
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
  );
  backend.collections.add(
    SgCollection(
      id: 'col_2',
      name: 'Work',
      colorId: 'ocean',
      sortOrder: 1,
      createdAtMs: _now,
      updatedAtMs: _now,
    ),
  );
  backend.candidates.addAll(const <SgCollectionCandidate>[
    SgCollectionCandidate(
      kind: sgCollectionItemMessage,
      itemId: 'm2',
      preview: 'Second starred message',
    ),
    SgCollectionCandidate(
      kind: sgCollectionItemSaved,
      itemId: 's1',
      preview: 'Saved note',
    ),
  ]);
  backend.shared['tok'] = backend.collections.first;
  return backend;
}

Future<void> _openSheet(
  WidgetTester tester,
  Future<void> Function(BuildContext context) open, {
  String theme = 'dusk',
  Locale locale = const Locale('en'),
  TextScaler textScaler = TextScaler.noScaling,
}) async {
  await tester.pumpWidget(
    sgLockTestApp(
      themeId: theme,
      locale: locale,
      textScaler: textScaler,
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
  group('controllers', () {
    test('SG:MSG-26 collections controller handles states, edits and read-only', () async {
      final backend = _seededBackend();
      final controller = SgCollectionsController(
        backend: backend,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      expect(controller.status, SgExpressionsStatus.ready);
      expect(controller.collections.length, 2);

      final created = await controller.createCollection(
        name: 'Ideas',
        colorId: 'amber',
      );
      expect(created!.name, 'Ideas');
      await controller.updateCollection(created.id, name: 'Ideas 2');
      await controller.toggleItem(
        created.id,
        const SgCollectionItemRef(sgCollectionItemMessage, 'm2'),
      );
      expect(controller.collectionById(created.id)!.itemCount, 1);
      expect(
        await controller.moveItem('col_1', 0, 1),
        isTrue,
      );
      expect(controller.collectionById('col_1')!.items.first.itemId, 's1');
      await controller.moveCollectionTo('col_2', 0);
      expect(controller.collections.first.id, 'col_2');
      await controller.moveCollection(0, 1);
      final url = await controller.shareCollection('col_1', 'sara');
      expect(url, startsWith(sgCollectionShareBaseUrl));
      expect(controller.lastExportPath, isNull);
      expect(await controller.exportCollection('col_1'), isNotNull);
      expect(controller.lastExportPath, isNotNull);
      await controller.deleteCollection(created.id);
      expect(controller.collectionById(created.id), isNull);

      // Read-only shared view blocks mutations.
      final readOnly = SgCollectionsController(
        backend: backend,
        sharedToken: 'tok',
        clockMs: () => _now,
      );
      addTearDown(readOnly.dispose);
      await readOnly.load();
      expect(readOnly.isReadOnly, isTrue);
      expect(readOnly.status, SgExpressionsStatus.ready);
      expect(await readOnly.createCollection(name: 'Nope'), isNull);
      expect(await readOnly.shareCollection('col_1', 'sara'), isNull);

      final missing = SgCollectionsController(
        backend: backend,
        sharedToken: 'missing',
        clockMs: () => _now,
      );
      addTearDown(missing.dispose);
      await missing.load();
      expect(missing.status, SgExpressionsStatus.permissionDenied);

      backend.loadError = Exception('offline');
      await controller.load();
      expect(controller.status, SgExpressionsStatus.offline);
      backend.loadError = Exception('permission denied');
      await controller.load();
      expect(controller.status, SgExpressionsStatus.permissionDenied);
    });

    test('SG:MSG-27 repeating controller load, save, pause, skip, delete', () async {
      final backend = FakeExpressionsBackend();
      final controller = SgRepeatingController(
        backend: backend,
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      expect(controller.status, SgExpressionsStatus.empty);
      final saved = await controller.save(
        body: 'Morning',
        frequency: SgRepeatFrequency.daily,
        hour: 9,
        minute: 0,
        tzOffsetMin: 0,
      );
      expect(controller.status, SgExpressionsStatus.ready);
      final firstNext = controller.items.single.nextAtMs;
      await controller.skipNext(saved);
      expect(controller.items.single.nextAtMs, greaterThan(firstNext));
      await controller.setPaused(saved, true);
      expect(controller.items.single.paused, isTrue);
      await controller.setPaused(saved, false);
      expect(controller.items.single.paused, isFalse);
      await controller.delete(saved);
      expect(controller.status, SgExpressionsStatus.empty);
      backend.loadError = Exception('SocketException');
      await controller.load();
      expect(controller.status, SgExpressionsStatus.offline);
    });
  });

  group('SG:SCR-045 collections screen', () {
    testWidgets('loading, empty, error retry, offline and permission states', (tester) async {
      _view(tester);
      final backend = FakeExpressionsBackend();
      final gate = Completer<void>();
      backend.loadGate = gate;
      final controller = SgCollectionsController(
        backend: backend,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgCollectionsScreen(controller: controller),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('sg-collections-loading')), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-collections-empty')), findsOneWidget);

      backend.loadError = Exception('boom');
      await controller.load();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-collections-error')), findsOneWidget);
      backend.loadError = Exception('offline');
      await tester.tap(find.byKey(const ValueKey('sg-collections-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-collections-offline')), findsOneWidget);

      backend.loadError = null;
      await tester.tap(find.byKey(const ValueKey('sg-collections-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-collections-empty')), findsOneWidget);
    });

    testWidgets('MSG-26 create, recolour, add item, reorder, share, export, delete', (tester) async {
      _view(tester);
      final backend = _seededBackend();
      final controller = SgCollectionsController(
        backend: backend,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(home: SgCollectionsScreen(controller: controller)),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-collection-card-col_1')), findsOneWidget);
      expect(find.text('Plan for Friday'), findsOneWidget);

      // Create a collection.
      await _tap(tester, const ValueKey('sg-collections-create'));
      await _enter(tester, const ValueKey('sg-collection-name'), 'Ideas');
      await _tap(tester, const ValueKey('sg-collections-create-submit'));
      expect(controller.collections.any((item) => item.name == 'Ideas'), isTrue);

      // Recolour.
      await _tap(tester, const ValueKey('sg-collection-color-col_2-rose'));
      expect(controller.collectionById('col_2')!.colorId, 'rose');

      // Add an item from the picker.
      await _tap(tester, const ValueKey('sg-collection-add-col_2'));
      await _tap(tester, const ValueKey('sg-collection-pick-message-m2'));
      expect(controller.collectionById('col_2')!.itemCount, 1);

      // Move item down inside col_1, then remove it.
      await _tap(tester, const ValueKey('sg-collection-item-down-col_1-m1'));
      expect(controller.collectionById('col_1')!.items.first.itemId, 's1');
      await _tap(tester, const ValueKey('sg-collection-item-remove-col_1-s1'));
      expect(controller.collectionById('col_1')!.itemCount, 1);

      // Rename col_2.
      await _tap(tester, const ValueKey('sg-collection-rename-col_2'));
      await _enter(tester, const ValueKey('sg-collection-rename-field'), 'Office');
      await _tap(tester, const ValueKey('sg-collection-rename-save'));
      expect(controller.collectionById('col_2')!.name, 'Office');

      // Share col_1 in a chat.
      await _tap(tester, const ValueKey('sg-collection-share-col_1'));
      await _enter(tester, const ValueKey('sg-collection-share-chat'), 'sara');
      await _tap(tester, const ValueKey('sg-collection-share-submit'));
      expect(backend.calls.any((call) => call == 'share:col_1:sara'), isTrue);
      expect(controller.collectionById('col_1')!.isShared, isTrue);

      // Export offline.
      await _tap(tester, const ValueKey('sg-collection-export-col_1'));
      expect(backend.exported, 1);

      // Move collection up through the accessible action.
      await _tap(tester, const ValueKey('sg-collection-up-col_2'));
      expect(controller.collections.first.id, 'col_2');

      // Delete col_2.
      await _tap(tester, const ValueKey('sg-collection-delete-col_2'));
      expect(controller.collectionById('col_2'), isNull);
    });

    testWidgets('MSG-26 shared read-only view hides edit actions and denies unknown link', (tester) async {
      _view(tester);
      final backend = _seededBackend();
      final controller = SgCollectionsController(
        backend: backend,
        sharedToken: 'tok',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(home: SgCollectionsScreen(controller: controller)),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('sg-collections-readonly-banner')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('sg-collections-create')), findsNothing);
      expect(
        find.byKey(const ValueKey('sg-collection-share-col_1')),
        findsNothing,
      );
      expect(find.text('Plan for Friday'), findsOneWidget);

      final denied = SgCollectionsController(
        backend: backend,
        sharedToken: 'missing',
        clockMs: () => _now,
      );
      addTearDown(denied.dispose);
      await denied.load();
      await tester.pumpWidget(
        sgLockTestApp(home: SgCollectionsScreen(controller: denied)),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-collections-denied')), findsOneWidget);
    });

    testWidgets('MSG-26 collections screen in Urdu RTL at 200% text has no overflow', (tester) async {
      _view(tester, size: const Size(320, 1400));
      final backend = _seededBackend();
      final controller = SgCollectionsController(
        backend: backend,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgCollectionsScreen(controller: controller),
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('sg-collection-card-col_1')), findsOneWidget);
    });
  });

  group('SG:SCR-043 scheduled screen', () {
    testWidgets('MSG-27 states, next times, skip-next, pause, resume and delete', (tester) async {
      _view(tester);
      final backend = FakeExpressionsBackend();
      await backend.saveRepeating(
        chatId: 'sara',
        body: 'Morning reminder',
        frequency: SgRepeatFrequency.daily,
        hour: 9,
        minute: 0,
        tzOffsetMin: 0,
        nowMs: _now,
      );
      final controller = SgRepeatingController(
        backend: backend,
        chatId: 'sara',
        clockMs: () => _now + 1000,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(home: SgScheduledScreen(chatId: 'sara', controller: controller)),
      );
      await tester.pumpAndSettle();
      final id = controller.items.single.id;
      expect(find.byKey(ValueKey('sg-repeat-card-$id')), findsOneWidget);
      expect(find.byKey(ValueKey('sg-repeat-next-$id-0')), findsOneWidget);
      expect(find.byKey(ValueKey('sg-repeat-next-$id-2')), findsOneWidget);
      final before = controller.items.single.nextAtMs;

      await _tap(tester, ValueKey('sg-repeat-skip-$id'));
      expect(controller.items.single.nextAtMs, greaterThan(before));

      await _tap(tester, ValueKey('sg-repeat-pause-$id'));
      expect(find.byKey(ValueKey('sg-repeat-paused-$id')), findsOneWidget);
      await _tap(tester, ValueKey('sg-repeat-pause-$id'));
      expect(find.byKey(ValueKey('sg-repeat-paused-$id')), findsNothing);

      await _tap(tester, ValueKey('sg-repeat-delete-$id'));
      expect(find.byKey(const ValueKey('sg-scheduled-empty')), findsOneWidget);
    });

    testWidgets('MSG-27 create form validates and saves; error and offline states', (tester) async {
      _view(tester);
      final backend = FakeExpressionsBackend();
      final controller = SgRepeatingController(
        backend: backend,
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(home: SgScheduledScreen(chatId: 'sara', controller: controller)),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-scheduled-empty')), findsOneWidget);
      await _tap(tester, const ValueKey('sg-scheduled-empty-new'));
      expect(find.byKey(const ValueKey('sg-repeat-form')), findsOneWidget);
      await _tap(tester, const ValueKey('sg-repeat-save'));
      expect(controller.items, isEmpty);
      await _enter(tester, const ValueKey('sg-repeat-body'), 'Evening check-in');
      await _tap(tester, const ValueKey('sg-repeat-save'));
      expect(controller.items.single.body, 'Evening check-in');

      backend.loadError = Exception('offline');
      await controller.load();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-scheduled-offline')), findsOneWidget);
      backend.loadError = Exception('permission denied');
      await controller.load();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-scheduled-permission')), findsOneWidget);
      backend.loadError = null;
      await controller.load();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-scheduled-list')), findsOneWidget);
    });

    testWidgets('MSG-27 scheduled screen in Urdu RTL at 200% text has no overflow', (tester) async {
      _view(tester, size: const Size(320, 1400));
      final backend = FakeExpressionsBackend();
      await backend.saveRepeating(
        chatId: 'sara',
        body: 'روزانہ یاد دہانی',
        frequency: SgRepeatFrequency.daily,
        hour: 9,
        minute: 0,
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
          home: SgScheduledScreen(chatId: 'sara', controller: controller),
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('SG:SCR-052 text stickers and custom reactions sheet', () {
    testWidgets('MSG-28 24 styles, live preview, save, favourite, send and delete', (tester) async {
      _view(tester, size: const Size(420, 1600));
      final backend = FakeExpressionsBackend();
      final sent = <String>[];
      await _openSheet(
        tester,
        (context) => showSgExpressionsSheet(
          context,
          backend: backend,
          chatId: 'sara',
          onSendSticker: (phrase, styleId) async {
            sent.add('$phrase|$styleId');
          },
          loader: () async => const <SgEmojiMeaning>[],
        ),
      );
      expect(find.byKey(const ValueKey('sg-expressions-sheet')), findsOneWidget);
      for (final style in sgTextStickerStyles) {
        expect(
          find.byKey(ValueKey('sg-sticker-style-${style.id}')),
          findsOneWidget,
        );
      }
      expect(find.byKey(const ValueKey('sg-sticker-style-nastaliq')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-sticker-style-naskh')), findsOneWidget);
      await _enter(tester, const ValueKey('sg-sticker-phrase'), 'Eid Mubarak');
      await _tap(tester, const ValueKey('sg-sticker-style-nastaliq'));
      final preview = tester.widget<SgStickerText>(
        find.descendant(
          of: find.byKey(const ValueKey('sg-sticker-preview')),
          matching: find.byType(SgStickerText),
        ),
      );
      expect(preview.styleId, 'nastaliq');
      expect(preview.phrase, 'Eid Mubarak');

      await _tap(tester, const ValueKey('sg-sticker-save'));
      expect(backend.stickers.single.phrase, 'Eid Mubarak');
      expect(backend.stickers.single.styleId, 'nastaliq');
      final stickerId = backend.stickers.single.id;
      expect(find.byKey(ValueKey('sg-sticker-$stickerId')), findsOneWidget);
      await _tap(tester, ValueKey('sg-sticker-fav-$stickerId'));
      expect(backend.stickers.single.favourite, isTrue);
      await _tap(tester, ValueKey('sg-sticker-use-$stickerId'));
      expect(sent.single, 'Eid Mubarak|nastaliq');

      // Reopen and delete and send from the maker.
      await _openSheet(
        tester,
        (context) => showSgExpressionsSheet(
          context,
          backend: backend,
          chatId: 'sara',
          onSendSticker: (phrase, styleId) async {
            sent.add('$phrase|$styleId');
          },
          loader: () async => const <SgEmojiMeaning>[],
        ),
      );
      await _tap(tester, ValueKey('sg-sticker-delete-$stickerId'));
      expect(backend.stickers, isEmpty);
      expect(find.byKey(const ValueKey('sg-sticker-empty')), findsOneWidget);
      await _enter(tester, const ValueKey('sg-sticker-phrase'), 'Shukriya');
      await _tap(tester, const ValueKey('sg-sticker-send'));
      expect(sent.last, 'Shukriya|classic');
    });

    testWidgets('MSG-29 favourites, animated preview, allowed set and error retry', (tester) async {
      _view(tester, size: const Size(420, 1600));
      final backend = FakeExpressionsBackend();
      await backend.saveTextSticker(
        phrase: 'Shabash',
        styleId: 'naskh',
        favourite: true,
        nowMs: _now,
      );
      backend.loadError = Exception('boom');
      await _openSheet(
        tester,
        (context) => showSgExpressionsSheet(
          context,
          backend: backend,
          chatId: 'sara',
          loader: () async => const <SgEmojiMeaning>[
            SgEmojiMeaning(
              emoji: '😀',
              english: <String>['grin'],
              urdu: <String>[],
              romanUrdu: <String>[],
            ),
          ],
        ),
      );
      expect(find.byKey(const ValueKey('sg-expressions-error')), findsOneWidget);
      backend.loadError = null;
      await _tap(tester, const ValueKey('sg-expressions-retry'));
      expect(find.byKey(const ValueKey('sg-expressions-content')), findsOneWidget);

      expect(find.byKey(const ValueKey('sg-reaction-preview')), findsOneWidget);
      await _tap(tester, const ValueKey('sg-reaction-fav-❤️'));
      expect(find.byKey(const ValueKey('sg-reaction-fav-❤️')), findsNothing);
      expect(
        find.byKey(const ValueKey('sg-reaction-preview-❤️')),
        findsOneWidget,
      );
      await _tap(tester, const ValueKey('sg-reaction-pick-😀'));
      final stickerId = backend.stickers.single.id;
      await _tap(tester, ValueKey('sg-reaction-sticker-$stickerId'));
      // Favourites persist only when saved.
      expect(backend.favourites, contains('❤️'));
      await _tap(tester, const ValueKey('sg-reaction-save-favourites'));
      expect(backend.calls, contains('favourites:${backend.favourites.length}'));
      expect(backend.favourites, isNot(contains('❤️')));
      expect(backend.favourites, contains('😀'));
      expect(backend.favourites, contains(sgStickerReactionToken(stickerId)));

      await _tap(tester, const ValueKey('sg-reaction-allowed-default'));
      expect(
        await backend.loadAllowedReactions('sara'),
        sgDefaultReactionFavourites,
      );
      await _tap(tester, const ValueKey('sg-reaction-allowed-clear'));
      expect(await backend.loadAllowedReactions('sara'), isNull);
    });

    testWidgets('MSG-28 SCR-052 offline state and Urdu RTL at 200% text', (tester) async {
      _view(tester, size: const Size(320, 1600));
      final backend = FakeExpressionsBackend();
      backend.loadError = Exception('offline');
      await _openSheet(
        tester,
        (context) => showSgExpressionsSheet(
          context,
          backend: backend,
          chatId: 'sara',
          loader: () async => const <SgEmojiMeaning>[],
        ),
        locale: const Locale('ur'),
        textScaler: const TextScaler.linear(2),
      );
      expect(find.byKey(const ValueKey('sg-expressions-offline')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('SG:SCR-205 shared chat theme sheet', () {
    testWidgets('EXP-11 mode, propose, incoming accept/decline, switch off, off banner and error', (tester) async {
      _view(tester, size: const Size(420, 1600));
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
        (context) => showSgSharedThemeSheet(
          context,
          backend: backend,
          chatId: 'sara',
        ),
      );
      expect(find.byKey(const ValueKey('sg-shared-theme-sheet')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-theme-incoming')), findsOneWidget);
      await _tap(tester, const ValueKey('sg-theme-accept'));
      expect(backend.calls, contains('apply:sara'));
      expect(find.byKey(const ValueKey('sg-theme-active')), findsOneWidget);
      await _tap(tester, const ValueKey('sg-theme-switch-off'));
      expect(backend.calls.any((c) => c.startsWith('switchOff:sara')), isTrue);
      expect(find.byKey(const ValueKey('sg-theme-active')), findsNothing);

      // Propose a theme: pending state.
      await _tap(tester, const ValueKey('sg-theme-wallpaper-sabz_motif'));
      await _tap(tester, const ValueKey('sg-theme-accent-emerald'));
      await _tap(tester, const ValueKey('sg-theme-bubble-pill'));
      await _tap(tester, const ValueKey('sg-theme-propose'));
      expect(find.byKey(const ValueKey('sg-theme-pending')), findsOneWidget);

      // Mode off hides the form and shows the off banner.
      await _tap(tester, const ValueKey('sg-theme-mode-off'));
      expect(find.byKey(const ValueKey('sg-theme-off-banner')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-theme-propose')), findsNothing);

      // Global scope saves the global mode.
      await _tap(tester, const ValueKey('sg-theme-scope-global'));
      await _tap(tester, const ValueKey('sg-theme-mode-auto'));
      expect(backend.calls, contains('themeMode:global:auto_contacts'));

      // Error state and retry.
      backend.themeError = Exception('boom');
      await _tap(tester, const ValueKey('sg-theme-scope-chat'));
      expect(find.byKey(const ValueKey('sg-shared-theme-error')), findsOneWidget);
      backend.themeError = null;
      await _tap(tester, const ValueKey('sg-shared-theme-retry'));
      expect(find.byKey(const ValueKey('sg-shared-theme-content')), findsOneWidget);
    });

    testWidgets('EXP-11 decline incoming proposal and Urdu RTL render', (tester) async {
      _view(tester, size: const Size(320, 1600));
      final backend = FakeExpressionsBackend();
      backend.proposals.add(
        SgSharedThemeProposal(
          id: 'thm_in',
          chatId: 'sara',
          wallpaperId: 'dusk_blur',
          accentId: 'rose',
          bubbleStyle: 'compact',
          proposedBy: 'other',
          state: sgThemeProposalPending,
          createdAtMs: _now,
        ),
      );
      await _openSheet(
        tester,
        (context) => showSgSharedThemeSheet(
          context,
          backend: backend,
          chatId: 'sara',
        ),
        locale: const Locale('ur'),
        textScaler: const TextScaler.linear(2),
      );
      expect(find.byKey(const ValueKey('sg-theme-incoming')), findsOneWidget);
      await _tap(tester, const ValueKey('sg-theme-decline'));
      expect(backend.proposals.single.state, sgThemeProposalDeclined);
      expect(backend.calls, isNot(contains('apply:sara')));
      expect(tester.takeException(), isNull);
    });
  });

  group('SG:EXP-09 EXP-11 STE-39 widget pieces', () {
    testWidgets('EXP-09 Nastaliq text uses Nastaliq above threshold and Naskh below', (tester) async {
      await tester.pumpWidget(
        sgLockTestApp(
          home: const Scaffold(
            body: Column(
              children: [
                SgBidiText(
                  'سلام',
                  key: ValueKey('nastaliq-big'),
                  style: TextStyle(fontSize: 22),
                  nastaliq: SgNastaliqStyle.everywhere,
                ),
                SgBidiText(
                  'سلام',
                  key: ValueKey('nastaliq-small'),
                  style: TextStyle(fontSize: 13),
                  nastaliq: SgNastaliqStyle.everywhere,
                ),
                SgBidiText(
                  'Hello',
                  key: ValueKey('nastaliq-latin'),
                  style: TextStyle(fontSize: 22),
                  nastaliq: SgNastaliqStyle.everywhere,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      List<TextStyle> runStyles(String key, String needle) => _richTexts(
        tester,
        ValueKey(key),
      )
          .expand(_allSpans)
          .where((span) => (span.text ?? '').contains(needle))
          .map((span) => span.style!)
          .toList(growable: false);

      expect(
        runStyles('nastaliq-big', 'س').any(
          (style) =>
              style.fontFamily == 'NotoNastaliqUrdu' &&
              style.height == sgNastaliqLineHeight,
        ),
        isTrue,
      );
      expect(
        runStyles('nastaliq-small', 'س').any(
          (style) =>
              style.fontFamily == 'NotoNaskhArabic' &&
              style.height == sgNaskhLineHeight,
        ),
        isTrue,
      );
      expect(
        runStyles('nastaliq-latin', 'Hello').any(
          (style) => style.fontFamily == 'Inter',
        ),
        isTrue,
      );
    });

    testWidgets('MSG-28 sticker text renders style weight and Naskh fallback', (tester) async {
      await tester.pumpWidget(
        sgLockTestApp(
          home: const Scaffold(
            body: Column(
              children: [
                SgStickerText(
                  key: ValueKey('sticker-bold'),
                  phrase: 'Eid',
                  styleId: 'bold',
                ),
                SgStickerText(
                  key: ValueKey('sticker-nastaliq'),
                  phrase: 'سلام',
                  styleId: 'nastaliq',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final boldSpans = _richTexts(tester, const ValueKey('sticker-bold'))
          .expand(_allSpans)
          .where((span) => (span.text ?? '').contains('Eid'));
      expect(boldSpans.first.style!.fontWeight, FontWeight.w700);
      final nastaliqSpans = _richTexts(tester, const ValueKey('sticker-nastaliq'))
          .expand(_allSpans)
          .where((span) => (span.text ?? '').contains('س'));
      expect(nastaliqSpans.first.style!.fontFamily, 'NotoNastaliqUrdu');
      expect(nastaliqSpans.first.style!.height, sgNastaliqLineHeight);
    });

    testWidgets('EXP-11 bubble style changes the bubble radius from tokens', (tester) async {
      await tester.pumpWidget(
        sgLockTestApp(
          home: const Scaffold(
            body: Column(
              children: [
                SgChatBubble(text: 'Hi', time: '10:00', bubbleStyle: 'pill'),
                SgChatBubble(text: 'Hi', time: '10:00', bubbleStyle: 'compact'),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final containers = tester
          .widgetList<Container>(find.byType(Container))
          .where((container) => container.decoration is BoxDecoration)
          .toList();
      final radii = containers
          .map((c) => (c.decoration! as BoxDecoration).borderRadius)
          .whereType<BorderRadius>()
          .map((radius) => radius.topLeft.x)
          .toSet();
      expect(radii, contains(999.0));
      expect(radii, contains(14.0));
    });

    testWidgets('STE-39 Nastaliq settings section saves global and chat styles', (tester) async {
      final backend = FakeExpressionsBackend();
      SgNastaliqStyle? changed;
      await tester.pumpWidget(
        sgLockTestApp(
          home: Scaffold(
            body: SgNastaliqSettingsSection(
              backend: backend,
              chatId: 'sara',
              onChatStyleChanged: (style) => changed = style,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-nastaliq-section')), findsOneWidget);
      await tester.tap(find.descendant(
        of: find.byKey(const ValueKey('sg-nastaliq-global')),
        matching: find.text('Everywhere'),
      ));
      await tester.pumpAndSettle();
      expect(
        backend.calls,
        contains('nastaliq:global:everywhere'),
      );
      await tester.tap(find.descendant(
        of: find.byKey(const ValueKey('sg-nastaliq-chat')),
        matching: find.text('Urdu only'),
      ));
      await tester.pumpAndSettle();
      expect(backend.calls, contains('nastaliq:sara:urdu'));
      expect(changed, SgNastaliqStyle.urdu);
    });

    testWidgets('MSG-29 reaction picker shows custom favourites in the quick bar', (tester) async {
      String? picked;
      await _openSheet(
        tester,
        (context) async {
          picked = await showSgReactionPickerSheet(
            context,
            favourites: const <String>['🦄', '😀'],
          );
        },
      );
      expect(find.byKey(const ValueKey('sg-reaction-quick')), findsOneWidget);
      expect(find.text('🦄'), findsOneWidget);
      await tester.tap(find.text('🦄'));
      await tester.pumpAndSettle();
      expect(picked, '🦄');
    });
  });
}
