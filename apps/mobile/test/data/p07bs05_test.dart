// @summary Real-database tests for P07B-S05: schema v20 (collections, items, shares, text stickers, custom reactions, chat themes, shared theme proposals and repeating schedule columns), collections with order/share/export, repeating schedules with next times, skip-next and pause, text stickers in 24 styles, custom reactions with favourites and allowed sets, Nastaliq style setting and shared chat theme consent and switch off.
// SG:MSG-26 SG:MSG-27 SG:MSG-28 SG:MSG-29 SG:EXP-09 SG:EXP-11 SG:STE-19 SG:STE-20 SG:STE-21 SG:STE-39 SG:STE-40
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_migrations.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_expression.dart';
import 'package:sargoshi/data/sg_expression_repository.dart';

class _Db {
  _Db(this.dir, this.runtime, this.db, this.repo);

  final Directory dir;
  final SgDatabaseRuntime runtime;
  final SgDatabase db;
  final SgExpressionRepository repo;

  static Future<_Db> open() async {
    final dir = Directory.systemTemp.createTempSync('sg_s05_');
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: FileSgDatabaseKeyStore(dir),
      clockMs: () => 1700000000000,
    );
    await runtime.start();
    final db = await runtime.database();
    final repo = SgExpressionRepository(
      openDatabase: () async => db,
      clockMs: () => 1700000000000,
    );
    return _Db(dir, runtime, db, repo);
  }

  Future<void> addChat(String id) => db
      .into(db.chats)
      .insert(
        ChatsCompanion.insert(id: id, createdAt: 1, updatedAt: 1),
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
          body: Value(body),
        ),
      );

  Future<void> addSavedItem(String id, String body) => db
      .into(db.savedItems)
      .insert(
        SavedItemsCompanion.insert(
          id: id,
          body: Value(body),
          createdAtMs: 100,
        ),
      );

  Future<void> addContact(String username) => db
      .into(db.contacts)
      .insert(
        ContactsCompanion.insert(
          username: username,
          displayName: username,
          source: 'manual',
          addedAtMs: 1,
        ),
      );

  Future<void> dispose() async {
    await runtime.dispose();
    final key = await FileSgDatabaseKeyStore(dir).loadOrCreateKey();
    key.zeroize();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('MSG-26 MSG-27 MSG-28 MSG-29 EXP-11 schema v20 adds expression tables and repeat columns', () async {
    final ctx = await _Db.open();
    try {
      expect(sgDatabaseSchemaVersion, 21);
      final version = await ctx.db
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(version.data.values.first, 21);
      final columns = await ctx.db.schemaColumns();
      expect(columns.keys.toSet(), sgExpectedSchemaColumns.keys.toSet());
      expect(
        columns['scheduled_messages'],
        containsAll(<String>[
          'repeat_rule',
          'repeat_end_at_ms',
          'repeat_paused',
          'repeat_skipped_count',
        ]),
      );
      expect(
        columns['saved_collections'],
        containsAll(<String>['id', 'name', 'color', 'sort_order']),
      );
      expect(columns['collection_items'], containsAll(<String>['kind', 'ref_id']));
      expect(columns['collection_shares'], containsAll(<String>['token', 'chat_id', 'revoked']));
      expect(columns['text_stickers'], containsAll(<String>['phrase', 'style', 'favourite']));
      expect(columns['custom_reactions'], containsAll(<String>['emoji', 'sticker_id', 'favourite']));
      expect(columns['chat_themes'], containsAll(<String>['wallpaper', 'accent', 'bubble_style', 'agreed_by']));
      expect(columns['shared_theme_proposals'], containsAll(<String>['state', 'proposed_by']));
    } finally {
      await ctx.dispose();
    }
  });

  test('MSG-26 STE-20 collections keep colour, order, items, chat share and offline export', () async {
    final ctx = await _Db.open();
    try {
      await ctx.addChat('sara');
      await ctx.addChat('ali');
      await ctx.addMessage('m1', 'sara', 'Book the tickets');
      await ctx.addSavedItem('s1', 'Grocery list');

      final first = await ctx.repo.saveCollection(
        name: 'Trips',
        colorId: 'teal',
        nowMs: 10,
      );
      final second = await ctx.repo.saveCollection(
        name: 'Recipes',
        colorId: 'unexpected',
        nowMs: 20,
      );
      expect(second.colorId, sgCollectionColors.first);
      expect((await ctx.repo.listCollections()).map((c) => c.id), [first.id, second.id]);

      await ctx.repo.reorderCollections([second.id, first.id], nowMs: 30);
      expect((await ctx.repo.listCollections()).map((c) => c.id), [second.id, first.id]);

      await ctx.repo.addCollectionItem(
        first.id,
        SgCollectionItemKind.message,
        'm1',
        nowMs: 40,
      );
      await ctx.repo.addCollectionItem(
        first.id,
        SgCollectionItemKind.savedItem,
        's1',
        nowMs: 50,
      );
      final items = await ctx.repo.collectionItems(first.id);
      expect(items.map((item) => item.preview), ['Book the tickets', 'Grocery list']);
      await ctx.repo.removeCollectionItem(
        first.id,
        SgCollectionItemKind.savedItem,
        's1',
      );
      expect(await ctx.repo.collectionItems(first.id), hasLength(1));

      final share = await ctx.repo.shareCollection(first.id, 'sara', nowMs: 60);
      expect(share.url, contains('/col/${share.token}'));
      expect(await ctx.repo.resolveCollectionShare(share.token, chatId: 'sara'), isNotNull);
      expect(await ctx.repo.resolveCollectionShare(share.token, chatId: 'ali'), isNull);
      await ctx.repo.revokeCollectionShare(share.token);
      expect(await ctx.repo.resolveCollectionShare(share.token, chatId: 'sara'), isNull);

      final exported = await ctx.repo.exportCollectionMarkdown(first.id);
      expect(exported, contains('# Trips'));
      expect(exported, contains('- Book the tickets'));

      await ctx.repo.deleteCollection(second.id);
      expect((await ctx.repo.listCollections()).single.id, first.id);
      expect(
        () => ctx.repo.saveCollection(name: '  ', colorId: 'teal', nowMs: 1),
        throwsA(isA<SgExpressionException>()),
      );
    } finally {
      await ctx.dispose();
    }
  });

  test('MSG-27 STE-19 repeating schedules show next three times, skip-next and pause without deleting', () async {
    final ctx = await _Db.open();
    try {
      const now = 1700000000000;
      final first = await ctx.repo.saveRepeating(
        chatId: 'sara',
        body: 'Drink water',
        releaseAtMs: now,
        rule: SgRepeatRule.daily,
        repeatEndAtMs: now + 3 * 24 * 60 * 60 * 1000,
        nowMs: now,
      );
      expect(first.repeats, isTrue);
      expect(first.nextTimes, hasLength(3));
      expect(
        first.nextTimes.first,
        greaterThan(first.releaseAtMs),
      );
      final weekly = sgNextRepeatTimes(now, SgRepeatRule.weekly);
      expect(weekly, hasLength(3));
      expect(weekly[1] - weekly[0], 7 * 24 * 60 * 60 * 1000);
      final monthStart = DateTime(2027, 1, 31, 9).millisecondsSinceEpoch;
      final monthly = sgNextOccurrenceMs(monthStart, SgRepeatRule.monthly);
      expect(DateTime.fromMillisecondsSinceEpoch(monthly).month, 2);
      expect(DateTime.fromMillisecondsSinceEpoch(monthly).day, 28);

      await ctx.repo.skipNext(first.id, nowMs: now);
      final afterSkip = (await ctx.repo.listScheduled('sara')).single;
      expect(afterSkip.skippedCount, 1);
      expect(afterSkip.releaseAtMs, greaterThan(first.releaseAtMs));

      await ctx.repo.pauseRepeat(first.id, true, nowMs: now);
      final paused = (await ctx.repo.listScheduled('sara')).single;
      expect(paused.paused, isTrue);
      expect(paused.state, 'paused');
      expect((await ctx.repo.listScheduled('sara')), hasLength(1));
      await ctx.repo.pauseRepeat(first.id, false, nowMs: now);
      expect((await ctx.repo.listScheduled('sara')).single.paused, isFalse);

      final plain = await ctx.repo.saveRepeating(
        chatId: 'sara',
        body: 'Once',
        releaseAtMs: now + 1000,
        rule: SgRepeatRule.none,
        nowMs: now,
      );
      expect(plain.nextTimes, [now + 1000]);
      await ctx.repo.deleteScheduled(plain.id);
      expect((await ctx.repo.listScheduled('sara')), hasLength(1));
    } finally {
      await ctx.dispose();
    }
  });

  test('MSG-28 MSG-29 SCR-052 text stickers use 24 styles and custom reactions keep favourites and allowed sets', () async {
    final ctx = await _Db.open();
    try {
      expect(sgTextStickerStyles, hasLength(24));
      expect(
        sgTextStickerStyles.where((style) => style.usesNastaliq),
        isNotEmpty,
      );
      expect(sgTextStickerStyles.where((style) => style.usesNaskh), isNotEmpty);
      expect(sgTextStickerStyles.map((style) => style.id).toSet(), hasLength(24));

      final sticker = await ctx.repo.saveTextSticker(
        phrase: 'Shabash',
        styleId: 'nastaliq',
        nowMs: 10,
      );
      expect(sticker.styleId, 'nastaliq');
      final fallback = await ctx.repo.saveTextSticker(
        phrase: 'Ok',
        styleId: 'missing-style',
        nowMs: 20,
      );
      expect(fallback.styleId, 'clean');
      await ctx.repo.setTextStickerFavourite(sticker.id, true);
      expect((await ctx.repo.listTextStickers()).first.id, sticker.id);
      expect((await ctx.repo.listTextStickers()).first.favourite, isTrue);
      await ctx.repo.saveTextSticker(
        id: sticker.id,
        phrase: 'Shabash!',
        styleId: 'nastaliqBadge',
        nowMs: 30,
      );
      expect((await ctx.repo.listTextStickers()).first.phrase, 'Shabash!');
      await ctx.repo.deleteTextSticker(fallback.id);
      expect(await ctx.repo.listTextStickers(), hasLength(1));

      final heart = await ctx.repo.addCustomReaction(emoji: '❤️', nowMs: 40);
      final again = await ctx.repo.addCustomReaction(emoji: '❤️', nowMs: 50);
      expect(again.id, heart.id);
      final stickerReaction = await ctx.repo.addCustomReaction(
        emoji: '🔥',
        stickerId: 'pack-1',
        nowMs: 60,
      );
      expect(stickerReaction.stickerId, 'pack-1');
      await ctx.repo.setCustomReactionFavourite(heart.id, true);
      expect((await ctx.repo.listCustomReactions()).first.id, heart.id);
      expect(await ctx.repo.allowedReactionsForChat('sara'), isEmpty);
      await ctx.repo.setAllowedReactionsForChat('sara', ['❤️', '🔥', '❤️']);
      expect(await ctx.repo.allowedReactionsForChat('sara'), ['❤️', '🔥']);

      await ctx.repo.deleteCustomReaction(stickerReaction.id);
      expect(await ctx.repo.listCustomReactions(), hasLength(1));
      expect(
        () => ctx.repo.addCustomReaction(emoji: '  ', nowMs: 70),
        throwsA(isA<SgExpressionException>()),
      );
    } finally {
      await ctx.dispose();
    }
  });

  test('EXP-09 STE-39 Nastaliq style defaults off, supports global and per-chat and falls back to Naskh for small text', () async {
    final ctx = await _Db.open();
    try {
      expect(await ctx.repo.nastaliqStyle('sara'), SgNastaliqStyle.off);
      await ctx.repo.setNastaliqStyle(style: SgNastaliqStyle.urduOnly);
      expect(await ctx.repo.nastaliqStyle('sara'), SgNastaliqStyle.urduOnly);
      await ctx.repo.setNastaliqStyle(
        chatId: 'ali',
        style: SgNastaliqStyle.off,
      );
      expect(await ctx.repo.nastaliqStyle('ali'), SgNastaliqStyle.off);
      expect(await ctx.repo.nastaliqStyle('sara'), SgNastaliqStyle.urduOnly);

      expect(sgIsUrduScript('Salam'), isFalse);
      expect(sgIsUrduScript('سلام'), isTrue);
      expect(
        sgUseNastaliqStyle(
          'سلام',
          SgNastaliqStyle.urduOnly,
          fontSize: 16,
        ),
        isTrue,
      );
      expect(
        sgUseNastaliqStyle(
          'سلام',
          SgNastaliqStyle.urduOnly,
          fontSize: 12,
        ),
        isFalse,
      );
      expect(
        sgUseNastaliqStyle(
          'Salam',
          SgNastaliqStyle.urduOnly,
          fontSize: 16,
        ),
        isFalse,
      );
      expect(
        sgUseNastaliqStyle(
          'Salam',
          SgNastaliqStyle.everywhere,
          fontSize: 16,
        ),
        isTrue,
      );
    } finally {
      await ctx.dispose();
    }
  });

  test('EXP-11 STE-40 shared theme consent, proposal, accept, decline and switch off by either side', () async {
    final ctx = await _Db.open();
    try {
      expect(
        await ctx.repo.sharedThemeConsent('sara'),
        SgSharedThemeConsent.ask,
      );
      const now = 1700000000000;

      final pending = await ctx.repo.proposeSharedTheme(
        chatId: 'sara',
        wallpaper: 'garden',
        accent: 'teal',
        bubbleStyle: 'rounded',
        nowMs: now,
      );
      expect(pending.state, SgThemeProposalState.pending);
      expect(pending.proposedBySelf, isTrue);
      expect(await ctx.repo.activeSharedTheme('sara'), isNull);

      final accepted = await ctx.repo.decideThemeProposal(
        pending.id,
        accept: true,
        nowMs: now + 1,
      );
      expect(accepted!.isAccepted, isTrue);
      expect((await ctx.repo.activeSharedTheme('sara'))!.agreedBy, 'both');

      // The other side can switch it off too.
      await ctx.repo.switchOffSharedTheme('sara', 'other', nowMs: now + 2);
      expect(await ctx.repo.activeSharedTheme('sara'), isNull);

      final second = await ctx.repo.proposeSharedTheme(
        chatId: 'sara',
        wallpaper: 'night',
        accent: 'ocean',
        bubbleStyle: 'wide',
        nowMs: now + 3,
        fromOther: true,
      );
      final declined = await ctx.repo.decideThemeProposal(
        second.id,
        accept: false,
        nowMs: now + 4,
      );
      expect(declined!.state, SgThemeProposalState.declined);

      await ctx.repo.setSharedThemeConsent(
        chatId: 'sara',
        consent: SgSharedThemeConsent.off,
      );
      final blocked = await ctx.repo.proposeSharedTheme(
        chatId: 'sara',
        wallpaper: 'dawn',
        accent: 'rose',
        bubbleStyle: 'rounded',
        nowMs: now + 5,
        fromOther: true,
      );
      expect(blocked.state, SgThemeProposalState.declined);

      await ctx.addContact('ali');
      await ctx.repo.setSharedThemeConsent(
        consent: SgSharedThemeConsent.autoAcceptContacts,
      );
      expect(
        await ctx.repo.sharedThemeConsent('sara'),
        SgSharedThemeConsent.off,
      );
      expect(
        await ctx.repo.sharedThemeConsent('ali'),
        SgSharedThemeConsent.autoAcceptContacts,
      );
      final auto = await ctx.repo.proposeSharedTheme(
        chatId: 'ali',
        wallpaper: 'dawn',
        accent: 'rose',
        bubbleStyle: 'compact',
        nowMs: now + 6,
        fromOther: true,
      );
      expect(auto.isAccepted, isTrue);
      expect((await ctx.repo.activeSharedTheme('ali'))!.accent, 'rose');
      await ctx.repo.switchOffSharedTheme('ali', 'self', nowMs: now + 7);
      expect(await ctx.repo.activeSharedTheme('ali'), isNull);
    } finally {
      await ctx.dispose();
    }
  });
}
