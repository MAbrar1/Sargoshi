// @summary Real-database tests for P07B-S04: schema v20, keep requests and kept copies, edit history and rules, threads and inbox, message links and structure settings.
// SG:MSG-23 SG:MSG-24 SG:MSG-25 SG:MSG-30 SG:STE-16 SG:STE-17 SG:STE-18 SG:SCR-044 SG:SCR-047 SG:SCR-048
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_conversation_structure.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_migrations.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/data/sg_messaging_repository.dart';
import 'package:sargoshi/data/sg_ratchet_sealer.dart';
import 'package:sargoshi/data/sg_transport.dart';

class _PassSealer implements SgEnvelopeSealer {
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

class _NoopSender implements SgRelaySender {
  @override
  Future<void> sendEnvelope({
    required String username,
    required String deviceId,
    required String messageId,
    required Uint8List payload,
  }) async {}

  @override
  Future<void> close() async {}
}

class _Device {
  _Device(this.dir, this.runtime, this.db, this.repo);

  final Directory dir;
  final SgDatabaseRuntime runtime;
  final SgDatabase db;
  final SgMessagingRepository repo;

  static Future<_Device> open() async {
    final dir = Directory.systemTemp.createTempSync('sg_s04_');
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: FileSgDatabaseKeyStore(dir),
      clockMs: () => 1700000000000,
    );
    await runtime.start();
    final db = await runtime.database();
    final repo = SgMessagingRepository(
      openDatabase: () async => db,
      sender: _NoopSender(),
      targetResolver: (chatId) async => null,
      sealer: _PassSealer(),
      clockMs: () => 1700000000000,
      selfUsername: 'self',
    );
    return _Device(dir, runtime, db, repo);
  }

  Future<void> dispose() async {
    await repo.close();
    await db.close();
    await runtime.dispose();
    final key = await FileSgDatabaseKeyStore(dir).loadOrCreateKey();
    key.zeroize();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }
}

SgStoredMessage _message(
  String id,
  String body, {
  SgMessageKind kind = SgMessageKind.text,
  SgMessageDirection direction = SgMessageDirection.incoming,
  String chatId = 'sara_k',
  int createdAt = 1700000000000,
  String? replyToId,
  String? targetId,
  String? threadRootId,
  String actor = 'peer',
}) => SgStoredMessage(
  id: id,
  chatId: chatId,
  direction: direction,
  kind: kind,
  body: body,
  state: SgMessageState.sent,
  createdAtMs: createdAt,
  actor: actor,
  replyToId: replyToId,
  targetId: targetId,
  threadRootId: threadRootId,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('MSG-23 MSG-24 MSG-25 STE-16 STE-17 STE-18 schema v20 adds tables, columns and indexes', () async {
    final device = await _Device.open();
    addTearDown(device.dispose);
    expect(sgDatabaseSchemaVersion, 20);
    final version = await device.db
        .customSelect('PRAGMA user_version')
        .getSingle();
    expect(version.data.values.first, 20);
    final columns = await device.db.schemaColumns();
    expect(columns.keys.toSet(), sgExpectedSchemaColumns.keys.toSet());
    for (final entry in sgExpectedSchemaColumns.entries) {
      expect(columns[entry.key], entry.value, reason: 'columns ${entry.key}');
    }
    expect(
      columns.keys,
      containsAll(<String>[
        'message_edits',
        'message_keep_requests',
        'message_threads',
      ]),
    );
    expect(columns['messages'], containsAll(<String>['thread_root_id', 'kept_from_id']));
    final indexes = await device.db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
        .get();
    final names = indexes.map((row) => row.read<String>('name')).toSet();
    expect(
      names,
      containsAll(<String>[
        'idx_message_edits_message',
        'idx_message_keep_requests_chat',
        'idx_message_threads_chat',
        'idx_message_threads_inbox',
      ]),
    );
    expect(sgMigrationV19ToV20Statements.length, 9);
  });

  test('STE-16 STE-17 STE-18 settings default and persist per chat and globally', () async {
    final device = await _Device.open();
    addTearDown(device.dispose);
    final repo = device.repo;
    expect(await repo.editHistoryEnabled('c1'), isFalse);
    expect(await repo.keepRequestsAskSender('c1'), isTrue);
    expect(await repo.threadsEnabled(), isTrue);
    await repo.setEditHistoryEnabled('c1', true);
    await repo.setKeepRequestsAskSender('c1', true);
    await repo.setKeepRequestsAskSender('c2', false);
    await repo.setThreadsEnabled(false);
    expect(await repo.editHistoryEnabled('c1'), isTrue);
    expect(await repo.editHistoryEnabled('c2'), isFalse);
    expect(await repo.keepRequestsAskSender('c1'), isTrue);
    expect(await repo.keepRequestsAskSender('c2'), isFalse);
    expect(await repo.threadsEnabled(), isFalse);
  });

  test('MSG-24 edit history stores earlier versions, strips on hidden or deleted, and words diff', () async {
    final device = await _Device.open();
    addTearDown(device.dispose);
    final repo = device.repo;
    await repo.insertOptimistic(
      _message('m0000001', 'Salam, meeting at five today?'),
    );
    await repo.sendControl(
      _message(
        'e0000001',
        'Salam, meeting at six today?',
        kind: SgMessageKind.edit,
        direction: SgMessageDirection.outgoing,
        targetId: 'm0000001',
        actor: 'self',
        createdAt: 1700000010000,
      ),
      nowMs: 1700000010000,
    );
    var history = await repo.loadEditHistory('m0000001');
    expect(history, hasLength(1));
    expect(history.first.body, 'Salam, meeting at five today?');
    await repo.sendControl(
      _message(
        'e0000002',
        'Salam, meeting at seven today?',
        kind: SgMessageKind.edit,
        direction: SgMessageDirection.outgoing,
        targetId: 'm0000001',
        actor: 'self',
        createdAt: 1700000020000,
      ),
      nowMs: 1700000020000,
    );
    history = await repo.loadEditHistory('m0000001');
    expect(history.map((v) => v.body), <String>[
      'Salam, meeting at five today?',
      'Salam, meeting at six today?',
    ]);
    final rows = await repo.loadMessages('sara_k');
    expect(rows.firstWhere((row) => row.id == 'm0000001').body,
        'Salam, meeting at seven today?');
    // Deleted messages hide history.
    await repo.sendControl(
      _message(
        'd0000001',
        '',
        kind: SgMessageKind.delete,
        direction: SgMessageDirection.outgoing,
        targetId: 'm0000001',
        actor: 'self',
        createdAt: 1700000030000,
      ),
      nowMs: 1700000030000,
    );
    expect(await repo.loadEditHistory('m0000001'), isEmpty);
    final diff = sgWordDiff('meeting at five', 'meeting at six');
    expect(diff.where((s) => s.kind == SgDiffKind.removed).map((s) => s.text).join().trim(), 'five');
    expect(diff.where((s) => s.kind == SgDiffKind.added).map((s) => s.text).join().trim(), 'six');
    expect(diff.where((s) => s.kind == SgDiffKind.same).map((s) => s.text).join(), 'meeting at ');
  });

  test('MSG-24 incoming edit stores history for every chat member', () async {
    final device = await _Device.open();
    addTearDown(device.dispose);
    final repo = device.repo;
    await repo.insertOptimistic(_message('m0000010', 'old text here'));
    final edit = SgStoredMessage(
      id: 'e0000010',
      chatId: 'sara_k',
      direction: SgMessageDirection.outgoing,
      kind: SgMessageKind.edit,
      body: 'new text here',
      state: SgMessageState.sent,
      createdAtMs: 1700000005000,
      targetId: 'm0000010',
      actor: 'sara_k',
    );
    await repo.applyIncomingEnvelope(
      chatId: 'sara_k',
      senderUsername: 'sara_k',
      senderDeviceId: 'dev1',
      envelope: edit.toWireBytes(),
    );
    final history = await repo.loadEditHistory('m0000010');
    expect(history, hasLength(1));
    expect(history.first.body, 'old text here');
    expect(history.first.editor, 'sara_k');
  });

  test('MSG-23 keep request window, one-tap approve, kept copy badge and expiry', () async {
    final device = await _Device.open();
    addTearDown(device.dispose);
    final repo = device.repo;
    await repo.insertOptimistic(_message('m0000020', 'disappearing secret'));
    final now = 1700000000000;
    await repo.saveKeepRequest(
      SgKeepRequest(
        id: 'keep_m0000020_$now',
        chatId: 'sara_k',
        messageId: 'm0000020',
        requestedBy: 'self',
        requestedAtMs: now,
        expiresAtMs: now + sgKeepRequestWindowMs,
        status: SgKeepRequestStatus.pending,
      ),
    );
    var requests = await repo.loadKeepRequests('sara_k', nowMs: now);
    expect(requests.single.isPending, isTrue);
    expect(requests.single.expiresAtMs - requests.single.requestedAtMs, 24 * 60 * 60 * 1000);
    // Still pending one millisecond before the window closes.
    requests = await repo.loadKeepRequests(
      'sara_k',
      nowMs: now + sgKeepRequestWindowMs - 1,
    );
    expect(requests.single.isPending, isTrue);
    final decided = await repo.decideKeepRequest(
      requests.single.id,
      approve: true,
      nowMs: now + 5000,
    );
    expect(decided!.status, SgKeepRequestStatus.approved);
    expect(decided.keptMessageId, isNotNull);
    final rows = await repo.loadMessages('sara_k');
    final kept = rows.firstWhere((row) => row.id == decided.keptMessageId);
    expect(kept.keptFromId, 'm0000020');
    expect(kept.body, 'disappearing secret');
    expect(kept.createdAtMs, now + 5000);
    final timeline = sgBuildTimeline(rows);
    expect(timeline.where((e) => e.isKept).length, 1);
    // Expired pending request becomes expired and cannot be approved later.
    await repo.saveKeepRequest(
      SgKeepRequest(
        id: 'keep_expired',
        chatId: 'sara_k',
        messageId: 'm0000020',
        requestedBy: 'sara_k',
        requestedAtMs: now,
        expiresAtMs: now + sgKeepRequestWindowMs,
        status: SgKeepRequestStatus.pending,
      ),
    );
    final expired = await repo.loadKeepRequests(
      'sara_k',
      nowMs: now + sgKeepRequestWindowMs + 1,
    );
    expect(
      expired.firstWhere((r) => r.id == 'keep_expired').status,
      SgKeepRequestStatus.expired,
    );
  });

  test('MSG-23 incoming keep request and approved response give both sides the kept badge', () async {
    final device = await _Device.open();
    addTearDown(device.dispose);
    final repo = device.repo;
    await repo.insertOptimistic(_message('m0000030', 'keep me'));
    final request = SgStoredMessage(
      id: 'kr0000030',
      chatId: 'sara_k',
      direction: SgMessageDirection.outgoing,
      kind: SgMessageKind.keepRequest,
      body: 'kr_remote',
      state: SgMessageState.sent,
      createdAtMs: 1700000100000,
      targetId: 'm0000030',
      actor: 'sara_k',
    );
    await repo.applyIncomingEnvelope(
      chatId: 'sara_k',
      senderUsername: 'sara_k',
      senderDeviceId: 'dev1',
      envelope: request.toWireBytes(),
    );
    var requests = await repo.loadKeepRequests('sara_k', nowMs: 1700000200000);
    expect(requests.single.requestedBy, 'sara_k');
    expect(requests.single.isPending, isTrue);
    final approved = await repo.decideKeepRequest(
      'kr_remote',
      approve: true,
      nowMs: 1700000200000,
    );
    expect(approved!.status, SgKeepRequestStatus.approved);
    await repo.saveKeepRequest(
      SgKeepRequest(
        id: 'kr_out',
        chatId: 'sara_k',
        messageId: 'm0000030',
        requestedBy: 'self',
        requestedAtMs: 1700000100000,
        expiresAtMs: 1700000100000 + sgKeepRequestWindowMs,
        status: SgKeepRequestStatus.pending,
      ),
    );
    final response = SgStoredMessage(
      id: 'kres00001',
      chatId: 'sara_k',
      direction: SgMessageDirection.outgoing,
      kind: SgMessageKind.keepResponse,
      body: 'kr_out:approved',
      state: SgMessageState.sent,
      createdAtMs: 1700000300000,
      targetId: 'm0000030',
      actor: 'sara_k',
    );
    await repo.applyIncomingEnvelope(
      chatId: 'sara_k',
      senderUsername: 'sara_k',
      senderDeviceId: 'dev1',
      envelope: response.toWireBytes(),
    );
    final rows = await repo.loadMessages('sara_k');
    expect(rows.where((r) => r.keptFromId == 'm0000030').length, 2);
    final timelineEntries = sgBuildTimeline(rows);
    expect(timelineEntries.where((e) => e.isKept).length, 2);
  });

  test('MSG-25 threads hide replies from the main timeline, track participants, unread and inbox', () async {
    final device = await _Device.open();
    addTearDown(device.dispose);
    final repo = device.repo;
    final now = 1700000000000;
    await repo.insertOptimistic(
      _message(
        'r0000040',
        'Root question',
        direction: SgMessageDirection.outgoing,
        actor: 'self',
        createdAt: now,
      ),
    );
    final reply = SgStoredMessage(
      id: 't0000041',
      chatId: 'sara_k',
      direction: SgMessageDirection.outgoing,
      kind: SgMessageKind.text,
      body: 'Thread answer',
      state: SgMessageState.sent,
      createdAtMs: now + 1000,
      actor: 'sara_k',
      threadRootId: 'r0000040',
    );
    await repo.applyIncomingEnvelope(
      chatId: 'sara_k',
      senderUsername: 'sara_k',
      senderDeviceId: 'dev1',
      envelope: reply.toWireBytes(),
    );
    var summaries = await repo.loadThreadSummaries('sara_k');
    expect(summaries['r0000040']!.replyCount, 1);
    expect(summaries['r0000040']!.unreadCount, 1);
    expect(summaries['r0000040']!.participants, <String>['sara_k']);
    expect(summaries['r0000040']!.followed, isTrue);
    // Main timeline keeps only the root and attaches the thread summary.
    final allRows = await repo.loadMessages('sara_k');
    final timeline = sgBuildTimeline(allRows, threads: summaries);
    expect(timeline.map((e) => e.id), <String>['r0000040']);
    expect(timeline.single.threadReplyCount, 1);
    expect(timeline.single.threadUnread, 1);
    expect(timeline.single.threadParticipants, containsAll(<String>['self', 'sara_k']));
    // Thread view shows root and reply.
    final threadRows = await repo.loadThread('sara_k', 'r0000040');
    expect(threadRows.map((r) => r.id), <String>['r0000040', 't0000041']);
    // Local reply adds a second participant and the inbox entry.
    await repo.insertOptimistic(
      _message(
        't0000042',
        'Local thread reply',
        direction: SgMessageDirection.outgoing,
        actor: 'self',
        threadRootId: 'r0000040',
        createdAt: now + 2000,
      ),
    );
    summaries = await repo.loadThreadSummaries('sara_k');
    expect(summaries['r0000040']!.replyCount, 2);
    expect(summaries['r0000040']!.participants, containsAll(<String>['sara_k', 'self']));
    // Reading the thread clears unread and keeps it followed.
    await repo.markThreadRead('sara_k', 'r0000040', nowMs: now + 3000);
    final inbox = await repo.loadThreadsInbox();
    expect(inbox.single.rootMessageId, 'r0000040');
    expect(inbox.single.unreadCount, 0);
    expect(inbox.single.followed, isTrue);
    expect(inbox.single.rootPreview, 'Root question');
  });

  test('MSG-25 threads survive forwarding rules', () async {
    final device = await _Device.open();
    addTearDown(device.dispose);
    final repo = device.repo;
    final now = 1700000000000;
    await repo.insertOptimistic(
      _message('r0000050', 'Root', direction: SgMessageDirection.outgoing, actor: 'self', createdAt: now),
    );
    await repo.insertOptimistic(
      _message(
        't0000051',
        'Reply with rules',
        direction: SgMessageDirection.outgoing,
        actor: 'self',
        threadRootId: 'r0000050',
        createdAt: now + 1000,
      ),
    );
    // A rule blocks forwarding for the reply.
    await device.db.customStatement(
      'INSERT INTO message_rules (message_id, chat_id, allow_forward, allow_copy, created_at_ms, updated_at_ms) VALUES (?, ?, 0, 1, ?, ?)',
      <Object>['t0000051', 'sara_k', now, now],
    );
    expect(await repo.canForwardMessage('t0000051'), isFalse);
    // Forwarding a kept row and a thread reply to another chat strips thread
    // and kept metadata, so the target stays a normal main-timeline message.
    final keptId = 'kept_t0000051';
    await device.db.customStatement(
      'UPDATE messages SET kept_from_id = ? WHERE id = ?',
      <Object>['t0000051', 't0000051'],
    );
    await repo.forwardMessage(
      SgStoredMessage(
        id: 'f0000052',
        chatId: 'bilal',
        direction: SgMessageDirection.outgoing,
        kind: SgMessageKind.text,
        body: 'Reply with rules',
        state: SgMessageState.pending,
        createdAtMs: now + 2000,
        actor: 'self',
        threadRootId: 'r0000050',
        keptFromId: keptId,
      ),
      nowMs: now + 2000,
    );
    final forwarded = (await repo.loadMessages('bilal')).single;
    expect(forwarded.threadRootId, isNull);
    expect(forwarded.keptFromId, isNull);
    expect(await repo.loadThreadSummaries('bilal'), isEmpty);
    final targetTimeline = sgBuildTimeline(
      await repo.loadMessages('bilal'),
      threads: await repo.loadThreadSummaries('bilal'),
    );
    expect(targetTimeline.single.id, 'f0000052');
    expect(targetTimeline.single.isKept, isFalse);
    expect(targetTimeline.single.hasThread, isFalse);
  });

  test('MSG-30 private message link parses routes and opens only for chat members', () async {
    final device = await _Device.open();
    addTearDown(device.dispose);
    final repo = device.repo;
    await repo.insertOptimistic(_message('m0000060', 'linked message'));
    final link = sgMessageLink('sara_k', 'm0000060');
    expect(link, 'https://sargoshi.app/chats/sara_k?msg=m0000060');
    final route = sgParseChatRoute(canonicalizeRoute(link));
    expect(route!.chatId, 'sara_k');
    expect(route.messageId, 'm0000060');
    expect(sgMessageRoute('sara_k', 'm0000060'), '/chats/sara_k?msg=m0000060');
    final parsed = sgParseChatRoute('/chats/sara_k?msg=m0000060');
    expect(parsed!.chatId, 'sara_k');
    expect(parsed.messageId, 'm0000060');
    expect(sgParseChatRoute('/chats/sara_k'), isNotNull);
    expect(sgParseChatRoute('/chats/sara_k?msg=m0000060')!.messageId, 'm0000060');
    final thread = sgParseThreadRoute('/chats/sara_k/thread/m0000060');
    expect(thread!.chatId, 'sara_k');
    expect(thread.rootId, 'm0000060');
    expect(sgParseThreadRoute('/chats/sara_k/thread'), isNull);
    // Chat members can open the chat; non-members cannot.
    expect(await repo.canAccessChat('sara_k'), isTrue);
    expect(await repo.canAccessChat('not_a_member'), isFalse);
    final rows = await repo.loadMessages('sara_k');
    expect(rows.any((row) => row.id == 'm0000060'), isTrue);
  });
}

/// Turns a full https link into the normalized in-app route used by routes.
String canonicalizeRoute(String link) {
  final uri = Uri.parse(link);
  return '${uri.path}?${uri.query}';
}
