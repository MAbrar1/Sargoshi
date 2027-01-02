// @summary Expressions repository over the encrypted database: saved collections with share links and offline export, repeating schedules with due dispatch, text stickers, custom reactions and allowed sets, Nastaliq style and shared chat theme consent.
// SG:MSG-26 — collections with colours, drag order, shared read-only links posted to a chat and offline JSON export.
// SG:MSG-27 — repeating schedules with next times, skip-next, pause/resume, end date and due dispatch.
// SG:MSG-28 — text stickers saved with favourites.
// SG:MSG-29 — custom reaction favourites and per-chat allowed sets.
// SG:EXP-09 — global and per-chat Nastaliq message style override.
// SG:EXP-11 — shared theme proposals with Ask/Auto-accept from contacts/Off consent, accept, decline and switch off by either side.
// SG:STE-19 SG:STE-20 SG:STE-21 SG:STE-39 SG:STE-40 — setting metadata and stored defaults.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';

import 'sg_conversation_signals.dart';
import 'sg_database.dart';
import 'sg_expressions.dart';
import 'sg_messaging_models.dart';
import 'sg_wallpapers.dart';

/// Scope key of global expression settings stored in setting_overrides.
const String sgExpressionsGlobalScope = 'global';
const String sgExpressionsGlobalTarget = 'default';

/// Namespace for global overrides resolved before chat overrides.
Future<String?> _resolveGlobalAware({
  required SgDatabase db,
  required String key,
  String? chatId,
}) async {
  if (chatId != null && chatId.isNotEmpty) {
    final chat = await db.settingOverridesFor(sgOverrideScopeChat, chatId);
    final raw = chat[key];
    if (raw != null) return raw;
  }
  final global = await db.settingOverridesFor(
    sgExpressionsGlobalScope,
    sgExpressionsGlobalTarget,
  );
  return global[key];
}

Future<void> _saveGlobalAware({
  required SgDatabase db,
  required String key,
  String? chatId,
  required String? value,
}) async {
  final scope = chatId == null || chatId.isEmpty
      ? sgExpressionsGlobalScope
      : sgOverrideScopeChat;
  final target = chatId == null || chatId.isEmpty
      ? sgExpressionsGlobalTarget
      : chatId;
  if (value == null) {
    await db.clearSettingOverride(scope: scope, targetId: target, key: key);
  } else {
    await db.saveSettingOverride(
      scope: scope,
      targetId: target,
      key: key,
      value: value,
    );
  }
}

/// Repeating schedule dispatch callback used when a repeat is due. SG:MSG-27
typedef SgRepeatSender =
    Future<void> Function({
      required String chatId,
      required String body,
      required int releaseAtMs,
      required int tzOffsetMin,
    });

/// Expressions backend used by the screens and the chat controller.
/// SG:MSG-26 SG:MSG-27 SG:MSG-28 SG:MSG-29 SG:EXP-09 SG:EXP-11
abstract interface class SgExpressionsBackend {
  Future<List<SgCollection>> loadCollections();
  Future<SgCollection> createCollection({
    required String name,
    required String colorId,
    required int nowMs,
  });
  Future<void> updateCollection(
    String id, {
    String? name,
    String? colorId,
    required int nowMs,
  });
  Future<void> deleteCollection(String id);
  Future<void> setCollectionItems(
    String collectionId,
    List<SgCollectionItemRef> items, {
    required int nowMs,
  });
  Future<void> reorderCollections(List<String> orderedIds);
  Future<List<SgCollectionCandidate>> loadCollectionCandidates();
  Future<String> shareCollection(
    String collectionId,
    String chatId, {
    required int nowMs,
  });
  Future<SgCollection?> resolveSharedCollection(String token);
  Future<String> exportCollection(String collectionId);
  Future<String> writeCollectionExport(String collectionId);

  Future<List<SgRepeatingSchedule>> loadRepeating(String chatId);
  Future<SgRepeatingSchedule> saveRepeating({
    String? id,
    required String chatId,
    required String body,
    required SgRepeatFrequency frequency,
    required int hour,
    required int minute,
    int? weekday,
    int? dayOfMonth,
    int? endAtMs,
    required int tzOffsetMin,
    required int nowMs,
  });
  Future<SgRepeatingSchedule?> setRepeatingPaused(
    String id,
    bool paused, {
    required int nowMs,
  });
  Future<SgRepeatingSchedule?> skipRepeatingNext(
    String id, {
    required int nowMs,
  });
  Future<void> deleteRepeating(String id);
  Future<List<String>> runDueRepeats({required int nowMs});

  Future<List<SgTextSticker>> loadTextStickers();
  Future<SgTextSticker> saveTextSticker({
    String? id,
    required String phrase,
    required String styleId,
    bool favourite = false,
    required int nowMs,
  });
  Future<void> setTextStickerFavourite(
    String id,
    bool favourite, {
    required int nowMs,
  });
  Future<void> deleteTextSticker(String id);

  Future<List<String>> loadReactionFavourites();
  Future<void> saveReactionFavourites(
    List<String> reactions, {
    required int nowMs,
  });
  Future<List<String>?> loadAllowedReactions(String chatId);
  Future<void> saveAllowedReactions(String chatId, List<String>? reactions);

  Future<SgNastaliqStyle> nastaliqStyleFor(String chatId);
  Future<void> saveNastaliqStyle({
    String? chatId,
    required SgNastaliqStyle style,
  });

  Future<String> sharedThemeModeFor(String chatId);
  Future<void> saveSharedThemeMode({
    String? chatId,
    required String mode,
  });
  Future<List<SgSharedThemeProposal>> loadThemeProposals(String chatId);
  Future<SgSharedThemeProposal?> activeSharedTheme(String chatId);
  Future<SgSharedThemeProposal?> proposeSharedTheme({
    required String chatId,
    required String wallpaperId,
    required String accentId,
    required SgChatBubbleStyle bubbleStyle,
    bool fromOther = false,
    required int nowMs,
  });
  Future<SgSharedThemeProposal?> decideSharedTheme(
    String proposalId, {
    required bool accept,
    String decider = 'other',
    required int nowMs,
  });
  Future<void> switchOffSharedTheme(
    String chatId, {
    String? by,
    required int nowMs,
  });
  Future<SgChatAppearance> loadAppearance(String chatId);
}

/// Reference to one collection item when the UI edits a collection.
/// SG:MSG-26
class SgCollectionItemRef {
  const SgCollectionItemRef(this.kind, this.itemId);
  final String kind;
  final String itemId;

  @override
  bool operator ==(Object other) =>
      other is SgCollectionItemRef &&
      other.kind == kind &&
      other.itemId == itemId;

  @override
  int get hashCode => Object.hash(kind, itemId);
}

/// One starred message or saved item that can be added to a collection.
/// SG:MSG-26
class SgCollectionCandidate {
  const SgCollectionCandidate({
    required this.kind,
    required this.itemId,
    required this.preview,
  });

  final String kind;
  final String itemId;
  final String preview;
}

/// Collections could not be shared because they have no items. SG:MSG-26
class SgEmptyCollectionError implements Exception {
  const SgEmptyCollectionError();
}

/// Shared theme is switched off for this chat or globally. SG:EXP-11
class SgSharedThemeOffError implements Exception {
  const SgSharedThemeOffError();
}

/// The decider proposed the theme, so they cannot also decide it. SG:EXP-11
class SgThemeNotDeciderError implements Exception {
  const SgThemeNotDeciderError();
}

/// Default export folder for collections under the app support directory.
Directory sgExpressionExportDirectory(String supportDirectoryPath) =>
    Directory('$supportDirectoryPath${Platform.pathSeparator}exports');

class SgExpressionsRepository implements SgExpressionsBackend {
  SgExpressionsRepository({
    required this.openDatabase,
    this.exportDirectory,
    this.repeatSender,
    this.clockMs,
  });

  final Future<SgDatabase> Function() openDatabase;
  final Future<Directory> Function()? exportDirectory;
  final SgRepeatSender? repeatSender;
  final int Function()? clockMs;

  Future<SgDatabase> _db() => openDatabase();

  String _id(String prefix) {
    final random = Random.secure();
    final bytes = List<int>.generate(9, (_) => random.nextInt(256));
    return '${prefix}_${base64Url.encode(bytes).replaceAll('=', '')}';
  }

  @override
  Future<List<SgCollection>> loadCollections() async {
    final db = await _db();
    final rows =
        await (db.select(db.savedCollections)..orderBy([
              (t) => OrderingTerm.asc(t.sortOrder),
              (t) => OrderingTerm.asc(t.createdAtMs),
            ]))
            .get();
    return _collectionsWithItems(db, rows);
  }

  Future<List<SgCollection>> _collectionsWithItems(
    SgDatabase db,
    List<SavedCollection> rows,
  ) async {
    if (rows.isEmpty) return const <SgCollection>[];
    final itemRows =
        await (db.select(db.collectionItems)..orderBy([
              (t) => OrderingTerm.asc(t.sortOrder),
              (t) => OrderingTerm.asc(t.addedAtMs),
            ]))
            .get();
    final messageIds = <String>{
      for (final item in itemRows)
        if (item.itemKind == sgCollectionItemMessage) item.itemId,
    }.toList(growable: false);
    final savedIds = <String>{
      for (final item in itemRows)
        if (item.itemKind == sgCollectionItemSaved) item.itemId,
    }.toList(growable: false);
    final previews = <String, String>{};
    if (messageIds.isNotEmpty) {
      final messages = await (db.select(
        db.messages,
      )..where((t) => t.id.isIn(messageIds))).get();
      for (final row in messages) {
        if (row.hidden) continue;
        previews['m:${row.id}'] = _previewOf(row.body);
      }
    }
    if (savedIds.isNotEmpty) {
      final saved = await (db.select(
        db.savedItems,
      )..where((t) => t.id.isIn(savedIds))).get();
      for (final row in saved) {
        previews['s:${row.id}'] = _previewOf(row.body);
      }
    }
    final byCollection = <String, List<CollectionItem>>{};
    for (final item in itemRows) {
      byCollection.putIfAbsent(item.collectionId, () => <CollectionItem>[])
          .add(item);
    }
    return <SgCollection>[
      for (final row in rows)
        SgCollection(
          id: row.id,
          name: row.name,
          colorId: sgCollectionColorOr(row.colorId),
          sortOrder: row.sortOrder,
          createdAtMs: row.createdAtMs,
          updatedAtMs: row.updatedAtMs,
          shareToken: row.shareToken,
          sharedChatId: row.sharedChatId,
          items: <SgCollectionItem>[
            for (final item in byCollection[row.id] ?? const <CollectionItem>[])
              SgCollectionItem(
                collectionId: item.collectionId,
                kind: item.itemKind,
                itemId: item.itemId,
                sortOrder: item.sortOrder,
                addedAtMs: item.addedAtMs,
                preview:
                    previews[
                        '${item.itemKind == sgCollectionItemMessage ? 'm' : 's'}:${item.itemId}'] ??
                    '',
              ),
          ],
        ),
    ];
  }

  String _previewOf(String body) {
    final flat = body.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (flat.length <= 80) return flat;
    return '${flat.substring(0, 80)}…';
  }

  String _validName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(name, 'name', 'empty');
    if (trimmed.length > 60) throw ArgumentError.value(name, 'name', 'long');
    return trimmed;
  }

  @override
  Future<SgCollection> createCollection({
    required String name,
    required String colorId,
    required int nowMs,
  }) async {
    final db = await _db();
    final validName = _validName(name);
    final existing = await (db.select(db.savedCollections)).get();
    var nextOrder = 0;
    for (final row in existing) {
      if (row.sortOrder >= nextOrder) nextOrder = row.sortOrder + 1;
    }
    final id = _id('col');
    await db
        .into(db.savedCollections)
        .insert(
          SavedCollectionsCompanion.insert(
            id: id,
            name: validName,
            colorId: Value(sgCollectionColorOr(colorId)),
            sortOrder: Value(nextOrder),
            createdAtMs: nowMs,
            updatedAtMs: nowMs,
          ),
        );
    return SgCollection(
      id: id,
      name: validName,
      colorId: sgCollectionColorOr(colorId),
      sortOrder: nextOrder,
      createdAtMs: nowMs,
      updatedAtMs: nowMs,
    );
  }

  @override
  Future<void> updateCollection(
    String id, {
    String? name,
    String? colorId,
    required int nowMs,
  }) async {
    final db = await _db();
    final row = await (db.select(
      db.savedCollections,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return;
    await (db.update(db.savedCollections)..where((t) => t.id.equals(id))).write(
      SavedCollectionsCompanion(
        name: name == null ? const Value.absent() : Value(_validName(name)),
        colorId: colorId == null
            ? const Value.absent()
            : Value(sgCollectionColorOr(colorId)),
        updatedAtMs: Value(nowMs),
      ),
    );
  }

  @override
  Future<void> deleteCollection(String id) async {
    final db = await _db();
    await (db.delete(db.savedCollections)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<void> setCollectionItems(
    String collectionId,
    List<SgCollectionItemRef> items, {
    required int nowMs,
  }) async {
    final db = await _db();
    final collection = await (db.select(
      db.savedCollections,
    )..where((t) => t.id.equals(collectionId))).getSingleOrNull();
    if (collection == null) return;
    final unique = <SgCollectionItemRef>[];
    for (final item in items) {
      if (unique.contains(item)) continue;
      if (item.kind == sgCollectionItemMessage) {
        final star = await (db.select(
          db.messageStars,
        )..where((t) => t.messageId.equals(item.itemId))).getSingleOrNull();
        if (star == null) throw ArgumentError.value(item.itemId, 'itemId');
      } else if (item.kind == sgCollectionItemSaved) {
        final saved = await (db.select(
          db.savedItems,
        )..where((t) => t.id.equals(item.itemId))).getSingleOrNull();
        if (saved == null) throw ArgumentError.value(item.itemId, 'itemId');
      } else {
        throw ArgumentError.value(item.kind, 'kind');
      }
      unique.add(item);
    }
    await db.transaction(() async {
      await (db.delete(
        db.collectionItems,
      )..where((t) => t.collectionId.equals(collectionId))).go();
      for (var index = 0; index < unique.length; index++) {
        final item = unique[index];
        await db
            .into(db.collectionItems)
            .insert(
              CollectionItemsCompanion.insert(
                collectionId: collectionId,
                itemKind: item.kind,
                itemId: item.itemId,
                sortOrder: Value(index),
                addedAtMs: nowMs,
              ),
            );
      }
      await (db.update(
        db.savedCollections,
      )..where((t) => t.id.equals(collectionId))).write(
        SavedCollectionsCompanion(updatedAtMs: Value(nowMs)),
      );
    });
  }

  @override
  Future<void> reorderCollections(List<String> orderedIds) async {
    final db = await _db();
    await db.transaction(() async {
      for (var index = 0; index < orderedIds.length; index++) {
        await (db.update(
          db.savedCollections,
        )..where((t) => t.id.equals(orderedIds[index]))).write(
          SavedCollectionsCompanion(sortOrder: Value(index)),
        );
      }
    });
  }

  @override
  Future<List<SgCollectionCandidate>> loadCollectionCandidates() async {
    final db = await _db();
    final stars = await (db.select(db.messageStars)..orderBy([
          (t) => OrderingTerm.desc(t.starredAtMs),
        ])).get();
    final saved = await (db.select(db.savedItems)..orderBy([
          (t) => OrderingTerm.desc(t.createdAtMs),
        ])).get();
    final starIds = stars.map((row) => row.messageId).toList(growable: false);
    final messagesById = <String, Message>{};
    if (starIds.isNotEmpty) {
      final messages = await (db.select(
        db.messages,
      )..where((t) => t.id.isIn(starIds))).get();
      for (final row in messages) {
        messagesById[row.id] = row;
      }
    }
    return <SgCollectionCandidate>[
      for (final star in stars)
        if (messagesById[star.messageId] case final message?
            when !message.hidden && message.body.trim().isNotEmpty)
          SgCollectionCandidate(
            kind: sgCollectionItemMessage,
            itemId: star.messageId,
            preview: _previewOf(message.body),
          ),
      for (final item in saved)
        SgCollectionCandidate(
          kind: sgCollectionItemSaved,
          itemId: item.id,
          preview: _previewOf(
            item.body.isEmpty ? (item.attachmentName ?? '') : item.body,
          ),
        ),
    ];
  }

  @override
  Future<String> shareCollection(
    String collectionId,
    String chatId, {
    required int nowMs,
  }) async {
    final db = await _db();
    final collections = await loadCollections();
    final collection = collections
        .where((item) => item.id == collectionId)
        .firstOrNull;
    if (collection == null) throw StateError('Collection not found');
    if (collection.items.isEmpty) throw const SgEmptyCollectionError();
    var token = collection.shareToken;
    if (token == null || token.isEmpty) {
      final random = Random.secure();
      final bytes = List<int>.generate(18, (_) => random.nextInt(256));
      token = base64Url.encode(bytes).replaceAll('=', '');
      await (db.update(
        db.savedCollections,
      )..where((t) => t.id.equals(collectionId))).write(
        SavedCollectionsCompanion(
          shareToken: Value(token),
          updatedAtMs: Value(nowMs),
        ),
      );
    }
    await (db.update(db.savedCollections)..where((t) => t.id.equals(collectionId)))
        .write(SavedCollectionsCompanion(sharedChatId: Value(chatId)));
    final url = '$sgCollectionShareBaseUrl$token';
    final messageId = _id('msg');
    final message = SgStoredMessage(
      id: messageId,
      chatId: chatId,
      direction: SgMessageDirection.outgoing,
      kind: SgMessageKind.text,
      body: url,
      state: SgMessageState.pending,
      createdAtMs: nowMs,
    );
    await db.transaction(() async {
      await db
          .into(db.chats)
          .insert(
            ChatsCompanion.insert(
              id: chatId,
              createdAt: nowMs,
              updatedAt: nowMs,
            ),
            mode: InsertMode.insertOrIgnore,
          );
      await db
          .into(db.messages)
          .insert(
            MessagesCompanion.insert(
              id: messageId,
              chatId: chatId,
              payload: message.toWireBytes(),
              state: 'pending',
              createdAt: nowMs,
              direction: const Value('out'),
              kind: const Value('text'),
              body: Value(url),
              actor: const Value('self'),
            ),
            mode: InsertMode.insertOrIgnore,
          );
      final existingOutbox = await (db.select(
        db.outboxEntries,
      )..where((t) => t.chatId.equals(chatId))).get();
      var sortOrder = 0;
      for (final entry in existingOutbox) {
        if (entry.sortOrder >= sortOrder) sortOrder = entry.sortOrder + 1;
      }
      await db
          .into(db.outboxEntries)
          .insert(
            OutboxEntriesCompanion.insert(
              messageId: messageId,
              chatId: chatId,
              payload: message.toWireBytes(),
              nextAttemptAt: nowMs,
              createdAt: nowMs,
              sortOrder: Value(sortOrder),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    });
    return url;
  }

  @override
  Future<SgCollection?> resolveSharedCollection(String token) async {
    if (token.isEmpty) return null;
    final db = await _db();
    final row = await (db.select(
      db.savedCollections,
    )..where((t) => t.shareToken.equals(token))).getSingleOrNull();
    if (row == null) return null;
    final collections = await _collectionsWithItems(db, <SavedCollection>[row]);
    return collections.isEmpty ? null : collections.first;
  }

  @override
  Future<String> exportCollection(String collectionId) async {
    final collections = await loadCollections();
    final collection = collections
        .where((item) => item.id == collectionId)
        .firstOrNull;
    if (collection == null) throw StateError('Collection not found');
    return const JsonEncoder.withIndent('  ').convert(
      sgCollectionExportJson(collection),
    );
  }

  @override
  Future<String> writeCollectionExport(String collectionId) async {
    final directory = await exportDirectory?.call();
    if (directory == null) throw StateError('No export directory');
    final json = await exportCollection(collectionId);
    final safeId = collectionId.replaceAll(RegExp(r'[^A-Za-z0-9_]'), '_');
    final file = File(
      '${directory.path}${Platform.pathSeparator}sargoshi_collection_$safeId.json',
    );
    await directory.create(recursive: true);
    await file.writeAsString(json, flush: true);
    return file.path;
  }

  @override
  Future<List<SgRepeatingSchedule>> loadRepeating(String chatId) async {
    final db = await _db();
    final rows =
        await (db.select(db.repeatingSchedules)
              ..where((t) => t.chatId.equals(chatId))
              ..orderBy([
                (t) => OrderingTerm.asc(t.nextAtMs),
                (t) => OrderingTerm.asc(t.createdAtMs),
              ]))
            .get();
    return rows.map(_repeatingFromRow).toList(growable: false);
  }

  SgRepeatingSchedule _repeatingFromRow(RepeatingSchedule row) =>
      SgRepeatingSchedule(
        id: row.id,
        chatId: row.chatId,
        body: row.body,
        frequency: sgRepeatFrequencyFromWire(row.frequency),
        hour: row.hour,
        minute: row.minute,
        weekday: row.weekday,
        dayOfMonth: row.dayOfMonth,
        startAtMs: row.startAtMs,
        nextAtMs: row.nextAtMs,
        endAtMs: row.endAtMs,
        tzOffsetMin: row.tzOffsetMin,
        paused: row.paused,
        createdAtMs: row.createdAtMs,
        updatedAtMs: row.updatedAtMs,
      );

  @override
  Future<SgRepeatingSchedule> saveRepeating({
    String? id,
    required String chatId,
    required String body,
    required SgRepeatFrequency frequency,
    required int hour,
    required int minute,
    int? weekday,
    int? dayOfMonth,
    int? endAtMs,
    required int tzOffsetMin,
    required int nowMs,
  }) async {
    final db = await _db();
    final trimmed = body.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(body, 'body', 'empty');
    if (hour < 0 || hour > 23) throw ArgumentError.value(hour, 'hour');
    if (minute < 0 || minute > 59) throw ArgumentError.value(minute, 'minute');
    if (frequency == SgRepeatFrequency.weekly &&
        (weekday == null || weekday < 1 || weekday > 7)) {
      throw ArgumentError.value(weekday, 'weekday');
    }
    if (frequency == SgRepeatFrequency.monthly &&
        (dayOfMonth == null || dayOfMonth < 1 || dayOfMonth > 31)) {
      throw ArgumentError.value(dayOfMonth, 'dayOfMonth');
    }
    if (endAtMs != null && endAtMs <= nowMs) {
      throw ArgumentError.value(endAtMs, 'endAtMs');
    }
    final wallNow = DateTime.fromMillisecondsSinceEpoch(
      nowMs + tzOffsetMin * 60000,
      isUtc: true,
    );
    final startLocal = DateTime(
      wallNow.year,
      wallNow.month,
      wallNow.day,
      wallNow.hour,
      wallNow.minute,
    );
    final firstLocalMs = sgRepeatingFirstAt(
      startLocal: startLocal,
      frequency: frequency,
      hour: hour,
      minute: minute,
      weekday: weekday,
      dayOfMonth: dayOfMonth,
    );
    final nextAtMs = firstLocalMs - tzOffsetMin * 60000;
    if (endAtMs != null && nextAtMs > endAtMs) {
      throw ArgumentError.value(endAtMs, 'endAtMs', 'before first send');
    }
    final existing = id == null
        ? null
        : await (db.select(
            db.repeatingSchedules,
          )..where((t) => t.id.equals(id))).getSingleOrNull();
    final scheduleId = existing?.id ?? _id('rep');
    final startAtMs = existing?.startAtMs ?? nextAtMs;
    final createdAtMs = existing?.createdAtMs ?? nowMs;
    final schedule = SgRepeatingSchedule(
      id: scheduleId,
      chatId: chatId,
      body: trimmed,
      frequency: frequency,
      hour: hour,
      minute: minute,
      weekday: frequency == SgRepeatFrequency.weekly ? weekday : null,
      dayOfMonth: frequency == SgRepeatFrequency.monthly ? dayOfMonth : null,
      startAtMs: startAtMs,
      nextAtMs: nextAtMs,
      endAtMs: endAtMs,
      tzOffsetMin: tzOffsetMin,
      paused: existing?.paused ?? false,
      createdAtMs: createdAtMs,
      updatedAtMs: nowMs,
    );
    await db
        .into(db.repeatingSchedules)
        .insertOnConflictUpdate(
          RepeatingSchedulesCompanion.insert(
            id: scheduleId,
            chatId: chatId,
            body: trimmed,
            frequency: sgRepeatFrequencyToWire(frequency),
            hour: hour,
            minute: minute,
            weekday: Value(schedule.weekday),
            dayOfMonth: Value(schedule.dayOfMonth),
            startAtMs: startAtMs,
            nextAtMs: nextAtMs,
            endAtMs: Value(endAtMs),
            tzOffsetMin: Value(tzOffsetMin),
            paused: Value(schedule.paused),
            createdAtMs: createdAtMs,
            updatedAtMs: nowMs,
          ),
        );
    return schedule;
  }

  Future<SgRepeatingSchedule?> _repeatingById(SgDatabase db, String id) async {
    final row = await (db.select(
      db.repeatingSchedules,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _repeatingFromRow(row);
  }

  Future<void> _writeRepeating(
    SgDatabase db,
    SgRepeatingSchedule schedule, {
    required int updatedAtMs,
  }) => (db.update(
    db.repeatingSchedules,
  )..where((t) => t.id.equals(schedule.id))).write(
    RepeatingSchedulesCompanion(
      nextAtMs: Value(schedule.nextAtMs),
      paused: Value(schedule.paused),
      updatedAtMs: Value(updatedAtMs),
    ),
  );

  @override
  Future<SgRepeatingSchedule?> setRepeatingPaused(
    String id,
    bool paused, {
    required int nowMs,
  }) async {
    final db = await _db();
    final existing = await _repeatingById(db, id);
    if (existing == null) return null;
    var next = existing;
    if (!paused && existing.nextAtMs <= nowMs) {
      next = sgRepeatingAdvance(existing, nowMs: nowMs);
    }
    final updated = SgRepeatingSchedule(
      id: next.id,
      chatId: next.chatId,
      body: next.body,
      frequency: next.frequency,
      hour: next.hour,
      minute: next.minute,
      weekday: next.weekday,
      dayOfMonth: next.dayOfMonth,
      startAtMs: next.startAtMs,
      nextAtMs: next.nextAtMs,
      endAtMs: next.endAtMs,
      tzOffsetMin: next.tzOffsetMin,
      paused: paused,
      createdAtMs: next.createdAtMs,
      updatedAtMs: nowMs,
    );
    await _writeRepeating(db, updated, updatedAtMs: nowMs);
    return updated;
  }

  @override
  Future<SgRepeatingSchedule?> skipRepeatingNext(
    String id, {
    required int nowMs,
  }) async {
    final db = await _db();
    final existing = await _repeatingById(db, id);
    if (existing == null) return null;
    final advanced = sgRepeatingAdvance(existing, nowMs: nowMs);
    await _writeRepeating(db, advanced, updatedAtMs: nowMs);
    return advanced;
  }

  @override
  Future<void> deleteRepeating(String id) async {
    final db = await _db();
    await (db.delete(db.repeatingSchedules)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<List<String>> runDueRepeats({required int nowMs}) async {
    final db = await _db();
    final rows =
        await (db.select(db.repeatingSchedules)..where(
              (t) =>
                  t.paused.equals(false) &
                  t.nextAtMs.isSmallerOrEqualValue(nowMs),
            ))
            .get();
    if (rows.isEmpty) return const <String>[];
    final failed = <String>[];
    for (final row in rows) {
      final schedule = _repeatingFromRow(row);
      if (schedule.hasEnded) {
        await _writeRepeating(db, schedule, updatedAtMs: nowMs);
        continue;
      }
      final sender = repeatSender;
      if (sender == null) {
        failed.add(schedule.id);
        continue;
      }
      var sent = true;
      try {
        await sender(
          chatId: schedule.chatId,
          body: schedule.body,
          releaseAtMs: nowMs,
          tzOffsetMin: schedule.tzOffsetMin,
        );
      } on Object {
        sent = false;
        failed.add(schedule.id);
      }
      if (!sent) continue;
      final advanced = sgRepeatingAdvance(schedule, nowMs: nowMs);
      await _writeRepeating(db, advanced, updatedAtMs: nowMs);
    }
    return failed;
  }

  @override
  Future<List<SgTextSticker>> loadTextStickers() async {
    final db = await _db();
    final rows =
        await (db.select(db.textStickers)..orderBy([
              (t) => OrderingTerm.desc(t.favourite),
              (t) => OrderingTerm.desc(t.createdAtMs),
            ]))
            .get();
    return rows
        .map(
          (row) => SgTextSticker(
            id: row.id,
            phrase: row.phrase,
            styleId: row.styleId,
            favourite: row.favourite,
            createdAtMs: row.createdAtMs,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<SgTextSticker> saveTextSticker({
    String? id,
    required String phrase,
    required String styleId,
    bool favourite = false,
    required int nowMs,
  }) async {
    final db = await _db();
    final trimmed = phrase.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(phrase, 'phrase', 'empty');
    if (trimmed.runes.length > sgTextStickerMaxChars) {
      throw ArgumentError.value(phrase, 'phrase', 'long');
    }
    final known = sgTextStickerStyles.any((style) => style.id == styleId);
    if (!known) throw ArgumentError.value(styleId, 'styleId');
    final existing = id == null
        ? null
        : await (db.select(
            db.textStickers,
          )..where((t) => t.id.equals(id))).getSingleOrNull();
    final stickerId = existing?.id ?? _id('stk');
    final keepFavourite = existing == null ? favourite : existing.favourite || favourite;
    await db
        .into(db.textStickers)
        .insertOnConflictUpdate(
          TextStickersCompanion.insert(
            id: stickerId,
            phrase: trimmed,
            styleId: styleId,
            favourite: Value(keepFavourite),
            createdAtMs: existing?.createdAtMs ?? nowMs,
          ),
        );
    return SgTextSticker(
      id: stickerId,
      phrase: trimmed,
      styleId: styleId,
      favourite: keepFavourite,
      createdAtMs: existing?.createdAtMs ?? nowMs,
    );
  }

  @override
  Future<void> setTextStickerFavourite(
    String id,
    bool favourite, {
    required int nowMs,
  }) async {
    final db = await _db();
    await (db.update(db.textStickers)..where((t) => t.id.equals(id))).write(
      TextStickersCompanion(favourite: Value(favourite)),
    );
  }

  @override
  Future<void> deleteTextSticker(String id) async {
    final db = await _db();
    final token = sgStickerReactionToken(id);
    await db.transaction(() async {
      await (db.delete(db.textStickers)..where((t) => t.id.equals(id))).go();
      await (db.delete(
        db.reactionFavourites,
      )..where((t) => t.reaction.equals(token))).go();
      await (db.delete(
        db.reactionAllowedSets,
      )..where((t) => t.reaction.equals(token))).go();
    });
  }

  @override
  Future<List<String>> loadReactionFavourites() async {
    final db = await _db();
    final rows =
        await (db.select(db.reactionFavourites)..orderBy([
              (t) => OrderingTerm.asc(t.sortOrder),
              (t) => OrderingTerm.asc(t.createdAtMs),
            ]))
            .get();
    if (rows.isEmpty) return sgDefaultReactionFavourites;
    return rows.map((row) => row.reaction).toList(growable: false);
  }

  List<String> _normalizeReactionList(List<String> reactions) {
    final result = <String>[];
    for (final raw in reactions) {
      final reaction = sgNormalizeReaction(raw);
      if (reaction == null || result.contains(reaction)) continue;
      result.add(reaction);
      if (result.length >= 32) break;
    }
    return result;
  }

  @override
  Future<void> saveReactionFavourites(
    List<String> reactions, {
    required int nowMs,
  }) async {
    final db = await _db();
    final list = _normalizeReactionList(reactions);
    await db.transaction(() async {
      await db.delete(db.reactionFavourites).go();
      for (var index = 0; index < list.length; index++) {
        await db
            .into(db.reactionFavourites)
            .insert(
              ReactionFavouritesCompanion.insert(
                reaction: list[index],
                sortOrder: Value(index),
                createdAtMs: nowMs,
              ),
            );
      }
    });
  }

  @override
  Future<List<String>?> loadAllowedReactions(String chatId) async {
    final db = await _db();
    final rows =
        await (db.select(db.reactionAllowedSets)
              ..where((t) => t.chatId.equals(chatId))
              ..orderBy([(t) => OrderingTerm.asc(t.reaction)]))
            .get();
    if (rows.isEmpty) return null;
    return rows.map((row) => row.reaction).toList(growable: false);
  }

  @override
  Future<void> saveAllowedReactions(String chatId, List<String>? reactions) async {
    final db = await _db();
    final list = reactions == null ? const <String>[] : _normalizeReactionList(reactions);
    await db.transaction(() async {
      await (db.delete(
        db.reactionAllowedSets,
      )..where((t) => t.chatId.equals(chatId))).go();
      for (final reaction in list) {
        await db
            .into(db.reactionAllowedSets)
            .insert(
              ReactionAllowedSetsCompanion.insert(
                chatId: chatId,
                reaction: reaction,
              ),
            );
      }
    });
  }

  @override
  Future<SgNastaliqStyle> nastaliqStyleFor(String chatId) async {
    final db = await _db();
    final raw = await _resolveGlobalAware(
      db: db,
      key: SgNastaliqSetting.key,
      chatId: chatId,
    );
    return sgNastaliqStyleFromWire(raw);
  }

  @override
  Future<void> saveNastaliqStyle({
    String? chatId,
    required SgNastaliqStyle style,
  }) async {
    final db = await _db();
    await _saveGlobalAware(
      db: db,
      key: SgNastaliqSetting.key,
      chatId: chatId,
      value: style == SgNastaliqStyle.off ? null : sgNastaliqStyleToWire(style),
    );
  }

  @override
  Future<String> sharedThemeModeFor(String chatId) async {
    final db = await _db();
    final raw = await _resolveGlobalAware(
      db: db,
      key: SgSharedThemeSetting.key,
      chatId: chatId,
    );
    return sgSharedThemeModeFromWire(raw);
  }

  @override
  Future<void> saveSharedThemeMode({
    String? chatId,
    required String mode,
  }) async {
    final db = await _db();
    final wire = sgSharedThemeModeFromWire(mode);
    await _saveGlobalAware(
      db: db,
      key: SgSharedThemeSetting.key,
      chatId: chatId,
      value: wire == sgSharedThemeAsk ? null : wire,
    );
  }

  SgSharedThemeProposal _proposalFromRow(SharedThemeProposal row) =>
      SgSharedThemeProposal(
        id: row.id,
        chatId: row.chatId,
        wallpaperId: row.wallpaperId,
        accentId: row.accentId,
        bubbleStyle: row.bubbleStyle,
        proposedBy: row.proposedBy,
        state: row.state,
        createdAtMs: row.createdAtMs,
        decidedAtMs: row.decidedAtMs,
      );

  @override
  Future<List<SgSharedThemeProposal>> loadThemeProposals(String chatId) async {
    final db = await _db();
    final rows =
        await (db.select(db.sharedThemeProposals)
              ..where((t) => t.chatId.equals(chatId))
              ..orderBy([
                (t) => OrderingTerm.desc(t.createdAtMs),
                (t) => OrderingTerm.desc(t.id),
              ]))
            .get();
    return rows.map(_proposalFromRow).toList(growable: false);
  }

  @override
  Future<SgSharedThemeProposal?> activeSharedTheme(String chatId) async {
    final proposals = await loadThemeProposals(chatId);
    for (final proposal in proposals) {
      if (proposal.isAccepted) return proposal;
    }
    return null;
  }

  Future<void> _applyTheme(
    SgDatabase db,
    SgSharedThemeProposal proposal,
  ) => sgSaveChatAppearance(
    db: db,
    chatId: proposal.chatId,
    perChat: true,
    wallpaperId: proposal.wallpaperId,
    accentId: proposal.accentId,
    bubbleStyleId: proposal.bubbleStyle,
  );

  @override
  Future<SgSharedThemeProposal?> proposeSharedTheme({
    required String chatId,
    required String wallpaperId,
    required String accentId,
    required SgChatBubbleStyle bubbleStyle,
    bool fromOther = false,
    required int nowMs,
  }) async {
    final db = await _db();
    final mode = await sharedThemeModeFor(chatId);
    if (mode == sgSharedThemeOff) throw const SgSharedThemeOffError();
    final id = _id('thm');
    final validated = sgValidatedThemeProposal(
      id: id,
      chatId: chatId,
      wallpaperId: wallpaperId,
      accentId: accentId,
      bubbleStyle: sgBubbleStyleToWire(bubbleStyle),
      proposedBy: fromOther ? 'other' : 'self',
      state: sgThemeProposalPending,
      createdAtMs: nowMs,
    );
    if (validated == null) {
      throw ArgumentError('Unknown wallpaper, accent or bubble style');
    }
    final autoAccept =
        fromOther && mode == sgSharedThemeAutoContacts;
    final state = autoAccept
        ? sgThemeProposalAccepted
        : sgThemeProposalPending;
    final proposal = SgSharedThemeProposal(
      id: validated.id,
      chatId: validated.chatId,
      wallpaperId: validated.wallpaperId,
      accentId: validated.accentId,
      bubbleStyle: validated.bubbleStyle,
      proposedBy: validated.proposedBy,
      state: state,
      createdAtMs: validated.createdAtMs,
      decidedAtMs: autoAccept ? nowMs : null,
    );
    await db.transaction(() async {
      await db
          .into(db.sharedThemeProposals)
          .insert(
            SharedThemeProposalsCompanion.insert(
              id: proposal.id,
              chatId: proposal.chatId,
              wallpaperId: proposal.wallpaperId,
              accentId: proposal.accentId,
              bubbleStyle: Value(proposal.bubbleStyle),
              proposedBy: proposal.proposedBy,
              state: proposal.state,
              createdAtMs: proposal.createdAtMs,
              decidedAtMs: Value(proposal.decidedAtMs),
            ),
          );
      if (autoAccept) await _applyTheme(db, proposal);
    });
    return proposal;
  }

  @override
  Future<SgSharedThemeProposal?> decideSharedTheme(
    String proposalId, {
    required bool accept,
    String decider = 'other',
    required int nowMs,
  }) async {
    final db = await _db();
    final row = await (db.select(
      db.sharedThemeProposals,
    )..where((t) => t.id.equals(proposalId))).getSingleOrNull();
    if (row == null) return null;
    final proposal = _proposalFromRow(row);
    if (!proposal.isPending) return proposal;
    if (decider == proposal.proposedBy) throw const SgThemeNotDeciderError();
    final state = accept ? sgThemeProposalAccepted : sgThemeProposalDeclined;
    final decided = SgSharedThemeProposal(
      id: proposal.id,
      chatId: proposal.chatId,
      wallpaperId: proposal.wallpaperId,
      accentId: proposal.accentId,
      bubbleStyle: proposal.bubbleStyle,
      proposedBy: proposal.proposedBy,
      state: state,
      createdAtMs: proposal.createdAtMs,
      decidedAtMs: nowMs,
    );
    await db.transaction(() async {
      await (db.update(
        db.sharedThemeProposals,
      )..where((t) => t.id.equals(proposalId))).write(
        SharedThemeProposalsCompanion(
          state: Value(state),
          decidedAtMs: Value(nowMs),
        ),
      );
      if (accept) await _applyTheme(db, decided);
    });
    return decided;
  }

  @override
  Future<void> switchOffSharedTheme(
    String chatId, {
    String? by,
    required int nowMs,
  }) async {
    final db = await _db();
    await db.transaction(() async {
      await (db.update(db.sharedThemeProposals)..where(
            (t) =>
                t.chatId.equals(chatId) &
                t.state.equals(sgThemeProposalAccepted),
          ))
          .write(
            SharedThemeProposalsCompanion(
              state: const Value(sgThemeProposalOff),
              decidedAtMs: Value(nowMs),
            ),
          );
      await sgSaveChatAppearance(db: db, chatId: chatId, perChat: false);
    });
  }

  @override
  Future<SgChatAppearance> loadAppearance(String chatId) async {
    final db = await _db();
    return sgResolveChatAppearance(db: db, chatId: chatId);
  }
}

/// Base URL used for shared collection links. SG:MSG-26
const String sgCollectionShareBaseUrl = 'https://sargoshi.app/collections/';

/// Helper for tests and UI to decode an exported collection. SG:MSG-26
Map<String, Object?> decodeCollectionExport(String json) =>
    (jsonDecode(json) as Map).cast<String, Object?>();
