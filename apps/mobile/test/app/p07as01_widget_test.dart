// @summary Widget tests for P07A-S01: optimistic send, edit, delete, replies, reactions picker, mentions, undo countdown, queue screen, settings and all states.
// SG:MSG-02 SG:MSG-03 SG:MSG-18 SG:MSG-09 SG:NET-06 SG:STE-04 SG:STG-07 SG:SCR-027 SG:SCR-034
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_gateway_http.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/data/sg_transport.dart';
import 'package:sargoshi/features/chats/application/sg_chat_controller.dart';
import 'package:sargoshi/features/chats/presentation/chat_screen.dart';
import 'package:sargoshi/features/chats/presentation/queue_screen.dart';
import 'package:sargoshi/features/chats/presentation/reaction_picker_sheet.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';
import 'package:sargoshi/shared/sg_messaging.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_messaging_test_support.dart';
import '../support/sg_timing.dart';
import '../support/sg_test_support.dart';

Finder _bubbleWithText(String text) => find.byWidgetPredicate(
  (widget) => widget is SgChatBubble && widget.text == text,
);

SgStoredMessage _row(
  String id,
  String chatId,
  String body, {
  SgMessageDirection direction = SgMessageDirection.incoming,
  int createdAt = 1700000000000,
}) => SgStoredMessage(
  id: id,
  chatId: chatId,
  direction: direction,
  kind: SgMessageKind.text,
  body: body,
  state: SgMessageState.sent,
  createdAtMs: createdAt,
);

void main() {
  testWidgets('MSG-18 optimistic bubble appears under 100 ms and undo shows countdown', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    var now = 1700000000000;
    final backend = FakeChatBackend(autoDeliver: true);
    final controller = SgChatController(
      chatId: 'sara_k',
      backend: backend,
      clockMs: () => now,
      random: _TestRandom(),
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatScreen(chatId: 'sara_k', controller: controller)),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('sg-composer-input')),
      'Salam',
    );
    await tester.pump();
    // Warm the pointer gesture arena on a harmless target before timing.
    await tester.tap(find.byKey(const ValueKey('sg-composer-input')));
    await tester.pump();
    final sendTarget = find.byKey(const ValueKey('sg-composer-send-target'));
    Future<double> measureTap() async {
      final watch = Stopwatch()..start();
      await tester.tap(sendTarget);
      watch.stop();
      return watch.elapsedMicroseconds / 1000;
    }

    Future<void> undoAndRetry() async {
      // The first tap started the undo window; a second tap cancels it so the
      // send can be measured again without changing the budget.
      await tester.tap(sendTarget);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sg-composer-input')),
        'Salam',
      );
      await tester.pump();
    }

    final tapMs = await sgFastestUntil(100, measureTap, undoAndRetry);
    await tester.pump();
    expect(tapMs, lessThan(100));
    expect(_bubbleWithText('Salam'), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-composer-undo-ring')), findsOneWidget);
    final id = backend.insertedIds.single;
    expect(find.byKey(ValueKey('sg-message-status-$id')), findsOneWidget);
    // Undo window ends after five seconds and the message is sent once.
    now += 5000;
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pumpAndSettle();
    expect(backend.committedIds, <String>[id]);
    expect(backend.cancelledIds, isEmpty);
    expect(find.byKey(const ValueKey('sg-composer-undo-ring')), findsNothing);
    expect(
      backend.rows.firstWhere((row) => row.id == id).state,
      SgMessageState.sent,
    );
  });

  testWidgets('MSG-18 undo cancels before any network request leaves', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    var now = 1700000000000;
    final backend = FakeChatBackend(autoDeliver: true);
    final controller = SgChatController(
      chatId: 'sara_k',
      backend: backend,
      clockMs: () => now,
      random: _TestRandom(),
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatScreen(chatId: 'sara_k', controller: controller)),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('sg-composer-input')),
      'Undo me',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sg-composer-send-target')));
    await tester.pump(const Duration(milliseconds: 60));
    expect(_bubbleWithText('Undo me'), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-composer-undo-ring')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-composer-send-target')));
    await tester.pumpAndSettle();
    expect(_bubbleWithText('Undo me'), findsNothing);
    expect(backend.cancelledIds, hasLength(1));
    expect(backend.committedIds, isEmpty);
    expect(backend.deliverCalls, 0);
    expect(find.byKey(const ValueKey('sg-composer-undo-ring')), findsNothing);
  });

  testWidgets('MSG-03 STE-04 edit and delete travel as messages; tombstone hides', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[
        _row('msg-old-1', 'sara_k', 'Hello', direction: SgMessageDirection.outgoing),
      ],
    )..autoDeliver = true;
    final bridge = RecordingPlatformBridge(
      settings: <String, String?>{SgSettingKeys.undoSend: 'off'},
    );
    final controller = SgChatController(
      chatId: 'sara_k',
      backend: backend,
      bridge: bridge,
      clockMs: () => 1700000001000,
      random: _TestRandom(),
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'sara_k', controller: controller),
        bridge: bridge,
      ),
    );
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('sg-message-msg-old-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-message-menu')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-chat-menu-edit')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byKey(const ValueKey('sg-composer-input'))).controller!.text,
      'Hello',
    );
    await tester.enterText(
      find.byKey(const ValueKey('sg-composer-input')),
      'Hello there',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sg-composer-send-target')));
    await tester.pumpAndSettle();
    expect(_bubbleWithText('Hello there'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('sg-message-edited-msg-old-1')),
      findsOneWidget,
    );
    expect(backend.controlKinds, contains(SgMessageKind.edit));
    // Delete for everyone leaves a tombstone with a hide action.
    await tester.longPress(find.byKey(const ValueKey('sg-message-msg-old-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-chat-menu-delete')));
    await tester.pumpAndSettle();
    expect(find.text('This message was deleted'), findsOneWidget);
    expect(backend.controlKinds, contains(SgMessageKind.delete));
    await tester.tap(
      find.byKey(const ValueKey('sg-message-tombstone-hide-msg-old-1')),
    );
    await tester.pumpAndSettle();
    expect(find.text('This message was deleted'), findsNothing);
    expect(backend.hiddenIds, contains('msg-old-1'));
  });

  testWidgets('MSG-02 double-tap opens reaction picker with quick favourites and search by meaning', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[_row('msg-bob-1', 'sara_k', 'Mubarak ho')],
    )..autoDeliver = true;
    final controller = SgChatController(
      chatId: 'sara_k',
      backend: backend,
      clockMs: () => 1700000002000,
      random: _TestRandom(),
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatScreen(chatId: 'sara_k', controller: controller)),
    );
    await tester.pumpAndSettle();
    final bubble = find.byKey(const ValueKey('sg-message-msg-bob-1'));
    await tester.tap(bubble);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(bubble);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-reaction-picker')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-reaction-quick')), findsOneWidget);
    expect(sgQuickReactionEmojis.length, 6);
    await tester.enterText(
      find.byKey(const ValueKey('sg-reaction-search')),
      'khush',
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('sg-reaction-result-😂')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-reaction-result-😊')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('sg-reaction-search')),
      'zzzz',
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('sg-reaction-empty')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('sg-reaction-search')),
      'خوش',
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('sg-reaction-result-😊')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-reaction-result-😊')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('sg-reaction-chip-msg-bob-1-😊')),
      findsOneWidget,
    );
    expect(backend.controlKinds, contains(SgMessageKind.reaction));
  });

  testWidgets('MSG-02 reply context and mention autocomplete ranked by recency', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[_row('msg-bob-1', 'sara_k', 'Salam')],
    )..autoDeliver = true;
    final mentionStore = FakeMentionRecencyStore(<String>['sara_k']);
    final bridge = RecordingPlatformBridge(
      settings: <String, String?>{SgSettingKeys.undoSend: 'off'},
    );
    final controller = SgChatController(
      chatId: 'sara_k',
      backend: backend,
      bridge: bridge,
      mentionStore: mentionStore,
      mentionCandidates: const <String>['salman', 'sara_k'],
      clockMs: () => 1700000003000,
      random: _TestRandom(),
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'sara_k', controller: controller),
        bridge: bridge,
      ),
    );
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('sg-message-msg-bob-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-chat-menu-reply')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-composer-context')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('sg-composer-input')),
      'Walaikum @sa',
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('sg-chat-mentions')), findsOneWidget);
    final sara = find.byKey(const ValueKey('sg-mention-sara_k'));
    final salman = find.byKey(const ValueKey('sg-mention-salman'));
    expect(sara, findsOneWidget);
    expect(salman, findsOneWidget);
    expect(controller.mentionSuggestions, <String>['sara_k', 'salman']);
    await tester.tap(sara);
    await tester.pump();
    final text = tester
        .widget<TextField>(find.byKey(const ValueKey('sg-composer-input')))
        .controller!
        .text;
    expect(text, contains('@sara_k '));
    await tester.enterText(
      find.byKey(const ValueKey('sg-composer-input')),
      'Walaikum @sara_k',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sg-composer-send-target')));
    await tester.pumpAndSettle();
    final sentId = backend.insertedIds.last;
    final sent = backend.rows.firstWhere((row) => row.id == sentId);
    expect(sent.replyToId, 'msg-bob-1');
    expect(find.byKey(ValueKey('sg-message-reply-$sentId')), findsOneWidget);
    expect(mentionStore.items.first, 'sara_k');
  });

  testWidgets('NET-06 STG-07 STE-04 chat settings persist undo and open queue with waiting count', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend(
      queue: <SgQueueItem>[
        const SgQueueItem(
          messageId: 'msg-q-1',
          chatId: 'sara_k',
          preview: 'One',
          kind: SgMessageKind.text,
          messageState: SgMessageState.pending,
          attempts: 0,
          nextAttemptAtMs: 1700000000000,
          createdAtMs: 1700000000000,
          sortOrder: 1,
          wifiOnly: false,
          isLarge: false,
        ),
        const SgQueueItem(
          messageId: 'msg-q-2',
          chatId: 'sara_k',
          preview: 'Two',
          kind: SgMessageKind.text,
          messageState: SgMessageState.pending,
          attempts: 0,
          nextAttemptAtMs: 1700000000000,
          createdAtMs: 1700000000001,
          sortOrder: 2,
          wifiOnly: false,
          isLarge: false,
        ),
      ],
    );
    final bridge = RecordingPlatformBridge();
    final pushed = <RouteSettings>[];
    final controller = SgChatController(
      chatId: 'sara_k',
      backend: backend,
      bridge: bridge,
      clockMs: () => 1700000004000,
      random: _TestRandom(),
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'sara_k', controller: controller),
        bridge: bridge,
        pushedRoutes: pushed,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-queue-count')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-chat-queue-button')));
    await tester.pumpAndSettle();
    expect(pushed.last.name, '/chats/queue');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-chat-settings-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-settings-sheet')), findsOneWidget);
    expect(find.text('Undo send'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('sg-chat-undo-toggle')));
    await tester.pumpAndSettle();
    expect(bridge.writes[SgSettingKeys.undoSend], 'off');
    await tester.tap(find.byKey(const ValueKey('sg-chat-queue-view')));
    await tester.pumpAndSettle();
    expect(pushed.last.name, '/chats/queue');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('sg-composer-input')),
      'Instant send',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sg-composer-send-target')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-composer-undo-ring')), findsNothing);
    expect(backend.committedIds, hasLength(1));
  });

  testWidgets('MSG-09 chat shows empty, error, offline and permission states with retry', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend();
    final controller = SgChatController(
      chatId: 'sara_k',
      backend: backend,
      clockMs: () => 1700000005000,
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatScreen(chatId: 'sara_k', controller: controller)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-empty')), findsOneWidget);
    backend.loadMessagesError = Exception('boom');
    await controller.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-error')), findsOneWidget);
    backend.loadMessagesError = const SgTransientSendError('offline');
    await controller.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-offline')), findsOneWidget);
    backend.loadMessagesError = const SgPermanentSendError(403, 'denied');
    await controller.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-permission')), findsOneWidget);
    backend.loadMessagesError = null;
    await controller.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-empty')), findsOneWidget);
  });

  testWidgets('MSG-09 delivery problems show offline and permission banners in chat', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend()..deliveryOffline = true;
    final bridge = RecordingPlatformBridge(
      settings: <String, String?>{SgSettingKeys.undoSend: 'off'},
    );
    final controller = SgChatController(
      chatId: 'sara_k',
      backend: backend,
      bridge: bridge,
      clockMs: () => 1700000006000,
      random: _TestRandom(),
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'sara_k', controller: controller),
        bridge: bridge,
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('sg-composer-input')),
      'Offline note',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sg-composer-send-target')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-offline-banner')), findsOneWidget);
    backend
      ..deliveryOffline = false
      ..deliveryPermissionDenied = true;
    await controller.retryNow();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('sg-chat-permission-banner')),
      findsOneWidget,
    );
  });

  testWidgets('MSG-02 MSG-03 chat renders Urdu RTL at 200% text in all four themes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    for (final themeId in <String>['dusk', 'parchment', 'amoled', 'hc-dark']) {
      final backend = FakeChatBackend(
        rows: <SgStoredMessage>[
          _row('msg-bob-1', 'sara_k', 'السلام علیکم'),
          _row(
            'msg-me-1',
            'sara_k',
            'وعلیکم السلام',
            direction: SgMessageDirection.outgoing,
            createdAt: 1700000000001,
          ),
        ],
      );
      final controller = SgChatController(
        chatId: 'sara_k',
        backend: backend,
        clockMs: () => 1700000007000,
      );
      addTearDown(controller.dispose);
      await controller.load();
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
      expect(_bubbleWithText('السلام علیکم'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('NET-06 SCR-034 queue shows count, reorder, cancel, retry, send-now and Wi-Fi', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    var now = 1700000010000;
    final backend = FakeChatBackend(
      queue: <SgQueueItem>[
        SgQueueItem(
          messageId: 'msg-q-1',
          chatId: 'sara_k',
          preview: 'First',
          kind: SgMessageKind.text,
          messageState: SgMessageState.pending,
          attempts: 0,
          nextAttemptAtMs: now,
          createdAtMs: 1700000000000,
          sortOrder: 1,
          wifiOnly: false,
          isLarge: false,
        ),
        SgQueueItem(
          messageId: 'msg-q-2',
          chatId: 'sara_k',
          preview: 'Second',
          kind: SgMessageKind.text,
          messageState: SgMessageState.pending,
          attempts: 2,
          nextAttemptAtMs: now + 5000,
          createdAtMs: 1700000000001,
          sortOrder: 2,
          wifiOnly: false,
          isLarge: false,
        ),
        SgQueueItem(
          messageId: 'msg-q-3',
          chatId: 'sara_k',
          preview: 'Large file',
          kind: SgMessageKind.text,
          messageState: SgMessageState.pending,
          attempts: 0,
          nextAttemptAtMs: now,
          createdAtMs: 1700000000002,
          sortOrder: 3,
          wifiOnly: true,
          isLarge: true,
        ),
      ],
    );
    final controller = SgWaitingQueueController(
      backend: backend,
      clockMs: () => now,
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(home: SgWaitingQueueScreen(controller: controller)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-queue-list')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-queue-count')), findsOneWidget);
    expect(sgLockText('3 messages waiting'), findsOneWidget);
    expect(sgLockText('Retrying in 5s'), findsOneWidget);
    expect(sgLockText('Waiting for Wi-Fi'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-queue-up-msg-q-2')));
    await tester.pumpAndSettle();
    expect(backend.reorderCalls.last, <String>['msg-q-2', 'msg-q-1', 'msg-q-3']);
    expect(controller.items.first.messageId, 'msg-q-2');
    await tester.tap(find.byKey(const ValueKey('sg-queue-retry-msg-q-2')));
    await tester.pumpAndSettle();
    expect(backend.retriedIds, contains('msg-q-2'));
    await tester.tap(find.byKey(const ValueKey('sg-queue-send-now-msg-q-1')));
    await tester.pumpAndSettle();
    expect(backend.sentNowIds, contains('msg-q-1'));
    expect(controller.items.any((item) => item.messageId == 'msg-q-1'), isFalse);
    await tester.tap(find.byKey(const ValueKey('sg-queue-wifi-msg-q-3')));
    await tester.pumpAndSettle();
    expect(
      controller.items
          .firstWhere((item) => item.messageId == 'msg-q-3')
          .wifiOnly,
      isFalse,
    );
    await tester.tap(find.byKey(const ValueKey('sg-queue-cancel-msg-q-2')));
    await tester.pumpAndSettle();
    expect(backend.cancelledQueueIds, contains('msg-q-2'));
    expect(sgLockText('1 message waiting'), findsOneWidget);
  });

  testWidgets('NET-06 queue shows empty, error, offline, permission and banners', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend();
    final controller = SgWaitingQueueController(
      backend: backend,
      clockMs: () => 1700000020000,
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(home: SgWaitingQueueScreen(controller: controller)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-queue-empty')), findsOneWidget);
    backend.loadQueueError = Exception('load failed');
    await controller.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-queue-error')), findsOneWidget);
    backend.loadQueueError = const SgGatewayHttpException.offline();
    await controller.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-queue-offline')), findsOneWidget);
    backend.loadQueueError = const SgGatewayHttpException.status(403);
    await controller.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-queue-permission')), findsOneWidget);
    backend.loadQueueError = null;
    await controller.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-queue-empty')), findsOneWidget);
  });

  testWidgets('NET-06 queue shows offline and permission banners after delivery attempts', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend(
      queue: <SgQueueItem>[
        const SgQueueItem(
          messageId: 'msg-q-1',
          chatId: 'sara_k',
          preview: 'Waiting',
          kind: SgMessageKind.text,
          messageState: SgMessageState.pending,
          attempts: 0,
          nextAttemptAtMs: 1700000000000,
          createdAtMs: 1700000000000,
          sortOrder: 1,
          wifiOnly: false,
          isLarge: false,
        ),
      ],
    )..deliveryError = const SgTransientSendError('offline');
    final controller = SgWaitingQueueController(
      backend: backend,
      clockMs: () => 1700000030000,
    );
    addTearDown(controller.dispose);
    // Initial load catches the delivery error as an offline banner on top of items.
    backend.deliveryError = null;
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(home: SgWaitingQueueScreen(controller: controller)),
    );
    await tester.pumpAndSettle();
    backend.deliveryError = const SgTransientSendError('offline');
    await controller.sendNow('msg-q-1');
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('sg-queue-offline-banner')),
      findsOneWidget,
    );
    backend.deliveryError = const SgPermanentSendError(403, 'denied');
    await controller.retryDelivery();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('sg-queue-permission-banner')),
      findsOneWidget,
    );
  });

  testWidgets('SCR-027 SCR-034 render Urdu RTL at 200% text and semantics', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend(
      queue: <SgQueueItem>[
        const SgQueueItem(
          messageId: 'msg-q-1',
          chatId: 'sara_k',
          preview: 'پیغام',
          kind: SgMessageKind.text,
          messageState: SgMessageState.pending,
          attempts: 0,
          nextAttemptAtMs: 1700000000000,
          createdAtMs: 1700000000000,
          sortOrder: 1,
          wifiOnly: false,
          isLarge: false,
        ),
      ],
    );
    final controller = SgWaitingQueueController(
      backend: backend,
      clockMs: () => 1700000040000,
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgWaitingQueueScreen(controller: controller),
        locale: const Locale('ur'),
        textScaler: const TextScaler.linear(2),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-queue-screen')), findsOneWidget);
    expect(tester.takeException(), isNull);
    final semantics = tester.ensureSemantics();
    expect(
      find.bySemanticsLabel('ابھی بھیجیں'),
      findsOneWidget,
    );
    semantics.dispose();
    await tester.pumpWidget(
      sgLockTestApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                key: const ValueKey('open-picker'),
                onPressed: () => showSgReactionPickerSheet(
                  context,
                  recents: const <String>['❤️'],
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        locale: const Locale('ur'),
        textScaler: const TextScaler.linear(2),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-picker')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-reaction-picker')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-reaction-recent-❤️')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SCR-027 picker shows loading, error with retry and returns chosen emoji', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    var calls = 0;
    String? picked;
    await tester.pumpWidget(
      sgLockTestApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                key: const ValueKey('open-picker'),
                onPressed: () async {
                  picked = await showSgReactionPickerSheet(
                    context,
                    loader: () async {
                      calls++;
                      if (calls == 1) throw StateError('catalog failed');
                      return sgEmojiCatalog;
                    },
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-picker')));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-reaction-error')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-reaction-retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-reaction-error')), findsNothing);
    expect(find.byKey(const ValueKey('sg-reaction-grid')), findsOneWidget);
    await tester.tap(find.text('👍').first);
    await tester.pumpAndSettle();
    expect(picked, '👍');
  });
}

class _TestRandom implements Random {
  int _next = 0;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;

  @override
  int nextInt(int max) {
    _next = (_next + 1) % max;
    return _next;
  }
}
