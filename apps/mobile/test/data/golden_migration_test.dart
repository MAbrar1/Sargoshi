// @summary Golden database migration tests: every frozen schema version opens with SQLCipher and migrates forward without data loss.
// SG:ENG-27 — encrypted database with frozen golden databases and one migration test per schema version.
// SG:PRF-05 — forward-only migrations are verified against frozen golden databases.
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_migrations.dart';
import 'package:sargoshi/platform/sg_database_key.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../support/sg_golden_database.dart';

SgDatabaseKey _goldenKey() {
  final bytes = Uint8List(sgDatabaseKeyLength);
  for (var index = 0; index < sgDatabaseKeyLength; index++) {
    bytes[index] = int.parse(
      sgGoldenTestKeyHex.substring(index * 2, index * 2 + 2),
      radix: 16,
    );
  }
  return SgDatabaseKey(bytes);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('frozen golden databases exist for every schema version', () {
    for (final version in sgGoldenSchemaVersions) {
      final file = File(sgGoldenDatabasePath(version));
      expect(file.existsSync(), isTrue, reason: 'missing golden v$version');
      final bytes = file.readAsBytesSync();
      final header = String.fromCharCodes(bytes.sublist(0, 15));
      expect(
        header,
        isNot('SQLite format 3'),
        reason: 'golden databases must be SQLCipher encrypted',
      );
      final raw = sqlite.sqlite3.open(file.path);
      try {
        raw.execute('PRAGMA key = "x\'$sgGoldenTestKeyHex\'"');
        final cipher = raw.select('PRAGMA cipher_version');
        expect(cipher.first.values.first.toString(), isNotEmpty);
        final versionRow = raw.select('PRAGMA user_version');
        expect(versionRow.first.values.first, version);
        final integrity = raw.select('PRAGMA integrity_check');
        expect(integrity.first.values.first, 'ok');
        expect(
          raw.select('SELECT COUNT(*) AS c FROM chats').first['c'],
          greaterThan(0),
        );
      } finally {
        raw.close();
      }
    }
  });

  test('opening a golden database with the wrong key fails', () {
    final raw = sqlite.sqlite3.open(sgGoldenDatabasePath(1));
    try {
      raw.execute(
        'PRAGMA key = "x\'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff\'"',
      );
      expect(
        () => raw.select('PRAGMA integrity_check'),
        throwsA(isA<sqlite.SqliteException>()),
      );
    } finally {
      raw.close();
    }
  });

  for (final version in sgGoldenSchemaVersions) {
    test('migrates golden schema v$version to the current schema without data loss', () async {
      final dir = Directory.systemTemp.createTempSync('sg_golden_migrate');
      addTearDown(() => dir.deleteSync(recursive: true));
      final copy = File('${dir.path}/golden_copy.db');
      File(sgGoldenDatabasePath(version)).copySync(copy.path);
      final key = _goldenKey();
      final db = SgDatabase(sgOpenEncryptedExecutor(copy, key));
      try {
        expect(await db.cipherVersion(), isNotEmpty);
        final columns = await db.schemaColumns();
        expect(columns.keys.toSet(), sgExpectedSchemaColumns.keys.toSet());
        for (final entry in sgExpectedSchemaColumns.entries) {
          expect(
            columns[entry.key],
            entry.value,
            reason: 'columns for ${entry.key}',
          );
        }
        final schemaVersion = await db
            .customSelect('PRAGMA user_version')
            .getSingle();
        expect(
          schemaVersion.data.values.first,
          sgDatabaseSchemaVersion,
          reason: 'migration must update user_version',
        );
        final messages = await db.select(db.messages).get();
        expect(messages.map((m) => m.id).toSet(), {'golden-m1', 'golden-m2'});
        final m1 = messages.firstWhere((m) => m.id == 'golden-m1');
        expect(m1.payload, Uint8List.fromList(<int>[1, 2, 3, 4, 5]));
        expect(m1.state, 'pending');
        final chats = await db.select(db.chats).get();
        expect(chats.single.id, 'golden-chat-1');
        expect(chats.single.title, isNull);
        final outbox = await db.select(db.outboxEntries).get();
        expect(outbox.single.messageId, 'golden-m1');
        expect(outbox.single.attempts, 0);
        final alerts = await db.select(db.securityAlerts).get();
        if (version >= 2) {
          expect(alerts.single.alertId, 'ALR-25');
          expect(alerts.single.severity, 'warning');
          final state = await db.checkState();
          expect(state?.mode, 'daily');
        } else {
          expect(alerts, isEmpty);
        }
        await db.writeOutgoingMessage(
          id: 'after-migration',
          chatId: 'golden-chat-1',
          payload: Uint8List.fromList(<int>[9, 8, 7]),
          nowMs: 1800000000000,
        );
        final pending = await db.dueOutbox(1800000000000);
        expect(
          pending.map((entry) => entry.messageId).toSet(),
          {'golden-m1', 'after-migration'},
        );
      } finally {
        await db.close();
        key.zeroize();
      }
    });
  }

  test('schema downgrade and unknown versions are rejected', () {
    expect(
      () => checkSupportedMigration(sgDatabaseSchemaVersion + 1, 2),
      throwsStateError,
    );
    expect(() => checkSupportedMigration(3, 2), throwsStateError);
    expect(() => checkSupportedMigration(0, 1), throwsStateError);
  });
}
