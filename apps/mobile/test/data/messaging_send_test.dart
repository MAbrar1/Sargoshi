// @summary Real-database tests for messaging: undo cancel and expiry, sealed relay over loopback HTTP with real Rust ratchet between two devices, edit/delete/reaction/reply timeline, duplicate and out-of-order resolution, queue controls, Wi-Fi-only large items and settings.
// SG:MSG-02 SG:MSG-03 SG:MSG-18 SG:MSG-09 SG:NET-06 SG:STE-04 SG:STG-07
// SG:JNY-02 — offline queue send, duplicate and out-of-order delivery, edit and delete after delivery are exercised in the real database and two-device tests below.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/data/sg_messaging_repository.dart';
import 'package:sargoshi/data/sg_outbox_delivery.dart';
import 'package:sargoshi/data/sg_ratchet_sealer.dart';
import 'package:sargoshi/data/sg_transport.dart';
import 'package:sargoshi/platform/sg_crypto_bridge.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../support/sg_test_support.dart';

class _Device {
  _Device(this.dir, this.store, this.runtime, this.db);

  final Directory dir;
  final FileSgDatabaseKeyStore store;
  final SgDatabaseRuntime runtime;
  final SgDatabase db;

  static Future<_Device> open(String label, int clockMs) async {
    final dir = Directory.systemTemp.createTempSync('sg_msg_${label}_');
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

class _SentEnvelope {
  _SentEnvelope(this.username, this.deviceId, this.messageId, this.payload);

  final String username;
  final String deviceId;
  final String messageId;
  final Uint8List payload;
}

class _TestBundleFetcher implements SgRecipientBundleFetcher {
  _TestBundleFetcher(this.bundles);

  final Map<String, Map<String, String>> bundles;

  @override
  Future<String> bundleBase64({
    required String username,
    required String deviceId,
  }) async => bundles[username]![deviceId]!;

  @override
  Future<String?> firstDeviceId(String username) async =>
      bundles[username]?.keys.first;
}

class _RecordingSender implements SgRelaySender {
  final List<_SentEnvelope> sends = <_SentEnvelope>[];
  Object? error;

  @override
  Future<void> sendEnvelope({
    required String username,
    required String deviceId,
    required String messageId,
    required Uint8List payload,
  }) async {
    final failure = error;
    if (failure != null) throw failure;
    sends.add(_SentEnvelope(username, deviceId, messageId, payload));
  }

  @override
  Future<void> close() async {}
}

/// Test-only identity sealer used to isolate database, queue and timeline
/// behaviour. The real ratchet path is covered by the two-device test.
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

SgStoredMessage _text(
  String id,
  String body, {
  int createdAt = 1700000000000,
  String chatId = 'bob',
  SgMessageState state = SgMessageState.pending,
  String? replyToId,
}) => SgStoredMessage(
  id: id,
  chatId: chatId,
  direction: SgMessageDirection.outgoing,
  kind: SgMessageKind.text,
  body: body,
  state: state,
  createdAtMs: createdAt,
  replyToId: replyToId,
);

SgStoredMessage _control(
  String id,
  SgMessageKind kind,
  String targetId,
  String body, {
  required int createdAt,
  String chatId = 'bob',
}) => SgStoredMessage(
  id: id,
  chatId: chatId,
  direction: SgMessageDirection.outgoing,
  kind: kind,
  body: body,
  state: SgMessageState.pending,
  createdAtMs: createdAt,
  targetId: targetId,
  actor: 'self',
);

SgMessagingRepository _repo({
  required _Device device,
  required SgRelaySender sender,
  required SgEnvelopeSealer sealer,
  required int Function() clock,
  bool Function()? isWifi,
}) => SgMessagingRepository(
  openDatabase: () async => device.db,
  sender: sender,
  targetResolver: (_) async =>
      const SgOutboxTarget(username: 'bob', deviceId: 'dev-b'),
  sealer: sealer,
  clockMs: clock,
  backoff: const SgBackoffPolicy(
    base: Duration(seconds: 1),
    max: Duration(seconds: 16),
    factor: 2,
    jitter: 0,
  ),
  isWifi: isWifi,
  random: Random(3),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;

  test('STE-04 STG-07 metadata, settings persistence, mention recency and emoji search', () async {
    expect(SgUndoSendSetting.id, 'STE-04');
    expect(SgUndoSendSetting.featureId, 'MSG-18');
    expect(SgUndoSendSetting.optionsText, 'Off, 5 seconds');
    expect(SgUndoSendSetting.defaultValueText, '5 seconds');
    expect(SgQueueSetting.id, 'STG-07');
    expect(SgQueueSetting.featureId, 'NET-06');
    expect(SgQueueSetting.optionsText, 'View');

    final bridge = RecordingPlatformBridge();
    expect(await sgReadUndoSendSetting(bridge), SgUndoSendChoice.fiveSeconds);
    await sgWriteUndoSendSetting(bridge, SgUndoSendChoice.off);
    expect(bridge.writes[SgSettingKeys.undoSend], 'off');
    expect(await sgReadUndoSendSetting(bridge), SgUndoSendChoice.off);

    final store = BridgeMentionRecencyStore(bridge);
    await store.record('Sara_K');
    await store.record('salman');
    await store.record('sara_k');
    expect(await store.load(), <String>['sara_k', 'salman']);
    expect(
      sgRankMentions(
        query: 'sa',
        candidates: const <String>['salman', 'sara_k'],
        recency: await store.load(),
      ),
      <String>['sara_k', 'salman'],
    );
    expect(
      sgRankMentions(
        query: 'zz',
        candidates: const <String>['salman', 'sara_k'],
        recency: const <String>[],
      ),
      isEmpty,
    );

    expect(sgSearchEmojis('khush'), isNotEmpty);
    expect(
      sgSearchEmojis('khush').map((entry) => entry.emoji),
      containsAll(<String>['😂', '😊']),
    );
    expect(sgSearchEmojis('خوش').map((entry) => entry.emoji), contains('😊'));
    expect(sgSearchEmojis('zzzz-no-meaning'), isEmpty);
    expect(sgSearchEmojis('').length, sgEmojiCatalog.length);
    expect(sgQuickReactionEmojis.length, 6);
  });

  test('MSG-18 undo cancels before any send and expiry commits exactly once', () async {
    final clock = <int>[1700000000000];
    final device = await _Device.open('undo', clock.first);
    addTearDown(device.dispose);
    final sender = _RecordingSender();
    final repo = _repo(
      device: device,
      sender: sender,
      sealer: _PlainSealer(),
      clock: () => clock.first,
    );
    addTearDown(repo.close);
    await repo.insertOptimistic(
      _text('msg-undo-01', 'Cancel me', state: SgMessageState.undo),
    );
    expect((await repo.loadMessages('bob')).single.state, SgMessageState.undo);
    await repo.cancelOutgoing('msg-undo-01');
    expect(await repo.loadMessages('bob'), isEmpty);
    expect(await repo.loadQueue(), isEmpty);
    expect(sender.sends, isEmpty);

    await repo.insertOptimistic(
      _text('msg-undo-02', 'Commit me', state: SgMessageState.undo),
    );
    clock[0] = clock.first + sgUndoSendWindowMs + 1;
    await repo.finalizeExpiredUndo(clock[0]);
    final queue = await repo.loadQueue();
    expect(queue, hasLength(1));
    expect(queue.single.messageId, 'msg-undo-02');
    expect(queue.single.messageState, SgMessageState.pending);
    expect(sender.sends, isEmpty);
    // A second finalize call must not create a second outbox entry.
    clock[0] = clock.first + sgUndoSendWindowMs + 1000;
    await repo.finalizeExpiredUndo(clock[0]);
    expect(await repo.loadQueue(), hasLength(1));
    final pass = await repo.deliverDue();
    expect(pass.sent, 1);
    expect(sender.sends, hasLength(1));
    expect(sender.sends.single.messageId, 'msg-undo-02');
    expect(utf8.decode(sender.sends.single.payload), contains('Commit me'));
    expect(
      (await repo.loadMessages('bob')).single.state,
      SgMessageState.delivered,
    );
    expect(await repo.loadQueue(), isEmpty);
  });

  test('MSG-09 NET-06 queue reorder, cancel, retry, transient deferral, permanent failure and Wi-Fi-only large items', () async {
    final clock = <int>[1700000000000];
    final device = await _Device.open('queue', clock.first);
    addTearDown(device.dispose);
    var wifi = true;
    final sender = _RecordingSender();
    final repo = _repo(
      device: device,
      sender: sender,
      sealer: _PlainSealer(),
      clock: () => clock.first,
      isWifi: () => wifi,
    );
    addTearDown(repo.close);
    await repo.insertOptimistic(_text('msg-q-0001', 'One', createdAt: clock.first));
    await repo.insertOptimistic(
      _text('msg-q-0002', 'Two', createdAt: clock.first + 1),
    );
    await repo.insertOptimistic(
      _text('msg-q-0003', 'Three', createdAt: clock.first + 2),
    );
    for (final id in <String>['msg-q-0001', 'msg-q-0002', 'msg-q-0003']) {
      await repo.commitOutgoing(id, nowMs: clock.first);
    }
    expect(
      (await repo.loadQueue()).map((item) => item.messageId),
      <String>['msg-q-0001', 'msg-q-0002', 'msg-q-0003'],
    );
    await repo.reorderQueue(<String>['msg-q-0002', 'msg-q-0001', 'msg-q-0003']);
    expect(
      (await repo.loadQueue()).map((item) => item.messageId),
      <String>['msg-q-0002', 'msg-q-0001', 'msg-q-0003'],
    );
    await repo.retryQueued('msg-q-0003', nowMs: clock.first + 5000);
    final retried = (await repo.loadQueue()).firstWhere(
      (item) => item.messageId == 'msg-q-0003',
    );
    expect(retried.attempts, 0);
    expect(retried.nextAttemptAtMs, clock.first + 5000);

    sender.error = const SgTransientSendError('offline');
    clock[0] += 10000;
    final deferred = await repo.deliverDue();
    expect(deferred.deferred, 1);
    expect(deferred.lastTransientReason, 'offline');
    expect(deferred.sent, 0);
    final afterDefer = await repo.loadQueue();
    final firstQueued = afterDefer.firstWhere(
      (item) => item.messageId == 'msg-q-0002',
    );
    expect(firstQueued.attempts, 1);
    expect(firstQueued.nextAttemptAtMs, greaterThan(clock.first));
    expect(
      afterDefer
          .where((item) => item.messageId != 'msg-q-0002')
          .every((item) => item.attempts == 0),
      isTrue,
    );
    expect(
      (await repo.loadMessages('bob')).every(
        (row) => row.state == SgMessageState.pending,
      ),
      isTrue,
    );

    await repo.cancelQueued('msg-q-0002');
    expect(
      (await repo.loadMessages('bob'))
          .firstWhere((row) => row.id == 'msg-q-0002')
          .state,
      SgMessageState.cancelled,
    );
    expect(
      (await repo.loadQueue()).map((item) => item.messageId),
      <String>['msg-q-0001', 'msg-q-0003'],
    );

    sender.error = null;
    clock[0] += 60000;
    final recovered = await repo.deliverDue();
    expect(recovered.sent, 2);
    expect(sender.sends.map((send) => send.messageId), <String>[
      'msg-q-0001',
      'msg-q-0003',
    ]);
    expect(await repo.loadQueue(), isEmpty);

    // Permanent failure stays Not sent until the user retries.
    await repo.insertOptimistic(
      _text('msg-q-0004', 'Denied', createdAt: clock.first),
    );
    await repo.commitOutgoing('msg-q-0004', nowMs: clock.first);
    sender.error = const SgPermanentSendError(403, 'denied');
    final failed = await repo.deliverDue();
    expect(failed.failed, 1);
    expect(failed.lastPermanentStatus, 403);
    // A permanent failure leaves the queue and stays Not sent in the chat.
    expect(await repo.loadQueue(), isEmpty);
    expect(
      (await repo.loadMessages('bob'))
          .firstWhere((row) => row.id == 'msg-q-0004')
          .state,
      SgMessageState.failed,
    );
    sender.error = null;
    final stillNothing = await repo.deliverDue();
    expect(stillNothing.didWork, isFalse);
    await repo.commitOutgoing('msg-q-0004', nowMs: clock.first);
    expect((await repo.deliverDue()).sent, 1);
    expect(
      (await repo.loadMessages('bob'))
          .firstWhere((row) => row.id == 'msg-q-0004')
          .state,
      SgMessageState.delivered,
    );

    // Large item defaults to Wi-Fi only and waits when not on Wi-Fi.
    final largeBody = List<String>.filled(9000, 'x').join();
    await repo.insertOptimistic(
      _text('msg-large-01', largeBody, createdAt: clock.first),
    );
    await repo.commitOutgoing('msg-large-01', nowMs: clock.first);
    final largeItem = (await repo.loadQueue()).single;
    expect(largeItem.isLarge, isTrue);
    expect(largeItem.wifiOnly, isTrue);
    wifi = false;
    final beforeLargeSends = sender.sends.length;
    final waiting = await repo.deliverDue();
    expect(waiting.waitingForWifi, 1);
    expect(waiting.sent, 0);
    expect(sender.sends.length, beforeLargeSends);
    final forced = await repo.sendNow(
      'msg-large-01',
      nowMs: clock.first,
    );
    expect(forced.sent, 1);
    expect(sender.sends.length, beforeLargeSends + 1);
    expect(await repo.loadQueue(), isEmpty);

    // A large item toggled off Wi-Fi only sends on mobile data.
    await repo.insertOptimistic(
      _text('msg-large-02', largeBody, createdAt: clock.first),
    );
    await repo.commitOutgoing('msg-large-02', nowMs: clock.first);
    await repo.setWifiOnly('msg-large-02', false, nowMs: clock.first);
    final mobile = await repo.deliverDue();
    expect(mobile.sent, 1);
  });

  test('MSG-02 MSG-03 MSG-18 two devices: sealed envelopes use the real ratchet, edit/delete/reaction/reply survive and server retry delivers once', () async {
    final clock = <int>[1700000000000];
    final alice = await _Device.open('alice', clock.first);
    final bob = await _Device.open('bob', clock.first);
    addTearDown(alice.dispose);
    addTearDown(bob.dispose);

    const crypto = SgCryptoBridge();
    final aliceIdentity = await crypto.identityCreate();
    final bobIdentity = await crypto.identityCreate();
    final alicePrekeys = await crypto.prekeysGenerate(
      identitySecretBlob: aliceIdentity.secretBlob,
      spkId: 1,
      opkStartId: 1,
      opkCount: 4,
    );
    final bobPrekeys = await crypto.prekeysGenerate(
      identitySecretBlob: bobIdentity.secretBlob,
      spkId: 1,
      opkStartId: 1,
      opkCount: 4,
    );
    final bobBundle = base64Encode(bobPrekeys.uploadBundle);
    final aliceBundle = base64Encode(alicePrekeys.uploadBundle);

    // Real loopback gateway relay: authenticates, dedupes by idempotency key
    // and stores one accepted envelope per message id.
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    final accepted = <String, Uint8List>{};
    var requests = 0;
    var offline = false;
    server.listen((request) async {
      requests++;
      final body = await utf8.decoder.bind(request).join();
      if (request.headers.value(HttpHeaders.authorizationHeader) !=
          'Bearer token') {
        request.response.statusCode = 401;
        await request.response.close();
        return;
      }
      if (offline) {
        request.response.statusCode = 503;
        await request.response.close();
        return;
      }
      final key = request.headers.value('idempotency-key') ?? '';
      final decoded = jsonDecode(body) as Map<String, Object?>;
      final envelopes = decoded['envelopes'] as List<Object?>;
      final first = envelopes.first as Map<String, Object?>;
      final bytes = base64Decode(first['bytes'] as String);
      if (first['class'] == 'message' && key.isNotEmpty) {
        accepted.putIfAbsent(key, () => bytes);
      }
      request.response.statusCode = 200;
      request.response.write('{}');
      await request.response.close();
    });
    final baseUri = Uri.parse('http://127.0.0.1:${server.port}');

    final bundlesFor = _TestBundleFetcher(<String, Map<String, String>>{
      'bob': <String, String>{'dev-b': bobBundle},
      'alice': <String, String>{'dev-a': aliceBundle},
    });

    final aliceSealer = SgRatchetEnvelopeSealer(
      identitySecretBlob: aliceIdentity.secretBlob,
      prekeySecretsBlob: alicePrekeys.secretsBlob,
      sessionStore: DbMessageSessionStore(() async => alice.db),
      bundleFetcher: bundlesFor,
    );
    final bobSealer = SgRatchetEnvelopeSealer(
      identitySecretBlob: bobIdentity.secretBlob,
      prekeySecretsBlob: bobPrekeys.secretsBlob,
      sessionStore: DbMessageSessionStore(() async => bob.db),
      bundleFetcher: bundlesFor,
    );

    final aliceRepo = SgMessagingRepository(
      openDatabase: () async => alice.db,
      sender: SgHttpRelaySender(
        baseUri: baseUri,
        accessToken: 'token',
      ),
      targetResolver: (_) async =>
          const SgOutboxTarget(username: 'bob', deviceId: 'dev-b'),
      sealer: aliceSealer,
      clockMs: () => clock.first,
      backoff: const SgBackoffPolicy(
        base: Duration(milliseconds: 100),
        max: Duration(seconds: 1),
        factor: 2,
        jitter: 0,
      ),
      random: Random(5),
    );
    addTearDown(aliceRepo.close);
    final bobSender = _RecordingSender();
    final bobRepo = SgMessagingRepository(
      openDatabase: () async => bob.db,
      sender: bobSender,
      targetResolver: (_) async =>
          const SgOutboxTarget(username: 'alice', deviceId: 'dev-a'),
      sealer: bobSealer,
      clockMs: () => clock.first,
      isWifi: () => true,
    );
    addTearDown(bobRepo.close);

    Future<void> bobApply(String key) async {
      final bytes = accepted[key];
      expect(bytes, isNotNull);
      await bobRepo.applyIncomingEnvelope(
        chatId: 'alice',
        senderUsername: 'alice',
        senderDeviceId: 'dev-a',
        envelope: bytes!,
      );
    }

    // Message 1: offline first attempt is retried and delivered once.
    await aliceRepo.insertOptimistic(_text('msg-a-0001', 'Salam'));
    await aliceRepo.commitOutgoing('msg-a-0001', nowMs: clock.first);
    offline = true;
    final offlinePass = await aliceRepo.deliverDue();
    expect(offlinePass.deferred, 1);
    expect(offlinePass.lastTransientReason, 'http_503');
    expect((await aliceRepo.loadQueue()).single.attempts, 1);
    expect(accepted, isEmpty);
    offline = false;
    clock[0] += 10000;
    final retryPass = await aliceRepo.deliverDue();
    expect(retryPass.sent, 1);
    expect(accepted.keys, <String>['msg-a-0001']);
    expect(requests, 2);
    await bobApply('msg-a-0001');
    var bobTimeline = sgBuildTimeline(await bobRepo.loadMessages('alice'));
    expect(bobTimeline, hasLength(1));
    expect(bobTimeline.single.text, 'Salam');
    expect(bobTimeline.single.direction, SgMessageDirection.incoming);

    // Edit and reaction are sealed control messages.
    await aliceRepo.sendControl(
      _control(
        'msg-a-edit-1',
        SgMessageKind.edit,
        'msg-a-0001',
        'Salam edited',
        createdAt: clock.first + 1,
      ),
      nowMs: clock.first,
    );
    expect((await aliceRepo.deliverDue()).sent, 1);
    await aliceRepo.sendControl(
      _control(
        'msg-a-react1',
        SgMessageKind.reaction,
        'msg-a-0001',
        '😊',
        createdAt: clock.first + 2,
      ),
      nowMs: clock.first,
    );
    expect((await aliceRepo.deliverDue()).sent, 1);
    // Reply links to the original message.
    await aliceRepo.insertOptimistic(
      _text(
        'msg-a-0002',
        'Walaikum',
        createdAt: clock.first + 3,
        replyToId: 'msg-a-0001',
      ),
    );
    await aliceRepo.commitOutgoing('msg-a-0002', nowMs: clock.first);
    expect((await aliceRepo.deliverDue()).sent, 1);
    await bobApply('msg-a-edit-1');
    await bobApply('msg-a-react1');
    await bobApply('msg-a-0002');
    bobTimeline = sgBuildTimeline(await bobRepo.loadMessages('alice'));
    expect(bobTimeline, hasLength(2));
    expect(bobTimeline.first.text, 'Salam edited');
    expect(bobTimeline.first.edited, isTrue);
    expect(bobTimeline.first.reactions, <String, int>{'😊': 1});
    expect(bobTimeline.first.myReactions, isEmpty);
    expect(bobTimeline.last.replyPreview, 'Salam edited');
    expect(bobTimeline.last.text, 'Walaikum');

    // Delete travels as a sealed control message; tombstone hides locally.
    await aliceRepo.sendControl(
      _control(
        'msg-a-delet1',
        SgMessageKind.delete,
        'msg-a-0002',
        '',
        createdAt: clock.first + 4,
      ),
      nowMs: clock.first,
    );
    expect((await aliceRepo.deliverDue()).sent, 1);
    await bobApply('msg-a-delet1');
    bobTimeline = sgBuildTimeline(await bobRepo.loadMessages('alice'));
    expect(bobTimeline.last.isTombstone, isTrue);
    expect(bobTimeline.last.text, isEmpty);
    await bobRepo.hideTombstone('msg-a-0002');
    bobTimeline = sgBuildTimeline(await bobRepo.loadMessages('alice'));
    expect(bobTimeline, hasLength(1));
    expect(bobTimeline.single.id, 'msg-a-0001');
    // Bob has one stored session per peer device inside SQLCipher.
    final sessionRow = await (bob.db.select(bob.db.messageSessions)).getSingle();
    expect(sessionRow.peerUsername, 'alice');
    expect(sessionRow.peerDeviceId, 'dev-a');
    expect(sessionRow.sessionBlob, isNotEmpty);
    // Alice's stored payload is plain wire JSON, not the sealed envelope.
    final aliceRow = (await aliceRepo.loadMessages('bob')).firstWhere(
      (row) => row.id == 'msg-a-0001',
    );
    expect(utf8.decode(aliceRow.payload), contains('"body":"Salam"'));
    expect(utf8.decode(accepted['msg-a-0001']!), isNot(contains('Salam')));
  });

  test('MSG-02 MSG-03 duplicates are dropped by id and out-of-order controls resolve to the same timeline', () async {
    final clock = <int>[1700000000000];
    final device = await _Device.open('dup', clock.first);
    addTearDown(device.dispose);
    final sender = _RecordingSender();
    final repo = _repo(
      device: device,
      sender: sender,
      sealer: _PlainSealer(),
      clock: () => clock.first,
    );
    addTearDown(repo.close);
    final base = _text('msg-d-0001', 'Original', createdAt: clock.first);
    final edit = _control(
      'msg-d-edit1',
      SgMessageKind.edit,
      'msg-d-0001',
      'Edited',
      createdAt: clock.first + 1,
      chatId: 'alice',
    );
    final delete = _control(
      'msg-d-delet1',
      SgMessageKind.delete,
      'msg-d-0001',
      '',
      createdAt: clock.first + 2,
      chatId: 'alice',
    );
    final reactor = _control(
      'msg-d-react1',
      SgMessageKind.reaction,
      'msg-d-0001',
      '🔥',
      createdAt: clock.first + 3,
      chatId: 'alice',
    ).copyWith(actor: 'sara_k');
    final envelopes = <Uint8List>[
      base.toWireBytes(),
      edit.toWireBytes(),
      delete.toWireBytes(),
      reactor.toWireBytes(),
    ];

    Future<void> applyAll(List<Uint8List> order) async {
      for (final bytes in order) {
        await repo.applyIncomingEnvelope(
          chatId: 'alice',
          senderUsername: 'sara_k',
          senderDeviceId: 'dev-s',
          envelope: bytes,
        );
      }
    }

    // Arrive in order first: baseline timeline.
    await applyAll(envelopes);
    // Duplicate envelopes must not create duplicate rows.
    await applyAll(envelopes);
    final rows = await repo.loadMessages('alice');
    expect(rows, hasLength(4));
    final baseline = sgBuildTimeline(rows);
    expect(baseline, hasLength(1));
    expect(baseline.single.isTombstone, isTrue);
    expect(baseline.single.reactions, <String, int>{'🔥': 1});
    expect(baseline.single.myReactions, isEmpty);

    // Fresh device receives the same envelopes in reverse order.
    final other = await _Device.open('dup2', clock.first);
    addTearDown(other.dispose);
    final otherRepo = _repo(
      device: other,
      sender: sender,
      sealer: _PlainSealer(),
      clock: () => clock.first,
    );
    addTearDown(otherRepo.close);
    for (final bytes in envelopes.reversed) {
      await otherRepo.applyIncomingEnvelope(
        chatId: 'alice',
        senderUsername: 'sara_k',
        senderDeviceId: 'dev-s',
        envelope: bytes,
      );
    }
    await otherRepo.applyIncomingEnvelope(
      chatId: 'alice',
      senderUsername: 'sara_k',
      senderDeviceId: 'dev-s',
      envelope: envelopes[1],
    );
    final reversed = sgBuildTimeline(await otherRepo.loadMessages('alice'));
    expect(reversed, hasLength(1));
    expect(reversed.single.isTombstone, baseline.single.isTombstone);
    expect(reversed.single.text, baseline.single.text);
    expect(reversed.single.edited, baseline.single.edited);
    expect(reversed.single.reactions, baseline.single.reactions);
    expect(reversed.single.id, baseline.single.id);
  });
}
