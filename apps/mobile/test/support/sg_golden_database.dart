// @summary Test-only helper and fixed key for frozen golden databases; used by the golden DB generator tool and migration tests.
// SG:ENG-27 — golden databases freeze every schema version so migration tests always start from real old files.
// SG:PRF-05 — the golden key is a test fixture only and never used by production code.
import 'dart:io';

import 'package:sargoshi/data/sg_database_migrations.dart';
import 'package:sqlite3/sqlite3.dart';

/// Test-only raw key for frozen golden databases. Never use outside tests.
const String sgGoldenTestKeyHex =
    '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff';

/// Path of the frozen golden database for a schema version.
String sgGoldenDatabasePath(int version) =>
    'test${Platform.pathSeparator}data${Platform.pathSeparator}golden'
    '${Platform.pathSeparator}sargoshi_schema_v$version.db';

/// Creates one frozen golden database file for [version] from the schema SQL.
void createGoldenDatabase({required String path, required int version}) {
  if (version < 1 || version > sgDatabaseSchemaVersion) {
    throw ArgumentError.value(version, 'version', 'Unknown schema version');
  }
  final file = File(path);
  if (file.existsSync()) file.deleteSync();
  for (final suffix in <String>['-wal', '-shm']) {
    final sidecar = File('$path$suffix');
    if (sidecar.existsSync()) sidecar.deleteSync();
  }
  file.parent.createSync(recursive: true);
  final db = sqlite3.open(path);
  try {
    db.execute('PRAGMA key = "x\'$sgGoldenTestKeyHex\'"');
    db.execute('PRAGMA journal_mode = DELETE');
    db.execute('PRAGMA foreign_keys = ON');
    for (final statement in sgSchemaV1Statements) {
      db.execute(statement);
    }
    db.execute(
      "INSERT INTO chats (id, title, created_at, updated_at) "
      "VALUES ('golden-chat-1', NULL, 1700000000000, 1700000000000)",
    );
    db.execute(
      "INSERT INTO messages (id, chat_id, payload, state, created_at) "
      "VALUES ('golden-m1', 'golden-chat-1', x'0102030405', 'pending', 1700000000001)",
    );
    db.execute(
      "INSERT INTO messages (id, chat_id, payload, state, created_at) "
      "VALUES ('golden-m2', 'golden-chat-1', x'060708', 'sent', 1700000000002)",
    );
    db.execute(
      "INSERT INTO outbox_entries (message_id, chat_id, payload, attempts, "
      "next_attempt_at, created_at) VALUES ('golden-m1', 'golden-chat-1', "
      "x'0102030405', 0, 1700000000001, 1700000000001)",
    );
    if (version >= 2) {
      for (final statement in sgMigrationV1ToV2Statements) {
        db.execute(statement);
      }
      db.execute(
        "INSERT INTO security_alerts (alert_id, severity, title_key, body_key, "
        "detail_json, created_at, acknowledged_at) VALUES ('ALR-25', 'warning', "
        "'alr25Title', 'alr25Body', NULL, 1700000000010, NULL)",
      );
      db.execute(
        "INSERT INTO database_check_states (id, mode, last_check_at, last_result, "
        "last_repair_at, last_repair_source, last_repair_summary, last_snapshot_at) "
        "VALUES (1, 'daily', 1700000000010, 'ok', NULL, NULL, NULL, 1700000000010)",
      );
    }
    db.execute('PRAGMA user_version = $version');
  } finally {
    db.close();
  }
}
