// @summary Widget tests for P07A-S06: starred, saved, personas and burners, chat info, media gallery, pinned bar, persona strip, message menu and screen states in RTL at 200% text.
// SG:ORG-03 SG:ORG-04 SG:ORG-06 SG:ORG-08 SG:PER-01 SG:PER-02 SG:STA-05 SG:STA-06 SG:SCR-024 SG:SCR-025 SG:SCR-026 SG:SCR-031 SG:SCR-032 SG:SCR-037 SG:SCR-038 SG:SCR-039
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/data/sg_organisation_models.dart';
import 'package:sargoshi/data/sg_organisation_repository.dart';
import 'package:sargoshi/features/chats/application/sg_chat_controller.dart';
import 'package:sargoshi/features/chats/application/sg_organisation_controller.dart';
import 'package:sargoshi/features/chats/presentation/chat_info_screen.dart';
import 'package:sargoshi/features/chats/presentation/chat_media_screen.dart';
import 'package:sargoshi/features/chats/presentation/chat_screen.dart';
import 'package:sargoshi/features/chats/presentation/org_shared.dart';
import 'package:sargoshi/features/chats/presentation/personas_screen.dart';
import 'package:sargoshi/features/chats/presentation/saved_screen.dart';
import 'package:sargoshi/features/chats/presentation/starred_screen.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_messaging_test_support.dart';
import '../support/sg_organisation_test_support.dart';

const int _now = 1700000000000;

void _view(WidgetTester tester, {Size size = const Size(420, 1000)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

SgStarredEntry _star(String id, String chat, String title, String body, int ms) =>
    SgStarredEntry(
      messageId: id,
      chatId: chat,
      chatTitle: title,
      body: body,
      direction: 'incoming',
      kind: 'text',
      createdAtMs: ms,
      starredAtMs: ms,
    );

SgChatLabel _label(String id, String name, String color, int order) => SgChatLabel(
  id: id,
  name: name,
  color: color,
  sortOrder: order,
  createdAtMs: _now,
  updatedAtMs: _now,
);

SgPersona _persona(String id, String name, String ring) => SgPersona(
  id: id,
  name: name,
  bio: 'Bio $name',
  ringColor: ring,
  createdAtMs: _now,
  updatedAtMs: _now,
);

void main() {
  testWidgets('SCR-037 ORG-03 starred groups by chat and date, searches and bulk unstars', (tester) async {
    _view(tester);
    final day1 = DateTime.utc(2026, 12, 28, 10).millisecondsSinceEpoch;
    final day2 = DateTime.utc(2026, 12, 29, 10).millisecondsSinceEpoch;
    final backend = FakeOrganisationBackend(
      starred: <SgStarredEntry>[
        _star('m1', 'sara', 'Sara Khan', 'Salam from Sara', day1),
        _star('m2', 'sara', 'Sara Khan', 'Second message', day2),
        _star('m3', 'bilal', 'Bilal', 'Meeting notes', day1),
      ],
    );
    final controller = SgOrganisationController(backend: backend, clockMs: () => _now);
    addTearDown(controller.dispose);
    await controller.loadStarred();
    await tester.pumpWidget(sgLockTestApp(home: SgStarredScreen(controller: controller)));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-starred-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-starred-chat-sara')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-starred-chat-bilal')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-starred-row-m1')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-starred-date-sara-2026-12-28')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-starred-date-sara-2026-12-29')), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('sg-starred-search')), 'meeting');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-starred-row-m3')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-starred-row-m1')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('sg-starred-select-m3')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-starred-bulk-bar')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-starred-bulk-unstar')));
    await tester.pumpAndSettle();
    expect(controller.starred, isEmpty);
    expect(sgLockText('No starred messages match your search'), findsOneWidget);
  });

  testWidgets('SCR-037 SCR-038 SCR-039 SCR-031 SCR-032 show loading, error, offline, permission and empty states', (tester) async {
    _view(tester);
    final backend = FakeOrganisationBackend();
    final controller = SgOrganisationController(backend: backend, clockMs: () => _now);
    addTearDown(controller.dispose);
    await tester.pumpWidget(sgLockTestApp(home: SgStarredScreen(controller: controller)));
    await tester.pump();
    expect(find.byType(SgOrgLoading), findsOneWidget);

    backend.loadError = const SgOrganisationOfflineException();
    await controller.loadStarred();
    await tester.pumpAndSettle();
    expect(sgLockText('You are offline. Saved items show from this device.'), findsOneWidget);

    backend.loadError = const SgOrganisationPermissionException();
    await controller.loadSaved();
    await tester.pumpAndSettle();
    expect(sgLockText('Sign in again to see your chats.'), findsOneWidget);

    backend.loadError = StateError('boom');
    await controller.loadPersonas();
    await tester.pumpAndSettle();
    expect(sgLockText('Could not load this screen. Try again.'), findsOneWidget);

    backend.loadError = null;
    await controller.loadSaved();
    await tester.pumpWidget(sgLockTestApp(home: SgSavedScreen(controller: controller)));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-saved-empty')), findsOneWidget);

    await controller.loadStarred();
    await tester.pumpWidget(sgLockTestApp(home: SgStarredScreen(controller: controller)));
    await tester.pumpAndSettle();
    expect(sgLockText('No starred messages'), findsOneWidget);

    await controller.loadPersonas();
    await controller.loadBurners();
    await tester.pumpWidget(sgLockTestApp(home: SgPersonasScreen(controller: controller)));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-personas-empty')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-burners-empty')), findsOneWidget);
  });

  testWidgets('SCR-038 ORG-04 saved notes support quick capture, tags and delete', (tester) async {
    _view(tester);
    final backend = FakeOrganisationBackend();
    final controller = SgOrganisationController(backend: backend, clockMs: () => _now);
    addTearDown(controller.dispose);
    await controller.loadSaved();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgSavedScreen(controller: controller, initialText: 'Shared from share sheet'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Shared from share sheet'), findsOneWidget);
    // Warm the add/delete path once so the timed tap measures the steady-state response, not first-run JIT.
    await tester.enterText(find.byKey(const ValueKey('sg-saved-input')), 'Warm up');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sg-saved-add')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(ValueKey('sg-saved-delete-${controller.savedNotes.single.id}')),
    );
    await tester.pumpAndSettle();
    expect(controller.savedNotes, isEmpty);
    await tester.enterText(find.byKey(const ValueKey('sg-saved-input')), 'Shared from share sheet');
    await tester.enterText(find.byKey(const ValueKey('sg-saved-tags-input')), 'idea, work');
    await tester.pump();
    final watch = Stopwatch()..start();
    await tester.tap(find.byKey(const ValueKey('sg-saved-add')));
    watch.stop();
    // ignore: avoid_print
    print('SG_TAP_RESPONSE_MS P07A-S06 savedAdd=${watch.elapsedMilliseconds}');
    expect(watch.elapsedMilliseconds, lessThan(100));
    await tester.pumpAndSettle();
    expect(controller.savedNotes, hasLength(1));
    final id = controller.savedNotes.single.id;
    expect(find.byKey(ValueKey('sg-saved-row-$id')), findsOneWidget);
    expect(find.byKey(ValueKey('sg-saved-tag-$id-idea')), findsOneWidget);
    expect(find.byKey(ValueKey('sg-saved-tag-$id-work')), findsOneWidget);
    await tester.tap(find.byKey(ValueKey('sg-saved-delete-$id')));
    await tester.pumpAndSettle();
    expect(controller.savedNotes, isEmpty);
    expect(find.byKey(const ValueKey('sg-saved-empty')), findsOneWidget);
  });

  testWidgets('SCR-039 PER-01 PER-02 STA-05 STA-06 personas and burner usernames work end to end', (tester) async {
    _view(tester, size: const Size(420, 1200));
    final backend = FakeOrganisationBackend(
      personas: <SgPersona>[_persona('p1', 'Work Me', 'info')],
      chatPersonas: <String, String>{'sara': 'p1'},
      burners: <SgBurnerName>[
        SgBurnerName(
          username: 'temp_live',
          endAtMs: _now + 3 * 86400000,
          autoExtended: false,
          createdAtMs: _now - 1000,
        ),
      ],
    );
    final controller = SgOrganisationController(backend: backend, clockMs: () => _now);
    addTearDown(controller.dispose);
    await controller.loadPersonas();
    await controller.loadBurners();
    await tester.pumpWidget(sgLockTestApp(home: SgPersonasScreen(controller: controller)));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-persona-row-p1')), findsOneWidget);
    expect(sgLockText('Assigned to 1 chats'), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-burner-chip-temp_live')), findsOneWidget);

    // Create a persona from the sheet.
    await tester.tap(find.byKey(const ValueKey('sg-persona-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('sg-persona-name')), 'Friend Me');
    await tester.enterText(find.byKey(const ValueKey('sg-persona-bio')), 'Off duty');
    await tester.tap(find.byKey(const ValueKey('sg-persona-ring-success')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-persona-save')));
    await tester.pumpAndSettle();
    expect(controller.personas.map((p) => p.name), contains('Friend Me'));
    final friend = controller.personas.firstWhere((p) => p.name == 'Friend Me');
    expect(friend.ringColor, 'success');

    // Auto-extend once then revoke the burner.
    await tester.tap(find.byKey(const ValueKey('sg-burner-extend-temp_live')));
    await tester.pumpAndSettle();
    expect(backend.burners.first.autoExtended, isTrue);
    expect(find.byKey(const ValueKey('sg-burner-extended-temp_live')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-burner-extend-temp_live')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('sg-burner-revoke-temp_live')));
    await tester.pumpAndSettle();
    expect(backend.revokeCalls, 1);
    expect(find.byKey(const ValueKey('sg-burner-state-temp_live')), findsOneWidget);

    // Create a new burner from the sheet with a 1-day end date.
    await tester.tap(find.byKey(const ValueKey('sg-burner-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('sg-burner-username')), 'temp_two');
    await tester.tap(find.byKey(const ValueKey('sg-burner-days-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-burner-create')));
    await tester.pumpAndSettle();
    expect(backend.createCalls, 1);
    final created = backend.burners.firstWhere((b) => b.username == 'temp_two');
    expect(created.endAtMs, _now + 86400000);

    // Username taken shows the banner.
    backend.createError = const SgOrganisationException('username_taken');
    await tester.tap(find.byKey(const ValueKey('sg-burner-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('sg-burner-username')), 'taken');
    await tester.tap(find.byKey(const ValueKey('sg-burner-create')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-personas-error-banner')), findsOneWidget);
    expect(sgLockText('That username is taken. Try another.'), findsOneWidget);
    Navigator.of(tester.element(find.byKey(const ValueKey('sg-burner-create-sheet')))).pop();
    await tester.pumpAndSettle();

    // Delete a persona.
    await tester.tap(find.byKey(ValueKey('sg-persona-delete-${friend.id}')));
    await tester.pumpAndSettle();
    expect(controller.personas.map((p) => p.id), isNot(contains(friend.id)));
  });

  testWidgets('SCR-031 SCR-032 ORG-08 PER-01 chat info toggles labels and persona and opens media gallery', (tester) async {
    _view(tester);
    final backend = FakeOrganisationBackend(
      labels: <SgChatLabel>[_label('l1', 'Work', 'info', 0), _label('l2', 'Family', 'success', 1)],
      chatLabels: <String, List<String>>{'sara': <String>['l1']},
      personas: <SgPersona>[_persona('p1', 'Work Me', 'info')],
      chatPersonas: <String, String>{'sara': 'p1'},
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
        pinnedCount: 2,
        labelIds: <String>['l1'],
        personaId: 'p1',
        burnerUsername: 'temp_live',
        archived: false,
        muted: false,
        unreadCount: 1,
      ),
    );
    final infoController = SgOrganisationController(backend: backend, clockMs: () => _now);
    final mediaController = SgOrganisationController(backend: backend, clockMs: () => _now);
    addTearDown(infoController.dispose);
    addTearDown(mediaController.dispose);
    await infoController.loadLabels();
    await infoController.loadPersonas();
    await infoController.loadChatInfo('sara');
    await mediaController.loadMedia('sara');
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatInfoScreen(chatId: 'sara', controller: infoController),
        routes: <String, WidgetBuilder>{
          '/chats/sara/media': (_) => SgChatMediaScreen(chatId: 'sara', controller: mediaController),
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chatinfo-title')), findsOneWidget);
    expect(sgLockText('Sara Khan'), findsOneWidget);
    expect(sgLockText('Started with burner @temp_live'), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-chatinfo-messages')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('sg-chatinfo-label-l2')));
    await tester.pumpAndSettle();
    expect(backend.chatLabels['sara'], containsAll(<String>['l1', 'l2']));
    await tester.tap(find.byKey(const ValueKey('sg-chatinfo-persona-none')));
    await tester.pumpAndSettle();
    expect(backend.chatPersonas.containsKey('sara'), isFalse);
    await tester.tap(find.byKey(const ValueKey('sg-chatinfo-persona-p1')));
    await tester.pumpAndSettle();
    expect(backend.chatPersonas['sara'], 'p1');

    await tester.tap(find.byKey(const ValueKey('sg-chatinfo-media-link')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chatmedia-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-media-item-m_link')), findsOneWidget);
    expect(sgLockText('Daily News'), findsOneWidget);
    expect(sgLockText('example.com'), findsOneWidget);
  });

  testWidgets('SCR-025 SCR-026 ORG-06 PER-01 pinned bar, message menu star and pin, persona only in its chat', (tester) async {
    _view(tester, size: const Size(420, 1100));
    final orgBackend = FakeOrganisationBackend(
      personas: <SgPersona>[
        _persona('p1', 'Work Me', 'info'),
        _persona('p2', 'Friend Me', 'success'),
      ],
      chatPersonas: <String, String>{'sara': 'p1'},
      pinned: <SgPinnedMessage>[
        SgPinnedMessage(
          messageId: 'm1',
          chatId: 'sara',
          body: 'First pinned',
          direction: 'incoming',
          createdAtMs: _now,
          pinnedAtMs: _now,
          pinOrder: 1,
        ),
        SgPinnedMessage(
          messageId: 'm2',
          chatId: 'sara',
          body: 'Second pinned',
          direction: 'incoming',
          createdAtMs: _now,
          pinnedAtMs: _now,
          pinOrder: 2,
        ),
      ],
    );
    final org = SgOrganisationController(backend: orgBackend, clockMs: () => _now);
    addTearDown(org.dispose);
    await org.loadPersonas();
    await org.loadPinned('sara');
    final chatBackend = FakeChatBackend(
      rows: <SgStoredMessage>[
        SgStoredMessage(
          id: 'm1',
          chatId: 'sara',
          direction: SgMessageDirection.incoming,
          kind: SgMessageKind.text,
          body: 'Salam',
          state: SgMessageState.sent,
          createdAtMs: _now,
        ),
      ],
    );
    final chat = SgChatController(
      chatId: 'sara',
      backend: chatBackend,
      clockMs: () => _now,
      undoWindowOverrideMs: 0,
    );
    addTearDown(chat.dispose);
    await chat.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'sara', controller: chat, organisationController: org),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-pinned-bar')), findsOneWidget);
    expect(sgLockText('First pinned'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-pinned-cycle')));
    await tester.pumpAndSettle();
    expect(sgLockText('Second pinned'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('sg-pinned-list-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-pinned-sheet')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-pinned-unpin-m1')));
    await tester.pumpAndSettle();
    expect(org.pinned.map((p) => p.messageId), <String>['m2']);
    Navigator.of(tester.element(find.byKey(const ValueKey('sg-pinned-sheet')))).pop();
    await tester.pumpAndSettle();

    // Persona strip: sara selects Work Me; speaking-as label shows it.
    expect(find.byKey(const ValueKey('sg-persona-strip')), findsOneWidget);
    expect(sgLockText('Speaking as Work Me'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('sg-persona-option-p2')));
    await tester.tap(find.byKey(const ValueKey('sg-persona-option-p2')));
    await tester.pumpAndSettle();
    expect(org.chatPersonas['sara'], 'p2');
    expect(sgLockText('Speaking as Friend Me'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('sg-composer-input')), 'Hi');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sg-composer-send-target')));
    await tester.pumpAndSettle();
    final sent = chatBackend.rows.firstWhere((row) => row.body == 'Hi');
    expect(sent.personaId, 'p2');

    // Message long-press menu: star and pin.
    await tester.longPress(find.byKey(const ValueKey('sg-message-m1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-menu-star')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-chat-menu-star')));
    await tester.pumpAndSettle();
    expect(await orgBackend.isStarredMessage('m1'), isTrue);

    await tester.longPress(find.byKey(const ValueKey('sg-message-m1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-chat-menu-pin')));
    await tester.pumpAndSettle();
    expect(org.pinned.map((p) => p.messageId), contains('m1'));
  });

  testWidgets('S06 screens render in Urdu RTL at 200% text in four themes and tap response stays under 100 ms', (tester) async {
    _view(tester);
    final backend = FakeOrganisationBackend(
      starred: <SgStarredEntry>[_star('m1', 'sara', 'سارہ', 'سلام', _now)],
      labels: <SgChatLabel>[_label('l1', 'کام', 'info', 0)],
      chatLabels: <String, List<String>>{'sara': <String>['l1']},
      personas: <SgPersona>[_persona('p1', 'کام والا', 'info')],
      chatPersonas: <String, String>{'sara': 'p1'},
      notes: <SgSavedNote>[
        SgSavedNote(
          id: 'n1',
          body: 'یاد رکھیں',
          tags: const <String>['گھر'],
          kind: 'text',
          attachmentName: null,
          createdAtMs: _now,
          updatedAtMs: _now,
        ),
      ],
      burners: <SgBurnerName>[
        SgBurnerName(
          username: 'temp_live',
          endAtMs: _now + 2 * 86400000,
          autoExtended: false,
          createdAtMs: _now,
        ),
      ],
      media: <SgMediaItem>[
        SgMediaItem(
          messageId: 'm_link',
          kind: 'link',
          url: 'https://example.com/news',
          title: 'خبریں',
          imageUrl: 'https://cdn.example.com/a.png',
          createdAtMs: _now,
        ),
      ],
      chatInfo: const SgChatInfo(
        chatId: 'sara',
        title: 'سارہ',
        lastPreview: 'سلام',
        messageCount: 3,
        starredCount: 1,
        pinnedCount: 0,
        labelIds: <String>['l1'],
        personaId: 'p1',
        burnerUsername: null,
        archived: false,
        muted: false,
        unreadCount: 0,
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

    for (final theme in <String>['dusk', 'parchment', 'amoled', 'hc-dark']) {
      final screens = <Widget>[
        SgStarredScreen(controller: starred),
        SgSavedScreen(controller: saved),
        SgPersonasScreen(controller: personas),
        SgChatInfoScreen(chatId: 'sara', controller: info),
        SgChatMediaScreen(chatId: 'sara', controller: media),
      ];
      for (final screen in screens) {
        await tester.pumpWidget(
          sgLockTestApp(
            home: screen,
            locale: const Locale('ur'),
            textScaler: const TextScaler.linear(2),
            themeId: theme,
          ),
        );
        await tester.pumpAndSettle();
        final error = tester.takeException();
        expect(error, isNull, reason: 'theme=$theme screen=${screen.runtimeType}');
      }
    }
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgSavedScreen(controller: saved),
        locale: const Locale('ur'),
        textScaler: const TextScaler.linear(2),
      ),
    );
    await tester.pumpAndSettle();
    final watch = Stopwatch()..start();
    await tester.tap(find.byKey(ValueKey('sg-saved-delete-${saved.savedNotes.first.id}')));
    watch.stop();
    expect(watch.elapsedMilliseconds, lessThan(100));
  });
}
