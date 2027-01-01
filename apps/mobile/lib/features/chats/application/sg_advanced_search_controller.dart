// @summary Advanced search controller for SCR-046: filters, natural phrases, date jump, empty-query filter search, saved searches pinned to Today and honest limit states.
// SG:MSG-22 — advanced filters, natural phrases, date jump, saved searches pinned to Today and honest states.
// SG:MSG-36 — search runs through the on-device transliteration index.
// SG:SCR-046 — state machine for the advanced search filters overlay.
// SG:LOC-13 STL-07 — result dates follow the Pakistani formats setting.
// SG:MSG-10 — shares the local FTS5 search backend.
import 'package:flutter/foundation.dart';

import '../../../data/sg_gateway_http.dart';
import '../../../data/sg_search_depth.dart';
import '../../../data/sg_search_repository.dart';
import '../../../data/sg_transport.dart';

enum SgAdvancedSearchStatus { idle, loading, ready, empty, error, offline, permissionDenied }

/// Drives the advanced search overlay SCR-046. SG:MSG-22 SG:SCR-046
class SgAdvancedSearchController extends ChangeNotifier {
  SgAdvancedSearchController({
    required this.backend,
    this.pakistaniFormats = true,
    int Function()? clockMs,
    this.limit = 100,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final SgAdvancedSearchBackend backend;
  bool pakistaniFormats;
  final int Function() clockMs;
  final int limit;

  SgAdvancedSearchStatus _status = SgAdvancedSearchStatus.idle;
  SgAdvancedSearchStatus get status => _status;

  String _query = '';
  String get query => _query;

  SgSearchFilters _filters = const SgSearchFilters();
  SgSearchFilters get filters => _filters;

  List<SgSearchHit> _hits = <SgSearchHit>[];
  List<SgSearchHit> get hits => List<SgSearchHit>.unmodifiable(_hits);

  List<SgSavedSearch> _saved = <SgSavedSearch>[];
  List<SgSavedSearch> get saved => List<SgSavedSearch>.unmodifiable(_saved);

  List<SgChatOption> _chats = <SgChatOption>[];
  List<SgChatOption> get chats => List<SgChatOption>.unmodifiable(_chats);

  bool _searching = false;
  bool get searching => _searching;

  List<String> _understood = <String>[];
  List<String> get understood => List<String>.unmodifiable(_understood);

  int _generation = 0;
  int _saveCounter = 0;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Loads the chat picker and saved searches. SG:MSG-22
  Future<void> load() async {
    try {
      _chats = await backend.searchChats();
      _saved = await backend.savedSearches();
      _notify();
    } on Object catch (error) {
      _status = _statusFor(error);
      _notify();
    }
  }

  void setPakistaniFormats(bool value) {
    pakistaniFormats = value;
    _notify();
  }

  /// Runs a search with the current query and filters. An empty query with at
  /// least one filter is valid and runs a filter-only search. SG:MSG-22
  Future<void> search({
    String? query,
    SgSearchFilters? filters,
    bool clearUnderstood = false,
  }) async {
    if (query != null) _query = query;
    if (filters != null) _filters = filters;
    if (clearUnderstood) _understood = <String>[];
    final generation = ++_generation;
    final hasScope = _filters.chatId != null && _filters.chatId!.trim().isNotEmpty;
    if (_query.trim().isEmpty && _filters.isEmpty && !hasScope) {
      _hits = <SgSearchHit>[];
      _searching = false;
      _status = SgAdvancedSearchStatus.idle;
      _notify();
      return;
    }
    _searching = true;
    _status = SgAdvancedSearchStatus.loading;
    _notify();
    try {
      final hits = await backend.search(
        SgSearchRequest(query: _query, filters: _filters, limit: limit),
      );
      if (generation != _generation) return;
      _hits = hits;
      _status = hits.isEmpty
          ? SgAdvancedSearchStatus.empty
          : SgAdvancedSearchStatus.ready;
    } on Object catch (error) {
      if (generation != _generation) return;
      _status = _statusFor(error);
    } finally {
      if (generation == _generation) _searching = false;
      _notify();
    }
  }

  /// Parses a natural phrase, applies its filters and leftover query, then
  /// searches. Returns the parse result for the UI to sync its fields.
  /// SG:MSG-22
  Future<SgNaturalSearchResult> applyNaturalPhrase(String text) async {
    final parsed = sgParseNaturalSearch(text, nowMs: clockMs());
    _understood = parsed.understood;
    await search(
      query: parsed.query,
      filters: parsed.filters,
      clearUnderstood: false,
    );
    return parsed;
  }

  /// Jumps to one local day: sets the date range and runs the search.
  /// SG:MSG-22
  Future<void> jumpToDate(DateTime day) async {
    final range = sgLocalDayRange(day);
    await search(
      filters: _filters.copyWith(fromMs: range.$1, toMs: range.$2),
    );
  }

  /// Resets filters and query and clears results. SG:MSG-22
  void reset() {
    _generation++;
    _query = '';
    _filters = const SgSearchFilters();
    _hits = <SgSearchHit>[];
    _understood = <String>[];
    _searching = false;
    _status = SgAdvancedSearchStatus.idle;
    _notify();
  }

  Future<void> retry() async {
    if (_query.trim().isEmpty && _filters.isEmpty) {
      await load();
      return;
    }
    await search();
  }

  /// Saves the current query and filters under [name]. SG:MSG-22
  Future<SgSavedSearch?> saveCurrent(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return null;
    final now = clockMs();
    final saved = SgSavedSearch(
      id: 'ss-${now.toRadixString(36)}-${_saveCounter++}',
      name: clean,
      query: _query,
      filters: _filters,
      createdAtMs: now,
    );
    try {
      await backend.saveSearch(saved);
      _saved = await backend.savedSearches();
      _notify();
      return saved;
    } on Object catch (error) {
      _status = _statusFor(error);
      _notify();
      return null;
    }
  }

  /// Applies a saved search and runs it. SG:MSG-22
  Future<void> applySaved(SgSavedSearch saved) async {
    _understood = <String>[];
    await search(query: saved.query, filters: saved.filters);
  }

  Future<void> deleteSaved(String id) async {
    try {
      await backend.deleteSavedSearch(id);
      _saved = await backend.savedSearches();
      _notify();
    } on Object catch (error) {
      _status = _statusFor(error);
      _notify();
    }
  }

  Future<void> setPinned(String id, {required bool pinned}) async {
    try {
      await backend.setSavedSearchPinned(id, pinned: pinned);
      _saved = await backend.savedSearches();
      _notify();
    } on Object catch (error) {
      _status = _statusFor(error);
      _notify();
    }
  }

  SgAdvancedSearchStatus _statusFor(Object error) {
    if ((error is SgGatewayHttpException && error.offline) ||
        error is SgTransientSendError) {
      return SgAdvancedSearchStatus.offline;
    }
    if (error is SgGatewayHttpException &&
        (error.statusCode == 401 || error.statusCode == 403)) {
      return SgAdvancedSearchStatus.permissionDenied;
    }
    return SgAdvancedSearchStatus.error;
  }
}
