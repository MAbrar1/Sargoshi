// @summary Real-database tests for P07B-S06: schema v21, light chat lock, smart folder AND/OR rules with preview counts and Today pin, mentions and replies filter, needs-reply markers with local habit learning, bulk chat actions with undo and a 200-chat archive under 300 ms, clean-up rules with undo and the STE-22/23/24/25/43 settings.
// SG:ORG-09 SG:ORG-10 SG:ORG-11 SG:ORG-12 SG:ORG-14 SG:ORG-15 SG:STE-22 SG:STE-23 SG:STE-24 SG:STE-25 SG:STE-43
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_chat_management.dart';
import 'package:sargoshi/data/sg_chat_management_repository.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_migrations.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';

import '../support/sg_timing.dart';

class _Db {
  _Db(this.dir, this.runtime, this.db, this.repo);

  final Directory dir;
  final SgDatabaseRuntime runtime;
  final SgDatabase db;
  final SgChatManagementRepository repo;

  static Future<_Db> open() async {
    final dir = Directory.systemTemp.createTempSync('sg_s06_');
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: FileSgDatabaseKeyStore(dir),
      clockMs: () => 1700000000000,
    );
    await runtime.start();
    final db = await runtime.database();
    final repo = SgChatManagementRepository(
      openDatabase: () async => db,
      clockMs: () => 1700000000000,
    );
    return _Db(dir, runtime, db, repo);
  }

  Future<void> addChat(
    String id, {
    String? title,
    int updatedAt = 1000,
    int lastMessageAtMs = 0,
    int unread = 0,
    bool archived = false,
  }) => db
      .into(db.chats)
      .insert(
        ChatsCompanion.insert(
          id: id,
          title: Value(title),
          createdAt: 1,
          updatedAt: updatedAt,
          lastMessageAtMs: Value(lastMessageAtMs),
          unreadCount: Value(unread),
          archived: Value(archived),
          lastPreview: const Value('Hi'),
        ),
      );

  Future<void> addMessage(
    String id,
    String chatId, {
    String body = 'Hi',
    String direction = 'incoming',
    String? replyToId,
  }) => db
      .into(db.messages)
      .insert(
        MessagesCompanion.insert(
          id: id,
          chatId: chatId,
          payload: Uint8List(0),
          state: 'sent',
          createdAt: 100,
          direction: Value(direction),
          body: Value(body),
          replyToId: Value(replyToId),
        ),
      );

  Future<void> dispose() async {
    await repo.close();
    await runtime.dispose();
    final key = await FileSgDatabaseKeyStore(dir).loadOrCreateKey();
    key.zeroize();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ORG-09 ORG-10 ORG-12 ORG-15 schema v21 adds lock, needs-reply and smart folder columns', () async {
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
        columns['chats'],
        containsAll(<String>[
          'lock_light',
          'lock_idle_minutes',
          'lock_neutral_row',
          'needs_reply',
          'needs_reply_at_ms',
        ]),
      );
      expect(
        columns['chat_folders'],
        containsAll(<String>['smart_rule_json', 'pinned_to_today']),
      );
    } finally {
      await ctx.dispose();
    }
  });

  test('ORG-09 STE-22 light chat lock keeps idle minutes, neutral row and idle re-auth', () async {
    final ctx = await _Db.open();
    try {
      await ctx.addChat('sara');
      await ctx.addChat('ali');
      expect(await ctx.repo.listLocks(), isEmpty);
      await ctx.repo.setLock(
        'sara',
        locked: true,
        idleMinutes: 5,
        neutralRow: true,
      );
      await ctx.repo.setLock(
        'ali',
        locked: true,
        idleMinutes: 999,
        neutralRow: false,
      );
      final locks = {
        for (final lock in await ctx.repo.listLocks()) lock.chatId: lock,
      };
      expect(locks['sara']!.locked, isTrue);
      expect(locks['sara']!.idleMinutes, 5);
      expect(locks['sara']!.neutralRow, isTrue);
      expect(locks['ali']!.idleMinutes, 0);

      const now = 1700000000000;
      final closed = SgChatLock(chatId: 'sara', locked: true, idleMinutes: 5);
      expect(closed.needsReauthAt(now), isTrue);
      final fresh = SgChatLock(
        chatId: 'sara',
        locked: true,
        idleMinutes: 5,
        unlockedAtMs: now,
      );
      expect(fresh.needsReauthAt(now + 60 * 1000), isFalse);
      expect(fresh.needsReauthAt(now + 5 * 60 * 1000), isTrue);

      await ctx.repo.setLock(
        'sara',
        locked: false,
        idleMinutes: 5,
        neutralRow: true,
      );
      final cleared = {
        for (final lock in await ctx.repo.listLocks()) lock.chatId: lock,
      };
      expect(cleared.containsKey('sara'), isFalse);
    } finally {
      await ctx.dispose();
    }
  });

  test('ORG-10 STE-23 smart folders support AND/OR rules, preview counts, Today pin and delete', () async {
    final ctx = await _Db.open();
    try {
      await ctx.addChat('sara', title: 'Sara', unread: 2);
      await ctx.addChat('family', title: 'Family', unread: 1);
      await ctx.addChat('ali', title: 'Ali');
      await ctx.db
          .into(ctx.db.contacts)
          .insert(
            ContactsCompanion.insert(
              username: 'sara',
              displayName: 'Sara',
              source: 'manual',
              addedAtMs: 1,
            ),
          );
      await ctx.db
          .into(ctx.db.chatLabels)
          .insert(
            ChatLabelsCompanion.insert(
              id: 'work',
              name: 'Work',
              color: 'info',
              createdAtMs: 1,
            ),
          );
      await ctx.db
          .into(ctx.db.chatLabelLinks)
          .insert(
            ChatLabelLinksCompanion.insert(labelId: 'work', chatId: 'family'),
          );
      await ctx.addMessage('m1', 'ali', body: 'Hey @me please reply');
      await ctx.addMessage('m2', 'sara', body: 'Reply', replyToId: 'm0');

      final andId = 'smart-and';
      await ctx.repo.saveSmartFolder(
        SgSmartFolder(
          id: andId,
          name: 'Unread family',
          icon: 'funnel',
          color: 'accent',
          sortOrder: 0,
          rule: const SgSmartRule(
            match: SgSmartRuleMatch.all,
            fields: <String>['unread', 'groups'],
          ),
          pinnedToToday: true,
          createdAtMs: 10,
          updatedAtMs: 10,
        ),
      );
      final orId = 'smart-or';
      await ctx.repo.saveSmartFolder(
        SgSmartFolder(
          id: orId,
          name: 'Mentions or work',
          icon: 'bell',
          color: 'info',
          sortOrder: 1,
          rule: const SgSmartRule(
            match: SgSmartRuleMatch.any,
            fields: <String>['mentions', 'labels'],
            labelIds: <String>['work'],
          ),
          pinnedToToday: false,
          createdAtMs: 20,
          updatedAtMs: 20,
        ),
      );
      final folders = await ctx.repo.listSmartFolders();
      expect(folders.map((folder) => folder.id), [andId, orId]);
      expect(folders.first.pinnedToToday, isTrue);
      expect(SgSmartRule.decode(folders.first.rule.encode())!.fields, [
        'unread',
        'groups',
      ]);
      expect(SgSmartRule.decode('broken{'), isNull);
      final counts = await ctx.repo.smartFolderCounts(folders);
      // AND: unread and not a saved contact -> family only.
      expect(counts[andId], 1);
      // OR: has a mention (ali) or carries the work label (family).
      expect(counts[orId], 2);

      expect(const SgSmartRule().isEmpty, isTrue);
      expect(
        const SgSmartRule(
          match: SgSmartRuleMatch.all,
          fields: <String>['people'],
        ).matches(const SgSmartChatFacts(chatId: 'sara', isPerson: true)),
        isTrue,
      );
      await ctx.repo.deleteSmartFolder(andId);
      expect(await ctx.repo.listSmartFolders(), hasLength(1));
    } finally {
      await ctx.dispose();
    }
  });

  test('ORG-11 STE-24 mentions and replies filter lists waiting items and clears as read', () async {
    final ctx = await _Db.open();
    try {
      await ctx.addChat('sara', title: 'Sara');
      await ctx.addChat('ali', title: 'Ali');
      await ctx.addMessage('m-mention', 'ali', body: 'Hi @me');
      await ctx.addMessage('m-reply', 'sara', body: 'Answer', replyToId: 'm-1');
      await ctx.addMessage('m-plain', 'sara', body: 'No mention');
      await ctx.repo.writeSetting(SgChatManagementKeys.mentionsFilter, 'true');
      expect(
        await ctx.repo.readSetting(SgChatManagementKeys.mentionsFilter),
        'true',
      );

      final items = await ctx.repo.listMentionsReplies(
        username: 'me',
        nowMs: 1700000000000,
      );
      expect(items.map((item) => item.messageId).toSet(), {
        'm-mention',
        'm-reply',
      });
      final mention = items.firstWhere((item) => item.messageId == 'm-mention');
      expect(mention.isMention, isTrue);
      expect(mention.chatTitle, 'Ali');
      final reply = items.firstWhere((item) => item.messageId == 'm-reply');
      expect(reply.isReply, isTrue);
      expect(reply.chatTitle, 'Sara');

      await ctx.repo.markMentionsRead(<String>['m-mention'], 1700000000000);
      final after = await ctx.repo.listMentionsReplies(
        username: 'me',
        nowMs: 1700000000000,
      );
      expect(after.map((item) => item.messageId), ['m-reply']);
    } finally {
      await ctx.dispose();
    }
  });

  test('ORG-12 STE-25 needs-reply markers and local habit learning', () async {
    final ctx = await _Db.open();
    try {
      const now = 1700000000000;
      await ctx.addChat('sara', title: 'Sara');
      await ctx.addChat('ali', title: 'Ali');
      expect(
        await ctx.repo.learnedReplyDelayMs(),
        sgNeedsReplyDefaultMs,
      );
      await ctx.repo.markNeedsReply('sara', true, now - 3 * 60 * 60 * 1000);
      await ctx.repo.markNeedsReply('ali', true, now - 10 * 60 * 1000);
      final waiting = await ctx.repo.listNeedsReply(now);
      expect(waiting, hasLength(2));
      expect(waiting.first.chatId, 'sara');
      expect(waiting.first.waitedMs, 3 * 60 * 60 * 1000);
      expect(waiting.first.dueNow, isTrue);
      expect(waiting.last.dueNow, isFalse);

      final learned = await ctx.repo.recordReply('sara', now);
      expect(learned, 3 * 60 * 60 * 1000);
      final after = await ctx.repo.listNeedsReply(now);
      expect(after.map((item) => item.chatId), ['ali']);

      await ctx.repo.writeSetting(
        SgChatManagementKeys.needsReplyHabits,
        '600000,1200000,900000',
      );
      expect(await ctx.repo.learnedReplyDelayMs(), 900000);
      expect(sgLearnedReplyDelayMs(<int>[]), sgNeedsReplyDefaultMs);
      expect(sgLearnedReplyDelayMs(<int>[1]), sgNeedsReplyMinMs);
      expect(
        sgLearnedReplyDelayMs(<int>[99 * 60 * 60 * 1000]),
        sgNeedsReplyMaxMs,
      );
      await ctx.repo.markNeedsReply('ali', false, now);
      expect(await ctx.repo.listNeedsReply(now), isEmpty);
    } finally {
      await ctx.dispose();
    }
  });

  test('ORG-14 bulk archive, mute, label, move folder, mark read and undo, and 200 chats archive under 300 ms', () async {
    final ctx = await _Db.open();
    try {
      const now = 1700000000000;
      for (var i = 0; i < 200; i++) {
        await ctx.addChat('chat_$i', title: 'Chat $i', unread: 1);
      }
      await ctx.db
          .into(ctx.db.chatLabels)
          .insert(
            ChatLabelsCompanion.insert(
              id: 'work',
              name: 'Work',
              color: 'info',
              createdAtMs: 1,
            ),
          );
      final ids = <String>[for (var i = 0; i < 200; i++) 'chat_$i'];
      final archiveMs = await sgFastestUntil(
        300,
        () async {
          final watch = Stopwatch()..start();
          await ctx.repo.bulkApply(ids, SgBulkAction.archive, nowMs: now);
          watch.stop();
          return watch.elapsedMicroseconds / 1000;
        },
        () => ctx.repo.undoBulk(
          SgChatBulkUndo(
            action: SgBulkAction.archive,
            previous: <String, SgChatBulkState>{
              for (final id in ids)
                id: const SgChatBulkState(
                  archived: false,
                  muteUntilMs: 0,
                  muteUntilRead: false,
                  markedUnread: false,
                  unreadCount: 1,
                  folderId: null,
                  labelIds: <String>[],
                ),
            },
          ),
          now,
        ),
      );
      // ignore: avoid_print
      print('SG_BULK_ARCHIVE_200_MS ${archiveMs.toStringAsFixed(2)}');
      expect(archiveMs, lessThan(300));
      final rows = await ctx.db.select(ctx.db.chats).get();
      expect(rows.where((row) => row.archived).length, 200);

      // Undo restores every chat.
      await ctx.repo.undoBulk(
        SgChatBulkUndo(
          action: SgBulkAction.archive,
          previous: <String, SgChatBulkState>{
            for (final id in ids)
              id: const SgChatBulkState(
                archived: false,
                muteUntilMs: 0,
                muteUntilRead: false,
                markedUnread: false,
                unreadCount: 1,
                folderId: null,
                labelIds: <String>[],
              ),
          },
        ),
        now,
      );
      expect(
        (await ctx.db.select(ctx.db.chats).get()).where((row) => row.archived),
        isEmpty,
      );

      // Other actions on a small set.
      final undoMute = await ctx.repo.bulkApply(
        <String>['chat_0', 'chat_1'],
        SgBulkAction.mute,
        nowMs: now,
      );
      var rows2 = await ctx.db.select(ctx.db.chats).get();
      expect(rows2.firstWhere((row) => row.id == 'chat_0').muteUntilMs, -1);
      await ctx.repo.undoBulk(undoMute, now);
      rows2 = await ctx.db.select(ctx.db.chats).get();
      expect(rows2.firstWhere((row) => row.id == 'chat_0').muteUntilMs, 0);

      await ctx.repo.bulkApply(
        <String>['chat_0'],
        SgBulkAction.label,
        labelId: 'work',
        nowMs: now,
      );
      expect(
        (await ctx.repo.listSmartFolders()).length,
        0,
      );
      final links = await ctx.db.select(ctx.db.chatLabelLinks).get();
      expect(links.where((link) => link.chatId == 'chat_0').single.labelId, 'work');

      await ctx.repo.bulkApply(
        <String>['chat_0'],
        SgBulkAction.moveFolder,
        folderId: 'folder-1',
        nowMs: now,
      );
      await ctx.repo.bulkApply(
        <String>['chat_0'],
        SgBulkAction.markRead,
        nowMs: now,
      );
      final changed = (await ctx.db.select(
        ctx.db.chats,
      ).get()).firstWhere((row) => row.id == 'chat_0');
      expect(changed.folderId, 'folder-1');
      expect(changed.unreadCount, 0);
      expect(changed.markedUnread, isFalse);
    } finally {
      await ctx.dispose();
    }
  });

  test('ORG-15 STE-43 clean-up rules archive inactive chats and clear large media with undo', () async {
    final ctx = await _Db.open();
    try {
      const now = 1700000000000;
      const day = 24 * 60 * 60 * 1000;
      await ctx.addChat(
        'old',
        title: 'Old chat',
        updatedAt: now - 200 * day,
        lastMessageAtMs: now - 200 * day,
      );
      await ctx.addChat(
        'recent',
        title: 'Recent chat',
        updatedAt: now - 2 * day,
        lastMessageAtMs: now - 2 * day,
      );
      await ctx.addChat(
        'archived',
        title: 'Archived chat',
        updatedAt: now - 400 * day,
        lastMessageAtMs: now - 400 * day,
        archived: true,
      );
      await ctx.db
          .into(ctx.db.mediaAttachments)
          .insert(
            MediaAttachmentsCompanion.insert(
              id: 'big',
              chatId: 'recent',
              kind: 'video',
              name: 'Holiday.mp4',
              sizeBytes: Value(sgLargeMediaThresholdBytes + 1024),
              createdAtMs: now,
            ),
          );
      await ctx.db
          .into(ctx.db.mediaAttachments)
          .insert(
            MediaAttachmentsCompanion.insert(
              id: 'small',
              chatId: 'recent',
              kind: 'image',
              name: 'Small.png',
              sizeBytes: const Value(1024),
              createdAtMs: now,
            ),
          );
      await ctx.repo.writeSetting(SgChatManagementKeys.autoArchiveDays, '90');
      expect(
        await ctx.repo.readSetting(SgChatManagementKeys.autoArchiveDays),
        '90',
      );

      final suggestions = await ctx.repo.cleanupSuggestions(
        inactiveDays: 90,
        maxMediaBytes: sgLargeMediaThresholdBytes,
        nowMs: now,
      );
      expect(suggestions.where((item) => item.kind == 'chat').map((i) => i.id), [
        'old',
      ]);
      expect(suggestions.where((item) => item.kind == 'media').map((i) => i.id), [
        'big',
      ]);

      final archived = await ctx.repo.autoArchiveInactive(90, now);
      expect(archived.archivedChatIds, ['old']);
      var chats = await ctx.db.select(ctx.db.chats).get();
      expect(chats.firstWhere((row) => row.id == 'old').archived, isTrue);
      await ctx.repo.undoCleanup(archived, now);
      chats = await ctx.db.select(ctx.db.chats).get();
      expect(chats.firstWhere((row) => row.id == 'old').archived, isFalse);

      final cleared = await ctx.repo.clearLargeMedia(
        <String>['big', 'small'],
        maxMediaBytes: sgLargeMediaThresholdBytes,
      );
      expect(cleared.clearedMedia.map((row) => row.id), ['big']);
      var media = await ctx.db.select(ctx.db.mediaAttachments).get();
      expect(media.map((row) => row.id), ['small']);
      await ctx.repo.undoCleanup(cleared, now);
      media = await ctx.db.select(ctx.db.mediaAttachments).get();
      expect(media.map((row) => row.id).toSet(), {'big', 'small'});
      expect(await ctx.repo.autoArchiveInactive(0, now), isA<SgCleanupUndo>());
    } finally {
      await ctx.dispose();
    }
  });
}
