// SG:MSG-26 MSG-27 MSG-28 MSG-29 EXP-09 EXP-11
// @summary SQLCipher repository for P07B-S05: saved collections with items, order, read-only chat shares and offline export; repeating scheduled messages with skip-next and pause; text stickers and custom reactions with favourites; Nastaliq and shared theme consent settings; shared chat theme proposals and switch off.
// SG:MSG-26 — collections, items, read-only chat share links and offline export.
// SG:MSG-27 — repeating scheduled messages with next times, skip-next and pause.
// SG:MSG-28 — text stickers in 24 styles with favourites.
// SG:MSG-29 — custom reactions with favourites and per-chat allowed sets.
// SG:EXP-09 — Nastaliq style per chat and global setting.
// SG:EXP-11 — shared chat theme proposals, consent and switch off by either side.
// SG:STE-39 — Nastaliq setting stored in setting_overrides (global and chat).
// SG:STE-40 — Shared chat theme consent stored in setting_overrides (global and chat).
import 'dart:convert';
import 'dart:math';
import 'package:drift/drift.dart';

import 'sg_database.dart';
import 'sg_expression.dart';

/// Typed expression errors shown by screens. SG:MSG-26 SG:MSG-28
class SgExpressionException implements Exception {
  const SgExpressionException(this.code);
  final String code;
  @override
  String toString() => 'SgExpressionException($code)';
}

/// Backend for collections, repeating schedules, text stickers, custom
/// reactions, Nastaliq style and shared chat themes. The real code uses
/// [SgExpressionRepository]; tests use in-memory doubles.
abstract interface class SgExpressionBackend {
  Future<List<SgCollection>> listCollections();
  Future<SgCollection> saveCollection({
    String? id,
    required String name,
    required String colorId,
    int? sortOrder,
    required int nowMs,
  });
  Future<void> deleteCollection(String id);
  Future<void> reorderCollections(List<String> ids, {required int nowMs});
  Future<void> addCollectionItem(
    String collectionId,
    String kind,
    String refId, {
    required int nowMs,
  });
  Future<void> removeCollectionItem(
    String collectionId,
    String kind,
    String refId,
  );
  Future<List<SgCollectionItem>> collectionItems(String collectionId);
  Future<SgCollectionShare> shareCollection(
    String collectionId,
    String chatId, {
    required int nowMs,
  });
  Future<void> revokeCollectionShare(String token);
  Future<SgCollectionShare?> resolveCollectionShare(
    String token, {
    required String chatId,
  });
  Future<String> exportCollectionMarkdown(String collectionId);

  Future<List<SgRepeatingSchedule>> listScheduled(String chatId);
  Future<SgRepeatingSchedule> saveRepeating({
    String? id,
    required String chatId,
    required String body,
    required int releaseAtMs,
    required SgRepeatRule rule,
    int? repeatEndAtMs,
    required int nowMs,
  });
  Future<void> skipNext(String id, {required int nowMs});
  Future<void> pauseRepeat(String id, bool paused, {required int nowMs});
  Future<void> deleteScheduled(String id);

  Future<List<SgTextSticker>> listTextStickers();
  Future<SgTextSticker> saveTextSticker({
    String? id,
    required String phrase,
    required String styleId,
    required int nowMs,
  });
  Future<void> setTextStickerFavourite(String id, bool favourite);
  Future<void> deleteTextSticker(String id);
  Future<List<SgCustomReaction>> listCustomReactions();
  Future<SgCustomReaction> addCustomReaction({
    required String emoji,
    String? stickerId,
    required int nowMs,
  });
  Future<void> setCustomReactionFavourite(String id, bool favourite);
  Future<void> deleteCustomReaction(String id);
  Future<List<String>> allowedReactionsForChat(String chatId);
  Future<void> setAllowedReactionsForChat(String chatId, List<String> allowed);

  Future<SgNastaliqStyle> nastaliqStyle(String chatId);
  Future<void> setNastaliqStyle({
    String? chatId,
    required SgNastaliqStyle style,
  });
  Future<SgSharedThemeConsent> sharedThemeConsent(String chatId);
  Future<void> setSharedThemeConsent({
    String? chatId,
    required SgSharedThemeConsent consent,
  });

  Future<SgSharedTheme?> activeSharedTheme(String chatId);
  Future<SgThemeProposal?> latestThemeProposal(String chatId);
  Future<SgThemeProposal> proposeSharedTheme({
    required String chatId,
    required String wallpaper,
    required String accent,
    required String bubbleStyle,
    required int nowMs,
    bool fromOther,
  });
  Future<SgThemeProposal?> decideThemeProposal(
    String proposalId, {
    required bool accept,
    required int nowMs,
  });
  Future<void> switchOffSharedTheme(
    String chatId,
    String actor, {
    required int nowMs,
  });
}

/// Real expression repository over the encrypted database.
/// SG:MSG-26 SG:MSG-27 SG:MSG-28 SG:MSG-29 SG:EXP-09 SG:EXP-11
class SgExpressionRepository implements SgExpressionBackend {
  SgExpressionRepository({
    required this.openDatabase,
    int Function()? clockMs,
    Random? random,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch),
       _random = random ?? Random.secure();

  final Future<SgDatabase> Function() openDatabase;
  final int Function() clockMs;
  final Random _random;
  Future<SgDatabase>? _dbFuture;

  Future<SgDatabase> _db() => _dbFuture ??= openDatabase();

  String _newId(String prefix, int nowMs) =>
      '${prefix}_${nowMs}_${_random.nextInt(1 << 30).toRadixString(36)}';

  Future<String> _option(
    SgDatabase db,
    String scope,
    String targetId,
    String key, {
    required String fallback,
  }) async {
    final map = await db.settingOverridesFor(scope, targetId);
    return map[key] ?? fallback;
  }

  Future<String> _globalOption(
    SgDatabase db,
    String key, {
    required String fallback,
  }) => _option(db, 'global', 'global', key, fallback: fallback);

  Future<void> _saveOption(
    SgDatabase db,
    String scope,
    String targetId,
    String key,
    String value,
  ) => db.saveSettingOverride(
    scope: scope,
    targetId: targetId,
    key: key,
    value: value,
  );

  @override
  Future<List<SgCollection>> listCollections() async {
    final db = await _db();
    final rows =
        await (db.select(db.savedCollections)
              ..orderBy([
                (t) => OrderingTerm.asc(t.sortOrder),
                (t) => OrderingTerm.asc(t.createdAtMs),
              ]))
            .get();
    final items = await db.select(db.collectionItems).get();
    final counts = <String, int>{};
    for (final item in items) {
      counts[item.collectionId] = (counts[item.collectionId] ?? 0) + 1;
    }
    return rows
        .map(
          (row) => SgCollection(
            id: row.id,
            name: row.name,
            colorId: row.color,
            sortOrder: row.sortOrder,
            createdAtMs: row.createdAtMs,
            updatedAtMs: row.updatedAtMs,
            itemCount: counts[row.id] ?? 0,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<SgCollection> saveCollection({
    String? id,
    required String name,
    required String colorId,
    int? sortOrder,
    required int nowMs,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw const SgExpressionException('empty_name');
    final color = sgCollectionColors.contains(colorId)
        ? colorId
        : sgCollectionColors.first;
    final db = await _db();
    final existing = id == null
        ? null
        : await (db.select(
            db.savedCollections,
          )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (existing != null) {
      await (db.update(db.savedCollections)
            ..where((t) => t.id.equals(existing.id)))
          .write(
            SavedCollectionsCompanion(
              name: Value(trimmed),
              color: Value(color),
              updatedAtMs: Value(nowMs),
            ),
          );
      return SgCollection(
        id: existing.id,
        name: trimmed,
        colorId: color,
        sortOrder: existing.sortOrder,
        createdAtMs: existing.createdAtMs,
        updatedAtMs: nowMs,
      );
    }
    final rows = await db.select(db.savedCollections).get();
    final collectionId = id ?? _newId('col', nowMs);
    final order = sortOrder ?? rows.length;
    await db
        .into(db.savedCollections)
        .insert(
          SavedCollectionsCompanion.insert(
            id: collectionId,
            name: trimmed,
            color: color,
            sortOrder: Value(order),
            createdAtMs: nowMs,
            updatedAtMs: nowMs,
          ),
        );
    return SgCollection(
      id: collectionId,
      name: trimmed,
      colorId: color,
      sortOrder: order,
      createdAtMs: nowMs,
      updatedAtMs: nowMs,
    );
  }

  @override
  Future<void> deleteCollection(String id) async {
    final db = await _db();
    await (db.delete(
      db.savedCollections,
    )..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<void> reorderCollections(List<String> ids, {required int nowMs}) async {
    final db = await _db();
    await db.transaction(() async {
      for (var i = 0; i < ids.length; i++) {
        await (db.update(
          db.savedCollections,
        )..where((t) => t.id.equals(ids[i]))).write(
          SavedCollectionsCompanion(sortOrder: Value(i), updatedAtMs: Value(nowMs)),
        );
      }
    });
  }

  @override
  Future<void> addCollectionItem(
    String collectionId,
    String kind,
    String refId, {
    required int nowMs,
  }) async {
    final db = await _db();
    final collection = await (db.select(
      db.savedCollections,
    )..where((t) => t.id.equals(collectionId))).getSingleOrNull();
    if (collection == null) throw const SgExpressionException('collection_not_found');
    if (kind == SgCollectionItemKind.message) {
      final message = await (db.select(
        db.messages,
      )..where((t) => t.id.equals(refId))).getSingleOrNull();
      if (message == null) throw const SgExpressionException('item_not_found');
    } else if (kind == SgCollectionItemKind.savedItem) {
      final item = await (db.select(
        db.savedItems,
      )..where((t) => t.id.equals(refId))).getSingleOrNull();
      if (item == null) throw const SgExpressionException('item_not_found');
    } else {
      throw const SgExpressionException('bad_kind');
    }
    await db
        .into(db.collectionItems)
        .insert(
          CollectionItemsCompanion.insert(
            collectionId: collectionId,
            kind: kind,
            refId: refId,
            addedAtMs: nowMs,
          ),
          mode: InsertMode.insertOrIgnore,
        );
    await (db.update(db.savedCollections)..where((t) => t.id.equals(collectionId)))
        .write(SavedCollectionsCompanion(updatedAtMs: Value(nowMs)));
  }

  @override
  Future<void> removeCollectionItem(
    String collectionId,
    String kind,
    String refId,
  ) async {
    final db = await _db();
    await (db.delete(db.collectionItems)..where(
          (t) =>
              t.collectionId.equals(collectionId) &
              t.kind.equals(kind) &
              t.refId.equals(refId),
        ))
        .go();
  }

  @override
  Future<List<SgCollectionItem>> collectionItems(String collectionId) async {
    final db = await _db();
    final rows =
        await (db.select(db.collectionItems)
              ..where((t) => t.collectionId.equals(collectionId))
              ..orderBy([(t) => OrderingTerm.asc(t.addedAtMs)]))
            .get();
    final result = <SgCollectionItem>[];
    for (final row in rows) {
      var preview = '';
      if (row.kind == SgCollectionItemKind.message) {
        final message = await (db.select(
          db.messages,
        )..where((t) => t.id.equals(row.refId))).getSingleOrNull();
        preview = message?.body ?? '';
      } else {
        final saved = await (db.select(
          db.savedItems,
        )..where((t) => t.id.equals(row.refId))).getSingleOrNull();
        preview = saved?.body ?? saved?.attachmentName ?? '';
      }
      result.add(
        SgCollectionItem(
          collectionId: row.collectionId,
          kind: row.kind,
          refId: row.refId,
          addedAtMs: row.addedAtMs,
          preview: preview,
        ),
      );
    }
    return result;
  }

  @override
  Future<SgCollectionShare> shareCollection(
    String collectionId,
    String chatId, {
    required int nowMs,
  }) async {
    final db = await _db();
    final collection = await (db.select(
      db.savedCollections,
    )..where((t) => t.id.equals(collectionId))).getSingleOrNull();
    if (collection == null) throw const SgExpressionException('collection_not_found');
    final chat = await (db.select(
      db.chats,
    )..where((t) => t.id.equals(chatId))).getSingleOrNull();
    if (chat == null) throw const SgExpressionException('chat_not_found');
    final existing =
        await (db.select(db.collectionShares)..where(
              (t) =>
                  t.collectionId.equals(collectionId) &
                  t.chatId.equals(chatId) &
                  t.revoked.equals(false),
            ))
            .getSingleOrNull();
    if (existing != null) {
      return SgCollectionShare(
        token: existing.token,
        collectionId: existing.collectionId,
        chatId: existing.chatId,
        createdBy: existing.createdBy,
        createdAtMs: existing.createdAtMs,
        revoked: existing.revoked,
      );
    }
    final bytes = Uint8List.fromList(
      List<int>.generate(12, (_) => _random.nextInt(256)),
    );
    final token = base64Url.encode(bytes).replaceAll('=', '');
    await db.into(db.collectionShares).insert(
      CollectionSharesCompanion.insert(
        token: token,
        collectionId: collectionId,
        chatId: chatId,
        createdBy: 'self',
        createdAtMs: nowMs,
      ),
    );
    return SgCollectionShare(
      token: token,
      collectionId: collectionId,
      chatId: chatId,
      createdBy: 'self',
      createdAtMs: nowMs,
      revoked: false,
    );
  }

  @override
  Future<void> revokeCollectionShare(String token) async {
    final db = await _db();
    await (db.update(db.collectionShares)..where((t) => t.token.equals(token)))
        .write(const CollectionSharesCompanion(revoked: Value(true)));
  }

  @override
  Future<SgCollectionShare?> resolveCollectionShare(
    String token, {
    required String chatId,
  }) async {
    if (token.isEmpty) return null;
    final db = await _db();
    final share = await (db.select(
      db.collectionShares,
    )..where((t) => t.token.equals(token))).getSingleOrNull();
    if (share == null || share.revoked || share.chatId != chatId) return null;
    final collection = await (db.select(
      db.savedCollections,
    )..where((t) => t.id.equals(share.collectionId))).getSingleOrNull();
    if (collection == null) return null;
    return SgCollectionShare(
      token: share.token,
      collectionId: share.collectionId,
      chatId: share.chatId,
      createdBy: share.createdBy,
      createdAtMs: share.createdAtMs,
      revoked: share.revoked,
    );
  }

  @override
  Future<String> exportCollectionMarkdown(String collectionId) async {
    final db = await _db();
    final collection = await (db.select(
      db.savedCollections,
    )..where((t) => t.id.equals(collectionId))).getSingleOrNull();
    if (collection == null) throw const SgExpressionException('collection_not_found');
    final items = await collectionItems(collectionId);
    final buffer = StringBuffer()
      ..writeln('# ${collection.name}')
      ..writeln();
    if (items.isEmpty) {
      buffer.writeln('_No items_');
    } else {
      for (final item in items) {
        final line = item.preview.trim().isEmpty ? '(empty)' : item.preview.trim();
        buffer.writeln('- $line');
      }
    }
    return buffer.toString();
  }

  SgRepeatingSchedule _scheduleFromRow(ScheduledMessage row) => SgRepeatingSchedule(
    id: row.id,
    chatId: row.chatId,
    body: row.body,
    releaseAtMs: row.releaseAtMs,
    rule: SgRepeatRuleWire.fromWire(row.repeatRule),
    repeatEndAtMs: row.repeatEndAtMs,
    paused: row.repeatPaused,
    skippedCount: row.repeatSkippedCount,
    state: row.state,
    createdAtMs: row.createdAtMs,
  );

  @override
  Future<List<SgRepeatingSchedule>> listScheduled(String chatId) async {
    final db = await _db();
    final rows =
        await (db.select(db.scheduledMessages)
              ..where((t) => t.chatId.equals(chatId))
              ..orderBy([(t) => OrderingTerm.asc(t.releaseAtMs)]))
            .get();
    return rows.map(_scheduleFromRow).toList(growable: false);
  }

  @override
  Future<SgRepeatingSchedule> saveRepeating({
    String? id,
    required String chatId,
    required String body,
    required int releaseAtMs,
    required SgRepeatRule rule,
    int? repeatEndAtMs,
    required int nowMs,
  }) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) throw const SgExpressionException('empty_body');
    final db = await _db();
    final existing = id == null
        ? null
        : await (db.select(
            db.scheduledMessages,
          )..where((t) => t.id.equals(id))).getSingleOrNull();
    final payload = Uint8List.fromList(utf8.encode(trimmed));
    final end = repeatEndAtMs != null && repeatEndAtMs > 0
        ? repeatEndAtMs
        : null;
    if (existing != null) {
      await (db.update(db.scheduledMessages)
            ..where((t) => t.id.equals(existing.id)))
          .write(
            ScheduledMessagesCompanion(
              body: Value(trimmed),
              payload: Value(payload),
              releaseAtMs: Value(releaseAtMs),
              repeatRule: Value(rule.wireValue),
              repeatEndAtMs: Value(end),
              repeatPaused: const Value(false),
              state: Value('scheduled'),
            ),
          );
      final updated = await (db.select(
        db.scheduledMessages,
      )..where((t) => t.id.equals(existing.id))).getSingle();
      return _scheduleFromRow(updated);
    }
    final scheduleId = id ?? _newId('sched', nowMs);
    await db.into(db.scheduledMessages).insert(
      ScheduledMessagesCompanion.insert(
        id: scheduleId,
        chatId: chatId,
        body: trimmed,
        payload: payload,
        releaseAtMs: releaseAtMs,
        repeatRule: Value(rule.wireValue),
        repeatEndAtMs: Value(end),
        state: 'scheduled',
        createdAtMs: nowMs,
      ),
    );
    final created = await (db.select(
      db.scheduledMessages,
    )..where((t) => t.id.equals(scheduleId))).getSingle();
    return _scheduleFromRow(created);
  }

  @override
  Future<void> skipNext(String id, {required int nowMs}) async {
    final db = await _db();
    final row = await (db.select(
      db.scheduledMessages,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return;
    final rule = SgRepeatRuleWire.fromWire(row.repeatRule);
    if (rule == SgRepeatRule.none) return;
    var next = sgNextOccurrenceMs(row.releaseAtMs, rule);
    while (next <= nowMs) {
      next = sgNextOccurrenceMs(next, rule);
    }
    final end = row.repeatEndAtMs;
    final done = end != null && end > 0 && next > end;
    await (db.update(db.scheduledMessages)..where((t) => t.id.equals(id))).write(
      ScheduledMessagesCompanion(
        releaseAtMs: Value(done ? row.releaseAtMs : next),
        repeatSkippedCount: Value(row.repeatSkippedCount + 1),
        state: Value(done ? 'completed' : row.state),
      ),
    );
  }

  @override
  Future<void> pauseRepeat(String id, bool paused, {required int nowMs}) async {
    final db = await _db();
    final row = await (db.select(
      db.scheduledMessages,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return;
    await (db.update(db.scheduledMessages)..where((t) => t.id.equals(id))).write(
      ScheduledMessagesCompanion(
        repeatPaused: Value(paused),
        state: Value(
          paused ? 'paused' : (row.state == 'paused' ? 'scheduled' : row.state),
        ),
      ),
    );
  }

  @override
  Future<void> deleteScheduled(String id) async {
    final db = await _db();
    await (db.delete(db.scheduledMessages)..where((t) => t.id.equals(id))).go();
  }

  SgTextSticker _stickerFromRow(TextSticker row) => SgTextSticker(
    id: row.id,
    phrase: row.phrase,
    styleId: row.style,
    favourite: row.favourite,
    createdAtMs: row.createdAtMs,
  );

  @override
  Future<List<SgTextSticker>> listTextStickers() async {
    final db = await _db();
    final rows =
        await (db.select(db.textStickers)
              ..orderBy([
                (t) => OrderingTerm.desc(t.favourite),
                (t) => OrderingTerm.desc(t.createdAtMs),
              ]))
            .get();
    return rows.map(_stickerFromRow).toList(growable: false);
  }

  @override
  Future<SgTextSticker> saveTextSticker({
    String? id,
    required String phrase,
    required String styleId,
    required int nowMs,
  }) async {
    final trimmed = phrase.trim();
    if (trimmed.isEmpty) throw const SgExpressionException('empty_phrase');
    final style = sgTextStickerStyleById(styleId).id;
    final db = await _db();
    final existing = id == null
        ? null
        : await (db.select(
            db.textStickers,
          )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (existing != null) {
      await (db.update(db.textStickers)..where((t) => t.id.equals(existing.id)))
          .write(
            TextStickersCompanion(
              phrase: Value(trimmed),
              style: Value(style),
            ),
          );
      final updated = await (db.select(
        db.textStickers,
      )..where((t) => t.id.equals(existing.id))).getSingle();
      return _stickerFromRow(updated);
    }
    final newId = id ?? _newId('tstk', nowMs);
    await db.into(db.textStickers).insert(
      TextStickersCompanion.insert(
        id: newId,
        phrase: trimmed,
        style: style,
        createdAtMs: nowMs,
      ),
    );
    final created = await (db.select(
      db.textStickers,
    )..where((t) => t.id.equals(newId))).getSingle();
    return _stickerFromRow(created);
  }

  @override
  Future<void> setTextStickerFavourite(String id, bool favourite) async {
    final db = await _db();
    await (db.update(db.textStickers)..where((t) => t.id.equals(id)))
        .write(TextStickersCompanion(favourite: Value(favourite)));
  }

  @override
  Future<void> deleteTextSticker(String id) async {
    final db = await _db();
    await (db.delete(db.textStickers)..where((t) => t.id.equals(id))).go();
  }

  SgCustomReaction _reactionFromRow(CustomReaction row) => SgCustomReaction(
    id: row.id,
    emoji: row.emoji,
    stickerId: row.stickerId,
    favourite: row.favourite,
    createdAtMs: row.createdAtMs,
  );

  @override
  Future<List<SgCustomReaction>> listCustomReactions() async {
    final db = await _db();
    final rows =
        await (db.select(db.customReactions)
              ..orderBy([
                (t) => OrderingTerm.desc(t.favourite),
                (t) => OrderingTerm.desc(t.createdAtMs),
              ]))
            .get();
    return rows.map(_reactionFromRow).toList(growable: false);
  }

  @override
  Future<SgCustomReaction> addCustomReaction({
    required String emoji,
    String? stickerId,
    required int nowMs,
  }) async {
    final cleanEmoji = emoji.trim();
    final cleanSticker = stickerId?.trim();
    final hasSticker = cleanSticker != null && cleanSticker.isNotEmpty;
    if (cleanEmoji.isEmpty && !hasSticker) {
      throw const SgExpressionException('empty_reaction');
    }
    final db = await _db();
    final existing =
        await (db.select(db.customReactions)..where(
              (t) =>
                  t.emoji.equals(cleanEmoji) &
                  (hasSticker
                      ? t.stickerId.equals(cleanSticker)
                      : t.stickerId.isNull()),
            ))
            .getSingleOrNull();
    if (existing != null) return _reactionFromRow(existing);
    final id = _newId('creact', nowMs);
    await db.into(db.customReactions).insert(
      CustomReactionsCompanion.insert(
        id: id,
        emoji: cleanEmoji,
        stickerId: Value(hasSticker ? cleanSticker : null),
        createdAtMs: nowMs,
      ),
    );
    final created = await (db.select(
      db.customReactions,
    )..where((t) => t.id.equals(id))).getSingle();
    return _reactionFromRow(created);
  }

  @override
  Future<void> setCustomReactionFavourite(String id, bool favourite) async {
    final db = await _db();
    await (db.update(db.customReactions)..where((t) => t.id.equals(id)))
        .write(CustomReactionsCompanion(favourite: Value(favourite)));
  }

  @override
  Future<void> deleteCustomReaction(String id) async {
    final db = await _db();
    await (db.delete(db.customReactions)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<List<String>> allowedReactionsForChat(String chatId) async {
    final db = await _db();
    final raw = await _option(
      db,
      'chat',
      chatId,
      '${SgCustomReactionsSetting.allowedKeyPrefix}$chatId',
      fallback: '',
    );
    if (raw.trim().isEmpty) return const <String>[];
    return raw
        .split(',')
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList(growable: false);
  }

  @override
  Future<void> setAllowedReactionsForChat(
    String chatId,
    List<String> allowed,
  ) async {
    final db = await _db();
    final joined = allowed
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toSet()
        .join(',');
    await _saveOption(
      db,
      'chat',
      chatId,
      '${SgCustomReactionsSetting.allowedKeyPrefix}$chatId',
      joined,
    );
  }

  @override
  Future<SgNastaliqStyle> nastaliqStyle(String chatId) async {
    final db = await _db();
    final chat = await _option(
      db,
      'chat',
      chatId,
      SgNastaliqSetting.key,
      fallback: '',
    );
    if (chat.isNotEmpty) return SgNastaliqStyleWire.fromWire(chat);
    final global = await _globalOption(
      db,
      SgNastaliqSetting.key,
      fallback: SgNastaliqSetting.defaultValue.wireValue,
    );
    return SgNastaliqStyleWire.fromWire(global);
  }

  @override
  Future<void> setNastaliqStyle({
    String? chatId,
    required SgNastaliqStyle style,
  }) async {
    final db = await _db();
    if (chatId == null) {
      await _saveOption(db, 'global', 'global', SgNastaliqSetting.key, style.wireValue);
    } else {
      await _saveOption(db, 'chat', chatId, SgNastaliqSetting.key, style.wireValue);
    }
  }

  @override
  Future<SgSharedThemeConsent> sharedThemeConsent(String chatId) async {
    final db = await _db();
    final chat = await _option(
      db,
      'chat',
      chatId,
      SgSharedThemeSetting.key,
      fallback: '',
    );
    if (chat.isNotEmpty) return SgSharedThemeConsentWire.fromWire(chat);
    final global = await _globalOption(
      db,
      SgSharedThemeSetting.key,
      fallback: SgSharedThemeSetting.defaultValue.wireValue,
    );
    return SgSharedThemeConsentWire.fromWire(global);
  }

  @override
  Future<void> setSharedThemeConsent({
    String? chatId,
    required SgSharedThemeConsent consent,
  }) async {
    final db = await _db();
    if (chatId == null) {
      await _saveOption(
        db,
        'global',
        'global',
        SgSharedThemeSetting.key,
        consent.wireValue,
      );
    } else {
      await _saveOption(
        db,
        'chat',
        chatId,
        SgSharedThemeSetting.key,
        consent.wireValue,
      );
    }
  }

  SgSharedTheme _themeFromRow(ChatTheme row) => SgSharedTheme(
    chatId: row.chatId,
    wallpaper: row.wallpaper,
    accent: row.accent,
    bubbleStyle: row.bubbleStyle,
    agreedBy: row.agreedBy,
    updatedAtMs: row.updatedAtMs,
  );

  SgThemeProposal _proposalFromRow(SharedThemeProposal row) =>
      SgThemeProposal.fromValues(
        id: row.id,
        chatId: row.chatId,
        wallpaper: row.wallpaper,
        accent: row.accent,
        bubbleStyle: row.bubbleStyle,
        proposedBy: row.proposedBy,
        state: row.state,
        createdAtMs: row.createdAtMs,
        decidedAtMs: row.decidedAtMs,
      );

  @override
  Future<SgSharedTheme?> activeSharedTheme(String chatId) async {
    final db = await _db();
    final row = await (db.select(
      db.chatThemes,
    )..where((t) => t.chatId.equals(chatId))).getSingleOrNull();
    return row == null ? null : _themeFromRow(row);
  }

  @override
  Future<SgThemeProposal?> latestThemeProposal(String chatId) async {
    final db = await _db();
    final row =
        await (db.select(db.sharedThemeProposals)
              ..where((t) => t.chatId.equals(chatId))
              ..orderBy([(t) => OrderingTerm.desc(t.createdAtMs)])
              ..limit(1))
            .getSingleOrNull();
    return row == null ? null : _proposalFromRow(row);
  }

  Future<bool> _isContact(SgDatabase db, String chatId) async {
    final contact = await (db.select(
      db.contacts,
    )..where((t) => t.username.equals(chatId))).getSingleOrNull();
    return contact != null;
  }

  Future<void> _acceptProposal(
    SgDatabase db,
    SharedThemeProposal proposal,
    int nowMs,
  ) async {
    await (db.update(db.sharedThemeProposals)
          ..where((t) => t.id.equals(proposal.id)))
        .write(
          SharedThemeProposalsCompanion(
            state: const Value('accepted'),
            decidedAtMs: Value(nowMs),
          ),
        );
    await db.into(db.chatThemes).insertOnConflictUpdate(
      ChatThemesCompanion.insert(
        chatId: proposal.chatId,
        wallpaper: proposal.wallpaper,
        accent: proposal.accent,
        bubbleStyle: proposal.bubbleStyle,
        agreedBy: 'both',
        updatedAtMs: nowMs,
      ),
    );
  }

  @override
  Future<SgThemeProposal> proposeSharedTheme({
    required String chatId,
    required String wallpaper,
    required String accent,
    required String bubbleStyle,
    required int nowMs,
    bool fromOther = false,
  }) async {
    final db = await _db();
    final consent = await sharedThemeConsent(chatId);
    final id = _newId('theme', nowMs);
    final proposal = SharedThemeProposalsCompanion.insert(
      id: id,
      chatId: chatId,
      wallpaper: wallpaper,
      accent: accent,
      bubbleStyle: bubbleStyle,
      proposedBy: fromOther ? 'other' : 'self',
      state: 'pending',
      createdAtMs: nowMs,
    );
    await db.into(db.sharedThemeProposals).insert(proposal);
    if (consent == SgSharedThemeConsent.off) {
      // The recipient turned shared theme proposals off: decline at once.
      await (db.update(db.sharedThemeProposals)..where((t) => t.id.equals(id)))
          .write(
            SharedThemeProposalsCompanion(
              state: const Value('declined'),
              decidedAtMs: Value(nowMs),
            ),
          );
    } else if (consent == SgSharedThemeConsent.autoAcceptContacts &&
        await _isContact(db, chatId)) {
      await _acceptProposal(db, await _proposalRow(db, id), nowMs);
    }
    return _proposalFromRow(await _proposalRow(db, id));
  }

  Future<SharedThemeProposal> _proposalRow(SgDatabase db, String id) =>
      (db.select(db.sharedThemeProposals)..where((t) => t.id.equals(id)))
          .getSingle();

  @override
  Future<SgThemeProposal?> decideThemeProposal(
    String proposalId, {
    required bool accept,
    required int nowMs,
  }) async {
    final db = await _db();
    final row = await (db.select(
      db.sharedThemeProposals,
    )..where((t) => t.id.equals(proposalId))).getSingleOrNull();
    if (row == null) return null;
    if (row.state != 'pending') return _proposalFromRow(row);
    if (accept) {
      await _acceptProposal(db, row, nowMs);
    } else {
      await (db.update(db.sharedThemeProposals)
            ..where((t) => t.id.equals(proposalId)))
          .write(
            SharedThemeProposalsCompanion(
              state: const Value('declined'),
              decidedAtMs: Value(nowMs),
            ),
          );
    }
    return _proposalFromRow(await _proposalRow(db, proposalId));
  }

  @override
  Future<void> switchOffSharedTheme(
    String chatId,
    String actor, {
    required int nowMs,
  }) async {
    final db = await _db();
    await db.transaction(() async {
      await (db.delete(db.chatThemes)..where((t) => t.chatId.equals(chatId)))
          .go();
      await (db.update(db.sharedThemeProposals)
            ..where(
              (t) => t.chatId.equals(chatId) & t.state.equals('pending'),
            ))
          .write(
            SharedThemeProposalsCompanion(
              state: const Value('declined'),
              decidedAtMs: Value(nowMs),
            ),
          );
    });
  }
}
