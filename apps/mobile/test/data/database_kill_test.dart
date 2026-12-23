// @summary Crash test: kills the encrypted database writer with SIGKILL 200 times during writes and verifies integrity and atomic outbox pairs.
// SG:PRF-05 — crash-safe storage: 200 kill -9 events during write-ahead-logged outbox writes leave no corruption or orphan rows.
// SG:ENG-27 — the worker uses the real encrypted Drift database open path and key setup.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/platform/sg_database_key.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

String _dartExecutable() {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final candidate = File('$root/bin/cache/dart-sdk/bin/dart');
    if (candidate.existsSync()) return candidate.path;
  }
  final override = Platform.environment['SG_TEST_DART'];
  if (override != null && override.isNotEmpty) return override;
  final which = Process.runSync('which', <String>['dart']);
  if (which.exitCode == 0) {
    final path = which.stdout.toString().trim();
    if (path.isNotEmpty) return path;
  }
  return 'dart';
}

SgDatabaseKey _keyFromHex(String hex) {
  final bytes = Uint8List(sgDatabaseKeyLength);
  for (var index = 0; index < sgDatabaseKeyLength; index++) {
    bytes[index] = int.parse(
      hex.substring(index * 2, index * 2 + 2),
      radix: 16,
    );
  }
  return SgDatabaseKey(bytes);
}

String _hexKey(int seed) {
  final buffer = StringBuffer();
  for (var index = 0; index < sgDatabaseKeyLength; index++) {
    buffer.write(((seed * 31 + index * 17) & 0xff).toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}

/// Finds the SQLCipher shared library built by the sqlite3 build hook so a
/// standalone worker executable can resolve its symbols through LD_PRELOAD.
String _findSqlCipherLibrary() {
  final root = Directory('.dart_tool/hooks_runner/shared/sqlite3');
  if (root.existsSync()) {
    for (final entity in root.listSync(recursive: true)) {
      if (entity is File && entity.path.endsWith('libsqlcipher.so')) {
        return entity.absolute.path;
      }
    }
  }
  throw StateError('SQLCipher shared library for the test worker was not found');
}

Future<void> _killWorker({
  required String workerExe,
  required String libPath,
  required String dbPath,
  required String keyHex,
  required String workerId,
  required int delayMs,
}) async {
  final process = await Process.start(
    workerExe,
    <String>[dbPath, keyHex, workerId],
    environment: <String, String>{'LD_PRELOAD': libPath},
  );
  final stderrBuffer = StringBuffer();
  process.stderr.transform(utf8.decoder).listen(stderrBuffer.write);
  final ready = Completer<void>();
  final stdoutSub = process.stdout
      .transform(utf8.decoder)
      .transform(const LineSplitter())
      .listen((line) {
        if (line.trim() == 'ready' && !ready.isCompleted) {
          ready.complete();
        }
      });
  await Future.any<void>([
    ready.future,
    process.exitCode.then((code) {
      if (!ready.isCompleted) {
        throw StateError(
          'worker exited before ready ($code): ${stderrBuffer.toString().trim()}',
        );
      }
    }),
  ]);
  await Future<void>.delayed(Duration(milliseconds: delayMs));
  process.kill(ProcessSignal.sigkill);
  await process.exitCode;
  await stdoutSub.cancel();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'SIGKILL during writes 200 times leaves every encrypted database intact',
    () async {
      final dir = Directory.systemTemp.createTempSync('sg_kill_test');
      addTearDown(() => dir.deleteSync(recursive: true));
      final dart = _dartExecutable();
      final libPath = _findSqlCipherLibrary();
      final workerExe = '${dir.path}/kill_write_worker';
      final compile = await Process.run(
        dart,
        <String>[
          'compile',
          'exe',
          'tool/kill_write_worker.dart',
          '-o',
          workerExe,
        ],
        workingDirectory: Directory.current.path,
      );
      expect(
        compile.exitCode,
        0,
        reason: 'worker compile failed: ${compile.stderr}',
      );
      final random = Random(20261223);
      const workers = 8;
      const killsPerWorker = 25;
      final dbs = List<File>.generate(
        workers,
        (worker) => File('${dir.path}/killed_$worker.db'),
      );
      final keys = List<String>.generate(workers, _hexKey);
      for (var round = 0; round < killsPerWorker; round++) {
        await Future.wait<void>([
          for (var worker = 0; worker < workers; worker++)
            _killWorker(
              workerExe: workerExe,
              libPath: libPath,
              dbPath: dbs[worker].path,
              keyHex: keys[worker],
              workerId: 'w$worker-r$round',
              delayMs: 1 + random.nextInt(25),
            ),
        ]);
      }
      var totalMessages = 0;
      for (var worker = 0; worker < workers; worker++) {
        final key = _keyFromHex(keys[worker]);
        final raw = sqlite.sqlite3.open(dbs[worker].path);
        try {
          raw.execute(sgSqlCipherKeyPragma(key));
          final integrity = raw.select('PRAGMA integrity_check');
          expect(
            integrity.first.values.first,
            'ok',
            reason: 'worker $worker integrity after 25 kills',
          );
          final pending = raw.select(
            "SELECT COUNT(*) AS c FROM messages WHERE state = 'pending'",
          ).first['c'] as int;
          final outbox = raw.select(
            'SELECT COUNT(*) AS c FROM outbox_entries',
          ).first['c'] as int;
          expect(outbox, pending);
          final orphans = raw.select(
            'SELECT COUNT(*) AS c FROM outbox_entries o '
            'LEFT JOIN messages m ON m.id = o.message_id '
            'WHERE m.id IS NULL',
          ).first['c'] as int;
          expect(orphans, 0);
          final pendingWithoutOutbox = raw.select(
            "SELECT COUNT(*) AS c FROM messages m LEFT JOIN outbox_entries o "
            "ON o.message_id = m.id WHERE m.state = 'pending' AND o.message_id IS NULL",
          ).first['c'] as int;
          expect(pendingWithoutOutbox, 0);
          totalMessages += outbox;
        } finally {
          raw.close();
        }
        final db = SgDatabase(
          sgOpenEncryptedExecutor(dbs[worker], key),
        );
        try {
          expect((await db.select(db.messages).get()).length, greaterThan(0));
          expect(await db.integrityCheckOk(), isTrue);
        } finally {
          await db.close();
          key.zeroize();
        }
      }
      expect(totalMessages, greaterThan(0));
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
