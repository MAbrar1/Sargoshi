// @summary Search controller for the in-chat search sheet (SCR-029) and global search overlay (SCR-030): as-you-type queries, recent searches, states and retry.
// SG:MSG-10 — instant as-you-type results from the first character with recent searches and clear states.
// SG:SCR-029 SG:SCR-030 — state machine for both search surfaces.
import 'package:flutter/foundation.dart';

import '../../../data/sg_gateway_http.dart';
import '../../../data/sg_search_repository.dart';
import '../../../data/sg_transport.dart';

enum SgSearchStatus { loading, ready, empty, error, offline, permissionDenied }

/// Drives search for one chat (SCR-029) or all chats (SCR-030).
class SgSearchController extends ChangeNotifier {
  SgSearchController({
    required this.backend,
    this.chatId,
    int Function()? clockMs,
    this.limit = 50,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final SgSearchBackend backend;
  final String? chatId;
  final int Function() clockMs;
  final int limit;

  SgSearchStatus _status = SgSearchStatus.empty;
  SgSearchStatus get status => _status;

  String _query = '';
  String get query => _query;

  List<SgSearchHit> _hits = <SgSearchHit>[];
  List<SgSearchHit> get hits => List<SgSearchHit>.unmodifiable(_hits);

  List<String> _recent = <String>[];
  List<String> get recent => List<String>.unmodifiable(_recent);

  bool _searching = false;
  bool get searching => _searching;

  int _generation = 0;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Loads recent searches and clears any old results.
  Future<void> load() async {
    _status = SgSearchStatus.loading;
    _notify();
    try {
      _recent = await backend.recentSearches();
      _hits = <SgSearchHit>[];
      _status = _query.trim().isEmpty
          ? SgSearchStatus.empty
          : SgSearchStatus.ready;
    } on Object catch (error) {
      _status = _statusFor(error);
    }
    _notify();
  }

  /// Runs a search as the query changes. Empty text clears the results.
  Future<void> onQueryChanged(String query) async {
    _query = query;
    final generation = ++_generation;
    if (query.trim().isEmpty) {
      _hits = <SgSearchHit>[];
      _searching = false;
      _status = SgSearchStatus.empty;
      _notify();
      return;
    }
    _searching = true;
    _status = SgSearchStatus.loading;
    _notify();
    try {
      final hits = await backend.search(
        SgSearchRequest(query: query, chatId: chatId, limit: limit),
      );
      if (generation != _generation) return;
      _hits = hits;
      _status = hits.isEmpty ? SgSearchStatus.empty : SgSearchStatus.ready;
    } on Object catch (error) {
      if (generation != _generation) return;
      _status = _statusFor(error);
    } finally {
      if (generation == _generation) _searching = false;
      _notify();
    }
  }

  Future<void> retry() async {
    if (_query.trim().isEmpty) return load();
    await onQueryChanged(_query);
  }

  /// Records the query in recent searches and returns the opened hit.
  Future<void> recordOpened() async {
    if (_query.trim().isEmpty) return;
    try {
      await backend.recordSearch(_query.trim(), nowMs: clockMs());
      _recent = await backend.recentSearches();
      _notify();
    } on Object {
      // Recent searches are best effort and never block opening a result.
    }
  }

  Future<void> clearRecent() async {
    try {
      await backend.clearRecentSearches();
      _recent = <String>[];
      _notify();
    } on Object catch (error) {
      _status = _statusFor(error);
      _notify();
    }
  }

  SgSearchStatus _statusFor(Object error) {
    if ((error is SgGatewayHttpException && error.offline) ||
        error is SgTransientSendError) {
      return SgSearchStatus.offline;
    }
    if (error is SgGatewayHttpException &&
        (error.statusCode == 401 || error.statusCode == 403)) {
      return SgSearchStatus.permissionDenied;
    }
    return SgSearchStatus.error;
  }
}
