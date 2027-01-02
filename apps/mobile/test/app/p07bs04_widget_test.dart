// @summary Widget and controller tests for P07B-S04: edit history sheet (diff, off, locked, offline, error), Keep consent sheet (ask, approve, decline, disabled), side thread SCR-044 (root, replies, participants, unread, follow, send, states), Threads inbox, message link screen (open, no access, error), RTL Urdu at 200% in four themes, and tap response under 100 ms.
// SG:MSG-23 SG:MSG-24 SG:MSG-25 SG:MSG-30 SG:STE-16 SG:STE-17 SG:STE-18 SG:SCR-044 SG:SCR-047 SG:SCR-048
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_message_structure.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/features/chats/application/sg_message_structure_controller.dart';
import 'package:sargoshi/features/chats/presentation/message_link_screen.dart';
import 'package:sargoshi/features/chats/presentation/message_structure_widgets.dart';
import 'package:sargoshi/features/chats/presentation/thread_screen.dart';
import 'package:sargoshi/features/chats/presentation/threads_inbox_screen.dart';
import 'package:sargoshi/shared/sg_bidi_text.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_structure_test_support.dart';

const int _now = 1700000000000;

void _view(WidgetTester tester, {Size size = const Size(420, 1200)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

SgStoredMessage _msg(
  String id,
  String chatId,
  String body, {
  SgMessageDirection direction = SgMessageDirection.incoming,
  int createdAtMs = 100,
  String? threadRootId,
}) => SgStoredMessage(
  id: id,
  chatId: chatId,
  direction: direction,
  kind: SgMessageKind.text,
  body: body,
  state: SgMessageState.sent,
  createdAtMs: createdAtMs,
  threadRootId: threadRootId,
);

SgTimelineEntry _entry(
  String id,
  String text, {
  bool edited = true,
  bool keptCopy = false,
  SgMessageDirection direction = SgMessageDirection.incoming,
}) => SgTimelineEntry(
  id: id,
  direction: direction,
  text: text,
  timeMs: _now,
  state: SgMessageState.sent,
  edited: edited,
  isTombstone: false,
  keptCopy: keptCopy,
);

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
    test('MSG-24 STE-16 edit history controller respects setting, rules lock and errors', () async {
      final backend = FakeStructureBackend();
      final controller = SgStructureController(
        backend: backend,
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);

      // STE-16 default Off.
      await controller.loadSettings();
      expect(controller.editHistoryEnabled, isFalse);
      await controller.loadEditHistory('m1');
      expect(controller.editStatus, SgStructureStatus.empty);
      expect(controller.editErrorCode, 'edit_history_off');

      // On: versions load.
      await controller.setEditHistoryEnabled(true);
      expect(backend.calls, contains('editHistory:sara=true'));
      backend.edits['m1'] = <SgMessageEdit>[
        SgMessageEdit(
          messageId: 'm1',
          chatId: 'sara',
          version: 1,
          body: 'old text',
          editedAtMs: _now - 1000,
        ),
      ];
      await controller.loadEditHistory('m1');
      expect(controller.editStatus, SgStructureStatus.ready);
      expect(controller.edits.single.body, 'old text');

      // Message Rules lock defeats edit history.
      await controller.loadEditHistory('m1', locked: true);
      expect(controller.editStatus, SgStructureStatus.permissionDenied);
      expect(controller.editErrorCode, 'rules_locked');

      // Offline and error states.
      backend.loadEditsError = const SgStructureOfflineSignal();
      await controller.loadEditHistory('m1');
      expect(controller.editStatus, SgStructureStatus.offline);
      backend.loadEditsError = Exception('boom');
      await controller.loadEditHistory('m1');
      expect(controller.editStatus, SgStructureStatus.error);
      backend.loadEditsError = null;
      await controller.loadEditHistory('m1');
      expect(controller.editStatus, SgStructureStatus.ready);
    });

    test('MSG-23 STE-17 keep controller asks, approves, declines and reports errors', () async {
      final backend = FakeStructureBackend();
      final controller = SgStructureController(
        backend: backend,
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.loadSettings();
      expect(controller.keepAllowed, isTrue);

      await controller.requestKeep('m1', 7 * 24 * 60 * 60);
      expect(controller.keepStatus, SgStructureStatus.ready);
      expect(controller.keepRequest!.askedBySelf, isTrue);
      expect(controller.keepRequest!.isPending, isTrue);

      // The asker cannot approve their own request.
      await controller.decideKeep(controller.keepRequest!, true);
      expect(controller.keepStatus, SgStructureStatus.permissionDenied);
      expect(controller.keepErrorCode, 'not_decider');
      expect(controller.keepRequest!.isPending, isTrue);

      // The sender's answer arrives and records the decision on this device.
      await controller.recordKeepDecision('m1', true);
      expect(controller.keepRequest!.isApproved, isTrue);
      expect(controller.keepStatus, SgStructureStatus.ready);

      // Sender-side decision record.
      await controller.requestKeep('m2', 0);
      await controller.recordKeepDecision('m2', false);
      expect(controller.keepRequest!.state, SgKeepRequestState.declined);

      await controller.loadKeep('m1');
      expect(controller.keepRequest!.isApproved, isTrue);

      backend.keepError = const SgStructureOfflineSignal();
      await controller.loadKeep('m3');
      expect(controller.keepStatus, SgStructureStatus.offline);
      backend.keepError = null;
      await controller.loadKeep('m3');
      expect(controller.keepRequest, isNull);
      expect(controller.keepStatus, SgStructureStatus.ready);

      await controller.setKeepAllowed(false);
      expect(backend.keepEnabled['sara'], isFalse);
    });

    test('MSG-30 link controller creates, loads and reports errors', () async {
      final backend = FakeStructureBackend();
      final controller = SgStructureController(
        backend: backend,
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.createLink('m1');
      expect(controller.linkStatus, SgStructureStatus.ready);
      expect(controller.link!.token, 'tok1');
      expect(controller.link!.url, endsWith('/m/tok1'));

      backend.linkError = const SgStructureOfflineSignal();
      await controller.createLink('m1');
      expect(controller.linkStatus, SgStructureStatus.offline);
      backend.linkError = Exception('boom');
      await controller.createLink('m1');
      expect(controller.linkStatus, SgStructureStatus.error);
    });

    test('MSG-25 thread controller loads, reads, replies, follows and handles states', () async {
      final backend = FakeStructureBackend();
      backend.putThread(
        chatId: 'sara',
        rootMessageId: 'm_root',
        root: _msg('m_root', 'sara', 'dinner plan'),
        replies: <SgStoredMessage>[
          _msg('r1', 'sara', 'I can bring dessert', createdAtMs: 200),
        ],
      );
      final controller = SgThreadController(
        backend: backend,
        chatId: 'sara',
        rootMessageId: 'm_root',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);

      await controller.load(markRead: true);
      expect(controller.status, SgStructureStatus.ready);
      expect(controller.view!.replies, hasLength(1));
      expect(controller.view!.unread, isFalse);
      expect(controller.view!.lastReadAtMs, _now);

      expect(await controller.sendReply('   '), isFalse);
      expect(await controller.sendReply('see you at eight'), isTrue);
      expect(controller.view!.replies, hasLength(2));
      expect(controller.view!.replies.last.body, 'see you at eight');

      expect(controller.view!.followed, isTrue);
      await controller.toggleFollow();
      expect(backend.calls, contains('follow:sara|m_root=false'));
      expect(controller.view!.followed, isFalse);

      backend.sendError = const SgStructureOfflineSignal();
      expect(await controller.sendReply('offline reply'), isFalse);
      expect(controller.status, SgStructureStatus.offline);
      backend.sendError = null;

      backend.loadThreadError = Exception('boom');
      await controller.load();
      expect(controller.status, SgStructureStatus.error);
      backend.loadThreadError = null;
      final missing = SgThreadController(
        backend: backend,
        chatId: 'sara',
        rootMessageId: 'missing',
      );
      addTearDown(missing.dispose);
      await missing.load();
      expect(missing.status, SgStructureStatus.error);
      expect(missing.errorCode, 'thread_not_found');
    });

    test('MSG-25 inbox controller loads followed threads, empty, error and offline', () async {
      final backend = FakeStructureBackend();
      final controller = SgThreadsInboxController(backend: backend);
      addTearDown(controller.dispose);
      await controller.load();
      expect(controller.status, SgStructureStatus.empty);

      backend.putThread(
        chatId: 'sara',
        rootMessageId: 'm_root',
        root: _msg('m_root', 'sara', 'dinner plan'),
        replies: <SgStoredMessage>[_msg('r1', 'sara', 'reply', createdAtMs: 200)],
        followed: true,
      );
      await controller.load();
      expect(controller.status, SgStructureStatus.ready);
      expect(controller.items.single.rootMessageId, 'm_root');
      expect(controller.items.single.replyCount, 1);

      backend.listError = const SgStructureOfflineSignal();
      await controller.load();
      expect(controller.status, SgStructureStatus.offline);
      backend.listError = Exception('boom');
      await controller.load();
      expect(controller.status, SgStructureStatus.error);
    });
  });

  group('thread view SCR-044', () {
    testWidgets('MSG-25 SCR-044 renders root, replies, participants, follow, unread and sends a reply', (tester) async {
      _view(tester);
      final backend = FakeStructureBackend();
      backend.putThread(
        chatId: 'sara',
        rootMessageId: 'm_root',
        root: _msg('m_root', 'sara', 'dinner plan', createdAtMs: 100),
        replies: <SgStoredMessage>[
          _msg('r1', 'sara', 'I can bring dessert', createdAtMs: 200),
        ],
        followed: true,
      );
      final controller = SgThreadController(
        backend: backend,
        chatId: 'sara',
        rootMessageId: 'm_root',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgThreadScreen(
            chatId: 'sara',
            rootMessageId: 'm_root',
            controller: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-thread-screen')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-thread-root')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-thread-reply-r1')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-thread-participants')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-thread-follow')), findsOneWidget);
      expect(controller.view!.unread, isFalse);

      await tester.tap(find.byKey(const ValueKey('sg-thread-follow')));
      await tester.pumpAndSettle();
      expect(controller.view!.followed, isFalse);

      final input = find.byKey(const ValueKey('sg-thread-input'));
      await tester.enterText(input, 'see you at eight');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('sg-thread-send')));
      await tester.pumpAndSettle();
      expect(find.text('see you at eight'), findsOneWidget);
      expect(controller.view!.replies, hasLength(2));
    });

    testWidgets('MSG-25 SCR-044 shows loading, empty, offline, error, not found and retry', (tester) async {
      _view(tester);
      final backend = FakeStructureBackend();
      final gate = Completer<void>();
      backend.loadThreadGate = gate;
      final controller = SgThreadController(
        backend: backend,
        chatId: 'sara',
        rootMessageId: 'm_root',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgThreadScreen(
            chatId: 'sara',
            rootMessageId: 'm_root',
            controller: controller,
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('sg-thread-loading')), findsOneWidget);

      backend.loadThreadGate = null;
      backend.putThread(
        chatId: 'sara',
        rootMessageId: 'm_root',
        root: _msg('m_root', 'sara', 'dinner plan'),
      );
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-thread-empty')), findsOneWidget);

      backend.loadThreadError = const SgStructureOfflineSignal();
      await controller.load();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-thread-offline')), findsOneWidget);
      backend.loadThreadError = null;
      await tester.tap(find.byKey(const ValueKey('sg-thread-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-thread-list')), findsOneWidget);

      backend.loadThreadError = Exception('boom');
      await controller.load();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-thread-error')), findsOneWidget);

      backend.loadThreadError = null;
      final missing = SgThreadController(
        backend: backend,
        chatId: 'sara',
        rootMessageId: 'missing',
        clockMs: () => _now,
      );
      addTearDown(missing.dispose);
      await missing.load();
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgThreadScreen(
            chatId: 'sara',
            rootMessageId: 'missing',
            controller: missing,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-thread-not-found')), findsOneWidget);
    });
  });

  group('threads inbox', () {
    testWidgets('MSG-25 inbox shows followed threads, taps open, and shows empty/offline/error', (tester) async {
      _view(tester);
      final backend = FakeStructureBackend();
      final controller = SgThreadsInboxController(backend: backend);
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(home: SgThreadsInboxScreen(controller: controller)),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-threads-inbox-empty')), findsOneWidget);

      backend.putThread(
        chatId: 'sara',
        rootMessageId: 'm_root',
        root: _msg('m_root', 'sara', 'dinner plan'),
        replies: <SgStoredMessage>[_msg('r1', 'sara', 'reply', createdAtMs: 200)],
        followed: true,
      );
      await controller.load();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-threads-inbox-list')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-thread-inbox-m_root')), findsOneWidget);

      backend.listError = const SgStructureOfflineSignal();
      await controller.load();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-threads-inbox-offline')), findsOneWidget);
      backend.listError = null;
      await tester.tap(find.byKey(const ValueKey('sg-threads-inbox-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-threads-inbox-list')), findsOneWidget);

      backend.listError = Exception('boom');
      await controller.load();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-threads-inbox-error')), findsOneWidget);
    });

    testWidgets('MSG-25 inbox tap opens the thread route', (tester) async {
      _view(tester);
      final backend = FakeStructureBackend();
      backend.putThread(
        chatId: 'sara',
        rootMessageId: 'm_root',
        root: _msg('m_root', 'sara', 'dinner plan'),
        replies: <SgStoredMessage>[_msg('r1', 'sara', 'reply', createdAtMs: 200)],
        followed: true,
      );
      final controller = SgThreadsInboxController(backend: backend);
      addTearDown(controller.dispose);
      await controller.load();
      final pushed = <RouteSettings>[];
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgThreadsInboxScreen(controller: controller),
          pushedRoutes: pushed,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-thread-inbox-m_root')));
      await tester.pumpAndSettle();
      expect(pushed.map((route) => route.name), contains('/chats/sara/thread/m_root'));
    });
  });

  group('message link screen', () {
    testWidgets('MSG-30 link opens the chat with the message highlight target', (tester) async {
      _view(tester);
      final backend = FakeStructureBackend();
      backend.links['tok1'] = SgMessageLink(
        token: 'tok1',
        chatId: 'sara',
        messageId: 'm1',
        createdAtMs: _now,
      );
      final pushed = <RouteSettings>[];
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgMessageLinkScreen(token: 'tok1', backend: backend),
          pushedRoutes: pushed,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        pushed.map((route) => route.name),
        contains('/chats/sara?msg=m1'),
      );
    });

    testWidgets('MSG-30 unknown token shows graceful no-access screen', (tester) async {
      _view(tester);
      final backend = FakeStructureBackend();
      final pushed = <RouteSettings>[];
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgMessageLinkScreen(token: 'nope', backend: backend),
          pushedRoutes: pushed,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('sg-message-link-no-access')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('sg-message-link-open-chats')));
      await tester.pumpAndSettle();
      expect(pushed.map((route) => route.name), contains('/chats'));
    });

    testWidgets('MSG-30 link error shows retry and recovers', (tester) async {
      _view(tester);
      final backend = FakeStructureBackend();
      backend.linkError = Exception('boom');
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgMessageLinkScreen(token: 'tok1', backend: backend),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-message-link-error')), findsOneWidget);
      backend.linkError = null;
      await tester.tap(find.byKey(const ValueKey('sg-message-link-retry')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('sg-message-link-no-access')),
        findsOneWidget,
      );
    });
  });

  group('sheets', () {
    testWidgets('MSG-24 SCR-047 edit history sheet shows versions and word diff, off and locked', (tester) async {
      _view(tester);
      final backend = FakeStructureBackend()..editHistory['sara'] = true;
      backend.edits['m1'] = <SgMessageEdit>[
        SgMessageEdit(
          messageId: 'm1',
          chatId: 'sara',
          version: 1,
          body: 'meet me at five',
          editedAtMs: _now - 1000,
        ),
      ];
      final controller = SgStructureController(
        backend: backend,
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      final entry = _entry('m1', 'meet me at six');

      await _openSheet(
        tester,
        (context) => showSgEditHistorySheet(
          context,
          controller: controller,
          entry: entry,
        ),
      );
      expect(find.byKey(const ValueKey('sg-edit-history-sheet')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-edit-history-version-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-edit-history-current')), findsOneWidget);
      expect(find.textContaining('five'), findsWidgets);
      expect(find.textContaining('six'), findsWidgets);

      // Message Rules lock.
      await _openSheet(
        tester,
        (context) => showSgEditHistorySheet(
          context,
          controller: controller,
          entry: entry,
          locked: true,
        ),
      );
      expect(find.byKey(const ValueKey('sg-edit-history-locked')), findsOneWidget);

      // STE-16 Off.
      await controller.setEditHistoryEnabled(false);
      await _openSheet(
        tester,
        (context) => showSgEditHistorySheet(
          context,
          controller: controller,
          entry: entry,
        ),
      );
      expect(find.byKey(const ValueKey('sg-edit-history-off')), findsOneWidget);

      // Offline and retry.
      await controller.setEditHistoryEnabled(true);
      backend.loadEditsError = const SgStructureOfflineSignal();
      await _openSheet(
        tester,
        (context) => showSgEditHistorySheet(
          context,
          controller: controller,
          entry: entry,
        ),
      );
      expect(find.byKey(const ValueKey('sg-edit-history-offline')), findsOneWidget);
      backend.loadEditsError = null;
      await tester.tap(find.byKey(const ValueKey('sg-edit-history-retry')).first);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-edit-history-version-1')), findsOneWidget);
    });

    testWidgets('MSG-23 SCR-048 keep consent asks, approves an incoming request and declines', (tester) async {
      _view(tester);
      final backend = FakeStructureBackend();
      final controller = SgStructureController(
        backend: backend,
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      final entry = _entry('m_keep', 'burn after reading', edited: false);
      var changed = 0;

      await _openSheet(
        tester,
        (context) => showSgKeepConsentSheet(
          context,
          controller: controller,
          entry: entry,
          chatTitle: 'Sara Khan',
          onChanged: () => changed++,
        ),
      );
      expect(find.byKey(const ValueKey('sg-keep-sheet')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-keep-form')), findsOneWidget);
      await tester.tap(find.byKey(ValueKey('sg-keep-duration-${7 * 24 * 60 * 60}')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-keep-ask')));
      await tester.pumpAndSettle();
      expect(controller.keepRequest!.askedBySelf, isTrue);
      expect(controller.keepRequest!.durationSeconds, 7 * 24 * 60 * 60);
      expect(find.byKey(const ValueKey('sg-keep-pending-self')), findsOneWidget);
      // The asker has no approve control for their own request.
      expect(
        find.byKey(const ValueKey('sg-keep-sender-approve')),
        findsNothing,
      );
      expect(changed, 1);

      // Incoming request from the other side: approve and decline buttons.
      backend.keepByMessage['m_keep'] = SgKeepRequest(
        id: 'kr_in',
        messageId: 'm_keep',
        chatId: 'sara',
        askedBy: 'other',
        durationSeconds: 0,
        askedAtMs: _now,
        expiresAtMs: 0,
        state: SgKeepRequestState.pending,
      );
      await _openSheet(
        tester,
        (context) => showSgKeepConsentSheet(
          context,
          controller: controller,
          entry: entry,
          chatTitle: 'Sara Khan',
          onChanged: () => changed++,
        ),
      );
      expect(find.byKey(const ValueKey('sg-keep-asked-other')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-keep-approve')));
      await tester.pumpAndSettle();
      expect(controller.keepRequest!.isApproved, isTrue);
      expect(find.byKey(const ValueKey('sg-keep-approved')), findsOneWidget);

      // Declined request and STE-17 Never.
      backend.keepByMessage['m_keep'] = SgKeepRequest(
        id: 'kr_in2',
        messageId: 'm_keep',
        chatId: 'sara',
        askedBy: 'other',
        durationSeconds: 0,
        askedAtMs: _now,
        expiresAtMs: 0,
        state: SgKeepRequestState.pending,
      );
      await _openSheet(
        tester,
        (context) => showSgKeepConsentSheet(
          context,
          controller: controller,
          entry: entry,
          chatTitle: 'Sara Khan',
        ),
      );
      await tester.tap(find.byKey(const ValueKey('sg-keep-decline')));
      await tester.pumpAndSettle();
      expect(controller.keepRequest!.state, SgKeepRequestState.declined);
      expect(controller.keepRequest!.isApproved, isFalse);

      backend.keepByMessage.remove('m_keep');
      await controller.setKeepAllowed(false);
      await _openSheet(
        tester,
        (context) => showSgKeepConsentSheet(
          context,
          controller: controller,
          entry: _entry('m_keep2', 'text', edited: false),
          chatTitle: 'Sara Khan',
        ),
      );
      expect(find.byKey(const ValueKey('sg-keep-disabled')), findsOneWidget);
    });

    testWidgets('MSG-30 link sheet shows the private URL and copies it', (tester) async {
      _view(tester);
      final backend = FakeStructureBackend();
      final controller = SgStructureController(
        backend: backend,
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await _openSheet(
        tester,
        (context) => showSgMessageLinkSheet(
          context,
          controller: controller,
          entry: _entry('m1', 'see this', edited: false),
        ),
      );
      expect(find.byKey(const ValueKey('sg-link-sheet-body')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-link-url')), findsOneWidget);
      expect(
        tester
            .widget<SgBidiText>(find.byKey(const ValueKey('sg-link-url')))
            .text,
        'https://sargoshi.app/m/tok1',
      );
      await tester.tap(find.byKey(const ValueKey('sg-link-copy')));
      await tester.pumpAndSettle();
      expect(backend.calls, contains('createLink:sara|m1'));
    });
  });

  testWidgets('SCR-044 SCR-047 SCR-048 MSG-25 RTL Urdu at 200% renders in four themes without overflow', (tester) async {
    _view(tester, size: const Size(420, 1600));
    final backend = FakeStructureBackend()..editHistory['sara'] = true;
    backend.edits['m1'] = <SgMessageEdit>[
      SgMessageEdit(
        messageId: 'm1',
        chatId: 'sara',
        version: 1,
        body: 'پرانا متن',
        editedAtMs: _now - 1000,
      ),
    ];
    backend.putThread(
      chatId: 'sara',
      rootMessageId: 'm_root',
      root: _msg('m_root', 'sara', 'کھانے کا منصوبہ'),
      replies: <SgStoredMessage>[
        _msg('r1', 'sara', 'میں میٹھا لاؤں گا', createdAtMs: 200),
      ],
      followed: true,
    );
    for (final theme in <String>['dusk', 'hc-dark', 'amoled', 'parchment']) {
      final thread = SgThreadController(
        backend: backend,
        chatId: 'sara',
        rootMessageId: 'm_root',
        clockMs: () => _now,
      );
      addTearDown(thread.dispose);
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          home: SgThreadScreen(
            chatId: 'sara',
            rootMessageId: 'm_root',
            controller: thread,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: theme);
      expect(find.byKey(const ValueKey('sg-thread-screen')), findsOneWidget);

      final inbox = SgThreadsInboxController(backend: backend);
      addTearDown(inbox.dispose);
      await inbox.load();
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          home: SgThreadsInboxScreen(controller: inbox),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: theme);
      expect(find.byKey(const ValueKey('sg-threads-inbox-screen')), findsOneWidget);

      final structure = SgStructureController(
        backend: backend,
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(structure.dispose);
      await _openSheet(
        tester,
        (context) => showSgEditHistorySheet(
          context,
          controller: structure,
          entry: _entry('m1', 'نیا متن'),
        ),
      );
      expect(tester.takeException(), isNull, reason: theme);
      expect(find.byKey(const ValueKey('sg-edit-history-sheet')), findsOneWidget);
    }
  });

  testWidgets('SCR-044 SCR-048 MSG-25 tap response is under 100 ms', (tester) async {
    _view(tester);
    final backend = FakeStructureBackend();
    backend.putThread(
      chatId: 'sara',
      rootMessageId: 'm_root',
      root: _msg('m_root', 'sara', 'dinner plan'),
      replies: <SgStoredMessage>[_msg('r1', 'sara', 'reply', createdAtMs: 200)],
      followed: true,
    );
    final controller = SgThreadsInboxController(backend: backend);
    addTearDown(controller.dispose);
    await controller.load();
    final pushed = <RouteSettings>[];
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgThreadsInboxScreen(controller: controller),
        pushedRoutes: pushed,
      ),
    );
    await tester.pumpAndSettle();
    final watch = Stopwatch()..start();
    await tester.tap(find.byKey(const ValueKey('sg-thread-inbox-m_root')));
    watch.stop();
    // ignore: avoid_print
    print('SG_TAP_RESPONSE_MS P07B-S04 inbox=${watch.elapsedMilliseconds}');
    expect(watch.elapsedMilliseconds, lessThan(100));
  });
}
