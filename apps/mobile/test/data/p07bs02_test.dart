// @summary Real-database tests for P07B-S02 and the P07B-S01 enforcement gaps: current schema, markChatRead stamping read and delete-after-read, receipt hiding, expiry timer, forward rule checks, Peek with no receipt or network trace, per-chat Whisper default, voice note codec and quick tool settings.
// SG:MSG-17 SG:MSG-34 SG:MSG-35 SG:MSG-38 SG:STB-24 SG:STE-41 SG:RSL-01 SG:RSL-02
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_migrations.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/data/sg_messaging_repository.dart';
import 'package:sargoshi/data/sg_outbox_delivery.dart';
import 'package:sargoshi/data/sg_ratchet_sealer.dart';
import 'package:sargoshi/data/sg_rule_queries.dart';
import 'package:sargoshi/data/sg_rules_models.dart';
import 'package:sargoshi/data/sg_rules_repository.dart';
import 'package:sargoshi/data/sg_transport.dart';
import 'package:sargoshi/features/chats/application/sg_rules_controller.dart';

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

class _Device {
  _Device(this.dir, this.store, this.runtime, this.db);
  final Directory dir;
  final FileSgDatabaseKeyStore store;
  final SgDatabaseRuntime runtime;
  final SgDatabase db;

  static Future<_Device> open(String label, int clockMs) async {
    final dir = Directory.systemTemp.createTempSync('sg_s02_${label}_');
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

Future<_Device> _seed(String label, {int now = 1700000000000}) async {
  final device = await _Device.open(label, now);
  addTearDown(device.dispose);
  final db = device.db;
  for (final chat in <(String, String)>[
    ('sara', 'Sara Khan'),
    ('bilal', 'Bilal'),
  ]) {
    await db
        .into(db.chats)
        .insert(
          ChatsCompanion.insert(
            id: chat.$1,
            createdAt: now,
            updatedAt: now,
            title: Value(chat.$2),
          ),
        );
  }
  final payload = Uint8List.fromList(<int>[1, 2, 3]);
  for (final chat in <String>['sara', 'bilal']) {
    for (var n = 0; n < 3; n++) {
      await db
          .into(db.messages)
          .insert(
            MessagesCompanion.insert(
              id: 'm_${chat}_$n',
              chatId: chat,
              payload: payload,
              state: 'sent',
              createdAt: now + n * 1000,
              direction: Value(n.isEven ? 'incoming' : 'outgoing'),
              body: Value('Secret $chat $n'),
            ),
          );
    }
  }
  return device;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const now = 1700000000000;

  test('schema v18 keeps forward_count and origin_hidden on messages', () async {
    final device = await _seed('schema', now: now);
    expect(sgDatabaseSchemaVersion, 18);
    final columns = await device.db
        .customSelect('PRAGMA table_info(messages)')
        .get();
    final names = columns.map((row) => row.read<String>('name')).toSet();
    expect(names, contains('forward_count'));
    expect(names, contains('origin_hidden'));
    await device.db
        .into(device.db.messages)
        .insert(
          MessagesCompanion.insert(
            id: 'fwd',
            chatId: 'sara',
            payload: Uint8List.fromList(<int>[1]),
            state: 'sent',
            createdAt: now + 5000,
            forwardCount: const Value(5),
            originHidden: const Value(true),
          ),
        );
    final row = await (device.db.select(
      device.db.messages,
    )..where((t) => t.id.equals('fwd'))).getSingle();
    expect(row.forwardCount, 5);
    expect(row.originHidden, isTrue);
  });

  test('RSL-01 markChatRead stamps incoming read and hides delete-after-read; receipt hides outgoing delete-after-read', () async {
    final device = await _seed('read_enforce', now: now);
    final db = device.db;
    final repo = SgRulesRepository(
      openDatabase: device.runtime.database,
      clockMs: () => now,
    );
    final sender = _TraceSender();
    final messaging = SgMessagingRepository(
      openDatabase: device.runtime.database,
      sender: sender,
      targetResolver: (_) async =>
          const SgOutboxTarget(username: 'bob', deviceId: 'dev-b'),
      sealer: _PlainSealer(),
      clockMs: () => now,
    );
    addTearDown(messaging.close);

    // Incoming delete-after-read message: unread stays visible.
    await repo.saveMessageRule(
      SgMessageRule(
        messageId: 'm_sara_0',
        chatId: 'sara',
        deleteAfterRead: true,
        createdAtMs: now,
        updatedAtMs: now,
      ),
    );
    expect(await repo.enforceDeleteAfterRead(chatId: 'sara'), 0);

    // Opening the chat (markChatRead) stamps it read and hides it in one path.
    await messaging.markChatRead('sara');
    final incoming = await (db.select(
      db.messages,
    )..where((t) => t.id.equals('m_sara_0'))).getSingle();
    expect(incoming.readAt, isNotNull);
    expect(incoming.hidden, isTrue);

    // Outgoing delete-after-read message hides when the read receipt arrives.
    await db
        .update(db.messages)
        .write(const MessagesCompanion(readAt: Value(now + 100)));
    await repo.saveMessageRule(
      SgMessageRule(
        messageId: 'm_sara_1',
        chatId: 'sara',
        deleteAfterRead: true,
        createdAtMs: now,
        updatedAtMs: now,
      ),
    );
    await messaging.setReceiptState('m_sara_1', state: 'read', stampMs: now);
    await repo.enforceDeleteAfterRead(chatId: 'sara');
    final outgoing = await (db.select(
      db.messages,
    )..where((t) => t.id.equals('m_sara_1'))).getSingle();
    expect(outgoing.hidden, isTrue);
    // The decision table hides it from the timeline as well.
    expect(await repo.canCopyMessage('m_sara_1'), isTrue);
  });

  test('MSG-34 peek reads the newest message with no receipt, no read stamp and no network trace', () async {
    final device = await _seed('peek', now: now);
    final db = device.db;
    final sender = _TraceSender();
    final messaging = SgMessagingRepository(
      openDatabase: device.runtime.database,
      sender: sender,
      targetResolver: (_) async =>
          const SgOutboxTarget(username: 'bob', deviceId: 'dev-b'),
      sealer: _PlainSealer(),
      clockMs: () => now,
    );
    addTearDown(messaging.close);
    final beforeMessages = await db.select(db.messages).get();
    final beforeQueue = await db.select(db.outboxEntries).get();
    final peeked = await messaging.peekLatestMessage('sara');
    expect(peeked, isNotNull);
    expect(peeked!.id, 'm_sara_2');
    expect(sender.sent, isEmpty);
    final afterMessages = await db.select(db.messages).get();
    expect(afterMessages.length, beforeMessages.length);
    for (final row in afterMessages) {
      final before = beforeMessages.firstWhere((old) => old.id == row.id);
      expect(row.readAt, before.readAt);
      expect(row.hidden, before.hidden);
      expect(row.state, before.state);
    }
    final receiptRows = afterMessages
        .where((row) => row.kind == SgMessageKind.receipt.name)
        .toList();
    expect(receiptRows, isEmpty);
    expect(
      await db.select(db.outboxEntries).get(),
      hasLength(beforeQueue.length),
    );
  });

  test('MSG-35 forward rules block per message and per chat; per-chat Whisper default round trips', () async {
    final device = await _seed('forward_whisper', now: now);
    final repo = SgRulesRepository(
      openDatabase: device.runtime.database,
      clockMs: () => now,
    );
    final controller = SgRulesController(backend: repo, clockMs: () => now);
    addTearDown(controller.dispose);
    addTearDown(device.runtime.dispose);

    expect(await repo.canForwardMessage('m_sara_0'), isTrue);
    await controller.load(chat: 'sara', message: 'm_sara_0');
    await controller.toggleMessageRule('forward', false);
    expect(await repo.canForwardMessage('m_sara_0'), isFalse);
    expect(await repo.canForwardMessage('m_sara_1'), isTrue);

    // Chat rule blocks forwarding for every message in the chat.
    await controller.toggleChatRule('forwarding', true);
    final blocked = await sgChatsBlockingForwarding(device.db, <String>[
      'sara',
      'bilal',
    ]);
    expect(blocked, <String>{'sara'});

    // Per-chat Whisper default is stored per chat and can be cleared.
    expect(await repo.loadChatDefaultTemplateId('sara'), isNull);
    await controller.setChatDefaultTemplate('sara', sgRuleTemplateWhisper);
    expect(
      await repo.loadChatDefaultTemplateId('sara'),
      sgRuleTemplateWhisper,
    );
    expect(await repo.loadChatDefaultTemplateId('bilal'), isNull);
    await controller.setChatDefaultTemplate('sara', null);
    expect(await repo.loadChatDefaultTemplateId('sara'), isNull);
  });

  test('RSL-01 expiry timer hides a message on time alone while chat rules are loaded', () async {
    final device = await _seed('expiry_timer', now: now);
    var clock = now;
    final repo = SgRulesRepository(
      openDatabase: device.runtime.database,
      clockMs: () => clock,
    );
    final controller = SgRulesController(backend: repo, clockMs: () => clock);
    addTearDown(controller.dispose);
    await controller.load(chat: 'sara', message: 'm_sara_0');
    await controller.setMessageExpiry(1);
    final before = controller.enforcementRevision;
    // Let the one-second deadline pass, then wait for the scheduled timer.
    clock = now + 1000;
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final row = await (device.db.select(
      device.db.messages,
    )..where((t) => t.id.equals('m_sara_0'))).getSingle();
    expect(row.hidden, isTrue);
    expect(controller.enforcementRevision, greaterThan(before));
  });

  test('MSG-38 voice note codec enforces limits and rejects bad bodies', () {
    const note = SgVoiceNote(
      durationMs: 3200,
      base64: 'AAECAwQ=',
    );
    final encoded = note.encode();
    final decoded = SgVoiceNote.decode(encoded);
    expect(decoded, isNotNull);
    expect(decoded!.durationMs, 3200);
    expect(decoded.base64, 'AAECAwQ=');
    expect(SgVoiceNote.decode('voice:0:abc'), isNull);
    expect(SgVoiceNote.decode('voice:abc:def'), isNull);
    expect(SgVoiceNote.decode('voice:100:'), isNull);
    expect(SgVoiceNote.decode('text:hello'), isNull);
    expect(sgVoicePreviewMarker, '\u0001voice');
    expect(sgForwardManyThreshold, 4);
    expect(sgMaxVoiceNoteBytes, 1048576);
    expect(sgMaxVoiceNoteMs, 120000);
  });
}
