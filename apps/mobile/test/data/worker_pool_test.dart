// @summary Tests for the long-lived worker isolate pool: crypto, database, media and parsing jobs run off the UI isolate and stay inside the latency budget.
// SG:ENG-30 — worker isolate pool for crypto, database, media and parsing.
// SG:PRF-02 — heavy jobs execute on reusable worker isolates, never on the calling UI isolate.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_worker_pool.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

const _aliceQr =
    'sargoshi:verify:v1:6163636f756e742d616c696365:1111111111111111111111111111111111111111111111111111111111111111';
const _bobQr =
    'sargoshi:verify:v1:6163636f756e742d626f62:2222222222222222222222222222222222222222222222222222222222222222';
const _safetyNumber =
    '44224 30553 54871 18996 53828 99204 73926 98412 66331 91150 26015 00492';
const _keyHex =
    '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('all four worker kinds run off the calling isolate in reusable workers', () async {
    final pool = SgWorkerPool(workersPerKind: 1);
    addTearDown(pool.dispose);
    for (final kind in SgWorkerKind.values) {
      final id = await pool.workerIsolateId(kind);
      expect(
        id,
        isNot(Isolate.current.hashCode),
        reason: 'kind ${kind.name} ran on the caller isolate',
      );
      expect(pool.workerCount(kind), 1);
      await pool.workerIsolateId(kind);
      expect(pool.workerCount(kind), 1, reason: 'worker must be reused');
    }
  });

  test('parsing rejects malformed, non-object and oversized frames and keeps the worker alive', () async {
    final pool = SgWorkerPool(workersPerKind: 1);
    addTearDown(pool.dispose);
    final frame = await pool.parseJsonObject(
      Uint8List.fromList(utf8.encode('{"ack":"17-0"}')),
    );
    expect(frame['ack'], '17-0');
    await expectLater(
      pool.parseJsonObject(Uint8List.fromList(utf8.encode('[1,2]'))),
      throwsStateError,
    );
    await expectLater(
      pool.parseJsonObject(
        Uint8List.fromList(utf8.encode('{"a":1}')),
        maxBytes: 4,
      ),
      throwsStateError,
    );
    final again = await pool.parseJsonObject(
      Uint8List.fromList(utf8.encode('{"ok":true}')),
    );
    expect(again['ok'], true);
    expect(pool.workerCount(SgWorkerKind.parsing), 1);
  });

  test('media chunks are byte-identical and split on the fixed boundary', () async {
    final pool = SgWorkerPool();
    addTearDown(pool.dispose);
    final bytes = Uint8List.fromList(List<int>.generate(10, (i) => i));
    final chunks = await pool.chunkMedia(bytes, chunkSize: 4);
    expect(chunks.map((c) => c.length).toList(), <int>[4, 4, 2]);
    expect(chunks.expand((c) => c).toList(), bytes.toList());
    expect(await pool.chunkMedia(Uint8List(0), chunkSize: 4), isEmpty);
    await expectLater(
      pool.chunkMedia(bytes, chunkSize: 0),
      throwsStateError,
    );
  });

  test('database worker checks a real encrypted file and rejects a wrong key', () async {
    final dir = Directory.systemTemp.createTempSync('sg_worker_db');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/sargoshi.db');
    final raw = sqlite.sqlite3.open(file.path);
    try {
      raw.execute('PRAGMA key = "x\'$_keyHex\'"');
      raw.execute('CREATE TABLE t (id INTEGER PRIMARY KEY)');
      raw.execute('INSERT INTO t (id) VALUES (1)');
    } finally {
      raw.close();
    }
    final pool = SgWorkerPool();
    addTearDown(pool.dispose);
    expect(
      await pool.checkDatabaseIntegrity(path: file.path, keyHex: _keyHex),
      isTrue,
    );
    expect(
      await pool.checkDatabaseIntegrity(
        path: file.path,
        keyHex: List<String>.filled(32, 'ff').join(),
      ),
      isFalse,
    );
    expect(
      await pool.checkDatabaseIntegrity(
        path: '${dir.path}/missing.db',
        keyHex: _keyHex,
      ),
      isFalse,
    );
    expect(
      await pool.checkDatabaseIntegrity(path: file.path, keyHex: 'bad'),
      isFalse,
    );
  });

  test('crypto worker computes the real safety number through the Rust core', () async {
    final pool = SgWorkerPool();
    addTearDown(pool.dispose);
    final number = await pool.safetyNumber(
      localQrPayload: _aliceQr,
      remoteQrPayload: _bobQr,
    );
    expect(number, _safetyNumber);
    expect(pool.workerCount(SgWorkerKind.crypto), 1);
  });

  test('disposed pool stops workers and refuses new jobs', () async {
    final pool = SgWorkerPool(workersPerKind: 1);
    await pool.workerIsolateId(SgWorkerKind.media);
    await pool.dispose();
    expect(pool.isDisposed, isTrue);
    await expectLater(pool.workerIsolateId(SgWorkerKind.media), throwsStateError);
  });

  test('worker parse round trip stays inside the measured host budget', () async {
    final pool = SgWorkerPool(workersPerKind: 1);
    addTearDown(pool.dispose);
    final payload = Uint8List.fromList(
      utf8.encode('{"ack":"17-0","kind":"message","size":42}'),
    );
    await pool.parseJsonObject(payload);
    final samples = <int>[];
    for (var i = 0; i < 40; i++) {
      final watch = Stopwatch()..start();
      await pool.parseJsonObject(payload);
      watch.stop();
      samples.add(watch.elapsedMicroseconds);
    }
    samples.sort();
    final p95 = samples[(samples.length * 0.95).floor()];
    // ignore: avoid_print
    print('worker_parse_p95_us=$p95');
    expect(
      p95,
      lessThan(500000),
      reason: 'worker parse p95 regressed over 500 ms',
    );
  });
}
