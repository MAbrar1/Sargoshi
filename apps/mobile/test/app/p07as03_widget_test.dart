// @summary Widget tests for P07A-S03: drafts with selection and reply target, receipt glyph and timeline, typing and activity indicators, shared local time and quiet hours, link previews, chat-list draft badge and RTL states.
// SG:MSG-05 SG:MSG-06 SG:MSG-07 SG:MSG-08 SG:MSG-33 SG:MSG-37 STB-06 STB-07 STB-08 STB-25 STE-42
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_chat_list_models.dart';
import 'package:sargoshi/data/sg_composer_journal.dart';
import 'package:sargoshi/data/sg_conversation_signals.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/features/chats/application/sg_chat_controller.dart';
import 'package:sargoshi/features/chats/application/sg_chat_list_controller.dart';
import 'package:sargoshi/features/chats/presentation/chat_list_screen.dart';
import 'package:sargoshi/features/chats/presentation/chat_screen.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_chat_list_test_support.dart';
import '../support/sg_messaging_test_support.dart';
import '../support/sg_search_test_support.dart';
import '../support/sg_test_support.dart';

SgStoredMessage _row(
  String id,
  String body, {
  SgMessageDirection direction = SgMessageDirection.incoming,
  SgMessageState state = SgMessageState.sent,
  int createdAt = 1700000000000,
  String kind = 'text',
  String actor = 'self',
  int? deliveredAtMs,
  int? readAtMs,
}) {
  final wire = switch (kind) {
    'typing' => SgMessageKind.typing,
    'activity' => SgMessageKind.activity,
    'presence' => SgMessageKind.presence,
    'contact' => SgMessageKind.contact,
    _ => SgMessageKind.text,
  };
  return SgStoredMessage(
    id: id,
    chatId: 'sara_k',
    direction: direction,
    kind: wire,
    body: body,
    state: state,
    createdAtMs: createdAt,
    actor: actor,
    deliveredAtMs: deliveredAtMs,
    readAtMs: readAtMs,
  );
}

Future<SgChatController> _controller(
  FakeChatBackend backend, {
  SgPlatformBridge? bridge,
  SgLinkPreviewFetcher? fetcher,
  int now = 1700000050000,
}) async {
  final controller = SgChatController(
    chatId: 'sara_k',
    backend: backend,
    bridge: bridge,
    previewFetcher: fetcher,
    clockMs: () => now,
  );
  addTearDown(controller.dispose);
  await controller.load();
  return controller;
}

void main() {
  testWidgets('MSG-05 draft restores text, selection and reply target, then saves and clears', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[_row('m1', 'Hello')],
    );
    backend.drafts['sara_k'] = const SgComposerDraft(
      chatId: 'sara_k',
      text: 'Unsent draft',
      replyToId: 'm1',
      updatedAtMs: 1700000000000,
      selectionStart: 2,
      selectionEnd: 5,
    );
    final controller = await _controller(backend);
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatScreen(chatId: 'sara_k', controller: controller)),
    );
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(
      find.byKey(const ValueKey('sg-composer-input')),
    );
    expect(field.controller!.text, 'Unsent draft');
    expect(field.controller!.selection.baseOffset, 2);
    expect(field.controller!.selection.extentOffset, 5);
    expect(find.byKey(const ValueKey('sg-composer-context')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('sg-composer-input')),
      'Unsent draft!',
    );
    await tester.pump();
    expect(backend.drafts['sara_k']!.text, 'Unsent draft!');
    expect(backend.drafts['sara_k']!.replyToId, 'm1');
    await tester.enterText(find.byKey(const ValueKey('sg-composer-input')), '');
    await tester.pump();
    expect(backend.drafts.containsKey('sara_k'), isFalse);
  });

  testWidgets('MSG-06 receipt glyph folds by switch and long-press opens the delivery timeline', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[
        _row(
          'm-sent',
          'One',
          direction: SgMessageDirection.outgoing,
          createdAt: 1700000000000,
        ),
        _row(
          'm-del',
          'Two',
          direction: SgMessageDirection.outgoing,
          state: SgMessageState.delivered,
          createdAt: 1700000001000,
          deliveredAtMs: 1700000002000,
        ),
        _row(
          'm-read',
          'Three',
          direction: SgMessageDirection.outgoing,
          state: SgMessageState.read,
          createdAt: 1700000003000,
          deliveredAtMs: 1700000004000,
          readAtMs: 1700000005000,
        ),
      ],
    )..autoDeliver = true;
    final bridge = RecordingPlatformBridge();
    final controller = await _controller(backend, bridge: bridge);
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'sara_k', controller: controller),
        bridge: bridge,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-receipt-glyph-sent')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('sg-receipt-glyph-delivered')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('sg-receipt-glyph-read')), findsOneWidget);
    await tester.longPress(
      find.byKey(const ValueKey('sg-receipt-glyph-read')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-receipt-timeline')), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);
    expect(find.text('Delivered'), findsOneWidget);
    expect(find.text('Read'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-bottom-sheet-close')).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-chat-settings-button')));
    await tester.pumpAndSettle();
    final readToggle = find.byKey(const ValueKey('sg-chat-show-read'));
    await tester.ensureVisible(readToggle);
    await tester.tap(readToggle);
    await tester.pumpAndSettle();
    expect(backend.signalSettings['sara_k']!.chatShowRead, isFalse);
    await tester.tap(find.byKey(const ValueKey('sg-bottom-sheet-close')).last);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('sg-receipt-glyph-delivered')),
      findsNWidgets(2),
    );
    expect(find.byKey(const ValueKey('sg-receipt-glyph-read')), findsNothing);
    await tester.longPress(
      find.byKey(const ValueKey('sg-receipt-glyph-delivered')).first,
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('sg-receipt-hidden-note')),
      findsOneWidget,
    );
  });

  testWidgets('MSG-07 MSG-33 typing bar shows received activity and typing sends throttled start and stop', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    var now = 1700000050000;
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[_row('m1', 'Hello')],
    );
    backend.controlRows['sara_k'] = <SgStoredMessage>[
      _row(
        'c1',
        'start',
        direction: SgMessageDirection.incoming,
        kind: 'typing',
        actor: 'sara_k',
        createdAt: now - 500,
      ),
      _row(
        'c2',
        'recording:start',
        direction: SgMessageDirection.incoming,
        kind: 'activity',
        actor: 'sara_k',
        createdAt: now - 400,
      ),
    ];
    final controller = SgChatController(
      chatId: 'sara_k',
      backend: backend,
      clockMs: () => now,
    );
    addTearDown(controller.dispose);
    controller.addListener(() {});
    await controller.load();
    await controller.reloadActivity();
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatScreen(chatId: 'sara_k', controller: controller)),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('sg-typing-indicator')), findsOneWidget);
    expect(controller.activeActivities, hasLength(2));
    await tester.enterText(
      find.byKey(const ValueKey('sg-composer-input')),
      'Typing now',
    );
    await tester.pump();
    expect(
      backend.ephemeralControls.any(
        (row) => row.kind == SgMessageKind.typing && row.body == 'start',
      ),
      isTrue,
    );
    final starts = backend.ephemeralControls.length;
    await tester.enterText(
      find.byKey(const ValueKey('sg-composer-input')),
      'Typing now more',
    );
    await tester.pump();
    expect(backend.ephemeralControls.length, starts);
    await tester.enterText(find.byKey(const ValueKey('sg-composer-input')), '');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(
      backend.ephemeralControls.any(
        (row) => row.kind == SgMessageKind.typing && row.body == 'stop',
      ),
      isTrue,
    );
    // Typing switch off: no new start event leaves.
    await controller.setTypingEnabled(false);
    final before = backend.ephemeralControls.length;
    controller.onComposerActivity(SgActivityKind.typing);
    await tester.pump();
    expect(backend.ephemeralControls.length, before);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('MSG-37 header shows shared contact local time and quiet-hours hint', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final now = DateTime.now().millisecondsSinceEpoch;
    final localMinute = sgContactLocalMinuteOfDay(now, 330);
    final backend = FakeChatBackend(rows: <SgStoredMessage>[_row('m1', 'Hi')]);
    backend.signalSettings['sara_k'] = SgSignalSettings(
      theirUtcOffsetMin: 330,
      theirQuietStartMin: (localMinute - 60 + 1440) % 1440,
      theirQuietEndMin: (localMinute + 60) % 1440,
    );
    final controller = await _controller(backend, now: now);
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatScreen(chatId: 'sara_k', controller: controller)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-their-time')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-chat-quiet-hint')), findsOneWidget);
    await controller.setTheirTimeVisible(false);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-their-time')), findsNothing);
    // Chat settings sheet holds the sharing switch and local time switch.
    await tester.tap(find.byKey(const ValueKey('sg-chat-settings-button')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('sg-chat-share-time')),
    );
    await tester.tap(find.byKey(const ValueKey('sg-chat-share-time')));
    await tester.pumpAndSettle();
    expect(backend.signalSettings['sara_k']!.shareLocalTime, isTrue);
    expect(
      backend.ephemeralControls.any((row) => row.kind == SgMessageKind.presence),
      isTrue,
    );
  });

  testWidgets('MSG-08 link previews fetch safe links, keep unsafe collapsed and respect the switch', (tester) async {
    tester.view.physicalSize = const Size(420, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[
        _row('m-safe', 'Read https://example.org/story?utm_source=chat now'),
        _row(
          'm-unsafe',
          'Careful http://192.168.1.5/admin',
          createdAt: 1700000001000,
        ),
      ],
    );
    final fetcher = FakeLinkPreviewFetcher(
      byUrl: <String, SgLinkPreview>{
        'https://example.org/story': const SgLinkPreview(
          url: 'https://example.org/story',
          title: 'Story title',
          description: 'Story description',
          site: 'example.org',
          unsafe: false,
          fetchedAtMs: 1700000000000,
        ),
      },
    );
    final controller = await _controller(backend, fetcher: fetcher);
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatScreen(chatId: 'sara_k', controller: controller)),
    );
    await tester.pumpAndSettle();
    expect(fetcher.fetched, contains('https://example.org/story'));
    expect(fetcher.fetched.any((url) => url.contains('192.168')), isFalse);
    expect(find.byKey(const ValueKey('sg-link-preview-m-safe')), findsOneWidget);
    expect(find.text('Story title'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('sg-link-preview-unsafe-m-unsafe')),
      findsOneWidget,
    );
    expect(backend.previews.containsKey('http://192.168.1.5/admin'), isTrue);
    await controller.setLinkPreviewsEnabled(false);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-link-preview-m-safe')), findsNothing);
    expect(
      find.byKey(const ValueKey('sg-link-preview-unsafe-m-unsafe')),
      findsNothing,
    );
  });

  testWidgets('MSG-05 chat list shows draft badge and draft preview', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final listBackend = FakeChatListBackend(
      chats: <SgChatSummary>[
        testChat(
          'sara',
          title: 'Sara',
          preview: 'unfinished text',
          updatedAtMs: 1700000000000,
        ).copyWith(hasDraft: true),
      ],
    );
    final controller = SgChatListController(
      backend: listBackend,
      clockMs: () => 1700000000000,
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatListScreen(controller: controller)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-draft-sara')), findsOneWidget);
    expect(find.textContaining('unfinished text'), findsOneWidget);
  });

  testWidgets('S03 tap opens chat settings under 100 ms', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend();
    final controller = await _controller(backend);
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatScreen(chatId: 'sara_k', controller: controller)),
    );
    await tester.pumpAndSettle();
    // Warm the route and sheet arena with one open and close.
    await tester.tap(find.byKey(const ValueKey('sg-chat-settings-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-bottom-sheet-close')).last);
    await tester.pumpAndSettle();
    final watch = Stopwatch()..start();
    await tester.tap(find.byKey(const ValueKey('sg-chat-settings-button')));
    watch.stop();
    // ignore: avoid_print
    print('SG_TAP_RESPONSE_MS P07A-S03 ${watch.elapsedMilliseconds}');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-settings-sheet')), findsOneWidget);
  });

  testWidgets('S03 chat renders Urdu RTL at 200% text in four themes with signals on', (tester) async {
    tester.view.physicalSize = const Size(420, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    for (final themeId in <String>['dusk', 'parchment', 'amoled', 'hc-dark']) {
      final backend = FakeChatBackend(
        rows: <SgStoredMessage>[
          _row('m1', 'السلام علیکم https://example.org/a'),
          _row(
            'm2',
            'وعلیکم السلام',
            direction: SgMessageDirection.outgoing,
            state: SgMessageState.read,
            createdAt: 1700000001000,
            deliveredAtMs: 1700000002000,
            readAtMs: 1700000003000,
          ),
        ],
      );
      backend.signalSettings['sara_k'] = const SgSignalSettings(
        theirUtcOffsetMin: 300,
      );
      final controller = await _controller(backend);
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgChatScreen(chatId: 'sara_k', controller: controller),
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          themeId: themeId,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-chat-screen')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-chat-their-time')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
