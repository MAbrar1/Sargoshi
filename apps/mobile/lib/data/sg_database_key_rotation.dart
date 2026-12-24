// @summary SQLCipher key rotation and recovery-key handoff: rekeys the open database and snapshots together, and exports/imports the database key under a recovery phrase.
// SG:ENG-27 — key rotation uses PRAGMA rekey on the database and every verified snapshot; the key is saved only after verification.
// SG:PRF-05 — snapshots are rekeyed with their database so the repair path keeps working after rotation, and a lost key can be recovered from the backup key handoff.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../platform/sg_crypto_bridge.dart';
import '../platform/sg_database_key.dart';
import 'sg_database.dart';
import 'sg_database_health.dart';

/// AAD for the encrypted database key handoff envelope.
const String sgKeyHandoffAad = 'Sargoshi/DBKeyHandoff/v1';

/// Outcome of one key rotation.
class SgKeyRotationResult {
  const SgKeyRotationResult({
    required this.snapshotsRekeyed,
    required this.generation,
  });

  final int snapshotsRekeyed;
  final int generation;
}

/// Outcome of recovering a database key from a handoff envelope.
class SgKeyRecoveryResult {
  const SgKeyRecoveryResult({
    required this.repairedFromBackup,
    required this.summary,
  });

  final bool repairedFromBackup;
  final String summary;
}

String _rekeyPragma(SgDatabaseKey key) =>
    'PRAGMA rekey = "x\'${key.toSqlCipherKeyHex()}\'"';

void _rekeyRawFile(File file, SgDatabaseKey from, SgDatabaseKey to) {
  sqlite.Database? db;
  try {
    db = sgOpenRawEncrypted(file, from);
    db.execute(_rekeyPragma(to));
  } finally {
    db?.close();
  }
}

/// Rotates the open database key, rekeys every snapshot and saves the new key.
/// On verification or storage failure the previous key is restored where
/// possible and the error is rethrown. The caller zeroizes [oldKey].
Future<SgKeyRotationResult> sgRotateDatabaseKey({
  required SgDatabase db,
  required File databaseFile,
  required Directory snapshotDirectory,
  required SgDatabaseKeyStore keyStore,
  required SgDatabaseKey oldKey,
  required int generation,
  int Function()? clockMs,
}) async {
  final newKey = SgDatabaseKey.generate();
  final oldHealth = SgDatabaseHealthService(
    databaseFile: databaseFile,
    snapshotDirectory: snapshotDirectory,
    key: oldKey,
    clockMs: clockMs,
  );
  final newHealth = SgDatabaseHealthService(
    databaseFile: databaseFile,
    snapshotDirectory: snapshotDirectory,
    key: newKey,
    clockMs: clockMs,
  );
  // Keep a verified snapshot with the old key before changing anything.
  await oldHealth.createSnapshot();
  final snapshots = oldHealth.snapshotsNewestFirst();

  await db.customStatement(_rekeyPragma(newKey));
  if (!newHealth.checkFile(databaseFile).ok) {
    await db.customStatement(_rekeyPragma(oldKey));
    newKey.zeroize();
    throw StateError('Database rekey verification failed');
  }

  final rekeyed = <File>[];
  for (final snapshot in snapshots) {
    try {
      if (!oldHealth.checkFile(snapshot).ok) continue;
      _rekeyRawFile(snapshot, oldKey, newKey);
      if (newHealth.checkFile(snapshot).ok) {
        rekeyed.add(snapshot);
      } else {
        await snapshot.delete();
      }
    } on Object {
      await snapshot.delete();
    }
  }

  try {
    await keyStore.saveKey(newKey);
  } on Object {
    // Restore the old key so the saved key and the files agree again.
    await db.customStatement(_rekeyPragma(oldKey));
    for (final snapshot in rekeyed) {
      try {
        _rekeyRawFile(snapshot, newKey, oldKey);
      } on Object {
        await snapshot.delete();
      }
    }
    newKey.zeroize();
    rethrow;
  }
  return SgKeyRotationResult(
    snapshotsRekeyed: rekeyed.length,
    generation: generation,
  );
}

/// Exports and recovers the database key under a recovery phrase using the
/// Rust core backup primitives (BIP-39 key derivation and ChaCha20-Poly1305).
class SgDatabaseKeyHandoff {
  SgDatabaseKeyHandoff({SgCryptoBridge? bridge})
    : _bridge = bridge ?? const SgCryptoBridge();

  final SgCryptoBridge _bridge;

  /// Encrypts the raw database key into a handoff envelope. The recovery
  /// phrase is never stored in the envelope.
  Future<String> export({
    required SgDatabaseKey key,
    required String recoveryPhrase,
    required int generation,
    required int createdAtMs,
    Random? random,
  }) async {
    final source = random ?? Random.secure();
    final nonce = Uint8List(12);
    for (var i = 0; i < nonce.length; i++) {
      nonce[i] = source.nextInt(256);
    }
    final backupKeyBytes = await _bridge.backupKeyFromPhrase(recoveryPhrase);
    final backupKey = Uint8List.fromList(backupKeyBytes);
    backupKeyBytes.fillRange(0, backupKeyBytes.length, 0);
    final plaintext = Uint8List.fromList(
      utf8.encode(
        jsonEncode(<String, Object?>{
          'db_key': key.toSqlCipherKeyHex(),
          'generation': generation,
          'created_at_ms': createdAtMs,
        }),
      ),
    );
    try {
      final ciphertext = await _bridge.backupEncryptChunk(
        key: backupKey,
        nonce: nonce,
        aad: Uint8List.fromList(utf8.encode(sgKeyHandoffAad)),
        plaintext: plaintext,
      );
      return jsonEncode(<String, Object?>{
        'v': 1,
        'nonce': base64Encode(nonce),
        'aad': sgKeyHandoffAad,
        'ciphertext': base64Encode(ciphertext),
      });
    } finally {
      backupKey.fillRange(0, backupKey.length, 0);
      plaintext.fillRange(0, plaintext.length, 0);
    }
  }

  /// Decrypts a handoff envelope with the recovery phrase. Wrong phrases,
  /// tampered envelopes and malformed JSON throw without returning a key.
  Future<SgDatabaseKey> recover({
    required String recoveryPhrase,
    required String envelope,
  }) async {
    if (envelope.isEmpty || envelope.length > 8192) {
      throw const FormatException('Handoff envelope size is invalid');
    }
    final decoded = jsonDecode(envelope);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Handoff envelope is not an object');
    }
    if (decoded['v'] != 1 || decoded['aad'] != sgKeyHandoffAad) {
      throw const FormatException('Handoff envelope version is unknown');
    }
    final nonceRaw = decoded['nonce'];
    final cipherRaw = decoded['ciphertext'];
    if (nonceRaw is! String || cipherRaw is! String) {
      throw const FormatException('Handoff envelope fields are missing');
    }
    final nonce = Uint8List.fromList(base64Decode(nonceRaw));
    final ciphertext = Uint8List.fromList(base64Decode(cipherRaw));
    if (nonce.length != 12 || ciphertext.isEmpty) {
      throw const FormatException('Handoff envelope encoding is invalid');
    }
    final backupKeyBytes = await _bridge.backupKeyFromPhrase(recoveryPhrase);
    final backupKey = Uint8List.fromList(backupKeyBytes);
    backupKeyBytes.fillRange(0, backupKeyBytes.length, 0);
    Uint8List plaintext;
    try {
      plaintext = await _bridge.backupDecryptChunk(
        key: backupKey,
        nonce: nonce,
        aad: Uint8List.fromList(utf8.encode(sgKeyHandoffAad)),
        ciphertext: ciphertext,
      );
    } on Object {
      throw const FormatException('Handoff envelope could not be decrypted');
    } finally {
      backupKey.fillRange(0, backupKey.length, 0);
    }
    try {
      final inner = jsonDecode(utf8.decode(plaintext));
      if (inner is! Map<String, dynamic>) {
        throw const FormatException('Handoff payload is not an object');
      }
      final hex = inner['db_key'];
      if (hex is! String) {
        throw const FormatException('Handoff payload has no database key');
      }
      return SgDatabaseKey.fromHex(hex);
    } finally {
      plaintext.fillRange(0, plaintext.length, 0);
    }
  }

  /// Recovers the database key from a handoff, stores it, repairs a corrupt
  /// database from the rekeyed snapshots and verifies the result.
  Future<SgKeyRecoveryResult> recoverDatabase({
    required String recoveryPhrase,
    required String envelope,
    required SgDatabaseKeyStore keyStore,
    required File databaseFile,
    required Directory snapshotDirectory,
    int Function()? clockMs,
  }) async {
    final key = await recover(
      recoveryPhrase: recoveryPhrase,
      envelope: envelope,
    );
    try {
      final health = SgDatabaseHealthService(
        databaseFile: databaseFile,
        snapshotDirectory: snapshotDirectory,
        key: key,
        clockMs: clockMs,
      );
      SgRepairReport? report;
      if (databaseFile.existsSync() && !health.checkFile(databaseFile).ok) {
        report = await health.repairFromLatestBackup();
      }
      final db = await health.openDatabase();
      try {
        if (report != null) {
          await health.recordRepair(db, report);
        } else if (databaseFile.existsSync()) {
          await health.createSnapshot();
        }
      } finally {
        await db.close();
      }
      await keyStore.saveKey(key);
      return SgKeyRecoveryResult(
        repairedFromBackup: report?.recoveredFromBackup ?? false,
        summary: report?.summary ?? 'recovered_key',
      );
    } finally {
      key.zeroize();
    }
  }
}
