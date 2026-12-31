// @summary Local message search repository over the encrypted FTS5 index: as-you-type prefix queries, chat filter, cross-script terms, highlight ranges and recent searches.
// SG:MSG-10 — FTS5 search from the first character with highlights, recent searches and cross-script matching.
// SG:RSL-01 — messages with hide from search stay out of every search result.
// SG:SCR-029 SG:SCR-030 — data for the in-chat search sheet and the global search overlay.
import 'package:drift/drift.dart';

import 'sg_database.dart';
import 'sg_message_tools.dart';

/// One message search result with the excerpt and highlight ranges. SG:MSG-10
class SgSearchHit {
  const SgSearchHit({
    required this.messageId,
    required this.chatId,
    required this.chatTitle,
    required this.body,
    required this.snippet,
    required this.ranges,
    required this.createdAtMs,
  });

  final String messageId;
  final String chatId;
  final String? chatTitle;
  final String body;
  final String snippet;
  final List<(int, int)> ranges;
  final int createdAtMs;

  String get displayChatTitle =>
      (chatTitle == null || chatTitle!.isEmpty) ? chatId : chatTitle!;
}

/// Search request: query text and optional single-chat scope. SG:MSG-10
class SgSearchRequest {
  const SgSearchRequest({
    required this.query,
    this.chatId,
    this.limit = 50,
  });

  final String query;
  final String? chatId;
  final int limit;
}

/// Search operations used by the in-chat sheet and global overlay.
abstract interface class SgSearchBackend {
  Future<List<SgSearchHit>> search(SgSearchRequest request);
  Future<List<String>> recentSearches();
  Future<void> recordSearch(String query, {required int nowMs});
  Future<void> clearRecentSearches();
  Future<void> close();
}

class SgSearchRepository implements SgSearchBackend {
  SgSearchRepository({required this.openDatabase});

  final Future<SgDatabase> Function() openDatabase;
  Future<SgDatabase>? _dbFuture;

  Future<SgDatabase> _db() => _dbFuture ??= openDatabase();

  static const int _recentLimit = 10;

  @override
  Future<List<SgSearchHit>> search(SgSearchRequest request) async {
    final expression = sgSearchMatchExpression(request.query);
    if (expression == null) return const <SgSearchHit>[];
    final db = await _db();
    final variables = <Variable<Object>>[Variable<String>(expression)];
    var chatClause = '';
    final chatId = request.chatId;
    if (chatId != null) {
      chatClause = 'AND m.chat_id = ?';
      variables.add(Variable<String>(chatId));
    }
    variables.add(Variable<int>(request.limit.clamp(1, 200)));
    final rows = await db.customSelect(
      'SELECT m.id AS id, m.chat_id AS chat_id, m.body AS body, '
      "m.created_at AS created_at, c.title AS title "
      'FROM message_search JOIN messages m ON m.id = message_search.message_id '
      'LEFT JOIN chats c ON c.id = m.chat_id '
      'LEFT JOIN message_rules mr ON mr.message_id = m.id '
      "WHERE message_search MATCH ? AND m.kind = 'text' AND m.hidden = 0 "
      'AND COALESCE(mr.hide_from_search, 0) = 0 '
      '$chatClause '
      'ORDER BY bm25(message_search), m.created_at DESC LIMIT ?',
      variables: variables,
    ).get();
    final hits = <SgSearchHit>[];
    for (final row in rows) {
      final body = row.data['body'] as String? ?? '';
      final ranges = sgHighlightRanges(body, request.query);
      hits.add(
        SgSearchHit(
          messageId: row.data['id'] as String? ?? '',
          chatId: row.data['chat_id'] as String? ?? '',
          chatTitle: row.data['title'] as String?,
          body: body,
          snippet: sgSearchSnippet(body, ranges),
          ranges: ranges,
          createdAtMs: (row.data['created_at'] as int?) ?? 0,
        ),
      );
    }
    return hits;
  }

  @override
  Future<List<String>> recentSearches() async {
    final db = await _db();
    final rows =
        await (db.select(db.recentSearches)..orderBy([
              (t) => OrderingTerm.desc(t.searchedAtMs),
              (t) => OrderingTerm.asc(t.query),
            ]))
            .get();
    return rows.map((row) => row.query).toList(growable: false);
  }

  @override
  Future<void> recordSearch(String query, {required int nowMs}) async {
    final clean = query.trim();
    if (clean.isEmpty) return;
    final db = await _db();
    await db.transaction(() async {
      await db
          .into(db.recentSearches)
          .insertOnConflictUpdate(
            RecentSearchesCompanion.insert(
              query: clean,
              searchedAtMs: nowMs,
            ),
          );
      final rows =
          await (db.select(db.recentSearches)..orderBy([
                (t) => OrderingTerm.desc(t.searchedAtMs),
                (t) => OrderingTerm.asc(t.query),
              ]))
              .get();
      if (rows.length > _recentLimit) {
        for (final old in rows.skip(_recentLimit)) {
          await (db.delete(
            db.recentSearches,
          )..where((t) => t.query.equals(old.query))).go();
        }
      }
    });
  }

  @override
  Future<void> clearRecentSearches() async {
    final db = await _db();
    await db.delete(db.recentSearches).go();
  }

  @override
  Future<void> close() async {}
}
