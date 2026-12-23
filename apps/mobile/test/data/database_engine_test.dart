// @summary Tests for encrypted database setup: key custody, zeroize, SQLCipher key checks, WAL, foreign keys, atomic outbox writes and SQL injection resistance.
// SG:ENG-27 — key custody, key zeroize, SQLCipher encryption and schema checks.
// SG:PRF-05 — WAL mode and atomic outbox writes survive failed transactions without orphans.
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_health.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/platform/sg_database_key.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

SgDatabaseKey _key(int seed) {
  final bytes = Uint8List(sgDatabaseKeyLength);
  for (var index = 0; index < bytes.length; index++) {
    bytes[index] = (seed + index * 7) & 0xff;
  }
  return SgDatabaseKey(bytes);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('database key exposes raw hex once and zeroizes its bytes', () {
    final key = _key(1);
    final hex = key.toSqlCipherKeyHex();
    expect(hex.length, sgDatabaseKeyLength * 2);
    expect(RegExp(r'^[0-9a-f]+$').hasMatch(hex), isTrue);
    final copy = key.copyBytes();
    expect(copy[0], 1);
    copy[0] = 99;
    expect(key.copyBytes()[0], 1);
    copy.fillRange(0, copy.length, 0);
    key.zeroize();
    expect(key.isDisposed, isTrue);
    key.zeroize();
    expect(() => key.copyBytes(), throwsStateError);
    expect(() => key.toSqlCipherKeyHex(), throwsStateError);
    expect(() => SgDatabaseKey(Uint8List(31)), throwsArgumentError);
    copy.fillRange(0, copy.length, 0);
  });

  test('file key store creates a private key file and reloads the same key', () async {
    final dir = Directory.systemTemp.createTempSync('sg_key_store');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = FileSgDatabaseKeyStore(dir);
    final first = await store.loadOrCreateKey();
    final second = await store.loadOrCreateKey();
    expect(first.toSqlCipherKeyHex(), second.toSqlCipherKeyHex());
    final bytes = store.keyFile.readAsBytesSync();
    expect(bytes.length, sgDatabaseKeyLength);
    if (!Platform.isWindows) {
      final mode = store.keyFile.statSync().mode & 0x1ff;
      expect(mode, 0x180, reason: 'key file must be owner read/write only');
    }
    final damaged = Directory.systemTemp.createTempSync('sg_key_bad');
    addTearDown(() => damaged.deleteSync(recursive: true));
    final badStore = FileSgDatabaseKeyStore(damaged);
    badStore.keyFile.writeAsBytesSync(<int>[1, 2, 3]);
    expect(badStore.loadOrCreateKey(), throwsStateError);
    first.zeroize();
    second.zeroize();
  });

  test('SQLCipher encrypts the database file and rejects a wrong key', () async {
    final dir = Directory.systemTemp.createTempSync('sg_encrypted');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/sargoshi.db');
    final key = _key(3);
    final db = SgDatabase(sgOpenEncryptedExecutor(file, key));
    try {
      expect(await db.cipherVersion(), contains('community'));
      final journal = await db.customSelect('PRAGMA journal_mode').getSingle();
      expect(journal.data.values.first.toString().toLowerCase(), 'wal');
      final foreignKeys = await db.customSelect('PRAGMA foreign_keys').getSingle();
      expect(foreignKeys.data.values.first, 1);
      await db.writeOutgoingMessage(
        id: 'secret-message',
        chatId: 'secret-chat',
        payload: Uint8List.fromList(<int>[1, 2, 3, 4, 5, 6]),
        nowMs: 1000,
      );
    } finally {
      await db.close();
    }
    final rawBytes = file.readAsBytesSync();
    expect(String.fromCharCodes(rawBytes.sublist(0, 15)), isNot('SQLite format 3'));
    expect(String.fromCharCodes(rawBytes), isNot(contains('secret-chat')));
    final wrong = _key(99);
    final raw = sqlite.sqlite3.open(file.path);
    try {
      raw.execute(sgSqlCipherKeyPragma(wrong));
      expect(
        () => raw.select('SELECT COUNT(*) FROM chats'),
        throwsA(isA<sqlite.SqliteException>()),
      );
    } finally {
      raw.close();
      key.zeroize();
      wrong.zeroize();
    }
  });

  test('outbox writes are atomic and acknowledgements remove both rows', () async {
    final dir = Directory.systemTemp.createTempSync('sg_outbox');
    addTearDown(() => dir.deleteSync(recursive: true));
    final key = _key(7);
    final db = SgDatabase(
      sgOpenEncryptedExecutor(File('${dir.path}/outbox.db'), key),
    );
    try {
      await db.writeOutgoingMessage(
        id: 'm1',
        chatId: 'chat-1',
        payload: Uint8List.fromList(<int>[1, 1, 1]),
        nowMs: 100,
      );
      expect((await db.select(db.messages).get()).length, 1);
      expect((await db.select(db.outboxEntries).get()).length, 1);
      await expectLater(
        db.writeOutgoingMessage(
          id: 'm1',
          chatId: 'chat-1',
          payload: Uint8List.fromList(<int>[2, 2, 2]),
          nowMs: 200,
        ),
        throwsA(
          predicate(
            (Object error) => error.toString().toLowerCase().contains('unique'),
          ),
        ),
      );
      final messages = await db.select(db.messages).get();
      expect(messages.single.payload, Uint8List.fromList(<int>[1, 1, 1]));
      final outbox = await db.select(db.outboxEntries).get();
      expect(outbox.single.messageId, 'm1');
      await db.deferOutboxEntry('m1', attempts: 2, nextAttemptAt: 500);
      expect(await db.dueOutbox(499), isEmpty);
      expect((await db.dueOutbox(500)).single.attempts, 2);
      await db.acknowledgeOutgoingMessage('m1', nowMs: 600);
      expect((await db.select(db.outboxEntries).get()), isEmpty);
      expect((await db.select(db.messages).get()).single.state, 'sent');
      await db.writeOutgoingMessage(
        id: 'm2',
        chatId: 'chat-with-"quote";DROP TABLE messages;--',
        payload: Uint8List.fromList(<int>[3]),
        nowMs: 700,
      );
      expect((await db.select(db.messages).get()).length, 2);
      expect(await db.integrityCheckOk(), isTrue);
    } finally {
      await db.close();
      key.zeroize();
    }
  });

  test('replayed or malformed alert detail JSON is rejected without throwing', () {
    // Property-style loop over hostile and malformed inputs for the alert parser.
    final samples = <String?>[
      null,
      '',
      'not json',
      '[]',
      '{}',
      '{"source":"backup","completedAtMs":1,"chats":-1,"messages":0,"outbox":0}',
      '{"source":"backup","completedAtMs":1,"chats":"1","messages":0,"outbox":0}',
      '{"source":"backup","completedAtMs":1,"chats":1,"messages":1,"outbox":1,"quarantinedFileName":123}',
      List<String>.filled(5000, 'x').join(),
    ];
    for (final sample in samples) {
      expect(SgRepairDetail.tryParse(sample), isNull);
    }
  });
}
