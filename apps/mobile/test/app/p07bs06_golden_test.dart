// @summary Goldens for P07B-S06: smart folders editor SCR-050, clean-up rules SCR-210 and chat list management strips and bulk bar SCR-051 SCR-209 in the dusk and amoled themes.
// SG:ORG-10 SG:ORG-11 SG:ORG-12 SG:ORG-14 SG:ORG-15 SG:SCR-050 SG:SCR-051 SG:SCR-209 SG:SCR-210
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_chat_list_models.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';
import 'package:sargoshi/data/sg_chat_management.dart';
import 'package:sargoshi/features/chats/application/sg_chat_list_controller.dart';
import 'package:sargoshi/features/chats/application/sg_chat_management_controller.dart';
import 'package:sargoshi/features/chats/presentation/chat_list_screen.dart';
import 'package:sargoshi/features/chats/presentation/cleanup_screen.dart';
import 'package:sargoshi/features/chats/presentation/smart_folders_screen.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_chat_list_test_support.dart';
import '../support/sg_chat_management_test_support.dart';
import '../support/sg_test_support.dart';

const int _now = 1700000000000;
const int _day = 24 * 60 * 60 * 1000;

void _view(WidgetTester tester) {
  tester.view.physicalSize = const Size(420, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

FakeChatManagementBackend _seeded() {
  final backend = FakeChatManagementBackend();
  backend.seedChat('sara', unread: true, lastMessageAtMs: _now - 3 * 60 * 60 * 1000);
  backend.seedChat('ali', lastMessageAtMs: _now);
  backend.seedChat('old', lastMessageAtMs: _now - 120 * _day);
  backend.facts['sara'] = const SgSmartChatFacts(
    chatId: 'sara',
    unread: true,
    isPerson: true,
  );
  backend.mentions.add(
    SgMentionReplyItem(
      messageId: 'm1',
      chatId: 'sara',
      chatTitle: 'Sara',
      isMention: true,
      isReply: false,
      body: 'Hi @me',
      createdAtMs: _now,
    ),
  );
  backend.needsReply['sara'] = SgNeedsReplyItem(
    chatId: 'sara',
    chatTitle: 'Sara',
    preview: 'Hi',
    lastMessageAtMs: _now - 3 * 60 * 60 * 1000,
    waitedMs: 3 * 60 * 60 * 1000,
    dueNow: true,
  );
  backend.media.add(
    SgCleanupSuggestion(
      kind: 'media',
      id: 'big',
      chatId: 'ali',
      title: 'Holiday.mp4',
      detailMs: _now,
      sizeBytes: sgLargeMediaThresholdBytes + 1024,
    ),
  );
  backend.smartFolders.add(
    SgSmartFolder(
      id: 'smart-1',
      name: 'Unread people',
      icon: 'funnel',
      color: 'accent',
      sortOrder: 0,
      rule: const SgSmartRule(
        match: SgSmartRuleMatch.all,
        fields: <String>['unread', 'people'],
      ),
      pinnedToToday: true,
      createdAtMs: _now,
      updatedAtMs: _now,
    ),
  );
  return backend;
}

SgChatManagementController _controller(FakeChatManagementBackend backend) =>
    SgChatManagementController(
      backend: backend,
      clockMs: () => _now,
      username: 'me',
    );

void main() {
  for (final theme in <String>['dusk', 'amoled']) {
    testWidgets('SCR-050 smart folders golden $theme', (tester) async {
      _view(tester);
      final controller = _controller(_seeded());
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          home: SgSmartFoldersScreen(controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/p07bs06_smart_folders_$theme.png'),
      );
    });

    testWidgets('SCR-210 clean-up golden $theme', (tester) async {
      _view(tester);
      final backend = _seeded();
      backend.settings[SgChatManagementKeys.autoArchiveDays] = '90';
      final controller = _controller(backend);
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          home: SgCleanupScreen(controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/p07bs06_cleanup_$theme.png'),
      );
    });

    testWidgets('SCR-051 SCR-209 chat list management golden $theme', (tester) async {
      _view(tester);
      final backend = _seeded();
      final controller = _controller(backend);
      addTearDown(controller.dispose);
      await controller.load();
      controller.setSelecting(true);
      controller.toggleSelected('sara');
      final listBackend = FakeChatListBackend(
        chats: <SgChatSummary>[
          for (final id in backend.chats.keys)
            testChat(
              id,
              title: id,
              preview: backend.chats[id]!.unreadCount > 0 ? 'Hi @me' : 'Hello',
              updatedAtMs: _now,
              unreadCount: backend.chats[id]!.unreadCount,
            ),
        ],
      );
      final listController = SgChatListController(
        backend: listBackend,
        bridge: RecordingPlatformBridge(
          settings: <String, String?>{SgSettingKeys.chatSwipePreviewed: 'true'},
        ),
        clockMs: () => _now,
      );
      addTearDown(listController.dispose);
      await listController.load();
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          home: SgChatListScreen(
            controller: listController,
            management: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/p07bs06_chat_list_management_$theme.png'),
      );
    });
  }
}
