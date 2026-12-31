// @summary Widget tests for P07A-S06: Starred messages, Saved Messages, Personas and burners, Chat info and Media gallery in every state; chat pin bar cycle and list sheet, persona strip shows the right chat only, labels dots and sheet, burner countdown, extend and revoke; tap response, RTL Urdu at 200% text, semantics and four themes.
// SG:ORG-03 SG:ORG-04 SG:ORG-06 SG:ORG-08 SG:PER-01 SG:PER-02 SG:STA-05 SG:STA-06 SG:SCR-024 SG:SCR-025 SG:SCR-026 SG:SCR-031 SG:SCR-032 SG:SCR-037 SG:SCR-038 SG:SCR-039
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_chat_list_models.dart';
import 'package:sargoshi/data/sg_gateway_http.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/data/sg_organisation.dart';
import 'package:sargoshi/features/chats/application/sg_chat_controller.dart';
import 'package:sargoshi/features/chats/application/sg_chat_list_controller.dart';
import 'package:sargoshi/features/chats/application/sg_organisation_controller.dart';
import 'package:sargoshi/features/chats/presentation/chat_info_screen.dart';
import 'package:sargoshi/features/chats/presentation/chat_list_screen.dart';
import 'package:sargoshi/features/chats/presentation/chat_screen.dart';
import 'package:sargoshi/features/chats/presentation/media_gallery_screen.dart';
import 'package:sargoshi/features/chats/presentation/personas_screen.dart';
import 'package:sargoshi/features/chats/presentation/saved_screen.dart';
import 'package:sargoshi/features/chats/presentation/starred_screen.dart';
import 'package:sargoshi/l10n/generated/app_localizations.dart';
import 'package:sargoshi/platform/sg_identity_platform.dart';
import 'package:sargoshi/shared/sg_buttons.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_chat_list_test_support.dart';
import '../support/sg_messaging_test_support.dart';
import '../support/sg_organisation_test_support.dart';
import '../support/sg_scheduling_test_support.dart';

// Local noon on two calendar days so grouping never depends on the test time zone.
final int _day1 = DateTime(2023, 11, 14, 12).millisecondsSinceEpoch;
final int _day2 = DateTime(2023, 11, 15, 12).millisecondsSinceEpoch;
const int _now = 1700000000000;

SgStoredMessage _row(
  String id,
  String body, {
  int createdAt = 1700000000000,
}) => SgStoredMessage(
  id: id,
  chatId: 'sara_k',
  direction: SgMessageDirection.incoming,
  kind: SgMessageKind.text,
  body: body,
  state: SgMessageState.sent,
  createdAtMs: createdAt,
);

FakeOrganisationBackend _starBackend() {
  final org = FakeOrganisationBackend(
    chatTitles: <String, String>{'sara_k': 'Sara', 'ali': 'Ali'},
  );
  org.addMessage('m1', chatId: 'sara_k', body: 'Book the tickets', createdAtMs: _day1);
  org.addMessage('m2', chatId: 'sara_k', body: 'Lunch tomorrow', createdAtMs: _day2);
  org.addMessage('m3', chatId: 'ali', body: 'Shopping list', createdAtMs: _day2 + 1000);
  org.stars['m1'] = (chatId: 'sara_k', starredAtMs: _day1 + 1000);
  org.stars['m2'] = (chatId: 'sara_k', starredAtMs: _day2 + 2000);
  org.stars['m3'] = (chatId: 'ali', starredAtMs: _day2 + 3000);
  return org;
}

Future<SgStarredController> _starred(
  FakeOrganisationBackend org, {
  Future<void> Function()? onSync,
}) async {
  final controller = SgStarredController(
    backend: org,
    clockMs: () => _now,
    onSync: onSync,
  );
  addTearDown(controller.dispose);
  return controller;
}

Future<SgSavedController> _saved(
  FakeOrganisationBackend org, {
  FakeQuickCapture? capture,
  FakeIdentityPlatform? recorder,
}) async {
  final controller = SgSavedController(
    backend: org,
    capture: capture,
    recorder: recorder,
    clockMs: () => _now,
  );
  addTearDown(controller.dispose);
  return controller;
}

Future<SgPersonasController> _personas(
  FakeOrganisationBackend org, {
  FakeBurnerApi? api,
  int Function()? clockMs,
  bool withApi = true,
}) async {
  final controller = SgPersonasController(
    backend: org,
    api: withApi ? (api ?? FakeBurnerApi()) : null,
    clockMs: clockMs ?? () => _now,
    random: Random(3),
  );
  addTearDown(controller.dispose);
  return controller;
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(420, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets(
    'ORG-03 SCR-037 Starred messages groups by chat and day, searches, selects, bulk-unstars and covers loading, empty, error, offline and permission states',
    (tester) async {
      _phone(tester);
      final l10n = await SgLocalizations.delegate.load(const Locale('en'));
      final org = _starBackend();
      var syncError = const SgGatewayHttpException.offline();
      final controller = await _starred(
        org,
        onSync: () async => throw syncError,
      );

      // Loading skeleton before the first load completes.
      await tester.pumpWidget(
        sgLockTestApp(home: SgStarredScreen(controller: controller)),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('sg-starred-loading')), findsOneWidget);

      await controller.load();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-starred-screen')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-starred-list')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-starred-item-m1')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-starred-item-m2')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-starred-item-m3')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('sg-starred-group-sara_k')),
        findsNWidgets(2),
      );
      expect(
        find.byKey(const ValueKey('sg-starred-group-ali')),
        findsOneWidget,
      );

      // Search filters by body and shows the no-results state.
      await tester.enterText(
        find.byKey(const ValueKey('sg-starred-search')),
        'shopping',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-starred-item-m3')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-starred-item-m1')), findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey('sg-starred-search')),
        'zz-no-match',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-starred-no-results')), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('sg-starred-search')),
        '',
      );
      await tester.pumpAndSettle();

      // Tap response for the selection toggle, measured after one warm tap.
      await tester.tap(find.byKey(const ValueKey('sg-starred-select-toggle')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-starred-select-toggle')));
      await tester.pumpAndSettle();
      final watch = Stopwatch()..start();
      await tester.tap(find.byKey(const ValueKey('sg-starred-select-toggle')));
      watch.stop();
      // ignore: avoid_print
      print('SG_TAP_RESPONSE_MS P07A-S06 ${watch.elapsedMilliseconds}');
      expect(watch.elapsedMilliseconds, lessThan(100));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-starred-bulk-bar')), findsOneWidget);
      expect(
        tester
            .widget<SgPrimaryButton>(
              find.byKey(const ValueKey('sg-starred-bulk-unstar')),
            )
            .onPressed,
        isNull,
      );

      // Select one item and unstar it while sync is offline: banner shows.
      await tester.tap(find.byKey(const ValueKey('sg-starred-item-m1')));
      await tester.pump();
      expect(
        sgLockText(l10n.starredUnstarSelected(1)),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('sg-starred-bulk-unstar')));
      await tester.pumpAndSettle();
      expect(org.stars.containsKey('m1'), isFalse);
      expect(
        find.byKey(const ValueKey('sg-starred-offline-banner')),
        findsOneWidget,
      );
      // Let the snackbar clear so it does not cover the bulk bar.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Permission banner when sync is rejected.
      syncError = const SgGatewayHttpException.status(401);
      await tester.tap(find.byKey(const ValueKey('sg-starred-item-m2')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('sg-starred-bulk-unstar')));
      await tester.pumpAndSettle();
      expect(org.stars.containsKey('m2'), isFalse);
      expect(
        find.byKey(const ValueKey('sg-starred-permission-banner')),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Select all visible and unstar the last one: empty state.
      await tester.tap(find.byKey(const ValueKey('sg-starred-select-all')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('sg-starred-bulk-unstar')));
      await tester.pumpAndSettle();
      expect(org.stars, isEmpty);
      expect(find.byKey(const ValueKey('sg-starred-empty')), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Error with retry, offline and permission states.
      org.loadError = const SgGatewayHttpException.status(500);
      await controller.refresh();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-starred-error')), findsOneWidget);
      org.loadError = null;
      org.addMessage('m9', chatId: 'sara_k', body: 'Back again', createdAtMs: _day2);
      org.stars['m9'] = (chatId: 'sara_k', starredAtMs: _day2 + 5000);
      await tester.tap(find.text(l10n.chatsRetry));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-starred-item-m9')), findsOneWidget);

      org.loadError = const SgGatewayHttpException.offline();
      await controller.refresh();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-starred-offline')), findsOneWidget);
      org.loadError = const SgGatewayHttpException.status(403);
      await controller.refresh();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('sg-starred-permission')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'ORG-04 SCR-038 Saved Messages captures text, voice and shared files, adds tags, filters and deletes, and covers all states',
    (tester) async {
      _phone(tester);
      final l10n = await SgLocalizations.delegate.load(const Locale('en'));
      final org = FakeOrganisationBackend(
        saved: <SgSavedItem>[
          SgSavedItem(
            id: 's1',
            body: 'Remember the book',
            kind: SgSavedKind.text,
            createdAtMs: _day1,
            tags: const <String>['work'],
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
        ],
      );
      final capture = FakeQuickCapture();
      final recorder = FakeIdentityPlatform()
        ..clip = const SgRecordedAudio(
          path: '/data/voice_new.m4a',
          durationMs: 3200,
        );
      final controller = await _saved(
        org,
        capture: capture,
        recorder: recorder,
      );
      await tester.pumpWidget(
        sgLockTestApp(home: SgSavedScreen(controller: controller)),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('sg-saved-loading')), findsOneWidget);
      await controller.load();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-saved-screen')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-saved-item-s1')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-saved-item-s2')), findsOneWidget);
      expect(sgLockText('Remember the book'), findsOneWidget);
      expect(sgLockText('0:04'), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-saved-filter-work')), findsOneWidget);

      // Quick capture of a text note.
      await tester.enterText(
        find.byKey(const ValueKey('sg-saved-capture-input')),
        'Buy milk',
      );
      await tester.tap(find.byKey(const ValueKey('sg-saved-capture-send')));
      await tester.pumpAndSettle();
      expect(org.saved.any((item) => item.body == 'Buy milk'), isTrue);
      expect(sgLockText('Buy milk'), findsOneWidget);
      expect(org.savedWrites, 1);

      // Voice note start and stop saves a voice item with a duration.
      await tester.tap(find.byKey(const ValueKey('sg-saved-voice')));
      await tester.pump();
      expect(recorder.starts, 1);
      expect(controller.recording, isTrue);
      await tester.tap(find.byKey(const ValueKey('sg-saved-voice')));
      await tester.pumpAndSettle();
      expect(recorder.stops, 1);
      expect(controller.recording, isFalse);
      final voiceItems = org.saved
          .where((item) => item.kind == SgSavedKind.voice)
          .toList();
      expect(voiceItems, hasLength(2));
      expect(
        voiceItems.any((item) => item.durationMs == 3200 && item.attachmentPath == '/data/voice_new.m4a'),
        isTrue,
      );
      expect(sgLockText('0:03'), findsOneWidget);
      expect(
        org.media.where((item) => item.chatId == sgSavedChatId),
        hasLength(1),
      );

      // Add a tag through the tag sheet, then filter by it.
      await tester.tap(find.byKey(const ValueKey('sg-saved-tag-add-s1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-saved-tag-sheet')), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('sg-saved-tag-input')),
        'Urgent',
      );
      await tester.tap(find.byKey(const ValueKey('sg-saved-tag-save')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-saved-tag-s1-urgent')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-saved-filter-urgent')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-saved-item-s1')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-saved-item-s2')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('sg-saved-filter-urgent')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-saved-item-s2')), findsOneWidget);

      // Delete a saved item.
      await tester.tap(find.byKey(const ValueKey('sg-saved-delete-s2')));
      await tester.pumpAndSettle();
      expect(org.saved.any((item) => item.id == 's2'), isFalse);
      expect(find.byKey(const ValueKey('sg-saved-item-s2')), findsNothing);

      // A shared file from the share sheet or widget is consumed once.
      capture.payload = jsonEncode(<String, Object?>{
        'kind': 'file',
        'path': '/cache/share.pdf',
        'name': 'share.pdf',
      });
      await tester.pumpWidget(
        sgLockTestApp(home: SgSavedScreen(controller: controller)),
      );
      await tester.pumpAndSettle();
      expect(capture.consumed, greaterThanOrEqualTo(1));
      expect(capture.payload, isNull);
      expect(
        org.saved.any(
          (item) =>
              item.kind == SgSavedKind.file &&
              item.attachmentName == 'share.pdf',
        ),
        isTrue,
      );
      expect(sgLockText('share.pdf'), findsOneWidget);

      // Shared text is consumed too.
      capture.payload = jsonEncode(<String, Object?>{
        'kind': 'text',
        'text': 'Shared note',
      });
      await tester.pumpWidget(
        sgLockTestApp(home: SgSavedScreen(controller: controller)),
      );
      await tester.pumpAndSettle();
      expect(org.saved.any((item) => item.body == 'Shared note'), isTrue);

      // Query with no match shows the no-results state.
      controller.setQuery('zz-no-match');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-saved-no-results')), findsOneWidget);
      controller.setQuery('');
      await tester.pumpAndSettle();

      // Error with retry, offline, permission and empty states.
      org.loadError = const SgGatewayHttpException.status(500);
      await controller.refresh();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-saved-error')), findsOneWidget);
      org.loadError = null;
      await tester.tap(find.text(l10n.chatsRetry));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-saved-list')), findsOneWidget);

      org.loadError = const SgGatewayHttpException.offline();
      await controller.refresh();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-saved-offline')), findsOneWidget);
      org.loadError = const SgGatewayHttpException.status(403);
      await controller.refresh();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-saved-permission')), findsOneWidget);

      final emptyOrg = FakeOrganisationBackend();
      final empty = await _saved(emptyOrg);
      await empty.load();
      await tester.pumpWidget(
        sgLockTestApp(home: SgSavedScreen(controller: empty)),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-saved-empty')), findsOneWidget);
    },
  );

  testWidgets(
    'PER-01 PER-02 STA-05 STA-06 SCR-039 Personas and burners create, edit, photo, delete and burners count down, extend once and revoke with every state',
    (tester) async {
      _phone(tester);
      final l10n = await SgLocalizations.delegate.load(const Locale('en'));
      final clock = <int>[_now];
      final backend = FakeOrganisationBackend();
      final api = FakeBurnerApi();
      final media = FakeIdentityPlatform()
        ..photo = Uint8List.fromList(<int>[9, 8, 7]);
      final controller = await _personas(
        backend,
        api: api,
        clockMs: () => clock.first,
      );
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgPersonasScreen(controller: controller, media: media),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('sg-personas-loading')), findsOneWidget);
      await controller.load();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-personas-screen')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-personas-empty')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-burners-empty')), findsOneWidget);

      // New persona: validation, fields, photo and colour ring.
      await tester.tap(find.byKey(const ValueKey('sg-persona-new')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-persona-editor')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-persona-save')));
      await tester.pumpAndSettle();
      expect(find.text(l10n.personaNameError), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('sg-persona-name')),
        'Work',
      );
      await tester.enterText(
        find.byKey(const ValueKey('sg-persona-bio')),
        'For clients',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('sg-persona-ring-info')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-persona-ring-info')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('sg-persona-photo')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-persona-photo')));
      await tester.pumpAndSettle();
      expect(media.picks, 1);
      await tester.ensureVisible(find.byKey(const ValueKey('sg-persona-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-persona-save')));
      await tester.pumpAndSettle();
      expect(backend.personas, hasLength(1));
      final persona = backend.personas.single;
      expect(persona.name, 'Work');
      expect(persona.bio, 'For clients');
      expect(persona.colorRing, 'info');
      expect(persona.photo, <int>[9, 8, 7]);
      expect(
        find.byKey(ValueKey('sg-persona-card-${persona.id}')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('sg-personas-empty')), findsNothing);

      // Edit: rename and remove the photo.
      await tester.tap(
        find.byKey(ValueKey('sg-persona-edit-${persona.id}')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sg-persona-name')),
        'Studio',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('sg-persona-photo-remove')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-persona-photo-remove')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('sg-persona-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-persona-save')));
      await tester.pumpAndSettle();
      expect(backend.personas.single.name, 'Studio');
      expect(backend.personas.single.photo, isNull);

      // Delete with confirmation dialog.
      await tester.tap(
        find.byKey(ValueKey('sg-persona-delete-${persona.id}')),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.personaDeleteTitle), findsOneWidget);
      await tester.tap(find.text(l10n.personaDelete).last);
      await tester.pumpAndSettle();
      expect(backend.personas, isEmpty);

      // Burner validation, creation, countdown, one-time extend and revoke.
      await tester.enterText(
        find.byKey(const ValueKey('sg-burner-username')),
        'Bad Name',
      );
      await tester.tap(find.byKey(const ValueKey('sg-burner-create')));
      await tester.pumpAndSettle();
      expect(find.text(l10n.burnerUsernameError), findsOneWidget);
      expect(api.createCalls, 0);
      await tester.enterText(
        find.byKey(const ValueKey('sg-burner-username')),
        'Temp_User',
      );
      await tester.tap(find.byKey(const ValueKey('sg-burner-ttl-3600')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('sg-burner-create')));
      await tester.pumpAndSettle();
      expect(api.createCalls, 1);
      expect(api.lastUsername, 'temp_user');
      expect(api.lastTtlSeconds, 3600);
      expect(
        find.byKey(const ValueKey('sg-burner-card-temp_user')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('sg-burner-countdown-temp_user')),
        findsOneWidget,
      );
      expect(
        sgLockText(l10n.burnerCountdown(0, 1, 0)),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('sg-burner-extend-temp_user')),
        findsOneWidget,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('sg-burner-extend-temp_user')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-burner-extend-temp_user')));
      await tester.pumpAndSettle();
      expect(api.extendCalls, 1);
      expect(controller.burners.single.extendedOnce, isTrue);
      expect(controller.burners.single.expiresAtMs, _now + 7200 * 1000);
      expect(sgLockText(l10n.burnerCountdown(0, 2, 0)), findsOneWidget);
      expect(
        find.byKey(const ValueKey('sg-burner-extend-temp_user')),
        findsNothing,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('sg-burner-revoke-temp_user')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-burner-revoke-temp_user')));
      await tester.pumpAndSettle();
      expect(api.revokeCalls, 1);
      expect(
        find.byKey(const ValueKey('sg-burner-state-temp_user')),
        findsOneWidget,
      );
      expect(sgLockText(l10n.burnerRevoked), findsOneWidget);
      expect(backend.expireCalls, greaterThanOrEqualTo(1));

      // Burner near its end auto-extends once when the manager loads.
      final nearCreated = _now - 3500000;
      final nearExpires = _now + 600000;
      final autoBackend = FakeOrganisationBackend(
        burners: <SgBurnerUsername>[
          SgBurnerUsername(
            username: 'near_end',
            createdAtMs: nearCreated,
            expiresAtMs: nearExpires,
          ),
        ],
      );
      final autoApi = FakeBurnerApi(
        initial: <SgBurnerUsername>[
          SgBurnerUsername(
            username: 'near_end',
            createdAtMs: nearCreated,
            expiresAtMs: nearExpires,
          ),
        ],
      );
      final auto = await _personas(
        autoBackend,
        api: autoApi,
        clockMs: () => _now,
      );
      final autoExtends = <SgBurnerUsername>[];
      await tester.pumpWidget(
        sgLockTestApp(home: SgPersonasScreen(controller: auto)),
      );
      await auto.load();
      await tester.pumpAndSettle();
      expect(auto.pendingAutoExtends, 1);
      expect(autoApi.extendCalls, 1);
      autoExtends.add(auto.burners.single);
      expect(autoExtends.single.extendedOnce, isTrue);
      expect(
        autoExtends.single.expiresAtMs,
        nearExpires + (nearExpires - nearCreated),
      );
      expect(
        find.byKey(const ValueKey('sg-burner-card-near_end')),
        findsOneWidget,
      );

      // Offline and permission banners when the gateway rejects burner create.
      final bannerBackend = FakeOrganisationBackend(
        personas: <SgPersona>[
          SgPersona(
            id: 'p1',
            name: 'Work',
            bio: '',
            colorRing: 'accent',
            createdAtMs: 1,
            updatedAtMs: 1,
          ),
        ],
      );
      final bannerApi = FakeBurnerApi();
      final banner = await _personas(bannerBackend, api: bannerApi);
      await banner.load();
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgPersonasScreen(controller: banner, media: media),
        ),
      );
      await tester.pumpAndSettle();
      bannerApi.error = const SgGatewayHttpException.offline();
      expect(
        await banner.createBurner(username: 'temp_user', ttlSeconds: 3600),
        isNull,
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('sg-personas-offline-banner')),
        findsOneWidget,
      );
      bannerApi.error = const SgGatewayHttpException.status(401);
      expect(
        await banner.createBurner(username: 'temp_user', ttlSeconds: 3600),
        isNull,
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('sg-personas-permission-banner')),
        findsOneWidget,
      );

      // No API disables burner creation and reports permission denied.
      final locked = await _personas(
        FakeOrganisationBackend(),
        withApi: false,
      );
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgPersonasScreen(controller: locked, media: media),
        ),
      );
      await locked.load();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SgPrimaryButton>(
              find.byKey(const ValueKey('sg-burner-create')),
            )
            .onPressed,
        isNull,
      );

      // Error with retry, offline and permission states.
      final stateOrg = FakeOrganisationBackend();
      final state = await _personas(stateOrg);
      await tester.pumpWidget(
        sgLockTestApp(home: SgPersonasScreen(controller: state, media: media)),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('sg-personas-loading')), findsOneWidget);
      stateOrg.loadError = const SgGatewayHttpException.status(500);
      await state.load();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-personas-error')), findsOneWidget);
      stateOrg.loadError = null;
      await tester.tap(find.text(l10n.chatsRetry));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-personas-list')), findsOneWidget);
      stateOrg.loadError = const SgGatewayHttpException.offline();
      await state.refresh();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-personas-offline')), findsOneWidget);
      stateOrg.loadError = const SgGatewayHttpException.status(403);
      await state.refresh();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('sg-personas-permission')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'SCR-031 ORG-06 ORG-08 PER-01 Chat info shows title, persona, labels, pinned sheet with unpin, media link and all states',
    (tester) async {
      _phone(tester);
      final l10n = await SgLocalizations.delegate.load(const Locale('en'));
      final org = FakeOrganisationBackend(
        chatTitles: <String, String>{'sara_k': 'Sara'},
        labels: const <SgChatLabel>[
          SgChatLabel(id: 'l-work', name: 'Work', color: 'danger', createdAtMs: 1),
          SgChatLabel(id: 'l-family', name: 'Family', color: 'info', createdAtMs: 2),
        ],
        personas: <SgPersona>[
          SgPersona(
            id: 'p-work',
            name: 'Work',
            bio: '',
            colorRing: 'info',
            createdAtMs: 1,
            updatedAtMs: 1,
          ),
        ],
        media: const <SgMediaItem>[
          SgMediaItem(
            id: 'a1',
            chatId: 'sara_k',
            kind: SgMediaKind.image,
            name: 'holiday.jpg',
            createdAtMs: 1,
          ),
        ],
      );
      org.links['sara_k'] = <String>{'l-work', 'l-family'};
      org.assignments['sara_k'] = 'p-work';
      org.addMessage('p1', chatId: 'sara_k', body: 'First pin', createdAtMs: _day1);
      org.addMessage('p2', chatId: 'sara_k', body: 'Second pin', createdAtMs: _day1 + 1);
      org.pinned['sara_k'] = <SgPinnedMessage>[
        SgPinnedMessage(
          messageId: 'p2',
          chatId: 'sara_k',
          body: 'Second pin',
          pinnedAtMs: 2000,
          createdAtMs: _day1 + 1,
        ),
        SgPinnedMessage(
          messageId: 'p1',
          chatId: 'sara_k',
          body: 'First pin',
          pinnedAtMs: 1000,
          createdAtMs: _day1,
        ),
      ];
      org.addMessage('s1', chatId: 'sara_k', body: 'Starred', createdAtMs: _day1);
      org.stars['s1'] = (chatId: 'sara_k', starredAtMs: _day1 + 5);
      final pushed = <RouteSettings>[];
      final controller = SgChatInfoController(backend: org, chatId: 'sara_k');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        sgLockTestApp(
          pushedRoutes: pushed,
          home: SgChatInfoScreen(chatId: 'sara_k', controller: controller),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('sg-info-loading')), findsOneWidget);
      await controller.load();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-info-screen')), findsOneWidget);
      expect(sgLockText('Sara'), findsOneWidget);
      expect(sgLockText(l10n.personaSpeakingAs('Work')), findsOneWidget);
      expect(sgLockText('Work, Family'), findsOneWidget);
      expect(sgLockText(l10n.pinnedCount(2)), findsOneWidget);
      expect(sgLockText(l10n.mediaGalleryCount(1)), findsOneWidget);
      expect(sgLockText(l10n.chatInfoStarredCount(1)), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('sg-info-pinned')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-info-pinned-sheet')), findsOneWidget);
      expect(sgLockText('First pin'), findsOneWidget);
      expect(sgLockText('Second pin'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-info-unpin-p1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-info-unpin-p1')), findsNothing);
      expect(find.byKey(const ValueKey('sg-info-unpin-p2')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-bottom-sheet-close')).last);
      await tester.pumpAndSettle();
      expect(sgLockText(l10n.pinnedCount(1)), findsOneWidget);

      // Error with retry, offline and permission states.
      org.loadError = const SgGatewayHttpException.status(500);
      await controller.refresh();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-info-error')), findsOneWidget);
      org.loadError = null;
      await tester.tap(find.text(l10n.chatsRetry));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-info-list')), findsOneWidget);
      org.loadError = const SgGatewayHttpException.offline();
      await controller.refresh();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-info-offline')), findsOneWidget);
      org.loadError = const SgGatewayHttpException.status(403);
      await controller.refresh();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-info-permission')), findsOneWidget);
      org.loadError = null;
      await controller.refresh();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-info-list')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('sg-info-media-link')));
      await tester.pumpAndSettle();
      expect(pushed.map((route) => route.name), contains('/chats/sara_k/media'));
    },
  );

  testWidgets(
    'SCR-032 Media gallery filters by kind and covers loading, empty, no-results, error, offline and permission states',
    (tester) async {
      _phone(tester);
      final l10n = await SgLocalizations.delegate.load(const Locale('en'));
      final org = FakeOrganisationBackend(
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
            id: 'x1',
            chatId: 'ali',
            kind: SgMediaKind.file,
            name: 'other.pdf',
            createdAtMs: 4000,
          ),
        ],
      );
      final controller = SgMediaGalleryController(
        backend: org,
        chatId: 'sara_k',
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgMediaGalleryScreen(chatId: 'sara_k', controller: controller),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('sg-media-loading')), findsOneWidget);
      await controller.load();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-media-screen')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-media-grid')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-media-item-a1')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-media-item-a2')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-media-item-a3')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-media-item-x1')), findsNothing);
      expect(sgLockText('holiday.jpg'), findsOneWidget);
      expect(sgLockText('200.0 KB'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('sg-media-filter-video')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-media-item-a2')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-media-item-a1')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('sg-media-filter-video')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-media-item-a1')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-media-filter-file')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-media-no-results')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-media-filter-file')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-media-grid')), findsOneWidget);

      // Error with retry, offline and permission states.
      org.loadError = const SgGatewayHttpException.status(500);
      await controller.refresh();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-media-error')), findsOneWidget);
      org.loadError = null;
      await tester.tap(find.text(l10n.chatsRetry));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-media-grid')), findsOneWidget);
      org.loadError = const SgGatewayHttpException.offline();
      await controller.refresh();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-media-offline')), findsOneWidget);
      org.loadError = const SgGatewayHttpException.status(403);
      await controller.refresh();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-media-permission')), findsOneWidget);

      final empty = SgMediaGalleryController(
        backend: FakeOrganisationBackend(),
        chatId: 'sara_k',
      );
      addTearDown(empty.dispose);
      await empty.load();
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgMediaGalleryScreen(chatId: 'sara_k', controller: empty),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-media-empty')), findsOneWidget);
    },
  );

  testWidgets(
    'ORG-06 ORG-03 ORG-04 SCR-025 SCR-026 Chat menu stars, pins and saves; the pinned bar stacks, cycles and opens the list sheet',
    (tester) async {
      _phone(tester);
      final l10n = await SgLocalizations.delegate.load(const Locale('en'));
      final org = FakeOrganisationBackend(
        chatTitles: <String, String>{'sara_k': 'Sara'},
      );
      org.addMessage('m1', chatId: 'sara_k', body: 'Salam', createdAtMs: _now - 2000);
      org.addMessage('m2', chatId: 'sara_k', body: 'Kaise ho', createdAtMs: _now - 1000);
      final backend = FakeChatBackend(
        rows: <SgStoredMessage>[
          _row('m1', 'Salam', createdAt: _now - 2000),
          _row('m2', 'Kaise ho', createdAt: _now - 1000),
        ],
      );
      final controller = SgChatController(
        chatId: 'sara_k',
        backend: backend,
        scheduling: FakeSchedulingBackend(),
        organisation: org,
        clockMs: () => _now,
      );
      addTearDown(controller.dispose);
      await controller.load();
      final pushed = <RouteSettings>[];
      await tester.pumpWidget(
        sgLockTestApp(
          pushedRoutes: pushed,
          home: SgChatScreen(chatId: 'sara_k', controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-chat-info-button')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-pinned-bar')), findsNothing);

      // Long-press menu shows Star, Pin and Save.
      await tester.longPress(find.byKey(const ValueKey('sg-message-m1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-chat-menu-star')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-chat-menu-pin')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-chat-menu-save')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-chat-menu-star')));
      await tester.pumpAndSettle();
      expect(org.stars.containsKey('m1'), isTrue);
      expect(controller.isStarred('m1'), isTrue);

      // Star again through the menu label "Remove star".
      await tester.longPress(find.byKey(const ValueKey('sg-message-m1')));
      await tester.pumpAndSettle();
      expect(sgLockText(l10n.chatMenuUnstar), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-chat-menu-star')));
      await tester.pumpAndSettle();
      expect(org.stars.containsKey('m1'), isFalse);

      // Pin two messages: stacked bar with count, position and tap-to-cycle.
      await tester.longPress(find.byKey(const ValueKey('sg-message-m1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-chat-menu-pin')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-pinned-bar')), findsOneWidget);
      expect(sgLockText(l10n.pinnedCount(1)), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-pinned-current')), findsOneWidget);
      await tester.longPress(find.byKey(const ValueKey('sg-message-m2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-chat-menu-pin')));
      await tester.pumpAndSettle();
      expect(sgLockText(l10n.pinnedCount(2)), findsWidgets);
      expect(find.byKey(const ValueKey('sg-pinned-position')), findsOneWidget);
      expect(find.text('1/2'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-pinned-bar')));
      await tester.pumpAndSettle();
      expect(find.text('2/2'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-pinned-bar')));
      await tester.pumpAndSettle();
      expect(find.text('1/2'), findsOneWidget);

      // Full pinned list sheet with unpin.
      await tester.ensureVisible(
        find.byKey(const ValueKey('sg-pinned-open-list')),
      );
      await tester.tap(find.byKey(const ValueKey('sg-pinned-open-list')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-pinned-sheet')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-pinned-item-m1')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-pinned-item-m2')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-pinned-unpin-m1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-pinned-item-m1')), findsNothing);
      expect(find.byKey(const ValueKey('sg-pinned-item-m2')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-bottom-sheet-close')).last);
      await tester.pumpAndSettle();
      expect(find.text('1/1'), findsOneWidget);

      // Save to Saved Messages.
      await tester.longPress(find.byKey(const ValueKey('sg-message-m2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-chat-menu-save')));
      await tester.pumpAndSettle();
      expect(org.saved.any((item) => item.body == 'Kaise ho'), isTrue);

      // Chat info button opens the info route.
      await tester.tap(find.byKey(const ValueKey('sg-chat-info-button')));
      await tester.pumpAndSettle();
      expect(pushed.map((route) => route.name), contains('/chats/sara_k/info'));
    },
  );

  testWidgets(
    'PER-01 STA-06 Persona shows in the right chat only and the composer strip switches the speaking-as label',
    (tester) async {
      _phone(tester);
      final l10n = await SgLocalizations.delegate.load(const Locale('en'));
      final org = FakeOrganisationBackend(
        chatTitles: <String, String>{'sara_k': 'Sara', 'ali': 'Ali'},
        personas: <SgPersona>[
          SgPersona(
            id: 'p-work',
            name: 'Work',
            bio: '',
            colorRing: 'info',
            createdAtMs: 1,
            updatedAtMs: 1,
          ),
          SgPersona(
            id: 'p-family',
            name: 'Family',
            bio: '',
            colorRing: 'success',
            createdAtMs: 2,
            updatedAtMs: 2,
          ),
        ],
      );
      org.assignments['sara_k'] = 'p-work';
      SgChatController build(String chatId) => SgChatController(
        chatId: chatId,
        backend: FakeChatBackend(
          rows: <SgStoredMessage>[
            _row('m1', 'Salam', createdAt: _now - 1000),
          ],
        ),
        scheduling: FakeSchedulingBackend(),
        organisation: org,
        clockMs: () => _now,
      );
      final sara = build('sara_k');
      final ali = build('ali');
      addTearDown(sara.dispose);
      addTearDown(ali.dispose);
      await sara.load();
      await ali.load();

      await tester.pumpWidget(
        sgLockTestApp(
          home: SgChatScreen(chatId: 'sara_k', controller: sara),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-persona-strip')), findsOneWidget);
      expect(sgLockText(l10n.personaSpeakingAs('Work')), findsWidgets);
      expect(find.byKey(const ValueKey('sg-persona-chip-p-work')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('sg-persona-chip-p-family')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('sg-persona-me')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('sg-persona-chip-p-family')));
      await tester.pumpAndSettle();
      expect(sgLockText(l10n.personaSpeakingAs('Family')), findsWidgets);
      expect(org.assignments['sara_k'], 'p-family');
      await tester.tap(find.byKey(const ValueKey('sg-persona-me')));
      await tester.pumpAndSettle();
      expect(sgLockText(l10n.personaSpeakingAsSelf), findsWidgets);
      expect(org.assignments.containsKey('sara_k'), isFalse);

      org.assignments['sara_k'] = 'p-work';
      await sara.refreshOrganisation();
      await tester.pumpAndSettle();
      // The other chat shows no persona: speaking as yourself, and its
      // controller resolves a null persona even though all personas list.
      await tester.pumpWidget(
        sgLockTestApp(home: SgChatScreen(chatId: 'ali', controller: ali)),
      );
      await tester.pumpAndSettle();
      expect(ali.chatPersona, isNull);
      expect(find.byKey(const ValueKey('sg-persona-strip')), findsOneWidget);
      expect(sgLockText(l10n.personaSpeakingAsSelf), findsWidgets);
      expect(sgLockText(l10n.personaSpeakingAs('Work')), findsNothing);
      await tester.pumpWidget(
        sgLockTestApp(home: SgChatScreen(chatId: 'sara_k', controller: sara)),
      );
      await tester.pumpAndSettle();
      expect(sara.chatPersona?.id, 'p-work');
      expect(sgLockText(l10n.personaSpeakingAs('Work')), findsWidgets);
    },
  );

  testWidgets(
    'ORG-08 SCR-024 Labels draw as small dots on chat rows, the actions sheet assigns many labels and the labels sheet creates one',
    (tester) async {
      _phone(tester);
      final l10n = await SgLocalizations.delegate.load(const Locale('en'));
      final org = FakeOrganisationBackend(
        labels: const <SgChatLabel>[
          SgChatLabel(id: 'l-work', name: 'Work', color: 'danger', createdAtMs: 1),
          SgChatLabel(id: 'l-family', name: 'Family', color: 'info', createdAtMs: 2),
        ],
      );
      org.links['sara_k'] = <String>{'l-work'};
      org.addMessage(
        'd1',
        chatId: 'sara_k',
        body: 'A message',
        createdAtMs: _day2,
      );
      final listBackend = FakeChatListBackend(
        chats: <SgChatSummary>[
          testChat(
            'sara_k',
            title: 'Sara',
            updatedAtMs: _day2,
            labelIds: const <String>['l-work'],
            labelColors: const <String>['danger'],
          ),
          testChat('ali', title: 'Ali', updatedAtMs: _day1),
        ],
      );
      final controller = SgChatListController(
        backend: listBackend,
        organisation: org,
        clockMs: () => _day2,
        random: Random(2),
      );
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(home: SgChatListScreen(controller: controller)),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('sg-chat-label-dots-sara_k')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('sg-chat-label-dots-sara_k')),
          matching: find.byKey(const ValueKey('sg-chat-label-dots')),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('sg-chat-label-dots-ali')),
        findsNothing,
      );

      // Actions sheet: many label chips and the manage entry.
      await tester.longPress(find.byKey(const ValueKey('sg-chat-row-sara_k')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('sg-chat-multi-label-l-work')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('sg-chat-multi-label-l-family')),
        findsOneWidget,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('sg-chat-multi-label-l-family')),
      );
      await tester.tap(
        find.byKey(const ValueKey('sg-chat-multi-label-l-family')),
      );
      await tester.pumpAndSettle();
      expect(org.links['sara_k'], <String>{'l-work', 'l-family'});

      // Labels sheet: validation and inline creation.
      await tester.ensureVisible(
        find.byKey(const ValueKey('sg-chat-labels-manage')),
      );
      await tester.tap(find.byKey(const ValueKey('sg-chat-labels-manage')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-labels-sheet')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-label-l-work')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-label-l-family')), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('sg-label-name')), '  ');
      await tester.ensureVisible(find.byKey(const ValueKey('sg-label-create')));
      await tester.tap(find.byKey(const ValueKey('sg-label-create')));
      await tester.pumpAndSettle();
      expect(find.text(l10n.labelNameError), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('sg-label-name')),
        'Friends',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('sg-label-color-success')),
      );
      await tester.tap(find.byKey(const ValueKey('sg-label-color-success')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('sg-label-create')));
      await tester.tap(find.byKey(const ValueKey('sg-label-create')));
      await tester.pumpAndSettle();
      expect(org.labels.any((label) => label.name == 'Friends'), isTrue);
      final created = org.labels.firstWhere((label) => label.name == 'Friends');
      expect(created.color, 'success');
      expect(find.text(l10n.labelNameError), findsNothing);
      expect(find.byKey(ValueKey('sg-label-${created.id}')), findsOneWidget);
      await tester.tap(find.byKey(ValueKey('sg-label-${created.id}')));
      await tester.pumpAndSettle();
      expect(org.links['sara_k'], contains(created.id));
    },
  );

  testWidgets(
    'All new screens render in four themes, in RTL Urdu at 200% text and expose semantics labels',
    (tester) async {
      _phone(tester);
      final org = FakeOrganisationBackend(
        chatTitles: <String, String>{'sara_k': 'Sara'},
        labels: const <SgChatLabel>[
          SgChatLabel(id: 'l-work', name: 'Work', color: 'danger', createdAtMs: 1),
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
        ],
        saved: const <SgSavedItem>[
          SgSavedItem(
            id: 's1',
            body: 'Remember the book',
            kind: SgSavedKind.text,
            createdAtMs: 1700000000000,
            tags: <String>['work'],
          ),
        ],
        media: const <SgMediaItem>[
          SgMediaItem(
            id: 'a1',
            chatId: 'sara_k',
            kind: SgMediaKind.image,
            name: 'holiday.jpg',
            sizeBytes: 2048,
            createdAtMs: 1,
          ),
        ],
        burners: <SgBurnerUsername>[
          SgBurnerUsername(
            username: 'temp_user',
            createdAtMs: _now,
            expiresAtMs: _now + 3600 * 1000,
          ),
        ],
      );
      org.addMessage('m1', chatId: 'sara_k', body: 'Book the tickets', createdAtMs: _day1);
      org.stars['m1'] = (chatId: 'sara_k', starredAtMs: _day1);
      org.links['sara_k'] = <String>{'l-work'};
      org.assignments['sara_k'] = 'p-work';
      org.pinned['sara_k'] = <SgPinnedMessage>[
        SgPinnedMessage(
          messageId: 'm1',
          chatId: 'sara_k',
          body: 'Book the tickets',
          pinnedAtMs: 1000,
          createdAtMs: _day1,
        ),
      ];
      org.chatTitles['sara_k'] = 'Sara';

      final starred = await _starred(org);
      await starred.load();
      final saved = await _saved(
        org,
        capture: FakeQuickCapture(),
        recorder: FakeIdentityPlatform(),
      );
      await saved.load();
      final personas = await _personas(
        org,
        api: FakeBurnerApi(),
        clockMs: () => _now,
      );
      await personas.load();
      final info = SgChatInfoController(backend: org, chatId: 'sara_k');
      addTearDown(info.dispose);
      await info.load();
      final gallery = SgMediaGalleryController(backend: org, chatId: 'sara_k');
      addTearDown(gallery.dispose);
      await gallery.load();

      final screens = <String, Widget>{
        'starred': SgStarredScreen(controller: starred),
        'saved': SgSavedScreen(controller: saved),
        'personas': SgPersonasScreen(
          controller: personas,
          media: FakeIdentityPlatform(),
        ),
        'info': SgChatInfoScreen(chatId: 'sara_k', controller: info),
        'media': SgMediaGalleryScreen(chatId: 'sara_k', controller: gallery),
      };
      for (final themeId in <String>[
        'dusk',
        'parchment',
        'amoled',
        'hc-dark',
      ]) {
        for (final entry in screens.entries) {
          await tester.pumpWidget(
            sgLockTestApp(themeId: themeId, home: entry.value),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '${entry.key} $themeId');
        }
      }
      for (final entry in screens.entries) {
        await tester.pumpWidget(
          sgLockTestApp(
            locale: const Locale('ur'),
            textScaler: const TextScaler.linear(2.0),
            home: entry.value,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: '${entry.key} Urdu 200%',
        );
      }

      // Semantics labels on interactive controls.
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        sgLockTestApp(home: SgStarredScreen(controller: starred)),
      );
      await tester.pumpAndSettle();
      final l10n = await SgLocalizations.delegate.load(const Locale('en'));
      expect(
        find.bySemanticsLabel(l10n.starredSelectAction),
        findsWidgets,
      );
      await tester.pumpWidget(
        sgLockTestApp(home: SgPersonasScreen(controller: personas)),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(l10n.personaCreate), findsWidgets);
      handle.dispose();
    },
  );
}
