// @summary Goldens for P07A-S06 screens SCR-037, SCR-038, SCR-039, SCR-031 and SCR-032 in the dusk and amoled themes.
// SG:SCR-037 SG:SCR-038 SG:SCR-039 SG:SCR-031 SG:SCR-032
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_organisation_models.dart';
import 'package:sargoshi/features/chats/application/sg_organisation_controller.dart';
import 'package:sargoshi/features/chats/presentation/chat_info_screen.dart';
import 'package:sargoshi/features/chats/presentation/chat_media_screen.dart';
import 'package:sargoshi/features/chats/presentation/personas_screen.dart';
import 'package:sargoshi/features/chats/presentation/saved_screen.dart';
import 'package:sargoshi/features/chats/presentation/starred_screen.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_organisation_test_support.dart';

const int _now = 1700000000000;

void main() {
  for (final theme in <String>['dusk', 'amoled']) {
    testWidgets('P07A-S06 goldens $theme', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final backend = FakeOrganisationBackend(
        starred: <SgStarredEntry>[
          SgStarredEntry(
            messageId: 'm1',
            chatId: 'sara',
            chatTitle: 'Sara Khan',
            body: 'Salam from Sara',
            direction: 'incoming',
            kind: 'text',
            createdAtMs: _now - 3600000,
            starredAtMs: _now,
          ),
          SgStarredEntry(
            messageId: 'm2',
            chatId: 'bilal',
            chatTitle: 'Bilal',
            body: 'Meeting notes for Friday',
            direction: 'outgoing',
            kind: 'text',
            createdAtMs: _now - 7200000,
            starredAtMs: _now,
          ),
        ],
        notes: <SgSavedNote>[
          SgSavedNote(
            id: 'n1',
            body: 'Buy milk and bread',
            tags: const <String>['home', 'shopping'],
            kind: 'text',
            attachmentName: null,
            createdAtMs: _now,
            updatedAtMs: _now,
          ),
        ],
        labels: <SgChatLabel>[
          SgChatLabel(
            id: 'l1',
            name: 'Work',
            color: 'info',
            sortOrder: 0,
            createdAtMs: _now,
            updatedAtMs: _now,
          ),
          SgChatLabel(
            id: 'l2',
            name: 'Family',
            color: 'success',
            sortOrder: 1,
            createdAtMs: _now,
            updatedAtMs: _now,
          ),
        ],
        chatLabels: <String, List<String>>{'sara': <String>['l1']},
        personas: <SgPersona>[
          SgPersona(
            id: 'p1',
            name: 'Work Me',
            bio: 'For office chats',
            ringColor: 'info',
            createdAtMs: _now,
            updatedAtMs: _now,
          ),
        ],
        chatPersonas: <String, String>{'sara': 'p1'},
        burners: <SgBurnerName>[
          SgBurnerName(
            username: 'temp_live',
            endAtMs: _now + 3 * 86400000,
            autoExtended: false,
            createdAtMs: _now - 1000,
          ),
        ],
        media: <SgMediaItem>[
          SgMediaItem(
            messageId: 'm_link',
            kind: 'link',
            url: 'https://example.com/news',
            title: 'Daily News',
            imageUrl: 'https://cdn.example.com/a.png',
            createdAtMs: _now,
          ),
        ],
        chatInfo: const SgChatInfo(
          chatId: 'sara',
          title: 'Sara Khan',
          lastPreview: 'Salam',
          messageCount: 3,
          starredCount: 1,
          pinnedCount: 1,
          labelIds: <String>['l1'],
          personaId: 'p1',
          burnerUsername: 'temp_live',
          archived: false,
          muted: false,
          unreadCount: 1,
        ),
      );
      final starred = SgOrganisationController(backend: backend, clockMs: () => _now);
      final saved = SgOrganisationController(backend: backend, clockMs: () => _now);
      final personas = SgOrganisationController(backend: backend, clockMs: () => _now);
      final info = SgOrganisationController(backend: backend, clockMs: () => _now);
      final media = SgOrganisationController(backend: backend, clockMs: () => _now);
      for (final c in <SgOrganisationController>[starred, saved, personas, info, media]) {
        addTearDown(c.dispose);
      }
      await starred.loadStarred();
      await saved.loadSaved();
      await personas.loadPersonas();
      await personas.loadBurners();
      await info.loadLabels();
      await info.loadPersonas();
      await info.loadChatInfo('sara');
      await media.loadMedia('sara');

      final screens = <String, Widget>{
        'starred': SgStarredScreen(controller: starred),
        'saved': SgSavedScreen(controller: saved),
        'personas': SgPersonasScreen(controller: personas),
        'chat_info': SgChatInfoScreen(chatId: 'sara', controller: info),
        'chat_media': SgChatMediaScreen(chatId: 'sara', controller: media),
      };
      for (final entry in screens.entries) {
        await tester.pumpWidget(
          sgLockTestApp(home: entry.value, themeId: theme),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/p07as06_${entry.key}_$theme.png'),
        );
      }
    });
  }
}
