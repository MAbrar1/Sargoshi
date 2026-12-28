// @summary Golden tests for P07A-S01 new screens: reaction picker sheet, waiting-to-send queue and chat surface in dusk and amoled themes.
// SG:SCR-027 SG:SCR-034
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/features/chats/application/sg_chat_controller.dart';
import 'package:sargoshi/features/chats/presentation/chat_screen.dart';
import 'package:sargoshi/features/chats/presentation/queue_screen.dart';
import 'package:sargoshi/features/chats/presentation/reaction_picker_sheet.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_messaging_test_support.dart';

void main() {
  for (final themeId in <String>['dusk', 'amoled']) {
    testWidgets('SCR-027 reaction picker golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        sgLockTestApp(
          home: const Scaffold(
            body: SgReactionPickerSheet(
              recents: <String>['❤️', '😊'],
              chosenEmoji: '😊',
            ),
          ),
          themeId: themeId,
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgReactionPickerSheet),
        matchesGoldenFile('goldens/p07as01_reactions_$themeId.png'),
      );
    });

    testWidgets('SCR-034 queue golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      const now = 1700000010000;
      final backend = FakeChatBackend(
        queue: <SgQueueItem>[
          const SgQueueItem(
            messageId: 'msg-q-1',
            chatId: 'sara_k',
            preview: 'Salam, how are you?',
            kind: SgMessageKind.text,
            messageState: SgMessageState.pending,
            attempts: 0,
            nextAttemptAtMs: now,
            createdAtMs: 1700000000000,
            sortOrder: 1,
            wifiOnly: false,
            isLarge: false,
          ),
          const SgQueueItem(
            messageId: 'msg-q-2',
            chatId: 'sara_k',
            preview: 'Sending a photo',
            kind: SgMessageKind.text,
            messageState: SgMessageState.pending,
            attempts: 2,
            nextAttemptAtMs: now + 5000,
            createdAtMs: 1700000000001,
            sortOrder: 2,
            wifiOnly: false,
            isLarge: false,
          ),
          const SgQueueItem(
            messageId: 'msg-q-3',
            chatId: 'sara_k',
            preview: 'Large attachment',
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
        sgLockTestApp(
          home: SgWaitingQueueScreen(controller: controller),
          themeId: themeId,
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgWaitingQueueScreen),
        matchesGoldenFile('goldens/p07as01_queue_$themeId.png'),
      );
    });

    testWidgets('chat surface golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final backend = FakeChatBackend(
        rows: <SgStoredMessage>[
          const SgStoredMessage(
            id: 'msg-bob-1',
            chatId: 'sara_k',
            direction: SgMessageDirection.incoming,
            kind: SgMessageKind.text,
            body: 'Salam, how are you?',
            state: SgMessageState.read,
            createdAtMs: 1700000000000,
          ),
          const SgStoredMessage(
            id: 'msg-me-1',
            chatId: 'sara_k',
            direction: SgMessageDirection.outgoing,
            kind: SgMessageKind.text,
            body: 'Walaikum, all good',
            state: SgMessageState.delivered,
            createdAtMs: 1700000000001,
          ),
          const SgStoredMessage(
            id: 'msg-me-edit-1',
            chatId: 'sara_k',
            direction: SgMessageDirection.outgoing,
            kind: SgMessageKind.edit,
            body: 'Walaikum, alhamdulillah all good',
            state: SgMessageState.sent,
            createdAtMs: 1700000000002,
            targetId: 'msg-me-1',
            actor: 'self',
          ),
          const SgStoredMessage(
            id: 'msg-me-react-1',
            chatId: 'sara_k',
            direction: SgMessageDirection.outgoing,
            kind: SgMessageKind.reaction,
            body: '😊',
            state: SgMessageState.sent,
            createdAtMs: 1700000000003,
            targetId: 'msg-bob-1',
            actor: 'self',
          ),
        ],
      );
      final controller = SgChatController(
        chatId: 'sara_k',
        backend: backend,
        clockMs: () => 1700000010000,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgChatScreen(chatId: 'sara_k', controller: controller),
          themeId: themeId,
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgChatScreen),
        matchesGoldenFile('goldens/p07as01_chat_$themeId.png'),
      );
    });
  }
}
