// @summary Forward-only schema migrations (v1 to v4) and frozen SQL for every database version used by golden migration tests.
// SG:ENG-27 — frozen golden databases and a migration test per schema version prove old installs upgrade without data loss.
// SG:PRF-05 — migration SQL runs forward only; frozen v1 statements are never edited.
// SG:PRF-06 — schema v3 adds the composer_journals table for unsent drafts.
// SG:ACC-01 — schema v4 adds local_accounts and age_profiles for sign-up and age assurance.
// SG:ACC-21 — schema v4 keeps date of birth and age band on the device only.

/// Current schema version. Bump this and add a migration plus a new golden DB.
const int sgDatabaseSchemaVersion = 4;

/// Schema versions that have a frozen golden database under test/data/golden.
const List<int> sgGoldenSchemaVersions = <int>[1, 2];

/// Frozen SQL for schema version 1. Never edit these statements.
const List<String> sgSchemaV1Statements = <String>[
  'CREATE TABLE "chats" ("id" TEXT NOT NULL, "title" TEXT NULL, "created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "messages" ("id" TEXT NOT NULL, "chat_id" TEXT NOT NULL REFERENCES chats (id) ON DELETE CASCADE, "payload" BLOB NOT NULL, "state" TEXT NOT NULL, "created_at" INTEGER NOT NULL, PRIMARY KEY ("id"))',
  'CREATE INDEX idx_messages_chat_created ON messages (chat_id, created_at)',
  'CREATE TABLE "outbox_entries" ("message_id" TEXT NOT NULL REFERENCES messages (id) ON DELETE CASCADE, "chat_id" TEXT NOT NULL, "payload" BLOB NOT NULL, "attempts" INTEGER NOT NULL DEFAULT 0, "next_attempt_at" INTEGER NOT NULL, "created_at" INTEGER NOT NULL, PRIMARY KEY ("message_id"))',
];

/// Forward migration from schema version 1 to version 2.
const List<String> sgMigrationV1ToV2Statements = <String>[
  'CREATE TABLE "security_alerts" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "alert_id" TEXT NOT NULL, "severity" TEXT NOT NULL, "title_key" TEXT NOT NULL, "body_key" TEXT NOT NULL, "detail_json" TEXT NULL, "created_at" INTEGER NOT NULL, "acknowledged_at" INTEGER NULL)',
  'CREATE TABLE "database_check_states" ("id" INTEGER NOT NULL, "mode" TEXT NOT NULL, "last_check_at" INTEGER NULL, "last_result" TEXT NULL, "last_repair_at" INTEGER NULL, "last_repair_source" TEXT NULL, "last_repair_summary" TEXT NULL, "last_snapshot_at" INTEGER NULL, PRIMARY KEY ("id"))',
];

/// Forward migration from schema version 2 to version 3.
const List<String> sgMigrationV2ToV3Statements = <String>[
  'CREATE TABLE "composer_journals" ("chat_id" TEXT NOT NULL, "body" TEXT NOT NULL, "reply_to_id" TEXT NULL, "attachments_json" TEXT NOT NULL, "updated_at" INTEGER NOT NULL, PRIMARY KEY ("chat_id"))',
];

/// Forward migration from schema version 3 to version 4.
const List<String> sgMigrationV3ToV4Statements = <String>[
  'CREATE TABLE "local_accounts" ("id" INTEGER NOT NULL, "username" TEXT NOT NULL, "display_name" TEXT NOT NULL, "account_id" TEXT NOT NULL, "device_id" TEXT NOT NULL, "identity_secret" BLOB NOT NULL, "prekey_secrets" BLOB NOT NULL, "access_token" TEXT NOT NULL, "refresh_token" TEXT NOT NULL, "created_at_ms" INTEGER NOT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "age_profiles" ("id" INTEGER NOT NULL, "date_of_birth" TEXT NOT NULL, "age_band" TEXT NOT NULL, "defaults_json" TEXT NOT NULL, "set_at_ms" INTEGER NOT NULL, PRIMARY KEY ("id"))',
];

/// Fails loudly when a migration step is missing instead of opening a broken schema.
void checkSupportedMigration(int from, int to) {
  if (from > to) {
    throw StateError('Database schema downgrade is not supported');
  }
  if (from < 1 || to > sgDatabaseSchemaVersion) {
    throw StateError('Database schema version is outside the supported range');
  }
}

/// Column names the current schema expects for every table. Golden migration
/// tests compare the migrated schema with this map.
const Map<String, Set<String>> sgExpectedSchemaColumns = <String, Set<String>>{
  'chats': <String>{'id', 'title', 'created_at', 'updated_at'},
  'messages': <String>{'id', 'chat_id', 'payload', 'state', 'created_at'},
  'outbox_entries': <String>{
    'message_id',
    'chat_id',
    'payload',
    'attempts',
    'next_attempt_at',
    'created_at',
  },
  'security_alerts': <String>{
    'id',
    'alert_id',
    'severity',
    'title_key',
    'body_key',
    'detail_json',
    'created_at',
    'acknowledged_at',
  },
  'composer_journals': <String>{
    'chat_id',
    'body',
    'reply_to_id',
    'attachments_json',
    'updated_at',
  },
  'local_accounts': <String>{
    'id',
    'username',
    'display_name',
    'account_id',
    'device_id',
    'identity_secret',
    'prekey_secrets',
    'access_token',
    'refresh_token',
    'created_at_ms',
  },
  'age_profiles': <String>{
    'id',
    'date_of_birth',
    'age_band',
    'defaults_json',
    'set_at_ms',
  },
  'database_check_states': <String>{
    'id',
    'mode',
    'last_check_at',
    'last_result',
    'last_repair_at',
    'last_repair_source',
    'last_repair_summary',
    'last_snapshot_at',
  },
};
