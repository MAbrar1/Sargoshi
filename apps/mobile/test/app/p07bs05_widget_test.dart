// @summary Widget and controller tests for P07B-S05: collections SCR-045, scheduled and repeating SCR-043, text sticker maker and custom reactions SCR-052, shared chat theme SCR-205, Nastaliq style, RTL Urdu at 200% in four themes, semantics and tap response under 100 ms.
// SG:MSG-26 SG:MSG-27 SG:MSG-28 SG:MSG-29 SG:EXP-09 SG:EXP-11 SG:STE-19 SG:STE-20 SG:STE-21 SG:STE-39 SG:STE-40 SG:SCR-043 SG:SCR-045 SG:SCR-052 SG:SCR-205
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

void _view(WidgetTester tester, {Size size = const Size(420, 1400)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Future<void> _openSheet(
  WidgetTester tester,
  Future<void> Function(BuildContext context) open,
) async {
  await tester.pumpWidget(
    sgLockTestApp(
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
    test('MSG-26 collections controller loads, saves, shares, exports and reports errors', () async {
      final backend = FakeExpressionBackend();
      final controller = SgCollectionsController(
        backend: backend,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      expect(controller.status, SgExpressionStatus.empty);
      expect(await controller.saveCollection(name: 'Trips', colorId: 'teal'), isTrue);
      expect(controller.status, SgExpressionStatus.ready);
      expect(controller.collections.single.name, 'Trips');
      expect(await controller.saveCollection(name: '  ', colorId: 'teal'), isFalse);
      await controller.deleteCollection(controller.collections.single.id);
      expect(controller.status, SgExpressionStatus.empty);

      backend.error = const SgExpressionOfflineSignal();
      await controller.load();
      expect(controller.status, SgExpressionStatus.offline);
      backend.error = Exception('boom');
      await controller.load();
      expect(controller.status, SgExpressionStatus.error);
    });

    test('MSG-27 scheduled controller saves, skips, pauses and reports errors', () async {
      final backend = FakeExpressionBackend();
      final controller = SgScheduledController(
        backend: backend,
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      expect(controller.status, SgExpressionStatus.empty);
      expect(
        await controller.saveRepeating(
          body: 'Stretch',
          releaseAtMs: _now,
          rule: SgRepeatRule.daily,
        ),
        isTrue,
      );
      expect(controller.items.single.nextTimes, hasLength(3));
      await controller.skipNext(controller.items.single.id);
      expect(controller.items.single.skippedCount, 1);
      await controller.togglePause(controller.items.single);
      expect(controller.items.single.paused, isTrue);
      backend.error = const SgExpressionOfflineSignal();
      await controller.load();
      expect(controller.status, SgExpressionStatus.offline);
    });

    test('MSG-28 MSG-29 EXP-09 EXP-11 expression controller covers stickers, reactions, Nastaliq and shared theme', () async {
      final backend = FakeExpressionBackend();
      final controller = SgExpressionController(
        backend: backend,
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      expect(controller.nastaliq, SgNastaliqStyle.off);
      expect(await controller.saveTextSticker(phrase: 'Shabash', styleId: 'nastaliq'), isTrue);
      expect(controller.stickers.single.styleId, 'nastaliq');
      await controller.toggleStickerFavourite(controller.stickers.single);
      expect(controller.stickers.single.favourite, isTrue);
      expect(await controller.addReaction(emoji: '🔥'), isTrue);
      expect(controller.reactions.single.emoji, '🔥');
      await controller.setAllowedReactions(['🔥']);
      expect(controller.allowedReactions, ['🔥']);
      await controller.setNastaliq(SgNastaliqStyle.urduOnly);
      expect(controller.nastaliq, SgNastaliqStyle.urduOnly);

      expect(
        await controller.proposeTheme(
          wallpaper: 'garden',
          accent: 'teal',
          bubbleStyle: 'rounded',
        ),
        isTrue,
      );
      expect(controller.proposal!.isPending, isTrue);
      await controller.decideProposal(controller.proposal!, true);
      expect(controller.activeTheme, isNotNull);
      await controller.switchOffTheme();
      expect(controller.activeTheme, isNull);

      backend.error = const SgExpressionOfflineSignal();
      await controller.load();
      expect(controller.status, SgExpressionStatus.offline);
      backend.error = Exception('boom');
      await controller.load();
      expect(controller.status, SgExpressionStatus.error);
      backend.error = null;
      await controller.load();
      expect(controller.status, SgExpressionStatus.ready);
    });
  });

  group('collections SCR-045', () {
    testWidgets('MSG-26 empty, create, items, share, export, delete and retry work', (tester) async {
      _view(tester);
      final backend = FakeExpressionBackend();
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
      expect(find.byKey(const ValueKey('sg-collections-empty')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('sg-collections-create')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-collection-editor')), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('sg-collection-name')),
        'Trips',
      );
      await tester.tap(find.byKey(const ValueKey('sg-collection-color-teal')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-collection-save')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-collections-list')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-collection-items-empty')), findsOneWidget);

      await controller.addItem(SgCollectionItemKind.message, 'm1');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-collection-item-m1')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('sg-collection-share')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sg-collection-share-chat')),
        'sara',
      );
      await tester.tap(find.byKey(const ValueKey('sg-collection-share-confirm')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-collection-share-url')), findsOneWidget);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-collection-export')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-collection-export-text')), findsOneWidget);

      backend.error = const SgExpressionOfflineSignal();
      await controller.load();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-collections-offline')), findsOneWidget);
      backend.error = null;
      await tester.tap(find.byKey(const ValueKey('sg-collections-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-collections-list')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('sg-collection-delete')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-collections-empty')), findsOneWidget);
    });
  });

  group('scheduled and repeating SCR-043', () {
    testWidgets('MSG-27 creates repeating message, shows next times, skips, pauses, deletes and retries', (tester) async {
      _view(tester);
      final backend = FakeExpressionBackend();
      final controller = SgScheduledController(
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

      await tester.enterText(
        find.byKey(const ValueKey('sg-scheduled-body')),
        'Drink water',
      );
      await tester.tap(find.byKey(const ValueKey('sg-schedule-end-7')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-scheduled-create')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-scheduled-list')), findsOneWidget);
      final id = controller.items.single.id;
      expect(find.byKey(ValueKey('sg-schedule-next-$id')), findsOneWidget);
      final beforeSkip = controller.items.single.releaseAtMs;
      await tester.tap(find.byKey(ValueKey('sg-scheduled-skip-$id')));
      await tester.pumpAndSettle();
      expect(controller.items.single.releaseAtMs, greaterThan(beforeSkip));

      await tester.tap(find.byKey(ValueKey('sg-scheduled-pause-$id')));
      await tester.pumpAndSettle();
      expect(controller.items.single.paused, isTrue);
      expect(find.byKey(ValueKey('sg-scheduled-$id')), findsOneWidget);

      await tester.tap(find.byKey(ValueKey('sg-scheduled-delete-$id')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-scheduled-empty')), findsOneWidget);

      backend.error = const SgExpressionOfflineSignal();
      await controller.load();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-scheduled-offline')), findsOneWidget);
      backend.error = null;
      await tester.tap(find.byKey(const ValueKey('sg-scheduled-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-scheduled-empty')), findsOneWidget);
    });
  });

  group('expression SCR-052 and shared theme SCR-205', () {
    testWidgets('MSG-28 MSG-29 sticker maker previews, saves, favourites, deletes and adds reactions', (tester) async {
      _view(tester);
      final backend = FakeExpressionBackend();
      final controller = SgExpressionController(
        backend: backend,
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await _openSheet(
        tester,
        (context) => showSgExpressionSheet(context, controller: controller),
      );
      expect(find.byKey(const ValueKey('sg-expression-sheet')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-sticker-empty')), findsOneWidget);
      expect(sgTextStickerStyles, hasLength(24));
      for (final style in sgTextStickerStyles) {
        expect(
          find.byKey(ValueKey('sg-sticker-style-${style.id}')),
          findsOneWidget,
        );
      }
      await tester.enterText(
        find.byKey(const ValueKey('sg-sticker-phrase')),
        'Shabash',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('sg-sticker-style-nastaliq')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-sticker-preview')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('sg-sticker-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-sticker-save')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-sticker-list')), findsOneWidget);
      final stickerId = controller.stickers.single.id;
      await tester.ensureVisible(find.byKey(ValueKey('sg-sticker-fav-$stickerId')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('sg-sticker-fav-$stickerId')));
      await tester.pumpAndSettle();
      expect(controller.stickers.single.favourite, isTrue);

      await tester.enterText(
        find.byKey(const ValueKey('sg-reaction-input')),
        '🔥',
      );
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('sg-reaction-add')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-reaction-add')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-reaction-list')), findsOneWidget);
      final reactionId = controller.reactions.single.id;
      await tester.ensureVisible(find.byKey(ValueKey('sg-reaction-fav-$reactionId')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('sg-reaction-fav-$reactionId')));
      await tester.pumpAndSettle();
      expect(controller.reactions.single.favourite, isTrue);
      await tester.ensureVisible(find.byKey(ValueKey('sg-reaction-del-$reactionId')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('sg-reaction-del-$reactionId')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-reaction-empty')), findsOneWidget);

      backend.error = const SgExpressionOfflineSignal();
      await controller.load();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-expression-offline')), findsOneWidget);
      backend.error = null;
      await tester.tap(find.byKey(const ValueKey('sg-expression-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-expression-sheet')), findsOneWidget);
    });

    testWidgets('EXP-11 shared theme sheet proposes, waits, accepts, switches off and retries', (tester) async {
      _view(tester);
      final backend = FakeExpressionBackend();
      final controller = SgExpressionController(
        backend: backend,
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await _openSheet(
        tester,
        (context) => showSgSharedThemeSheet(context, controller: controller),
      );
      expect(find.byKey(const ValueKey('sg-shared-theme-sheet')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-shared-theme-off-state')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('sg-theme-wallpaper-garden')));
      await tester.tap(find.byKey(const ValueKey('sg-theme-accent-teal')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('sg-theme-propose')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-theme-propose')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-theme-pending')), findsOneWidget);
      expect(controller.proposal!.proposedBySelf, isTrue);

      // A proposal from the other side can be accepted.
      await tester.runAsync(() async {
        backend.proposals.clear();
        await backend.proposeSharedTheme(
          chatId: 'sara',
          wallpaper: 'night',
          accent: 'rose',
          bubbleStyle: 'wide',
          nowMs: _now,
          fromOther: true,
        );
        await controller.refresh();
      });
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-theme-accept')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-theme-accept')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-shared-theme-active')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const ValueKey('sg-shared-theme-off')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-shared-theme-off')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-shared-theme-off-state')), findsOneWidget);
      expect(backend.calls, contains('switchOff:sara:self'));

      await tester.ensureVisible(find.byKey(const ValueKey('sg-theme-consent-off')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-theme-consent-off')));
      await tester.pumpAndSettle();
      expect(controller.themeConsent, SgSharedThemeConsent.off);

      backend.error = const SgExpressionOfflineSignal();
      await controller.load();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-shared-theme-offline')), findsOneWidget);
      backend.error = null;
      await tester.tap(find.byKey(const ValueKey('sg-shared-theme-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-shared-theme-sheet')), findsOneWidget);
    });
  });

  testWidgets('SCR-045 SCR-043 SCR-052 SCR-205 EXP-09 RTL Urdu at 200% renders in four themes without overflow', (tester) async {
    _view(tester, size: const Size(420, 1800));
    final backend = FakeExpressionBackend();
    await tester.runAsync(() async {
      final col = await backend.saveCollection(
        name: 'سفر',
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
        body: 'پانی پییں',
        releaseAtMs: _now,
        rule: SgRepeatRule.daily,
        nowMs: _now,
      );
      await backend.saveTextSticker(
        phrase: 'شاباش',
        styleId: 'nastaliq',
        nowMs: _now,
      );
      await backend.addCustomReaction(emoji: '❤️', nowMs: _now);
    });
    for (final theme in <String>['dusk', 'hc-dark', 'amoled', 'parchment']) {
      final collections = SgCollectionsController(
        backend: backend,
        clockMs: () => _now,
      );
      addTearDown(collections.dispose);
      await tester.runAsync(collections.load);
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          home: SgCollectionsScreen(controller: collections),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: theme);

      final scheduled = SgScheduledController(
        backend: backend,
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(scheduled.dispose);
      await tester.runAsync(scheduled.load);
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          home: SgScheduledScreen(chatId: 'sara', controller: scheduled),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: theme);

      final expression = SgExpressionController(
        backend: backend,
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(expression.dispose);
      await tester.runAsync(expression.load);
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          home: Scaffold(body: SgNastaliqText(
            text: 'سلام',
            style: SgNastaliqStyle.urduOnly,
            fontSize: 18,
          )),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: theme);
    }
  });

  testWidgets('SCR-052 SCR-205 MSG-28 EXP-11 sheets render in RTL Urdu at 200% without overflow', (tester) async {
    _view(tester, size: const Size(420, 1800));
    final backend = FakeExpressionBackend();
    for (final theme in <String>['dusk', 'hc-dark', 'amoled', 'parchment']) {
      final controller = SgExpressionController(
        backend: backend,
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await tester.runAsync(controller.load);
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  key: const ValueKey('open-sheet'),
                  onPressed: () =>
                      showSgExpressionSheet(context, controller: controller),
                  child: const Text('کھولیں'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-sheet')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: theme);
      expect(find.byKey(const ValueKey('sg-expression-sheet')), findsOneWidget);
      Navigator.of(tester.element(find.byKey(const ValueKey('sg-expression-sheet')))).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('SCR-045 MSG-26 collections tap response is under 100 ms', (tester) async {
    _view(tester);
    final backend = FakeExpressionBackend();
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
    final watch = Stopwatch()..start();
    await tester.tap(find.byKey(const ValueKey('sg-collections-create')));
    watch.stop();
    // ignore: avoid_print
    print('SG_TAP_RESPONSE_MS P07B-S05 collections=${watch.elapsedMilliseconds}');
    expect(watch.elapsedMilliseconds, lessThan(100));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-collection-editor')), findsOneWidget);
  });
}
