// @summary Tests for the daily integrity check, verified snapshots, repair from the latest backup, rebuild fallback, ALR-25 alerts and backup checks.
// SG:PRF-05 — integrity check, automatic repair from the latest backup and rebuild when no snapshot is valid.
// SG:ALR-25 — repairs record a Warning alert with what-changed detail and are acknowledged from the sheet state.
// SG:ENG-27 — runtime starts the encrypted database, repairs it and zeroizes the key on dispose.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_check_setting.dart';
import 'package:sargoshi/data/sg_database_health.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';

SgDatabaseRuntime _runtime(
  Directory dir, {
  required int Function() clock,
  SgDatabaseCheckMode mode = SgDatabaseCheckMode.daily,
}) {
  return SgDatabaseRuntime(
    supportDirectory: dir,
    keyStore: FileSgDatabaseKeyStore(dir),
    clockMs: clock,
    mode: mode,
  );
}

Future<void> _seedMessage(SgDatabaseRuntime runtime, String id) async {
  final db = await runtime.database();
  await db.writeOutgoingMessage(
    id: id,
    chatId: 'chat-1',
    payload: Uint8List.fromList(<int>[1, 2, 3, 4]),
    nowMs: runtime.clockMs(),
  );
}

Future<void> _corrupt(File file) async {
  await file.writeAsBytes(List<int>.filled(256, 0), flush: true);
  for (final suffix in <String>['-wal', '-shm']) {
    final sidecar = File('${file.path}$suffix');
    if (sidecar.existsSync()) sidecar.deleteSync();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('fresh encrypted database starts healthy, creates a snapshot and keeps the key out of the file', () async {
    final dir = Directory.systemTemp.createTempSync('sg_health_fresh');
    addTearDown(() => dir.deleteSync(recursive: true));
    var now = 1700000000000;
    final runtime = _runtime(dir, clock: () => now);
    await runtime.start();
    expect(runtime.repairState.value.phase, SgRepairPhase.healthy);
    expect(runtime.pendingAlert.value, isNull);
    final snapshots = Directory(
      '${dir.path}/$sgSnapshotDirectoryName',
    ).listSync().whereType<File>().toList();
    expect(snapshots, hasLength(1));
    final raw = File('${dir.path}/$sgDatabaseFileName').readAsBytesSync();
    expect(
      String.fromCharCodes(raw.sublist(0, 15)),
      isNot('SQLite format 3'),
    );
    final db = await runtime.database();
    final state = await db.checkState();
    expect(state?.lastCheckAt, now);
    expect(state?.lastResult, 'ok');
    expect(state?.lastSnapshotAt, now);
    expect(state?.mode, 'daily');
    final savedKey = File('${dir.path}/database.key').readAsBytesSync();
    expect(savedKey.length, 32);
    expect(String.fromCharCodes(raw), isNot(contains('database.key')));
    await runtime.dispose();
    expect(savedKey.every((byte) => byte == 0), isFalse);
  });

  test('corrupt database repairs from the latest verified snapshot and records ALR-25', () async {
    final dir = Directory.systemTemp.createTempSync('sg_health_backup');
    addTearDown(() => dir.deleteSync(recursive: true));
    var now = 1700000000000;
    final first = _runtime(dir, clock: () => now);
    await first.start();
    await _seedMessage(first, 'kept-1');
    now += 1000;
    final check = await first.runNow();
    expect(check.ok, isTrue);
    await first.dispose();
    await _corrupt(File('${dir.path}/$sgDatabaseFileName'));

    now += 1000;
    final second = _runtime(dir, clock: () => now);
    await second.start();
    expect(second.repairState.value.phase, SgRepairPhase.repaired);
    final report = second.repairState.value.report;
    expect(report, isNotNull);
    expect(report!.source, SgRepairSource.backup);
    expect(report.detail.messages, 1);
    expect(report.detail.chats, 1);
    expect(report.detail.outbox, 1);
    expect(report.detail.quarantinedFileName, isNotNull);
    final alert = second.pendingAlert.value;
    expect(alert, isNotNull);
    expect(alert!.alertId, 'ALR-25');
    expect(alert.severity, 'warning');
    expect(alert.titleKey, 'alr25Title');
    expect(alert.bodyKey, 'alr25Body');
    expect(alert.detail?.source, SgRepairSource.backup);
    expect(alert.detail?.messages, 1);
    final db = await second.database();
    final messages = await db.select(db.messages).get();
    expect(messages.single.id, 'kept-1');
    expect(messages.single.payload, Uint8List.fromList(<int>[1, 2, 3, 4]));
    final state = await db.checkState();
    expect(state?.lastRepairSource, 'backup');
    expect(state?.lastRepairSummary, 'repaired_from_backup');
    expect(await db.integrityCheckOk(), isTrue);
    final backupCheck = await second.runBackupCheck();
    expect(backupCheck.ok, isTrue);
    expect(backupCheck.detail, 'snapshot_ok');
    expect((await second.pendingAlerts()).single.id, alert.id);
    await second.acknowledgePendingAlert();
    expect(second.pendingAlert.value, isNull);
    expect(await second.pendingAlerts(), isEmpty);
    await second.dispose();
    final third = _runtime(dir, clock: () => now);
    await third.start();
    expect(third.repairState.value.phase, SgRepairPhase.healthy);
    expect(third.pendingAlert.value, isNull);
    await third.dispose();
  });

  test('corrupt database without valid snapshots rebuilds empty and reports what changed', () async {
    final dir = Directory.systemTemp.createTempSync('sg_health_rebuild');
    addTearDown(() => dir.deleteSync(recursive: true));
    var now = 1700000000000;
    final first = _runtime(dir, clock: () => now);
    await first.start();
    await _seedMessage(first, 'lost-1');
    await first.dispose();
    final snapshotDir = Directory('${dir.path}/$sgSnapshotDirectoryName');
    for (final entity in snapshotDir.listSync().whereType<File>()) {
      await _corrupt(entity);
    }
    await _corrupt(File('${dir.path}/$sgDatabaseFileName'));
    now += 5000;
    final second = _runtime(dir, clock: () => now);
    await second.start();
    expect(second.repairState.value.phase, SgRepairPhase.repaired);
    final report = second.repairState.value.report!;
    expect(report.source, SgRepairSource.rebuild);
    expect(report.summary, 'rebuilt_empty');
    expect(report.detail.messages, 0);
    final alert = second.pendingAlert.value!;
    expect(alert.alertId, 'ALR-25');
    expect(alert.detail?.source, SgRepairSource.rebuild);
    final db = await second.database();
    expect(await db.select(db.messages).get(), isEmpty);
    expect(await db.integrityCheckOk(), isTrue);
    final state = await db.checkState();
    expect(state?.lastRepairSource, 'rebuild');
    await second.dispose();
  });

  test('repair falls back to an older snapshot when the newest is damaged', () async {
    final dir = Directory.systemTemp.createTempSync('sg_health_older');
    addTearDown(() => dir.deleteSync(recursive: true));
    var now = 1700000000000;
    final first = _runtime(dir, clock: () => now);
    await first.start();
    await _seedMessage(first, 'old-1');
    now += 1000;
    await first.runNow();
    await _seedMessage(first, 'new-2');
    now += 1000;
    await first.runNow();
    await first.dispose();
    final snapshotDir = Directory('${dir.path}/$sgSnapshotDirectoryName');
    final snapshots = snapshotDir
        .listSync()
        .whereType<File>()
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    expect(snapshots.length, greaterThanOrEqualTo(2));
    await _corrupt(snapshots.last);
    await _corrupt(File('${dir.path}/$sgDatabaseFileName'));
    now += 1000;
    final second = _runtime(dir, clock: () => now);
    await second.start();
    expect(second.repairState.value.phase, SgRepairPhase.repaired);
    final report = second.repairState.value.report!;
    expect(report.source, SgRepairSource.backup);
    expect(report.detail.messages, 1);
    final db = await second.database();
    final messages = await db.select(db.messages).get();
    expect(messages.single.id, 'old-1');
    await second.dispose();
  });

  test('daily mode schedules the check once per 24 hours and Run now checks immediately', () async {
    final dir = Directory.systemTemp.createTempSync('sg_health_daily');
    addTearDown(() => dir.deleteSync(recursive: true));
    var now = 1700000000000;
    final first = _runtime(dir, clock: () => now);
    await first.start();
    expect((await (await first.database()).checkState())?.lastCheckAt, now);
    await first.dispose();
    final snapshotDir = Directory('${dir.path}/$sgSnapshotDirectoryName');
    final before = snapshotDir.listSync().length;

    now += 60 * 60 * 1000;
    final second = _runtime(dir, clock: () => now);
    await second.start();
    expect((await (await second.database()).checkState())?.lastCheckAt, 1700000000000);
    expect(snapshotDir.listSync().length, before);
    await second.dispose();

    now += 24 * 60 * 60 * 1000;
    final third = _runtime(dir, clock: () => now);
    await third.start();
    final state = await (await third.database()).checkState();
    expect(state?.lastCheckAt, now);
    expect(state?.lastResult, 'ok');
    expect(snapshotDir.listSync().length, greaterThan(before));
    await third.dispose();

    final runNowDir = Directory.systemTemp.createTempSync('sg_health_run_now');
    addTearDown(() => runNowDir.deleteSync(recursive: true));
    var runNowClock = 1700000000000;
    final manual = _runtime(
      runNowDir,
      clock: () => runNowClock,
      mode: SgDatabaseCheckMode.runNow,
    );
    await manual.start();
    expect((await (await manual.database()).checkState())?.mode, 'run_now');
    await manual.dispose();
    runNowClock += 48 * 60 * 60 * 1000;
    final manualAgain = _runtime(
      runNowDir,
      clock: () => runNowClock,
      mode: SgDatabaseCheckMode.runNow,
    );
    await manualAgain.start();
    expect(
      (await (await manualAgain.database()).checkState())?.lastCheckAt,
      1700000000000,
      reason: 'run_now mode does not check at startup',
    );
    await manualAgain.runNow();
    expect(
      (await (await manualAgain.database()).checkState())?.lastCheckAt,
      runNowClock,
    );
    await manualAgain.dispose();
  });

  test('run backup check reports when no valid snapshot exists', () async {
    final dir = Directory.systemTemp.createTempSync('sg_health_backupcheck');
    addTearDown(() => dir.deleteSync(recursive: true));
    var now = 1700000000000;
    final runtime = _runtime(dir, clock: () => now);
    await runtime.start();
    final snapshotDir = Directory('${dir.path}/$sgSnapshotDirectoryName');
    for (final entity in snapshotDir.listSync().whereType<File>()) {
      entity.deleteSync();
    }
    final created = await runtime.runBackupCheck();
    expect(created.ok, isTrue);
    expect(created.detail, 'snapshot_created');
    for (final entity in snapshotDir.listSync().whereType<File>()) {
      entity.deleteSync();
    }
    await _corrupt(File('${dir.path}/$sgDatabaseFileName'));
    final failed = await runtime.runBackupCheck();
    expect(failed.ok, isFalse);
    expect(failed.detail, 'no_valid_snapshot');
    await runtime.dispose();
  });

  test('repair detail JSON rejects malformed input and round-trips valid input', () {
    const detail = SgRepairDetail(
      source: SgRepairSource.backup,
      completedAtMs: 123,
      chats: 1,
      messages: 2,
      outbox: 3,
      snapshotAtMs: 100,
      quarantinedFileName: 'x.db.corrupt-1',
    );
    final restored = SgRepairDetail.tryParse(
      '{"source":"backup","completedAtMs":123,"chats":1,"messages":2,'
      '"outbox":3,"snapshotAtMs":100,"quarantinedFileName":"x.db.corrupt-1"}',
    );
    expect(restored?.source, detail.source);
    expect(restored?.messages, 2);
    expect(restored?.snapshotAtMs, 100);
    expect(SgRepairDetail.tryParse('{'), isNull);
    expect(SgRepairDetail.tryParse('') , isNull);
  });

  test('corrupt database repair reports step progress for /repair', () async {
    final dir = Directory.systemTemp.createTempSync('sg_health_progress');
    addTearDown(() => dir.deleteSync(recursive: true));
    var now = 1700000000000;
    final first = _runtime(dir, clock: () => now);
    await first.start();
    await first.dispose();
    await _corrupt(File('${dir.path}/$sgDatabaseFileName'));
    final seen = <SgRepairStep>[];
    final runtime = _runtime(dir, clock: () => now + 1000);
    void listener() => seen.add(runtime.repairState.value.step);
    runtime.repairState.addListener(listener);
    await runtime.start();
    runtime.repairState.removeListener(listener);
    expect(seen, contains(SgRepairStep.detect));
    expect(seen, contains(SgRepairStep.restoreBackup));
    expect(runtime.repairState.value.phase, SgRepairPhase.repaired);
    expect(runtime.repairState.value.progress, 1.0);
    await runtime.dispose();
  });
}
