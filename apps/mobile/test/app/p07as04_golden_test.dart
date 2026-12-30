// @summary Golden tests for P07A-S04 new screens: forward picker sheet (SCR-028), in-chat search sheet (SCR-029) and global search overlay (SCR-030) in dusk and amoled themes.
// SG:MSG-04 SG:MSG-10 SG:SCR-028 SG:SCR-029 SG:SCR-030
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_chat_list_models.dart';
import 'package:sargoshi/data/sg_message_tools.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/data/sg_search_repository.dart';
import 'package:sargoshi/features/chats/application/sg_chat_controller.dart';
import 'package:sargoshi/features/chats/application/sg_search_controller.dart';
import 'package:sargoshi/features/chats/presentation/chat_screen.dart';
import 'package:sargoshi/features/chats/presentation/forward_picker_sheet.dart';
import 'package:sargoshi/features/chats/presentation/search_screen.dart';
import 'package:sargoshi/l10n/generated/app_localizations.dart';
import 'package:sargoshi/shared/sg_feedback.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_chat_list_test_support.dart';
import '../support/sg_messaging_test_support.dart';
import '../support/sg_search_test_support.dart';

void main() {
  for (final themeId in <String>['dusk', 'amoled']) {
    testWidgets('SCR-028 forward picker golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final backend = FakeChatBackend();
      final controller = SgChatController(
        chatId: 'sara_k',
        backend: backend,
        clockMs: () => 1700000050000,
      );
      addTearDown(controller.dispose);
      await controller.load();
      const entry = SgTimelineEntry(
        id: 'm1',
        direction: SgMessageDirection.incoming,
        text: 'Salam, this is the **forwarded** message',
        state: SgMessageState.sent,
        timeMs: 1700000000000,
        edited: false,
        isTombstone: false,
      );
      final l10n = await SgLocalizations.delegate.load(const Locale('en'));
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: themeId,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: SgForwardPickerSheet(
                chats: <SgChatSummary>[
                  testChat('a', title: 'Ayesha', spaceId: 'personal'),
                  testChat('b', title: 'Bilal', spaceId: 'work'),
                  testChat(
                    'blocked',
                    title: 'Blocked Chat',
                    forwardBlocked: true,
                    spaceId: 'work',
                  ),
                ],
                controller: controller,
                entry: entry,
                l10n: l10n,
                maxRecipients: 5,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgForwardPickerSheet),
        matchesGoldenFile('goldens/p07as04_forward_$themeId.png'),
      );
    });

    testWidgets('SCR-029 in-chat search sheet golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final backend = FakeChatBackend(
        rows: <SgStoredMessage>[
          SgStoredMessage(
            id: 'm1',
            chatId: 'sara_k',
            direction: SgMessageDirection.incoming,
            kind: SgMessageKind.text,
            body: 'Salam, how are you today?',
            state: SgMessageState.sent,
            createdAtMs: 1700000000000,
          ),
        ],
      );
      final search = FakeSearchBackend(
        hits: <SgSearchHit>[
          SgSearchHit(
            messageId: 'm1',
            chatId: 'sara_k',
            chatTitle: 'Sara',
            body: 'Salam, how are you today?',
            snippet: 'Salam, how are you today?',
            ranges: sgHighlightRanges('Salam, how are you today?', 'salam'),
            createdAtMs: 1700000000000,
          ),
        ],
      );
      final controller = SgChatController(
        chatId: 'sara_k',
        backend: backend,
        searchBackend: search,
        clockMs: () => 1700000050000,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: themeId,
          home: SgChatScreen(chatId: 'sara_k', controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-chat-search-button')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sg-search-field')),
        'salam',
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgBottomSheet).last,
        matchesGoldenFile('goldens/p07as04_chat_search_$themeId.png'),
      );
    });

    testWidgets('SCR-030 global search overlay golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final backend = FakeSearchBackend(
        hits: <SgSearchHit>[
          SgSearchHit(
            messageId: 'm1',
            chatId: 'sara_k',
            chatTitle: 'Sara Khan',
            body: 'Salam, how are you today?',
            snippet: 'Salam, how are you today?',
            ranges: sgHighlightRanges('Salam, how are you today?', 'salam'),
            createdAtMs: 1700000000000,
          ),
          SgSearchHit(
            messageId: 'm2',
            chatId: 'salman',
            chatTitle: 'Salman',
            body: 'Kitab parh lo, salam kehna',
            snippet: 'Kitab parh lo, salam kehna',
            ranges: sgHighlightRanges('Kitab parh lo, salam kehna', 'salam'),
            createdAtMs: 1700000000000,
          ),
        ],
        recent: <String>['salam', 'kitab'],
      );
      final controller = SgSearchController(
        backend: backend,
        clockMs: () => 1700000050000,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: themeId,
          home: SgGlobalSearchScreen(controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sg-search-field')),
        'salam',
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgGlobalSearchScreen),
        matchesGoldenFile('goldens/p07as04_global_search_$themeId.png'),
      );
    });
  }
}
