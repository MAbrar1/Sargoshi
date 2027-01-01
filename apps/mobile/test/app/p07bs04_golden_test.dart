// @summary Goldens for P07B-S04: thread view SCR-044, threads inbox, message link screen, edit history sheet SCR-047 and Keep consent sheet SCR-048 in the dusk and amoled themes.
// SG:SCR-044 SCR-047 SCR-048 MSG-23 MSG-24 MSG-25 MSG-30
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_message_structure.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/features/chats/application/sg_message_structure_controller.dart';
import 'package:sargoshi/features/chats/presentation/message_link_screen.dart';
import 'package:sargoshi/features/chats/presentation/message_structure_widgets.dart';
import 'package:sargoshi/features/chats/presentation/thread_screen.dart';
import 'package:sargoshi/features/chats/presentation/threads_inbox_screen.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_structure_test_support.dart';

const int _now = 1700000000000;

void _view(WidgetTester tester) {
  tester.view.physicalSize = const Size(420, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

SgStoredMessage _msg(
  String id,
  String chatId,
  String body, {
  SgMessageDirection direction = SgMessageDirection.incoming,
  int createdAtMs = 100,
}) => SgStoredMessage(
  id: id,
  chatId: chatId,
  direction: direction,
  kind: SgMessageKind.text,
  body: body,
  state: SgMessageState.sent,
  createdAtMs: createdAtMs,
);

SgTimelineEntry _entry(String id, String text) => SgTimelineEntry(
  id: id,
  direction: SgMessageDirection.incoming,
  text: text,
  timeMs: _now,
  state: SgMessageState.sent,
  edited: true,
  isTombstone: false,
);

FakeStructureBackend _backend() {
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
  backend.putThread(
    chatId: 'sara',
    rootMessageId: 'm_root',
    root: _msg('m_root', 'sara', 'Dinner plan for Friday?'),
    replies: <SgStoredMessage>[
      _msg('r1', 'sara', 'I can bring dessert', createdAtMs: 200),
      _msg(
        'r2',
        'sara',
        'Works for me',
        direction: SgMessageDirection.outgoing,
        createdAtMs: 300,
      ),
    ],
    followed: true,
  );
  backend.keepByMessage['m1'] = SgKeepRequest(
    id: 'kr1',
    messageId: 'm1',
    chatId: 'sara',
    askedBy: 'other',
    durationSeconds: 7 * 24 * 60 * 60,
    askedAtMs: _now,
    expiresAtMs: _now + 7 * 24 * 60 * 60 * 1000,
    state: SgKeepRequestState.pending,
  );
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
    testWidgets('SCR-044 thread view golden $theme', (tester) async {
      _view(tester);
      final backend = _backend();
      final controller = SgThreadController(
        backend: backend,
        chatId: 'sara',
        rootMessageId: 'm_root',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          home: SgThreadScreen(
            chatId: 'sara',
            rootMessageId: 'm_root',
            controller: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/p07bs04_thread_$theme.png'),
      );
    });

    testWidgets('MSG-25 threads inbox golden $theme', (tester) async {
      _view(tester);
      final backend = _backend();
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
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/p07bs04_threads_inbox_$theme.png'),
      );
    });

    testWidgets('MSG-30 message link no-access golden $theme', (tester) async {
      _view(tester);
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          home: SgMessageLinkScreen(token: 'unknown', backend: _backend()),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/p07bs04_message_link_$theme.png'),
      );
    });

    testWidgets('SCR-047 edit history sheet golden $theme', (tester) async {
      _view(tester);
      final controller = SgStructureController(
        backend: _backend(),
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await _openSheet(
        tester,
        theme,
        (context) => showSgEditHistorySheet(
          context,
          controller: controller,
          entry: _entry('m1', 'meet me at six'),
        ),
      );
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/p07bs04_edit_history_$theme.png'),
      );
    });

    testWidgets('SCR-048 keep consent sheet golden $theme', (tester) async {
      _view(tester);
      final controller = SgStructureController(
        backend: _backend(),
        chatId: 'sara',
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await _openSheet(
        tester,
        theme,
        (context) => showSgKeepConsentSheet(
          context,
          controller: controller,
          entry: _entry('m1', 'burn after reading'),
          chatTitle: 'Sara Khan',
        ),
      );
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/p07bs04_keep_consent_$theme.png'),
      );
    });
  }
}
