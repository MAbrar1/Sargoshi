// @summary Widget tests for P07A-S03: draft badge and draft restore, receipt glyph with timeline, typing indicator throttle, activity indicators, peer local time, link preview cards, settings toggles, RTL and tap response.
// SG:MSG-05 SG:MSG-06 SG:MSG-07 SG:MSG-08 SG:MSG-33 SG:MSG-37 SG:STB-08 SG:STB-25 SG:STE-42
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_chat_list_models.dart';
import 'package:sargoshi/data/sg_link_preview.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/features/chats/application/sg_chat_controller.dart';
import 'package:sargoshi/features/chats/application/sg_chat_list_controller.dart';
import 'package:sargoshi/features/chats/presentation/chat_list_screen.dart';
import 'package:sargoshi/features/chats/presentation/chat_screen.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_chat_list_test_support.dart';
import '../support/sg_messaging_test_support.dart';
import '../support/sg_test_support.dart';

const int _now = 1700000000000;

void _view(WidgetTester tester, {Size size = const Size(420, 1000)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

SgStoredMessage _msg(
  String id, {
  SgMessageDirection direction = SgMessageDirection.outgoing,
  SgMessageState state = SgMessageState.sent,
  String body = 'Salam',
  int createdAt = _now,
  int? deliveredAt,
  int? readAt,
}) => SgStoredMessage(
  id: id,
  chatId: 'sara_k',
  direction: direction,
  kind: SgMessageKind.text,
  body: body,
  state: state,
  createdAtMs: createdAt,
  deliveredAtMs: deliveredAt,
  readAtMs: readAt,
);

Future<void> _openAndToggle(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(const ValueKey('sg-chat-settings-button')));
  await tester.pumpAndSettle();
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
  Navigator.of(
    tester.element(find.byKey(const ValueKey('sg-chat-settings-sheet'))),
  ).pop();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('MSG-05 chat list shows the draft badge and the chat restores and saves drafts', (
    tester,
  ) async {
    _view(tester);
    final listBackend = FakeChatListBackend(
      chats: <SgChatSummary>[
        testChat('sara_k', title: 'Sara', preview: 'Hi', hasDraft: true),
      ],
    );
    final listController = SgChatListController(
      backend: listBackend,
      clockMs: () => _now,
    );
    addTearDown(listController.dispose);
    await listController.load();
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatListScreen(controller: listController)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-draft-sara_k')), findsOneWidget);
    expect(find.text('Draft'), findsOneWidget);

    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[
        _msg('msg-in-0001', direction: SgMessageDirection.incoming),
      ],
    );
    backend.drafts['sara_k'] = const SgStoredDraft(
      chatId: 'sara_k',
      text: 'Hello world',
      replyToId: null,
      attachments: <String>['att-1'],
      cursorOffset: 4,
      selectionBase: 2,
      selectionExtent: 8,
      updatedAtMs: _now,
    );
    final bridge = RecordingPlatformBridge(
      settings: <String, String?>{SgSettingKeys.undoSend: 'off'},
    );
    final controller = SgChatController(
      chatId: 'sara_k',
      backend: backend,
      bridge: bridge,
      clockMs: () => _now,
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'sara_k', controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    final editable = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const ValueKey('sg-composer-input')),
        matching: find.byType(EditableText),
      ),
    );
    expect(editable.controller.text, 'Hello world');
    expect(editable.controller.selection.baseOffset, 2);
    expect(editable.controller.selection.extentOffset, 8);
    expect(controller.draftAttachments, <String>['att-1']);

    await tester.enterText(
      find.byKey(const ValueKey('sg-composer-input')),
      'New draft text',
    );
    await tester.pump();
    await controller.flushDraft();
    expect(backend.drafts['sara_k']!.text, 'New draft text');
    expect(backend.drafts['sara_k']!.cursorOffset, greaterThan(0));

    await tester.tap(find.byKey(const ValueKey('sg-composer-send-target')));
    await tester.pumpAndSettle();
    expect(backend.drafts.containsKey('sara_k'), isFalse);
    await controller.flushDraft();
    expect(backend.insertedIds, hasLength(1));
  });

  testWidgets('MSG-06 receipt glyph opens a long-press timeline and the receipts toggle hides it', (
    tester,
  ) async {
    _view(tester);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[
        _msg(
          'msg-out-0001',
          state: SgMessageState.read,
          deliveredAt: _now + 1000,
          readAt: _now + 2000,
        ),
      ],
    );
    final controller = SgChatController(
      chatId: 'sara_k',
      backend: backend,
      clockMs: () => _now + 3000,
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'sara_k', controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    final glyph = find.byKey(
      const ValueKey('sg-message-receipt-msg-out-0001'),
    );
    expect(glyph, findsOneWidget);
    expect(find.text('Read'), findsNothing);
    await tester.longPress(glyph);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-receipt-timeline')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-receipt-sent')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('sg-receipt-delivered')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('sg-receipt-read')), findsOneWidget);
    Navigator.of(
      tester.element(find.byKey(const ValueKey('sg-receipt-timeline'))),
    ).pop();
    await tester.pumpAndSettle();
    await _openAndToggle(tester, 'sg-chat-receipts-toggle');
    expect(backend.overrides['chat:sara_k:read_receipts'], isFalse);
    expect(glyph, findsNothing);
  });

  testWidgets('MSG-07 typing indicator shows up to two names, sends at most once per three seconds and follows the toggle', (
    tester,
  ) async {
    _view(tester);
    var now = _now;
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[_msg('msg-in-0001')],
    )..activities = <SgChatActivity>[
        SgChatActivity(
          actor: 'sara_k',
          kind: 'typing',
          updatedAtMs: now,
          expiresAtMs: now + 10000,
        ),
        SgChatActivity(
          actor: 'bilal',
          kind: 'typing',
          updatedAtMs: now,
          expiresAtMs: now + 10000,
        ),
        SgChatActivity(
          actor: 'ayesha',
          kind: 'typing',
          updatedAtMs: now,
          expiresAtMs: now + 10000,
        ),
      ];
    final controller = SgChatController(
      chatId: 'sara_k',
      backend: backend,
      clockMs: () => now,
    );
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.typingNames, <String>['sara_k', 'bilal']);
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'sara_k', controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-typing')), findsOneWidget);
    expect(find.textContaining('sara_k'), findsWidgets);

    await controller.notifyTyping();
    now += 1000;
    await controller.notifyTyping();
    expect(backend.typingCalls, <int>[_now]);
    now += 2000;
    await controller.notifyTyping();
    expect(backend.typingCalls, <int>[_now, _now + 3000]);

    await _openAndToggle(tester, 'sg-chat-typing-toggle');
    expect(backend.overrides['chat:sara_k:typing_indicator'], isFalse);
    expect(find.byKey(const ValueKey('sg-chat-typing')), findsNothing);
    now += 10000;
    await controller.notifyTyping();
    expect(backend.typingCalls, hasLength(2));
  });

  testWidgets('MSG-33 MSG-37 activity indicators, peer local time and quiet-hours hint follow the toggles', (
    tester,
  ) async {
    _view(tester);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[_msg('msg-in-0001')],
    )
      ..activities = <SgChatActivity>[
        SgChatActivity(
          actor: 'sara_k',
          kind: 'recording',
          updatedAtMs: _now,
          expiresAtMs: _now + 10000,
        ),
      ]
      ..conversationInfo = const SgConversationInfo(
        peerUtcOffsetMin: 300,
        peerQuietStartMin: 1320,
        peerQuietEndMin: 360,
      );
    final controller = SgChatController(
      chatId: 'sara_k',
      backend: backend,
      clockMs: () => _now,
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'sara_k', controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-activity')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-chat-local-time')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-chat-quiet-hours')), findsOneWidget);
    expect(find.text('Quiet hours now'), findsOneWidget);

    await _openAndToggle(tester, 'sg-chat-activity-recording-toggle');
    expect(backend.overrides['chat:sara_k:activity_recording'], isFalse);
    expect(find.byKey(const ValueKey('sg-chat-activity')), findsNothing);

    await _openAndToggle(tester, 'sg-chat-local-time-toggle');
    expect(backend.overrides['chat:sara_k:show_local_time'], isFalse);
    expect(find.byKey(const ValueKey('sg-chat-local-time')), findsNothing);
    expect(find.byKey(const ValueKey('sg-chat-quiet-hours')), findsNothing);
  });

  testWidgets('MSG-08 STB-08 link preview card shows safe links, collapses unsafe links and follows the toggle', (
    tester,
  ) async {
    _view(tester);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[_msg('msg-in-0001')],
    );
    final controller = SgChatController(
      chatId: 'sara_k',
      backend: backend,
      clockMs: () => _now,
    );
    addTearDown(controller.dispose);
    await controller.load();
    controller.linkPreview = const SgLinkPreview(
      url: 'https://example.com/story',
      title: 'Example title',
      description: 'Example description',
      safe: true,
    );
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'sara_k', controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-link-preview')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('sg-link-preview-safe')),
      findsOneWidget,
    );
    expect(find.text('Example title'), findsOneWidget);

    await _openAndToggle(tester, 'sg-chat-link-preview-toggle');
    expect(backend.overrides['chat:sara_k:link_previews'], isFalse);
    expect(find.byKey(const ValueKey('sg-link-preview')), findsNothing);

    // Unsafe links stay collapsed until tapped; measure the expand tap.
    controller.linkPreviewsEnabled = true;
    controller.linkPreview = const SgLinkPreview(
      url: 'http://example.com/unsafe',
      title: 'Unsafe title',
      description: '',
      safe: false,
    );
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'sara_k', controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('sg-link-preview-unsafe')),
      findsOneWidget,
    );
    expect(find.text('Unsafe title'), findsNothing);
    final watch = Stopwatch()..start();
    await tester.tap(find.byKey(const ValueKey('sg-link-preview-expand')));
    watch.stop();
    await tester.pumpAndSettle();
    expect(watch.elapsedMilliseconds, lessThan(100));
    expect(find.text('Unsafe title'), findsOneWidget);
  });

  testWidgets('MSG-05 MSG-07 MSG-08 MSG-33 MSG-37 new chat signals render Urdu RTL at 200% text in four themes with semantics', (
    tester,
  ) async {
    _view(tester, size: const Size(420, 1200));
    for (final themeId in <String>['dusk', 'parchment', 'amoled', 'hc-dark']) {
      final backend = FakeChatBackend(
        rows: <SgStoredMessage>[
          _msg(
            'msg-in-0001',
            direction: SgMessageDirection.incoming,
            body: 'السلام علیکم',
          ),
          _msg(
            'msg-out-0001',
            state: SgMessageState.read,
            deliveredAt: _now + 1000,
            readAt: _now + 2000,
          ),
        ],
      )
        ..activities = <SgChatActivity>[
          SgChatActivity(
            actor: 'سارا',
            kind: 'typing',
            updatedAtMs: _now,
            expiresAtMs: _now + 10000,
          ),
        ]
        ..conversationInfo = const SgConversationInfo(
          peerUtcOffsetMin: 300,
          peerQuietStartMin: 1320,
          peerQuietEndMin: 360,
        )
        ..drafts['sara_k'] = const SgStoredDraft(
          chatId: 'sara_k',
          text: 'ڈرافٹ',
          replyToId: null,
          attachments: <String>[],
          cursorOffset: 5,
          selectionBase: 0,
          selectionExtent: 5,
          updatedAtMs: _now,
        );
      final controller = SgChatController(
        chatId: 'sara_k',
        backend: backend,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      controller.linkPreview = const SgLinkPreview(
        url: 'https://example.com/a',
        title: 'عنوان',
        description: 'تفصیل',
        safe: true,
      );
      final handle = tester.ensureSemantics();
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
      expect(find.byKey(const ValueKey('sg-chat-typing')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('sg-message-receipt-msg-out-0001')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('sg-chat-local-time')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-link-preview')), findsOneWidget);
      expect(tester.takeException(), isNull);
      handle.dispose();
    }
  });
}
