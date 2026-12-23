// @summary Drift tables for the encrypted local store: chats, messages, outbox, security alerts and database check state.
// SG:ENG-27 — the local schema is versioned and migrated forward only.
// SG:PRF-05 — outbox rows share a transaction with their message rows for atomic writes.
import 'package:drift/drift.dart';

/// Chats known on this device. Only opaque identifiers and local timestamps are stored.
class Chats extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Encrypted message records. Payload bytes stay ciphertext produced by the Rust core.
class Messages extends Table {
  TextColumn get id => text()();
  TextColumn get chatId => text().references(Chats, #id, onDelete: KeyAction.cascade)();
  BlobColumn get payload => blob()();
  TextColumn get state => text()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Durable outbox entries written atomically with their message row.
class OutboxEntries extends Table {
  TextColumn get messageId => text().references(Messages, #id, onDelete: KeyAction.cascade)();
  TextColumn get chatId => text()();
  BlobColumn get payload => blob()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  IntColumn get nextAttemptAt => integer()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {messageId};
}

/// Security alert records shown in the alert sheet and later in the Security centre.
class SecurityAlerts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get alertId => text()();
  TextColumn get severity => text()();
  TextColumn get titleKey => text()();
  TextColumn get bodyKey => text()();
  TextColumn get detailJson => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get acknowledgedAt => integer().nullable()();
}

/// Single-row state for the daily integrity check and repair history.
class DatabaseCheckStates extends Table {
  IntColumn get id => integer()();
  TextColumn get mode => text()();
  IntColumn get lastCheckAt => integer().nullable()();
  TextColumn get lastResult => text().nullable()();
  IntColumn get lastRepairAt => integer().nullable()();
  TextColumn get lastRepairSource => text().nullable()();
  TextColumn get lastRepairSummary => text().nullable()();
  IntColumn get lastSnapshotAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
