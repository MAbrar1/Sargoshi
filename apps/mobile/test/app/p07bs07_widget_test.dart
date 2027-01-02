// @summary Widget and controller tests for P07B-S07: Space switcher chip and sheet SCR-187 with unread dots, switching under 300 ms and tap under 100 ms, locked Space unlock with app lock PIN, Space editor SCR-188, audience lists SCR-208, reusable audience picker CMP-41, chat info Spaces STE-31, status audience lists, RTL Urdu at 200% in four themes and TalkBack semantics.
// SG:SPC-01 SG:ORG-16 SG:STB-26 SG:STE-31 SG:STE-32 SG:CMP-33 SG:CMP-41 SG:SCR-187 SG:SCR-188 SG:SCR-208
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_app_lock.dart';
import 'package:sargoshi/data/sg_chat_list_models.dart';
import 'package:sargoshi/data/sg_gateway_http.dart';
import 'package:sargoshi/data/sg_spaces_models.dart';
import 'package:sargoshi/data/sg_transport.dart';
import 'package:sargoshi/features/chats/application/sg_chat_list_controller.dart';
import 'package:sargoshi/features/chats/application/sg_messaging_providers.dart';
import 'package:sargoshi/features/chats/application/sg_organisation_controller.dart';
import 'package:sargoshi/features/chats/application/sg_spaces_controller.dart';
import 'package:sargoshi/features/chats/presentation/audience_lists_screen.dart';
import 'package:sargoshi/features/chats/presentation/audience_picker_sheet.dart';
import 'package:sargoshi/features/chats/presentation/chat_info_screen.dart';
import 'package:sargoshi/features/chats/presentation/chat_list_screen.dart';
import 'package:sargoshi/features/chats/presentation/space_editor_screen.dart';
import 'package:sargoshi/features/profile/application/sg_profile_providers.dart';
import 'package:sargoshi/features/profile/presentation/status_picker_sheet.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';
import 'package:sargoshi/shared/sg_inputs.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_chat_list_test_support.dart';
import '../support/sg_organisation_test_support.dart';
import '../support/sg_profile_test_support.dart';
import '../support/sg_spaces_test_support.dart';
import '../support/sg_test_support.dart';

const int _now = 1700000000000;

void _view(WidgetTester tester, {Size size = const Size(420, 1400)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

List<SgSpace> _defaultSpaces() => <SgSpace>[
  testSpace(sgPersonalSpaceId, name: 'Personal', builtin: true),
  testSpace(
    sgWorkSpaceId,
    name: 'Work',
    icon: 'star',
    color: 'info',
    sortOrder: 1,
  ),
  testSpace(
    sgFamilySpaceId,
    name: 'Family',
    icon: 'users-three',
    color: 'success',
    sortOrder: 2,
  ),
];

void main() {
  group('Spaces controller', () {
    test('SPC-01 STE-32 loads, creates, reorders, locks and deletes Spaces', () async {
      final backend = RecordingSpacesBackend(
        spaces: _defaultSpaces(),
        unread: <String, int>{sgPersonalSpaceId: 2, sgWorkSpaceId: 5},
      );
      final controller = SgSpacesController(
        backend: backend,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      expect(controller.status, SgSpacesStatus.ready);
      expect(controller.spaces.map((space) => space.id), <String>[
        sgPersonalSpaceId,
        sgWorkSpaceId,
        sgFamilySpaceId,
      ]);
      expect(controller.unreadCounts[sgWorkSpaceId], 5);
      expect(controller.activeSpaceId, sgPersonalSpaceId);

      final school = await controller.createSpace(
        name: '  School  ',
        icon: 'heartbeat',
        color: 'warning',
        notifyProfile: SgSpaceNotifyProfile.afterHours,
      );
      expect(school, isNotNull);
      expect(school!.name, 'School');
      expect(school.quietStartMin, sgSpaceAfterHoursStartMin);
      expect(school.quietEndMin, sgSpaceAfterHoursEndMin);
      expect(await controller.createSpace(name: '', icon: 'star', color: 'info'), isNull);

      await controller.moveSpace(sgFamilySpaceId, -1);
      expect(controller.spaces.map((space) => space.id), <String>[
        sgPersonalSpaceId,
        sgFamilySpaceId,
        sgWorkSpaceId,
        school.id,
      ]);
      expect(backend.reorderCalls.last, containsAllInOrder(<String>[
        sgPersonalSpaceId,
        sgFamilySpaceId,
        sgWorkSpaceId,
        school.id,
      ]));

      final work = controller.spaceById(sgWorkSpaceId)!;
      expect(controller.isSpaceLocked(work), isFalse);
      final locked = work.copyWith(locked: true);
      expect(await controller.saveSpace(locked), isTrue);
      expect(controller.isSpaceLocked(controller.spaceById(sgWorkSpaceId)!), isTrue);
      controller.markSpaceUnlocked(sgWorkSpaceId);
      expect(controller.isSpaceLocked(controller.spaceById(sgWorkSpaceId)!), isFalse);

      // Built-in Personal cannot be deleted.
      expect(await controller.deleteSpace(sgPersonalSpaceId), isFalse);
      expect(await controller.deleteSpace(school.id), isTrue);
      expect(controller.spaceById(school.id), isNull);
      expect(backend.deletedSpaces, <String>[school.id]);
    });

    test('ORG-16 STB-26 audience lists create, usage flags, members and delete', () async {
      final backend = RecordingSpacesBackend(
        spaces: _defaultSpaces(),
        people: <String>['hamza', 'sara'],
      );
      final controller = SgSpacesController(
        backend: backend,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      expect(controller.audienceLists, isEmpty);
      final created = await controller.createAudienceList(
        name: ' Family ',
        color: 'success',
      );
      expect(created, isNotNull);
      expect(created!.name, 'Family');
      expect(await controller.createAudienceList(name: '', color: 'accent'), isNull);

      expect(
        await controller.setAudienceUse(
          created,
          SgAudienceUse.lastSeen,
          true,
        ),
        isTrue,
      );
      expect(
        await controller.setAudienceUse(
          controller.audienceLists.single,
          SgAudienceUse.calls,
          true,
        ),
        isTrue,
      );
      expect(
        await controller.setAudienceMembers(controller.audienceLists.single, <String>{
          'Sara',
          'hamza',
        }),
        isTrue,
      );
      final list = controller.audienceLists.single;
      expect(list.useLastSeen, isTrue);
      expect(list.useCalls, isTrue);
      expect(list.useMoments, isFalse);
      expect(list.members, <String>['hamza', 'sara']);
      expect(await controller.deleteAudienceList(list.id), isTrue);
      expect(controller.audienceLists, isEmpty);
      expect(backend.deletedAudienceLists, <String>[list.id]);
    });

    test('SPC-01 SgGatewayHttpException maps to offline and permission banners on save failure', () async {
      final backend = RecordingSpacesBackend(spaces: _defaultSpaces());
      final controller = SgSpacesController(
        backend: backend,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      backend.mutateError = const SgGatewayHttpException.offline();
      expect(
        await controller.createAudienceList(name: 'Family', color: 'success'),
        isNull,
      );
      expect(controller.offlineBanner, isTrue);
      backend.mutateError = const SgGatewayHttpException.status(403);
      expect(
        await controller.createAudienceList(name: 'Family', color: 'success'),
        isNull,
      );
      expect(controller.permissionBanner, isTrue);
      backend.loadError = const SgGatewayHttpException.offline();
      await controller.refresh();
      expect(controller.status, SgSpacesStatus.offline);
      backend.loadError = const SgGatewayHttpException.status(401);
      await controller.refresh();
      expect(controller.status, SgSpacesStatus.permissionDenied);
      backend.loadError = SgTransientSendError('offline');
      await controller.refresh();
      expect(controller.status, SgSpacesStatus.offline);
      backend.loadError = StateError('boom');
      await controller.refresh();
      expect(controller.status, SgSpacesStatus.error);
    });
  });

  group('Chat list Spaces SCR-187 CMP-33', () {
    testWidgets('CMP-33 SPC-01 Space chip opens switcher sheet with unread dots and switches under 300 ms', (tester) async {
      _view(tester);
      final chatBackend = FakeChatListBackend(
        chats: <SgChatSummary>[
          testChat('c_personal', title: 'Family group', unreadCount: 1),
          testChat(
            'c_work',
            title: 'Work standup',
            spaceId: sgWorkSpaceId,
            unreadCount: 2,
          ),
        ],
      );
      final spacesBackend = RecordingSpacesBackend(
        spaces: _defaultSpaces(),
        unread: <String, int>{sgPersonalSpaceId: 1, sgWorkSpaceId: 2},
      );
      final spaces = SgSpacesController(
        backend: spacesBackend,
        clockMs: () => _now,
      );
      final controller = SgChatListController(
        backend: chatBackend,
        spacesController: spaces,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      addTearDown(spaces.dispose);
      await spaces.load();
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(home: SgChatListScreen(controller: controller)),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-space-chip')), findsOneWidget);
      expect(find.text('Family group'), findsOneWidget);
      expect(find.text('Work standup'), findsNothing);

      // Warm open, then measure the second tap on the Space chip.
      await tester.tap(find.byKey(const ValueKey('sg-space-chip')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-space-switcher')), findsOneWidget);
      Navigator.of(
        tester.element(find.byKey(const ValueKey('sg-space-switcher'))),
      ).pop();
      await tester.pumpAndSettle();
      final tapWatch = Stopwatch()..start();
      await tester.tap(find.byKey(const ValueKey('sg-space-chip')));
      tapWatch.stop();
      // ignore: avoid_print
      print('SG_TAP_RESPONSE_MS P07B-S07 space-chip=${tapWatch.elapsedMilliseconds}');
      expect(tapWatch.elapsedMilliseconds, lessThan(100));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-space-switcher')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-space-row-personal')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-space-row-work')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-space-row-family')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('sg-space-row-work')),
          matching: find.byKey(const ValueKey('sg-space-unread-dot')),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('sg-space-row-work')));
      await tester.pumpAndSettle();
      expect(controller.spaceId, sgWorkSpaceId);
      expect(find.text('Work standup'), findsOneWidget);
      expect(find.text('Family group'), findsNothing);
      expect(controller.folders, isEmpty);

      await controller.selectSpace(sgPersonalSpaceId);
      await tester.pumpAndSettle();
      final switchWatch = Stopwatch()..start();
      await controller.selectSpace(sgWorkSpaceId);
      switchWatch.stop();
      // ignore: avoid_print
      print('SG_SPACE_SWITCH_MS P07B-S07 to-work=${switchWatch.elapsedMilliseconds}');
      expect(switchWatch.elapsedMilliseconds, lessThan(300));
      await tester.pumpAndSettle();
      expect(find.text('Work standup'), findsOneWidget);
    });

    testWidgets('SPC-01 STE-32 locked Space hides chats and unlocks with the app lock PIN', (tester) async {
      _view(tester);
      final bridge = RecordingPlatformBridge();
      await prepareAppLock(bridge, mode: SgAppLockMode.pin, pin: '482913');
      final spacesBackend = RecordingSpacesBackend(
        spaces: <SgSpace>[
          testSpace(sgPersonalSpaceId, name: 'Personal', builtin: true),
          testSpace(
            sgWorkSpaceId,
            name: 'Work',
            icon: 'star',
            color: 'info',
            sortOrder: 1,
            locked: true,
          ),
        ],
        unread: <String, int>{sgWorkSpaceId: 3},
      );
      final spaces = SgSpacesController(
        backend: spacesBackend,
        clockMs: () => _now,
      );
      final controller = SgChatListController(
        backend: FakeChatListBackend(
          chats: <SgChatSummary>[
            testChat('c_personal', title: 'Family group'),
            testChat(
              'c_work',
              title: 'Work standup',
              spaceId: sgWorkSpaceId,
              unreadCount: 3,
            ),
          ],
        ),
        spacesController: spaces,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      addTearDown(spaces.dispose);
      await spaces.load();
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(
          bridge: bridge,
          appLockPlatform: FakeAppLockPlatform(),
          initialSettings: const SgInitialSettings(
            appLockMode: 'pin',
            lockAfter: '1m',
          ),
          overrides: <Override>[
            sgAppLockPinDeriverProvider.overrideWithValue(testAppLockPinDeriver),
          ],
          home: SgChatListScreen(controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Family group'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('sg-space-chip')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-space-row-work')));
      await tester.pumpAndSettle();
      expect(controller.spaceId, sgWorkSpaceId);
      expect(controller.status, SgChatListStatus.locked);
      expect(find.byKey(const ValueKey('sg-chatlist-locked')), findsOneWidget);
      expect(find.text('Work standup'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('sg-chatlist-unlock')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-space-unlock-sheet')), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('sg-space-unlock-pin')),
        '111111',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('sg-space-unlock-submit')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('sg-space-unlock-error')), findsOneWidget);
      expect(controller.status, SgChatListStatus.locked);

      await tester.enterText(
        find.byKey(const ValueKey('sg-space-unlock-pin')),
        '482913',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('sg-space-unlock-submit')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(controller.status, SgChatListStatus.ready);
      expect(find.text('Work standup'), findsOneWidget);
      expect(find.text('Family group'), findsNothing);
    });

    testWidgets('SPC-01 locked Space without app lock shows an honest message and link to app lock', (tester) async {
      _view(tester);
      final spacesBackend = RecordingSpacesBackend(
        spaces: <SgSpace>[
          testSpace(sgPersonalSpaceId, name: 'Personal', builtin: true),
          testSpace(
            sgWorkSpaceId,
            name: 'Work',
            sortOrder: 1,
            locked: true,
          ),
        ],
      );
      final spaces = SgSpacesController(backend: spacesBackend, clockMs: () => _now);
      final controller = SgChatListController(
        backend: FakeChatListBackend(
          chats: <SgChatSummary>[testChat('c_work', spaceId: sgWorkSpaceId)],
        ),
        spacesController: spaces,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      addTearDown(spaces.dispose);
      await spaces.load();
      spaces.selectSpace(sgWorkSpaceId);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(home: SgChatListScreen(controller: controller)),
      );
      await tester.pumpAndSettle();
      expect(controller.status, SgChatListStatus.locked);
      await tester.tap(find.byKey(const ValueKey('sg-chatlist-unlock')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('sg-space-unlock-needs-lock')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('sg-space-open-applock')), findsOneWidget);
    });

    testWidgets('SCR-187 switcher shows loading, error with retry, offline and permission states', (tester) async {
      _view(tester);
      final backend = RecordingSpacesBackend(spaces: _defaultSpaces());
      final spaces = SgSpacesController(backend: backend, clockMs: () => _now);
      addTearDown(spaces.dispose);
      await spaces.load();
      final controller = SgChatListController(
        backend: FakeChatListBackend(),
        spacesController: spaces,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(home: SgChatListScreen(controller: controller)),
      );
      await tester.pumpAndSettle();

      backend.loadError = StateError('boom');
      await spaces.refresh();
      await tester.tap(find.byKey(const ValueKey('sg-space-chip')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-space-switcher-error')), findsOneWidget);
      backend.loadError = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-space-row-work')), findsOneWidget);
      Navigator.of(tester.element(find.byKey(const ValueKey('sg-space-switcher')))).pop();
      await tester.pumpAndSettle();

      backend.loadError = const SgGatewayHttpException.offline();
      await spaces.refresh();
      await tester.tap(find.byKey(const ValueKey('sg-space-chip')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-space-switcher-error')), findsOneWidget);
      expect(find.text('Spaces stay on this phone').evaluate().isNotEmpty || find.textContaining('offline').evaluate().isNotEmpty, isTrue);
      Navigator.of(tester.element(find.byKey(const ValueKey('sg-space-switcher')))).pop();
      await tester.pumpAndSettle();

      backend.loadError = const SgGatewayHttpException.status(403);
      await spaces.refresh();
      await tester.tap(find.byKey(const ValueKey('sg-space-chip')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-space-switcher-error')), findsOneWidget);
      expect(find.textContaining('not available').evaluate().isNotEmpty, isTrue);
    });

    testWidgets('SCR-187 STE-32 preset create, reorder, edit link and custom create from the switcher', (tester) async {
      _view(tester);
      final pushed = <RouteSettings>[];
      final backend = RecordingSpacesBackend(
        spaces: <SgSpace>[
          testSpace(sgPersonalSpaceId, name: 'Personal', builtin: true),
        ],
      );
      final spaces = SgSpacesController(backend: backend, clockMs: () => _now);
      final controller = SgChatListController(
        backend: FakeChatListBackend(),
        spacesController: spaces,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      addTearDown(spaces.dispose);
      await spaces.load();
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(
          pushedRoutes: pushed,
          home: SgChatListScreen(controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-space-chip')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-space-preset-work')));
      await tester.pumpAndSettle();
      expect(spaces.spaceById(sgWorkSpaceId), isNotNull);
      expect(controller.spaceId, sgWorkSpaceId);

      await tester.tap(find.byKey(const ValueKey('sg-space-chip')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-space-preset-family')));
      await tester.pumpAndSettle();
      expect(spaces.spaceById(sgFamilySpaceId), isNotNull);
      expect(controller.spaceId, sgFamilySpaceId);

      await tester.tap(find.byKey(const ValueKey('sg-space-chip')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-space-up-family')));
      await tester.pumpAndSettle();
      expect(
        spaces.spaces.map((space) => space.id).toList(),
        <String>[sgPersonalSpaceId, sgFamilySpaceId, sgWorkSpaceId],
      );

      await tester.tap(find.byKey(const ValueKey('sg-space-edit-work')));
      await tester.pumpAndSettle();
      expect(
        pushed.map((route) => route.name),
        contains('/spaces/work'),
      );
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('sg-space-chip')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-space-create-custom')));
      await tester.pumpAndSettle();
      expect(pushed.map((route) => route.name), contains('/spaces/new'));
    });
  });

  group('Space editor SCR-188', () {
    testWidgets('SCR-188 SPC-01 edits name, icon, colour, notifications and lock; creates and deletes custom Spaces', (tester) async {
      _view(tester);
      final pushed = <RouteSettings>[];
      final backend = RecordingSpacesBackend(spaces: _defaultSpaces());
      final spaces = SgSpacesController(backend: backend, clockMs: () => _now);
      addTearDown(spaces.dispose);
      await spaces.load();
      await tester.pumpWidget(
        sgLockTestApp(
          pushedRoutes: pushed,
          home: SgSpaceEditorScreen(spaceId: sgWorkSpaceId, controller: spaces),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-space-editor')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-space-delete')), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('sg-space-name')),
        'Office',
      );
      await tester.tap(find.byKey(const ValueKey('sg-space-icon-heartbeat')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-space-color-danger')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('After hours'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('sg-space-notify-body')),
        findsOneWidget,
      );
      await _reveal(tester, find.byKey(const ValueKey('sg-space-lock')));
      await tester.tap(find.byKey(const ValueKey('sg-space-lock')));
      await tester.pumpAndSettle();
      await _reveal(tester, find.byKey(const ValueKey('sg-space-save')));
      await tester.tap(find.byKey(const ValueKey('sg-space-save')));
      await tester.pumpAndSettle();
      final saved = spaces.spaceById(sgWorkSpaceId)!;
      expect(saved.name, 'Office');
      expect(saved.icon, 'heartbeat');
      expect(saved.color, 'danger');
      expect(saved.notifyProfile, SgSpaceNotifyProfile.afterHours);
      expect(saved.locked, isTrue);

      // Delete custom Space with confirm dialog.
      await tester.pumpWidget(
        sgLockTestApp(home: SgSpaceEditorScreen(spaceId: sgWorkSpaceId, controller: spaces)),
      );
      await tester.pumpAndSettle();
      await _reveal(tester, find.byKey(const ValueKey('sg-space-delete')));
      await tester.tap(find.byKey(const ValueKey('sg-space-delete')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-dialog')), findsOneWidget);
      await tester.tap(find.text('Delete Space').last);
      await tester.pumpAndSettle();
      expect(spaces.spaceById(sgWorkSpaceId), isNull);

      // Create a custom Space.
      await tester.pumpWidget(
        sgLockTestApp(home: SgSpaceEditorScreen(spaceId: 'new', controller: spaces)),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sg-space-name')),
        'Hobbies',
      );
      await _reveal(tester, find.byKey(const ValueKey('sg-space-save')));
      await tester.tap(find.byKey(const ValueKey('sg-space-save')));
      await tester.pumpAndSettle();
      expect(spaces.spaces.any((space) => space.name == 'Hobbies'), isTrue);

      // Invalid name shows the error and saves nothing.
      await tester.pumpWidget(
        sgLockTestApp(home: SgSpaceEditorScreen(spaceId: 'new', controller: spaces)),
      );
      await tester.pumpAndSettle();
      await _reveal(tester, find.byKey(const ValueKey('sg-space-save')));
      await tester.tap(find.byKey(const ValueKey('sg-space-save')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Space name'), findsWidgets);
    });

    testWidgets('SCR-188 validates an empty existing name and shows offline failure text', (tester) async {
      _view(tester);
      final backend = RecordingSpacesBackend(spaces: _defaultSpaces());
      final spaces = SgSpacesController(backend: backend, clockMs: () => _now);
      addTearDown(spaces.dispose);
      await spaces.load();
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgSpaceEditorScreen(spaceId: sgWorkSpaceId, controller: spaces),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('sg-space-name')), '   ');
      await _reveal(tester, find.byKey(const ValueKey('sg-space-save')));
      await tester.tap(find.byKey(const ValueKey('sg-space-save')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Enter a Space name'), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-space-editor')), findsOneWidget);

      await tester.enterText(find.byKey(const ValueKey('sg-space-name')), 'Office');
      backend.mutateError = const SgGatewayHttpException.offline();
      await tester.tap(find.byKey(const ValueKey('sg-space-save')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-space-editor-notice')), findsOneWidget);
      expect(find.textContaining('offline'), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-space-editor')), findsOneWidget);
    });

    testWidgets('SCR-188 built-in Personal hides delete and name edit; folders link opens /chats/folders', (tester) async {
      _view(tester);
      final pushed = <RouteSettings>[];
      final backend = RecordingSpacesBackend(spaces: _defaultSpaces());
      final spaces = SgSpacesController(backend: backend, clockMs: () => _now);
      addTearDown(spaces.dispose);
      await spaces.load();
      await tester.pumpWidget(
        sgLockTestApp(
          pushedRoutes: pushed,
          home: SgSpaceEditorScreen(
            spaceId: sgPersonalSpaceId,
            controller: spaces,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-space-delete')), findsNothing);
      final nameField = tester.widget<SgTextField>(
        find.byKey(const ValueKey('sg-space-name')),
      );
      expect(nameField.enabled, isFalse);
      await _reveal(tester, find.byKey(const ValueKey('sg-space-folders')));
      await tester.tap(find.byKey(const ValueKey('sg-space-folders')));
      await tester.pumpAndSettle();
      expect(spaces.activeSpaceId, sgPersonalSpaceId);
      expect(pushed.map((route) => route.name), contains('/chats/folders'));
    });

    testWidgets('SCR-188 unknown Space shows the not found state', (tester) async {
      _view(tester);
      final backend = RecordingSpacesBackend(spaces: _defaultSpaces());
      final spaces = SgSpacesController(backend: backend, clockMs: () => _now);
      addTearDown(spaces.dispose);
      await spaces.load();
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgSpaceEditorScreen(spaceId: 'missing', controller: spaces),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-space-not-found')), findsOneWidget);
    });
  });

  group('Audience lists SCR-208 and picker CMP-41', () {
    testWidgets('SCR-208 ORG-16 STB-26 empty state, create with people picker, usage toggles, edit and delete', (tester) async {
      _view(tester);
      final backend = RecordingSpacesBackend(
        spaces: _defaultSpaces(),
        people: <String>['hamza', 'sara'],
      );
      final spaces = SgSpacesController(backend: backend, clockMs: () => _now);
      addTearDown(spaces.dispose);
      await spaces.load();
      await tester.pumpWidget(
        sgLockTestApp(home: SgAudienceListsScreen(controller: spaces)),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-audience-screen')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-audience-empty')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('sg-audience-create-top')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-audience-editor')), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('sg-audience-name')),
        'Family',
      );
      await tester.tap(find.byKey(const ValueKey('sg-audience-color-success')));
      await tester.pumpAndSettle();
      await _reveal(tester, find.byKey(const ValueKey('sg-audience-choose-people')));
      await tester.tap(find.byKey(const ValueKey('sg-audience-choose-people')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-audience-picker')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('sg-audience-picker-tabs')),
        findsNothing,
      );
      await tester.tap(
        find.byKey(const ValueKey('sg-audience-picker-person-sara')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('sg-audience-picker-person-hamza')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-audience-picker-done')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-audience-member-sara')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-audience-member-hamza')), findsOneWidget);
      await _reveal(tester, find.byKey(const ValueKey('sg-audience-save')));
      await tester.tap(find.byKey(const ValueKey('sg-audience-save')));
      await tester.pumpAndSettle();

      final list = spaces.audienceLists.single;
      expect(list.name, 'Family');
      expect(list.color, 'success');
      expect(list.members, <String>['hamza', 'sara']);
      expect(find.byKey(ValueKey('sg-audience-card-${list.id}')), findsOneWidget);

      final usage = find.byKey(
        ValueKey('sg-audience-use-${list.id}-lastSeen'),
      );
      await _reveal(tester, usage);
      await tester.tap(usage);
      await tester.pumpAndSettle();
      expect(spaces.audienceLists.single.useLastSeen, isTrue);

      await _reveal(tester, find.byKey(ValueKey('sg-audience-edit-${list.id}')));
      await tester.tap(find.byKey(ValueKey('sg-audience-edit-${list.id}')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sg-audience-name')),
        'Close family',
      );
      await _reveal(tester, find.byKey(const ValueKey('sg-audience-save')));
      await tester.tap(find.byKey(const ValueKey('sg-audience-save')));
      await tester.pumpAndSettle();
      expect(spaces.audienceLists.single.name, 'Close family');

      await _reveal(tester, find.byKey(ValueKey('sg-audience-delete-${list.id}')));
      await tester.tap(find.byKey(ValueKey('sg-audience-delete-${list.id}')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete list').last);
      await tester.pumpAndSettle();
      expect(spaces.audienceLists, isEmpty);
      expect(find.byKey(const ValueKey('sg-audience-empty')), findsOneWidget);
    });

    testWidgets('SCR-208 audience editor keeps the sheet open with a notice when save fails', (tester) async {
      _view(tester);
      final backend = RecordingSpacesBackend(spaces: _defaultSpaces());
      final spaces = SgSpacesController(backend: backend, clockMs: () => _now);
      addTearDown(spaces.dispose);
      await spaces.load();
      await tester.pumpWidget(
        sgLockTestApp(home: SgAudienceListsScreen(controller: spaces)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-audience-empty-create')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('sg-audience-name')), 'Family');
      backend.mutateError = StateError('boom');
      await _reveal(tester, find.byKey(const ValueKey('sg-audience-save')));
      await tester.tap(find.byKey(const ValueKey('sg-audience-save')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-audience-editor')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-audience-editor-notice')), findsOneWidget);
      backend.mutateError = null;
      await tester.tap(find.byKey(const ValueKey('sg-audience-save')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-audience-editor')), findsNothing);
      expect(spaces.audienceLists.single.name, 'Family');
    });

    testWidgets('SCR-208 loading, error with retry, offline and permission denied states', (tester) async {
      _view(tester);
      final backend = RecordingSpacesBackend(spaces: _defaultSpaces());
      final spaces = SgSpacesController(backend: backend, clockMs: () => _now);
      addTearDown(spaces.dispose);
      await spaces.load();
      await tester.pumpWidget(
        sgLockTestApp(home: SgAudienceListsScreen(controller: spaces)),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-audience-empty')), findsOneWidget);

      backend.loadError = StateError('boom');
      await spaces.refresh();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-audience-error')), findsOneWidget);
      backend.loadError = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-audience-empty')), findsOneWidget);

      backend.loadError = const SgGatewayHttpException.offline();
      await spaces.refresh();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-audience-offline')), findsOneWidget);

      backend.loadError = const SgGatewayHttpException.status(403);
      await spaces.refresh();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-audience-permission')), findsOneWidget);
    });

    testWidgets('CMP-41 ORG-16 audience picker Lists and People tabs, multi-select and Done', (tester) async {
      _view(tester);
      SgAudienceSelection? result;
      await tester.pumpWidget(
        sgLockTestApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  key: const ValueKey('open-picker'),
                  onPressed: () async {
                    result = await showSgAudiencePicker(
                      context,
                      lists: <SgAudienceList>[
                        testAudienceList(
                          'family',
                          name: 'Family',
                          members: <String>['sara'],
                        ),
                        testAudienceList('work', name: 'Colleagues'),
                      ],
                      people: <String>['hamza', 'sara'],
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-picker')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-audience-picker')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-audience-picker-tabs')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-audience-picker-list-family')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-audience-picker-list-work')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('People').first);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('sg-audience-picker-person-hamza')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-audience-picker-done')));
      await tester.pumpAndSettle();
      expect(result, isNotNull);
      expect(result!.listIds, <String>{'family', 'work'});
      expect(result!.people, <String>{'hamza'});
    });
  });

  group('Chat info STE-31 and status audience lists', () {
    testWidgets('STE-31 chat info shows assigned Spaces and saves multi-Space selection', (tester) async {
      _view(tester);
      final spacesBackend = RecordingSpacesBackend(
        spaces: _defaultSpaces(),
        memberships: <String, Set<String>>{
          'sara_k': <String>{sgPersonalSpaceId},
        },
      );
      final spaces = SgSpacesController(backend: spacesBackend, clockMs: () => _now);
      addTearDown(spaces.dispose);
      await spaces.load();
      final org = FakeOrganisationBackend(
        chatTitles: <String, String>{'sara_k': 'Sara Khan'},
      );
      final info = SgChatInfoController(backend: org, chatId: 'sara_k');
      addTearDown(info.dispose);
      await info.load();
      await tester.pumpWidget(
        sgLockTestApp(
          overrides: <Override>[
            sgSpacesControllerProvider.overrideWith((ref) async => spaces),
          ],
          home: SgChatInfoScreen(chatId: 'sara_k', controller: info),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-info-spaces')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('sg-info-space-personal')),
        findsOneWidget,
      );
      await _reveal(tester, find.byKey(const ValueKey('sg-info-spaces-edit')));
      await tester.tap(find.byKey(const ValueKey('sg-info-spaces-edit')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-chatspaces-sheet')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-chatspaces-row-work')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-chatspaces-save')));
      await tester.pumpAndSettle();
      expect(spacesBackend.chatSpaceCalls.last.$1, 'sara_k');
      expect(
        spacesBackend.chatSpaceCalls.last.$2,
        <String>{sgPersonalSpaceId, sgWorkSpaceId},
      );
      expect(find.byKey(const ValueKey('sg-info-space-work')), findsOneWidget);
    });

    testWidgets('ORG-16 CMP-41 status picker chooses audience lists and saves them with the status', (tester) async {
      _view(tester);
      final store = FakeIdentityStore();
      await tester.pumpWidget(
        sgLockTestApp(
          overrides: <Override>[
            sgIdentityStoreProvider.overrideWithValue(store),
            sgStatusProvider.overrideWith((ref) async => null),
            sgAudienceListsProvider.overrideWith(
              (ref) async => <SgAudienceList>[
                testAudienceList('family', name: 'Family'),
                testAudienceList('work', name: 'Colleagues'),
              ],
            ),
          ],
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  key: const ValueKey('open-status'),
                  onPressed: () => showSgStatusPicker(
                    context,
                    nowMs: () => _now,
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-status')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-status-audience-lists')), findsOneWidget);
      await _reveal(tester, find.byKey(const ValueKey('sg-status-audience-lists')));
      await tester.tap(find.byKey(const ValueKey('sg-status-audience-lists')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-audience-picker-list-family')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-audience-picker-done')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sg-status-text-field')),
        'Busy',
      );
      await _reveal(tester, find.byKey(const ValueKey('sg-status-save')));
      await tester.tap(find.byKey(const ValueKey('sg-status-save')));
      await tester.pumpAndSettle();
      expect(store.savedStatus, isNotNull);
      expect(store.savedStatus!.audienceListIds, <String>['family']);
    });
  });

  group('RTL Urdu 200% and TalkBack', () {
    for (final theme in <String>['dusk', 'parchment', 'amoled', 'hc-dark']) {
      testWidgets('SPC-01 SCR-187 SCR-188 SCR-208 RTL Urdu 200% renders in $theme', (tester) async {
        _view(tester);
        final backend = RecordingSpacesBackend(
          spaces: _defaultSpaces(),
          people: <String>['hamza'],
          audienceLists: <SgAudienceList>[
            testAudienceList('family', name: 'Family', members: <String>['hamza']),
          ],
        );
        final spaces = SgSpacesController(backend: backend, clockMs: () => _now);
        addTearDown(spaces.dispose);
        await spaces.load();
        await tester.pumpWidget(
          sgLockTestApp(
            themeId: theme,
            locale: const Locale('ur'),
            textScaler: const TextScaler.linear(2.0),
            home: SgAudienceListsScreen(controller: spaces),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('sg-audience-screen')), findsOneWidget);

        await tester.pumpWidget(
          sgLockTestApp(
            themeId: theme,
            locale: const Locale('ur'),
            textScaler: const TextScaler.linear(2.0),
            home: SgSpaceEditorScreen(spaceId: sgWorkSpaceId, controller: spaces),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('sg-space-editor')), findsOneWidget);

        final rtlController = SgChatListController(
          backend: FakeChatListBackend(
            chats: <SgChatSummary>[
              testChat('c_work', spaceId: sgWorkSpaceId, unreadCount: 1),
            ],
          ),
          spacesController: spaces,
          clockMs: () => _now,
        );
        addTearDown(rtlController.dispose);
        await rtlController.load();
        await tester.pumpWidget(
          sgLockTestApp(
            themeId: theme,
            locale: const Locale('ur'),
            textScaler: const TextScaler.linear(2.0),
            home: SgChatListScreen(controller: rtlController),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const ValueKey('sg-space-chip')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('sg-space-switcher')), findsOneWidget);
      });
    }

    testWidgets('SPC-01 CMP-33 CMP-41 TalkBack semantics for Space chip, locked panel and picker rows', (tester) async {
      _view(tester);
      final handle = tester.ensureSemantics();
      final backend = RecordingSpacesBackend(
        spaces: _defaultSpaces(),
        unread: <String, int>{sgWorkSpaceId: 2},
      );
      final spaces = SgSpacesController(backend: backend, clockMs: () => _now);
      final controller = SgChatListController(
        backend: FakeChatListBackend(),
        spacesController: spaces,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      addTearDown(spaces.dispose);
      await spaces.load();
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(home: SgChatListScreen(controller: controller)),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.byKey(const ValueKey('sg-space-chip'))),
        isSemantics(
          label: 'Space: Personal',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          isEnabled: true,
          hasEnabledState: true,
          hasTapAction: true,
        ),
      );
      await tester.tap(find.byKey(const ValueKey('sg-space-chip')));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Work, 2 unread'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Move Space up')), findsWidgets);
      handle.dispose();
    });

    testWidgets('CMP-41 picker rows expose checked semantics and the 56-high target', (tester) async {
      _view(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        sgLockTestApp(
          home: Scaffold(
            body: SgAudiencePickerSheet(
              lists: <SgAudienceList>[
                testAudienceList('family', name: 'Family'),
              ],
              people: const <String>['sara'],
              initial: const SgAudienceSelection(listIds: <String>{'family'}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Family'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Family')),
        isSemantics(
          label: 'Family',
          isButton: true,
          hasCheckedState: true,
          isChecked: true,
          isEnabled: true,
          hasEnabledState: true,
          hasTapAction: true,
        ),
      );
      final rowFinder = find.byKey(
        const ValueKey('sg-audience-picker-list-family'),
      );
      expect(tester.getSize(rowFinder).height, greaterThanOrEqualTo(56));
      handle.dispose();
    });
  });
}

