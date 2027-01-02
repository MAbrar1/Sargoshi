// @summary Real-database tests for P07B-S07: schema v19 Spaces and audience list tables, Personal seed, multi-Space chat links, Space delete re-parenting, unread counts, audience lists with members and usage flags, status audience links and quiet hours.
// SG:SPC-01 SG:ORG-16 SG:STB-26 SG:STE-31 SG:STE-32 SG:CMP-33 SG:CMP-41 SG:SCR-187 SG:SCR-188 SG:SCR-208
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_migrations.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_spaces_models.dart';
import 'package:sargoshi/data/sg_spaces_repository.dart';

class _Db {
  _Db(this.dir, this.runtime, this.db, this.repository);

  final Directory dir;
  final SgDatabaseRuntime runtime;
  final SgDatabase db;
  final SgSpacesRepository repository;

  static Future<_Db> open() async {
    final dir = Directory.systemTemp.createTempSync('sg_s07_');
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: FileSgDatabaseKeyStore(dir),
      clockMs: () => 1700000000000,
    );
    await runtime.start();
    final db = await runtime.database();
    final repository = SgSpacesRepository(
      openDatabase: () async => db,
      clockMs: () => 1700000000000,
    );
    return _Db(dir, runtime, db, repository);
  }

  Future<void> addChat(
    String id, {
    String spaceId = sgPersonalSpaceId,
    int unreadCount = 0,
    bool archived = false,
  }) => db.into(db.chats).insert(
    ChatsCompanion.insert(
      id: id,
      title: Value(id),
      spaceId: Value(spaceId),
      unreadCount: Value(unreadCount),
      archived: Value(archived),
      createdAt: 1,
      updatedAt: 1,
    ),
  );

  Future<void> dispose() async {
    await db.close();
    await runtime.dispose();
    final key = await FileSgDatabaseKeyStore(dir).loadOrCreateKey();
    key.zeroize();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }
}

SgSpace _space(
  String id, {
  required String name,
  int sortOrder = 0,
  bool builtin = false,
  SgSpaceNotifyProfile notify = SgSpaceNotifyProfile.all,
  int? quietStart,
  int? quietEnd,
}) => SgSpace(
  id: id,
  name: name,
  icon: 'star',
  color: 'info',
  sortOrder: sortOrder,
  builtin: builtin,
  notifyProfile: notify,
  quietStartMin: quietStart,
  quietEndMin: quietEnd,
  createdAtMs: 1700000000000,
  updatedAtMs: 1700000000000,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('SPC-01 ORG-16 STE-31 STE-32 STB-26 schema v19 adds Space and audience list tables with indexes', () async {
    final device = await _Db.open();
    addTearDown(device.dispose);
    expect(sgDatabaseSchemaVersion, 19);
    final version = await device.db
        .customSelect('PRAGMA user_version')
        .getSingle();
    expect(version.data.values.first, 19);
    final columns = await device.db.schemaColumns();
    expect(columns.keys.toSet(), sgExpectedSchemaColumns.keys.toSet());
    for (final entry in sgExpectedSchemaColumns.entries) {
      expect(columns[entry.key], entry.value, reason: 'columns ${entry.key}');
    }
    expect(
      columns.keys,
      containsAll(<String>[
        'spaces',
        'chat_spaces',
        'audience_lists',
        'audience_list_members',
        'status_audience_lists',
      ]),
    );
    final indexes = await device.db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
        .get();
    final names = indexes.map((row) => row.read<String>('name')).toSet();
    expect(
      names,
      containsAll(<String>[
        'idx_chat_spaces_space',
        'idx_audience_members_list',
      ]),
    );
    final spaces = await device.repository.listSpaces();
    expect(spaces.map((space) => space.id), <String>[sgPersonalSpaceId]);
    expect(spaces.single.builtin, isTrue);
    expect(spaces.single.icon, 'user-circle');
    expect(spaces.single.color, 'accent');
  });

  test('SPC-01 STE-31 STE-32 Spaces save, reorder, multi-Space membership, unread counts and delete', () async {
    final device = await _Db.open();
    addTearDown(device.dispose);
    final repo = device.repository;
    await repo.saveSpace(_space('work', name: 'Work', sortOrder: 1));
    await repo.saveSpace(_space('family', name: 'Family', sortOrder: 2));
    expect(
      (await repo.listSpaces()).map((space) => space.id),
      <String>['personal', 'work', 'family'],
    );
    await repo.reorderSpaces(
      <String>['family', 'personal', 'work'],
      nowMs: 1700000000001,
    );
    expect(
      (await repo.listSpaces()).map((space) => space.id),
      <String>['family', 'personal', 'work'],
    );

    await device.addChat('c_work', spaceId: 'work', unreadCount: 2);
    await device.addChat('c_personal', unreadCount: 1);
    await device.addChat('c_archived', spaceId: 'work', archived: true);
    await repo.setChatSpaces(
      'c_work',
      <String>{'work', 'family'},
      nowMs: 1700000000002,
    );
    expect(
      (await repo.chatSpaces('c_work')).toSet(),
      <String>{'work', 'family'},
    );
    final counts = await repo.spaceUnreadCounts();
    expect(counts['work'], 1);
    expect(counts['family'], 1);
    expect(counts['personal'], 1);

    // An empty selection falls back to Personal.
    await repo.setChatSpaces('c_work', <String>{}, nowMs: 1700000000003);
    expect(await repo.chatSpaces('c_work'), <String>['personal']);
    final chat = await (device.db.select(
      device.db.chats,
    )..where((t) => t.id.equals('c_work'))).getSingle();
    expect(chat.spaceId, 'personal');

    // Chats with no other Space move back to Personal on delete.
    await repo.setChatSpaces(
      'c_work',
      <String>{'work'},
      nowMs: 1700000000004,
    );
    await repo.deleteSpace('work');
    expect((await repo.listSpaces()).map((space) => space.id), isNot(contains('work')));
    expect(await repo.chatSpaces('c_work'), <String>['personal']);
    // Built-in Personal can never be deleted.
    await repo.deleteSpace('personal');
    expect(
      (await repo.listSpaces()).map((space) => space.id),
      contains('personal'),
    );
  });

  test('ORG-16 STB-26 CMP-41 audience lists save usage flags, members, delete and status audience links', () async {
    final device = await _Db.open();
    addTearDown(device.dispose);
    final repo = device.repository;
    await device.db.into(device.db.contacts).insert(
      ContactsCompanion.insert(
        username: 'sara',
        displayName: 'Sara',
        source: 'manual',
        addedAtMs: 1,
      ),
    );
    await device.db.into(device.db.contacts).insert(
      ContactsCompanion.insert(
        username: 'hamza',
        displayName: 'Hamza',
        source: 'manual',
        addedAtMs: 2,
      ),
    );
    expect(await repo.audiencePeople(), <String>['hamza', 'sara']);

    await repo.saveAudienceList(
      const SgAudienceList(
        id: 'family',
        name: 'Family',
        color: 'success',
        useLastSeen: true,
        useMoments: true,
        useCalls: false,
        useStatus: true,
        createdAtMs: 10,
        updatedAtMs: 10,
      ),
    );
    await repo.setAudienceListMembers(
      'family',
      <String>{' Sara ', 'HAMZA', ''},
      nowMs: 11,
    );
    var lists = await repo.listAudienceLists();
    expect(lists.single.members, <String>['hamza', 'sara']);
    expect(lists.single.uses(SgAudienceUse.lastSeen), isTrue);
    expect(lists.single.uses(SgAudienceUse.moments), isTrue);
    expect(lists.single.uses(SgAudienceUse.calls), isFalse);
    expect(lists.single.uses(SgAudienceUse.status), isTrue);

    await repo.saveAudienceList(
      lists.single.copyWith(useBroadcast: true, updatedAtMs: 12),
    );
    lists = await repo.listAudienceLists();
    expect(lists.single.useBroadcast, isTrue);

    await device.db.saveStatus(
      statusText: 'Busy',
      emoji: '',
      endAtMs: null,
      audience: 'contacts',
      source: 'manual',
      presetId: null,
      setAtMs: 100,
      updatedAtMs: 100,
    );
    await device.db.setStatusAudienceLists(<String>['family'], nowMs: 100);
    expect(await device.db.statusAudienceListIds(), <String>['family']);
    await device.db.clearStatus();
    expect(await device.db.statusAudienceListIds(), isEmpty);
    final links = await device.db.select(device.db.statusAudienceLists).get();
    expect(links, isEmpty);

    await repo.deleteAudienceList('family');
    expect(await repo.listAudienceLists(), isEmpty);
    final members = await device.db.select(device.db.audienceListMembers).get();
    expect(members, isEmpty);
  });

  test('SPC-01 STE-32 quiet hours and Space model helpers', () {
    final now = DateTime(2027, 1, 2, 12).millisecondsSinceEpoch;
    final all = SgSpace.personal;
    expect(sgSpaceMutedAt(all, now), isFalse);
    final muted = SgSpace.personal.copyWith(
      notifyProfile: SgSpaceNotifyProfile.muted,
    );
    expect(sgSpaceMutedAt(muted, now), isTrue);
    final afterHours = SgSpace.personal.copyWith(
      notifyProfile: SgSpaceNotifyProfile.afterHours,
      quietStartMin: sgSpaceAfterHoursStartMin,
      quietEndMin: sgSpaceAfterHoursEndMin,
    );
    int at(int hour, [int minute = 0]) =>
        DateTime(2027, 1, 2, hour, minute).millisecondsSinceEpoch;
    expect(sgSpaceMutedAt(afterHours, at(10)), isFalse);
    expect(sgSpaceMutedAt(afterHours, at(17, 59)), isFalse);
    expect(sgSpaceMutedAt(afterHours, at(18)), isTrue);
    expect(sgSpaceMutedAt(afterHours, at(23, 30)), isTrue);
    expect(sgSpaceMutedAt(afterHours, at(0, 5)), isTrue);
    expect(sgSpaceMutedAt(afterHours, at(7, 59)), isTrue);
    expect(sgSpaceMutedAt(afterHours, at(8)), isFalse);

    expect(sgValidSpaceName(''), isFalse);
    expect(sgValidSpaceName('Work'), isTrue);
    expect(sgValidSpaceName('a' * 25), isFalse);
    expect(sgValidAudienceListName(''), isFalse);
    expect(sgValidAudienceListName('Family'), isTrue);
    expect(sgValidAudienceListName('a' * 33), isFalse);
    expect(sgSpacePresets.map((preset) => preset.id), <String>[
      sgWorkSpaceId,
      sgFamilySpaceId,
      sgSchoolSpaceId,
    ]);
    expect(SgSpaceNotifyProfileWire.fromWire('after_hours'), SgSpaceNotifyProfile.afterHours);
    expect(SgSpaceNotifyProfileWire.fromWire('unknown'), SgSpaceNotifyProfile.all);
    expect(SgSpacesSetting.id, 'STE-32');
    expect(SgChatSpaceSetting.id, 'STE-31');
    expect(SgAudienceListsSetting.id, 'STB-26');
    expect(SgAudienceListsSetting.featureId, 'ORG-16');
  });
}
