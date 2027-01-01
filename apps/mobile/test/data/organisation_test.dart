// @summary Real-database tests for P07A-S06: schema v15, starred grouping/search/bulk, many labels and label smart folders, stacked pins, Saved Messages with tags/voice/files/media, personas per chat, media gallery and burner usernames over loopback HTTP with one-time auto-extend and expiry archiving.
// SG:ORG-03 SG:ORG-04 SG:ORG-06 SG:ORG-08 SG:PER-01 SG:PER-02 SG:STA-05 SG:STA-06 SG:SCR-031 SG:SCR-032 SG:SCR-037 SG:SCR-038 SG:SCR-039
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_chat_list_models.dart';
import 'package:sargoshi/data/sg_chat_list_repository.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_migrations.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_organisation.dart';
import 'package:sargoshi/data/sg_organisation_repository.dart';
import 'package:sargoshi/features/chats/application/sg_organisation_controller.dart';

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

Future<void> _seedChat(
  SgDatabase db,
  String id,
  String title, {
  String? burner,
}) => db
    .into(db.chats)
    .insert(
      ChatsCompanion.insert(
        id: id,
        title: Value(title),
        createdAt: 1700000000000,
        updatedAt: 1700000000000,
        burnerUsername: Value(burner),
      ),
    );

Future<void> _seedMessage(
  SgDatabase db,
  String id,
  String chatId,
  String body,
  int createdAtMs, {
  String kind = 'text',
  String? targetId,
}) => db
    .into(db.messages)
    .insert(
      MessagesCompanion.insert(
        id: id,
        chatId: chatId,
        payload: Uint8List.fromList(const <int>[1, 2, 3]),
        state: 'sent',
        createdAt: createdAtMs,
        direction: const Value('incoming'),
        kind: Value(kind),
        body: Value(body),
        targetId: Value(targetId),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;

  test(
    'ORG-03 ORG-04 ORG-06 ORG-08 PER-01 PER-02 schema v15 adds the organisation tables, columns and paging indexes',
    () async {
      final device = await _Device.open('schema', 1700000000000);
      addTearDown(device.dispose);
      expect(sgDatabaseSchemaVersion, 18);
      final version = await device.db
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(version.data.values.first, 18);
      final columns = await device.db.schemaColumns();
      expect(columns.keys.toSet(), sgExpectedSchemaColumns.keys.toSet());
      for (final entry in sgExpectedSchemaColumns.entries) {
        expect(columns[entry.key], entry.value, reason: 'columns ${entry.key}');
      }
      expect(
        columns.keys,
        containsAll(<String>[
          'chat_labels',
          'chat_label_links',
          'message_stars',
          'pinned_messages',
          'personas',
          'chat_personas',
          'burner_usernames',
          'saved_items',
          'saved_item_tags',
          'media_attachments',
        ]),
      );
      expect(columns['chats'], contains('burner_username'));
      expect(columns['chat_folders'], contains('label_id'));
      final indexes = await device.db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'index'",
          )
          .get();
      final names = indexes.map((row) => row.read<String>('name')).toSet();
      expect(
        names,
        containsAll(<String>[
          'idx_messages_chat_created',
          'idx_messages_chat_created_id',
          'idx_chats_updated',
          'idx_starred_chat_date',
          'idx_media_chat_created',
        ]),
      );
      expect(sgMigrationV14ToV15Statements, isNotEmpty);
    },
  );

  test(
    'ORG-03 ORG-08 starred view groups by chat and local day, searches, bulk-unstars and hides deleted messages; labels are many per chat and drive label folders',
    () async {
      final device = await _Device.open('stars', 1700000000000);
      addTearDown(device.dispose);
      final db = device.db;
      await _seedChat(db, 'sara_k', 'Sara');
      await _seedChat(db, 'ali', 'Ali');
      const t1 = 1700000000000;
      // 25 hours keeps the same local clock time shifted to another calendar day.
      const t2 = t1 + 25 * 3600 * 1000;
      await _seedMessage(db, 'm1', 'sara_k', 'Book the tickets', t1);
      await _seedMessage(db, 'm2', 'sara_k', 'See you at noon', t2);
      await _seedMessage(db, 'm3', 'ali', 'Send the invoice', t2);
      await _seedMessage(db, 'm4', 'ali', 'Shopping list', t2 + 1000);
      await _seedMessage(db, 'm-deleted', 'sara_k', 'Gone message', t1);
      await _seedMessage(
        db,
        'd-deleted',
        'sara_k',
        '',
        t1 + 2000,
        kind: 'delete',
        targetId: 'm-deleted',
      );

      final repo = SgOrganisationRepository(
        openDatabase: () async => db,
        clockMs: () => t2,
      );
      addTearDown(repo.close);
      await repo.starMessage(messageId: 'm1', chatId: 'sara_k', nowMs: t1);
      await repo.starMessage(messageId: 'm2', chatId: 'sara_k', nowMs: t2);
      await repo.starMessage(messageId: 'm3', chatId: 'ali', nowMs: t2 + 1000);
      await repo.starMessage(messageId: 'm4', chatId: 'ali', nowMs: t2 + 2000);
      await repo.starMessage(
        messageId: 'm-deleted',
        chatId: 'sara_k',
        nowMs: t2 + 3000,
      );

      final items = await repo.listStarred();
      expect(items.map((item) => item.messageId).toSet(), {
        'm1',
        'm2',
        'm3',
        'm4',
      });
      final groups = sgGroupStarred(items);
      expect(groups, hasLength(3));
      expect(groups.first.chatId, 'ali');
      expect(groups.first.items.map((item) => item.messageId), <String>[
        'm4',
        'm3',
      ]);
      expect(groups[1].chatId, 'sara_k');
      expect(groups[1].items.single.messageId, 'm2');
      expect(groups[2].chatId, 'sara_k');
      expect(groups[2].items.single.messageId, 'm1');
      expect(
        groups[2].dayMs,
        isNot(groups[1].dayMs),
        reason: 'different local calendar days',
      );
      expect(groups[1].dayMs, sgLocalDayStartMs(t2));

      expect(
        sgFilterStarred(items, 'SHOPPING').map((item) => item.messageId),
        <String>['m4'],
      );
      expect(
        sgFilterStarred(items, 'ali').map((item) => item.messageId).toSet(),
        <String>{'m3', 'm4'},
      );
      expect(sgFilterStarred(items, '  '), hasLength(4));

      await repo.unstarMessages(<String>['m4', 'm3']);
      expect(
        (await repo.listStarred()).map((item) => item.messageId).toSet(),
        <String>{'m1', 'm2'},
      );
      await repo.unstarMessage('m2');
      expect((await repo.listStarred()).single.messageId, 'm1');

      expect(sgValidLabelName('Work'), isTrue);
      expect(sgValidLabelName('  '), isFalse);
      expect(sgValidLabelName('x' * (sgLabelNameMax + 1)), isFalse);

      final work = SgChatLabel(
        id: 'l-work',
        name: 'Work',
        color: 'danger',
        createdAtMs: 1,
      );
      final family = SgChatLabel(
        id: 'l-family',
        name: 'Family',
        color: 'info',
        createdAtMs: 2,
      );
      await repo.saveLabel(work);
      await repo.saveLabel(family);
      await repo.setChatLabels('sara_k', <String>{'l-work', 'l-family'});
      await repo.setChatLabels('ali', <String>{'l-work'});

      final state = await repo.loadChatOrganisation('sara_k');
      expect(state.chatLabelIds, <String>{'l-work', 'l-family'});
      expect(state.labels.map((label) => label.id), <String>[
        'l-work',
        'l-family',
      ]);
      await db
          .into(db.chatFolders)
          .insert(
            ChatFoldersCompanion.insert(
              id: 'f-work',
              name: 'Work',
              icon: 'briefcase',
              color: 'accent',
              autoRule: const Value('label'),
              labelId: const Value('l-work'),
              createdAtMs: 1,
              updatedAtMs: 1,
            ),
          );
      final listRepo = SgChatListRepository(
        openDatabase: () async => db,
        clockMs: () => t2,
      );
      addTearDown(listRepo.close);
      final page = await listRepo.loadChats(
        const SgChatListFilter(
          folderId: 'f-work',
          folderRule: SgFolderRule.label,
          folderLabelId: 'l-work',
        ),
      );
      expect(page.items.map((chat) => chat.chatId).toSet(), <String>{
        'sara_k',
        'ali',
      });
      final sara = page.items.firstWhere((chat) => chat.chatId == 'sara_k');
      expect(sara.labelColors, containsAll(<String>['danger', 'info']));
      expect(sara.labelIds, containsAll(<String>['l-work', 'l-family']));
      expect(
        sgFolderMatches(SgFolderRule.label, sara, nowMs: t2, labelId: 'l-work'),
        isTrue,
      );
      expect(
        sgFolderMatches(SgFolderRule.label, sara, nowMs: t2, labelId: 'other'),
        isFalse,
      );

      await repo.deleteLabel('l-work');
      final folderRow = await (db.select(
        db.chatFolders,
      )..where((t) => t.id.equals('f-work'))).getSingle();
      expect(folderRow.labelId, isNull);
      expect(
        (await repo.loadChatOrganisation('sara_k')).chatLabelIds,
        <String>{'l-family'},
      );
      expect(
        (await repo.loadChatOrganisation('ali')).chatLabelIds,
        isEmpty,
      );
    },
  );

  test(
    'ORG-06 several pinned messages per chat stack newest first and unpin removes one',
    () async {
      final device = await _Device.open('pins', 1700000000000);
      addTearDown(device.dispose);
      final db = device.db;
      await _seedChat(db, 'sara_k', 'Sara');
      await _seedChat(db, 'ali', 'Ali');
      const t = 1700000000000;
      await _seedMessage(db, 'p1', 'sara_k', 'First pin', t);
      await _seedMessage(db, 'p2', 'sara_k', 'Second pin', t + 1);
      await _seedMessage(db, 'p3', 'sara_k', 'Third pin', t + 2);
      await _seedMessage(db, 'x1', 'ali', 'Other chat pin', t + 3);
      final repo = SgOrganisationRepository(openDatabase: () async => db);
      addTearDown(repo.close);
      await repo.pinMessage(messageId: 'p1', chatId: 'sara_k', nowMs: 1000);
      await repo.pinMessage(messageId: 'p2', chatId: 'sara_k', nowMs: 2000);
      await repo.pinMessage(messageId: 'p3', chatId: 'sara_k', nowMs: 3000);
      await repo.pinMessage(messageId: 'x1', chatId: 'ali', nowMs: 4000);

      final pins = await repo.listPinned('sara_k');
      expect(pins.map((item) => item.messageId), <String>['p3', 'p2', 'p1']);
      expect(pins.first.body, 'Third pin');
      expect(pins.last.pinnedAtMs, 1000);
      await repo.unpinMessage('p2');
      expect(
        (await repo.listPinned('sara_k')).map((item) => item.messageId),
        <String>['p3', 'p1'],
      );
      expect((await repo.listPinned('ali')).single.messageId, 'x1');
      final info = await repo.chatInfo('sara_k');
      expect(info.displayTitle, 'Sara');
      expect(info.pinned, hasLength(2));
    },
  );

  test(
    'ORG-04 Saved Messages keeps text, voice and file entries with tags, quick capture and media rows',
    () async {
      final device = await _Device.open('saved', 1700000000000);
      addTearDown(device.dispose);
      final db = device.db;
      const clock = 1700000000000;
      final repo = SgOrganisationRepository(
        openDatabase: () async => db,
        clockMs: () => clock,
      );
      addTearDown(repo.close);
      final text = await repo.saveSavedItem(
        body: '  Remember the book  ',
        kind: SgSavedKind.text,
        nowMs: clock,
      );
      final voice = await repo.saveSavedItem(
        body: '',
        kind: SgSavedKind.voice,
        attachmentName: 'voice_1.m4a',
        attachmentPath: '/data/voice_1.m4a',
        durationMs: 4200,
        nowMs: clock + 1,
      );
      final file = await repo.saveSavedItem(
        body: '',
        kind: SgSavedKind.file,
        attachmentName: 'report.pdf',
        attachmentPath: '/data/report.pdf',
        nowMs: clock + 2,
      );
      expect(text.body, 'Remember the book');
      final list = await repo.listSaved();
      expect(list.map((item) => item.id), <String>[
        file.id,
        voice.id,
        text.id,
      ]);
      expect(list[1].durationMs, 4200);
      expect(list[1].attachmentPath, '/data/voice_1.m4a');
      expect(list[2].tags, isEmpty);

      await repo.setSavedTags(text.id, <String>[
        ' Work ',
        'work',
        'urgent',
        '',
        'x' * (sgSavedTagMax + 1),
      ]);
      expect((await repo.listSaved()).last.tags, <String>['work', 'urgent']);
      expect(sgNormalizeSavedTags(<String>[' A ', 'a', 'B']), <String>[
        'a',
        'b',
      ]);

      final savedMedia = await repo.listMedia(sgSavedChatId);
      expect(savedMedia.map((item) => item.kind), <SgMediaKind>[
        SgMediaKind.file,
        SgMediaKind.voice,
      ]);
      expect(savedMedia.first.name, 'report.pdf');
      expect(savedMedia.last.durationMs, 4200);

      await repo.deleteSavedItem(voice.id);
      expect((await repo.listMedia(sgSavedChatId)).map((item) => item.name), <
        String
      >['report.pdf']);
      expect((await repo.listSaved()).map((item) => item.id), <String>[
        file.id,
        text.id,
      ]);

      final decoded = SgQuickCapture.decode(
        jsonEncode(<String, Object?>{
          'kind': 'file',
          'path': '/cache/a.pdf',
          'name': 'a.pdf',
        }),
      );
      expect(decoded, isNotNull);
      expect(decoded!.kind, SgSavedKind.file);
      expect(decoded.path, '/cache/a.pdf');
      expect(decoded.name, 'a.pdf');
      final textPayload = SgQuickCapture.decode(
        jsonEncode(<String, Object?>{'kind': 'text', 'text': 'Buy milk'}),
      );
      expect(textPayload?.text, 'Buy milk');
      expect(
        SgQuickCapture.decode(
          jsonEncode(<String, Object?>{'kind': 'text', 'text': '   '}),
        ),
        isNull,
      );
      expect(SgQuickCapture.decode('not json'), isNull);
      expect(SgQuickCapture.decode(''), isNull);
      expect(SgQuickCapture.decode(null), isNull);
    },
  );

  test(
    'PER-01 STA-06 personas create, edit, delete and show in the right chat only',
    () async {
      final device = await _Device.open('personas', 1700000000000);
      addTearDown(device.dispose);
      final db = device.db;
      await _seedChat(db, 'sara_k', 'Sara');
      await _seedChat(db, 'ali', 'Ali');
      expect(SgPersonaSetting.id, 'STA-06');
      expect(SgPersonaSetting.featureId, 'PER-01');
      expect(SgPersonaSetting.groupLetter, 'A');
      expect(SgPersonaSetting.scope, 'C');
      expect(SgPersonaSetting.settingText, 'Personas');
      expect(SgPersonaSetting.optionsText, 'Create, assign to a chat or group');
      expect(SgPersonaSetting.defaultValueText, 'None');
      expect(SgBurnerSetting.id, 'STA-05');
      expect(SgBurnerSetting.featureId, 'PER-02');
      expect(SgBurnerSetting.scope, 'G');
      expect(SgBurnerSetting.settingText, 'Burner usernames');
      expect(SgBurnerSetting.optionsText, 'Create, set end date, revoke');
      expect(SgBurnerSetting.defaultValueText, 'None');

      final repo = SgOrganisationRepository(openDatabase: () async => db);
      addTearDown(repo.close);
      final work = SgPersona(
        id: 'p-work',
        name: 'Work',
        bio: 'For clients',
        colorRing: 'info',
        photo: Uint8List.fromList(const <int>[1, 2, 3]),
        createdAtMs: 1,
        updatedAtMs: 1,
      );
      final family = SgPersona(
        id: 'p-family',
        name: 'Family',
        bio: '',
        colorRing: 'success',
        createdAtMs: 2,
        updatedAtMs: 2,
      );
      await repo.savePersona(work);
      await repo.savePersona(family);
      await repo.assignPersona('sara_k', 'p-work', nowMs: 10);

      final sara = await repo.loadChatOrganisation('sara_k');
      expect(sara.persona?.id, 'p-work');
      expect(sara.persona?.photo, <int>[1, 2, 3]);
      expect(sara.personas, hasLength(2));
      final ali = await repo.loadChatOrganisation('ali');
      expect(ali.persona, isNull);
      expect((await repo.chatInfo('sara_k')).persona?.name, 'Work');
      expect((await repo.chatInfo('ali')).persona, isNull);

      await repo.assignPersona('sara_k', 'p-family', nowMs: 20);
      expect((await repo.loadChatOrganisation('sara_k')).persona?.id, 'p-family');
      await repo.deletePersona('p-family');
      expect((await repo.loadChatOrganisation('sara_k')).persona, isNull);
      expect((await repo.loadChatOrganisation('ali')).persona, isNull);

      await repo.assignPersona('ali', 'p-work', nowMs: 30);
      expect((await repo.loadChatOrganisation('ali')).persona?.id, 'p-work');
      await repo.assignPersona('ali', null, nowMs: 40);
      expect((await repo.loadChatOrganisation('ali')).persona, isNull);

      expect(sgValidPersonaName('Work'), isTrue);
      expect(sgValidPersonaName(''), isFalse);
      expect(sgValidPersonaName('x' * (sgPersonaNameMax + 1)), isFalse);
      expect(sgValidPersonaBio(''), isTrue);
      expect(sgValidPersonaBio('x' * (sgPersonaBioMax + 1)), isFalse);
      expect(sgPersonaColorRings, containsAll(<String>['accent', 'vault']));
    },
  );

  test(
    'SCR-032 media gallery lists per-chat attachments newest first with kinds, sizes and filters',
    () async {
      final device = await _Device.open('media', 1700000000000);
      addTearDown(device.dispose);
      final db = device.db;
      await _seedChat(db, 'sara_k', 'Sara');
      await _seedChat(db, 'ali', 'Ali');
      await db
          .into(db.mediaAttachments)
          .insert(
            MediaAttachmentsCompanion.insert(
              id: 'a1',
              chatId: 'sara_k',
              kind: 'image',
              name: 'holiday.jpg',
              sizeBytes: const Value(204800),
              createdAtMs: 1000,
            ),
          );
      await db
          .into(db.mediaAttachments)
          .insert(
            MediaAttachmentsCompanion.insert(
              id: 'a2',
              chatId: 'sara_k',
              kind: 'video',
              name: 'clip.mp4',
              path: const Value('/data/clip.mp4'),
              durationMs: const Value(15000),
              createdAtMs: 2000,
            ),
          );
      await db
          .into(db.mediaAttachments)
          .insert(
            MediaAttachmentsCompanion.insert(
              id: 'a3',
              chatId: 'sara_k',
              kind: 'voice',
              name: 'voice.m4a',
              durationMs: const Value(3000),
              createdAtMs: 3000,
            ),
          );
      await db
          .into(db.mediaAttachments)
          .insert(
            MediaAttachmentsCompanion.insert(
              id: 'a4',
              chatId: 'ali',
              kind: 'file',
              name: 'other.pdf',
              createdAtMs: 4000,
            ),
          );
      final repo = SgOrganisationRepository(openDatabase: () async => db);
      addTearDown(repo.close);
      final media = await repo.listMedia('sara_k');
      expect(media.map((item) => item.id), <String>['a3', 'a2', 'a1']);
      expect(media.map((item) => item.kind), <SgMediaKind>[
        SgMediaKind.voice,
        SgMediaKind.video,
        SgMediaKind.image,
      ]);
      expect(media.last.sizeBytes, 204800);
      expect((await repo.chatInfo('sara_k')).mediaCount, 3);
      expect((await repo.chatInfo('ali')).mediaCount, 1);

      final controller = SgMediaGalleryController(
        backend: repo,
        chatId: 'sara_k',
      );
      addTearDown(controller.dispose);
      await controller.refresh();
      expect(controller.status, SgOrgStatus.ready);
      controller.setKind(SgMediaKind.video);
      expect(controller.visibleItems.single.id, 'a2');
      controller.setKind(SgMediaKind.video);
      expect(controller.visibleItems, hasLength(3));
      controller.setKind(SgMediaKind.file);
      expect(controller.status, SgOrgStatus.empty);
      expect(controller.visibleItems, isEmpty);

      expect(SgMediaKindWire.fromWire('image'), SgMediaKind.image);
      expect(SgMediaKindWire.fromWire('unknown'), SgMediaKind.file);
      expect(SgMediaKind.image.icon, 'image');
      expect(SgMediaKind.voice.icon, 'microphone');
      expect(sgMediaSizeLabel(2048), '2.0 KB');
      expect(sgMediaSizeLabel(0), '');
    },
  );

  test(
    'PER-02 STA-05 burner usernames over loopback HTTP: create, list, one-time extend, revoke, auto-extend window and expiry archiving',
    () async {
      final device = await _Device.open('burner', 1700000000000);
      addTearDown(device.dispose);
      final db = device.db;
      await _seedChat(db, 'burner_chat', 'Temp chat', burner: 'temp_user');
      await _seedChat(db, 'other_chat', 'Other');
      await _seedChat(db, 'revoked_chat', 'Revoked chat', burner: 'gone_user');

      var serverNowSec = 1700000000;
      final rows = <String, Map<String, Object?>>{};
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(server.close);
      Map<String, Object?> rowJson(Map<String, Object?> row) =>
          <String, Object?>{
            'username': row['username'],
            'created_at': row['created'],
            'expires_at': row['expires'],
            'revoked': row['revoked'],
            'extended': row['extended'],
          };
      server.listen((request) async {
        final body = await utf8.decoder.bind(request).join();
        Future<void> reply(int status, [Object? json]) async {
          request.response.statusCode = status;
          if (json != null) {
            request.response.headers.contentType = ContentType.json;
            request.response.write(jsonEncode(json));
          }
          await request.response.close();
        }

        if (request.headers.value(HttpHeaders.authorizationHeader) !=
            'Bearer token') {
          await reply(401, <String, Object?>{'error': 'unauthorized'});
          return;
        }
        final path = request.uri.path;
        final hasKey = (request.headers.value('idempotency-key') ?? '')
            .isNotEmpty;
        if (request.method == 'POST' && path == '/v1/accounts/burners') {
          if (!hasKey) {
            await reply(400, <String, Object?>{'error': 'idempotency_required'});
            return;
          }
          final decoded = jsonDecode(body) as Map<String, Object?>;
          final username = decoded['username'] as String;
          final ttl = (decoded['ttl_seconds'] as num).toInt();
          if (rows.containsKey(username)) {
            await reply(409, <String, Object?>{'error': 'username_taken'});
            return;
          }
          rows[username] = <String, Object?>{
            'username': username,
            'created': serverNowSec,
            'expires': serverNowSec + ttl,
            'revoked': false,
            'extended': false,
          };
          await reply(200, rowJson(rows[username]!));
          return;
        }
        if (request.method == 'GET' && path == '/v1/accounts/burners') {
          await reply(200, <String, Object?>{
            'burners': rows.values.map(rowJson).toList(),
          });
          return;
        }
        final extendMatch = RegExp(
          r'^/v1/accounts/burners/([^/]+)/extend$',
        ).firstMatch(path);
        if (request.method == 'POST' && extendMatch != null) {
          if (!hasKey) {
            await reply(400, <String, Object?>{'error': 'idempotency_required'});
            return;
          }
          final username = Uri.decodeComponent(extendMatch.group(1)!);
          final row = rows[username];
          if (row == null) {
            await reply(404, <String, Object?>{'error': 'not_found'});
            return;
          }
          if (row['revoked'] == true) {
            await reply(409, <String, Object?>{'error': 'burner_revoked'});
            return;
          }
          if ((row['expires'] as int) <= serverNowSec) {
            await reply(409, <String, Object?>{'error': 'burner_expired'});
            return;
          }
          if (row['extended'] == true) {
            await reply(409, <String, Object?>{'error': 'already_extended'});
            return;
          }
          final lifetime =
              (row['expires'] as int) - (row['created'] as int);
          final cap = serverNowSec + sgBurnerMaxTtlSeconds;
          final next = (row['expires'] as int) + lifetime;
          row['expires'] = next > cap ? cap : next;
          row['extended'] = true;
          await reply(200, <String, Object?>{
            ...rowJson(row),
            'extended': true,
          });
          return;
        }
        final revokeMatch = RegExp(
          r'^/v1/accounts/burners/([^/]+)$',
        ).firstMatch(path);
        if (request.method == 'DELETE' && revokeMatch != null) {
          final username = Uri.decodeComponent(revokeMatch.group(1)!);
          final row = rows[username];
          if (row == null) {
            await reply(404, <String, Object?>{'error': 'not_found'});
            return;
          }
          row['revoked'] = true;
          await reply(204);
          return;
        }
        await reply(404, <String, Object?>{'error': 'not_found'});
      });

      final baseUri = Uri.parse('http://127.0.0.1:${server.port}');
      final api = SgGatewayBurnerApi(
        baseUri: baseUri,
        accessToken: 'token',
      );
      addTearDown(api.close);
      final clock = <int>[serverNowSec * 1000];
      final repo = SgOrganisationRepository(
        openDatabase: () async => db,
        clockMs: () => clock.first,
      );
      addTearDown(repo.close);
      final controller = SgPersonasController(
        backend: repo,
        api: api,
        clockMs: () => clock.first,
      );
      addTearDown(controller.dispose);

      await controller.load();
      expect(controller.status, SgOrgStatus.empty);
      expect(await controller.createBurner(username: 'Bad Name', ttlSeconds: 3600), isNull);
      expect(await controller.createBurner(username: 'temp_user', ttlSeconds: 10), isNull);

      final created = await controller.createBurner(
        username: 'Temp_User',
        ttlSeconds: 3600,
      );
      expect(created?.username, 'temp_user');
      expect(created?.expiresAtMs, (serverNowSec + 3600) * 1000);
      expect((await api.list()).single.extendedOnce, isFalse);

      // Inside the last hour: load auto-extends once.
      clock[0] = (serverNowSec + 30 * 60) * 1000;
      await controller.load();
      expect(controller.pendingAutoExtends, 1);
      final afterAuto = controller.burners.single;
      expect(afterAuto.extendedOnce, isTrue);
      expect(afterAuto.expiresAtMs, (serverNowSec + 7200) * 1000);
      // A second load does not extend again.
      await controller.load();
      expect(controller.pendingAutoExtends, 0);
      expect(controller.burners.single.expiresAtMs, (serverNowSec + 7200) * 1000);
      // The gateway list reports the extended flag.
      expect((await api.list()).single.extendedOnce, isTrue);
      // A manual extend after the one allowed extend fails and keeps state.
      expect(await controller.extendBurner('temp_user'), isNull);
      expect(controller.status, SgOrgStatus.error);
      expect(controller.burners.single.expiresAtMs, (serverNowSec + 7200) * 1000);

      // Expiry archives chats bound to the burner and leaves others alone.
      clock[0] = (serverNowSec + 7201) * 1000;
      await controller.load();
      final burnerChat = await (db.select(
        db.chats,
      )..where((t) => t.id.equals('burner_chat'))).getSingle();
      expect(burnerChat.archived, isTrue);
      final otherChat = await (db.select(
        db.chats,
      )..where((t) => t.id.equals('other_chat'))).getSingle();
      expect(otherChat.archived, isFalse);
      expect(controller.burners.single.chatsArchived, isTrue);

      // Revoke another burner now and archive its chat.
      serverNowSec = 1700007201;
      clock[0] = serverNowSec * 1000;
      final gone = await controller.createBurner(
        username: 'gone_user',
        ttlSeconds: 3600,
      );
      expect(gone, isNotNull);
      await repo.setChatBurner('revoked_chat', 'gone_user');
      await controller.revokeBurner('gone_user');
      expect(
        controller.burners
            .firstWhere((item) => item.username == 'gone_user')
            .revokedAtMs,
        clock.first,
      );
      final revokedChat = await (db.select(
        db.chats,
      )..where((t) => t.id.equals('revoked_chat'))).getSingle();
      expect(revokedChat.archived, isTrue);

      // A closed server maps to the offline banner on the real client.
      await server.close(force: true);
      expect(
        await controller.createBurner(username: 'offline_user', ttlSeconds: 3600),
        isNull,
      );
      expect(controller.offlineBanner, isTrue);
    },
  );
}
