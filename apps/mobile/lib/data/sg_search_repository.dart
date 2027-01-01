// @summary Local message search repository over the encrypted FTS5 index: as-you-type prefix queries, chat filter, cross-script terms, highlight ranges, recent searches, advanced filters and saved searches.
// SG:MSG-10 — FTS5 search from the first character with highlights, recent searches and cross-script matching.
// SG:MSG-22 — advanced filters (person, chat, date range, type, has link, has file), date jump and saved searches.
// SG:MSG-36 — cross-script terms from the on-device transliteration index.
// SG:RSL-01 — messages with hide from search stay out of every search result.
// SG:SCR-029 SG:SCR-030 — data for the in-chat search sheet and the global search overlay.
// SG:SCR-046 — data behind the advanced search filters overlay.
import 'dart:convert';

import 'package:drift/drift.dart';

import 'sg_database.dart';
import 'sg_message_tools.dart';
import 'sg_search_depth.dart';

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
    this.kind = 'text',
  });

  final String messageId;
  final String chatId;
  final String? chatTitle;
  final String body;
  final String snippet;
  final List<(int, int)> ranges;
  final int createdAtMs;

  /// Stored message kind (`text`, `voice`, `contact`) for the result row.
  /// SG:MSG-22
  final String kind;

  String get displayChatTitle =>
      (chatTitle == null || chatTitle!.isEmpty) ? chatId : chatTitle!;
}

/// Search request: query text, optional single-chat scope and advanced
/// filters. SG:MSG-10 SG:MSG-22
class SgSearchRequest {
  const SgSearchRequest({
    required this.query,
    this.chatId,
    this.limit = 50,
    this.filters = const SgSearchFilters(),
  });

  final String query;
  final String? chatId;
  final int limit;
  final SgSearchFilters filters;
}

/// Search operations used by the in-chat sheet and global overlay.
abstract interface class SgSearchBackend {
  Future<List<SgSearchHit>> search(SgSearchRequest request);
  Future<List<String>> recentSearches();
  Future<void> recordSearch(String query, {required int nowMs});
  Future<void> clearRecentSearches();
  Future<void> close();
}

/// Advanced search operations for SCR-046. SG:MSG-22
abstract interface class SgAdvancedSearchBackend implements SgSearchBackend {
  Future<List<SgChatOption>> searchChats();
  Future<List<SgSavedSearch>> savedSearches();
  Future<void> saveSearch(SgSavedSearch search);
  Future<void> deleteSavedSearch(String id);
  Future<void> setSavedSearchPinned(String id, {required bool pinned});
}

class SgSearchRepository implements SgAdvancedSearchBackend {
  SgSearchRepository({required this.openDatabase});

  final Future<SgDatabase> Function() openDatabase;
  Future<SgDatabase>? _dbFuture;

  Future<SgDatabase> _db() => _dbFuture ??= openDatabase();

  static const int _recentLimit = 10;

  @override
  Future<List<SgSearchHit>> search(SgSearchRequest request) async {
    final filters = request.filters;
    final effectiveChatId =
        (filters.chatId != null && filters.chatId!.trim().isNotEmpty)
        ? filters.chatId
        : request.chatId;
    final queryText = request.query.trim();
    final hasScope = effectiveChatId != null;
    if (queryText.isEmpty && filters.isEmpty && !hasScope) {
      return const <SgSearchHit>[];
    }
    final db = await _db();
    List<String> alternates = const <String>[];
    String? expression;
    if (queryText.isNotEmpty) {
      alternates = await sgTransliterationAlternates(db, queryText);
      expression = sgSearchMatchExpression(queryText, extraTerms: alternates);
      if (expression == null) return const <SgSearchHit>[];
    }
    final variables = <Variable<Object>>[];
    final where = StringBuffer(
      'm.hidden = 0 AND COALESCE(mr.hide_from_search, 0) = 0 ',
    );
    if (expression != null) {
      where.write("AND m.kind = 'text' AND message_search MATCH ? ");
      variables.add(Variable<String>(expression));
    } else {
      where.write("AND m.kind IN ('text', 'voice', 'contact') ");
    }
    if (hasScope) {
      where.write('AND m.chat_id = ? ');
      variables.add(Variable<String>(effectiveChatId));
    }
    final person = filters.person?.trim();
    if (person != null && person.isNotEmpty) {
      where.write(
        "AND (lower(COALESCE(c.title, '')) LIKE ? OR lower(m.chat_id) LIKE ?) ",
      );
      final pattern = '%${person.toLowerCase()}%';
      variables.add(Variable<String>(pattern));
      variables.add(Variable<String>(pattern));
    }
    final fromMs = filters.fromMs;
    if (fromMs != null) {
      where.write('AND m.created_at >= ? ');
      variables.add(Variable<int>(fromMs));
    }
    final toMs = filters.toMs;
    if (toMs != null) {
      where.write('AND m.created_at <= ? ');
      variables.add(Variable<int>(toMs));
    }
    switch (filters.type) {
      case SgSearchType.any:
        break;
      case SgSearchType.text:
        where.write("AND m.kind = 'text' ");
      case SgSearchType.voice:
        where.write(
          "AND (m.kind = 'voice' OR EXISTS (SELECT 1 FROM media_attachments ma "
          "WHERE ma.message_id = m.id AND ma.kind = 'voice')) ",
        );
      case SgSearchType.photo:
        where.write(
          "AND EXISTS (SELECT 1 FROM media_attachments ma "
          "WHERE ma.message_id = m.id AND ma.kind = 'image') ",
        );
      case SgSearchType.file:
        where.write(
          "AND EXISTS (SELECT 1 FROM media_attachments ma "
          "WHERE ma.message_id = m.id AND ma.kind = 'file') ",
        );
    }
    if (filters.hasLink) {
      where.write(
        "AND (instr(lower(m.body), 'http://') > 0 "
        "OR instr(lower(m.body), 'https://') > 0 "
        "OR instr(lower(m.body), 'www.') > 0) ",
      );
    }
    if (filters.hasFile) {
      where.write(
        "AND (m.kind = 'voice' OR EXISTS (SELECT 1 FROM media_attachments ma "
        "WHERE ma.message_id = m.id AND ma.kind IN ('file', 'voice'))) ",
      );
    }
    variables.add(Variable<int>(request.limit.clamp(1, 200)));
    final joinFts = expression != null
        ? 'JOIN message_search ON message_search.message_id = m.id '
        : '';
    final orderBy = expression != null
        ? 'bm25(message_search), m.created_at DESC'
        : 'm.created_at DESC';
    final rows = await db.customSelect(
      'SELECT m.id AS id, m.chat_id AS chat_id, m.body AS body, '
      "m.created_at AS created_at, m.kind AS kind, c.title AS title "
      'FROM messages m '
      '$joinFts'
      'LEFT JOIN chats c ON c.id = m.chat_id '
      'LEFT JOIN message_rules mr ON mr.message_id = m.id '
      'WHERE $where'
      'ORDER BY $orderBy LIMIT ?',
      variables: variables,
    ).get();
    final hits = <SgSearchHit>[];
    for (final row in rows) {
      final body = row.data['body'] as String? ?? '';
      final ranges = queryText.isEmpty
          ? const <(int, int)>[]
          : sgHighlightRanges(body, queryText, extraTerms: alternates);
      hits.add(
        SgSearchHit(
          messageId: row.data['id'] as String? ?? '',
          chatId: row.data['chat_id'] as String? ?? '',
          chatTitle: row.data['title'] as String?,
          body: body,
          snippet: sgSearchSnippet(body, ranges),
          ranges: ranges,
          createdAtMs: (row.data['created_at'] as int?) ?? 0,
          kind: row.data['kind'] as String? ?? 'text',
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

  /// Chats shown in the advanced search chat picker. SG:MSG-22
  @override
  Future<List<SgChatOption>> searchChats() async {
    final db = await _db();
    final rows = await db
        .customSelect(
          'SELECT id, title FROM chats ORDER BY updated_at DESC LIMIT 200',
        )
        .get();
    return rows
        .map((row) {
          final id = row.data['id'] as String? ?? '';
          final title = row.data['title'] as String? ?? '';
          return SgChatOption(
            id: id,
            title: title.trim().isEmpty ? id : title,
          );
        })
        .where((option) => option.id.isNotEmpty)
        .toList(growable: false);
  }

  /// Saved searches, pinned-to-Today first. SG:MSG-22
  @override
  Future<List<SgSavedSearch>> savedSearches() async {
    final db = await _db();
    final rows = await db
        .customSelect(
          'SELECT id, name, query, filters_json, pinned_to_today, '
          'created_at_ms FROM saved_searches '
          'ORDER BY pinned_to_today DESC, created_at_ms DESC',
        )
        .get();
    return rows
        .map(
          (row) => SgSavedSearch(
            id: row.data['id'] as String? ?? '',
            name: row.data['name'] as String? ?? '',
            query: row.data['query'] as String? ?? '',
            filters: SgSearchFilters.fromJson(
              _decodeFilters(row.data['filters_json'] as String?),
            ),
            pinnedToToday: row.data['pinned_to_today'] == 1,
            createdAtMs: (row.data['created_at_ms'] as int?) ?? 0,
          ),
        )
        .toList(growable: false);
  }

  Object? _decodeFilters(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map ? decoded : null;
    } on Object {
      return null;
    }
  }

  @override
  Future<void> saveSearch(SgSavedSearch search) async {
    final db = await _db();
    await db.customStatement(
      'INSERT OR REPLACE INTO saved_searches '
      '(id, name, query, filters_json, pinned_to_today, created_at_ms) '
      'VALUES (?, ?, ?, ?, ?, ?)',
      <Object?>[
        search.id,
        search.name,
        search.query,
        search.encodeFilters(),
        search.pinnedToToday ? 1 : 0,
        search.createdAtMs,
      ],
    );
  }

  @override
  Future<void> deleteSavedSearch(String id) async {
    final db = await _db();
    await db.customStatement('DELETE FROM saved_searches WHERE id = ?', <Object?>[
      id,
    ]);
  }

  @override
  Future<void> setSavedSearchPinned(
    String id, {
    required bool pinned,
  }) async {
    final db = await _db();
    await db.customStatement(
      'UPDATE saved_searches SET pinned_to_today = ? WHERE id = ?',
      <Object?>[pinned ? 1 : 0, id],
    );
  }

  @override
  Future<void> close() async {}
}
