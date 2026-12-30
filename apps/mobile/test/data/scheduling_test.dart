// @summary Real-database tests for P07A-S05 scheduling: preset hours with time zones and a DST boundary, scheduled upload over a real loopback gateway with idempotent keys and cancel, delivery while the sender is offline, time capsule cover, reminders with snooze and cancel, message info at 50 and 51 members, and wallpaper and accent precedence.
// SG:MSG-11 SG:MSG-12 SG:MSG-13 SG:MSG-15 STE-14 STE-15 SCR-033
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_gateway_http.dart';
import 'package:sargoshi/data/sg_message_info.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/data/sg_messaging_repository.dart';
import 'package:sargoshi/data/sg_outbox_delivery.dart';
import 'package:sargoshi/data/sg_ratchet_sealer.dart';
import 'package:sargoshi/data/sg_reminder_scheduler.dart';
import 'package:sargoshi/data/sg_scheduling.dart';
import 'package:sargoshi/data/sg_scheduling_repository.dart';
import 'package:sargoshi/data/sg_transport.dart';
import 'package:sargoshi/data/sg_conversation_signals.dart'
    show sgOverrideScopeContact, SgReceiptLabel;
import 'package:sargoshi/data/sg_wallpapers.dart';

import '../support/sg_test_support.dart';

class _Device {
  _Device(this.dir, this.store, this.runtime, this.db);

  final Directory dir;
  final FileSgDatabaseKeyStore store;
  final SgDatabaseRuntime runtime;
  final SgDatabase db;
  bool _disposed = false;

  static Future<_Device> open(String label, int clockMs) async {
    final dir = Directory.systemTemp.createTempSync('sg_sched_${label}_');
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
    if (_disposed) return;
    _disposed = true;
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

class _FailingApi implements SgScheduleApi {
  @override
  Future<SgScheduleUpload> create({
    required String username,
    required String idempotencyKey,
    required List<Map<String, Object?>> envelopes,
    required int releaseAtSec,
  }) async => throw const SgGatewayHttpException.offline();

  @override
  Future<void> cancel({required String scheduleId}) async {}

  @override
  void close() {}
}

class _RecordingScheduler implements SgReminderScheduler {
  final List<SgReminder> scheduled = <SgReminder>[];
  final List<String> cancelled = <String>[];

  @override
  Future<void> schedule(SgReminder reminder) async {
    scheduled.add(reminder);
  }

  @override
  Future<void> cancel(String reminderId) async {
    cancelled.add(reminderId);
  }
}

/// Loopback stand-in for the gateway scheduled endpoints that records every
/// request and keeps the sealed envelopes for a manual release.
class _ScheduledServer {
  _ScheduledServer(this._server) {
    _server.listen(_handle);
  }

  final HttpServer _server;
  final Map<String, Map<String, Object?>> schedules =
      <String, Map<String, Object?>>{};
  final Map<String, String> _byIdempotencyKey = <String, String>{};
  final List<Map<String, Object?>> posts = <Map<String, Object?>>[];
  final List<String> deletes = <String>[];
  final List<String> idempotencyKeys = <String>[];
  int created = 0;

  Uri get baseUri => Uri.parse('http://127.0.0.1:${_server.port}');

  static Future<_ScheduledServer> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    return _ScheduledServer(server);
  }

  Future<void> close() => _server.close(force: true);

  Future<void> _handle(HttpRequest request) async {
    final path = request.uri.path;
    if (request.method == 'POST' && path.endsWith('/scheduled')) {
      final bodyText = await utf8.decoder.bind(request).join();
      final body = (jsonDecode(bodyText) as Map).cast<String, Object?>();
      final key = request.headers.value('idempotency-key');
      if (key == null || key.isEmpty) {
        request.response.statusCode = HttpStatus.badRequest;
        request.response.write('{"error":"missing_idempotency_key"}');
        await request.response.close();
        return;
      }
      idempotencyKeys.add(key);
      posts.add(body);
      final existing = _byIdempotencyKey[key];
      final id = existing ?? 'srv-${schedules.length + 1}';
      if (existing == null) {
        created++;
        _byIdempotencyKey[key] = id;
        final envelopes = (body['envelopes'] as List).cast<Map>();
        schedules[id] = <String, Object?>{
          'release_at': body['release_at'],
          'envelopes': <String>[
            for (final item in envelopes) item['bytes'] as String,
          ],
        };
      }
      final stored = schedules[id]!;
      request.response.statusCode = HttpStatus.created;
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode(<String, Object?>{
          'id': id,
          'release_at': stored['release_at'],
        }),
      );
      await request.response.close();
      return;
    }
    if (request.method == 'DELETE' && path.startsWith('/v1/scheduled/')) {
      deletes.add(path.split('/').last);
      request.response.statusCode = HttpStatus.noContent;
      await request.response.close();
      return;
    }
    request.response.statusCode = HttpStatus.notFound;
    await request.response.close();
  }

  /// Sealed envelope bytes of one schedule, as a release worker would queue them.
  List<Uint8List> release(String id) {
    final stored = schedules[id];
    if (stored == null) return const <Uint8List>[];
    final envelopes = (stored['envelopes'] as List).cast<String>();
    return <Uint8List>[
      for (final item in envelopes) Uint8List.fromList(base64Decode(item)),
    ];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;

  // SG:STE-14 SG:STE-15 metadata and Message info setting persistence.
  test('STE-14 STE-15 metadata match settings.csv and Message info setting persists', () async {
    expect(SgWallpaperAccentSetting.id, 'STE-14');
    expect(SgWallpaperAccentSetting.group, 'Chats');
    expect(SgWallpaperAccentSetting.scope, 'C');
    expect(SgWallpaperAccentSetting.featureId, 'MSG-15');
    expect(SgWallpaperAccentSetting.settingText, 'Wallpaper and accent');
    expect(SgWallpaperAccentSetting.optionsText, 'Per chat');
    expect(SgWallpaperAccentSetting.defaultValueText, 'Theme default');

    expect(SgMessageInfoSetting.id, 'STE-15');
    expect(SgMessageInfoSetting.group, 'Chats');
    expect(SgMessageInfoSetting.scope, 'G');
    expect(SgMessageInfoSetting.featureId, 'MSG-13');
    expect(SgMessageInfoSetting.settingText, 'Message info');
    expect(SgMessageInfoSetting.optionsText, 'On, Off');
    expect(SgMessageInfoSetting.defaultValue, isTrue);

    final bridge = RecordingPlatformBridge();
    expect(await sgReadMessageInfoEnabled(bridge), isTrue);
    await sgWriteMessageInfoEnabled(bridge, false);
    expect(bridge.writes['message_info'], 'off');
    expect(await sgReadMessageInfoEnabled(bridge), isFalse);
    await sgWriteMessageInfoEnabled(bridge, true);
    expect(await sgReadMessageInfoEnabled(bridge), isTrue);
  });

  test('MSG-11 preset times use fixed local hours, roll over and resolve the DST offset of the target date', () {
    final late = sgSchedulePresets(DateTime(2026, 12, 31, 21, 0));
    expect(late, hasLength(3));
    expect(late[0].preset, SgSchedulePreset.tonight);
    expect(
      <int>[late[0].year, late[0].month, late[0].day, late[0].hour],
      <int>[2027, 1, 1, 20],
    );
    expect(late[0].atMs, DateTime.utc(2027, 1, 1, 20).millisecondsSinceEpoch);
    expect(late[1].preset, SgSchedulePreset.tomorrowMorning);
    expect(
      <int>[late[1].year, late[1].month, late[1].day, late[1].hour],
      <int>[2027, 1, 1, 8],
    );
    expect(late[2].preset, SgSchedulePreset.afterFajr);
    expect(
      <int>[late[2].year, late[2].month, late[2].day, late[2].hour],
      <int>[2027, 1, 1, 5],
    );

    final early = sgSchedulePresets(DateTime(2026, 3, 7, 4, 0));
    expect(
      <int>[early[0].year, early[0].month, early[0].day, early[0].hour],
      <int>[2026, 3, 7, 20],
    );
    expect(
      <int>[early[2].year, early[2].month, early[2].day, early[2].hour],
      <int>[2026, 3, 7, 5],
    );

    // US Eastern zone: UTC-5 before 2026-03-08 02:00, UTC-4 after the
    // spring-forward change. Tomorrow morning lands at 08:00 EDT, not 09:00.
    int eastern(int y, int m, int d, int h) =>
        DateTime.utc(y, m, d, h).isBefore(DateTime.utc(2026, 3, 8, 2))
        ? -300
        : -240;
    final dst = sgSchedulePresets(
      DateTime(2026, 3, 7, 9, 0),
      offsetAt: eastern,
    );
    expect(dst[0].tzOffsetMin, -300);
    expect(dst[0].atMs, DateTime.utc(2026, 3, 8, 1).millisecondsSinceEpoch);
    expect(dst[1].day, 8);
    expect(dst[1].hour, 8);
    expect(dst[1].tzOffsetMin, -240);
    expect(dst[1].atMs, DateTime.utc(2026, 3, 8, 12).millisecondsSinceEpoch);
    expect(dst[2].tzOffsetMin, -240);

    final customLocal = DateTime(2026, 5, 1, 14, 30);
    final custom = sgScheduleSuggestionAt(customLocal);
    expect(custom.preset, SgSchedulePreset.custom);
    expect(custom.atMs, customLocal.millisecondsSinceEpoch);
    expect(custom.tzOffsetMin, customLocal.timeZoneOffset.inMinutes);

    expect(sgFormatUtcOffset(330), 'UTC+05:30');
    expect(sgFormatUtcOffset(-240), 'UTC-04:00');
    expect(sgFormatUtcOffset(0), 'UTC+00:00');

    final nowMs = DateTime(2026, 6, 1, 12, 0).millisecondsSinceEpoch;
    final scheduleNow = sgSchedulePresets(DateTime(2026, 6, 1, 12));
    final reminders = sgReminderPresets(nowMs);
    expect(reminders[0].preset, SgReminderPreset.inOneHour);
    expect(reminders[0].atMs, nowMs + sgReminderHourMs);
    expect(reminders[1].preset, SgReminderPreset.tonight);
    expect(reminders[1].atMs, scheduleNow[0].atMs);
    expect(reminders[2].preset, SgReminderPreset.tomorrowMorning);
    expect(reminders[2].atMs, scheduleNow[1].atMs);

    final id = sgReminderNotificationId('rem-abc');
    expect(id, greaterThan(0));
    expect(sgReminderNotificationId('rem-abc'), id);
    expect(sgReminderNotificationId('rem-abd'), isNot(id));
  });

  test('MSG-11 scheduled send uploads with an idempotency key, cancels on the gateway and delivers while the sender is offline', () async {
    final clock = <int>[DateTime.utc(2026, 6, 1, 12).millisecondsSinceEpoch];
    final server = await _ScheduledServer.start();
    addTearDown(server.close);
    final scheduler = _RecordingScheduler();
    final sender = await _Device.open('sender', clock.first);
    var senderDisposed = false;
    addTearDown(() async {
      if (!senderDisposed) await sender.dispose();
    });
    final api = SgGatewayScheduleApi(
      baseUri: server.baseUri,
      accessToken: 'test-token',
    );
    final repo = SgSchedulingRepository(
      openDatabase: () async => sender.db,
      sealer: _PlainSealer(),
      targetResolver: (_) async =>
          const SgOutboxTarget(username: 'bob', deviceId: 'dev-b'),
      api: api,
      scheduler: scheduler,
      clockMs: () => clock.first,
      random: Random(3),
    );
    final releaseAt = clock.first + 3600000;
    final saved = await repo.scheduleMessage(
      chatId: 'bob',
      body: 'See you tonight',
      releaseAtMs: releaseAt,
      tzOffsetMin: 300,
      nowMs: clock.first,
    );
    expect(saved.state, SgScheduleState.scheduled);
    expect(saved.serverId, 'srv-1');
    expect(saved.capsule, isFalse);
    final stored = await repo.loadScheduled('bob');
    expect(stored.single.body, 'See you tonight');
    expect(stored.single.tzOffsetMin, 300);
    expect(server.posts.single['release_at'], (releaseAt + 999) ~/ 1000);
    expect(server.idempotencyKeys.single, saved.id);
    expect(server.posts.single['envelopes'], hasLength(1));

    // Retrying with the same Idempotency-Key returns the same server id and
    // creates no second schedule. SG:MSG-11
    final retryBody = <Map<String, Object?>>[
      <String, Object?>{
        'device_id': 'dev-b',
        'bytes': base64Encode(const <int>[1, 2, 3]),
        'class': 'message',
      },
    ];
    final first = await api.create(
      username: 'bob',
      idempotencyKey: 'idem-key-0001',
      envelopes: retryBody,
      releaseAtSec: 1800000000,
    );
    final second = await api.create(
      username: 'bob',
      idempotencyKey: 'idem-key-0001',
      envelopes: retryBody,
      releaseAtSec: 1800000000,
    );
    expect(first.serverId, second.serverId);
    expect(server.created, 2);

    // Time capsule: delivered now, opens on the chosen date. SG:MSG-11
    final opensAt = clock.first + 86400000;
    final capsule = await repo.scheduleMessage(
      chatId: 'bob',
      body: 'For your birthday',
      releaseAtMs: opensAt,
      tzOffsetMin: 300,
      opensAtMs: opensAt,
      nowMs: clock.first,
    );
    expect(capsule.capsule, isTrue);
    expect(capsule.opensAtMs, opensAt);
    expect(capsule.releaseAtMs, clock.first);
    expect(server.posts.last['release_at'], (clock.first + 999) ~/ 1000);

    // Cancel goes to DELETE /v1/scheduled/{id} and marks the row cancelled.
    await repo.cancelScheduled(saved.id);
    expect(server.deletes, <String>['srv-1']);
    final afterCancel = await repo.loadScheduled('bob');
    expect(
      afterCancel.firstWhere((item) => item.id == saved.id).state,
      SgScheduleState.cancelled,
    );

    // Sender goes offline before release: close its API client and database.
    await repo.close();
    await sender.dispose();
    senderDisposed = true;

    // The gateway release worker queues the sealed envelopes; the recipient
    // applies them after the sender is offline.
    final recipient = await _Device.open('recipient', clock.first);
    addTearDown(recipient.dispose);
    final inbox = SgMessagingRepository(
      openDatabase: () async => recipient.db,
      sender: _NoopSender(),
      targetResolver: (_) async => null,
      sealer: _PlainSealer(),
      clockMs: () => clock.first,
    );
    addTearDown(inbox.close);
    for (final envelope in server.release('srv-1')) {
      await inbox.applyIncomingEnvelope(
        chatId: 'alice',
        senderUsername: 'alice',
        senderDeviceId: 'dev-a',
        envelope: envelope,
      );
    }
    final delivered = await inbox.loadMessages('alice');
    expect(delivered.single.body, 'See you tonight');
    expect(delivered.single.direction, SgMessageDirection.incoming);
    expect(delivered.single.opensAtMs, isNull);

    final capsuleServerId = capsule.serverId!;
    for (final envelope in server.release(capsuleServerId)) {
      await inbox.applyIncomingEnvelope(
        chatId: 'alice',
        senderUsername: 'alice',
        senderDeviceId: 'dev-a',
        envelope: envelope,
      );
    }
    final rows = await inbox.loadMessages('alice');
    final capsuleRow = rows.firstWhere((row) => row.body == 'For your birthday');
    expect(capsuleRow.opensAtMs, opensAt);
    expect(sgCapsuleCovered(capsuleRow.opensAtMs, clock.first), isTrue);
    expect(sgCapsuleOpen(capsuleRow.opensAtMs!, clock.first), isFalse);
    expect(sgCapsuleCovered(capsuleRow.opensAtMs, opensAt), isFalse);
    expect(sgCapsuleOpen(capsuleRow.opensAtMs!, opensAt), isTrue);
    final timeline = sgBuildTimeline(rows);
    expect(
      timeline.firstWhere((entry) => entry.id == capsuleRow.id).opensAtMs,
      opensAt,
    );

    // A failed upload stores a failed row with no server id.
    final failRepo = SgSchedulingRepository(
      openDatabase: () async => recipient.db,
      sealer: _PlainSealer(),
      targetResolver: (_) async =>
          const SgOutboxTarget(username: 'alice', deviceId: 'dev-a'),
      api: _FailingApi(),
      scheduler: scheduler,
      clockMs: () => clock.first,
    );
    await expectLater(
      failRepo.scheduleMessage(
        chatId: 'alice',
        body: 'Later',
        releaseAtMs: releaseAt,
        tzOffsetMin: 0,
        nowMs: clock.first,
      ),
      throwsA(isA<SgGatewayHttpException>()),
    );
    final failed = await failRepo.loadScheduled('alice');
    expect(failed.single.state, SgScheduleState.failed);
    expect(failed.single.serverId, isNull);
    await failRepo.close();
  });

  test('MSG-12 reminders persist with scheduler calls, snooze moves the time and cancel clears the alarm', () async {
    final now = DateTime.utc(2026, 6, 1, 12).millisecondsSinceEpoch;
    final device = await _Device.open('reminders', now);
    addTearDown(device.dispose);
    final scheduler = _RecordingScheduler();
    final repo = SgSchedulingRepository(
      openDatabase: () async => device.db,
      sealer: _PlainSealer(),
      targetResolver: (_) async => null,
      api: _FailingApi(),
      scheduler: scheduler,
      clockMs: () => now,
      random: Random(3),
    );
    addTearDown(repo.close);
    final remindAt = now + sgReminderHourMs;
    final saved = await repo.saveReminder(
      messageId: 'msg-1',
      chatId: 'bob',
      preview: 'Remember the book',
      remindAtMs: remindAt,
      nowMs: now,
    );
    expect(saved.state, SgReminderState.pending);
    expect(saved.remindAtMs, remindAt);
    expect(scheduler.scheduled.single.id, saved.id);
    expect(scheduler.scheduled.single.remindAtMs, remindAt);
    final loaded = await repo.loadReminders('bob');
    expect(loaded.single.preview, 'Remember the book');
    final upcoming = await repo.upcomingReminders(fromMs: now);
    expect(upcoming.single.id, saved.id);

    final until = now + 2 * sgReminderHourMs;
    await repo.snoozeReminder(saved.id, untilMs: until, nowMs: now + 1000);
    final snoozed = (await repo.loadReminders('bob')).single;
    expect(snoozed.state, SgReminderState.snoozed);
    expect(snoozed.remindAtMs, until);
    expect(snoozed.updatedAtMs, now + 1000);
    expect(scheduler.scheduled.last.remindAtMs, until);
    expect(scheduler.scheduled.last.state, SgReminderState.snoozed);

    await repo.cancelReminder(saved.id, nowMs: now + 2000);
    final done = (await repo.loadReminders('bob')).single;
    expect(done.state, SgReminderState.done);
    expect(scheduler.cancelled, <String>[saved.id]);
    expect(await repo.upcomingReminders(fromMs: now), isEmpty);

    // The same reminder id keeps a stable notification id.
    expect(
      sgReminderNotificationId(saved.id),
      sgReminderNotificationId(saved.id),
    );
  });

  test('MSG-13 message info lists per-member times up to 50 members and counts only above 50', () async {
    final now = DateTime.utc(2026, 6, 1, 12).millisecondsSinceEpoch;
    final device = await _Device.open('info', now);
    addTearDown(device.dispose);
    final repo = SgSchedulingRepository(
      openDatabase: () async => device.db,
      sealer: _PlainSealer(),
      targetResolver: (_) async => null,
      api: _FailingApi(),
      scheduler: _RecordingScheduler(),
      clockMs: () => now,
      random: Random(3),
    );
    addTearDown(repo.close);
    final db = device.db;
    for (final chatId in <String>['group_1', 'bob']) {
      await db
          .into(db.chats)
          .insert(
            ChatsCompanion.insert(
              id: chatId,
              createdAt: now,
              updatedAt: now,
            ),
          );
    }
    await db
        .into(db.messages)
        .insert(
          MessagesCompanion.insert(
            id: 'msg-group',
            chatId: 'group_1',
            payload: Uint8List.fromList(const <int>[1]),
            state: 'sent',
            createdAt: now,
            direction: const Value('outgoing'),
            deliveredAt: Value(now + 1000),
          ),
        );
    await db
        .into(db.messages)
        .insert(
          MessagesCompanion.insert(
            id: 'msg-single',
            chatId: 'bob',
            payload: Uint8List.fromList(const <int>[1]),
            state: 'read',
            createdAt: now,
            direction: const Value('outgoing'),
            deliveredAt: Value(now + 1000),
            readAt: Value(now + 2000),
          ),
        );

    for (var i = 1; i <= 51; i++) {
      await repo.recordReceipt(
        messageId: 'msg-group',
        memberId: 'u$i',
        deliveredAtMs: i <= 50 ? now + 1000 + i : null,
        readAtMs: i.isEven ? now + 2000 + i : null,
      );
    }
    final members50 = <String>[for (var i = 1; i <= 50; i++) 'u$i'];
    final info50 = await repo.loadMessageInfo('msg-group', members: members50);
    expect(info50.totalMembers, 50);
    expect(info50.listVisible, isTrue);
    expect(info50.members, hasLength(50));
    expect(info50.deliveredCount, 50);
    expect(info50.readCount, 25);
    expect(info50.members.first.memberId, 'u1');
    expect(info50.members.first.deliveredAtMs, now + 1001);
    expect(
      info50.timeline.map((event) => event.label).toList(),
      <Object>[SgReceiptLabel.sent, SgReceiptLabel.delivered, SgReceiptLabel.read],
    );
    expect(info50.timeline[1].atMs, now + 1000);
    expect(info50.timeline[2].atMs, now + 2002);
    expect(sgMessageInfoCountsOnly(50), isFalse);

    final members51 = <String>[
      for (var i = 1; i <= 51; i++) 'u$i',
    ];
    final info51 = await repo.loadMessageInfo('msg-group', members: members51);
    expect(info51.totalMembers, 51);
    expect(info51.listVisible, isFalse);
    expect(info51.members, isEmpty);
    expect(info51.deliveredCount, 50);
    expect(info51.readCount, 25);
    expect(sgMessageInfoCountsOnly(51), isTrue);
    expect(info51.timeline, hasLength(3));

    // A single chat uses the message receipts as its only member.
    final single = await repo.loadMessageInfo('msg-single');
    expect(single.totalMembers, 1);
    expect(single.listVisible, isTrue);
    expect(single.members.single.memberId, 'bob');
    expect(single.members.single.deliveredAtMs, now + 1000);
    expect(single.members.single.readAtMs, now + 2000);
    expect(single.deliveredCount, 1);
    expect(single.readCount, 1);

    // A member without delivery stays visible and pending.
    final partial = sgBuildMessageInfo(
      messageId: 'm',
      sentAtMs: 100,
      members: const <SgMemberReceipt>[
        SgMemberReceipt(memberId: 'a', deliveredAtMs: 200, readAtMs: 300),
        SgMemberReceipt(memberId: 'b'),
      ],
      totalMembers: 2,
    );
    expect(partial.deliveredCount, 1);
    expect(partial.readCount, 1);
    expect(partial.members.last.deliveredAtMs, isNull);
    expect(SgMessageInfo.empty('x').isEmpty, isTrue);
  });

  test('MSG-15 STE-14 wallpapers and per-chat accent resolve with theme default reset and contact precedence', () async {
    final now = DateTime.utc(2026, 6, 1, 12).millisecondsSinceEpoch;
    final device = await _Device.open('appearance', now);
    addTearDown(device.dispose);
    final repo = SgSchedulingRepository(
      openDatabase: () async => device.db,
      sealer: _PlainSealer(),
      targetResolver: (_) async => null,
      api: _FailingApi(),
      scheduler: _RecordingScheduler(),
      clockMs: () => now,
    );
    addTearDown(repo.close);
    expect(sgWallpaperPresets, hasLength(6));
    expect(sgWallpaperById('nope').id, sgWallpaperDefaultId);
    expect(sgWallpaperById('dusk_blur').kind, SgWallpaperKind.gradientBlur);
    expect(sgWallpaperById('sabz_motif').kind, SgWallpaperKind.urduPattern);
    expect(sgIsKnownAccent('ocean'), isTrue);
    expect(sgIsKnownAccent('neon'), isFalse);

    final initial = await repo.loadAppearance('bob');
    expect(initial.perChat, isFalse);
    expect(initial.effectiveWallpaperId, sgWallpaperDefaultId);
    expect(initial.effectiveAccentId, isNull);

    await repo.saveAppearance(
      'bob',
      perChat: true,
      wallpaperId: 'dusk_blur',
      accentId: 'ocean',
    );
    final chosen = await repo.loadAppearance('bob');
    expect(chosen.perChat, isTrue);
    expect(chosen.effectiveWallpaperId, 'dusk_blur');
    expect(chosen.effectiveAccentId, 'ocean');
    final rows = await device.db.settingOverridesFor('chat', 'bob');
    expect(rows['wallpaper_accent'], 'per_chat');
    expect(rows['wallpaper_id'], 'dusk_blur');
    expect(rows['accent_id'], 'ocean');

    // Contact override wins over the chat override.
    await device.db.saveSettingOverride(
      scope: sgOverrideScopeContact,
      targetId: 'bob',
      key: sgKeyAccentId,
      value: 'teal',
    );
    expect((await repo.loadAppearance('bob')).effectiveAccentId, 'teal');
    await device.db.clearSettingOverride(
      scope: sgOverrideScopeContact,
      targetId: 'bob',
      key: sgKeyAccentId,
    );
    expect((await repo.loadAppearance('bob')).effectiveAccentId, 'ocean');

    // Unknown ids are ignored and keep the theme default.
    await repo.saveAppearance(
      'bob',
      perChat: true,
      wallpaperId: 'nope',
      accentId: 'neon',
    );
    final unknown = await repo.loadAppearance('bob');
    expect(unknown.perChat, isTrue);
    expect(unknown.effectiveWallpaperId, sgWallpaperDefaultId);
    expect(unknown.effectiveAccentId, isNull);

    // Reset clears every per-chat key so the theme default applies again.
    await repo.saveAppearance('bob', perChat: false);
    final reset = await repo.loadAppearance('bob');
    expect(reset.perChat, isFalse);
    expect(reset.effectiveWallpaperId, sgWallpaperDefaultId);
    expect(reset.effectiveAccentId, isNull);
    expect(await device.db.settingOverridesFor('chat', 'bob'), isEmpty);
  });
}