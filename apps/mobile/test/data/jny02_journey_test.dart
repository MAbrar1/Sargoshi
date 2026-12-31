// @summary Journey JNY-02 send and receive: send message offline, receive when the app was closed, duplicate or out-of-order delivery, and edit or delete after delivery, over a real SQLCipher database, a loopback relay and the real Rust ratchet.
// SG:JNY-02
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

class _Runtime {
  _Runtime(this.dir, this.runtime, this.db);

  final Directory dir;
  final SgDatabaseRuntime runtime;
  final SgDatabase db;

  static Future<_Runtime> open(Directory dir, int clockMs) async {
    final store = FileSgDatabaseKeyStore(dir);
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: store,
      clockMs: () => clockMs,
    );
    await runtime.start();
    final db = await runtime.database();
    return _Runtime(dir, runtime, db);
  }

  Future<void> close() => runtime.dispose();

  static Future<void> cleanup(Directory dir) async {
    final store = FileSgDatabaseKeyStore(dir);
    final key = await store.loadOrCreateKey();
    key.zeroize();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }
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

SgStoredMessage _text(
  String id,
  String body, {
  required int createdAt,
}) => SgStoredMessage(
  id: id,
  chatId: 'bob',
  direction: SgMessageDirection.outgoing,
  kind: SgMessageKind.text,
  body: body,
  state: SgMessageState.pending,
  createdAtMs: createdAt,
);

SgStoredMessage _control(
  String id,
  SgMessageKind kind,
  String targetId,
  String body, {
  required int createdAt,
}) => SgStoredMessage(
  id: id,
  chatId: 'bob',
  direction: SgMessageDirection.outgoing,
  kind: kind,
  body: body,
  state: SgMessageState.pending,
  createdAtMs: createdAt,
  targetId: targetId,
  actor: 'self',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;

  test(
    'JNY-02 send and receive: offline send, receive when the app was closed, duplicate or out-of-order delivery, edit and delete after delivery',
    () async {
      final clock = <int>[1700000000000];
      Directory dirAlice() => Directory.systemTemp.createTempSync('sg_jny_a_');
      Directory dirBob() => Directory.systemTemp.createTempSync('sg_jny_b_');
      final aliceDir = dirAlice();
      final bobDir = dirBob();
      addTearDown(() => _Runtime.cleanup(aliceDir));
      addTearDown(() => _Runtime.cleanup(bobDir));

      var aliceRun = await _Runtime.open(aliceDir, clock.first);
      var bobRun = await _Runtime.open(bobDir, clock.first);

      const crypto = SgCryptoBridge();
      final aliceIdentity = await crypto.identityCreate();
      final bobIdentity = await crypto.identityCreate();
      final alicePrekeys = await crypto.prekeysGenerate(
        identitySecretBlob: aliceIdentity.secretBlob,
        spkId: 1,
        opkStartId: 1,
        opkCount: 8,
      );
      final bobPrekeys = await crypto.prekeysGenerate(
        identitySecretBlob: bobIdentity.secretBlob,
        spkId: 1,
        opkStartId: 1,
        opkCount: 8,
      );
      final aliceBundle = base64Encode(alicePrekeys.uploadBundle);
      final bobBundle = base64Encode(bobPrekeys.uploadBundle);

      // Loopback relay: authenticates, dedupes by Idempotency-Key (the message
      // id) and keeps one accepted envelope per message id.
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(server.close);
      final accepted = <String, Uint8List>{};
      final acceptedOrder = <String>[];
      var posts = 0;
      var offline = false;
      server.listen((request) async {
        posts++;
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
        if (key.isNotEmpty) {
          if (!accepted.containsKey(key)) {
            accepted[key] = bytes;
            acceptedOrder.add(key);
          }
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
        sessionStore: DbMessageSessionStore(() async => aliceRun.db),
        bundleFetcher: bundlesFor,
      );
      final aliceRepo = SgMessagingRepository(
        openDatabase: () async => aliceRun.db,
        sender: SgHttpRelaySender(baseUri: baseUri, accessToken: 'token'),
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
        random: Random(7),
      );
      addTearDown(aliceRepo.close);

      // ---- Step 1: send message offline. ----
      await aliceRepo.insertOptimistic(_text('msg-j-0001', 'Salam', createdAt: clock.first));
      await aliceRepo.commitOutgoing('msg-j-0001', nowMs: clock.first);
      offline = true;
      final offlinePass = await aliceRepo.deliverDue();
      expect(offlinePass.sent, 0);
      expect(offlinePass.deferred, 1);
      expect(offlinePass.lastTransientReason, 'http_503');
      expect((await aliceRepo.loadQueue()).single.attempts, 1);
      expect((await aliceRepo.loadMessages('bob')).single.state, SgMessageState.pending);
      expect(accepted, isEmpty);

      // ---- Step 2: receive when the app was closed. ----
      // Bob's app closes: the database runtime is disposed before the message
      // reaches the relay.
      await bobRun.close();
      offline = false;
      clock[0] += 10000;
      final retryPass = await aliceRepo.deliverDue();
      expect(retryPass.sent, 1);
      expect(accepted.keys, <String>['msg-j-0001']);
      expect(await aliceRepo.loadQueue(), isEmpty);
      // A retry of the same send with the same Idempotency-Key stores one copy.
      await SgHttpRelaySender(baseUri: baseUri, accessToken: 'token')
          .sendEnvelope(
            username: 'bob',
            deviceId: 'dev-b',
            messageId: 'msg-j-0001',
            payload: accepted['msg-j-0001']!,
          );
      expect(acceptedOrder.where((id) => id == 'msg-j-0001'), hasLength(1));
      expect(posts, 3);

      // Bob opens the app again on the same encrypted database and receives
      // the pending envelope.
      bobRun = await _Runtime.open(bobDir, clock.first);
      final bobSender = _NoopSender();
      SgMessagingRepository bobRepo() => SgMessagingRepository(
        openDatabase: () async => bobRun.db,
        sender: bobSender,
        targetResolver: (_) async =>
            const SgOutboxTarget(username: 'alice', deviceId: 'dev-a'),
        sealer: SgRatchetEnvelopeSealer(
          identitySecretBlob: bobIdentity.secretBlob,
          prekeySecretsBlob: bobPrekeys.secretsBlob,
          sessionStore: DbMessageSessionStore(() async => bobRun.db),
          bundleFetcher: bundlesFor,
        ),
        clockMs: () => clock.first,
      );
      var bob = bobRepo();
      addTearDown(() async => bob.close());
      await bob.applyIncomingEnvelope(
        chatId: 'alice',
        senderUsername: 'alice',
        senderDeviceId: 'dev-a',
        envelope: accepted['msg-j-0001']!,
      );
      var timeline = sgBuildTimeline(await bob.loadMessages('alice'));
      expect(timeline, hasLength(1));
      expect(timeline.single.id, 'msg-j-0001');
      expect(timeline.single.text, 'Salam');
      expect(timeline.single.direction, SgMessageDirection.incoming);

      // ---- Step 3: duplicate or out-of-order delivery. ----
      await aliceRepo.insertOptimistic(
        _text('msg-j-0002', 'Kaise ho', createdAt: clock.first + 1),
      );
      await aliceRepo.commitOutgoing('msg-j-0002', nowMs: clock.first);
      expect((await aliceRepo.deliverDue()).sent, 1);
      await aliceRepo.insertOptimistic(
        _text('msg-j-0003', 'Theek ho', createdAt: clock.first + 2),
      );
      await aliceRepo.commitOutgoing('msg-j-0003', nowMs: clock.first);
      expect((await aliceRepo.deliverDue()).sent, 1);
      await aliceRepo.sendControl(
        _control(
          'msg-j-react1',
          SgMessageKind.reaction,
          'msg-j-0001',
          '😊',
          createdAt: clock.first + 3,
        ),
        nowMs: clock.first,
      );
      expect((await aliceRepo.deliverDue()).sent, 1);
      // Duplicate send of msg-j-0002 keeps one accepted envelope.
      await SgHttpRelaySender(baseUri: baseUri, accessToken: 'token')
          .sendEnvelope(
            username: 'bob',
            deviceId: 'dev-b',
            messageId: 'msg-j-0002',
            payload: accepted['msg-j-0002']!,
          );
      expect(
        acceptedOrder.where((id) => id == 'msg-j-0002'),
        hasLength(1),
      );
      // Out of order: msg-j-0003 arrives before msg-j-0002, then the reaction
      // and the older message. The ratchet keeps skipped keys and the
      // timeline resolves in send order.
      for (final id in <String>[
        'msg-j-0003',
        'msg-j-react1',
        'msg-j-0002',
      ]) {
        await bob.applyIncomingEnvelope(
          chatId: 'alice',
          senderUsername: 'alice',
          senderDeviceId: 'dev-a',
          envelope: accepted[id]!,
        );
      }
      timeline = sgBuildTimeline(await bob.loadMessages('alice'));
      expect(timeline, hasLength(3));
      expect(timeline.map((entry) => entry.text), <String>[
        'Salam',
        'Kaise ho',
        'Theek ho',
      ]);
      expect(timeline.first.reactions, <String, int>{'😊': 1});

      // ---- Step 4: edit or delete after delivery. ----
      await aliceRepo.sendControl(
        _control(
          'msg-j-edit1',
          SgMessageKind.edit,
          'msg-j-0001',
          'Salam edited',
          createdAt: clock.first + 4,
        ),
        nowMs: clock.first,
      );
      expect((await aliceRepo.deliverDue()).sent, 1);
      await aliceRepo.sendControl(
        _control(
          'msg-j-delet1',
          SgMessageKind.delete,
          'msg-j-0003',
          '',
          createdAt: clock.first + 5,
        ),
        nowMs: clock.first,
      );
      expect((await aliceRepo.deliverDue()).sent, 1);
      for (final id in <String>['msg-j-edit1', 'msg-j-delet1']) {
        await bob.applyIncomingEnvelope(
          chatId: 'alice',
          senderUsername: 'alice',
          senderDeviceId: 'dev-a',
          envelope: accepted[id]!,
        );
      }
      timeline = sgBuildTimeline(await bob.loadMessages('alice'));
      expect(timeline, hasLength(3));
      expect(timeline.first.text, 'Salam edited');
      expect(timeline.first.edited, isTrue);
      expect(timeline.first.reactions, <String, int>{'😊': 1});
      expect(timeline[1].text, 'Kaise ho');
      expect(timeline[2].id, 'msg-j-0003');
      expect(timeline[2].isTombstone, isTrue);
      expect(timeline[2].text, isEmpty);
      await bob.hideTombstone('msg-j-0003');
      timeline = sgBuildTimeline(await bob.loadMessages('alice'));
      expect(timeline.map((entry) => entry.id), <String>[
        'msg-j-0001',
        'msg-j-0002',
      ]);
      expect(timeline.first.text, 'Salam edited');

      // The sealed envelopes never carry the plaintext.
      expect(
        utf8.decode(accepted['msg-j-0001']!),
        isNot(contains('Salam')),
      );
      expect(
        utf8.decode(accepted['msg-j-edit1']!),
        isNot(contains('edited')),
      );
      // Alice's own stored row is the plain wire JSON for the timeline.
      final aliceRow = (await aliceRepo.loadMessages('bob')).firstWhere(
        (row) => row.id == 'msg-j-0001',
      );
      expect(utf8.decode(aliceRow.payload), contains('"body":"Salam"'));

      // Shut down between runs cleanly.
      await bob.close();
      await aliceRepo.close();
      await aliceRun.close();
      await bobRun.close();
      await server.close(force: true);
      expect(aliceRun.dir.existsSync(), isTrue);
    },
  );
}
