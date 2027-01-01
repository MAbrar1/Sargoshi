// @summary Real-database tests for P07B-S03: schema v18, cross-script transliteration search, advanced filters, natural phrases, last-Eid dates, saved searches, emoji meaning/skin tone/recents, sticker meaning search, Pakistani formats and the STL-07 setting.
// SG:MSG-22 SG:MSG-36 SG:EXP-05 SG:LOC-13 SG:STL-07 SG:SCR-046
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/core/l10n/sg_pakistani_formats.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_migrations.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_emoji_search.dart';
import 'package:sargoshi/data/sg_search_depth.dart';
import 'package:sargoshi/data/sg_search_repository.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../support/sg_test_support.dart';

class _Db {
  _Db(this.dir, this.runtime, this.db, this.repository);

  final Directory dir;
  final SgDatabaseRuntime runtime;
  final SgDatabase db;
  final SgSearchRepository repository;

  static Future<_Db> open() async {
    final dir = Directory.systemTemp.createTempSync('sg_s03_');
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: FileSgDatabaseKeyStore(dir),
      clockMs: () => 1700000000000,
    );
    await runtime.start();
    final db = await runtime.database();
    final repository = SgSearchRepository(openDatabase: () async => db);
    return _Db(dir, runtime, db, repository);
  }

  Future<void> addChat(String id, String title) => db.into(db.chats).insert(
    ChatsCompanion.insert(
      id: id,
      title: Value(title),
      createdAt: 1,
      updatedAt: 1,
    ),
  );

  Future<void> addMessage(
    String id,
    String chatId,
    String body, {
    int createdAt = 100,
    String kind = 'text',
    bool hidden = false,
  }) => db.into(db.messages).insert(
    MessagesCompanion.insert(
      id: id,
      chatId: chatId,
      payload: Uint8List(0),
      state: 'sent',
      createdAt: createdAt,
      body: Value(body),
      kind: Value(kind),
      hidden: Value(hidden),
    ),
  );

  Future<void> addMedia(
    String id,
    String chatId,
    String messageId,
    String kind,
  ) => db.into(db.mediaAttachments).insert(
    MediaAttachmentsCompanion.insert(
      id: id,
      chatId: chatId,
      messageId: Value(messageId),
      kind: kind,
      name: '$id.bin',
      createdAtMs: 100,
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

  test('MSG-22 MSG-36 schema v18 adds saved_searches and transliteration_index', () async {
    final ctx = await _Db.open();
    try {
      expect(sgDatabaseSchemaVersion, 18);
      final version = await ctx.db
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(version.data.values.first, 18);
      final columns = await ctx.db.schemaColumns();
      expect(columns.keys.toSet(), sgExpectedSchemaColumns.keys.toSet());
      expect(
        columns['transliteration_index'],
        <String>{'term', 'normalized', 'source', 'lang', 'group_key'},
      );
      expect(
        columns['saved_searches'],
        <String>{
          'id',
          'name',
          'query',
          'filters_json',
          'pinned_to_today',
          'created_at_ms',
        },
      );
      expect(sgMigrationV17ToV18Statements.length, 3);
      final indexes = await ctx.db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'index' "
            "AND name = 'idx_transliteration_normalized'",
          )
          .get();
      expect(indexes, hasLength(1));
    } finally {
      await ctx.dispose();
    }
  });

  test('MSG-36 khana, کھانا and food find the same messages through the on-device index', () async {
    final ctx = await _Db.open();
    try {
      await ctx.addChat('sara', 'Sara Khan');
      await ctx.addChat('bilal', 'Bilal');
      await ctx.addMessage('m_ur', 'sara', 'کھانا تیار ہے', createdAt: 10);
      await ctx.addMessage('m_roman', 'sara', 'khana ready hai', createdAt: 20);
      await ctx.addMessage('m_en', 'bilal', 'food is ready', createdAt: 30);
      await ctx.addMessage('m_other', 'bilal', 'chai ready', createdAt: 40);
      final repo = ctx.repository;
      final expected = <String>{'m_ur', 'm_roman', 'm_en'};

      final roman = await repo.search(const SgSearchRequest(query: 'khana'));
      final urdu = await repo.search(const SgSearchRequest(query: 'کھانا'));
      final english = await repo.search(const SgSearchRequest(query: 'food'));
      final longVowel = await repo.search(const SgSearchRequest(query: 'khaana'));
      expect(roman.map((hit) => hit.messageId).toSet(), expected);
      expect(urdu.map((hit) => hit.messageId).toSet(), expected);
      expect(english.map((hit) => hit.messageId).toSet(), expected);
      expect(longVowel.map((hit) => hit.messageId).toSet(), expected);

      final urduHit = roman.firstWhere((hit) => hit.messageId == 'm_ur');
      expect(urduHit.ranges, isNotEmpty);
      expect(
        urduHit.body.substring(
          urduHit.ranges.first.$1,
          urduHit.ranges.first.$2,
        ),
        'کھانا',
      );

      final rows = await ctx.db
          .customSelect(
            "SELECT term, normalized, source, lang FROM transliteration_index "
            "WHERE group_key = 'food'",
          )
          .get();
      expect(
        rows.map((row) => row.data['term']).toSet(),
        containsAll(<String>['کھانا', 'food', 'khana']),
      );
      final urduRow = rows.firstWhere((row) => row.data['term'] == 'کھانا');
      expect(urduRow.data['lang'], 'ur');
    } finally {
      await ctx.dispose();
    }
  });

  test('MSG-22 advanced filters run with and without a text query', () async {
    final ctx = await _Db.open();
    try {
      await ctx.addChat('sara', 'Sara Khan');
      await ctx.addChat('bilal', 'Bilal');
      final day = DateTime(2027, 1, 10, 12).millisecondsSinceEpoch;
      final old = DateTime(2026, 12, 20, 12).millisecondsSinceEpoch;
      await ctx.addMessage('m_link', 'sara', 'see https://example.com/khana', createdAt: day);
      await ctx.addMessage('m_photo', 'sara', 'khana photo', createdAt: day + 1);
      await ctx.addMessage('m_plain', 'sara', 'hello khana', createdAt: day + 2);
      await ctx.addMessage('m_voice', 'bilal', 'Voice note', kind: 'voice', createdAt: day + 3);
      await ctx.addMessage('m_file', 'bilal', 'khana menu pdf', createdAt: day + 4);
      await ctx.addMessage('m_old', 'sara', 'khana purana', createdAt: old);
      await ctx.addMedia('a_photo', 'sara', 'm_photo', 'image');
      await ctx.addMedia('a_voice', 'bilal', 'm_voice', 'voice');
      await ctx.addMedia('a_file', 'bilal', 'm_file', 'file');
      final repo = ctx.repository;
      Future<Set<String>> ids(SgSearchFilters filters, {String query = ''}) async =>
          (await repo.search(SgSearchRequest(query: query, filters: filters)))
              .map((hit) => hit.messageId)
              .toSet();

      final (fromMs, toMs) = sgLocalDayRange(DateTime(2027, 1, 10, 18));
      final onDay = await ids(
        SgSearchFilters(fromMs: fromMs, toMs: toMs),
      );
      expect(onDay, isNot(contains('m_old')));
      expect(
        onDay,
        containsAll(<String>['m_link', 'm_photo', 'm_plain', 'm_voice', 'm_file']),
      );

      expect(
        await ids(const SgSearchFilters(type: SgSearchType.photo)),
        <String>{'m_photo'},
      );
      expect(
        await ids(const SgSearchFilters(type: SgSearchType.voice)),
        <String>{'m_voice'},
      );
      expect(
        await ids(const SgSearchFilters(type: SgSearchType.file)),
        <String>{'m_file'},
      );
      expect(
        await ids(const SgSearchFilters(hasLink: true)),
        <String>{'m_link'},
      );
      expect(
        await ids(const SgSearchFilters(hasFile: true)),
        <String>{'m_voice', 'm_file'},
      );
      expect(
        await ids(const SgSearchFilters(person: 'sara')),
        <String>{'m_link', 'm_photo', 'm_plain', 'm_old'},
      );
      expect(
        await ids(const SgSearchFilters(chatId: 'bilal')),
        <String>{'m_voice', 'm_file'},
      );
      expect(
        await ids(const SgSearchFilters(type: SgSearchType.photo), query: 'khana'),
        <String>{'m_photo'},
      );
      final foodOnDay = await ids(
        SgSearchFilters(fromMs: fromMs, toMs: toMs),
        query: 'food',
      );
      expect(foodOnDay, contains('m_photo'));
      expect(foodOnDay, isNot(contains('m_old')));
      final voiceHits = await repo.search(
        const SgSearchRequest(
          query: '',
          filters: SgSearchFilters(type: SgSearchType.voice),
        ),
      );
      expect(voiceHits.single.kind, 'voice');

      // Hidden and hide-from-search messages stay out of filtered results.
      await ctx.addMessage('m_hidden', 'sara', 'hidden', hidden: true, createdAt: day + 5);
      await ctx.db
          .into(ctx.db.messageRules)
          .insert(
            MessageRulesCompanion.insert(
              messageId: 'm_plain',
              chatId: 'sara',
              hideFromSearch: const Value(true),
              createdAtMs: 1,
              updatedAtMs: 1,
            ),
          );
      final afterRules = await ids(
        const SgSearchFilters(person: 'sara'),
      );
      expect(afterRules, isNot(contains('m_hidden')));
      expect(afterRules, isNot(contains('m_plain')));
    } finally {
      await ctx.dispose();
    }
  });

  test('MSG-22 natural phrases parse people, types, links, dates and leftovers', () async {
    final now = DateTime(2027, 1, 1, 10).millisecondsSinceEpoch;
    final eid = sgParseNaturalSearch('photos from Ayesha last Eid', nowMs: now);
    expect(eid.query, '');
    expect(eid.filters.type, SgSearchType.photo);
    expect(eid.filters.person, 'Ayesha');
    expect(eid.understood, contains('lastEid'));
    final eidRange = sgLastEidRange(DateTime.fromMillisecondsSinceEpoch(now));
    expect(eid.filters.fromMs, eidRange.$1);
    expect(
      DateTime.fromMillisecondsSinceEpoch(eidRange.$1),
      DateTime(2026, 5, 26),
    );
    final fitr = sgLastEidRange(DateTime(2026, 4, 1));
    expect(
      DateTime.fromMillisecondsSinceEpoch(fitr.$1),
      DateTime(2026, 3, 19),
    );

    final voice = sgParseNaturalSearch('voice notes today', nowMs: now);
    expect(voice.query, '');
    expect(voice.filters.type, SgSearchType.voice);
    final today = sgLocalDayRange(DateTime(2027, 1, 1, 10));
    expect(voice.filters.fromMs, today.$1);
    expect(voice.filters.toMs, today.$2);

    final file = sgParseNaturalSearch('file menu', nowMs: now);
    expect(file.filters.type, SgSearchType.file);
    expect(file.query, 'menu');

    final link = sgParseNaturalSearch('link from Sara', nowMs: now);
    expect(link.filters.hasLink, isTrue);
    expect(link.filters.person, 'Sara');

    final week = sgParseNaturalSearch('khana last week', nowMs: now);
    expect(week.query, 'khana');
    expect(week.filters.fromMs, isNotNull);
    expect(week.filters.toMs, today.$2);

    final yesterday = sgParseNaturalSearch('کل', nowMs: now);
    expect(yesterday.query, '');
    expect(
      DateTime.fromMillisecondsSinceEpoch(yesterday.filters.fromMs!),
      DateTime(2026, 12, 31),
    );
  });

  test('MSG-22 saved searches save, pin to Today, unpin and delete', () async {
    final ctx = await _Db.open();
    try {
      final repo = ctx.repository;
      await repo.saveSearch(
        SgSavedSearch(
          id: 's1',
          name: 'Food links',
          query: 'khana',
          filters: const SgSearchFilters(hasLink: true, type: SgSearchType.text),
          createdAtMs: 100,
        ),
      );
      await repo.saveSearch(
        const SgSavedSearch(
          id: 's2',
          name: 'Sara photos',
          query: '',
          filters: SgSearchFilters(person: 'Sara', type: SgSearchType.photo),
          pinnedToToday: true,
          createdAtMs: 200,
        ),
      );
      var list = await repo.savedSearches();
      expect(list.map((item) => item.id).toList(), <String>['s2', 's1']);
      expect(list.first.pinnedToToday, isTrue);
      expect(
        list.last.filters,
        const SgSearchFilters(hasLink: true, type: SgSearchType.text),
      );
      expect(list.first.filters.type, SgSearchType.photo);

      await repo.setSavedSearchPinned('s1', pinned: true);
      list = await repo.savedSearches();
      expect(list.firstWhere((item) => item.id == 's1').pinnedToToday, isTrue);
      expect(
        list.where((item) => item.pinnedToToday).map((item) => item.id).toSet(),
        <String>{'s1', 's2'},
      );
      await repo.setSavedSearchPinned('s1', pinned: false);
      list = await repo.savedSearches();
      expect(list.first.id, 's2');
      expect(list.last.id, 's1');
      await repo.deleteSavedSearch('s2');
      list = await repo.savedSearches();
      expect(list.map((item) => item.id).toList(), <String>['s1']);
    } finally {
      await ctx.dispose();
    }
  });

  test('MSG-22 EXP-05 emoji meanings, skin tone, recents and stickers', () async {
    for (final query in <String>['khush', 'خوش', 'smile']) {
      final matches = sgSearchEmojiMeanings(query).map((entry) => entry.emoji).toSet();
      expect(matches, containsAll(<String>['😍', '😊']), reason: query);
    }
    expect(sgApplySkinTone('👍', SgEmojiSkinTone.medium), '👍🏽');
    expect(sgApplySkinTone('👍', SgEmojiSkinTone.dark), '👍🏿');
    expect(sgApplySkinTone('👍', SgEmojiSkinTone.defaultTone), '👍');
    expect(sgApplySkinTone('❤️', SgEmojiSkinTone.dark), '❤️');
    expect(sgApplySkinTone('👍🏽', SgEmojiSkinTone.dark), '👍🏽');

    var recents = sgRecordEmojiRecent(const <String>[], '❤️');
    recents = sgRecordEmojiRecent(recents, '😂');
    recents = sgRecordEmojiRecent(recents, '❤️');
    expect(recents, <String>['❤️', '😂']);
    final many = List<String>.generate(30, (index) => 'e$index');
    final capped = sgRecordEmojiRecent(many, 'top', max: 24);
    expect(capped.length, 24);
    expect(capped.first, 'top');

    const catalog = <SgStickerMeaning>[
      SgStickerMeaning(
        id: 'st_eid',
        packId: 'p1',
        preview: '🌙',
        english: <String>['eid', 'celebrate'],
        urdu: <String>['عید'],
        romanUrdu: <String>['eid', 'mubarak'],
      ),
      SgStickerMeaning(
        id: 'st_tea',
        packId: 'p1',
        preview: '☕',
        english: <String>['tea'],
        urdu: <String>['چائے'],
        romanUrdu: <String>['chai'],
      ),
    ];
    expect(sgSearchStickersIn(catalog, 'mubarak').single.id, 'st_eid');
    expect(sgSearchStickersIn(catalog, 'عید').single.id, 'st_eid');
    expect(sgSearchStickersIn(catalog, 'chai').single.id, 'st_tea');
    expect(sgSearchStickersIn(catalog, ''), hasLength(2));
    expect(sgSearchStickersIn(catalog, 'zzz'), isEmpty);

    final bridge = RecordingPlatformBridge();
    final store = SgBridgeEmojiPrefsStore(bridge);
    expect(await store.loadRecents(), isEmpty);
    expect(await store.loadSkinTone(), SgEmojiSkinTone.defaultTone);
    await store.saveRecents(<String>['❤️', '😂']);
    await store.saveSkinTone(SgEmojiSkinTone.dark);
    expect(bridge.writes[SgSettingKeys.emojiRecents], '❤️,😂');
    expect(bridge.writes[SgSettingKeys.emojiSkinTone], 'dark');
    expect(await store.loadRecents(), <String>['❤️', '😂']);
    expect(await store.loadSkinTone(), SgEmojiSkinTone.dark);
  });

  test('LOC-13 STL-07 Pakistani formats, pieces and the platform setting', () async {
    final bridge = RecordingPlatformBridge();
    expect(await sgReadPakistaniFormats(bridge), isTrue);
    await sgWritePakistaniFormats(bridge, false);
    expect(bridge.writes[SgSettingKeys.pakistaniFormats], 'off');
    expect(await sgReadPakistaniFormats(bridge), isFalse);
    await sgWritePakistaniFormats(bridge, true);
    expect(await sgReadPakistaniFormats(bridge), isTrue);
    expect(await sgReadPakistaniFormats(null), isTrue);

    expect(sgMaskCnic('35202-1234567-8'), '35202-*******-8');
    expect(sgMaskCnic('3520212345678'), '35202-*******-8');
    expect(sgMaskCnic('hello'), 'hello');

    expect(sgFormatPakMobile('03001234567'), '0300-1234567');
    expect(sgFormatPakMobile('3212345678'), '0321-2345678');
    expect(sgFormatPakMobile('03212345678'), '0321-2345678');
    expect(sgFormatPakMobile('+923001234567'), '0300-1234567');
    expect(sgFormatPakMobile('923001234567'), '0300-1234567');
    expect(sgFormatPakMobile('12345'), '12345');

    expect(sgRupeesInUrduWords(0), 'صفر روپے');
    expect(sgRupeesInUrduWords(1), 'ایک روپیہ');
    expect(sgRupeesInUrduWords(1234), 'ایک ہزار دو سو چونتیس روپے');
    expect(sgRupeesInUrduWords(100000), 'ایک لاکھ روپے');
    expect(sgRupeesInUrduWords(-2500), 'منفی دو ہزار پانچ سو روپے');
    expect(
      sgRupeesInUrduWords(12345678),
      'ایک کروڑ تئیس لاکھ پینتالیس ہزار چھ سو اٹھہتر روپے',
    );

    expect(sgFormatLocalDate(DateTime(2027, 1, 5), urdu: true), '5 جنوری 2027');
    expect(sgFormatLocalDate(DateTime(2027, 1, 5), urdu: false), '5 January 2027');
    expect(sgFormatLocalShortDate(DateTime(2027, 1, 5)), '05/01/2027');
  });
}
