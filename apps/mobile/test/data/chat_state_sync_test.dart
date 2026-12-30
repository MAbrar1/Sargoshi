// @summary Real-database tests for schema v13, per-chat and per-contact setting overrides, and encrypted chat-state and draft sync across devices.
// SG:ORG-01 SG:ORG-07 SG:MSG-05 SG:MSG-06 SG:MSG-07 SG:MSG-08 SG:MSG-33 SG:STE-42
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_chat_list_models.dart';
import 'package:sargoshi/data/sg_chat_list_repository.dart';
import 'package:sargoshi/data/sg_chat_state_sync.dart';
import 'package:sargoshi/data/sg_conversation_signals.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_migrations.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

class _Device {
  _Device(this.dir, this.store, this.runtime, this.db);
  final Directory dir;
  final FileSgDatabaseKeyStore store;
  final SgDatabaseRuntime runtime;
  final SgDatabase db;

  static Future<_Device> open(String label, int clockMs) async {
    final dir = Directory.systemTemp.createTempSync('sg_sync_${label}_');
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

Future<void> _insertChat(SgDatabase db, String id, {required int nowMs}) => db
    .into(db.chats)
    .insert(
      ChatsCompanion.insert(
        id: id,
        createdAt: nowMs,
        updatedAt: nowMs,
        title: Value(id),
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

  test('schema v13 adds the chat state sync stamp and setting overrides', () async {
    const now = 1700000000000;
    final device = await _Device.open('schema', now);
    addTearDown(device.dispose);
    expect(sgDatabaseSchemaVersion, greaterThanOrEqualTo(13));
    final columns = await device.db.schemaColumns();
    expect(columns.keys.toSet(), sgExpectedSchemaColumns.keys.toSet());
    for (final entry in sgExpectedSchemaColumns.entries) {
      expect(columns[entry.key], entry.value, reason: 'columns ${entry.key}');
    }
    expect(columns['chats'], contains('state_updated_at_ms'));
    expect(
      columns['setting_overrides'],
      containsAll(<String>['scope', 'target_id', 'key', 'value']),
    );
    final version = await device.db
        .customSelect('PRAGMA user_version')
        .getSingle();
    expect(version.data.values.first, sgDatabaseSchemaVersion);
  });

  test(
    'ORG-01 ORG-07 MSG-05 chat state and drafts sync across devices through an encrypted server blob',
    () async {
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
      await phoneRepo.pinChat('sara_k', nowMs: clock);
      await phoneRepo.muteChat('sara_k', SgMuteChoice.oneWeek, nowMs: clock);
      await phoneRepo.archiveChat('sara_k', false, nowMs: clock);
      await phoneRepo.markUnread('sara_k', unread: true);
      await phoneRepo.markRead('sara_k');
      await phoneRepo.archiveChat('sara_k', true, nowMs: clock + 1);
      await phoneRepo.markUnread('sara_k', unread: true);
      await phone.db.saveComposerDraft(
        chatId: 'sara_k',
        text: 'private draft text',
        replyToId: 'm-1',
        attachmentsJson: '["att-9"]',
        nowMs: clock + 2,
        selectionStart: 0,
        selectionEnd: 4,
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
      // Tablet pulls, merges and re-uploads; local state and draft match.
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
      expect(tabletDraft.replyToId, 'm-1');
      expect(tabletDraft.selectionStart, 0);
      expect(tabletDraft.selectionEnd, 4);
      expect(tabletDraft.attachmentsJson, '["att-9"]');
      // Server refresh: a new server process on a new port keeps the same
      // data store, and a fresh device still receives the saved state.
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
      // A newer local change wins over the older remote row.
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
      expect(phoneAfter.stateUpdatedAtMs, clock - 10);
    },
  );

  test('STB-08 STB-25 STE-42 settings overrides resolve contact over chat over global', () async {
    const now = 1700000000000;
    final device = await _Device.open('settings', now);
    addTearDown(device.dispose);
    await _insertChat(device.db, 'sara_k', nowMs: now);
    expect(
      await sgResolveConversationFlag(
        db: device.db,
        key: SgSettingKeys.linkPreviews,
        globalValue: true,
        chatId: 'sara_k',
      ),
      isTrue,
    );
    await sgSaveConversationOverride(
      db: device.db,
      scope: sgOverrideScopeChat,
      targetId: 'sara_k',
      key: SgSettingKeys.linkPreviews,
      value: 'off',
    );
    expect(
      await sgResolveConversationFlag(
        db: device.db,
        key: SgSettingKeys.linkPreviews,
        globalValue: true,
        chatId: 'sara_k',
      ),
      isFalse,
    );
    await sgSaveConversationOverride(
      db: device.db,
      scope: sgOverrideScopeContact,
      targetId: 'sara_k',
      key: SgSettingKeys.linkPreviews,
      value: 'on',
    );
    expect(
      await sgResolveConversationFlag(
        db: device.db,
        key: SgSettingKeys.linkPreviews,
        globalValue: true,
        chatId: 'sara_k',
        contactUsername: 'sara_k',
      ),
      isTrue,
    );
    await sgDeleteConversationOverride(
      db: device.db,
      scope: sgOverrideScopeContact,
      targetId: 'sara_k',
      key: SgSettingKeys.linkPreviews,
    );
    expect(
      await sgResolveConversationFlag(
        db: device.db,
        key: SgSettingKeys.linkPreviews,
        globalValue: true,
        chatId: 'sara_k',
        contactUsername: 'sara_k',
      ),
      isFalse,
    );
    expect(await device.db.settingOverridesFor('chat', 'sara_k'), isNotEmpty);
    await sgSaveConversationOverride(
      db: device.db,
      scope: sgOverrideScopeChat,
      targetId: 'sara_k',
      key: SgSettingKeys.activityIndicators,
      value: 'off,on,off',
    );
    final activity = await sgResolveActivityPrefs(
      db: device.db,
      globalValue: const SgActivityPrefs(),
      chatId: 'sara_k',
    );
    expect(activity.typing, isFalse);
    expect(activity.recording, isTrue);
    expect(activity.choosingMedia, isFalse);
    await sgSaveConversationOverride(
      db: device.db,
      scope: sgOverrideScopeChat,
      targetId: 'sara_k',
      key: SgSettingKeys.activityIndicators,
      value: null,
    );
    final cleared = await sgResolveActivityPrefs(
      db: device.db,
      globalValue: const SgActivityPrefs(),
      chatId: 'sara_k',
    );
    expect(cleared.typing, isTrue);
    expect(cleared.recording, isTrue);
    expect(cleared.choosingMedia, isTrue);
    // Encoding stays JSON-safe for the encrypted sync payload.
    expect(jsonEncode(activity.encode()), isNotEmpty);
  });
}
