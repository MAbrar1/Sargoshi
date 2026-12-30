// @summary Real-database tests for P07A-S02: schema v11, cursor paging, pin limit and reorder, mute presets with until-I-read, archive with mention and STE-12 unarchive, folders, unread counts, Space density, swipe prefs and settings metadata.
// SG:PRF-04 SG:ORG-13 SG:ORG-01 SG:ORG-02 SG:ORG-05 SG:ORG-07 SG:STE-12 SG:STE-13 SG:STF-03 SG:STE-30
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/generated/sg_settings_catalog.g.dart';
import 'package:sargoshi/data/sg_chat_list_models.dart';
import 'package:sargoshi/data/sg_chat_list_repository.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_migrations.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/data/sg_messaging_repository.dart';
import 'package:sargoshi/data/sg_outbox_delivery.dart';
import 'package:sargoshi/data/sg_ratchet_sealer.dart';
import 'package:sargoshi/data/sg_transport.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../support/sg_test_support.dart';

class _Device {
  _Device(this.dir, this.store, this.runtime, this.db);

  final Directory dir;
  final FileSgDatabaseKeyStore store;
  final SgDatabaseRuntime runtime;
  final SgDatabase db;

  static Future<_Device> open(String label, int clockMs) async {
    final dir = Directory.systemTemp.createTempSync('sg_list_${label}_');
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

class _NullSender implements SgRelaySender {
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

Future<void> _insertChat(
  SgDatabase db,
  String id, {
  int updatedAt = 1700000000000,
  String preview = '',
  int unread = 0,
  bool archived = false,
  String? folderId,
}) => db
    .into(db.chats)
    .insert(
      ChatsCompanion.insert(
        id: id,
        createdAt: updatedAt,
        updatedAt: updatedAt,
        title: Value('Chat $id'),
        lastPreview: Value(preview),
        lastMessageAtMs: Value(updatedAt),
        unreadCount: Value(unread),
        archived: Value(archived),
        folderId: Value(folderId),
      ),
    );

Future<List<SgChatSummary>> _allChats(
  SgChatListRepository repo, [
  SgChatListFilter filter = const SgChatListFilter(),
]) async {
  final page = await repo.loadChats(filter, limit: 100);
  return <SgChatSummary>[...page.pinned, ...page.items];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('schema v13 adds organisation and persona columns and tables through the migration', () async {
    final device = await _Device.open('schema', 1700000000000);
    addTearDown(device.dispose);
    expect(sgDatabaseSchemaVersion, 13);
    expect(sgMigrationV10ToV11Statements, hasLength(14));
    expect(sgMigrationV11ToV12Statements, hasLength(15));
    expect(sgMigrationV12ToV13Statements, hasLength(13));
    final columns = await device.db.schemaColumns();
    expect(columns.keys.toSet(), sgExpectedSchemaColumns.keys.toSet());
    for (final entry in sgExpectedSchemaColumns.entries) {
      expect(columns[entry.key], entry.value, reason: 'columns ${entry.key}');
    }
    final version = await device.db
        .customSelect('PRAGMA user_version')
        .getSingle();
    expect(version.data.values.first, 13);
  });

  test('ORG-01 ORG-07 ORG-02 ORG-13 PRF-04 real database keeps pin, mute, archive, unread, folders and density', () async {
    var now = 1700000000000;
    final device = await _Device.open('list', now);
    addTearDown(device.dispose);
    final repo = SgChatListRepository(
      openDatabase: device.runtime.database,
      clockMs: () => now,
    );
    addTearDown(repo.close);
    await _insertChat(device.db, 'a', updatedAt: now + 1, unread: 2);
    await _insertChat(device.db, 'b', updatedAt: now + 2, unread: 1);
    await _insertChat(device.db, 'c', updatedAt: now + 3);
    await repo.saveFolder(
      SgChatFolder(
        id: 'work',
        name: 'Work',
        icon: 'star',
        color: 'info',
        sortOrder: 0,
        rule: SgFolderRule.manual,
        createdAtMs: now,
        updatedAtMs: now,
      ),
    );
    await repo.assignFolder('b', 'work');
    final counts = await repo.folderUnreadCounts();
    expect(counts['work'], 1);

    // Pin limit is five and pins keep their order.
    for (final id in <String>['c', 'a', 'b']) {
      await repo.pinChat(id, nowMs: now);
    }
    await repo.reorderPins(<String>['b', 'c', 'a']);
    await _insertChat(device.db, 'd', updatedAt: now + 4);
    await _insertChat(device.db, 'e', updatedAt: now + 5);
    await repo.pinChat('d', nowMs: now);
    await repo.pinChat('e', nowMs: now);
    await _insertChat(device.db, 'f', updatedAt: now + 6);
    await expectLater(
      repo.pinChat('f', nowMs: now),
      throwsA(isA<SgPinLimitException>()),
    );
    final page = await repo.loadChats(const SgChatListFilter(), limit: 10);
    expect(page.pinned.map((c) => c.chatId).toList(), <String>[
      'b',
      'c',
      'a',
      'd',
      'e',
    ]);
    expect(page.items.map((c) => c.chatId).toList(), <String>['f']);
    await repo.unpinChat('b');
    final afterUnpin = await repo.loadChats(const SgChatListFilter(), limit: 10);
    expect(afterUnpin.pinned.map((c) => c.chatId).toList(), <String>[
      'c',
      'a',
      'd',
      'e',
    ]);
    await repo.unpinChat('b');
    expect(
      (await repo.loadChats(const SgChatListFilter(), limit: 10))
          .pinned
          .map((c) => c.chatId),
      isNot(contains('b')),
    );

    // Mark unread and label colour.
    await repo.markUnread('c', unread: true);
    var c = (await _allChats(repo))
        .firstWhere((chat) => chat.chatId == 'c');
    expect(c.markedUnread, isTrue);
    expect(c.isUnread, isTrue);
    await repo.setLabelColor('c', 'danger');
    c = (await _allChats(repo))
        .firstWhere((chat) => chat.chatId == 'c');
    expect(c.labelColor, 'danger');

    // Mute presets and until-I-read clears on markRead.
    await repo.muteChat('a', SgMuteChoice.oneHour, nowMs: now);
    var a = (await _allChats(repo))
        .firstWhere((chat) => chat.chatId == 'a');
    expect(a.isMutedAt(now + 3599999), isTrue);
    expect(a.isMutedAt(now + 3600001), isFalse);
    await repo.muteChat('a', SgMuteChoice.always, nowMs: now);
    a = (await _allChats(repo))
        .firstWhere((chat) => chat.chatId == 'a');
    expect(a.isMutedAt(now + 999999999), isTrue);
    await repo.muteChat('a', SgMuteChoice.untilRead, nowMs: now);
    a = (await _allChats(repo))
        .firstWhere((chat) => chat.chatId == 'a');
    expect(a.muteUntilRead, isTrue);
    expect(a.isMutedAt(now), isTrue);
    await repo.markRead('a');
    a = (await _allChats(repo))
        .firstWhere((chat) => chat.chatId == 'a');
    expect(a.isMutedAt(now), isFalse);
    expect(a.unreadCount, 0);
    await repo.muteChat('a', SgMuteChoice.off, nowMs: now);
    await repo.muteChat('a', SgMuteChoice.eightHours, nowMs: now);
    a = (await _allChats(repo))
        .firstWhere((chat) => chat.chatId == 'a');
    expect(a.muteUntilMs, now + 8 * 3600000);
    await repo.muteChat('a', SgMuteChoice.oneWeek, nowMs: now);
    a = (await _allChats(repo))
        .firstWhere((chat) => chat.chatId == 'a');
    expect(a.muteUntilMs, now + 7 * 86400000);

    // Archive and folder auto-rules.
    await repo.archiveChat('a', true, nowMs: now);
    final archived = await repo.loadChats(
      const SgChatListFilter(archived: true),
      limit: 30,
    );
    expect(
      <SgChatSummary>[...archived.pinned, ...archived.items]
          .map((c) => c.chatId),
      contains('a'),
    );
    await repo.archiveChat('a', false, nowMs: now);

    await repo.saveFolder(
      SgChatFolder(
        id: 'unread',
        name: 'Unread',
        icon: 'bell-slash',
        color: 'warning',
        sortOrder: 1,
        rule: SgFolderRule.unread,
        createdAtMs: now,
        updatedAtMs: now,
      ),
    );
    await repo.saveFolder(
      SgChatFolder(
        id: 'muted',
        name: 'Muted',
        icon: 'bell-slash',
        color: 'vault',
        sortOrder: 2,
        rule: SgFolderRule.muted,
        createdAtMs: now,
        updatedAtMs: now,
      ),
    );
    await repo.saveFolder(
      SgChatFolder(
        id: 'pinned',
        name: 'Pinned',
        icon: 'push-pin',
        color: 'success',
        sortOrder: 3,
        rule: SgFolderRule.pinned,
        createdAtMs: now,
        updatedAtMs: now,
      ),
    );
    final unreadPage = await repo.loadChats(
      const SgChatListFilter(folderId: 'unread', folderRule: SgFolderRule.unread),
      limit: 30,
    );
    expect(
      <SgChatSummary>[...unreadPage.pinned, ...unreadPage.items]
          .map((c) => c.chatId)
          .toSet(),
      containsAll(<String>['b', 'c']),
    );
    final mutedPage = await repo.loadChats(
      const SgChatListFilter(folderId: 'muted', folderRule: SgFolderRule.muted),
      limit: 30,
    );
    expect(
      <SgChatSummary>[...mutedPage.pinned, ...mutedPage.items]
          .map((c) => c.chatId)
          .toSet(),
      containsAll(<String>['a']),
    );
    final pinnedFolder = await repo.loadChats(
      const SgChatListFilter(
        folderId: 'pinned',
        folderRule: SgFolderRule.pinned,
      ),
      limit: 30,
    );
    expect(pinnedFolder.pinned.map((c) => c.chatId), contains('c'));
    expect(pinnedFolder.items, isEmpty);
    final workPage = await repo.loadChats(
      const SgChatListFilter(folderId: 'work', folderRule: SgFolderRule.manual),
      limit: 30,
    );
    expect(workPage.items.single.chatId, 'b');
    final unreadOnly = await repo.loadChats(
      const SgChatListFilter(unreadOnly: true),
      limit: 30,
    );
    expect(
      unreadOnly.items.every((chat) => chat.isUnread || chat.isPinned),
      isTrue,
    );
    final countsAll = await repo.folderUnreadCounts();
    expect(countsAll['work'], 1);
    expect(countsAll['unread'], 2);
    expect(countsAll['muted'], 0);
    expect(countsAll['pinned'], greaterThanOrEqualTo(1));

    // Folder order, edit and delete clears membership but keeps chats.
    await repo.reorderFolders(<String>['unread', 'work', 'muted', 'pinned'], nowMs: now);
    expect(
      (await repo.listFolders()).map((f) => f.id).toList(),
      <String>['unread', 'work', 'muted', 'pinned'],
    );
    final work = (await repo.listFolders())
        .firstWhere((folder) => folder.id == 'work');
    await repo.saveFolder(work.copyWith(name: 'Office', color: 'success'));
    final edited = (await repo.listFolders())
        .firstWhere((folder) => folder.id == 'work');
    expect(edited.name, 'Office');
    expect(edited.color, 'success');
    await repo.deleteFolder('work');
    final chatB = (await _allChats(repo))
        .firstWhere((chat) => chat.chatId == 'b');
    expect(chatB.folderId, isNull);

    // Per-Space density.
    expect(await repo.readSpaceDensity('personal'), isNull);
    await repo.writeSpaceDensity(
      'personal',
      SgChatDensity.compact,
      nowMs: now,
    );
    expect(await repo.readSpaceDensity('personal'), SgChatDensity.compact);
    await repo.writeSpaceDensity('personal', SgChatDensity.cards, nowMs: now);
    expect(await repo.readSpaceDensity('personal'), SgChatDensity.cards);
  });

  test('PRF-04 chat list pages by cursor with no gaps or repeats', () async {
    final now = 1700000000000;
    final device = await _Device.open('pages', now);
    addTearDown(device.dispose);
    final repo = SgChatListRepository(
      openDatabase: device.runtime.database,
      clockMs: () => now,
    );
    addTearDown(repo.close);
    for (var i = 0; i < 75; i++) {
      await _insertChat(device.db, 'chat_$i', updatedAt: now + i * 1000);
    }
    await repo.pinChat('chat_70', nowMs: now);
    await _insertChat(device.db, 'archived_1', updatedAt: now + 900000, archived: true);

    final seen = <String>[];
    SgChatCursor? cursor;
    var pages = 0;
    var hasMore = true;
    while (hasMore) {
      final page = await repo.loadChats(
        const SgChatListFilter(),
        cursor: cursor,
        limit: 20,
      );
      pages++;
      if (pages == 1) {
        expect(page.pinned.map((c) => c.chatId).toList(), <String>['chat_70']);
      } else {
        expect(page.pinned.map((c) => c.chatId).toList(), <String>['chat_70']);
      }
      seen.addAll(page.items.map((c) => c.chatId));
      expect(page.items.any((c) => c.chatId == 'chat_70'), isFalse);
      expect(page.items.any((c) => c.chatId == 'archived_1'), isFalse);
      cursor = page.nextCursor;
      hasMore = page.hasMore;
    }
    expect(pages, 4);
    expect(seen, hasLength(74));
    expect(seen.toSet(), hasLength(74));
    expect(seen.first, 'chat_74');
    expect(seen.last, 'chat_0');
    expect(seen.contains('archived_1'), isFalse);
    final archived = await repo.loadChats(
      const SgChatListFilter(archived: true),
      limit: 20,
    );
    expect(archived.items.single.chatId, 'archived_1');
  });

  test('ORG-01 incoming message updates preview, unread, mute and archive rule', () async {
    var now = 1700000000000;
    final device = await _Device.open('incoming', now);
    addTearDown(device.dispose);
    final bridge = RecordingPlatformBridge();
    final repo = SgMessagingRepository(
      openDatabase: device.runtime.database,
      sender: _NullSender(),
      targetResolver: (chatId) async =>
          SgOutboxTarget(username: chatId, deviceId: 'dev-b'),
      sealer: _PlainSealer(),
      clockMs: () => now,
      bridge: bridge,
      selfUsername: 'alice',
    );
    addTearDown(repo.close);
    final list = SgChatListRepository(
      openDatabase: device.runtime.database,
      clockMs: () => now,
    );
    addTearDown(list.close);

    Future<void> incoming(String id, String body, int offset, {String chatId = 'bob'}) async {
      final message = SgStoredMessage(
        id: id,
        chatId: chatId,
        direction: SgMessageDirection.incoming,
        kind: SgMessageKind.text,
        body: body,
        state: SgMessageState.delivered,
        createdAtMs: now + offset,
      );
      await repo.applyIncomingEnvelope(
        chatId: chatId,
        senderUsername: chatId,
        senderDeviceId: 'dev-b',
        envelope: message.toWireBytes(),
      );
    }

    await incoming('msg-in-0001', 'Salam', 1);
    var page = await list.loadChats(const SgChatListFilter(), limit: 10);
    var bob = page.items.single;
    expect(bob.chatId, 'bob');
    expect(bob.lastPreview, 'Salam');
    expect(bob.unreadCount, 1);
    expect(bob.lastMessageAtMs, now + 1);

    await incoming('msg-in-0002', 'Kaisa hai?', 2);
    bob = (await list.loadChats(const SgChatListFilter(), limit: 10)).items.single;
    expect(bob.unreadCount, 2);
    expect(bob.lastPreview, 'Kaisa hai?');

    // A redelivered envelope does not count twice or change the preview.
    await incoming('msg-in-0002', 'Kaisa hai?', 2);
    bob = (await list.loadChats(const SgChatListFilter(), limit: 10)).items.single;
    expect(bob.unreadCount, 2);
    expect(bob.lastPreview, 'Kaisa hai?');

    // Default STE-12 Stay archived: a normal message stays archived.
    await list.archiveChat('bob', true, nowMs: now);
    await incoming('msg-in-0003', 'Hello there', 3);
    bob = (await list.loadChats(
      const SgChatListFilter(archived: true),
      limit: 10,
    )).items.single;
    expect(bob.archived, isTrue);
    expect(bob.unreadCount, 3);

    // A mention unarchives the chat even when STE-12 is Stay archived.
    await incoming('msg-in-0004', 'Hey @alice check this', 4);
    page = await list.loadChats(const SgChatListFilter(), limit: 10);
    expect(page.items.single.archived, isFalse);
    // Toolbar mention placement does not count.
    await list.archiveChat('bob', true, nowMs: now);
    await incoming('msg-in-0005', 'Email me at bob@alice2.com', 5);
    expect(
      (await list.loadChats(const SgChatListFilter(archived: true), limit: 10))
          .items
          .single
          .archived,
      isTrue,
    );

    // STE-12 Unarchive on new message unarchives on any message.
    await bridge.writeSetting(
      SgSettingKeys.archivedChats,
      SgArchiveBehavior.unarchiveOnMessage.wireValue,
    );
    await incoming('msg-in-0006', 'Back again', 6);
    page = await list.loadChats(const SgChatListFilter(), limit: 10);
    expect(page.items.single.archived, isFalse);
    expect(page.items.single.unreadCount, 6);

    // Mark read clears the unread count.
    await list.markRead('bob');
    bob = (await list.loadChats(const SgChatListFilter(), limit: 10)).items.single;
    expect(bob.unreadCount, 0);
    expect(bob.isUnread, isFalse);
  });

  test('ORG-05 STE-12 STE-13 STF-03 STE-30 settings metadata and swipe prefs match the spec', () async {
    final catalogChecks = <String, String>{
      SgArchiveSetting.id: SgArchiveSetting.settingText,
      SgFolderSetting.id: SgFolderSetting.settingText,
      SgMuteSetting.id: SgMuteSetting.settingText,
      SgDensitySetting.id: SgDensitySetting.settingText,
    };
    for (final entry in catalogChecks.entries) {
      final def = SgSettingsCatalog.findById(entry.key);
      expect(def, isNotNull, reason: entry.key);
      expect(def!.setting, entry.value);
      expect(def.feature, isNotEmpty);
    }
    expect(SgArchiveSetting.group, 'Chats');
    expect(SgArchiveSetting.scope, 'G');
    expect(SgArchiveSetting.defaultValueText, 'Stay archived');
    expect(SgArchiveSetting.optionsText, 'Stay archived, Unarchive on new message');
    expect(SgFolderSetting.scope, 'G');
    expect(SgFolderSetting.defaultValueText, 'None');
    expect(SgFolderSetting.optionsText, 'Create, order, auto-rules');
    expect(SgMuteSetting.scope, 'C');
    expect(SgMuteSetting.defaultValueText, 'Off');
    expect(
      SgMuteSetting.optionsText,
      '1 hour, 8 hours, 1 week, Always',
    );
    expect(SgMuteSetting.options.map((c) => c.labelKey).toList(), <String>[
      'chatMuteOff',
      'chatMuteOneHour',
      'chatMuteEightHours',
      'chatMuteOneWeek',
      'chatMuteAlways',
      'chatMuteUntilRead',
    ]);
    expect(SgDensitySetting.scope, 'G, P');
    expect(SgDensitySetting.defaultValueText, 'Comfortable');
    expect(SgDensitySetting.optionsText, 'Compact, Comfortable, Cards');
    expect(SgDensitySetting.options, SgChatDensity.values);
    expect(SgFolderSetting.optionsText.split(', '), hasLength(3));

    final bridge = RecordingPlatformBridge();
    final prefs = SgChatListPrefs(bridge);
    expect(await prefs.swipePreviewed(), isFalse);
    final defaults = await prefs.loadSwipeMapping();
    expect(defaults.startToEnd, SgSwipeAction.archive);
    expect(defaults.endToStart, SgSwipeAction.markUnread);
    await prefs.saveSwipeMapping(
      const SgSwipeMapping(
        startToEnd: SgSwipeAction.pin,
        endToStart: SgSwipeAction.mute,
      ),
    );
    final loaded = await prefs.loadSwipeMapping();
    expect(loaded.startToEnd, SgSwipeAction.pin);
    expect(loaded.endToStart, SgSwipeAction.mute);
    expect(bridge.writes[SgSettingKeys.chatSwipeActions], 'pin,mute');
    await prefs.markSwipePreviewed();
    expect(await prefs.swipePreviewed(), isTrue);
    expect(bridge.writes[SgSettingKeys.chatSwipePreviewed], 'true');

    expect(await sgReadChatDensityGlobal(bridge), SgChatDensity.comfortable);
    await sgWriteChatDensityGlobal(bridge, SgChatDensity.cards);
    expect(await sgReadChatDensityGlobal(bridge), SgChatDensity.cards);
    expect(bridge.writes[SgSettingKeys.chatListDensity], 'cards');
    expect(await sgReadArchiveBehavior(bridge), SgArchiveBehavior.stayArchived);
    await sgWriteArchiveBehavior(bridge, SgArchiveBehavior.unarchiveOnMessage);
    expect(
      await sgReadArchiveBehavior(bridge),
      SgArchiveBehavior.unarchiveOnMessage,
    );
    expect(bridge.writes[SgSettingKeys.archivedChats], 'unarchive_on_message');

    // The stored mute deadline maps back to exactly one preset.
    const base = 1700000000000;
    expect(sgMuteChoiceFor(0, false, nowMs: base), SgMuteChoice.off);
    expect(sgMuteChoiceFor(0, true, nowMs: base), SgMuteChoice.untilRead);
    expect(sgMuteChoiceFor(-1, false, nowMs: base), SgMuteChoice.always);
    expect(
      sgMuteChoiceFor(base + 3600000, false, nowMs: base),
      SgMuteChoice.oneHour,
    );
    expect(
      sgMuteChoiceFor(base + 8 * 3600000, false, nowMs: base),
      SgMuteChoice.eightHours,
    );
    expect(
      sgMuteChoiceFor(base + 7 * 86400000, false, nowMs: base),
      SgMuteChoice.oneWeek,
    );

    // Mention detection keeps whole-word boundaries.
    expect(sgBodyMentions('Hi @alice!', 'alice'), isTrue);
    expect(sgBodyMentions('Hi @alice', 'alice'), isTrue);
    expect(sgBodyMentions('Hi @alice2', 'alice'), isFalse);
    expect(sgBodyMentions('Hi a@alice', 'alice'), isTrue);
    expect(sgBodyMentions('Hi Alice', 'alice'), isFalse);
    expect(sgBodyMentions('Salam', ''), isFalse);
  });
}
