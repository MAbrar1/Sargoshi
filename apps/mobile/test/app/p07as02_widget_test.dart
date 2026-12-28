// @summary Widget tests for P07A-S02: paged chat list, density with live preview, pin limit and reorder, mute presets, archive swipe preview, remap and menu, unread filter, folders manager, archived chats, states, RTL and tap response.
// SG:PRF-04 SG:ORG-13 SG:ORG-01 SG:ORG-02 SG:ORG-05 SG:ORG-07 SG:STE-12 SG:STE-13 SG:STF-03 SG:STE-30 SG:SCR-035 SG:SCR-036
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';
import 'package:sargoshi/data/sg_chat_list_models.dart';
import 'package:sargoshi/data/sg_gateway_http.dart';
import 'package:sargoshi/features/chats/application/sg_chat_list_controller.dart';
import 'package:sargoshi/features/chats/presentation/archived_screen.dart';
import 'package:sargoshi/features/chats/presentation/chat_list_screen.dart';
import 'package:sargoshi/features/chats/presentation/chat_list_widgets.dart';
import 'package:sargoshi/features/chats/presentation/folders_screen.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_chat_list_test_support.dart';
import '../support/sg_test_support.dart';

final int _now = DateTime.now().millisecondsSinceEpoch;

SgChatListController _controller(
  FakeChatListBackend backend, {
  RecordingPlatformBridge? bridge,
  bool archived = false,
  int pageSize = sgChatPageSize,
  bool swipePreviewed = true,
}) {
  final platform =
      bridge ??
      RecordingPlatformBridge(
        settings: <String, String?>{
          if (swipePreviewed) SgSettingKeys.chatSwipePreviewed: 'true',
        },
      );
  return SgChatListController(
    backend: backend,
    bridge: platform,
    archivedMode: archived,
    pageSize: pageSize,
    clockMs: () => _now,
  );
}

void _view(WidgetTester tester, {Size size = const Size(420, 1000)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

SgChatFolder _folder(
  String id, {
  String name = 'Work',
  String icon = 'star',
  String color = 'info',
  int sortOrder = 0,
  SgFolderRule rule = SgFolderRule.manual,
}) => SgChatFolder(
  id: id,
  name: name,
  icon: icon,
  color: color,
  sortOrder: sortOrder,
  rule: rule,
  createdAtMs: _now,
  updatedAtMs: _now,
);

void main() {
  testWidgets('PRF-04 chat list pages rows and appends more near the end', (
    tester,
  ) async {
    _view(tester);
    final backend = FakeChatListBackend(
      chats: <SgChatSummary>[
        for (var i = 0; i < 45; i++)
          testChat('chat_$i', preview: 'Hi $i', updatedAtMs: _now - i * 1000),
      ],
    );
    final controller = _controller(backend, pageSize: 20);
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.items, hasLength(20));
    expect(controller.hasMore, isTrue);
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatListScreen(controller: controller)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chatlist-list')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-chat-row-chat_0')), findsOneWidget);
    // Scroll to the end of the page; the controller fetches the next cursor page.
    await tester.drag(
      find.byKey(const ValueKey('sg-chatlist-list')),
      const Offset(0, -4000),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(controller.items.length, greaterThan(20));
    expect(controller.items.map((c) => c.chatId).toSet(), hasLength(controller.items.length));
    await controller.loadMore();
    await controller.loadMore();
    expect(controller.items, hasLength(45));
    expect(controller.hasMore, isFalse);
    await tester.pumpAndSettle();
  });

  testWidgets('ORG-13 STE-30 STE-12 density with live preview and archive rule persist', (
    tester,
  ) async {
    _view(tester);
    final backend = FakeChatListBackend(
      chats: <SgChatSummary>[
        testChat('sara', preview: 'Salam', unreadCount: 1),
      ],
    );
    final bridge = RecordingPlatformBridge();
    final controller = _controller(backend, bridge: bridge);
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatListScreen(controller: controller),
        bridge: bridge,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-chatlist-settings')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('sg-chatlist-settings-sheet')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('sg-density-live-preview')), findsOneWidget);
    expect(
      tester.widget<SgDensityPreview>(find.byType(SgDensityPreview)).density,
      SgChatDensity.comfortable,
    );
    await tester.tap(find.text('Cards'));
    await tester.pumpAndSettle();
    expect(controller.density, SgChatDensity.cards);
    expect(backend.densities['personal'], SgChatDensity.cards);
    expect(bridge.writes[SgSettingKeys.chatListDensity], 'cards');
    expect(
      tester.widget<SgDensityPreview>(find.byType(SgDensityPreview)).density,
      SgChatDensity.cards,
    );
    await tester.tap(find.text('Compact'));
    await tester.pumpAndSettle();
    expect(controller.density, SgChatDensity.compact);
    expect(backend.densities['personal'], SgChatDensity.compact);
    await tester.tap(find.text('Unarchive on new message'));
    await tester.pumpAndSettle();
    expect(
      bridge.writes[SgSettingKeys.archivedChats],
      'unarchive_on_message',
    );
    expect(controller.archiveBehavior, SgArchiveBehavior.unarchiveOnMessage);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    final row = tester.widget<SgChatRow>(
      find.byWidgetPredicate(
        (widget) => widget is SgChatRow && widget.chat.chatId == 'sara',
      ),
    );
    expect(row.density, SgChatDensity.compact);
  });

  testWidgets('ORG-01 pins up to five chats, shows the limit and reorders pins', (
    tester,
  ) async {
    _view(tester);
    final backend = FakeChatListBackend(
      chats: <SgChatSummary>[
        for (var i = 0; i < 7; i++)
          testChat('c$i', preview: 'Hi', updatedAtMs: _now - i * 1000),
      ],
    );
    final controller = _controller(backend);
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatListScreen(controller: controller)),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 5; i++) {
      final next = controller.allChats.firstWhere((chat) => !chat.isPinned);
      await controller.togglePin(next);
    }
    expect(controller.pinned, hasLength(5));
    expect(controller.pinLimitReached, isFalse);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chatlist-pinned')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('sg-chat-pin-handle-c0')),
      findsOneWidget,
    );
    final sixth = controller.allChats.firstWhere(
      (chat) => !chat.isPinned,
    );
    await controller.togglePin(sixth);
    await tester.pumpAndSettle();
    expect(controller.pinLimitReached, isTrue);
    expect(find.byKey(const ValueKey('sg-chatlist-pin-limit')), findsOneWidget);
    expect(backend.pinOrderCalls, isEmpty);
    await controller.reorderPins(0, 2);
    await tester.pumpAndSettle();
    expect(backend.pinOrderCalls, <String>['c1', 'c2', 'c0', 'c3', 'c4']);
    expect(
      controller.pinned.map((chat) => chat.chatId).toList(),
      <String>['c1', 'c2', 'c0', 'c3', 'c4'],
    );
    final reloaded = _controller(backend);
    addTearDown(reloaded.dispose);
    await reloaded.load();
    expect(
      reloaded.pinned.map((chat) => chat.chatId).toList(),
      <String>['c1', 'c2', 'c0', 'c3', 'c4'],
    );
  });

  testWidgets('ORG-01 STF-03 mute presets and until I read clear on read', (
    tester,
  ) async {
    _view(tester);
    final backend = FakeChatListBackend(
      chats: <SgChatSummary>[
        testChat('sara', preview: 'Salam', unreadCount: 1),
      ],
    );
    final controller = _controller(backend);
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatListScreen(controller: controller)),
    );
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('sg-chat-row-sara')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-actions')), findsOneWidget);
    for (final label in <String>[
      '1 hour',
      '8 hours',
      '1 week',
      'Always',
      'Until I read',
    ]) {
      expect(sgLockText(label), findsWidgets, reason: label);
    }
    await tester.tap(find.byKey(const ValueKey('sg-chat-mute-until_read')));
    await tester.pumpAndSettle();
    expect(backend.muteCalls['sara'], SgMuteChoice.untilRead);
    expect(find.byKey(const ValueKey('sg-chat-mute-sara')), findsOneWidget);
    await tester.longPress(find.byKey(const ValueKey('sg-chat-row-sara')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-chat-action-read')));
    await tester.pumpAndSettle();
    expect(backend.byId('sara')!.muteUntilRead, isFalse);
    expect(backend.byId('sara')!.unreadCount, 0);
    expect(find.byKey(const ValueKey('sg-chat-mute-sara')), findsNothing);
    await tester.longPress(find.byKey(const ValueKey('sg-chat-row-sara')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-chat-mute-1h')));
    await tester.pumpAndSettle();
    expect(backend.muteCalls['sara'], SgMuteChoice.oneHour);
    expect(find.byKey(const ValueKey('sg-chat-mute-sara')), findsOneWidget);
  });

  testWidgets('ORG-05 swipe previews on first use, archives, and archived screen unarchives', (
    tester,
  ) async {
    _view(tester);
    final backend = FakeChatListBackend(
      chats: <SgChatSummary>[testChat('sara', preview: 'Salam')],
    );
    final bridge = RecordingPlatformBridge();
    final controller = _controller(
      backend,
      bridge: bridge,
      swipePreviewed: false,
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatListScreen(controller: controller),
        bridge: bridge,
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.swipePreviewed, isFalse);
    await tester.drag(
      find.byKey(const ValueKey('sg-chat-row-sara')),
      const Offset(400, 0),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-swipe-preview')), findsOneWidget);
    expect(backend.byId('sara')!.archived, isFalse);
    await tester.tap(find.byKey(const ValueKey('sg-swipe-preview-ok')));
    await tester.pumpAndSettle();
    expect(controller.swipePreviewed, isTrue);
    expect(bridge.writes[SgSettingKeys.chatSwipePreviewed], 'true');
    await tester.drag(
      find.byKey(const ValueKey('sg-chat-row-sara')),
      const Offset(400, 0),
    );
    await tester.pumpAndSettle();
    expect(backend.byId('sara')!.archived, isTrue);
    expect(find.byKey(const ValueKey('sg-chat-row-sara')), findsNothing);
    expect(find.byKey(const ValueKey('sg-chatlist-empty')), findsOneWidget);

    final archived = _controller(backend, bridge: bridge, archived: true);
    addTearDown(archived.dispose);
    await archived.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgArchivedScreen(controller: archived),
        bridge: bridge,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-archived-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-chat-row-sara')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-archived-unarchive-sara')));
    await tester.pumpAndSettle();
    expect(backend.byId('sara')!.archived, isFalse);
    expect(find.byKey(const ValueKey('sg-archived-empty')), findsOneWidget);
  });

  testWidgets('ORG-05 swipe actions remap and the actions menu is the accessible alternative', (
    tester,
  ) async {
    _view(tester);
    final backend = FakeChatListBackend(
      chats: <SgChatSummary>[testChat('sara', preview: 'Salam')],
    );
    final bridge = RecordingPlatformBridge(
      settings: <String, String?>{SgSettingKeys.chatSwipePreviewed: 'true'},
    );
    final controller = _controller(backend, bridge: bridge);
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatListScreen(controller: controller),
        bridge: bridge,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-chatlist-settings')));
    await tester.pumpAndSettle();
    final rightPin = find.descendant(
      of: find.byKey(const ValueKey('sg-swipe-right')),
      matching: find.text('Pin'),
    );
    await tester.ensureVisible(rightPin);
    await tester.tap(rightPin);
    await tester.pumpAndSettle();
    expect(controller.swipeMapping.startToEnd, SgSwipeAction.pin);
    expect(bridge.writes[SgSettingKeys.chatSwipeActions], startsWith('pin,'));
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('sg-chat-row-sara')),
      const Offset(400, 0),
    );
    await tester.pumpAndSettle();
    expect(backend.byId('sara')!.isPinned, isTrue);
    // The menu offers the same actions without a swipe.
    await tester.longPress(find.byKey(const ValueKey('sg-chat-row-sara')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-action-archive')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-chat-action-pin')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-chat-action-unread')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-chat-action-unread')));
    await tester.pumpAndSettle();
    expect(backend.byId('sara')!.markedUnread, isTrue);
  });

  testWidgets('ORG-07 ORG-05 unread filter, one-tap mark as unread and label colour dot', (
    tester,
  ) async {
    _view(tester);
    final backend = FakeChatListBackend(
      chats: <SgChatSummary>[
        testChat('a', preview: 'One', unreadCount: 2),
        testChat('b', preview: 'Two', updatedAtMs: _now - 1000),
      ],
    );
    final controller = _controller(backend);
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatListScreen(controller: controller)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-unread-count-a')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-chatlist-unread-filter')));
    await tester.pumpAndSettle();
    expect(controller.unreadOnly, isTrue);
    expect(find.byKey(const ValueKey('sg-chat-row-a')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-chat-row-b')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('sg-chatlist-unread-filter')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-row-b')), findsOneWidget);
    await tester.longPress(find.byKey(const ValueKey('sg-chat-row-b')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-chat-action-unread')));
    await tester.pumpAndSettle();
    expect(backend.byId('b')!.markedUnread, isTrue);
    expect(
      find.byKey(const ValueKey('sg-chat-unread-dot-b')),
      findsOneWidget,
    );
    await tester.longPress(find.byKey(const ValueKey('sg-chat-row-b')));
    await tester.pumpAndSettle();
    final colourTap = find.byKey(const ValueKey('sg-chat-label-danger'));
    await tester.ensureVisible(colourTap);
    await tester.tap(colourTap);
    await tester.pumpAndSettle();
    expect(backend.byId('b')!.labelColor, 'danger');
    final dot = tester.widget<Container>(
      find.byKey(const ValueKey('sg-chat-unread-dot-b')),
    );
    final expected = SgThemeData.resolve(
      themeId: 'dusk',
      accentId: 'dawn',
    ).tokenTheme.danger;
    expect((dot.decoration! as BoxDecoration).color, expected);
  });

  testWidgets('ORG-02 SCR-035 folders manager creates, validates, edits, reorders and deletes', (
    tester,
  ) async {
    _view(tester, size: const Size(420, 1100));
    final backend = FakeChatListBackend(
      chats: <SgChatSummary>[testChat('a', preview: 'One', unreadCount: 1)],
    );
    final controller = _controller(backend);
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(home: SgFoldersScreen(controller: controller)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-folders-empty')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-folder-create-empty')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-folder-editor')), findsOneWidget);
    // Empty names are rejected.
    await tester.tap(find.byKey(const ValueKey('sg-folder-save')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-folder-editor')), findsOneWidget);
    expect(backend.folders, isEmpty);
    await tester.enterText(
      find.byKey(const ValueKey('sg-folder-name')),
      'Work',
    );
    await tester.tap(find.byKey(const ValueKey('sg-folder-icon-star')));
    await tester.tap(find.byKey(const ValueKey('sg-folder-color-info')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sg-folder-save')));
    await tester.pumpAndSettle();
    expect(backend.folders, hasLength(1));
    final work = backend.folders.single;
    expect(work.name, 'Work');
    expect(work.icon, 'star');
    expect(work.color, 'info');
    expect(find.byKey(ValueKey('sg-folder-card-${work.id}')), findsOneWidget);

    // Second folder with an auto-rule shows its unread count.
    await tester.tap(find.byKey(const ValueKey('sg-folder-create')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('sg-folder-name')),
      'Urgent',
    );
    final unreadRule = find.descendant(
      of: find.byKey(const ValueKey('sg-folder-rule')),
      matching: find.text('Unread'),
    );
    await tester.ensureVisible(unreadRule);
    await tester.tap(unreadRule);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sg-folder-save')));
    await tester.pumpAndSettle();
    expect(backend.folders, hasLength(2));
    final urgent = backend.folders.firstWhere((f) => f.name == 'Urgent');
    expect(urgent.rule, SgFolderRule.unread);
    expect(find.byKey(ValueKey('sg-folder-unread-${urgent.id}')), findsOneWidget);
    expect(sgLockText('1 unread'), findsWidgets);

    // Reorder, edit and delete.
    await tester.tap(find.byKey(ValueKey('sg-folder-down-${work.id}')));
    await tester.pumpAndSettle();
    expect(backend.folderOrderCalls, <String>[urgent.id, work.id]);
    await tester.tap(find.byKey(ValueKey('sg-folder-edit-${work.id}')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('sg-folder-name')),
      'Office',
    );
    await tester.tap(find.byKey(const ValueKey('sg-folder-save')));
    await tester.pumpAndSettle();
    expect(backend.byIdFolder(work.id)!.name, 'Office');
    await tester.tap(find.byKey(ValueKey('sg-folder-delete-${work.id}')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-dialog')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-dialog-confirm')));
    await tester.pumpAndSettle();
    expect(backend.folders.map((f) => f.id), isNot(contains(work.id)));
    expect(find.byKey(ValueKey('sg-folder-card-${work.id}')), findsNothing);
  });

  testWidgets('ORG-02 Space switcher shows folder unread counts and filters the list', (
    tester,
  ) async {
    _view(tester);
    final backend = FakeChatListBackend(
      chats: <SgChatSummary>[
        testChat('a', preview: 'One', unreadCount: 1),
        testChat('b', preview: 'Two', updatedAtMs: _now - 1000),
      ],
      folders: <SgChatFolder>[
        _folder('hot', name: 'Hot', rule: SgFolderRule.unread),
      ],
    );
    final controller = _controller(backend);
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatListScreen(controller: controller)),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('sg-folder-chip-hot')),
      findsOneWidget,
    );
    expect(sgLockText('Hot · 1 unread'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-folder-chip-hot')));
    await tester.pumpAndSettle();
    expect(controller.folderId, 'hot');
    expect(find.byKey(const ValueKey('sg-chat-row-a')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-chat-row-b')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('sg-folder-chip-all')));
    await tester.pumpAndSettle();
    expect(controller.folderId, isNull);
    expect(find.byKey(const ValueKey('sg-chat-row-b')), findsOneWidget);
    // Move a chat into a folder from the actions menu.
    await tester.longPress(find.byKey(const ValueKey('sg-chat-row-b')));
    await tester.pumpAndSettle();
    final move = find.byKey(const ValueKey('sg-chat-folder-hot'));
    await tester.ensureVisible(move);
    await tester.tap(move);
    await tester.pumpAndSettle();
    expect(backend.byId('b')!.folderId, 'hot');
  });

  testWidgets('states: chat list, folders and archived show loading, empty, error with retry, offline and permission', (
    tester,
  ) async {
    _view(tester);
    final backend = FakeChatListBackend();
    final bridge = RecordingPlatformBridge();
    final list = _controller(backend, bridge: bridge);
    addTearDown(list.dispose);
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatListScreen(controller: list),
        bridge: bridge,
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('sg-chatlist-loading')), findsOneWidget);
    await list.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chatlist-empty')), findsOneWidget);
    backend.loadError = Exception('boom');
    await list.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chatlist-error')), findsOneWidget);
    backend.loadError = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chatlist-empty')), findsOneWidget);
    backend.loadError = const SgGatewayHttpException.offline();
    await list.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chatlist-offline')), findsOneWidget);
    backend.loadError = const SgGatewayHttpException.status(403);
    await list.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chatlist-permission')), findsOneWidget);
    backend.loadError = null;
    await list.load();
    await tester.pumpAndSettle();

    // Folders manager states.
    final folders = _controller(backend, bridge: bridge);
    addTearDown(folders.dispose);
    await folders.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgFoldersScreen(controller: folders),
        bridge: bridge,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-folders-empty')), findsOneWidget);
    backend.loadError = Exception('folders');
    await folders.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-folders-error')), findsOneWidget);
    backend.loadError = const SgGatewayHttpException.offline();
    await folders.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-folders-offline')), findsOneWidget);
    backend.loadError = const SgGatewayHttpException.status(403);
    await folders.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-folders-permission')), findsOneWidget);
    backend.loadError = null;

    // Archived chats states.
    final archived = _controller(backend, bridge: bridge, archived: true);
    addTearDown(archived.dispose);
    await archived.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgArchivedScreen(controller: archived),
        bridge: bridge,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-archived-empty')), findsOneWidget);
    backend.loadError = Exception('archived');
    await archived.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-archived-error')), findsOneWidget);
    backend.loadError = const SgGatewayHttpException.offline();
    await archived.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-archived-offline')), findsOneWidget);
    backend.loadError = const SgGatewayHttpException.status(403);
    await archived.load();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-archived-permission')), findsOneWidget);
  });

  testWidgets('ORG-13 chat list screens render Urdu RTL at 200% text in four themes with semantics', (
    tester,
  ) async {
    _view(tester, size: const Size(420, 1200));
    for (final themeId in <String>['dusk', 'parchment', 'amoled', 'hc-dark']) {
      final backend = FakeChatListBackend(
        chats: <SgChatSummary>[
          testChat('sara', title: 'سارہ', preview: 'السلام علیکم', unreadCount: 1),
        ],
        folders: <SgChatFolder>[
          _folder('kaam', name: 'کام', rule: SgFolderRule.unread),
        ],
      );
      final bridge = RecordingPlatformBridge(
        settings: <String, String?>{SgSettingKeys.chatSwipePreviewed: 'true'},
      );
      final list = _controller(backend, bridge: bridge);
      addTearDown(list.dispose);
      await list.load();
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgChatListScreen(controller: list),
          bridge: bridge,
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          themeId: themeId,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-chatlist-screen')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-chat-row-sara')), findsOneWidget);
      expect(tester.takeException(), isNull);

      final archived = _controller(backend, bridge: bridge, archived: true);
      addTearDown(archived.dispose);
      await archived.load();
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgArchivedScreen(controller: archived),
          bridge: bridge,
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          themeId: themeId,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-archived-screen')), findsOneWidget);
      expect(tester.takeException(), isNull);

      final folders = _controller(backend, bridge: bridge);
      addTearDown(folders.dispose);
      await folders.load();
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgFoldersScreen(controller: folders),
          bridge: bridge,
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          themeId: themeId,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-folders-screen')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-folder-card-kaam')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    final backend = FakeChatListBackend(
      chats: <SgChatSummary>[
        testChat('sara', title: 'سارہ', preview: 'السلام علیکم'),
      ],
    );
    final list = _controller(backend);
    addTearDown(list.dispose);
    await list.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatListScreen(controller: list),
        locale: const Locale('ur'),
      ),
    );
    await tester.pumpAndSettle();
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel(RegExp('سارہ')), findsWidgets);
    semantics.dispose();
  });

  testWidgets('ORG-01 pin limit still applies when the current filter hides pins', (
    tester,
  ) async {
    _view(tester);
    final backend = FakeChatListBackend(
      chats: <SgChatSummary>[
        for (var i = 0; i < 5; i++)
          testChat('p$i', preview: 'Pinned', pinned: true, pinOrder: i),
        testChat('u', preview: 'Unread', unreadCount: 1),
      ],
    );
    final controller = _controller(backend);
    addTearDown(controller.dispose);
    await controller.load();
    await controller.toggleUnreadFilter();
    expect(controller.pinned, isEmpty);
    expect(controller.items.map((chat) => chat.chatId), <String>['u']);
    await controller.togglePin(controller.items.single);
    expect(controller.pinLimitReached, isTrue);
    expect(backend.byId('u')!.isPinned, isFalse);
  });

  testWidgets('PRF-04 tap on the unread filter responds under 100 ms', (
    tester,
  ) async {
    _view(tester);
    final backend = FakeChatListBackend(
      chats: <SgChatSummary>[
        testChat('a', preview: 'One', unreadCount: 1),
        testChat('b', preview: 'Two', updatedAtMs: _now - 1000),
      ],
    );
    final controller = _controller(backend);
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatListScreen(controller: controller)),
    );
    await tester.pumpAndSettle();
    // Warm the pointer gesture arena on a harmless target before timing.
    await tester.tap(find.text('Chats'));
    await tester.pump();
    final watch = Stopwatch()..start();
    await tester.tap(find.byKey(const ValueKey('sg-chatlist-unread-filter')));
    watch.stop();
    await tester.pumpAndSettle();
    expect(controller.unreadOnly, isTrue);
    expect(watch.elapsedMilliseconds, lessThan(100));
    // ignore: avoid_print
    print('SG_TAP_RESPONSE_MS P07A-S02 ${watch.elapsedMilliseconds}');
  });

  testWidgets('routes: chat rows and entries push /chats, /chats/folders, /chats/archived and the thread', (
    tester,
  ) async {
    _view(tester);
    final backend = FakeChatListBackend(
      chats: <SgChatSummary>[testChat('sara', preview: 'Salam')],
    );
    final controller = _controller(backend);
    addTearDown(controller.dispose);
    await controller.load();
    final pushed = <RouteSettings>[];
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatListScreen(controller: controller),
        pushedRoutes: pushed,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-chatlist-folders')));
    await tester.pumpAndSettle();
    expect(pushed.last.name, '/chats/folders');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-chatlist-archived')));
    await tester.pumpAndSettle();
    expect(pushed.last.name, '/chats/archived');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-chat-row-sara')));
    await tester.pumpAndSettle();
    expect(pushed.last.name, '/chats/sara');
  });
}
