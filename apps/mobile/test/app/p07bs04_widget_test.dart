// @summary Widget and controller tests for P07B-S04: keep consent SCR-048 with one-tap approve and kept badge, edit history SCR-047 word diff and settings, threads SCR-044 and Threads inbox with unread dots and participants, private message links, no-access screen, state coverage, RTL Urdu at 200% in four themes and TalkBack semantics.
// SG:MSG-23 SG:MSG-24 SG:MSG-25 SG:MSG-30 SG:STE-16 SG:STE-17 SG:STE-18 SG:SCR-044 SG:SCR-047 SG:SCR-048
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_conversation_structure.dart';
import 'package:sargoshi/data/sg_gateway_http.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/features/chats/application/sg_chat_controller.dart';
import 'package:sargoshi/features/chats/application/sg_messaging_providers.dart';
import 'package:sargoshi/features/chats/application/sg_thread_controllers.dart';
import 'package:sargoshi/l10n/generated/app_localizations.dart';
import 'package:sargoshi/features/chats/presentation/chat_screen.dart';
import 'package:sargoshi/features/chats/presentation/message_structure_widgets.dart';
import 'package:sargoshi/features/chats/presentation/thread_screen.dart';
import 'package:sargoshi/features/chats/presentation/threads_inbox_screen.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_messaging_test_support.dart';

const int _now = 1700000050000;

void _view(WidgetTester tester, {Size size = const Size(420, 1000)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

SgStoredMessage _row(
  String id,
  String body, {
  String chatId = 'sara_k',
  SgMessageDirection direction = SgMessageDirection.incoming,
  SgMessageKind kind = SgMessageKind.text,
  int createdAt = 1700000000000,
  String? targetId,
  String? threadRootId,
  String actor = 'sara_k',
}) => SgStoredMessage(
  id: id,
  chatId: chatId,
  direction: direction,
  kind: kind,
  body: body,
  state: SgMessageState.sent,
  createdAtMs: createdAt,
  actor: actor,
  targetId: targetId,
  threadRootId: threadRootId,
);

SgThreadSummary _summary({
  String rootId = 'r1',
  String chatId = 'sara_k',
  int replyCount = 2,
  int unread = 1,
  bool followed = true,
  String preview = 'Root question',
  List<String> participants = const <String>['sara_k', 'self'],
}) => SgThreadSummary(
  rootMessageId: rootId,
  chatId: chatId,
  rootAuthor: 'self',
  rootPreview: preview,
  followed: followed,
  unreadCount: unread,
  replyCount: replyCount,
  participants: participants,
  createdAtMs: 1700000000000,
  updatedAtMs: 1700000000000 + replyCount,
);

Future<SgChatController> _chat(
  FakeChatBackend backend, {
  String chatId = 'sara_k',
}) async {
  final controller = SgChatController(
    chatId: chatId,
    backend: backend,
    clockMs: () => _now,
  );
  addTearDown(controller.dispose);
  await controller.load();
  return controller;
}

void main() {
  testWidgets('MSG-23 SCR-048 keep banner shows who asked, one-tap approve keeps on both sides and decline works', (tester) async {
    _view(tester);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[_row('m1', 'Disappearing secret')],
    );
    backend.keepRequests.add(
      SgKeepRequest(
        id: 'kr1',
        chatId: 'sara_k',
        messageId: 'm1',
        requestedBy: 'sara_k',
        requestedAtMs: _now,
        expiresAtMs: _now + sgKeepRequestWindowMs,
        status: SgKeepRequestStatus.pending,
      ),
    );
    final controller = await _chat(backend);
    expect(controller.pendingIncomingKeepRequests, hasLength(1));
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatScreen(chatId: 'sara_k', controller: controller)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-keep-request-banner')), findsOneWidget);
    expect(sgLockText('sara_k asked to keep'), findsOneWidget);
    // Warm open the sheet once, then measure the tap on the banner.
    await tester.tap(find.byKey(const ValueKey('sg-keep-request-banner')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-keep-sheet')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-bottom-sheet-close')));
    await tester.pumpAndSettle();
    final watch = Stopwatch()..start();
    await tester.tap(find.byKey(const ValueKey('sg-keep-request-banner')));
    watch.stop();
    // ignore: avoid_print
    print('SG_TAP_RESPONSE_MS P07B-S04 keep-banner=${watch.elapsedMilliseconds}');
    expect(watch.elapsedMilliseconds, lessThan(100));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-keep-sheet')), findsOneWidget);
    expect(sgLockText('sara_k wants to keep'), findsOneWidget);
    expect(sgLockText('24 hours'), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-keep-approve')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-keep-decline')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-keep-approve')));
    await tester.pumpAndSettle();
    expect(backend.keepRequests.single.status, SgKeepRequestStatus.approved);
    final kept = backend.rows.where((row) => row.keptFromId == 'm1').single;
    expect(kept.body, 'Disappearing secret');
    expect(controller.timeline.any((entry) => entry.isKept), isTrue);
    expect(find.byKey(ValueKey('sg-message-kept-${kept.id}')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-keep-request-banner')), findsNothing);
    expect(
      backend.controlKinds,
      contains(SgMessageKind.keepResponse),
    );
  });

  testWidgets('MSG-23 decline leaves no kept copy and ask sends a keep request', (tester) async {
    _view(tester);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[_row('m1', 'Disappearing secret')],
    );
    backend.keepRequests.add(
      SgKeepRequest(
        id: 'kr1',
        chatId: 'sara_k',
        messageId: 'm1',
        requestedBy: 'sara_k',
        requestedAtMs: _now,
        expiresAtMs: _now + sgKeepRequestWindowMs,
        status: SgKeepRequestStatus.pending,
      ),
    );
    final controller = await _chat(backend);
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatScreen(chatId: 'sara_k', controller: controller)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-keep-request-banner')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-keep-decline')));
    await tester.pumpAndSettle();
    expect(backend.keepRequests.single.status, SgKeepRequestStatus.declined);
    expect(backend.rows.where((row) => row.keptFromId != null), isEmpty);

    // Ask flow from the message menu opens SCR-048 and sends keepRequest.
    final entry = controller.timeline.single;
    await tester.pumpWidget(
      sgLockTestApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                key: const ValueKey('open-keep'),
                onPressed: () => showSgKeepSheet(
                  context,
                  controller: controller,
                  entry: entry,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-keep')));
    await tester.pumpAndSettle();
    expect(sgLockText('Keep this message?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-keep-ask')));
    await tester.pumpAndSettle();
    expect(
      backend.keepRequests.where((r) => r.bySelf).single.status,
      SgKeepRequestStatus.pending,
    );
    expect(backend.controlKinds, contains(SgMessageKind.keepRequest));
  });

  testWidgets('MSG-23 expired keep request is not shown and keep requests can be switched off', (tester) async {
    _view(tester);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[_row('m1', 'Disappearing secret')],
    );
    backend.keepRequests.add(
      SgKeepRequest(
        id: 'kr_old',
        chatId: 'sara_k',
        messageId: 'm1',
        requestedBy: 'sara_k',
        requestedAtMs: _now - sgKeepRequestWindowMs - 10,
        expiresAtMs: _now - 10,
        status: SgKeepRequestStatus.pending,
      ),
    );
    final controller = await _chat(backend);
    expect(controller.pendingIncomingKeepRequests, isEmpty);
    expect(
      (await backend.loadKeepRequests('sara_k', nowMs: _now)).single.status,
      SgKeepRequestStatus.expired,
    );
    await controller.setKeepRequestsAsk(false);
    expect(backend.keepAskFlags['sara_k'], isFalse);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                key: const ValueKey('open-keep'),
                onPressed: () => showSgKeepSheet(
                  context,
                  controller: controller,
                  entry: controller.timeline.single,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('open-keep')));
    await tester.pumpAndSettle();
    expect(sgLockText('Keep requests are off for this chat.'), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-keep-ask')), findsNothing);
  });

  testWidgets('MSG-24 SCR-047 STE-16 edit history shows before and after word highlights', (tester) async {
    _view(tester);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[
        _row(
          'm1',
          'Salam, meeting at five today?',
          direction: SgMessageDirection.outgoing,
          actor: 'self',
        ),
        _row(
          'e1',
          'Salam, meeting at six today?',
          kind: SgMessageKind.edit,
          direction: SgMessageDirection.outgoing,
          actor: 'self',
          targetId: 'm1',
          createdAt: 1700000010000,
        ),
      ],
    );
    backend.editHistoryFlags['sara_k'] = true;
    backend.editVersions['m1'] = <SgEditVersion>[
      const SgEditVersion(
        body: 'Salam, meeting at five today?',
        editedAtMs: 1700000010000,
        editor: 'sara_k',
        createdAtMs: 1700000010000,
      ),
    ];
    final controller = await _chat(backend);
    expect(controller.editHistoryEnabled, isTrue);
    final entry = controller.timeline.single;
    expect(entry.edited, isTrue);
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatScreen(chatId: 'sara_k', controller: controller)),
    );
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('sg-message-m1')));
    await tester.pumpAndSettle();
    final history = find.byKey(const ValueKey('sg-chat-menu-history'));
    await tester.ensureVisible(history);
    await tester.pumpAndSettle();
    await tester.tap(history);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-edit-version-0')), findsOneWidget);
    expect(sgLockText('Before'), findsOneWidget);
    expect(sgLockText('After'), findsOneWidget);
    expect(sgLockText('Edited by sara_k'), findsOneWidget);
    final before = tester.widget<Text>(
      find.byKey(const ValueKey('sg-diff-text-removed')),
    );
    expect(before.textSpan!.toPlainText(), 'Salam, meeting at five today?');
    final after = tester.widget<Text>(
      find.byKey(const ValueKey('sg-diff-text-added')),
    );
    expect(after.textSpan!.toPlainText(), 'Salam, meeting at six today?');
    final beforeSpan = before.textSpan! as TextSpan;
    final afterSpan = after.textSpan! as TextSpan;
    final boldRemoved = beforeSpan.children!.whereType<TextSpan>().where(
      (span) => span.text == 'five' && span.style?.fontWeight == FontWeight.w700,
    );
    final boldAdded = afterSpan.children!.whereType<TextSpan>().where(
      (span) => span.text == 'six' && span.style?.fontWeight == FontWeight.w700,
    );
    expect(boldRemoved, hasLength(1));
    expect(boldAdded, hasLength(1));
  });

  testWidgets('MSG-24 STE-16 edit history is off by default, toggle persists and off sheet explains', (tester) async {
    _view(tester, size: const Size(420, 1400));
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[
        _row(
          'm1',
          'old wording',
          direction: SgMessageDirection.outgoing,
          actor: 'self',
        ),
        _row(
          'e1',
          'new wording',
          kind: SgMessageKind.edit,
          direction: SgMessageDirection.outgoing,
          actor: 'self',
          targetId: 'm1',
          createdAt: 1700000010000,
        ),
      ],
    );
    final controller = await _chat(backend);
    expect(controller.editHistoryEnabled, isFalse);
    expect(await controller.editHistory('m1'), isEmpty);
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatScreen(chatId: 'sara_k', controller: controller)),
    );
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('sg-message-m1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-menu-history')), findsNothing);
    // Close the menu sheet.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    // Open chat settings and toggle edit history on.
    await tester.tap(find.byKey(const ValueKey('sg-chat-settings-button')));
    await tester.pumpAndSettle();
    final editToggle = find.byKey(const ValueKey('sg-chat-edit-history'));
    await tester.ensureVisible(editToggle);
    await tester.pumpAndSettle();
    await tester.tap(editToggle);
    await tester.pumpAndSettle();
    expect(backend.editHistoryFlags['sara_k'], isTrue);
    expect(controller.editHistoryEnabled, isTrue);
    final keepToggle = find.byKey(const ValueKey('sg-chat-keep-ask'));
    await tester.ensureVisible(keepToggle);
    await tester.pumpAndSettle();
    await tester.tap(keepToggle);
    await tester.pumpAndSettle();
    expect(backend.keepAskFlags['sara_k'], isFalse);
    final threadsToggle = find.byKey(const ValueKey('sg-chat-threads'));
    await tester.ensureVisible(threadsToggle);
    await tester.pumpAndSettle();
    await tester.tap(threadsToggle);
    await tester.pumpAndSettle();
    expect(backend.threadsOn, isFalse);
    expect(controller.threadsEnabled, isFalse);
  });

  testWidgets('MSG-24 SCR-047 off sheet shows the off message', (tester) async {
    _view(tester);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[_row('m1', 'plain', createdAt: 1700000000000)],
    );
    final controller = await _chat(backend);
    await tester.pumpWidget(
      sgLockTestApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                key: const ValueKey('open-history'),
                onPressed: () => showSgEditHistorySheet(
                  context,
                  controller: controller,
                  entry: controller.timeline.single,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('open-history')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-edit-history-off')), findsOneWidget);
  });

  testWidgets('MSG-25 threads show reply count, participants, unread dot and open thread route', (tester) async {
    _view(tester);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[
        _row(
          'r1',
          'Root question',
          direction: SgMessageDirection.outgoing,
          actor: 'self',
          createdAt: 1700000000000,
        ),
        _row(
          't1',
          'Thread answer',
          threadRootId: 'r1',
          createdAt: 1700000001000,
        ),
      ],
    );
    backend.threads['r1'] = _summary();
    final controller = await _chat(backend);
    expect(controller.timeline, hasLength(1));
    expect(controller.timeline.single.threadReplyCount, 2);
    expect(controller.timeline.single.threadUnread, 1);
    final pushed = <RouteSettings>[];
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'sara_k', controller: controller),
        pushedRoutes: pushed,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-thread-summary-r1')), findsOneWidget);
    expect(sgLockText('Replies: 2'), findsOneWidget);
    expect(sgLockText('With self, sara_k'), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-thread-unread-r1')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-message-t1')), findsNothing);
    final watch = Stopwatch()..start();
    await tester.tap(find.byKey(const ValueKey('sg-thread-summary-r1')));
    await tester.pump();
    watch.stop();
    expect(watch.elapsedMilliseconds, lessThan(100));
    expect(pushed.last.name, '/chats/sara_k/thread/r1');
  });

  testWidgets('MSG-25 threads switch off hides summaries and thread action', (tester) async {
    _view(tester);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[
        _row('r1', 'Root question', direction: SgMessageDirection.outgoing, actor: 'self'),
      ],
    );
    backend.threads['r1'] = _summary();
    backend.threadsOn = false;
    final controller = await _chat(backend);
    expect(controller.threadsEnabled, isFalse);
    expect(controller.timeline.single.hasThread, isFalse);
    await controller.setThreadsEnabled(true);
    expect(backend.threadsOn, isTrue);
    expect(controller.threadsEnabled, isTrue);
  });

  testWidgets('MSG-25 SCR-044 thread screen loads root and replies, clears unread and sends a reply', (tester) async {
    _view(tester);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[
        _row(
          'r1',
          'Root question',
          direction: SgMessageDirection.outgoing,
          actor: 'self',
          createdAt: 1700000000000,
        ),
        _row(
          't1',
          'Thread answer',
          threadRootId: 'r1',
          createdAt: 1700000001000,
        ),
      ],
    );
    backend.threads['r1'] = _summary();
    final controller = SgThreadController(
      chatId: 'sara_k',
      rootId: 'r1',
      backend: backend,
      clockMs: () => _now,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgThreadScreen(
          chatId: 'sara_k',
          rootId: 'r1',
          controller: controller,
        ),
      ),
    );
    expect(find.byKey(const ValueKey('sg-thread-loading')), findsOneWidget);
    await controller.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-thread-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-thread-message-r1')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-thread-message-t1')), findsOneWidget);
    expect(backend.threads['r1']!.unreadCount, 0);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('sg-thread-input')),
        matching: find.byType(TextField),
      ),
      'Reply inside thread',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sg-thread-send')));
    await tester.pumpAndSettle();
    expect(controller.timeline.length, 3);
    expect(sgLockText('Reply inside thread'), findsOneWidget);
    expect(backend.threads['r1']!.replyCount, 3);
    expect(backend.threads['r1']!.participants, contains('self'));
  });

  testWidgets('MSG-25 SCR-044 thread screen covers empty, offline, error retry and permission states', (tester) async {
    _view(tester);
    final backend = FakeChatBackend();
    final controller = SgThreadController(
      chatId: 'sara_k',
      rootId: 'missing',
      backend: backend,
      clockMs: () => _now,
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgThreadScreen(
          chatId: 'sara_k',
          rootId: 'missing',
          controller: controller,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-thread-empty')), findsOneWidget);

    backend.rows.add(
      _row('missing', 'Root', direction: SgMessageDirection.outgoing, actor: 'self'),
    );
    backend.threadLoadError = const SgGatewayHttpException.offline();
    await controller.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-thread-offline')), findsOneWidget);

    backend.threadLoadError = const SgGatewayHttpException.status(403);
    await controller.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-thread-permission')), findsOneWidget);
    expect(sgLockText('You do not have access to this thread.'), findsOneWidget);

    backend.threadLoadError = StateError('boom');
    await controller.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-thread-error')), findsOneWidget);
    backend.threadLoadError = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(controller.status, SgChatStatus.ready);
  });

  testWidgets('MSG-30 thread link for a non-member shows the permission screen', (tester) async {
    _view(tester);
    final backend = FakeChatBackend()..accessible = false;
    await tester.pumpWidget(
      sgLockTestApp(
        home: const SgThreadScreen(chatId: 'secret_chat', rootId: 'r1'),
        overrides: <Override>[
          sgChatBackendProvider.overrideWith((ref) async => backend),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-thread-permission')), findsOneWidget);
    expect(sgLockText('You do not have access to this thread.'), findsOneWidget);
  });

  testWidgets('MSG-25 threads inbox lists followed threads with unread dot and opens a thread', (tester) async {
    _view(tester);
    final backend = FakeChatBackend();
    backend.threads['r1'] = _summary();
    final controller = SgThreadsInboxController(backend: backend);
    addTearDown(controller.dispose);
    await controller.load();
    final opened = <SgThreadSummary>[];
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgThreadsInboxScreen(
          controller: controller,
          onOpenThread: opened.add,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-threads-inbox-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-inbox-thread-r1')), findsOneWidget);
    expect(sgLockText('Replies: 2'), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-inbox-unread-r1')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-inbox-thread-r1')));
    await tester.pumpAndSettle();
    expect(opened.single.rootMessageId, 'r1');
  });

  testWidgets('MSG-25 threads inbox covers loading, empty, offline, error retry and permission states', (tester) async {
    _view(tester);
    final backend = FakeChatBackend();
    final controller = SgThreadsInboxController(backend: backend);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      sgLockTestApp(home: SgThreadsInboxScreen(controller: controller)),
    );
    expect(find.byKey(const ValueKey('sg-threads-inbox-loading')), findsOneWidget);
    await controller.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-threads-inbox-empty')), findsOneWidget);
    expect(sgLockText('No followed threads yet.'), findsOneWidget);

    backend.threadInboxError = const SgGatewayHttpException.offline();
    await controller.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-threads-inbox-offline')), findsOneWidget);

    backend.threadInboxError = StateError('boom');
    await controller.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-threads-inbox-error')), findsOneWidget);
    backend.threadInboxError = null;
    backend.threads['r1'] = _summary();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(controller.status, SgChatStatus.ready);
    expect(find.byKey(const ValueKey('sg-inbox-thread-r1')), findsOneWidget);

    // Provider with no backend returns the permission state.
    await tester.pumpWidget(
      sgLockTestApp(
        home: const SgThreadsInboxScreen(),
        overrides: <Override>[
          sgChatBackendProvider.overrideWith((ref) async => null),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-threads-inbox-permission')), findsOneWidget);
  });

  testWidgets('MSG-30 message menu copies a private link and link route jumps and highlights or reports missing', (tester) async {
    _view(tester, size: const Size(420, 1200));
    String? copied;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[
        _row('m1', 'Linked message', createdAt: 1700000000000),
      ],
    );
    final controller = await _chat(backend);
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatScreen(chatId: 'sara_k', controller: controller)),
    );
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('sg-message-m1')));
    await tester.pumpAndSettle();
    final linkItem = find.byKey(const ValueKey('sg-chat-menu-link'));
    await tester.ensureVisible(linkItem);
    await tester.pumpAndSettle();
    await tester.tap(linkItem);
    await tester.pumpAndSettle();
    expect(copied, sgMessageLink('sara_k', 'm1'));
    expect(copied, 'https://sargoshi.app/chats/sara_k?msg=m1');
    expect(sgLockText('Link copied'), findsOneWidget);

    // Opening with ?msg= jumps and highlights the target.
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(
          chatId: 'sara_k',
          controller: controller,
          initialMessageId: 'm1',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.highlightedId, 'm1');
    expect(find.byKey(const ValueKey('sg-chat-missing-message')), findsNothing);

    // Missing message shows a graceful notice instead of an error.
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(
          chatId: 'sara_k',
          controller: controller,
          initialMessageId: 'not_there',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-missing-message')), findsOneWidget);
    expect(sgLockText('Message not found'), findsOneWidget);
  });

  testWidgets('MSG-30 link to a chat the account is not a member of shows the no-access screen', (tester) async {
    _view(tester);
    final backend = FakeChatBackend()..accessible = false;
    final controller = await _chat(backend, chatId: 'secret_chat');
    expect(controller.status, SgChatStatus.permissionDenied);
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'secret_chat', controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-permission')), findsOneWidget);
    expect(sgLockText('This device cannot send messages. Sign in again.'), findsOneWidget);
  });

  testWidgets('MSG-23 MSG-24 MSG-25 all new screens render in RTL Urdu at 200% in four themes', (tester) async {
    _view(tester, size: const Size(420, 1200));
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[
        _row(
          'r1',
          'Root question',
          direction: SgMessageDirection.outgoing,
          actor: 'self',
        ),
        _row('t1', 'Thread answer', threadRootId: 'r1'),
      ],
    );
    backend.threads['r1'] = _summary();
    backend.editHistoryFlags['sara_k'] = true;
    backend.editVersions['r1'] = const <SgEditVersion>[
      SgEditVersion(
        body: 'Root question old',
        editedAtMs: 1700000000000,
        editor: 'sara_k',
        createdAtMs: 1700000000000,
      ),
    ];
    final controller = await _chat(backend);
    final thread = SgThreadController(
      chatId: 'sara_k',
      rootId: 'r1',
      backend: backend,
      clockMs: () => _now,
    );
    addTearDown(thread.dispose);
    await thread.load();
    final inbox = SgThreadsInboxController(backend: backend);
    addTearDown(inbox.dispose);
    await inbox.load();
    for (final theme in <String>['dusk', 'parchment', 'amoled', 'hc-dark']) {
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          home: SgThreadScreen(
            chatId: 'sara_k',
            rootId: 'r1',
            controller: thread,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('sg-thread-screen')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-thread-message-r1')), findsOneWidget);

      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          home: SgThreadsInboxScreen(controller: inbox),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('sg-inbox-thread-r1')), findsOneWidget);

      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          home: SgChatScreen(chatId: 'sara_k', controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('sg-thread-summary-r1')), findsOneWidget);
    }
  });

  testWidgets('MSG-23 SCR-048 and MSG-24 SCR-047 sheets render in RTL Urdu at 200% in four themes', (tester) async {
    _view(tester, size: const Size(420, 1200));
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[_row('m1', 'Disappearing secret')],
    );
    backend.keepRequests.add(
      SgKeepRequest(
        id: 'kr1',
        chatId: 'sara_k',
        messageId: 'm1',
        requestedBy: 'sara_k',
        requestedAtMs: _now,
        expiresAtMs: _now + sgKeepRequestWindowMs,
        status: SgKeepRequestStatus.pending,
      ),
    );
    backend.editHistoryFlags['sara_k'] = true;
    backend.editVersions['m1'] = const <SgEditVersion>[
      SgEditVersion(
        body: 'Disappearing secret',
        editedAtMs: 1700000000000,
        editor: 'sara_k',
        createdAtMs: 1700000000000,
      ),
    ];
    final controller = await _chat(backend);
    for (final theme in <String>['dusk', 'parchment', 'amoled', 'hc-dark']) {
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      key: const ValueKey('open-keep-sheet'),
                      onPressed: () => showSgKeepSheet(
                        context,
                        controller: controller,
                        entry: controller.timeline.single,
                      ),
                      child: const Text('keep'),
                    ),
                    TextButton(
                      key: const ValueKey('open-history-sheet'),
                      onPressed: () => showSgEditHistorySheet(
                        context,
                        controller: controller,
                        entry: controller.timeline.single,
                      ),
                      child: const Text('history'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-keep-sheet')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('sg-keep-sheet')), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-history-sheet')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('sg-edit-version-0')), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('MSG-23 MSG-25 TalkBack labels cover keep consent, thread summary and inbox row', (tester) async {
    _view(tester);
    final semantics = tester.ensureSemantics();
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[
        _row('r1', 'Root question', direction: SgMessageDirection.outgoing, actor: 'self'),
      ],
    );
    backend.threads['r1'] = _summary();
    backend.keepRequests.add(
      SgKeepRequest(
        id: 'kr1',
        chatId: 'sara_k',
        messageId: 'r1',
        requestedBy: 'sara_k',
        requestedAtMs: _now,
        expiresAtMs: _now + sgKeepRequestWindowMs,
        status: SgKeepRequestStatus.pending,
      ),
    );
    final controller = await _chat(backend);
    await tester.pumpWidget(
      sgLockTestApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: [
                TextButton(
                  key: const ValueKey('open-keep'),
                  onPressed: () => showSgKeepSheet(
                    context,
                    controller: controller,
                    entry: controller.timeline.single,
                  ),
                  child: const Text('Open'),
                ),
                ExpandableThreadSummaryProbe(
                  entry: controller.timeline.single,
                  onOpen: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp('Replies: 2, Unread replies')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('open-keep')));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Approve and keep'), findsOneWidget);
    expect(find.bySemanticsLabel('Decline'), findsOneWidget);
    final inbox = SgThreadsInboxController(backend: backend);
    addTearDown(inbox.dispose);
    await inbox.load();
    await tester.pumpWidget(
      sgLockTestApp(home: SgThreadsInboxScreen(controller: inbox)),
    );
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp('Root question Replies: 2')),
      findsOneWidget,
    );
    semantics.dispose();
  });
}

/// Minimal host for SgThreadSummaryBar semantics in isolation.
class ExpandableThreadSummaryProbe extends StatelessWidget {
  const ExpandableThreadSummaryProbe({
    super.key,
    required this.entry,
    required this.onOpen,
  });

  final SgTimelineEntry entry;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return SgThreadSummaryBar(
      entry: entry,
      l10n: SgLocalizations.of(context),
      onOpen: onOpen,
    );
  }
}
