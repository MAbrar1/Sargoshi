// @summary Real-database tests for P07B-S05: schema v20 tables, saved collections with colours, reorder, share links and offline export, repeating schedules with next times, skip-next, pause and due dispatch, 24 text stickers with favourites, custom reaction favourites and allowed sets, Nastaliq style resolution, shared chat theme consent and switch off by either side, and the STE-19/20/21/39/40 settings metadata.
// SG:MSG-26 SG:MSG-27 SG:MSG-28 SG:MSG-29 SG:EXP-09 SG:EXP-11 SG:STE-19 SG:STE-20 SG:STE-21 SG:STE-39 SG:STE-40
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_migrations.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_expressions.dart';
import 'package:sargoshi/data/sg_expressions_repository.dart';

class _Db {
  _Db(this.dir, this.db, this.repo, this.sent, this.failed);

  final Directory dir;
  final SgDatabase db;
  final SgExpressionsRepository repo;
  final List<String> sent;
  final List<String> failed;

  static Future<_Db> open() async {
    final dir = Directory.systemTemp.createTempSync('sg_s05_');
    final sent = <String>[];
    final failed = <String>[];
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: FileSgDatabaseKeyStore(dir),
      clockMs: () => 1700000000000,
    );
    await runtime.start();
    final db = await runtime.database();
    final exported = Directory('${dir.path}/exports');
    final repo = SgExpressionsRepository(
      openDatabase: () async => db,
      exportDirectory: () async => exported,
      repeatSender: ({
        required String chatId,
        required String body,
        required int releaseAtMs,
        required int tzOffsetMin,
      }) async {
        if (failed.contains(chatId)) throw StateError('offline');
        sent.add('$chatId:$body');
      },
    );
    return _Db(dir, db, repo, sent, failed);
  }

  Future<void> addChat(String id) => db
      .into(db.chats)
      .insert(
        ChatsCompanion.insert(id: id, createdAt: 1, updatedAt: 1),
        mode: InsertMode.insertOrIgnore,
      );

  Future<void> addMessage(String id, String chatId, String body) => db
      .into(db.messages)
      .insert(
        MessagesCompanion.insert(
          id: id,
          chatId: chatId,
          payload: Uint8List(0),
          state: 'sent',
          createdAt: 100,
          direction: const Value('incoming'),
          actor: const Value('other'),
          body: Value(body),
        ),
      );

  Future<void> star(String messageId, String chatId) => db
      .into(db.messageStars)
      .insert(
        MessageStarsCompanion.insert(
          messageId: messageId,
          chatId: chatId,
          starredAtMs: 100,
        ),
      );

  Future<void> savedItem(String id, String body) => db
      .into(db.savedItems)
      .insert(
        SavedItemsCompanion.insert(
          id: id,
          body: Value(body),
          createdAtMs: 100,
        ),
      );
}

void main() {
  group('SG:MSG-26 collections', () {
    test('schema v20, colours, reorder, items, share link and export', () async {
      final t = await _Db.open();
      addTearDown(() => t.dir.deleteSync(recursive: true));
      expect(sgDatabaseSchemaVersion, 20);
      expect(sgExpectedSchemaColumns.keys, contains('saved_collections'));
      expect(sgExpectedSchemaColumns['collection_items'], contains('item_id'));
      expect(sgExpectedSchemaColumns['messages'], contains('sticker_style'));
      await t.addChat('sara');
      await t.addMessage('m1', 'sara', 'Plan for Friday');
      await t.star('m1', 'sara');
      await t.savedItem('s1', 'My saved note');

      final first = await t.repo.createCollection(
        name: '  Trip  ',
        colorId: 'rose',
        nowMs: 10,
      );
      final second = await t.repo.createCollection(
        name: 'Work',
        colorId: 'not_a_colour',
        nowMs: 11,
      );
      expect(first.name, 'Trip');
      expect(first.colorId, 'rose');
      expect(second.colorId, 'slate');
      await expectLater(
        t.repo.createCollection(name: '   ', colorId: 'slate', nowMs: 12),
        throwsArgumentError,
      );

      await t.repo.setCollectionItems(
        first.id,
        const <SgCollectionItemRef>[
          SgCollectionItemRef(sgCollectionItemMessage, 'm1'),
          SgCollectionItemRef(sgCollectionItemSaved, 's1'),
          SgCollectionItemRef(sgCollectionItemMessage, 'm1'),
        ],
        nowMs: 13,
      );
      final loaded = await t.repo.loadCollections();
      expect(loaded.first.items.length, 2);
      expect(loaded.first.items.first.preview, 'Plan for Friday');
      expect(loaded.first.items.last.preview, 'My saved note');
      // Only starred messages can be added.
      await t.addMessage('m2', 'sara', 'Not starred');
      await expectLater(
        t.repo.setCollectionItems(
          first.id,
          const <SgCollectionItemRef>[
            SgCollectionItemRef(sgCollectionItemMessage, 'm2'),
          ],
          nowMs: 14,
        ),
        throwsArgumentError,
      );
      final candidates = await t.repo.loadCollectionCandidates();
      expect(
        candidates.map((item) => item.itemId),
        containsAll(<String>['m1', 's1']),
      );

      await t.repo.reorderCollections(<String>[second.id, first.id]);
      final ordered = await t.repo.loadCollections();
      expect(ordered.first.id, second.id);

      await t.repo.updateCollection(
        first.id,
        name: 'Trips',
        colorId: 'emerald',
        nowMs: 15,
      );
      final updated = (await t.repo.loadCollections()).firstWhere(
        (item) => item.id == first.id,
      );
      expect(updated.name, 'Trips');
      expect(updated.colorId, 'emerald');

      // Sharing an empty collection is refused.
      await expectLater(
        t.repo.shareCollection(second.id, 'sara', nowMs: 16),
        throwsA(isA<SgEmptyCollectionError>()),
      );
      final url = await t.repo.shareCollection(first.id, 'sara', nowMs: 17);
      expect(url, startsWith(sgCollectionShareBaseUrl));
      final token = url.substring(sgCollectionShareBaseUrl.length);
      final shared = await t.repo.resolveSharedCollection(token);
      expect(shared, isNotNull);
      expect(shared!.name, 'Trips');
      expect(shared.items.length, 2);
      expect(await t.repo.resolveSharedCollection('unknown'), isNull);
      final sentRows = await (t.db.select(
        t.db.messages,
      )..where((row) => row.body.equals(url))).get();
      expect(sentRows.length, 1);
      expect(sentRows.single.chatId, 'sara');
      final outbox = await (t.db.select(t.db.outboxEntries)).get();
      expect(outbox.single.messageId, sentRows.single.id);

      final json = await t.repo.exportCollection(first.id);
      final decoded = decodeCollectionExport(json);
      expect(decoded['name'], 'Trips');
      expect((decoded['items'] as List).length, 2);
      final path = await t.repo.writeCollectionExport(first.id);
      final file = File(path);
      expect(file.existsSync(), isTrue);
      expect(jsonDecode(file.readAsStringSync()), isA<Map>());

      await t.repo.deleteCollection(first.id);
      final remaining = await t.repo.loadCollections();
      expect(remaining.map((item) => item.id), <String>[second.id]);
      final orphanItems = await t.db.select(t.db.collectionItems).get();
      expect(orphanItems.where((row) => row.collectionId == first.id), isEmpty);
    });
  });

  group('SG:MSG-27 repeating schedules', () {
    test('next 3 times, skip-next, pause, end date and due dispatch', () async {
      final t = await _Db.open();
      addTearDown(() => t.dir.deleteSync(recursive: true));
      const base = 1700000000000; // 2023-11-14T22:13:20Z
      await t.addChat('sara');
      final daily = await t.repo.saveRepeating(
        chatId: 'sara',
        body: 'Morning reminder',
        frequency: SgRepeatFrequency.daily,
        hour: 9,
        minute: 30,
        tzOffsetMin: 300,
        nowMs: base,
      );
      final times = sgRepeatingNextTimes(daily);
      expect(times.length, 3);
      expect(times[1] - times[0], const Duration(days: 1).inMilliseconds);
      expect(times[2] - times[1], const Duration(days: 1).inMilliseconds);

      final skipped = await t.repo.skipRepeatingNext(daily.id, nowMs: base);
      expect(skipped!.nextAtMs, times[1]);
      final paused = await t.repo.setRepeatingPaused(
        daily.id,
        true,
        nowMs: base,
      );
      expect(paused!.paused, isTrue);
      expect(paused.nextAtMs, times[1]);
      // Resume after the due time moves to the next future slot.
      final resumed = await t.repo.setRepeatingPaused(
        daily.id,
        false,
        nowMs: times[1] + 1000,
      );
      expect(resumed!.paused, isFalse);
      expect(resumed.nextAtMs, greaterThan(times[1]));

      // Weekly schedule requires weekday.
      await expectLater(
        t.repo.saveRepeating(
          chatId: 'sara',
          body: 'Bad',
          frequency: SgRepeatFrequency.weekly,
          hour: 8,
          minute: 0,
          tzOffsetMin: 300,
          nowMs: base,
        ),
        throwsArgumentError,
      );
      // Monthly clamps 31 January to 28 February.
      const jan31 = 1706659200000; // 2024-01-31T00:00:00Z
      final monthly = await t.repo.saveRepeating(
        chatId: 'sara',
        body: 'Month end',
        frequency: SgRepeatFrequency.monthly,
        hour: 0,
        minute: 0,
        dayOfMonth: 31,
        tzOffsetMin: 0,
        nowMs: jan31,
        endAtMs: jan31 + const Duration(days: 120).inMilliseconds,
      );
      final monthlyTimes = sgRepeatingNextTimes(monthly);
      final feb = DateTime.fromMillisecondsSinceEpoch(
        monthlyTimes[1],
        isUtc: true,
      );
      expect(feb.month, 2);
      expect(feb.day, 29); // 2024 is a leap year

      // End date stops further occurrences.
      final ending = await t.repo.saveRepeating(
        chatId: 'sara',
        body: 'Short series',
        frequency: SgRepeatFrequency.daily,
        hour: 10,
        minute: 0,
        tzOffsetMin: 0,
        nowMs: base,
        endAtMs: base + const Duration(days: 1, hours: 12).inMilliseconds,
      );
      expect(sgRepeatingNextTimes(ending).length, 2);

      // Due dispatch: due schedule sends and advances; paused is skipped.
      await t.repo.setRepeatingPaused(daily.id, false, nowMs: base);
      final before = (await t.repo.loadRepeating(
        'sara',
      )).firstWhere((item) => item.id == daily.id);
      final dueAt = before.nextAtMs + 1000;
      final failures = await t.repo.runDueRepeats(nowMs: dueAt);
      expect(failures, isEmpty);
      expect(t.sent, contains('sara:Morning reminder'));
      final after = (await t.repo.loadRepeating(
        'sara',
      )).firstWhere((item) => item.id == daily.id);
      expect(after.nextAtMs, greaterThan(dueAt));

      t.failed.add('sara');
      final dueFail = await t.repo.runDueRepeats(nowMs: monthly.nextAtMs + 1);
      expect(dueFail, contains(monthly.id));
      // Failed repeats stay due and do not advance.
      final stillDue = (await t.repo.loadRepeating(
        'sara',
      )).firstWhere((item) => item.id == monthly.id);
      expect(stillDue.nextAtMs, monthly.nextAtMs);
      t.failed.clear();

      await t.repo.deleteRepeating(ending.id);
      final left = await t.repo.loadRepeating('sara');
      expect(left.any((item) => item.id == ending.id), isFalse);
    });

    test('info steel: sgRepeatingAdvance respects end date', () {
      final schedule = SgRepeatingSchedule(
        id: 'r',
        chatId: 'c',
        body: 'x',
        frequency: SgRepeatFrequency.daily,
        hour: 9,
        minute: 0,
        startAtMs: 0,
        nextAtMs: 1000,
        endAtMs: 1000 + const Duration(days: 2).inMilliseconds,
        tzOffsetMin: 0,
        paused: false,
        createdAtMs: 0,
        updatedAtMs: 0,
      );
      final advanced = sgRepeatingAdvance(schedule, nowMs: 1000);
      expect(advanced.nextAtMs, 1000 + const Duration(days: 1).inMilliseconds);
      final past = sgRepeatingAdvance(
        schedule,
        nowMs: schedule.endAtMs! + 1,
      );
      expect(past.hasEnded, isTrue);
      expect(sgRepeatingNextTimes(past), isEmpty);
    });
  });

  group('SG:MSG-28 text stickers', () {
    test('24 styles include Nastaliq and Naskh; favourites saved', () async {
      final t = await _Db.open();
      addTearDown(() => t.dir.deleteSync(recursive: true));
      expect(sgTextStickerStyles.length, 24);
      expect(sgTextStickerStyles.map((style) => style.id), contains('nastaliq'));
      expect(sgTextStickerStyles.map((style) => style.id), contains('naskh'));
      expect(sgTextStickerStyleById('unknown').id, 'classic');

      final saved = await t.repo.saveTextSticker(
        phrase: '  Eid Mubarak  ',
        styleId: 'nastaliq',
        nowMs: 10,
      );
      expect(saved.phrase, 'Eid Mubarak');
      expect(saved.favourite, isFalse);
      await t.repo.setTextStickerFavourite(saved.id, true, nowMs: 11);
      final edited = await t.repo.saveTextSticker(
        id: saved.id,
        phrase: 'Eid Mubarak!',
        styleId: 'naskh',
        nowMs: 12,
      );
      expect(edited.favourite, isTrue);
      expect(edited.styleId, 'naskh');
      final loaded = await t.repo.loadTextStickers();
      expect(loaded.single.phrase, 'Eid Mubarak!');
      expect(loaded.single.favourite, isTrue);
      await expectLater(
        t.repo.saveTextSticker(phrase: ' ', styleId: 'classic', nowMs: 13),
        throwsArgumentError,
      );
      await expectLater(
        t.repo.saveTextSticker(phrase: 'x', styleId: 'nope', nowMs: 13),
        throwsArgumentError,
      );
      await expectLater(
        t.repo.saveTextSticker(
          phrase: 'a' * 80,
          styleId: 'classic',
          nowMs: 13,
        ),
        throwsArgumentError,
      );
      await t.repo.deleteTextSticker(saved.id);
      expect(await t.repo.loadTextStickers(), isEmpty);
    });
  });

  group('SG:MSG-29 custom reactions', () {
    test('any emoji, sticker tokens, favourites and allowed sets', () async {
      final t = await _Db.open();
      addTearDown(() => t.dir.deleteSync(recursive: true));
      expect(await t.repo.loadReactionFavourites(), sgDefaultReactionFavourites);
      final sticker = await t.repo.saveTextSticker(
        phrase: 'Shabash',
        styleId: 'naskh',
        nowMs: 10,
      );
      final token = sgStickerReactionToken(sticker.id);
      await t.repo.saveReactionFavourites(
        <String>['🦋', '🦋', '  ', '😀', token, '' * 0 + 'x' * 100],
        nowMs: 11,
      );
      final favourites = await t.repo.loadReactionFavourites();
      expect(favourites, <String>['🦋', '😀', token]);
      expect(sgReactionDisplayText(token, <String, SgTextSticker>{sticker.id: sticker}), 'Shabash');
      expect(sgReactionDisplayText(token, const <String, SgTextSticker>{}), '🏷️');
      expect(sgReactionDisplayText('😀', const <String, SgTextSticker>{}), '😀');

      expect(await t.repo.loadAllowedReactions('sara'), isNull);
      await t.repo.saveAllowedReactions('sara', <String>['🦋', token, '🦋']);
      expect(
        await t.repo.loadAllowedReactions('sara'),
        unorderedEquals(<String>['🦋', token]),
      );
      expect(await t.repo.loadAllowedReactions('other'), isNull);
      await t.repo.saveAllowedReactions('sara', null);
      expect(await t.repo.loadAllowedReactions('sara'), isNull);

      // Deleting a sticker clears its favourite and allowed references.
      await t.repo.saveAllowedReactions('sara', <String>[token]);
      await t.repo.deleteTextSticker(sticker.id);
      expect(await t.repo.loadReactionFavourites(), <String>['🦋', '😀']);
      expect(await t.repo.loadAllowedReactions('sara'), isNull);
      expect(sgNormalizeReaction('a\nb'), isNull);
    });
  });

  group('SG:EXP-09 Nastaliq style', () {
    test('global and per-chat override with Naskh small-size fallback', () async {
      final t = await _Db.open();
      addTearDown(() => t.dir.deleteSync(recursive: true));
      expect(
        sgNastaliqStyleFromWire('off'),
        SgNastaliqStyle.off,
      );
      expect(
        sgNastaliqStyleFromWire('urdu'),
        SgNastaliqStyle.urdu,
      );
      expect(
        sgNastaliqStyleFromWire('everywhere'),
        SgNastaliqStyle.everywhere,
      );
      expect(sgNastaliqStyleFromWire('weird'), SgNastaliqStyle.off);
      expect(sgContainsArabicScript('سلام'), isTrue);
      expect(sgContainsArabicScript('Hello'), isFalse);
      expect(
        sgUsesNastaliq(
          style: SgNastaliqStyle.urdu,
          text: 'سلام',
          fontSize: 20,
        ),
        isTrue,
      );
      expect(
        sgUsesNastaliq(
          style: SgNastaliqStyle.urdu,
          text: 'سلام',
          fontSize: 14,
        ),
        isFalse,
      );
      expect(
        sgNastaliqSmallSizeFallback(
          style: SgNastaliqStyle.everywhere,
          fontSize: 14,
        ),
        isTrue,
      );
      expect(
        sgUsesNastaliq(
          style: SgNastaliqStyle.off,
          text: 'سلام',
          fontSize: 24,
        ),
        isFalse,
      );

      expect(await t.repo.nastaliqStyleFor('sara'), SgNastaliqStyle.off);
      await t.repo.saveNastaliqStyle(style: SgNastaliqStyle.urdu);
      expect(await t.repo.nastaliqStyleFor('sara'), SgNastaliqStyle.urdu);
      expect(await t.repo.nastaliqStyleFor('bila'), SgNastaliqStyle.urdu);
      await t.repo.saveNastaliqStyle(
        chatId: 'sara',
        style: SgNastaliqStyle.everywhere,
      );
      expect(
        await t.repo.nastaliqStyleFor('sara'),
        SgNastaliqStyle.everywhere,
      );
      expect(await t.repo.nastaliqStyleFor('bila'), SgNastaliqStyle.urdu);
      await t.repo.saveNastaliqStyle(chatId: 'sara', style: SgNastaliqStyle.off);
      expect(await t.repo.nastaliqStyleFor('sara'), SgNastaliqStyle.urdu);
      await t.repo.saveNastaliqStyle(style: SgNastaliqStyle.off);
      expect(await t.repo.nastaliqStyleFor('sara'), SgNastaliqStyle.off);
    });
  });

  group('SG:EXP-11 shared chat theme', () {
    test('proposal consent, auto-accept, accept apply and switch off either side', () async {
      final t = await _Db.open();
      addTearDown(() => t.dir.deleteSync(recursive: true));
      expect(await t.repo.sharedThemeModeFor('sara'), sgSharedThemeAsk);
      expect(sgSharedThemeModeFromWire('bad'), sgSharedThemeAsk);

      // Mode off refuses proposals.
      await t.repo.saveSharedThemeMode(chatId: 'sara', mode: sgSharedThemeOff);
      expect(await t.repo.sharedThemeModeFor('sara'), sgSharedThemeOff);
      await expectLater(
        t.repo.proposeSharedTheme(
          chatId: 'sara',
          wallpaperId: 'sabz_motif',
          accentId: 'emerald',
          bubbleStyle: SgChatBubbleStyle.pill,
          nowMs: 10,
        ),
        throwsA(isA<SgSharedThemeOffError>()),
      );
      // Back to Ask.
      await t.repo.saveSharedThemeMode(chatId: 'sara', mode: sgSharedThemeAsk);
      expect(await t.repo.sharedThemeModeFor('sara'), sgSharedThemeAsk);

      // Self proposes: pending, cannot self-accept.
      final proposed = await t.repo.proposeSharedTheme(
        chatId: 'sara',
        wallpaperId: 'sabz_motif',
        accentId: 'emerald',
        bubbleStyle: SgChatBubbleStyle.pill,
        nowMs: 20,
      );
      expect(proposed!.isPending, isTrue);
      expect(proposed.fromSelf, isTrue);
      await expectLater(
        t.repo.decideSharedTheme(proposed.id, accept: true, decider: 'self', nowMs: 21),
        throwsA(isA<SgThemeNotDeciderError>()),
      );
      expect(await t.repo.activeSharedTheme('sara'), isNull);
      final accepted = await t.repo.decideSharedTheme(
        proposed.id,
        accept: true,
        decider: 'other',
        nowMs: 22,
      );
      expect(accepted!.isAccepted, isTrue);
      var appearance = await t.repo.loadAppearance('sara');
      expect(appearance.perChat, isTrue);
      expect(appearance.effectiveWallpaperId, 'sabz_motif');
      expect(appearance.effectiveAccentId, 'emerald');
      expect(appearance.effectiveBubbleStyleId, 'pill');
      expect((await t.repo.activeSharedTheme('sara'))!.id, proposed.id);

      // Either side can switch it off: other switches off a theme proposed by self.
      await t.repo.switchOffSharedTheme('sara', by: 'other', nowMs: 23);
      appearance = await t.repo.loadAppearance('sara');
      expect(appearance.perChat, isFalse);
      expect(appearance.effectiveBubbleStyleId, 'rounded');
      expect(await t.repo.activeSharedTheme('sara'), isNull);

      // Incoming proposal under Ask waits; self accepts and then self switches off.
      final incoming = await t.repo.proposeSharedTheme(
        chatId: 'sara',
        wallpaperId: 'harbor_blur',
        accentId: 'ocean',
        bubbleStyle: SgChatBubbleStyle.compact,
        fromOther: true,
        nowMs: 30,
      );
      expect(incoming!.isPending, isTrue);
      expect(incoming.fromSelf, isFalse);
      final acceptedIncoming = await t.repo.decideSharedTheme(
        incoming.id,
        accept: true,
        decider: 'self',
        nowMs: 31,
      );
      expect(acceptedIncoming!.isAccepted, isTrue);
      appearance = await t.repo.loadAppearance('sara');
      expect(appearance.effectiveBubbleStyleId, 'compact');
      await t.repo.switchOffSharedTheme('sara', by: 'self', nowMs: 32);
      expect((await t.repo.loadAppearance('sara')).perChat, isFalse);

      // Auto-accept from contacts accepts incoming proposals at once.
      await t.repo.saveSharedThemeMode(
        chatId: 'sara',
        mode: sgSharedThemeAutoContacts,
      );
      final auto = await t.repo.proposeSharedTheme(
        chatId: 'sara',
        wallpaperId: 'parchment_grain',
        accentId: 'rose',
        bubbleStyle: SgChatBubbleStyle.rounded,
        fromOther: true,
        nowMs: 40,
      );
      expect(auto!.isAccepted, isTrue);
      expect((await t.repo.loadAppearance('sara')).effectiveAccentId, 'rose');

      // Unknown accent is refused.
      await expectLater(
        t.repo.proposeSharedTheme(
          chatId: 'sara',
          wallpaperId: 'dusk_blur',
          accentId: 'not_accent',
          bubbleStyle: SgChatBubbleStyle.rounded,
          nowMs: 41,
        ),
        throwsArgumentError,
      );
      // Global mode overrides default; per-chat override wins.
      await t.repo.saveSharedThemeMode(mode: sgSharedThemeOff);
      expect(await t.repo.sharedThemeModeFor('bila'), sgSharedThemeOff);
      expect(
        await t.repo.sharedThemeModeFor('sara'),
        sgSharedThemeAutoContacts,
      );
      final proposals = await t.repo.loadThemeProposals('sara');
      expect(proposals.length, 3);
    });
  });

  group('SG:STE-19 STE-20 STE-21 STE-39 STE-40 settings metadata', () {
    test('ids, scopes, options and defaults match the spec', () {
      expect(SgRepeatingAccessSetting.id, 'STE-19');
      expect(SgRepeatingAccessSetting.scope, 'chat');
      expect(SgRepeatingAccessSetting.defaultValue, 'none');
      expect(SgCollectionsSetting.id, 'STE-20');
      expect(SgCollectionsSetting.scope, 'global');
      expect(SgCollectionsSetting.defaultValue, 'none');
      expect(SgCustomReactionsSetting.id, 'STE-21');
      expect(SgCustomReactionsSetting.defaultValue, 'default_set');
      expect(SgNastaliqSetting.id, 'STE-39');
      expect(SgNastaliqSetting.options, <String>['off', 'urdu', 'everywhere']);
      expect(SgNastaliqSetting.defaultValue, 'off');
      expect(SgSharedThemeSetting.id, 'STE-40');
      expect(
        SgSharedThemeSetting.options,
        <String>['ask', 'auto_contacts', 'off'],
      );
      expect(SgSharedThemeSetting.defaultValue, 'ask');
    });
  });
}
