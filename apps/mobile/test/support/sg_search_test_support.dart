// @summary Test doubles for P07A-S04 widget tests: in-memory search backend and link preview fetcher.
// SG:MSG-08 SG:MSG-10 SG:SCR-029 SG:SCR-030
import 'dart:async';

import 'package:sargoshi/data/sg_conversation_signals.dart';
import 'package:sargoshi/data/sg_search_repository.dart';

class FakeSearchBackend implements SgSearchBackend {
  FakeSearchBackend({
    List<SgSearchHit>? hits,
    List<String>? recent,
    this.onSearch,
  }) : hits = List<SgSearchHit>.of(hits ?? const <SgSearchHit>[]),
       recentList = List<String>.of(recent ?? const <String>[]);

  final List<SgSearchHit> hits;
  final List<String> recentList;
  FutureOr<List<SgSearchHit>> Function(SgSearchRequest request)? onSearch;
  final List<SgSearchRequest> requests = <SgSearchRequest>[];
  final List<String> recorded = <String>[];
  Object? searchError;
  Object? recentError;
  int clearCalls = 0;
  bool closed = false;

  @override
  Future<List<SgSearchHit>> search(SgSearchRequest request) async {
    requests.add(request);
    final error = searchError;
    if (error != null) throw error;
    final handler = onSearch;
    if (handler != null) return await handler(request);
    final query = request.query.trim().toLowerCase();
    if (query.isEmpty) return const <SgSearchHit>[];
    return hits
        .where((hit) => hit.chatId.isEmpty || request.chatId == null
            ? true
            : hit.chatId == request.chatId)
        .where((hit) => hit.body.toLowerCase().contains(query))
        .toList(growable: false);
  }

  @override
  Future<List<String>> recentSearches() async {
    final error = recentError;
    if (error != null) throw error;
    return List<String>.of(recentList);
  }

  @override
  Future<void> recordSearch(String query, {required int nowMs}) async {
    recorded.add(query);
    recentList.remove(query);
    recentList.insert(0, query);
  }

  @override
  Future<void> clearRecentSearches() async {
    clearCalls++;
    recentList.clear();
  }

  @override
  Future<void> close() async {
    closed = true;
  }
}

class FakeLinkPreviewFetcher implements SgLinkPreviewFetcher {
  FakeLinkPreviewFetcher({this.byUrl = const <String, SgLinkPreview>{}});

  final Map<String, SgLinkPreview> byUrl;
  final List<String> fetched = <String>[];

  @override
  Future<SgLinkPreview?> fetch(String url) async {
    fetched.add(url);
    return byUrl[url];
  }
}
