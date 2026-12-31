// @summary Golden tests for P07A-S06 new screens: Starred messages (SCR-037), Saved Messages (SCR-038), Personas and burners (SCR-039), Chat info (SCR-031) and Media gallery (SCR-032) in dusk and amoled themes.
// SG:SCR-031 SG:SCR-032 SG:SCR-037 SG:SCR-038 SG:SCR-039
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_organisation.dart';
import 'package:sargoshi/features/chats/application/sg_organisation_controller.dart';
import 'package:sargoshi/features/chats/presentation/chat_info_screen.dart';
import 'package:sargoshi/features/chats/presentation/media_gallery_screen.dart';
import 'package:sargoshi/features/chats/presentation/personas_screen.dart';
import 'package:sargoshi/features/chats/presentation/saved_screen.dart';
import 'package:sargoshi/features/chats/presentation/starred_screen.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_organisation_test_support.dart';

final int _day1 = DateTime(2023, 11, 14, 12).millisecondsSinceEpoch;
final int _day2 = DateTime(2023, 11, 15, 12).millisecondsSinceEpoch;
const int _now = 1700000000000;

FakeOrganisationBackend _baseBackend() {
  final org = FakeOrganisationBackend(
    chatTitles: <String, String>{'sara_k': 'Sara', 'ali': 'Ali'},
    labels: const <SgChatLabel>[
      SgChatLabel(id: 'l-work', name: 'Work', color: 'danger', createdAtMs: 1),
      SgChatLabel(id: 'l-family', name: 'Family', color: 'info', createdAtMs: 2),
    ],
    personas: <SgPersona>[
      SgPersona(
        id: 'p-work',
        name: 'Work',
        bio: 'For clients',
        colorRing: 'info',
        createdAtMs: 1,
        updatedAtMs: 1,
      ),
      SgPersona(
        id: 'p-family',
        name: 'Family',
        bio: 'Close friends',
        colorRing: 'success',
        createdAtMs: 2,
        updatedAtMs: 2,
      ),
    ],
    media: const <SgMediaItem>[
      SgMediaItem(
        id: 'a1',
        chatId: 'sara_k',
        kind: SgMediaKind.image,
        name: 'holiday.jpg',
        sizeBytes: 204800,
        createdAtMs: 1000,
      ),
      SgMediaItem(
        id: 'a2',
        chatId: 'sara_k',
        kind: SgMediaKind.video,
        name: 'clip.mp4',
        durationMs: 15000,
        createdAtMs: 2000,
      ),
      SgMediaItem(
        id: 'a3',
        chatId: 'sara_k',
        kind: SgMediaKind.voice,
        name: 'voice.m4a',
        durationMs: 3000,
        createdAtMs: 3000,
      ),
      SgMediaItem(
        id: 'a4',
        chatId: 'sara_k',
        kind: SgMediaKind.file,
        name: 'report.pdf',
        sizeBytes: 4096,
        createdAtMs: 4000,
      ),
    ],
  );
  org.addMessage('m1', chatId: 'sara_k', body: 'Book the tickets', createdAtMs: _day1);
  org.addMessage('m2', chatId: 'sara_k', body: 'Lunch tomorrow at noon', createdAtMs: _day2);
  org.addMessage('m3', chatId: 'ali', body: 'Shopping list for dinner', createdAtMs: _day2);
  org.stars['m1'] = (chatId: 'sara_k', starredAtMs: _day1 + 1000);
  org.stars['m2'] = (chatId: 'sara_k', starredAtMs: _day2 + 2000);
  org.stars['m3'] = (chatId: 'ali', starredAtMs: _day2 + 3000);
  org.links['sara_k'] = <String>{'l-work', 'l-family'};
  org.assignments['sara_k'] = 'p-work';
  org.pinned['sara_k'] = <SgPinnedMessage>[
    SgPinnedMessage(
      messageId: 'm2',
      chatId: 'sara_k',
      body: 'Lunch tomorrow at noon',
      pinnedAtMs: 2000,
      createdAtMs: _day2,
    ),
    SgPinnedMessage(
      messageId: 'm1',
      chatId: 'sara_k',
      body: 'Book the tickets',
      pinnedAtMs: 1000,
      createdAtMs: _day1,
    ),
  ];
  return org;
}

Future<void> _pump(
  WidgetTester tester,
  String themeId,
  Widget home,
) async {
  tester.view.physicalSize = const Size(420, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(sgLockTestApp(themeId: themeId, home: home));
  await tester.pumpAndSettle();
}

void main() {
  for (final themeId in <String>['dusk', 'amoled']) {
    testWidgets('SCR-037 ORG-03 starred messages golden $themeId', (tester) async {
      final org = _baseBackend();
      final controller = SgStarredController(backend: org, clockMs: () => _now);
      addTearDown(controller.dispose);
      await controller.load();
      await _pump(tester, themeId, SgStarredScreen(controller: controller));
      await expectLater(
        find.byType(SgStarredScreen),
        matchesGoldenFile('goldens/p07as06_starred_$themeId.png'),
      );
    });

    testWidgets('SCR-038 ORG-04 saved messages golden $themeId', (tester) async {
      final org = _baseBackend();
      org.saved.addAll(<SgSavedItem>[
        SgSavedItem(
          id: 's1',
          body: 'Remember the book for Sara',
          kind: SgSavedKind.text,
          createdAtMs: _day1,
          tags: const <String>['work', 'urgent'],
        ),
        SgSavedItem(
          id: 's2',
          body: '',
          kind: SgSavedKind.voice,
          createdAtMs: _day1 + 1,
          attachmentName: 'voice_1.m4a',
          attachmentPath: '/data/voice_1.m4a',
          durationMs: 4200,
        ),
        SgSavedItem(
          id: 's3',
          body: '',
          kind: SgSavedKind.file,
          createdAtMs: _day2,
          attachmentName: 'report.pdf',
          attachmentPath: '/data/report.pdf',
        ),
      ]);
      final controller = SgSavedController(
        backend: org,
        capture: FakeQuickCapture(),
        recorder: FakeIdentityPlatform(),
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await _pump(tester, themeId, SgSavedScreen(controller: controller));
      await expectLater(
        find.byType(SgSavedScreen),
        matchesGoldenFile('goldens/p07as06_saved_$themeId.png'),
      );
    });

    testWidgets('SCR-039 PER-01 PER-02 personas and burners golden $themeId', (tester) async {
      final org = _baseBackend();
      final burner = SgBurnerUsername(
        username: 'temp_user',
        createdAtMs: _now - 3600000,
        expiresAtMs: _now + 3 * 3600 * 1000 + 25 * 60000,
      );
      org.burners.add(burner);
      final controller = SgPersonasController(
        backend: org,
        api: FakeBurnerApi(initial: <SgBurnerUsername>[burner]),
        clockMs: () => _now,
        random: Random(3),
      );
      addTearDown(controller.dispose);
      await controller.load();
      await _pump(
        tester,
        themeId,
        SgPersonasScreen(
          controller: controller,
          media: FakeIdentityPlatform(),
        ),
      );
      await expectLater(
        find.byType(SgPersonasScreen),
        matchesGoldenFile('goldens/p07as06_personas_$themeId.png'),
      );
    });

    testWidgets('SCR-031 ORG-06 ORG-08 chat info golden $themeId', (tester) async {
      final org = _baseBackend();
      org.stars['m1'] = (chatId: 'sara_k', starredAtMs: _day1 + 1000);
      final controller = SgChatInfoController(backend: org, chatId: 'sara_k');
      addTearDown(controller.dispose);
      await controller.load();
      await _pump(
        tester,
        themeId,
        SgChatInfoScreen(chatId: 'sara_k', controller: controller),
      );
      await expectLater(
        find.byType(SgChatInfoScreen),
        matchesGoldenFile('goldens/p07as06_info_$themeId.png'),
      );
    });

    testWidgets('SCR-032 media gallery golden $themeId', (tester) async {
      final org = _baseBackend();
      final controller = SgMediaGalleryController(
        backend: org,
        chatId: 'sara_k',
      );
      addTearDown(controller.dispose);
      await controller.load();
      await _pump(
        tester,
        themeId,
        SgMediaGalleryScreen(chatId: 'sara_k', controller: controller),
      );
      await expectLater(
        find.byType(SgMediaGalleryScreen),
        matchesGoldenFile('goldens/p07as06_media_$themeId.png'),
      );
    });
  }
}
