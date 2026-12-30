// @summary Real-database tests for P07A-S06: stars, pins, labels, saved notes, personas, burner usernames, chat info and media gallery on SQLCipher.
// SG:ORG-03 SG:ORG-04 SG:ORG-06 SG:ORG-08 SG:PER-01 SG:PER-02 SG:STA-05 SG:STA-06 SG:SCR-031 SG:SCR-032
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_chat_list_models.dart';
import 'package:sargoshi/data/sg_chat_list_repository.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_messaging_repository.dart';
import 'package:sargoshi/data/sg_organisation_models.dart';
import 'package:sargoshi/data/sg_organisation_repository.dart';
import 'package:sargoshi/data/sg_outbox_delivery.dart';
import 'package:sargoshi/data/sg_ratchet_sealer.dart';
import 'package:sargoshi/data/sg_transport.dart';
import 'package:sargoshi/features/chats/application/sg_chat_controller.dart';
import 'package:sargoshi/features/chats/application/sg_organisation_controller.dart';

class _EmptySender implements SgRelaySender {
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

class _FakeBurnerClient implements SgBurnerNamesClient {
  int calls = 0;
  int revokeCalls = 0;
  String? lastUsername;
  int? lastTtl;
  String? lastKey;
  Object? error;

  @override
  Future<int> create({
    required String username,
    required int ttlSeconds,
    required String idempotencyKey,
  }) async {
    calls++;
    lastUsername = username;
    lastTtl = ttlSeconds;
    lastKey = idempotencyKey;
    final failure = error;
    if (failure != null) throw failure;
    return 1700000000000 + ttlSeconds * 1000;
  }

  @override
  Future<void> revoke(String username) async {
    revokeCalls++;
    final failure = error;
    if (failure != null) throw failure;
  }
}

class _Device {
  _Device(this.dir, this.store, this.runtime, this.db);
  final Directory dir;
  final FileSgDatabaseKeyStore store;
  final SgDatabaseRuntime runtime;
  final SgDatabase db;

  static Future<_Device> open(String label, int clockMs) async {
    final dir = Directory.systemTemp.createTempSync('sg_org_${label}_');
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

Future<_Device> _seed(String label) async {
  const now = 1700000000000;
  final device = await _Device.open(label, now);
  addTearDown(device.dispose);
  final db = device.db;
  for (final chat in <(String, String, String?)>[
    ('sara', 'Sara Khan', null),
    ('bilal', 'Bilal', null),
    ('burner_chat', 'Temporary', 'temp_new'),
  ]) {
    await db
        .into(db.chats)
        .insert(
          ChatsCompanion.insert(
            id: chat.$1,
            createdAt: now,
            updatedAt: now,
            title: Value(chat.$2),
            burnerUsername: Value(chat.$3),
          ),
        );
  }
  final payload = Uint8List.fromList(<int>[1, 2, 3]);
  var i = 0;
  for (final chat in <String>['sara', 'bilal']) {
    for (var n = 0; n < 3; n++) {
      i++;
      await db
          .into(db.messages)
          .insert(
            MessagesCompanion.insert(
              id: 'm_${chat}_$n',
              chatId: chat,
              payload: payload,
              state: 'sent',
              createdAt: now + i * 1000,
              direction: Value(n.isEven ? 'incoming' : 'outgoing'),
              body: Value('Message $chat $n'),
              kind: const Value('text'),
            ),
          );
    }
  }
  return device;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const now = 1700000000000;

  test('ORG-03 ORG-06 ORG-08 real database keeps stars, pins, many labels and chat list dots', () async {
    final device = await _seed('org');
    final repo = SgOrganisationRepository(
      openDatabase: device.runtime.database,
      clockMs: () => now,
    );
    final controller = SgOrganisationController(backend: repo, clockMs: () => now);
    addTearDown(controller.dispose);

    // Stars.
    await repo.setStarred('m_sara_0', true, nowMs: now + 1000);
    await repo.setStarred('m_bilal_1', true, nowMs: now + 2000);
    expect(await repo.isStarredMessage('m_sara_0'), isTrue);
    expect(await repo.isStarredMessage('m_sara_1'), isFalse);
    await controller.loadStarred();
    expect(controller.starred, hasLength(2));
    final groups = controller.starredGroups;
    expect(groups.map((group) => group.chatId).toSet(), <String>{'sara', 'bilal'});
    expect(groups.first.groups.first.dateKey, matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
    await controller.setStarredQuery('bilal');
    expect(controller.starred.single.messageId, 'm_bilal_1');
    controller.toggleStarredSelection('m_bilal_1');
    await controller.unstarSelected();
    expect(controller.starred, isEmpty);
    expect(controller.status, SgOrganisationStatus.empty);

    // Several pinned messages and cycle.
    await repo.setPinned('sara', 'm_sara_0', true, nowMs: now + 3000);
    await repo.setPinned('sara', 'm_sara_1', true, nowMs: now + 4000);
    await repo.setPinned('sara', 'm_sara_2', true, nowMs: now + 5000);
    expect(await repo.isPinnedMessage('m_sara_1'), isTrue);
    await controller.loadPinned('sara');
    expect(controller.pinned.map((p) => p.messageId).toList(), <String>[
      'm_sara_0',
      'm_sara_1',
      'm_sara_2',
    ]);
    final seen = <String>[];
    for (var n = 0; n < 4; n++) {
      seen.add(controller.cyclePinned()!.messageId);
    }
    expect(seen, <String>['m_sara_0', 'm_sara_1', 'm_sara_2', 'm_sara_0']);
    await controller.setPinned('sara', 'm_sara_1', false);
    expect(controller.pinned.map((p) => p.messageId), <String>['m_sara_0', 'm_sara_2']);

    // Many labels per chat, unread-dot mirror and chat list dots.
    await repo.saveLabel(
      SgChatLabel(
        id: 'l_work',
        name: 'Work',
        color: 'info',
        sortOrder: 0,
        createdAtMs: now,
        updatedAtMs: now,
      ),
    );
    await repo.saveLabel(
      SgChatLabel(
        id: 'l_family',
        name: 'Family',
        color: 'success',
        sortOrder: 1,
        createdAtMs: now,
        updatedAtMs: now,
      ),
    );
    await repo.setChatLabels('sara', <String>['l_work', 'l_family']);
    expect((await repo.loadChatLabels())['sara'], <String>['l_family', 'l_work']);
    final chat = await device.db.chatById('sara');
    expect(chat!.labelColor, 'info');
    final list = await SgChatListRepository(
      openDatabase: device.runtime.database,
      clockMs: () => now,
    ).loadChats(const SgChatListFilter(archived: false, spaceId: 'personal'));
    final sara = list.items.firstWhere((item) => item.chatId == 'sara');
    expect(sara.labelColors, <String>['info', 'success']);
    await repo.deleteLabel('l_work');
    expect((await repo.loadChatLabels())['sara'], <String>['l_family']);
    expect((await device.db.chatById('sara'))!.labelColor, 'success');
  });

  test('ORG-04 real database keeps saved notes with tags and delete', () async {
    final device = await _seed('saved');
    final repo = SgOrganisationRepository(
      openDatabase: device.runtime.database,
      clockMs: () => now,
    );
    final controller = SgOrganisationController(backend: repo, clockMs: () => now);
    addTearDown(controller.dispose);
    await controller.loadSaved();
    expect(controller.status, SgOrganisationStatus.empty);
    await controller.saveNote(body: 'Buy milk', tags: <String>['Home', 'home', 'Errands']);
    await controller.saveNote(body: 'Call Ali', tags: <String>['work']);
    expect(controller.savedNotes, hasLength(2));
    final milk = controller.savedNotes.firstWhere((note) => note.body == 'Buy milk');
    expect(milk.tags, <String>['home', 'errands']);
    await controller.deleteNote(milk.id);
    expect(controller.savedNotes.single.body, 'Call Ali');
  });

  test('PER-01 STA-06 persona shows in the right chat only and travels on sent messages', () async {
    final device = await _seed('persona');
    final repo = SgOrganisationRepository(
      openDatabase: device.runtime.database,
      clockMs: () => now,
    );
    final org = SgOrganisationController(backend: repo, clockMs: () => now);
    addTearDown(org.dispose);
    await org.loadPersonas();
    await org.savePersona(name: 'Work Me', bio: 'At the office', ringColor: 'info');
    await org.savePersona(name: 'Friend Me', bio: 'Off duty', ringColor: 'success');
    final work = org.personas.firstWhere((persona) => persona.name == 'Work Me');
    final friend = org.personas.firstWhere((persona) => persona.name == 'Friend Me');
    await org.assignPersona('sara', work.id);
    await org.assignPersona('bilal', friend.id);
    expect(org.personaForChat('sara')!.id, work.id);
    expect(org.personaForChat('bilal')!.id, friend.id);
    await org.assignPersona('bilal', null);
    expect(org.personaForChat('sara')!.id, work.id);
    expect(org.personaForChat('bilal'), isNull);

    final messaging = SgMessagingRepository(
      openDatabase: device.runtime.database,
      sender: _EmptySender(),
      targetResolver: (chatId) async => SgOutboxTarget(username: chatId, deviceId: 'dev-b'),
      sealer: _PlainSealer(),
      clockMs: () => now,
    );
    addTearDown(messaging.close);
    final saraChat = SgChatController(
      chatId: 'sara',
      backend: messaging,
      clockMs: () => now,
      undoWindowOverrideMs: 0,
      sendingPersonaId: work.id,
    );
    addTearDown(saraChat.dispose);
    await saraChat.load();
    await saraChat.send('Salam from work');
    final sent = (await messaging.loadMessages('sara'))
        .firstWhere((row) => row.body == 'Salam from work');
    expect(sent.personaId, work.id);
    expect(sent.toWireJson()['persona'], work.id);
    await org.deletePersona(work.id);
    expect(org.personaForChat('sara'), isNull);
  });

  test('PER-02 STA-05 burner usernames use the gateway, count down, auto-extend once, revoke and archive chats on expiry', () async {
    final device = await _seed('burner');
    final client = _FakeBurnerClient();
    final repo = SgOrganisationRepository(
      openDatabase: device.runtime.database,
      burnerClient: client,
      clockMs: () => now,
    );
    final controller = SgOrganisationController(backend: repo, clockMs: () => now);
    addTearDown(controller.dispose);
    await controller.createBurner(username: 'Temp_New', endAtMs: now + 7 * 86400000);
    expect(client.calls, 1);
    expect(client.lastUsername, 'temp_new');
    expect(client.lastTtl, 7 * 86400);
    expect(client.lastKey, isNotEmpty);
    final created = controller.burners.firstWhere((b) => b.username == 'temp_new');
    expect(created.endAtMs, now + 7 * 86400000);
    expect(created.remainingMsAt(now), 7 * 86400000);
    expect(created.canAutoExtend, isTrue);

    await controller.autoExtendBurner('temp_new');
    final extended = controller.burners.firstWhere((b) => b.username == 'temp_new');
    expect(extended.autoExtended, isTrue);
    expect(extended.canAutoExtend, isFalse);
    expect(extended.endAtMs, now + 14 * 86400000);
    await controller.autoExtendBurner('temp_new');
    expect(controller.errorCode, 'auto_extend_unavailable');

    // Revoke goes through the gateway and archives linked chats.
    await controller.revokeBurner('temp_new');
    expect(client.revokeCalls, 1);
    expect(controller.burners.firstWhere((b) => b.username == 'temp_new').isRevoked, isTrue);
    expect((await device.db.chatById('burner_chat'))!.archived, isTrue);

    // Expiry archive: insert an expired burner linked to another chat.
    await device.db
        .into(device.db.chats)
        .insert(
          ChatsCompanion.insert(
            id: 'old_chat',
            createdAt: now,
            updatedAt: now,
            title: const Value('Old'),
            burnerUsername: const Value('temp_old'),
          ),
        );
    await device.db
        .into(device.db.burnerNames)
        .insert(
          BurnerNamesCompanion.insert(
            username: 'temp_old',
            endAtMs: now - 1000,
            createdAtMs: now - 2000,
          ),
        );
    final archived = await repo.expireBurners(nowMs: now);
    expect(archived, greaterThanOrEqualTo(1));
    expect((await device.db.chatById('old_chat'))!.archived, isTrue);

    // Gateway error maps to a typed error for the screen.
    client.error = const SgOrganisationException('username_taken');
    await controller.createBurner(username: 'taken', endAtMs: now + 86400000);
    expect(controller.errorCode, 'username_taken');
  });

  test('SCR-031 SCR-032 chat info counts and media gallery read real rows', () async {
    final device = await _seed('info');
    final repo = SgOrganisationRepository(
      openDatabase: device.runtime.database,
      clockMs: () => now,
    );
    await repo.setStarred('m_sara_0', true, nowMs: now);
    await repo.setPinned('sara', 'm_sara_0', true, nowMs: now);
    await repo.setPinned('sara', 'm_sara_1', true, nowMs: now);
    await repo.saveLabel(
      SgChatLabel(
        id: 'l_work',
        name: 'Work',
        color: 'info',
        sortOrder: 0,
        createdAtMs: now,
        updatedAtMs: now,
      ),
    );
    await repo.setChatLabels('sara', <String>['l_work']);
    await repo.savePersona(
      const SgPersona(
        id: 'p1',
        name: 'Work Me',
        bio: '',
        ringColor: 'info',
        createdAtMs: now,
        updatedAtMs: now,
      ),
    );
    await repo.assignPersona('sara', 'p1', nowMs: now);

    final info = await repo.loadChatInfo('sara');
    expect(info, isNotNull);
    expect(info!.title, 'Sara Khan');
    expect(info.messageCount, 3);
    expect(info.starredCount, 1);
    expect(info.pinnedCount, 2);
    expect(info.labelIds, <String>['l_work']);
    expect(info.personaId, 'p1');
    expect(info.muted, isFalse);
    expect(await repo.loadChatInfo('missing'), isNull);

    await device.db
        .into(device.db.messages)
        .insert(
          MessagesCompanion.insert(
            id: 'm_link',
            chatId: 'sara',
            payload: Uint8List.fromList(<int>[9]),
            state: 'sent',
            createdAt: now + 90000,
            body: const Value('Look at https://example.com/news'),
          ),
        );
    await device.db
        .into(device.db.linkPreviews)
        .insert(
          LinkPreviewsCompanion.insert(
            urlKey: 'https://example.com/news',
            url: 'https://example.com/news',
            title: 'Daily News',
            description: 'Headlines',
            imageUrl: const Value('https://cdn.example.com/a.png'),
            fetchedAtMs: now,
            expiresAtMs: now + 7 * 86400000,
          ),
        );
    final media = await repo.loadMedia('sara');
    expect(media, hasLength(1));
    expect(media.single.messageId, 'm_link');
    expect(media.single.title, 'Daily News');
    expect(media.single.imageUrl, 'https://cdn.example.com/a.png');
    expect(await repo.loadMedia('bilal'), isEmpty);
  });
}
