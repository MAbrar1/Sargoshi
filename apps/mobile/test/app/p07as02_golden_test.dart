// @summary Golden tests for P07A-S02 new screens: chat list, folders manager and archived chats in dusk and amoled themes.
// SG:PRF-04 SG:ORG-01 SG:ORG-02 SG:ORG-05 SG:ORG-07 SG:ORG-13 SG:SCR-035 SG:SCR-036
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_chat_list_models.dart';
import 'package:sargoshi/features/chats/application/sg_chat_list_controller.dart';
import 'package:sargoshi/features/chats/presentation/archived_screen.dart';
import 'package:sargoshi/features/chats/presentation/chat_list_screen.dart';
import 'package:sargoshi/features/chats/presentation/folders_screen.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_chat_list_test_support.dart';
import '../support/sg_test_support.dart';

void main() {
  for (final themeId in <String>['dusk', 'amoled']) {
    testWidgets('chat list golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      const now = 1700000000000;
      final backend = FakeChatListBackend(
        chats: <SgChatSummary>[
          testChat(
            'sara',
            title: 'Sara Khan',
            preview: 'Salam, how are you?',
            unreadCount: 2,
            pinned: true,
            updatedAtMs: now,
          ),
          testChat(
            'bilal',
            title: 'Bilal',
            preview: 'See you tomorrow',
            updatedAtMs: now - 3600000,
            muteUntilRead: true,
          ),
          testChat(
            'ayesha',
            title: 'Ayesha',
            preview: 'Thanks!',
            updatedAtMs: now - 7200000,
            markedUnread: true,
            labelColor: 'danger',
          ),
        ],
        folders: <SgChatFolder>[
          SgChatFolder(
            id: 'work',
            name: 'Work',
            icon: 'star',
            color: 'info',
            sortOrder: 0,
            rule: SgFolderRule.manual,
            createdAtMs: now,
            updatedAtMs: now,
          ),
          SgChatFolder(
            id: 'unread',
            name: 'Unread',
            icon: 'bell-slash',
            color: 'warning',
            sortOrder: 1,
            rule: SgFolderRule.unread,
            createdAtMs: now,
            updatedAtMs: now,
          ),
        ],
      );
      final bridge = RecordingPlatformBridge(
        settings: <String, String?>{SgSettingKeys.chatSwipePreviewed: 'true'},
      );
      final controller = SgChatListController(
        backend: backend,
        bridge: bridge,
        clockMs: () => now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgChatListScreen(controller: controller),
          themeId: themeId,
          bridge: bridge,
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgChatListScreen),
        matchesGoldenFile('goldens/p07as02_chats_$themeId.png'),
      );
    });

    testWidgets('folders manager golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      const now = 1700000000000;
      final backend = FakeChatListBackend(
        chats: <SgChatSummary>[
          testChat('a', preview: 'One', unreadCount: 1, updatedAtMs: now),
          testChat('b', preview: 'Two', unreadCount: 1, updatedAtMs: now - 1000),
        ],
        folders: <SgChatFolder>[
          SgChatFolder(
            id: 'work',
            name: 'Work',
            icon: 'star',
            color: 'info',
            sortOrder: 0,
            rule: SgFolderRule.manual,
            createdAtMs: now,
            updatedAtMs: now,
          ),
          SgChatFolder(
            id: 'unread',
            name: 'Unread',
            icon: 'bell-slash',
            color: 'warning',
            sortOrder: 1,
            rule: SgFolderRule.unread,
            createdAtMs: now,
            updatedAtMs: now,
          ),
        ],
      );
      final controller = SgChatListController(
        backend: backend,
        bridge: RecordingPlatformBridge(),
        clockMs: () => now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgFoldersScreen(controller: controller),
          themeId: themeId,
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgFoldersScreen),
        matchesGoldenFile('goldens/p07as02_folders_$themeId.png'),
      );
    });

    testWidgets('archived chats golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      const now = 1700000000000;
      final backend = FakeChatListBackend(
        chats: <SgChatSummary>[
          testChat(
            'sara',
            title: 'Sara Khan',
            preview: 'Salam, how are you?',
            updatedAtMs: now,
            archived: true,
          ),
        ],
      );
      final controller = SgChatListController(
        backend: backend,
        bridge: RecordingPlatformBridge(),
        archivedMode: true,
        clockMs: () => now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgArchivedScreen(controller: controller),
          themeId: themeId,
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgArchivedScreen),
        matchesGoldenFile('goldens/p07as02_archived_$themeId.png'),
      );
    });
  }
}
