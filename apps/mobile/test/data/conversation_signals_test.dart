// @summary Real-database tests for P07A-S03 and chat-state sync: drafts with cursor/selection, receipts, typing throttle data, activity, peer local time, link previews, settings overrides and encrypted server sync.
// SG:MSG-05 SG:MSG-06 SG:MSG-07 SG:MSG-08 SG:MSG-33 SG:MSG-37 SG:STB-08 SG:STB-25 SG:STE-42 SG:ORG-01 SG:ORG-07
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_chat_list_models.dart';
import 'package:sargoshi/data/sg_chat_list_repository.dart';
import 'package:sargoshi/data/sg_chat_state_sync.dart';
import 'package:sargoshi/data/sg_conversation_settings.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_migrations.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_link_preview.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/data/sg_messaging_repository.dart';
import 'package:sargoshi/data/sg_outbox_delivery.dart';
import 'package:sargoshi/data/sg_ratchet_sealer.dart';
import 'package:sargoshi/data/sg_transport.dart';

class _Device {
  _Device(this.dir, this.store, this.runtime, this.db);
  final Directory dir;
  final FileSgDatabaseKeyStore store;
  final SgDatabaseRuntime runtime;
  final SgDatabase db;

  static Future<_Device> open(String label, int clockMs) async {
    final dir = Directory.systemTemp.createTempSync('sg_sig_${label}_');
    final store = FileSgDatabaseKeyStore(dir);
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: store,
      clockMs: () => clockMs,
    );
    await runtime.start();
    final db = await runtime.database();
    return _Device(dir, store, runtime, db);
  }

  Future<void> dispose() async {
    await runtime.dispose();
    final key = await store.loadOrCreateKey();
    key.zeroize();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }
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

class _RecordingSender implements SgRelaySender {
  final List<({String username, String deviceId, String messageId, Uint8List payload})>
  sent = [];

  @override
  Future<void> sendEnvelope({
    required String username,
    required String deviceId,
    required String messageId,
    required Uint8List payload,
  }) async {
    sent.add((
      username: username,
      deviceId: deviceId,
      messageId: messageId,
      payload: payload,
    ));
  }

  @override
  Future<void> close() async {}
}

Future<void> _insertChat(
  SgDatabase db,
  String id, {
  required int nowMs,
  bool archived = false,
  bool markedUnread = false,
}) => db
    .into(db.chats)
    .insert(
      ChatsCompanion.insert(
        id: id,
        createdAt: nowMs,
        updatedAt: nowMs,
        title: Value(id),
        archived: Value(archived),
        markedUnread: Value(markedUnread),
      ),
      mode: InsertMode.insertOrIgnore,
    );

Future<Uint8List> _xorSeal(String phrase, List<int> payload) async =>
    Uint8List.fromList(payload.map((b) => b ^ 0x5a).toList(growable: false));

Future<Uint8List> _xorOpen(String phrase, Uint8List archive) async =>
    Uint8List.fromList(archive.map((b) => b ^ 0x5a).toList(growable: false));

/// Small loopback stand-in for the gateway backup blob endpoint leaving the
/// same bearer and opaque-id contract as the Rust gateway.
class _BlobServer {
  _BlobServer(this.blobs);
  final Map<String, List<int>> blobs;
  HttpServer? _server;
  int puts = 0;
  int gets = 0;

  late Uri baseUri;

  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    baseUri = Uri.parse('http://127.0.0.1:${_server!.port}');
    _server!.listen((request) async {
      if (request.headers.value(HttpHeaders.authorizationHeader) !=
          'Bearer at-token') {
        request.response.statusCode = 401;
        await request.response.close();
        return;
      }
      final id = request.uri.pathSegments.last;
      if (request.method == 'PUT') {
        final bytes = <int>[];
        await for (final chunk in request) {
          bytes.addAll(chunk);
        }
        blobs[id] = bytes;
        puts++;
        request.response.statusCode = 201;
        await request.response.close();
        return;
      }
      if (request.method == 'GET') {
        gets++;
        final body = blobs[id];
        if (body == null) {
          request.response.statusCode = 404;
          await request.response.close();
          return;
        }
        request.response.statusCode = 200;
        request.response.add(body);
        await request.response.close();
        return;
      }
      request.response.statusCode = 405;
      await request.response.close();
    });
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Let the real loopback HTTP servers in this suite accept connections.
  HttpOverrides.global = null;

  test('MSG-05 schema v13 keeps draft cursor, selection, reply target and attachments plus the draft badge', () async {
    const now = 1700000000000;
    final device = await _Device.open('draft', now);
    addTearDown(device.dispose);
    expect(sgDatabaseSchemaVersion, 13);
    expect(sgMigrationV11ToV12Statements, hasLength(15));
    await _insertChat(device.db, 'sara_k', nowMs: now);
    final repo = SgChatListRepository(
      openDatabase: device.runtime.database,
      clockMs: () => now,
    );
    addTearDown(repo.close);
    final messaging = SgMessagingRepository(
      openDatabase: device.runtime.database,
      sender: _RecordingSender(),
      targetResolver: (chatId) async =>
          SgOutboxTarget(username: chatId, deviceId: 'd1'),
      sealer: _PlainSealer(),
      clockMs: () => now,
    );
    addTearDown(messaging.close);
    await messaging.saveDraft(
      SgStoredDraft(
        chatId: 'sara_k',
        text: 'Salam @bilal',
        replyToId: 'msg-reply-1',
        attachments: const <String>['att-1', 'att-2'],
        cursorOffset: 5,
        selectionBase: 6,
        selectionExtent: 11,
        updatedAtMs: now,
      ),
    );
    final page = await repo.loadChats(
      const SgChatListFilter(archived: false, unreadOnly: false),
    );
    expect(page.items.single.hasDraft, isTrue);
    final restored = await messaging.loadDraft('sara_k');
    expect(restored, isNotNull);
    expect(restored!.text, 'Salam @bilal');
    expect(restored.replyToId, 'msg-reply-1');
    expect(restored.attachments, <String>['att-1', 'att-2']);
    expect(restored.cursorOffset, 5);
    expect(restored.selectionBase, 6);
    expect(restored.selectionExtent, 11);
    await messaging.clearDraft('sara_k');
    final afterClear = await repo.loadChats(
      const SgChatListFilter(archived: false, unreadOnly: false),
    );
    expect(afterClear.items.single.hasDraft, isFalse);
    expect(await messaging.loadDraft('sara_k'), isNull);
  });

  test('ORG-01 ORG-07 MSG-05 chat state and drafts sync across devices through an encrypted server blob', () async {
    const now = 1700000000000;
    final phone = await _Device.open('phone', now);
    final tablet = await _Device.open('tablet', now);
    final fresh = await _Device.open('fresh', now);
    addTearDown(phone.dispose);
    addTearDown(tablet.dispose);
    addTearDown(fresh.dispose);
    for (final device in <_Device>[phone, tablet, fresh]) {
      await _insertChat(device.db, 'sara_k', nowMs: now);
    }
    final blobs = <String, List<int>>{};
    final server = _BlobServer(blobs);
    await server.start();
    addTearDown(server.stop);
    var active = server;
    var clock = now + 10;
    SgChatStateSync syncFor(_Device device) => SgChatStateSync(
      openDatabase: device.runtime.database,
      api: SgGatewayChatStateApi(baseUri: active.baseUri),
      seal: _xorSeal,
      open: _xorOpen,
      clockMs: () => clock,
    );
    final phoneRepo = SgChatListRepository(
      openDatabase: phone.runtime.database,
      clockMs: () => clock,
    );
    final phoneChat = (await phoneRepo.loadChats(
      const SgChatListFilter(archived: false, unreadOnly: false),
    )).items.single;
    await phoneRepo.pinChat('sara_k', nowMs: clock);
    await phoneRepo.muteChat(
      'sara_k',
      SgMuteChoice.oneWeek,
      nowMs: clock,
    );
    await phoneRepo.archiveChat('sara_k', false, nowMs: clock);
    await phoneRepo.markUnread('sara_k', unread: true);
    await phoneRepo.markRead('sara_k');
    await phoneRepo.archiveChat('sara_k', true, nowMs: clock + 1);
    await phoneRepo.markUnread('sara_k', unread: true);
    expect(phoneChat.chatId, 'sara_k');
    final phoneMessaging = SgMessagingRepository(
      openDatabase: phone.runtime.database,
      sender: _RecordingSender(),
      targetResolver: (chatId) async =>
          SgOutboxTarget(username: chatId, deviceId: 'd1'),
      sealer: _PlainSealer(),
      clockMs: () => clock,
    );
    await phoneMessaging.saveDraft(
      SgStoredDraft(
        chatId: 'sara_k',
        text: 'private draft text',
        replyToId: null,
        attachments: const <String>['att-9'],
        cursorOffset: 4,
        selectionBase: 0,
        selectionExtent: 4,
        updatedAtMs: clock + 2,
      ),
    );
    expect(
      await syncFor(phone).sync(accessToken: 'at-token', phrase: 'words'),
      0,
    );
    expect(server.puts, 1);
    expect(blobs[sgChatStateBlobId], isNotEmpty);
    final storedText = latin1.decode(blobs[sgChatStateBlobId]!);
    expect(storedText.contains('sara_k'), isFalse);
    expect(storedText.contains('private draft text'), isFalse);
    // Toolbar: tablet pulls, merges and re-uploads; local chat state matches.
    clock += 5;
    final tabletMerged = await syncFor(
      tablet,
    ).sync(accessToken: 'at-token', phrase: 'words');
    expect(tabletMerged, greaterThanOrEqualTo(2));
    final tabletChat = await tablet.db.chatById('sara_k');
    expect(tabletChat!.pinnedAt, isNotNull);
    expect(tabletChat.muteUntilRead, isFalse);
    expect(tabletChat.muteUntilMs, greaterThan(clock));
    expect(tabletChat.archived, isTrue);
    expect(tabletChat.markedUnread, isTrue);
    final tabletDraft = await tablet.db.composerDraft('sara_k');
    expect(tabletDraft!.body, 'private draft text');
    expect(tabletDraft.cursorOffset, 4);
    expect(tabletDraft.selectionBase, 0);
    expect(tabletDraft.selectionExtent, 4);
    expect(tabletDraft.attachmentsJson, '["att-9"]');
    // Server refresh: a new server process on a new port keeps the same data
    // store, and a fresh device still receives the saved state.
    await server.stop();
    final restarted = _BlobServer(blobs);
    await restarted.start();
    addTearDown(restarted.stop);
    active = restarted;
    final freshSync = SgChatStateSync(
      openDatabase: fresh.runtime.database,
      api: SgGatewayChatStateApi(baseUri: restarted.baseUri),
      seal: _xorSeal,
      open: _xorOpen,
      clockMs: () => clock,
    );
    clock += 5;
    expect(
      await freshSync.sync(accessToken: 'at-token', phrase: 'words'),
      greaterThanOrEqualTo(2),
    );
    final freshChat = await fresh.db.chatById('sara_k');
    expect(freshChat!.archived, isTrue);
    expect(freshChat.markedUnread, isTrue);
    expect(freshChat.pinnedAt, isNotNull);
    // Newer local change wins over the older remote row.
    clock += 10;
    final freshRepo = SgChatListRepository(
      openDatabase: fresh.runtime.database,
      clockMs: () => clock,
    );
    await freshRepo.unpinChat('sara_k');
    await freshRepo.archiveChat('sara_k', false, nowMs: clock);
    await freshSync.sync(accessToken: 'at-token', phrase: 'words');
    clock += 10;
    await syncFor(phone).sync(accessToken: 'at-token', phrase: 'words');
    final phoneAfter = await phone.db.chatById('sara_k');
    expect(phoneAfter!.pinnedAt, isNull);
    expect(phoneAfter.archived, isFalse);
  });

  test('MSG-06 receipts update delivery and read times from an incoming control envelope', () async {
    const now = 1700000000000;
    final device = await _Device.open('receipt', now);
    addTearDown(device.dispose);
    await _insertChat(device.db, 'sara_k', nowMs: now);
    final repo = SgMessagingRepository(
      openDatabase: device.runtime.database,
      sender: _RecordingSender(),
      targetResolver: (chatId) async =>
          SgOutboxTarget(username: chatId, deviceId: 'd1'),
      sealer: _PlainSealer(),
      clockMs: () => now,
    );
    addTearDown(repo.close);
    await repo.insertOptimistic(
      const SgStoredMessage(
        id: 'msg-out-0001',
        chatId: 'sara_k',
        direction: SgMessageDirection.outgoing,
        kind: SgMessageKind.text,
        body: 'Hi',
        state: SgMessageState.sent,
        createdAtMs: now,
      ),
    );
    Future<void> receipt(String body, int sentAt) async {
      final payload = utf8.encode(
        jsonEncode(<String, Object?>{
          'v': 1,
          'id': 'receipt-$sentAt',
          'kind': 'receipt',
          'body': body,
          'sent_at': sentAt,
          'target': 'msg-out-0001',
        }),
      );
      await repo.applyIncomingEnvelope(
        chatId: 'sara_k',
        senderUsername: 'sara_k',
        senderDeviceId: 'd1',
        envelope: Uint8List.fromList(payload),
      );
    }

    await receipt('delivered', now + 10);
    var page = await repo.loadMessagePage('sara_k');
    expect(page.rows.single.state, SgMessageState.delivered);
    expect(page.rows.single.deliveredAtMs, now);
    expect(page.rows.single.readAtMs, isNull);
    await receipt('read', now + 20);
    page = await repo.loadMessagePage('sara_k');
    expect(page.rows.single.state, SgMessageState.read);
    expect(page.rows.single.readAtMs, now);
    final timeline = sgBuildTimeline(page.rows);
    expect(timeline.single.deliveredAtMs, now);
    expect(timeline.single.readAtMs, now);
  });

  test('MSG-07 MSG-33 typing sends directly and activity rows expire', () async {
    const now = 1700000000000;
    final device = await _Device.open('typing', now);
    addTearDown(device.dispose);
    await _insertChat(device.db, 'sara_k', nowMs: now);
    final sender = _RecordingSender();
    final repo = SgMessagingRepository(
      openDatabase: device.runtime.database,
      sender: sender,
      targetResolver: (chatId) async =>
          SgOutboxTarget(username: chatId, deviceId: 'd1'),
      sealer: _PlainSealer(),
      clockMs: () => now,
    );
    addTearDown(repo.close);
    expect(await repo.sendTyping('sara_k', nowMs: now), isTrue);
    expect(sender.sent, hasLength(1));
    expect(sender.sent.single.messageId, startsWith('typ-'));
    final typed = utf8.decode(sender.sent.single.payload);
    expect(typed, contains('"kind":"typing"'));
    Future<void> incomingTyping(int sentAt) async {
      final payload = utf8.encode(
        jsonEncode(<String, Object?>{
          'v': 1,
          'id': 'typ-in-$sentAt',
          'kind': 'typing',
          'body': 'typing',
          'sent_at': sentAt,
          'actor': 'sara_k',
        }),
      );
      await repo.applyIncomingEnvelope(
        chatId: 'sara_k',
        senderUsername: 'sara_k',
        senderDeviceId: 'd1',
        envelope: Uint8List.fromList(payload),
      );
    }

    await incomingTyping(now);
    var activity = await repo.loadActivity('sara_k', nowMs: now + 100);
    expect(activity.single.actor, 'sara_k');
    expect(activity.single.kind, 'typing');
    activity = await repo.loadActivity('sara_k', nowMs: now + 20000);
    expect(activity, isEmpty);
    // A typing signal never becomes a visible message row.
    expect((await repo.loadMessagePage('sara_k')).rows, isEmpty);
  });

  test('MSG-37 peer local time share updates chat header data and quiet hours', () async {
    const now = 1700000000000;
    final device = await _Device.open('localtime', now);
    addTearDown(device.dispose);
    await _insertChat(device.db, 'sara_k', nowMs: now);
    final repo = SgMessagingRepository(
      openDatabase: device.runtime.database,
      sender: _RecordingSender(),
      targetResolver: (chatId) async =>
          SgOutboxTarget(username: chatId, deviceId: 'd1'),
      sealer: _PlainSealer(),
      clockMs: () => now,
    );
    addTearDown(repo.close);
    final payload = utf8.encode(
      jsonEncode(<String, Object?>{
        'v': 1,
        'id': 'msg-time-001',
        'kind': 'text',
        'body': 'Salam',
        'sent_at': now,
        'actor': 'sara_k',
        'utc_offset_min': 300,
        'quiet_start_min': 1320,
        'quiet_end_min': 360,
      }),
    );
    await repo.applyIncomingEnvelope(
      chatId: 'sara_k',
      senderUsername: 'sara_k',
      senderDeviceId: 'd1',
      envelope: Uint8List.fromList(payload),
    );
    final info = await repo.loadConversationInfo('sara_k');
    expect(info.peerUtcOffsetMin, 300);
    expect(info.peerQuietStartMin, 1320);
    expect(info.peerQuietEndMin, 360);
    expect(
      sgPeerLocalTimeLabel(nowMs: now, utcOffsetMin: 300, use24h: true),
      '03:13',
    );
    expect(
      sgPeerInQuietHours(
        nowMs: now,
        utcOffsetMin: 300,
        quietStartMin: 1320,
        quietEndMin: 360,
      ),
      isTrue,
    );
    expect(
      sgPeerInQuietHours(
        nowMs: now + 8 * 3600000,
        utcOffsetMin: 300,
        quietStartMin: 1320,
        quietEndMin: 360,
      ),
      isFalse,
    );
  });

  test('MSG-08 link previews fetch on the sender phone, strip trackers, cache offline and flag unsafe links', () async {
    const now = 1700000000000;
    final device = await _Device.open('preview', now);
    addTearDown(device.dispose);
    expect(sgLinkPreviewBudget, const Duration(seconds: 5));
    expect(
      sgStripTrackingParams(
        'https://example.com/a?utm_source=chat&b=2&fbclid=x&a=1#frag',
      ),
      'https://example.com/a?a=1&b=2',
    );
    expect(sgLinkIsSafe('https://example.com/a'), isTrue);
    expect(sgLinkIsSafe('http://example.com/a'), isFalse);
    expect(sgLinkIsSafe('https://localhost/a'), isFalse);
    expect(sgLinkIsSafe('https://127.0.0.1/a'), isFalse);
    final url = 'http://127.0.0.1:9/story?utm_source=chat&id=7';
    final service = SgLinkPreviewService(
      openDatabase: device.runtime.database,
      fetcher: SgHttpLinkPreviewFetcher(timeout: sgLinkPreviewBudget),
      clockMs: () => now,
    );
    final unsafe = await service.previewFor('see $url');
    expect(unsafe, isNotNull);
    expect(unsafe!.safe, isFalse);
    expect(unsafe.title, '127.0.0.1');
    final http = SgHttpLinkPreviewFetcher(timeout: sgLinkPreviewBudget);
    final parsed = await http.fetch('http://127.0.0.1:9/story');
    expect(parsed.safe, isFalse); // unsafe http link still returns a card
    final parsedHtml = sgParseLinkPreviewHtml(
      'https://example.com/story',
      '<html><head><meta property="og:title" content="Sargoshi &amp; News">'
          '<meta name="description" content="A quiet update"></head></html>',
    );
    expect(parsedHtml.safe, isTrue);
    expect(parsedHtml.title, 'Sargoshi & News');
    expect(parsedHtml.description, 'A quiet update');
    final fetcher = _StubFetcher();
    final cached = SgLinkPreviewService(
      openDatabase: device.runtime.database,
      fetcher: fetcher,
      clockMs: () => now,
    );
    final first = await cached.previewFor(
      'look https://example.com/post?utm_campaign=abc&id=1 and more',
    );
    expect(first, isNotNull);
    expect(first!.title, 'Cached title');
    expect(first.fromCache, isFalse);
    expect(fetcher.calls, <String>['https://example.com/post?id=1']);
    final second = await cached.previewFor('https://example.com/post?id=1');
    expect(second!.fromCache, isTrue);
    expect(fetcher.calls, hasLength(1));
    expect(
      await cached.previewFor('https://example.com/post?id=1', enabled: false),
      isNull,
    );
    // Offline with a closed server and a failing fetcher still shows cache.
    final offline = SgLinkPreviewService(
      openDatabase: device.runtime.database,
      fetcher: _FailingFetcher(),
      clockMs: () => now + 1000,
    );
    final fromCache = await offline.previewFor('https://example.com/post?id=1');
    expect(fromCache!.fromCache, isTrue);
    expect(fromCache.title, 'Cached title');
  });

  test('STB-08 STB-25 STE-42 settings overrides resolve contact over chat over global', () async {
    const now = 1700000000000;
    final device = await _Device.open('settings', now);
    addTearDown(device.dispose);
    expect(sgLinkPreviewSetting.id, 'STB-08');
    expect(SgActivityIndicatorSetting.id, 'STB-25');
    expect(sgLocalTimeSetting.id, 'STE-42');
    expect(sgLinkPreviewSetting.scope, 'G');
    expect(SgActivityIndicatorSetting.scope, 'G, C');
    expect(sgLocalTimeSetting.scope, 'G, C');
    expect(
      await sgResolveConversationFlag(
        db: device.db,
        key: SgConversationKey.linkPreviews,
        globalValue: true,
        chatId: 'sara_k',
      ),
      isTrue,
    );
    await sgSaveConversationOverride(
      db: device.db,
      scope: 'chat',
      targetId: 'sara_k',
      key: SgConversationKey.linkPreviews,
      value: false,
    );
    expect(
      await sgResolveConversationFlag(
        db: device.db,
        key: SgConversationKey.linkPreviews,
        globalValue: true,
        chatId: 'sara_k',
      ),
      isFalse,
    );
    await sgSaveConversationOverride(
      db: device.db,
      scope: 'contact',
      targetId: 'sara_k',
      key: SgConversationKey.linkPreviews,
      value: true,
    );
    expect(
      await sgResolveConversationFlag(
        db: device.db,
        key: SgConversationKey.linkPreviews,
        globalValue: true,
        chatId: 'sara_k',
        contactUsername: 'sara_k',
      ),
      isTrue,
    );
    await sgDeleteConversationOverride(
      db: device.db,
      scope: 'contact',
      targetId: 'sara_k',
      key: SgConversationKey.linkPreviews,
    );
    expect(
      await sgResolveConversationFlag(
        db: device.db,
        key: SgConversationKey.linkPreviews,
        globalValue: true,
        chatId: 'sara_k',
        contactUsername: 'sara_k',
      ),
      isFalse,
    );
    expect(await device.db.settingOverridesFor('chat', 'sara_k'), isNotEmpty);
  });
}

class _StubFetcher implements SgLinkPreviewFetcher {
  final List<String> calls = <String>[];

  @override
  Future<SgLinkPreview> fetch(String url) async {
    calls.add(url);
    return SgLinkPreview(
      url: url,
      title: 'Cached title',
      description: 'Cached description',
      safe: true,
    );
  }
}

class _FailingFetcher implements SgLinkPreviewFetcher {
  @override
  Future<SgLinkPreview> fetch(String url) async {
    throw const HttpException('offline');
  }
}
