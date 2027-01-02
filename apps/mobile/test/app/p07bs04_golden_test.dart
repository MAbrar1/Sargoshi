// @summary Golden tests for P07B-S04 new screens: thread SCR-044, Threads inbox, edit history sheet SCR-047 and keep consent sheet SCR-048 in dusk and amoled themes.
// SG:MSG-23 SG:MSG-24 SG:MSG-25 SG:SCR-044 SG:SCR-047 SG:SCR-048
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_conversation_structure.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/features/chats/application/sg_chat_controller.dart';
import 'package:sargoshi/features/chats/application/sg_thread_controllers.dart';
import 'package:sargoshi/features/chats/presentation/message_structure_widgets.dart';
import 'package:sargoshi/features/chats/presentation/thread_screen.dart';
import 'package:sargoshi/features/chats/presentation/threads_inbox_screen.dart';
import 'package:sargoshi/shared/sg_feedback.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_messaging_test_support.dart';

const int _now = 1700000050000;

SgStoredMessage _row(
  String id,
  String body, {
  SgMessageDirection direction = SgMessageDirection.incoming,
  int createdAt = 1700000000000,
  String? threadRootId,
  String actor = 'sara_k',
}) => SgStoredMessage(
  id: id,
  chatId: 'sara_k',
  direction: direction,
  kind: SgMessageKind.text,
  body: body,
  state: SgMessageState.sent,
  createdAtMs: createdAt,
  actor: actor,
  threadRootId: threadRootId,
);

void main() {
  for (final theme in <String>['dusk', 'amoled']) {
    testWidgets('SCR-044 thread screen golden $theme', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final backend = FakeChatBackend(
        rows: <SgStoredMessage>[
          _row(
            'r1',
            'Should we move the meeting to six?',
            direction: SgMessageDirection.outgoing,
            actor: 'self',
            createdAt: 1700000000000,
          ),
          _row(
            't1',
            'Six works for me.',
            threadRootId: 'r1',
            createdAt: 1700000010000,
          ),
          _row(
            't2',
            'Then six it is.',
            direction: SgMessageDirection.outgoing,
            actor: 'self',
            threadRootId: 'r1',
            createdAt: 1700000020000,
          ),
        ],
      );
      backend.threads['r1'] = const SgThreadSummary(
        rootMessageId: 'r1',
        chatId: 'sara_k',
        rootAuthor: 'self',
        rootPreview: 'Should we move the meeting to six?',
        followed: true,
        unreadCount: 0,
        replyCount: 2,
        participants: <String>['sara_k', 'self'],
        createdAtMs: 1700000000000,
        updatedAtMs: 1700000020000,
      );
      final controller = SgThreadController(
        chatId: 'sara_k',
        rootId: 'r1',
        backend: backend,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          home: SgThreadScreen(
            chatId: 'sara_k',
            rootId: 'r1',
            controller: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(const ValueKey('sg-thread-screen')),
        matchesGoldenFile('goldens/p07bs04_thread_$theme.png'),
      );
    });

    testWidgets('Threads inbox golden $theme', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final backend = FakeChatBackend();
      backend.threads['r1'] = const SgThreadSummary(
        rootMessageId: 'r1',
        chatId: 'sara_k',
        rootAuthor: 'self',
        rootPreview: 'Should we move the meeting to six?',
        followed: true,
        unreadCount: 1,
        replyCount: 2,
        participants: <String>['sara_k', 'self'],
        createdAtMs: 1700000000000,
        updatedAtMs: 1700000050000,
      );
      final controller = SgThreadsInboxController(backend: backend);
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          home: SgThreadsInboxScreen(controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(const ValueKey('sg-threads-inbox-screen')),
        matchesGoldenFile('goldens/p07bs04_inbox_$theme.png'),
      );
    });

    testWidgets('SCR-047 edit history sheet golden $theme', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final backend = FakeChatBackend(
        rows: <SgStoredMessage>[
          _row(
            'm1',
            'Salam, meeting at five today?',
            direction: SgMessageDirection.outgoing,
            actor: 'self',
          ),
        ],
      );
      backend.editHistoryFlags['sara_k'] = true;
      backend.editVersions['m1'] = const <SgEditVersion>[
        SgEditVersion(
          body: 'Salam, meeting at five today?',
          editedAtMs: 1700000010000,
          editor: 'self',
          createdAtMs: 1700000010000,
        ),
      ];
      final controller = SgChatController(
        chatId: 'sara_k',
        backend: backend,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      final entry = controller.timeline.single;
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  key: const ValueKey('open-history'),
                  onPressed: () => showSgEditHistorySheet(
                    context,
                    controller: controller,
                    entry: SgTimelineEntry(
                      id: entry.id,
                      direction: entry.direction,
                      text: 'Salam, meeting at six today?',
                      timeMs: entry.timeMs,
                      state: entry.state,
                      edited: true,
                      isTombstone: false,
                    ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-history')));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgBottomSheet).last,
        matchesGoldenFile('goldens/p07bs04_edit_history_$theme.png'),
      );
    });

    testWidgets('SCR-048 keep consent sheet golden $theme', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final backend = FakeChatBackend(
        rows: <SgStoredMessage>[_row('m1', 'Disappearing secret message')],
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
      final controller = SgChatController(
        chatId: 'sara_k',
        backend: backend,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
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
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-keep')));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgBottomSheet).last,
        matchesGoldenFile('goldens/p07bs04_keep_$theme.png'),
      );
    });
  }
}
