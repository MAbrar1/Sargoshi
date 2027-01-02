// @summary Goldens for P07B-S07: Space switcher sheet SCR-187, Space editor SCR-188, audience lists SCR-208 and audience picker CMP-41 in the dusk and amoled themes.
// SG:SPC-01 SG:ORG-16 SG:STB-26 SG:STE-31 SG:STE-32 SG:CMP-33 SG:CMP-41 SG:SCR-187 SG:SCR-188 SG:SCR-208
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_spaces_models.dart';
import 'package:sargoshi/features/chats/application/sg_chat_list_controller.dart';
import 'package:sargoshi/features/chats/application/sg_spaces_controller.dart';
import 'package:sargoshi/features/chats/presentation/audience_lists_screen.dart';
import 'package:sargoshi/features/chats/presentation/audience_picker_sheet.dart';
import 'package:sargoshi/features/chats/presentation/space_editor_screen.dart';
import 'package:sargoshi/features/chats/presentation/space_switcher_sheet.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_chat_list_test_support.dart';
import '../support/sg_spaces_test_support.dart';

const int _now = 1700000000000;

void _view(WidgetTester tester) {
  tester.view.physicalSize = const Size(420, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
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

Future<SgSpacesController> _spaces(RecordingSpacesBackend backend) async {
  final controller = SgSpacesController(backend: backend, clockMs: () => _now);
  await controller.load();
  return controller;
}

void main() {
  for (final theme in <String>['dusk', 'amoled']) {
    testWidgets('SCR-187 Space switcher sheet golden $theme', (tester) async {
      _view(tester);
      final backend = RecordingSpacesBackend(
        spaces: _defaultSpaces(),
        unread: <String, int>{sgPersonalSpaceId: 1, sgWorkSpaceId: 2},
      );
      final spaces = await _spaces(backend);
      addTearDown(spaces.dispose);
      final controller = SgChatListController(
        backend: FakeChatListBackend(),
        spacesController: spaces,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  key: const ValueKey('open-switcher'),
                  onPressed: () => showSgSpaceSwitcherSheet(
                    context,
                    controller: controller,
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-switcher')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('sg-space-switcher')),
        findsOneWidget,
      );
      await expectLater(
        find.byKey(const ValueKey('sg-space-switcher')),
        matchesGoldenFile('goldens/p07bs07_switcher_$theme.png'),
      );
    });

    testWidgets('SCR-188 Space editor golden $theme', (tester) async {
      _view(tester);
      final backend = RecordingSpacesBackend(spaces: _defaultSpaces());
      final spaces = await _spaces(backend);
      addTearDown(spaces.dispose);
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          home: SgSpaceEditorScreen(
            spaceId: sgWorkSpaceId,
            controller: spaces,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(const ValueKey('sg-space-editor')),
        matchesGoldenFile('goldens/p07bs07_editor_$theme.png'),
      );
    });

    testWidgets('SCR-208 audience lists golden $theme', (tester) async {
      _view(tester);
      final backend = RecordingSpacesBackend(
        spaces: _defaultSpaces(),
        audienceLists: <SgAudienceList>[
          testAudienceList(
            'family',
            name: 'Family',
            color: 'success',
            useLastSeen: true,
            useStatus: true,
            members: <String>['hamza', 'sara'],
          ),
          testAudienceList('work', name: 'Colleagues', color: 'info'),
        ],
      );
      final spaces = await _spaces(backend);
      addTearDown(spaces.dispose);
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          home: SgAudienceListsScreen(controller: spaces),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(const ValueKey('sg-audience-screen')),
        matchesGoldenFile('goldens/p07bs07_audience_lists_$theme.png'),
      );
    });

    testWidgets('CMP-41 audience picker golden $theme', (tester) async {
      _view(tester);
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  key: const ValueKey('open-picker'),
                  onPressed: () => showSgAudiencePicker(
                    context,
                    lists: <SgAudienceList>[
                      testAudienceList(
                        'family',
                        name: 'Family',
                        color: 'success',
                        members: <String>['hamza', 'sara'],
                      ),
                      testAudienceList('work', name: 'Colleagues', color: 'info'),
                    ],
                    people: const <String>['hamza', 'sara'],
                    initial: const SgAudienceSelection(
                      listIds: <String>{'family'},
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
      await tester.tap(find.byKey(const ValueKey('open-picker')));
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(const ValueKey('sg-audience-picker')),
        matchesGoldenFile('goldens/p07bs07_picker_$theme.png'),
      );
    });
  }
}
