// @summary Real-database tests for P07B-S04: schema v19 (thread_root_id, kept_copy, message_edits, message_threads, keep_requests, message_links), Keep this message approval/decline and survival past expiry and delete-after-read, edit history versions and word-level diff, side threads reply/follow/unread/inbox, forwarding clearing thread/keep, private message links, and the STE-16/17/18 settings.
// SG:MSG-23 SG:MSG-24 SG:MSG-25 SG:MSG-30 SG:STE-16 SG:STE-17 SG:STE-18
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_migrations.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_message_structure.dart';
import 'package:sargoshi/data/sg_message_structure_repository.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/data/sg_messaging_repository.dart';
import 'package:sargoshi/data/sg_outbox_delivery.dart';
import 'package:sargoshi/data/sg_quick_tools.dart';
import 'package:sargoshi/data/sg_ratchet_sealer.dart';
import 'package:sargoshi/data/sg_contacts.dart';
import 'package:sargoshi/data/sg_rule_queries.dart' as queries;
import 'package:sargoshi/data/sg_transport.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../support/sg_test_support.dart';

class _TraceSender implements SgRelaySender {
  final List<String> sent = <String>[];

  @override
  Future<void> sendEnvelope({
    required String username,
    required String deviceId,
    required String messageId,
    required Uint8List payload,
  }) async {
    sent.add(messageId);
  }

  @override
  Future<void> close() async {}
}

class _PlainSealer implements SgEnvelopeSealer {
  @override
  Future<Uint8List> seal({
    required String peerUsername,
    required String peerDeviceId,
    required Uint8List plaintext,
  }) async => Uint8List.fromList(plaintext);

  @override
  Future<Uint8List> open({
    required String peerUsername,
    required String peerDeviceId,
    required Uint8List envelope,
  }) async => Uint8List.fromList(envelope);

  @override
  Future<void> confirmDelivered({
    required String peerUsername,
    required String peerDeviceId,
  }) async {}
}

class _Db {
  _Db(this.dir, this.runtime, this.db, this.repository);

  final Directory dir;
  final SgDatabaseRuntime runtime;
  final SgDatabase db;
  final SgMessageStructureRepository repository;

  static Future<_Db> open() async {
    final dir = Directory.systemTemp.createTempSync('sg_s04_');
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: FileSgDatabaseKeyStore(dir),
      clockMs: () => 1700000000000,
    );
    await runtime.start();
    final db = await runtime.database();
    final repository = SgMessageStructureRepository(openDatabase: () async => db);
    return _Db(dir, runtime, db, repository);
  }

  Future<void> addChat(String id, String title) => db
      .into(db.chats)
      .insert(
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
    String direction = 'incoming',
    String actor = 'other',
  }) => db
      .into(db.messages)
      .insert(
        MessagesCompanion.insert(
          id: id,
          chatId: chatId,
          payload: Uint8List(0),
          state: 'sent',
          createdAt: createdAt,
          direction: Value(direction),
          actor: Value(actor),
          body: Value(body),
        ),
      );

  SgMessagingRepository messaging() => SgMessagingRepository(
    openDatabase: () async => db,
    sender: _TraceSender(),
    targetResolver: (_) async =>
        const SgOutboxTarget(username: 'bob', deviceId: 'dev-b'),
    sealer: _PlainSealer(),
    clockMs: () => 1700000000000,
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

  test('MSG-23 MSG-24 MSG-25 MSG-30 schema v19 adds structure columns and tables', () async {
    final ctx = await _Db.open();
    try {
      expect(sgDatabaseSchemaVersion, 21);
      final version = await ctx.db
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(version.data.values.first, 21);
      final columns = await ctx.db.schemaColumns();
      expect(columns.keys.toSet(), sgExpectedSchemaColumns.keys.toSet());
      expect(columns['messages'], containsAll(<String>['thread_root_id', 'kept_copy']));
      expect(
        columns['message_edits'],
        <String>{'message_id', 'chat_id', 'version', 'body', 'edited_at_ms'},
      );
      expect(
        columns['message_threads'],
        <String>{
          'root_message_id',
          'chat_id',
          'followed',
          'last_read_at_ms',
          'created_at_ms',
          'updated_at_ms',
        },
      );
      expect(
        columns['keep_requests'],
        <String>{
          'id',
          'message_id',
          'chat_id',
          'asked_by',
          'duration_seconds',
          'asked_at_ms',
          'expires_at_ms',
          'state',
          'decided_at_ms',
        },
      );
      expect(
        columns['message_links'],
        <String>{'token', 'chat_id', 'message_id', 'created_by', 'created_at_ms'},
      );
      expect(sgMigrationV18ToV19Statements, isNotEmpty);
      final indexes = await ctx.db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'index' "
            "AND name = 'idx_messages_thread_root'",
          )
          .get();
      expect(indexes, hasLength(1));
    } finally {
      await ctx.dispose();
    }
  });

  test('MSG-23 keep consent: ask, approve, kept copy survives expiry and delete-after-read; decline leaves it', () async {
    final ctx = await _Db.open();
    try {
      await ctx.addChat('sara', 'Sara Khan');
      await ctx.addMessage('m_keep', 'sara', 'burn after reading');
      await ctx.addMessage('m_no', 'sara', 'stays gone');
      await ctx.db
          .into(ctx.db.messageRules)
          .insert(
            MessageRulesCompanion.insert(
              messageId: 'm_keep',
              chatId: 'sara',
              expireAfterSeconds: const Value(3600),
              createdAtMs: 1,
              updatedAtMs: 1,
            ),
          );
      await ctx.db
          .into(ctx.db.messageRules)
          .insert(
            MessageRulesCompanion.insert(
              messageId: 'm_no',
              chatId: 'sara',
              deleteAfterRead: const Value(true),
              createdAtMs: 1,
              updatedAtMs: 1,
            ),
          );
      final repo = ctx.repository;

      // Sender asks for 7 days. A second ask returns the pending request.
      final asked = await repo.requestKeep(
        chatId: 'sara',
        messageId: 'm_keep',
        durationSeconds: sgKeepDurationSeconds.first,
        nowMs: 5000,
        fromOther: true,
      );
      expect(asked.askedBy, 'other');
      expect(asked.isPending, isTrue);
      expect(asked.durationSeconds, 7 * 24 * 60 * 60);
      expect(asked.expiresAtMs, 5000 + 7 * 24 * 60 * 60 * 1000);
      final again = await repo.requestKeep(
        chatId: 'sara',
        messageId: 'm_keep',
        durationSeconds: 0,
        nowMs: 6000,
        fromOther: true,
      );
      expect(again.id, asked.id);

      // This device approves: kept copy is marked on the message.
      final approved = await repo.decideKeep(
        asked.id,
        approve: true,
        nowMs: 7000,
      );
      expect(approved!.isApproved, isTrue);
      expect(approved.decidedAtMs, 7000);
      final row = await (ctx.db.select(
        ctx.db.messages,
      )..where((t) => t.id.equals('m_keep'))).getSingle();
      expect(row.keptCopy, isTrue);

      // Expiry and delete-after-read skip the kept copy.
      await ctx.db
          .update(ctx.db.messages)
          .write(const MessagesCompanion(readAt: Value(7000)));
      expect(await queries.sgEnforceExpiry(ctx.db, nowMs: 99999999), 0);
      expect(await queries.sgEnforceDeleteAfterRead(ctx.db), 1);
      final kept = await (ctx.db.select(
        ctx.db.messages,
      )..where((t) => t.id.equals('m_keep'))).getSingle();
      final gone = await (ctx.db.select(
        ctx.db.messages,
      )..where((t) => t.id.equals('m_no'))).getSingle();
      expect(kept.hidden, isFalse);
      expect(gone.hidden, isTrue);
      expect(queries.sgNextRuleExpiryMs(ctx.db, 'sara'), completion(isNot(1000)));

      // Decline: state recorded, message stays as it was.
      await ctx.addMessage('m_decl', 'sara', 'please no');
      final declAsk = await repo.requestKeep(
        chatId: 'sara',
        messageId: 'm_decl',
        durationSeconds: 0,
        nowMs: 8000,
        fromOther: true,
      );
      final declined = await repo.decideKeep(
        declAsk.id,
        approve: false,
        nowMs: 9000,
      );
      expect(declined!.state, SgKeepRequestState.declined);
      final declRow = await (ctx.db.select(
        ctx.db.messages,
      )..where((t) => t.id.equals('m_decl'))).getSingle();
      expect(declRow.keptCopy, isFalse);
      final loaded = await repo.loadKeepRequest('m_decl');
      expect(loaded!.state, SgKeepRequestState.declined);

      // The asker cannot approve their own request; the sender's answer is
      // recorded separately, and a decided request never changes again.
      await ctx.addMessage('m_self', 'sara', 'my own ask');
      final selfAsk = await repo.requestKeep(
        chatId: 'sara',
        messageId: 'm_self',
        durationSeconds: sgKeepDurationSeconds.first,
        nowMs: 12000,
      );
      expect(selfAsk.askedBySelf, isTrue);
      await expectLater(
        repo.decideKeep(selfAsk.id, approve: true, nowMs: 13000),
        throwsA(
          isA<SgStructureException>().having(
            (error) => error.code,
            'code',
            'not_decider',
          ),
        ),
      );
      final recorded = await repo.recordKeepDecision(
        'm_self',
        approve: true,
        nowMs: 13000,
      );
      expect(recorded!.isApproved, isTrue);
      final againDecided = await repo.decideKeep(
        selfAsk.id,
        approve: false,
        nowMs: 14000,
      );
      expect(againDecided!.isApproved, isTrue);

      // A deleted message cannot be kept and a pending request cannot revive it.
      await ctx.addMessage('m_deleted', 'sara', 'gone');
      await ctx.db
          .into(ctx.db.messages)
          .insert(
            MessagesCompanion.insert(
              id: 'del_ctrl_keep',
              chatId: 'sara',
              payload: Uint8List(0),
              state: 'sent',
              createdAt: 15000,
              kind: Value(SgMessageKind.delete.wireValue),
              targetId: const Value('m_deleted'),
            ),
          );
      await expectLater(
        repo.requestKeep(
          chatId: 'sara',
          messageId: 'm_deleted',
          durationSeconds: 0,
          nowMs: 16000,
        ),
        throwsA(
          isA<SgStructureException>().having(
            (error) => error.code,
            'code',
            'message_not_found',
          ),
        ),
      );

      // A kept copy survives until its approved duration ends, then the rule
      // hides the message again.
      await ctx.addMessage('m_timed', 'sara', 'keep then expire');
      await ctx.db
          .into(ctx.db.messageRules)
          .insert(
            MessageRulesCompanion.insert(
              messageId: 'm_timed',
              chatId: 'sara',
              expireAfterSeconds: const Value(3600),
              createdAtMs: 1,
              updatedAtMs: 1,
            ),
          );
      final timedAsk = await repo.requestKeep(
        chatId: 'sara',
        messageId: 'm_timed',
        durationSeconds: sgKeepDurationSeconds.first,
        nowMs: 1000,
        fromOther: true,
      );
      await repo.decideKeep(timedAsk.id, approve: true, nowMs: 2000);
      final keepEnd = 2000 + 7 * 24 * 60 * 60 * 1000;
      expect(
        await queries.sgExpireKeptCopies(ctx.db, nowMs: keepEnd - 1),
        0,
      );
      expect(
        await queries.sgEnforceExpiry(
          ctx.db,
          nowMs: keepEnd - 1,
          chatId: 'sara',
        ),
        0,
      );
      expect(await queries.sgExpireKeptCopies(ctx.db, nowMs: keepEnd), 1);
      expect(
        await queries.sgEnforceExpiry(ctx.db, nowMs: keepEnd, chatId: 'sara'),
        1,
      );
      final timedRow = await (ctx.db.select(
        ctx.db.messages,
      )..where((t) => t.id.equals('m_timed'))).getSingle();
      expect(timedRow.keptCopy, isFalse);
      expect(timedRow.hidden, isTrue);

      // Forever request has no expiry moment.
      await ctx.addMessage('m_forever', 'sara', 'keep me');
      final forever = await repo.requestKeep(
        chatId: 'sara',
        messageId: 'm_forever',
        durationSeconds: 0,
        nowMs: 10000,
        fromOther: true,
      );
      expect(forever.isForever, isTrue);
      expect(forever.expiresAtMs, 0);

      // STE-17 Never blocks the sender-initiated request path.
      await repo.setKeepAllowed('sara', false);
      expect(await repo.keepAllowed('sara'), isFalse);
      await expectLater(
        repo.requestKeep(
          chatId: 'sara',
          messageId: 'm_forever',
          durationSeconds: 0,
          nowMs: 11000,
        ),
        throwsA(
          isA<SgStructureException>().having(
            (error) => error.code,
            'code',
            'keep_disabled',
          ),
        ),
      );
      await repo.setKeepAllowed('sara', true);
      expect(await repo.keepAllowed('sara'), isTrue);
    } finally {
      await ctx.dispose();
    }
  });

  test('MSG-24 edit history: versions are recorded and word diff marks changed words', () async {
    final ctx = await _Db.open();
    try {
      await ctx.addChat('sara', 'Sara Khan');
      await ctx.addMessage('m_edit', 'sara', 'meet me at five', direction: 'outgoing', actor: 'self');
      // STE-16 is Off by default, so an edit before enabling keeps no history.
      await sgRecordMessageEditVersion(
        ctx.db,
        messageId: 'm_edit',
        newBody: 'meet me at six',
        nowMs: 150,
      );
      expect(await ctx.repository.loadEdits('m_edit'), isEmpty);
      await ctx.repository.setEditHistoryEnabled('sara', true);
      await sgRecordMessageEditVersion(
        ctx.db,
        messageId: 'm_edit',
        newBody: 'meet me at six',
        nowMs: 200,
      );
      await (ctx.db.update(ctx.db.messages)..where((t) => t.id.equals('m_edit')))
          .write(
            const MessagesCompanion(
              body: Value('meet me at six'),
              editedAt: Value(200),
            ),
          );
      await sgRecordMessageEditVersion(
        ctx.db,
        messageId: 'm_edit',
        newBody: 'meet me at six pm',
        nowMs: 300,
      );
      await (ctx.db.update(ctx.db.messages)..where((t) => t.id.equals('m_edit')))
          .write(
            const MessagesCompanion(
              body: Value('meet me at six pm'),
              editedAt: Value(300),
            ),
          );
      final versions = await ctx.repository.loadEdits('m_edit');
      expect(versions.map((edit) => edit.version).toList(), <String>['1', '2'].map(int.parse).toList());
      expect(versions.first.body, 'meet me at five');

      // Same body records nothing.
      await sgRecordMessageEditVersion(
        ctx.db,
        messageId: 'm_edit',
        newBody: 'meet me at six pm',
        nowMs: 400,
      );
      expect(await ctx.repository.loadEdits('m_edit'), hasLength(2));

      final diff = sgWordDiff('meet me at five', 'meet me at six pm');
      expect(
        diff.before.where((part) => part.changed).map((part) => part.text).toList(),
        <String>['five'],
      );
      expect(
        diff.after.where((part) => part.changed).map((part) => part.text).toList(),
        <String>['six pm'],
      );
      expect(diff.before.where((part) => !part.changed).map((part) => part.text).join(' '), 'meet me at');
      expect(sgWordDiff('', 'new words').after.single.changed, isTrue);
      expect(sgWordDiff('same', 'same').before.single.changed, isFalse);

      // Turning STE-16 off erases the stored versions.
      await ctx.repository.setEditHistoryEnabled('sara', false);
      expect(await ctx.repository.editHistoryEnabled('sara'), isFalse);
      expect(await ctx.repository.loadEdits('m_edit'), isEmpty);
      // A message delete also erases its edit history.
      await ctx.repository.setEditHistoryEnabled('sara', true);
      await sgRecordMessageEditVersion(
        ctx.db,
        messageId: 'm_edit',
        newBody: 'deleted later',
        nowMs: 500,
      );
      expect(await ctx.repository.loadEdits('m_edit'), hasLength(1));
      final messaging = ctx.messaging();
      addTearDown(messaging.close);
      await messaging.sendControl(
        SgStoredMessage(
          id: 'ctrl_del_edit',
          chatId: 'sara',
          direction: SgMessageDirection.outgoing,
          kind: SgMessageKind.delete,
          body: '',
          state: SgMessageState.pending,
          createdAtMs: 600,
          targetId: 'm_edit',
          actor: 'self',
        ),
        nowMs: 600,
      );
      expect(await ctx.repository.loadEdits('m_edit'), isEmpty);
      await ctx.repository.setEditHistoryEnabled('sara', false);
      expect(await ctx.repository.editHistoryEnabled('sara'), isFalse);
    } finally {
      await ctx.dispose();
    }
  });

  test('MSG-25 threads: replies leave the main timeline, counts/unread/participants/follow/inbox work', () async {
    final ctx = await _Db.open();
    try {
      await ctx.addChat('sara', 'Sara Khan');
      await ctx.addMessage('m_root', 'sara', 'dinner plan', createdAt: 100);
      final repo = ctx.repository;

      final reply1 = await repo.sendThreadReply(
        'sara',
        'm_root',
        'I can bring dessert',
        nowMs: 200,
      );
      expect(reply1.threadRootId, 'm_root');
      expect(reply1.body, 'I can bring dessert');
      await repo.sendThreadReply('sara', 'm_root', 'works for me', nowMs: 300);
      await expectLater(
        repo.sendThreadReply('sara', 'm_root', '   ', nowMs: 400),
        throwsA(isA<SgStructureException>()),
      );
      await expectLater(
        repo.sendThreadReply('sara', 'missing', 'hello', nowMs: 400),
        throwsA(
          isA<SgStructureException>().having(
            (error) => error.code,
            'code',
            'thread_not_found',
          ),
        ),
      );

      // Main timeline hides thread replies; side thread holds them.
      final main = await ctx.messaging().loadMessages('sara');
      expect(main.map((message) => message.id).toList(), <String>['m_root']);
      final view = await repo.loadThread('sara', 'm_root');
      expect(view!.replies, hasLength(2));
      expect(view.root!.id, 'm_root');
      expect(view.followed, isTrue);
      expect(view.participants, containsAll(<String>['self', 'sara']));

      final summary = (await repo.loadThreadSummaries('sara'))['m_root']!;
      expect(summary.replyCount, 2);
      expect(summary.followed, isTrue);
      expect(summary.lastReplyAtMs, 300);

      // Incoming reply marks the thread unread until read.
      await ctx.addMessage(
        'th_in',
        'sara',
        'see you there',
        createdAt: 500,
        direction: 'incoming',
        actor: 'other',
      );
      await (ctx.db.update(ctx.db.messages)..where((t) => t.id.equals('th_in')))
          .write(const MessagesCompanion(threadRootId: Value('m_root')));
      var unread = (await repo.loadThreadSummaries('sara'))['m_root']!;
      expect(unread.unread, isTrue);
      await repo.markThreadRead('sara', 'm_root', nowMs: 600);
      unread = (await repo.loadThreadSummaries('sara'))['m_root']!;
      expect(unread.unread, isFalse);

      // Inbox gathers followed threads.
      await ctx.addMessage('m_root2', 'sara', 'second topic');
      await repo.sendThreadReply('sara', 'm_root2', 'reply', nowMs: 700);
      await repo.followThread('sara', 'm_root2', false, nowMs: 700);
      var inbox = await repo.listFollowedThreads();
      expect(inbox.map((item) => item.rootMessageId).toList(), <String>['m_root']);
      expect(inbox.single.chatTitle, 'Sara Khan');
      expect(inbox.single.rootPreview, 'dinner plan');
      expect(inbox.single.replyCount, 3);
      await repo.followThread('sara', 'm_root2', true, nowMs: 800);
      inbox = await repo.listFollowedThreads();
      expect(inbox.map((item) => item.rootMessageId).toSet(), <String>{'m_root', 'm_root2'});

      // Message Rules lock keeps thread bodies and the inbox preview hidden.
      await ctx.db
          .into(ctx.db.messageRules)
          .insert(
            MessageRulesCompanion.insert(
              messageId: 'm_root',
              chatId: 'sara',
              requireUnlock: const Value(true),
              createdAtMs: 1,
              updatedAtMs: 1,
            ),
          );
      final lockedView = await repo.loadThread('sara', 'm_root');
      expect(lockedView!.lockedIds, contains('m_root'));
      final lockedInbox = await repo.listFollowedThreads();
      final lockedItem = lockedInbox.firstWhere(
        (item) => item.rootMessageId == 'm_root',
      );
      expect(lockedItem.rootLocked, isTrue);
      expect(lockedItem.rootPreview, isEmpty);

      // Following a missing root fails instead of creating an orphan thread.
      await expectLater(
        repo.followThread('sara', 'missing_root', true, nowMs: 900),
        throwsA(
          isA<SgStructureException>().having(
            (error) => error.code,
            'code',
            'thread_not_found',
          ),
        ),
      );
    } finally {
      await ctx.dispose();
    }
  });

  test('MSG-25 threads and keeps stay out of forwards; forwarding clears the thread root', () async {
    final ctx = await _Db.open();
    try {
      await ctx.addChat('sara', 'Sara Khan');
      await ctx.addChat('bilal', 'Bilal');
      await ctx.addMessage('m_root', 'sara', 'dinner plan', createdAt: 100);
      final reply = await ctx.repository.sendThreadReply(
        'sara',
        'm_root',
        'secret side note',
        nowMs: 200,
      );

      // A forwarded copy of a thread reply goes to another chat as a normal
      // message: thread root and kept flag are cleared.
      final messaging = ctx.messaging();
      addTearDown(messaging.close);
      await messaging.forwardMessage(
        SgStoredMessage(
          id: 'fwd_1',
          chatId: 'bilal',
          direction: reply.direction,
          kind: reply.kind,
          body: reply.body,
          state: reply.state,
          createdAtMs: reply.createdAtMs,
          threadRootId: 'm_root',
          keptCopy: true,
        ),
        nowMs: 900,
      );
      final forwarded = await (ctx.db.select(
        ctx.db.messages,
      )..where((t) => t.id.equals('fwd_1'))).getSingle();
      expect(forwarded.threadRootId, isNull);
      expect(forwarded.keptCopy, isFalse);
      expect(forwarded.chatId, 'bilal');

      // The source thread is unchanged and still has its reply.
      final view = await ctx.repository.loadThread('sara', 'm_root');
      expect(view!.replies, hasLength(1));
      expect(view.replies.single.id, reply.id);
    } finally {
      await ctx.dispose();
    }
  });

  test('MSG-30 message links resolve only with the token and unknown tokens return null', () async {
    final ctx = await _Db.open();
    try {
      await ctx.addChat('sara', 'Sara Khan');
      await ctx.addMessage('m_link', 'sara', 'see this', createdAt: 100);
      final repo = ctx.repository;
      final link = await repo.createMessageLink('sara', 'm_link', nowMs: 500);
      expect(link.chatId, 'sara');
      expect(link.messageId, 'm_link');
      expect(link.url, 'https://sargoshi.app/m/${link.token}');
      expect(link.url, startsWith('https://sargoshi.app/m/'));
      final resolved = await repo.resolveMessageLink(link.token);
      expect(resolved!.messageId, 'm_link');
      expect(resolved.chatId, 'sara');
      expect(await repo.resolveMessageLink('unknown-token'), isNull);

      // Same message creates a stable token.
      final again = await repo.createMessageLink('sara', 'm_link', nowMs: 600);
      expect(again.token, link.token);
      await expectLater(
        repo.createMessageLink('sara', 'missing', nowMs: 700),
        throwsA(isA<SgStructureException>()),
      );
      await expectLater(
        repo.createMessageLink('wrong-chat', 'm_link', nowMs: 700),
        throwsA(isA<SgStructureException>()),
      );

      // A link to a side-thread reply carries its thread root.
      await ctx.addMessage('m_root_link', 'sara', 'root', createdAt: 110);
      final reply = await repo.sendThreadReply(
        'sara',
        'm_root_link',
        'side reply',
        nowMs: 120,
      );
      final replyLink = await repo.createMessageLink(
        'sara',
        reply.id,
        nowMs: 800,
      );
      expect(replyLink.threadRootId, 'm_root_link');
      final resolvedReply = await repo.resolveMessageLink(replyLink.token);
      expect(resolvedReply!.threadRootId, 'm_root_link');

      // A deleted message link stops resolving.
      await ctx.db
          .into(ctx.db.messages)
          .insert(
            MessagesCompanion.insert(
              id: 'del_link_ctrl',
              chatId: 'sara',
              payload: Uint8List(0),
              state: 'sent',
              createdAt: 1000,
              kind: Value(SgMessageKind.delete.wireValue),
              targetId: const Value('m_link'),
            ),
          );
      expect(await repo.resolveMessageLink(link.token), isNull);

      // Deep link route and scheme accept the message link.
      expect(sgNormalizeDeepLinkRoute('/m/${link.token}'), '/m/${link.token}');
      expect(
        sgNormalizeDeepLinkRoute('https://sargoshi.app/m/${link.token}'),
        '/m/${link.token}',
      );
      expect(
        sgNormalizeDeepLinkRoute('sargoshi://m/${link.token}'),
        '/m/${link.token}',
      );
    } finally {
      await ctx.dispose();
    }
  });

  test('STE-16 STE-17 STE-18 settings metadata and the Threads platform setting', () async {
    expect(SgEditHistorySetting.defaultValue, isFalse);
    expect(SgEditHistorySetting.scope, 'chat');
    expect(SgKeepMessageSetting.defaultValue, SgKeepMessageSetting.askSender);
    expect(SgKeepMessageSetting.scope, 'chat');
    expect(SgThreadsEnabledSetting.defaultValue, isTrue);
    expect(sgKeepDurationSeconds, hasLength(3));
    expect(sgKeepDurationLabelKey(7 * 24 * 60 * 60), 'keepDuration7d');
    expect(sgKeepDurationLabelKey(30 * 24 * 60 * 60), 'keepDuration30d');
    expect(sgKeepDurationLabelKey(0), 'keepDurationForever');

    final bridge = RecordingPlatformBridge();
    expect(await sgReadThreadsEnabled(bridge), isTrue);
    await sgWriteThreadsEnabled(bridge, false);
    expect(bridge.writes[SgSettingKeys.threadsEnabled], 'off');
    expect(await sgReadThreadsEnabled(bridge), isFalse);
    await sgWriteThreadsEnabled(bridge, true);
    expect(await sgReadThreadsEnabled(bridge), isTrue);
    expect(await sgReadThreadsEnabled(null), isTrue);
  });
}
