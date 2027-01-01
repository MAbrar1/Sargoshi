// @summary Goldens for P07B-S03: the advanced search filters overlay SCR-046 in the dusk and amoled themes.
// SG:SCR-046 MSG-22 MSG-36
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_search_depth.dart';
import 'package:sargoshi/data/sg_search_repository.dart';
import 'package:sargoshi/features/chats/application/sg_advanced_search_controller.dart';
import 'package:sargoshi/features/chats/presentation/advanced_search_overlay.dart';

import '../support/sg_app_lock_test_support.dart';

class _GoldenAdvancedBackend implements SgAdvancedSearchBackend {
  @override
  Future<List<SgSearchHit>> search(SgSearchRequest request) async => <SgSearchHit>[
    SgSearchHit(
      messageId: 'm_roman',
      chatId: 'sara',
      chatTitle: 'Sara Khan',
      body: 'khana ready hai aaj',
      snippet: 'khana ready hai aaj',
      ranges: const <(int, int)>[(0, 5)],
      createdAtMs: DateTime(2027, 1, 4, 12).millisecondsSinceEpoch,
    ),
    SgSearchHit(
      messageId: 'm_ur',
      chatId: 'bilal',
      chatTitle: 'Bilal',
      body: 'کھانا تیار ہے',
      snippet: 'کھانا تیار ہے',
      ranges: const <(int, int)>[(0, 5)],
      createdAtMs: DateTime(2027, 1, 3, 9).millisecondsSinceEpoch,
    ),
  ];

  @override
  Future<List<SgChatOption>> searchChats() async => const <SgChatOption>[
    SgChatOption(id: 'sara', title: 'Sara Khan'),
    SgChatOption(id: 'bilal', title: 'Bilal'),
  ];

  @override
  Future<List<SgSavedSearch>> savedSearches() async => <SgSavedSearch>[
    SgSavedSearch(
      id: 'ss-1',
      name: 'Food links',
      query: 'khana',
      filters: const SgSearchFilters(hasLink: true),
      pinnedToToday: true,
      createdAtMs: DateTime(2027, 1, 2).millisecondsSinceEpoch,
    ),
  ];

  @override
  Future<void> saveSearch(SgSavedSearch search) async {}
  @override
  Future<void> deleteSavedSearch(String id) async {}
  @override
  Future<void> setSavedSearchPinned(String id, {required bool pinned}) async {}
  @override
  Future<List<String>> recentSearches() async => const <String>[];
  @override
  Future<void> recordSearch(String query, {required int nowMs}) async {}
  @override
  Future<void> clearRecentSearches() async {}
  @override
  Future<void> close() async {}
}

void main() {
  for (final theme in <String>['dusk', 'amoled']) {
    testWidgets('SCR-046 advanced search overlay golden $theme', (tester) async {
      tester.view.physicalSize = const Size(420, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final controller = SgAdvancedSearchController(
        backend: _GoldenAdvancedBackend(),
        clockMs: () => DateTime(2027, 1, 5, 12).millisecondsSinceEpoch,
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
                  key: const ValueKey('open-advanced'),
                  onPressed: () => showSgAdvancedSearchOverlay(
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
      await tester.tap(find.byKey(const ValueKey('open-advanced')));
      await tester.pumpAndSettle();
      await controller.search(
        query: 'khana',
        filters: const SgSearchFilters(person: 'Sara', hasLink: false),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-advanced-search-overlay')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-advanced-search-results')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/p07bs03_advanced_search_$theme.png'),
      );
    });
  }
}
