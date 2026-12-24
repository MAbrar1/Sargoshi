// @summary Tests for SQLCipher key rotation and backup key handoff: database and snapshots rekey together, rollback on store failure, recovery-phrase export/recover and corrupt-database repair.
// SG:ENG-27 — rotation rekeys the database and verified snapshots and saves the key only after verification.
// SG:PRF-05 — the repair path keeps working after rotation and a lost key is recovered from the handoff.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_health.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_key_rotation.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/platform/sg_crypto_bridge.dart';
import 'package:sargoshi/platform/sg_database_key.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

class _FailingSaveStore implements SgDatabaseKeyStore {
  _FailingSaveStore(this.inner);

  final SgDatabaseKeyStore inner;

  @override
  Future<SgDatabaseKey> loadOrCreateKey() => inner.loadOrCreateKey();

  @override
  Future<void> saveKey(SgDatabaseKey key) async {
    throw StateError('save failed');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('key rotation rekeys the database and snapshots; the old key stops working', () async {
    final dir = Directory.systemTemp.createTempSync('sg_rotate');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = FileSgDatabaseKeyStore(dir);
    var now = 1700000000000;
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: store,
      clockMs: () => now,
    );
    addTearDown(runtime.dispose);
    await runtime.start();
    final db = await runtime.database();
    await db.writeOutgoingMessage(
      id: 'm1',
      chatId: 'c1',
      payload: Uint8List.fromList(<int>[9, 8, 7]),
      nowMs: now,
    );
    final oldKey = await store.loadOrCreateKey();
    final oldHex = oldKey.toSqlCipherKeyHex();
    // Create a second snapshot so more than one file is rekeyed.
    now += 1000;
    await runtime.runNow();
    expect(runtime.snapshotDirectory.listSync().whereType<File>().length, greaterThanOrEqualTo(1));

    now += 1000;
    final result = await runtime.rotateKey();
    expect(result.snapshotsRekeyed, greaterThanOrEqualTo(1));
    expect(result.generation, now);
    final newKey = await store.loadOrCreateKey();
    final newHex = newKey.toSqlCipherKeyHex();
    expect(newHex, isNot(oldHex));

    // Old key can no longer open the database.
    final raw = sqlite.sqlite3.open(runtime.databaseFile.path);
    try {
      raw.execute('PRAGMA key = "x\'$oldHex\'"');
      expect(() => raw.select('SELECT COUNT(*) FROM messages'), throwsA(isA<sqlite.SqliteException>()));
    } finally {
      raw.close();
    }
    final health = SgDatabaseHealthService(
      databaseFile: runtime.databaseFile,
      snapshotDirectory: runtime.snapshotDirectory,
      key: newKey,
    );
    expect(health.checkFile(runtime.databaseFile).ok, isTrue);
    for (final snapshot in health.snapshotsNewestFirst()) {
      expect(health.checkFile(snapshot).ok, isTrue);
    }
    // Data is readable with the new key and survives a restart without repair.
    expect(await health.openDatabase().then((d) async {
      final rows = await d.select(d.messages).get();
      await d.close();
      return rows.single.payload;
    }), orderedEquals(<int>[9, 8, 7]));

    oldKey.zeroize();
    newKey.zeroize();
    final restarted = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: store,
      clockMs: () => now + 5000,
    );
    addTearDown(restarted.dispose);
    await restarted.start();
    expect(restarted.pendingAlert.value, isNull);
    final reopened = await restarted.database();
    expect((await reopened.select(reopened.messages).get()).single.id, 'm1');
  });

  test('a failed key store save rolls the database back to the old key', () async {
    final dir = Directory.systemTemp.createTempSync('sg_rotate_fail');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = FileSgDatabaseKeyStore(dir);
    final key = await store.loadOrCreateKey();
    final oldHex = key.toSqlCipherKeyHex();
    final file = File('${dir.path}/sargoshi.db');
    final db = SgDatabase(sgOpenEncryptedExecutor(file, key));
    addTearDown(() async {
      await db.close();
      key.zeroize();
    });
    await db.writeOutgoingMessage(
      id: 'm1',
      chatId: 'c1',
      payload: Uint8List.fromList(<int>[1, 2]),
      nowMs: 1000,
    );
    final health = SgDatabaseHealthService(
      databaseFile: file,
      snapshotDirectory: Directory('${dir.path}/backups'),
      key: key,
      clockMs: () => 2000,
    );
    await health.createSnapshot();
    await expectLater(
      sgRotateDatabaseKey(
        db: db,
        databaseFile: file,
        snapshotDirectory: Directory('${dir.path}/backups'),
        keyStore: _FailingSaveStore(store),
        oldKey: key,
        generation: 2000,
        clockMs: () => 2000,
      ),
      throwsStateError,
    );
    expect(health.checkFile(file).ok, isTrue);
    for (final snapshot in health.snapshotsNewestFirst()) {
      expect(health.checkFile(snapshot).ok, isTrue);
    }
    final saved = await store.loadOrCreateKey();
    expect(saved.toSqlCipherKeyHex(), oldHex);
    saved.zeroize();
  });

  test('backup key handoff recovers the database key and repairs a corrupt database from rekeyed snapshots', () async {
    const bridge = SgCryptoBridge();
    final dir = Directory.systemTemp.createTempSync('sg_handoff');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = FileSgDatabaseKeyStore(dir);
    var now = 1700000000000;
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: store,
      clockMs: () => now,
    );
    addTearDown(runtime.dispose);
    await runtime.start();
    final db = await runtime.database();
    await db.writeOutgoingMessage(
      id: 'survivor',
      chatId: 'c1',
      payload: Uint8List.fromList(<int>[4, 5, 6]),
      nowMs: now,
    );
    now += 1000;
    await runtime.runNow();
    await runtime.rotateKey();
    final rotatedKey = await store.loadOrCreateKey();
    final rotatedHex = rotatedKey.toSqlCipherKeyHex();
    final phrase = await bridge.backupPhraseGenerate();
    final handoff = SgDatabaseKeyHandoff(bridge: bridge);
    final envelope = await handoff.export(
      key: rotatedKey,
      recoveryPhrase: phrase,
      generation: 2,
      createdAtMs: now,
    );
    rotatedKey.zeroize();
    expect(envelope, isNot(contains(rotatedHex)));
    expect(envelope, isNot(contains(phrase.split(' ').first)));

    // Wrong phrase and tampered envelope are rejected.
    final otherPhrase = await bridge.backupPhraseGenerate();
    await expectLater(
      handoff.recover(recoveryPhrase: otherPhrase, envelope: envelope),
      throwsFormatException,
    );
    final decoded = jsonDecode(envelope) as Map<String, dynamic>;
    final cipher = base64Decode(decoded['ciphertext'] as String);
    cipher[0] = cipher[0] ^ 0xff;
    decoded['ciphertext'] = base64Encode(cipher);
    await expectLater(
      handoff.recover(
        recoveryPhrase: phrase,
        envelope: jsonEncode(decoded),
      ),
      throwsFormatException,
    );

    // Simulate a lost key file and a corrupt main database.
    await runtime.dispose();
    if (store.keyFile.existsSync()) store.keyFile.deleteSync();
    for (final suffix in <String>['-wal', '-shm']) {
      final sidecar = File('${runtime.databaseFile.path}$suffix');
      if (sidecar.existsSync()) sidecar.deleteSync();
    }
    runtime.databaseFile.writeAsBytesSync(List<int>.filled(4096, 0x5a));
    final freshStore = FileSgDatabaseKeyStore(dir);
    final recovered = await SgDatabaseKeyHandoff(bridge: bridge).recoverDatabase(
      recoveryPhrase: phrase,
      envelope: envelope,
      keyStore: freshStore,
      databaseFile: runtime.databaseFile,
      snapshotDirectory: runtime.snapshotDirectory,
      clockMs: () => now + 5000,
    );
    expect(recovered.repairedFromBackup, isTrue);
    expect(recovered.summary, 'repaired_from_backup');
    final recoveredKey = await freshStore.loadOrCreateKey();
    expect(recoveredKey.toSqlCipherKeyHex(), rotatedHex);
    final health = SgDatabaseHealthService(
      databaseFile: runtime.databaseFile,
      snapshotDirectory: runtime.snapshotDirectory,
      key: recoveredKey,
    );
    expect(health.checkFile(runtime.databaseFile).ok, isTrue);
    final reopened = await health.openDatabase();
    try {
      final rows = await reopened.select(reopened.messages).get();
      expect(rows.single.id, 'survivor');
      final alerts = await reopened.pendingSecurityAlerts();
      expect(alerts.single.alertId, 'ALR-25');
    } finally {
      await reopened.close();
      recoveredKey.zeroize();
    }
  });

  test('runtime recovers from a handoff and restarts with the stored key', () async {
    const bridge = SgCryptoBridge();
    final dir = Directory.systemTemp.createTempSync('sg_handoff_runtime');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = FileSgDatabaseKeyStore(dir);
    var now = 1700000000000;
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: store,
      clockMs: () => now,
    );
    addTearDown(runtime.dispose);
    await runtime.start();
    final key = await store.loadOrCreateKey();
    final savedHex = key.toSqlCipherKeyHex();
    final phrase = await bridge.backupPhraseGenerate();
    final envelope = await SgDatabaseKeyHandoff(bridge: bridge).export(
      key: key,
      recoveryPhrase: phrase,
      generation: 1,
      createdAtMs: now,
    );
    key.zeroize();
    now += 1000;
    final result = await runtime.recoverFromHandoff(
      recoveryPhrase: phrase,
      envelope: envelope,
    );
    expect(result.summary, 'recovered_key');
    expect(runtime.isStarted, isTrue);
    final current = await store.loadOrCreateKey();
    expect(current.toSqlCipherKeyHex(), savedHex);
    current.zeroize();
  });
}
