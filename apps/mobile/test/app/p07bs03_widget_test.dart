// @summary Widget and controller tests for P07B-S03: SCR-046 advanced search overlay (natural phrase, filters, date jump, empty-query search, saved searches pinned to Today, states), funnel entry, RTL Urdu at 200% in four themes, reaction picker recents/skin tone/stickers, STL-07 toggle and tap response.
// SG:MSG-22 SG:MSG-36 SG:EXP-05 SG:LOC-13 SG:STL-07 SG:SCR-046
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_chat_list_models.dart';
import 'package:sargoshi/data/sg_emoji_search.dart';
import 'package:sargoshi/data/sg_gateway_http.dart';
import 'package:sargoshi/data/sg_search_depth.dart';
import 'package:sargoshi/data/sg_search_repository.dart';
import 'package:sargoshi/data/sg_transport.dart';
import 'package:sargoshi/features/chats/application/sg_advanced_search_controller.dart';
import 'package:sargoshi/features/chats/application/sg_chat_list_controller.dart';
import 'package:sargoshi/features/chats/application/sg_search_controller.dart';
import 'package:sargoshi/features/chats/presentation/advanced_search_overlay.dart';
import 'package:sargoshi/features/chats/presentation/chat_list_screen.dart';
import 'package:sargoshi/features/chats/presentation/reaction_picker_sheet.dart';
import 'package:sargoshi/features/chats/presentation/search_screen.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';
import 'package:sargoshi/shared/sg_bidi_text.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_chat_list_test_support.dart';
import '../support/sg_search_test_support.dart';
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

class FakeAdvancedBackend implements SgAdvancedSearchBackend {
  FakeAdvancedBackend({
    List<SgSearchHit>? hits,
    List<SgSavedSearch>? saved,
    List<SgChatOption>? chats,
  }) : hits = List<SgSearchHit>.of(hits ?? const <SgSearchHit>[]),
       savedList = List<SgSavedSearch>.of(saved ?? const <SgSavedSearch>[]),
       chatList = List<SgChatOption>.of(chats ?? const <SgChatOption>[]);

  final List<SgSearchHit> hits;
  List<SgSavedSearch> savedList;
  final List<SgChatOption> chatList;
  final List<SgSearchRequest> requests = <SgSearchRequest>[];
  Object? searchError;
  Completer<List<SgSearchHit>>? pending;

  @override
  Future<List<SgSearchHit>> search(SgSearchRequest request) async {
    requests.add(request);
    final error = searchError;
    if (error != null) throw error;
    final pendingSearch = pending;
    if (pendingSearch != null) return pendingSearch.future;
    final q = request.query.trim().toLowerCase();
    if (q.isEmpty && request.filters.isEmpty) return const <SgSearchHit>[];
    if (q.isEmpty) return List<SgSearchHit>.of(hits);
    return hits
        .where((hit) => hit.body.toLowerCase().contains(q))
        .toList(growable: false);
  }

  @override
  Future<List<String>> recentSearches() async => const <String>[];
  @override
  Future<void> recordSearch(String query, {required int nowMs}) async {}
  @override
  Future<void> clearRecentSearches() async {}
  @override
  Future<void> close() async {}

  @override
  Future<List<SgChatOption>> searchChats() async => List.of(chatList);

  @override
  Future<List<SgSavedSearch>> savedSearches() async {
    final list = List<SgSavedSearch>.of(savedList)
      ..sort((a, b) {
        if (a.pinnedToToday != b.pinnedToToday) {
          return a.pinnedToToday ? -1 : 1;
        }
        return b.createdAtMs.compareTo(a.createdAtMs);
      });
    return list;
  }

  @override
  Future<void> saveSearch(SgSavedSearch search) async {
    savedList.removeWhere((item) => item.id == search.id);
    savedList.add(search);
  }

  @override
  Future<void> deleteSavedSearch(String id) async {
    savedList.removeWhere((item) => item.id == id);
  }

  @override
  Future<void> setSavedSearchPinned(String id, {required bool pinned}) async {
    savedList = savedList
        .map((item) => item.id == id ? item.copyWith(pinnedToToday: pinned) : item)
        .toList();
  }
}

class FakeEmojiPrefs implements SgEmojiPrefsStore {
  List<String> recents = <String>[];
  SgEmojiSkinTone tone = SgEmojiSkinTone.defaultTone;

  @override
  Future<List<String>> loadRecents() async => List.of(recents);
  @override
  Future<void> saveRecents(List<String> next) async => recents = List.of(next);
  @override
  Future<SgEmojiSkinTone> loadSkinTone() async => tone;
  @override
  Future<void> saveSkinTone(SgEmojiSkinTone next) async => tone = next;
}

SgSearchHit _hit(
  String id, {
  String chatId = 'sara',
  String title = 'Sara Khan',
  String body = 'khana ready',
  int createdAtMs = _now,
  List<(int, int)> ranges = const <(int, int)>[],
}) => SgSearchHit(
  messageId: id,
  chatId: chatId,
  chatTitle: title,
  body: body,
  snippet: body,
  ranges: ranges,
  createdAtMs: createdAtMs,
);

Widget _overlayHost(SgAdvancedSearchController controller, {void Function(SgSearchHit)? onOpen}) =>
    Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: TextButton(
            key: const ValueKey('open-advanced'),
            onPressed: () => showSgAdvancedSearchOverlay(
              context,
              controller: controller,
              onOpen: onOpen,
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );

void main() {
  testWidgets('SCR-046 MSG-22 funnel opens advanced search; phrase, filters, saved searches and states work', (tester) async {
    _view(tester);
    final now = DateTime(2027, 1, 1, 10);
    final eidHit = _hit(
      'm_eid',
      body: 'Eid Mubarak photo',
      createdAtMs: DateTime(2026, 5, 26, 12).millisecondsSinceEpoch,
    );
    final backend = FakeAdvancedBackend(
      hits: <SgSearchHit>[eidHit],
      chats: const <SgChatOption>[
        SgChatOption(id: 'sara', title: 'Sara Khan'),
        SgChatOption(id: 'bilal', title: 'Bilal'),
      ],
    );
    final advanced = SgAdvancedSearchController(
      backend: backend,
      clockMs: () => now.millisecondsSinceEpoch,
    );
    addTearDown(advanced.dispose);
    await advanced.load();
    final global = SgSearchController(
      backend: FakeSearchBackend(hits: <SgSearchHit>[_hit('m_khana', body: 'khana ready')]),
    );
    addTearDown(global.dispose);
    await global.load();
    String? openedChat;
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgGlobalSearchScreen(
          controller: global,
          advancedController: advanced,
          onOpenChat: (id) => openedChat = id,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-search-advanced')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-search-advanced')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-advanced-search-overlay')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-advanced-search-idle')), findsOneWidget);
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Advanced search filters'), findsWidgets);
    expect(find.bySemanticsLabel('From person'), findsWidgets);
    semantics.dispose();
    expect(find.byKey(const ValueKey('sg-advanced-search-chat-sara')), findsOneWidget);

    // Natural phrase: photos from Ayesha last Eid.
    final phrase = find.byKey(const ValueKey('sg-advanced-search-phrase'));
    await _reveal(tester, phrase);
    await tester.enterText(phrase, 'photos from Ayesha last Eid');
    final applyPhrase = find.byKey(const ValueKey('sg-advanced-search-phrase-apply'));
    await _reveal(tester, applyPhrase);
    await tester.tap(applyPhrase);
    await tester.pumpAndSettle();
    final phraseRequest = backend.requests.last;
    expect(phraseRequest.filters.type, SgSearchType.photo);
    expect(phraseRequest.filters.person, 'Ayesha');
    expect(
      phraseRequest.filters.fromMs,
      sgLastEidRange(now).$1,
    );
    expect(find.byKey(const ValueKey('sg-advanced-understood-photo')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-advanced-understood-lastEid')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-advanced-search-hit-m_eid')), findsOneWidget);
    expect(
      tester
          .widget<SgBidiText>(
            find.byKey(const ValueKey('sg-advanced-search-date-m_eid')),
          )
          .text,
      '26 May 2026',
    );

    // Person filter plus apply.
    final person = find.byKey(const ValueKey('sg-advanced-search-person'));
    await _reveal(tester, person);
    await tester.enterText(person, 'Ayesha');
    final applyFilters = find.byKey(const ValueKey('sg-advanced-search-apply'));
    await _reveal(tester, applyFilters);
    await tester.tap(applyFilters);
    await tester.pumpAndSettle();
    expect(backend.requests.last.filters.person, 'Ayesha');
    expect(backend.requests.last.filters.type, SgSearchType.photo);

    // Reset clears filters and results.
    final reset = find.byKey(const ValueKey('sg-advanced-search-reset'));
    await _reveal(tester, reset);
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-advanced-search-idle')), findsOneWidget);
    expect(advanced.filters.isEmpty, isTrue);

    // Type segment, has link toggle and chat chip filter without any query.
    final typeVoice = find.byKey(const ValueKey('sg-advanced-type-voice'));
    await _reveal(tester, typeVoice);
    await tester.tap(typeVoice);
    await tester.pumpAndSettle();
    expect(backend.requests.last.filters.type, SgSearchType.voice);
    expect(backend.requests.last.query, '');
    final hasLink = find.byKey(const ValueKey('sg-advanced-search-has-link'));
    await _reveal(tester, hasLink);
    await tester.tap(hasLink);
    await tester.pumpAndSettle();
    expect(backend.requests.last.filters.hasLink, isTrue);
    final hasFile = find.byKey(const ValueKey('sg-advanced-search-has-file'));
    await _reveal(tester, hasFile);
    await tester.tap(hasFile);
    await tester.pumpAndSettle();
    expect(backend.requests.last.filters.hasFile, isTrue);
    final chatChip = find.byKey(const ValueKey('sg-advanced-search-chat-sara'));
    await _reveal(tester, chatChip);
    await tester.tap(chatChip);
    await tester.pumpAndSettle();
    expect(backend.requests.last.filters.chatId, 'sara');
    await _reveal(tester, reset);
    await tester.tap(reset);
    await tester.pumpAndSettle();

    // Save a search, pin it to Today and delete it.
    final typeText = find.byKey(const ValueKey('sg-advanced-type-text'));
    await _reveal(tester, typeText);
    await tester.tap(typeText);
    await tester.pumpAndSettle();
    expect(backend.requests.last.filters.type, SgSearchType.text);
    final saveName = find.byKey(const ValueKey('sg-advanced-search-save-name'));
    await _reveal(tester, saveName);
    await tester.enterText(saveName, 'Voice links');
    final save = find.byKey(const ValueKey('sg-advanced-search-save'));
    await _reveal(tester, save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-advanced-search-saved-empty')), findsNothing);
    expect(advanced.saved.single.name, 'Voice links');
    expect(advanced.saved.single.filters.type, SgSearchType.text);
    final savedId = advanced.saved.single.id;
    final pin = find.byKey(ValueKey('sg-advanced-search-saved-pin-$savedId'));
    await _reveal(tester, pin);
    await tester.tap(pin);
    await tester.pumpAndSettle();
    expect(advanced.saved.single.pinnedToToday, isTrue);
    expect(
      find.byKey(ValueKey('sg-advanced-search-saved-pinned-$savedId')),
      findsOneWidget,
    );
    final applySaved = find.byKey(ValueKey('sg-advanced-search-saved-apply-$savedId'));
    await _reveal(tester, applySaved);
    await tester.tap(applySaved);
    await tester.pumpAndSettle();
    expect(backend.requests.last.filters.type, SgSearchType.text);
    expect(backend.requests.last.query, '');
    final delete = find.byKey(ValueKey('sg-advanced-search-saved-delete-$savedId'));
    await _reveal(tester, delete);
    await tester.tap(delete);
    await tester.pumpAndSettle();
    expect(advanced.saved, isEmpty);
    expect(find.byKey(const ValueKey('sg-advanced-search-saved-empty')), findsOneWidget);

    // Empty, error and retry states.
    backend.searchError = null;
    final typeVoiceAgain = find.byKey(const ValueKey('sg-advanced-type-voice'));
    await _reveal(tester, typeVoiceAgain);
    await tester.tap(typeVoiceAgain);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-advanced-search-results')), findsOneWidget);
    final retry = find.byKey(const ValueKey('sg-advanced-search-error-retry'));
    backend.searchError = StateError('search failed');
    final hasLinkAgain = find.byKey(const ValueKey('sg-advanced-search-has-link'));
    await _reveal(tester, hasLinkAgain);
    await tester.tap(hasLinkAgain);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-advanced-search-error')), findsOneWidget);
    expect(retry, findsOneWidget);
    backend.searchError = null;
    await _reveal(tester, retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-advanced-search-results')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('sg-advanced-search-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-advanced-search-overlay')), findsNothing);
    expect(openedChat, isNull);
  });

  testWidgets('SCR-046 MSG-22 date jump sets the day range from the calendar', (tester) async {
    _view(tester);
    final now = DateTime.now();
    final backend = FakeAdvancedBackend(hits: <SgSearchHit>[_hit('m1', body: 'day message')]);
    final controller = SgAdvancedSearchController(backend: backend);
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(sgLockTestApp(home: _overlayHost(controller)));
    await tester.tap(find.byKey(const ValueKey('open-advanced')));
    await tester.pumpAndSettle();
    final jump = find.byKey(const ValueKey('sg-advanced-search-jump'));
    await _reveal(tester, jump);
    await tester.tap(jump);
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('15').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    final expected = sgLocalDayRange(DateTime(now.year, now.month, 15));
    expect(backend.requests.last.filters.fromMs, expected.$1);
    expect(backend.requests.last.filters.toMs, expected.$2);
    expect(controller.filters.fromMs, expected.$1);
  });

  testWidgets('SCR-046 RTL Urdu at 200% renders in four themes without overflow', (tester) async {
    _view(tester);
    for (final theme in <String>['dusk', 'hc-dark', 'amoled', 'parchment']) {
      final backend = FakeAdvancedBackend(
        hits: <SgSearchHit>[
          _hit(
            'm_ur',
            body: 'کھانا تیار ہے',
            createdAtMs: DateTime(2026, 5, 26, 12).millisecondsSinceEpoch,
          ),
        ],
        chats: const <SgChatOption>[SgChatOption(id: 'sara', title: 'سارا خان')],
      );
      final controller = SgAdvancedSearchController(backend: backend);
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          home: _overlayHost(controller),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-advanced')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-advanced-search-overlay')), findsOneWidget);
      final phrase = find.byKey(const ValueKey('sg-advanced-search-phrase'));
      await _reveal(tester, phrase);
      await tester.enterText(phrase, 'کھانا');
      await controller.search(query: 'کھانا');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: theme);
      expect(find.byKey(const ValueKey('sg-advanced-search-hit-m_ur')), findsOneWidget);
      expect(
        tester
            .widget<SgBidiText>(
              find.byKey(const ValueKey('sg-advanced-search-date-m_ur')),
            )
            .text,
        '26 مئی 2026',
        reason: theme,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
  });

  test('MSG-22 controller states: loading, offline, permission, empty and natural phrase', () async {
    final backend = FakeAdvancedBackend(hits: <SgSearchHit>[_hit('m1')]);
    final controller = SgAdvancedSearchController(
      backend: backend,
      clockMs: () => DateTime(2027, 1, 1, 10).millisecondsSinceEpoch,
    );
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.status, SgAdvancedSearchStatus.idle);

    backend.pending = Completer<List<SgSearchHit>>();
    final pending = controller.search(query: 'khana');
    expect(controller.status, SgAdvancedSearchStatus.loading);
    backend.pending!.complete(<SgSearchHit>[_hit('m1')]);
    backend.pending = null;
    await pending;
    expect(controller.status, SgAdvancedSearchStatus.ready);

    backend.searchError = const SgTransientSendError('offline');
    await controller.search(query: 'khana');
    expect(controller.status, SgAdvancedSearchStatus.offline);

    backend.searchError = const SgGatewayHttpException.status(403);
    await controller.search(query: 'khana');
    expect(controller.status, SgAdvancedSearchStatus.permissionDenied);

    backend.searchError = null;
    final parsed = await controller.applyNaturalPhrase('photos from Ayesha last Eid');
    expect(parsed.filters.person, 'Ayesha');
    expect(controller.status, SgAdvancedSearchStatus.ready);

    final keptHits = List<SgSearchHit>.of(backend.hits);
    backend.hits.clear();
    await controller.search(query: 'khana');
    expect(controller.status, SgAdvancedSearchStatus.empty);
    backend.hits.addAll(keptHits);

    controller.reset();
    expect(controller.status, SgAdvancedSearchStatus.idle);
    expect(controller.filters.isEmpty, isTrue);
  });

  testWidgets('EXP-05 reaction picker remembers skin tone and recents, searches stickers by meaning and shows an honest empty state', (tester) async {
    _view(tester, size: const Size(420, 1100));
    final prefs = FakeEmojiPrefs();
    String? picked;
    const stickers = <SgStickerMeaning>[
      SgStickerMeaning(
        id: 'st_eid',
        packId: 'p1',
        preview: '🌙',
        english: <String>['eid', 'celebrate'],
        urdu: <String>['عید'],
        romanUrdu: <String>['eid', 'mubarak'],
      ),
    ];
    await tester.pumpWidget(
      sgLockTestApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                key: const ValueKey('open-picker'),
                onPressed: () async {
                  picked = await showSgReactionPickerSheet(
                    context,
                    prefs: prefs,
                    stickers: stickers,
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('open-picker')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-skin-tone-row')), findsOneWidget);
    final dark = find.byKey(const ValueKey('sg-skin-tone-dark'));
    await _reveal(tester, dark);
    await tester.tap(dark);
    await tester.pumpAndSettle();
    expect(prefs.tone, SgEmojiSkinTone.dark);

    final thumbs = find.byKey(const ValueKey('sg-reaction-result-👍'));
    await _reveal(tester, thumbs);
    await tester.tap(thumbs);
    await tester.pumpAndSettle();
    expect(picked, '👍🏿');
    expect(prefs.recents, contains('👍🏿'));

    // Sticker pick by meaning.
    await tester.tap(find.byKey(const ValueKey('open-picker')));
    await tester.pumpAndSettle();
    final search2 = find.byKey(const ValueKey('sg-reaction-search'));
    await _reveal(tester, search2);
    await tester.enterText(search2, 'mubarak');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-sticker-st_eid')), findsOneWidget);
    final sticker = find.byKey(const ValueKey('sg-sticker-st_eid'));
    await _reveal(tester, sticker);
    await tester.tap(sticker);
    await tester.pumpAndSettle();
    expect(picked, '🌙');
    expect(prefs.recents.first, '🌙');

    // No sticker packs: honest empty state.
    await tester.pumpWidget(
      sgLockTestApp(
        home: const Scaffold(body: SgReactionPickerSheet()),
      ),
    );
    await tester.pumpAndSettle();
    final empty = find.byKey(const ValueKey('sg-sticker-empty'));
    await _reveal(tester, empty);
    expect(empty, findsOneWidget);
    expect(find.textContaining('No sticker packs yet'), findsOneWidget);
  });

  testWidgets('STL-07 LOC-13 Pakistani formats toggle in chat list options saves through the bridge', (tester) async {
    _view(tester, size: const Size(420, 1400));
    final backend = FakeChatListBackend(
      chats: <SgChatSummary>[testChat('sara', preview: 'Salam', unreadCount: 1)],
    );
    final bridge = RecordingPlatformBridge();
    final controller = SgChatListController(backend: backend, bridge: bridge);
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.pakistaniFormats, isTrue);
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatListScreen(controller: controller),
        bridge: bridge,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-chatlist-settings')));
    await tester.pumpAndSettle();
    final toggle = find.byKey(const ValueKey('sg-setting-pakistani-formats'));
    await _reveal(tester, toggle);
    expect(find.text('Pakistani formats'), findsWidgets);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(controller.pakistaniFormats, isFalse);
    expect(bridge.writes[SgSettingKeys.pakistaniFormats], 'off');
    await _reveal(tester, toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(controller.pakistaniFormats, isTrue);
    expect(bridge.writes[SgSettingKeys.pakistaniFormats], 'on');
  });

  testWidgets('SCR-046 tap on the funnel responds under 100 ms', (tester) async {
    _view(tester);
    final backend = FakeAdvancedBackend();
    final advanced = SgAdvancedSearchController(backend: backend);
    addTearDown(advanced.dispose);
    await advanced.load();
    final global = SgSearchController(backend: FakeSearchBackend());
    addTearDown(global.dispose);
    await global.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgGlobalSearchScreen(
          controller: global,
          advancedController: advanced,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final watch = Stopwatch()..start();
    await tester.tap(find.byKey(const ValueKey('sg-search-advanced')));
    watch.stop();
    // ignore: avoid_print
    print('SG_TAP_RESPONSE_MS P07B-S03 funnel=${watch.elapsedMilliseconds}');
    expect(watch.elapsedMilliseconds, lessThan(100));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-advanced-search-overlay')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-advanced-search-open')), findsNothing);
  });
}
