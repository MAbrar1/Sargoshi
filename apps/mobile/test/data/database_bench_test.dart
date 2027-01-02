// @summary Benchmark test for the encrypted database: open and integrity check latency plus atomic outbox write p95 against PERFORMANCE.md budgets.
// SG:PRF-05 — records host measurements for the encrypted database and fails when p95 exceeds the PERFORMANCE.md write budget.
// SG:ENG-27 — benchmark uses the real SQLCipher Drift database and key setup.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_database_health.dart';
import 'package:sargoshi/platform/sg_database_key.dart';

const int sgOutboxWriteBudgetUs = 100 * 1000;
const int sgOpenIntegrityBudgetUs = 2 * 1000 * 1000;

SgDatabaseKey _key() {
  final bytes = Uint8List(sgDatabaseKeyLength);
  for (var index = 0; index < bytes.length; index++) {
    bytes[index] = (index * 11 + 3) & 0xff;
  }
  return SgDatabaseKey(bytes);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('encrypted database open, integrity check and outbox write benchmark', () async {
    final dir = Directory.systemTemp.createTempSync('sg_db_bench');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/bench.db');
    final health = SgDatabaseHealthService(
      databaseFile: file,
      snapshotDirectory: Directory('${dir.path}/backups'),
      key: _key(),
    );
    final stopwatch = Stopwatch()..start();
    final db = await health.openDatabase();
    final integrityOk = await db.integrityCheckOk();
    stopwatch.stop();
    final openAndCheckUs = stopwatch.elapsedMicroseconds;
    expect(integrityOk, isTrue);
    final payload = Uint8List.fromList(List<int>.generate(64, (i) => i));
    final timings = <int>[];
    for (var index = 0; index < 200; index++) {
      final started = Stopwatch()..start();
      await db.writeOutgoingMessage(
        id: 'bench-$index',
        chatId: 'bench-chat',
        payload: payload,
        nowMs: 1700000000000 + index,
      );
      started.stop();
      timings.add(started.elapsedMicroseconds);
    }
    await db.close();
    timings.sort();
    final index = (timings.length * 95 / 100).ceil() - 1;
    final p95 = timings[index];
    stdout.writeln(
      'database_bench open_and_integrity_us=$openAndCheckUs '
      'outbox_write_p95_us=$p95 writes=200 '
      'write_budget_us=$sgOutboxWriteBudgetUs '
      'open_budget_us=$sgOpenIntegrityBudgetUs',
    );
    expect(openAndCheckUs, lessThan(sgOpenIntegrityBudgetUs));
    expect(p95, lessThan(sgOutboxWriteBudgetUs));
  }, timeout: const Timeout(Duration(minutes: 2)));
}
