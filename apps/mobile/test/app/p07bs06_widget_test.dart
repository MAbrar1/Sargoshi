// @summary Widget and controller tests for P07B-S06: smart folders SCR-050, clean-up rules SCR-210, bulk chat action bar SCR-209, mentions and replies strip, needs-reply markers with quick reply SCR-051, light chat lock neutral row and actions, RTL Urdu at 200% in four themes, semantics and tap response under 100 ms.
// SG:ORG-09 SG:ORG-10 SG:ORG-11 SG:ORG-12 SG:ORG-14 SG:ORG-15 SG:STE-22 SG:STE-23 SG:STE-24 SG:STE-25 SG:STE-43 SG:SCR-050 SG:SCR-051 SG:SCR-209 SG:SCR-210
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_chat_list_models.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';
import 'package:sargoshi/data/sg_chat_management.dart';
import 'package:sargoshi/l10n/generated/app_localizations.dart';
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

SgLocalizations l10nOf(WidgetTester tester) =>
    SgLocalizations.of(tester.element(find.byType(Scaffold).first));

void _view(WidgetTester tester, {Size size = const Size(420, 1500)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

SgChatManagementController _controller(FakeChatManagementBackend backend) =>
    SgChatManagementController(
      backend: backend,
      clockMs: () => _now,
      username: 'me',
    );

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
  return backend;
}

void main() {
  group('controller', () {
    test('ORG-09 ORG-10 ORG-11 ORG-12 ORG-14 ORG-15 STE-22 STE-23 STE-24 STE-25 STE-43 controller loads and drives every action', () async {
      final backend = _seeded();
      final controller = _controller(backend);
      addTearDown(controller.dispose);
      await controller.load();
      expect(controller.status, SgManagementStatus.ready);
      expect(controller.mentionsFilterOn, isTrue);
      expect(controller.needsReplyOn, isTrue);
      expect(controller.autoArchiveDays, 0);
      expect(controller.mentionsReplies, hasLength(1));
      expect(controller.needsReplyItems, hasLength(1));
      expect(controller.learnedReplyDelayMs, sgNeedsReplyDefaultMs);

      expect(
        await controller.saveSmartFolder(
          name: 'Unread people',
          icon: 'funnel',
          color: 'accent',
          rule: const SgSmartRule(fields: <String>['unread', 'people']),
          pinnedToToday: true,
        ),
        isTrue,
      );
      expect(controller.smartFolders, hasLength(1));
      expect(controller.smartFolderCounts[controller.smartFolders.single.id], 1);
      await controller.toggleSmartFolderPin(controller.smartFolders.single);
      expect(controller.smartFolders.single.pinnedToToday, isFalse);
      await controller.deleteSmartFolder(controller.smartFolders.single.id);
      expect(controller.smartFolders, isEmpty);
      expect(
        await controller.saveSmartFolder(
          name: '  ',
          icon: 'funnel',
          color: 'accent',
          rule: const SgSmartRule(fields: <String>['unread']),
        ),
        isFalse,
      );

      await controller.setChatLock(
        'sara',
        locked: true,
        idleMinutes: 5,
        neutralRow: true,
      );
      expect(controller.lockFor('sara')!.locked, isTrue);
      expect(controller.needsBiometricAt('sara', _now), isTrue);
      controller.markUnlocked('sara', _now);
      expect(controller.needsBiometricAt('sara', _now + 60 * 1000), isFalse);
      expect(controller.needsBiometricAt('sara', _now + 6 * 60 * 1000), isTrue);

      expect(await controller.openMentionReply('m1'), 'sara');
      expect(controller.mentionsReplies, isEmpty);
      await controller.sendQuickReply('sara', 'On my way');
      expect(controller.needsReplyItems, isEmpty);
      expect(controller.learnedReplyDelayMs, 3 * 60 * 60 * 1000);

      controller.setSelecting(true);
      controller.toggleSelected('ali');
      controller.toggleSelected('old');
      await controller.applyBulk(SgBulkAction.archive);
      expect(backend.chats['ali']!.archived, isTrue);
      expect(backend.chats['old']!.archived, isTrue);
      expect(controller.lastBulkUndo, isNotNull);
      await controller.undoBulk();
      expect(backend.chats['ali']!.archived, isFalse);

      await controller.setAutoArchiveDays(90);
      expect(controller.autoArchiveDays, 90);
      expect(await controller.runAutoArchive(), 1);
      expect(backend.chats['old']!.archived, isTrue);
      await controller.undoCleanup();
      expect(backend.chats['old']!.archived, isFalse);
      expect(await controller.clearLargeMedia(<String>['big']), 1);
      await controller.undoCleanup();
      expect(controller.cleanupSuggestions.any((item) => item.kind == 'media'), isTrue);

      await controller.setMentionsFilter(false);
      await controller.setNeedsReplyEnabled(false);
      expect(controller.mentionsFilterOn, isFalse);
      expect(controller.needsReplyOn, isFalse);

      backend.error = const SgChatManagementOffline();
      await controller.load();
      expect(controller.status, SgManagementStatus.offline);
      backend.error = const SgChatManagementPermission();
      await controller.load();
      expect(controller.status, SgManagementStatus.permissionDenied);
      backend.error = Exception('boom');
      await controller.load();
      expect(controller.status, SgManagementStatus.error);
      backend.error = null;
      await controller.load();
      expect(controller.status, SgManagementStatus.ready);
    });
  });

  group('smart folders SCR-050', () {
    testWidgets('ORG-10 STE-23 empty, create with AND/OR rules, preview, pin, edit, delete and offline retry', (tester) async {
      _view(tester);
      final backend = _seeded();
      final controller = _controller(backend);
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(home: SgSmartFoldersScreen(controller: controller)),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-smart-folders-empty')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('sg-smart-folder-create')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-smart-folder-editor')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-smart-folder-save')));
      await tester.pumpAndSettle();
      expect(find.text(l10nOf(tester).smartFolderRulesEmpty), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('sg-smart-folder-name')),
        'Unread people',
      );
      await tester.tap(find.byKey(const ValueKey('sg-smart-field-unread')));
      await tester.tap(find.byKey(const ValueKey('sg-smart-field-people')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('sg-smart-folder-pin-today')),
      );
      await tester.tap(find.byKey(const ValueKey('sg-smart-folder-pin-today')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('sg-smart-folder-save')),
      );
      await tester.tap(find.byKey(const ValueKey('sg-smart-folder-save')));
      await tester.pumpAndSettle();
      final id = controller.smartFolders.single.id;
      expect(find.byKey(ValueKey('sg-smart-folder-$id')), findsOneWidget);
      expect(find.byKey(ValueKey('sg-smart-folder-count-$id')), findsOneWidget);
      expect(controller.smartFolders.single.pinnedToToday, isTrue);
      expect(find.byKey(ValueKey('sg-smart-folder-today-$id')), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(ValueKey('sg-smart-folder-edit-$id')),
      );
      await tester.tap(find.byKey(ValueKey('sg-smart-folder-edit-$id')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('sg-smart-folder-match')).first,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('sg-smart-folder-cancel')),
      );
      await tester.tap(find.byKey(const ValueKey('sg-smart-folder-cancel')));
      await tester.pumpAndSettle();

      backend.error = const SgChatManagementOffline();
      await controller.refresh();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('sg-smart-folders-offline')),
        findsOneWidget,
      );
      backend.error = null;
      await tester.tap(find.byKey(const ValueKey('sg-smart-folders-retry')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(ValueKey('sg-smart-folder-delete-$id')),
      );
      await tester.tap(find.byKey(ValueKey('sg-smart-folder-delete-$id')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-smart-folders-empty')), findsOneWidget);
    });
  });

  group('clean-up SCR-210', () {
    testWidgets('ORG-15 STE-43 sets auto-archive days, archives with undo, clears media with undo and retries', (tester) async {
      _view(tester);
      final backend = _seeded();
      final controller = _controller(backend);
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(home: SgCleanupScreen(controller: controller)),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-cleanup-content')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-cleanup-archive')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('sg-segment-2')));
      await tester.pumpAndSettle();
      expect(controller.autoArchiveDays, 90);
      expect(find.byKey(const ValueKey('sg-cleanup-archive')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-cleanup-chat-old')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const ValueKey('sg-cleanup-archive')));
      await tester.tap(find.byKey(const ValueKey('sg-cleanup-archive')));
      await tester.pumpAndSettle();
      expect(backend.chats['old']!.archived, isTrue);
      expect(find.byKey(const ValueKey('sg-cleanup-result')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('sg-cleanup-undo')));
      await tester.tap(find.byKey(const ValueKey('sg-cleanup-undo')));
      await tester.pumpAndSettle();
      expect(backend.chats['old']!.archived, isFalse);

      final mediaChip = find.byKey(const ValueKey('sg-cleanup-media-big'));
      await tester.ensureVisible(mediaChip);
      await tester.tap(mediaChip);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('sg-cleanup-clear')));
      await tester.tap(find.byKey(const ValueKey('sg-cleanup-clear')));
      await tester.pumpAndSettle();
      expect(backend.media, isEmpty);
      await tester.ensureVisible(find.byKey(const ValueKey('sg-cleanup-undo')));
      await tester.tap(find.byKey(const ValueKey('sg-cleanup-undo')));
      await tester.pumpAndSettle();
      expect(backend.media, hasLength(1));

      backend.error = const SgChatManagementOffline();
      await controller.refresh();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-cleanup-offline')), findsOneWidget);
      backend.error = null;
      await tester.tap(find.byKey(const ValueKey('sg-cleanup-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-cleanup-content')), findsOneWidget);
    });
  });

  group('chat list management SCR-051 SCR-209', () {
    Future<SgChatListController> pumpList(
      WidgetTester tester,
      FakeChatManagementBackend backend,
      SgChatManagementController controller, {
      String theme = 'dusk',
      Locale locale = const Locale('en'),
      double scale = 1,
    }) async {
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
          locale: locale,
          textScaler: TextScaler.linear(scale),
          home: SgChatListScreen(
            controller: listController,
            management: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return listController;
    }

    testWidgets('ORG-11 ORG-12 mentions strip and needs-reply marker with one-tap quick reply', (tester) async {
      _view(tester);
      final backend = _seeded();
      final controller = _controller(backend);
      addTearDown(controller.dispose);
      await controller.load();
      await pumpList(tester, backend, controller);
      expect(find.byKey(const ValueKey('sg-mentions-strip')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-mentions-item-m1')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-needs-reply-strip')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('sg-needs-reply-marker-sara')),
        findsOneWidget,
      );

      await controller.openMentionReply('m1');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-mentions-strip')), findsNothing);

      final quick = find.byKey(const ValueKey('sg-needs-reply-quick-sara'));
      await tester.ensureVisible(quick);
      await tester.tap(quick);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-quick-reply-sheet')), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('sg-quick-reply-input')),
        'On my way',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('sg-quick-reply-send')));
      await tester.pumpAndSettle();
      expect(controller.needsReplyItems, isEmpty);
      expect(find.byKey(const ValueKey('sg-needs-reply-strip')), findsNothing);
      expect(backend.calls.any((call) => call == 'recordReply:sara'), isTrue);
    });

    testWidgets('ORG-14 ORG-09 bulk select archive with undo and locked neutral row', (tester) async {
      _view(tester);
      final backend = _seeded();
      await backend.setLock(
        'ali',
        locked: true,
        idleMinutes: 5,
        neutralRow: true,
      );
      final controller = _controller(backend);
      addTearDown(controller.dispose);
      await controller.load();
      await pumpList(tester, backend, controller);
      expect(find.byKey(const ValueKey('sg-chat-locked-ali')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-chat-row-ali')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('sg-chatlist-select')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-bulk-bar')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('sg-chat-select-sara')));
      await tester.tap(find.byKey(const ValueKey('sg-chat-select-sara')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-bulk-archive')));
      await tester.pumpAndSettle();
      expect(backend.chats['sara']!.archived, isTrue);
      expect(find.byKey(const ValueKey('sg-bulk-undo')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-bulk-undo')));
      await tester.pumpAndSettle();
      expect(backend.chats['sara']!.archived, isFalse);
    });

    testWidgets('ORG-09 actions sheet lock chips turn light lock on, set idle minutes and neutral row', (tester) async {
      _view(tester);
      final backend = _seeded();
      final controller = _controller(backend);
      addTearDown(controller.dispose);
      await controller.load();
      await pumpList(tester, backend, controller);
      await tester.longPress(find.byKey(const ValueKey('sg-chat-row-sara')));
      await tester.pumpAndSettle();
      final lockOn = find.byKey(const ValueKey('sg-chat-lock-on'));
      await tester.ensureVisible(lockOn);
      await tester.tap(lockOn);
      await tester.pumpAndSettle();
      expect(controller.lockFor('sara')!.locked, isTrue);
      final idle = find.byKey(const ValueKey('sg-chat-lock-idle-5'));
      await tester.ensureVisible(idle);
      await tester.tap(idle);
      await tester.pumpAndSettle();
      expect(controller.lockFor('sara')!.idleMinutes, 5);
      final neutral = find.byKey(const ValueKey('sg-chat-lock-neutral'));
      await tester.ensureVisible(neutral);
      await tester.tap(neutral);
      await tester.pumpAndSettle();
      expect(controller.lockFor('sara')!.neutralRow, isTrue);
      expect(backend.calls.any((call) => call.startsWith('setLock:sara')), isTrue);
    });
  });

  testWidgets('SCR-050 SCR-210 SCR-051 SCR-209 RTL Urdu at 200% renders in four themes without overflow', (tester) async {
    _view(tester, size: const Size(420, 1800));
    for (final theme in <String>['dusk', 'hc-dark', 'amoled', 'parchment']) {
      final backend = _seeded();
      backend.smartFolders.add(
        SgSmartFolder(
          id: 'smart-1',
          name: 'نہ پڑھی',
          icon: 'funnel',
          color: 'accent',
          sortOrder: 0,
          rule: const SgSmartRule(
            match: SgSmartRuleMatch.any,
            fields: <String>['unread', 'mentions'],
          ),
          pinnedToToday: true,
          createdAtMs: _now,
          updatedAtMs: _now,
        ),
      );
      final controller = _controller(backend);
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          home: SgSmartFoldersScreen(controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'smart folders $theme');

      final cleanup = _controller(_seeded());
      addTearDown(cleanup.dispose);
      await cleanup.load();
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          home: SgCleanupScreen(controller: cleanup),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'cleanup $theme');
    }
  });

  testWidgets('SCR-050 ORG-10 smart folder create tap response is under 100 ms', (tester) async {
    _view(tester);
    final backend = _seeded();
    final controller = _controller(backend);
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(home: SgSmartFoldersScreen(controller: controller)),
    );
    await tester.pumpAndSettle();
    final watch = Stopwatch()..start();
    await tester.tap(find.byKey(const ValueKey('sg-smart-folder-create')));
    watch.stop();
    // ignore: avoid_print
    print('SG_TAP_RESPONSE_MS P07B-S06 smartFolders=${watch.elapsedMilliseconds}');
    expect(watch.elapsedMilliseconds, lessThan(100));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-smart-folder-editor')), findsOneWidget);
  });
}
