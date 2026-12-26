// @summary Encrypted Drift database for local chats, messages, atomic outbox entries, security alerts, check state, composer journal, local account, age profile, profile, status and stable recovery phrase (schema v6).
// SG:ENG-27 — SQLCipher key setup, WAL, forward-only migrations and integrity queries live in this database layer.
// SG:PRF-05 — outgoing messages and outbox rows are written in one transaction; acknowledgements remove both atomically.
// SG:PRF-06 — composer draft rows persist unsent text, reply target and attachment ids in the encrypted store.
// SG:ACC-01 — local account row keeps the signed-up account, device keys and tokens in SQLCipher.
// SG:ACC-21 — age profile row keeps the date of birth and age band on the device only.
// SG:STC-15 — date of birth and age settings are read back from the encrypted age profile row.
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'sg_database_key.dart';
import 'sg_database_migrations.dart';
import 'sg_database_tables.dart';

part 'sg_database.g.dart';

/// File name of the encrypted local database inside the app support directory.
const String sgDatabaseFileName = 'sargoshi.db';

/// Directory name that holds verified local snapshots used by the repair path.
const String sgSnapshotDirectoryName = 'backups';

/// SQLCipher key pragma for a raw 256-bit key. The value is a hex literal, so
/// no user input is interpolated into SQL.
String sgSqlCipherKeyPragma(SgDatabaseKey key) =>
    'PRAGMA key = "x\'${key.toSqlCipherKeyHex()}\'"';

/// Opens a SQLCipher connection with the device key and configures WAL and
/// strong durability before Drift touches the schema.
QueryExecutor sgOpenEncryptedExecutor(File file, SgDatabaseKey key) {
  final keyPragma = sgSqlCipherKeyPragma(key);
  return NativeDatabase.createInBackground(
    file,
    setup: (raw) {
      raw.execute(keyPragma);
      final cipher = raw.select('PRAGMA cipher_version');
      if (cipher.isEmpty ||
          (cipher.first.values.first as String? ?? '').isEmpty) {
        throw StateError('SQLCipher is not available in this build');
      }
      raw.execute('PRAGMA cipher_memory_security = ON');
      raw.execute('PRAGMA journal_mode = WAL');
      raw.execute('PRAGMA synchronous = FULL');
      raw.execute('PRAGMA foreign_keys = ON');
    },
  );
}

/// Encrypted local database.
@DriftDatabase(
  tables: <Type>[
    Chats,
    Messages,
    OutboxEntries,
    SecurityAlerts,
    DatabaseCheckStates,
    ComposerJournals,
    LocalAccounts,
    AgeProfiles,
    Profiles,
    Statuses,
    RecoveryKeys,
    Contacts,
  ],
)
class SgDatabase extends _$SgDatabase {
  SgDatabase(super.e);

  @override
  int get schemaVersion => sgDatabaseSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
    },
    onUpgrade: (migrator, from, to) async {
      checkSupportedMigration(from, to);
      if (from < 2) {
        for (final statement in sgMigrationV1ToV2Statements) {
          await customStatement(statement);
        }
      }
      if (from < 3) {
        for (final statement in sgMigrationV2ToV3Statements) {
          await customStatement(statement);
        }
      }
      if (from < 4) {
        for (final statement in sgMigrationV3ToV4Statements) {
          await customStatement(statement);
        }
      }
      if (from < 5) {
        for (final statement in sgMigrationV4ToV5Statements) {
          await customStatement(statement);
        }
      }
      if (from < 6) {
        for (final statement in sgMigrationV5ToV6Statements) {
          await customStatement(statement);
        }
      }
      if (from < 7) {
        for (final statement in sgMigrationV6ToV7Statements) {
          await customStatement(statement);
        }
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Writes one outgoing message and its outbox entry in a single transaction.
  /// A crash either keeps both rows or neither row.
  Future<void> writeOutgoingMessage({
    required String id,
    required String chatId,
    required Uint8List payload,
    required int nowMs,
  }) async {
    await transaction(() async {
      await into(chats).insert(
        ChatsCompanion.insert(
          id: chatId,
          createdAt: nowMs,
          updatedAt: nowMs,
        ),
        mode: InsertMode.insertOrIgnore,
      );
      await into(messages).insert(
        MessagesCompanion.insert(
          id: id,
          chatId: chatId,
          payload: payload,
          state: 'pending',
          createdAt: nowMs,
        ),
      );
      await into(outboxEntries).insert(
        OutboxEntriesCompanion.insert(
          messageId: id,
          chatId: chatId,
          payload: payload,
          nextAttemptAt: nowMs,
          createdAt: nowMs,
        ),
      );
      await (update(chats)..where((t) => t.id.equals(chatId))).write(
        ChatsCompanion(updatedAt: Value(nowMs)),
      );
    });
  }

  /// Marks a message sent and removes its outbox entry in one transaction.
  Future<void> acknowledgeOutgoingMessage(
    String messageId, {
    required int nowMs,
  }) async {
    await transaction(() async {
      final entry = await (select(
        outboxEntries,
      )..where((t) => t.messageId.equals(messageId))).getSingleOrNull();
      await (update(messages)..where((t) => t.id.equals(messageId))).write(
        const MessagesCompanion(state: Value('sent')),
      );
      await (delete(outboxEntries)..where((t) => t.messageId.equals(messageId))).go();
      if (entry != null) {
        await (update(chats)..where((t) => t.id.equals(entry.chatId))).write(
          ChatsCompanion(updatedAt: Value(nowMs)),
        );
      }
    });
  }

  /// Outbox entries that are due for a send attempt, oldest first.
  Future<List<OutboxEntry>> dueOutbox(int nowMs, {int limit = 100}) {
    return (select(outboxEntries)
          ..where((t) => t.nextAttemptAt.isSmallerOrEqualValue(nowMs))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)])
          ..limit(limit))
        .get();
  }

  /// All pending outbox entries ordered by chat and creation time for FIFO
  /// delivery.
  Future<List<OutboxEntry>> pendingOutbox() {
    return (select(outboxEntries)..orderBy([
          (t) => OrderingTerm.asc(t.chatId),
          (t) => OrderingTerm.asc(t.createdAt),
          (t) => OrderingTerm.asc(t.messageId),
        ]))
        .get();
  }

  /// Marks a message undelivered (permanent failure or 30-day expiry) and
  /// removes its outbox entry in one transaction.
  Future<void> failOutgoingMessage(
    String messageId, {
    required int nowMs,
  }) async {
    await transaction(() async {
      final entry = await (select(
        outboxEntries,
      )..where((t) => t.messageId.equals(messageId))).getSingleOrNull();
      await (update(messages)..where((t) => t.id.equals(messageId))).write(
        const MessagesCompanion(state: Value('failed')),
      );
      await (delete(outboxEntries)..where((t) => t.messageId.equals(messageId))).go();
      if (entry != null) {
        await (update(chats)..where((t) => t.id.equals(entry.chatId))).write(
          ChatsCompanion(updatedAt: Value(nowMs)),
        );
      }
    });
  }

  /// Records a failed send attempt and the next attempt time.
  Future<void> deferOutboxEntry(
    String messageId, {
    required int attempts,
    required int nextAttemptAt,
  }) {
    return (update(outboxEntries)..where((t) => t.messageId.equals(messageId)))
        .write(OutboxEntriesCompanion(attempts: Value(attempts), nextAttemptAt: Value(nextAttemptAt)));
  }

  /// Adds a security alert record (ALR-25 uses alert id `ALR-25`).
  Future<int> insertSecurityAlert({
    required String alertId,
    required String severity,
    required String titleKey,
    required String bodyKey,
    String? detailJson,
    required int createdAtMs,
  }) {
    return into(securityAlerts).insert(
      SecurityAlertsCompanion.insert(
        alertId: alertId,
        severity: severity,
        titleKey: titleKey,
        bodyKey: bodyKey,
        detailJson: Value(detailJson),
        createdAt: createdAtMs,
      ),
    );
  }

  /// Unacknowledged alerts, newest first.
  Future<List<SecurityAlert>> pendingSecurityAlerts() {
    return (select(securityAlerts)
          ..where((t) => t.acknowledgedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  /// All persisted alerts newest first for the Security centre.
  Future<List<SecurityAlert>> allSecurityAlerts() {
    return (select(securityAlerts)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  /// Acknowledges an alert so it no longer shows on open.
  Future<void> acknowledgeSecurityAlert(int id, {required int nowMs}) {
    return (update(securityAlerts)..where((t) => t.id.equals(id))).write(
      SecurityAlertsCompanion(acknowledgedAt: Value(nowMs)),
    );
  }

  /// Reads the single check-state row, or null before the first check.
  Future<DatabaseCheckState?> checkState() {
    return (select(databaseCheckStates)..where((t) => t.id.equals(1)))
        .getSingleOrNull();
  }

  /// Writes the single check-state row.
  Future<void> saveCheckState(DatabaseCheckStatesCompanion state) async {
    await into(databaseCheckStates).insertOnConflictUpdate(state);
  }

  /// One page of chats newest first for progressive chat-list hydration.
  /// SG:PRF-03
  Future<List<Chat>> chatsPage({required int limit, required int offset}) {
    return (select(chats)
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])
          ..limit(limit, offset: offset))
        .get();
  }

  /// Writes or replaces the composer journal row for one chat.
  /// SG:PRF-06
  Future<void> saveComposerDraft({
    required String chatId,
    required String text,
    required String? replyToId,
    required String attachmentsJson,
    required int nowMs,
  }) async {
    await into(composerJournals).insertOnConflictUpdate(
      ComposerJournalsCompanion.insert(
        chatId: chatId,
        body: text,
        replyToId: Value(replyToId),
        attachmentsJson: attachmentsJson,
        updatedAt: nowMs,
      ),
    );
  }

  /// Reads the saved composer draft for a chat, or null when none exists.
  /// SG:PRF-06
  Future<ComposerJournal?> composerDraft(String chatId) {
    return (select(composerJournals)..where((t) => t.chatId.equals(chatId)))
        .getSingleOrNull();
  }

  /// Removes the saved draft after it is sent or discarded.
  /// SG:PRF-06
  Future<void> clearComposerDraft(String chatId) async {
    await (delete(composerJournals)..where((t) => t.chatId.equals(chatId))).go();
  }

  /// Writes or replaces the single local account row after sign-up.
  /// SG:ACC-01
  Future<void> saveLocalAccount({
    required String username,
    required String displayName,
    required String accountId,
    required String deviceId,
    required Uint8List identitySecret,
    required Uint8List prekeySecrets,
    required String accessToken,
    required String refreshToken,
    required int nowMs,
  }) async {
    await into(localAccounts).insertOnConflictUpdate(
      LocalAccountsCompanion.insert(
        id: const Value(1),
        username: username,
        displayName: displayName,
        accountId: accountId,
        deviceId: deviceId,
        identitySecret: identitySecret,
        prekeySecrets: prekeySecrets,
        accessToken: accessToken,
        refreshToken: refreshToken,
        createdAtMs: nowMs,
      ),
    );
  }

  /// Writes or replaces the single stable recovery phrase row.
  /// SG:BKP-04 SG:ENG-32
  Future<void> saveRecoveryPhrase({
    required String phrase,
    required int nowMs,
  }) async {
    await into(recoveryKeys).insertOnConflictUpdate(
      RecoveryKeysCompanion.insert(
        id: const Value(1),
        phrase: phrase,
        createdAtMs: nowMs,
      ),
    );
  }

  /// Reads the stored recovery phrase, or null before first generation.
  /// SG:BKP-04
  Future<String?> recoveryPhrase() async {
    final row = await (select(
      recoveryKeys,
    )..where((t) => t.id.equals(1))).getSingleOrNull();
    return row?.phrase;
  }

  /// Reads the local account row, or null before sign-up.
  /// SG:ACC-01
  Future<LocalAccount?> localAccount() {
    return (select(localAccounts)..where((t) => t.id.equals(1))).getSingleOrNull();
  }

  /// Writes or replaces the single age profile row.
  /// SG:ACC-21 SG:STC-15
  Future<void> saveAgeProfile({
    required String dateOfBirth,
    required String ageBand,
    required String defaultsJson,
    required int setAtMs,
  }) async {
    await into(ageProfiles).insertOnConflictUpdate(
      AgeProfilesCompanion.insert(
        id: const Value(1),
        dateOfBirth: dateOfBirth,
        ageBand: ageBand,
        defaultsJson: defaultsJson,
        setAtMs: setAtMs,
      ),
    );
  }

  /// Reads the stored date of birth and age band, or null before the age gate.
  /// SG:STC-15
  Future<AgeProfile?> ageProfile() {
    return (select(ageProfiles)..where((t) => t.id.equals(1))).getSingleOrNull();
  }

  /// Writes or replaces the single profile row.
  /// SG:ACC-06 SG:ACC-22
  Future<void> saveProfile({
    required String displayName,
    required String bio,
    required String username,
    required Uint8List? photo,
    required String nameVisibility,
    required String photoVisibility,
    required String bioVisibility,
    required String accentId,
    required String bannerId,
    required String linksJson,
    required String? audioPath,
    required int? audioDurationMs,
    required String audioVisibility,
    required int updatedAtMs,
  }) async {
    await into(profiles).insertOnConflictUpdate(
      ProfilesCompanion.insert(
        id: const Value(1),
        displayName: displayName,
        bio: bio,
        username: username,
        photo: Value(photo),
        nameVisibility: nameVisibility,
        photoVisibility: photoVisibility,
        bioVisibility: bioVisibility,
        accentId: accentId,
        bannerId: bannerId,
        linksJson: linksJson,
        audioPath: Value(audioPath),
        audioDurationMs: Value(audioDurationMs),
        audioVisibility: audioVisibility,
        updatedAtMs: updatedAtMs,
      ),
    );
  }

  /// Reads the stored profile row, or null before the first save.
  /// SG:ACC-06
  Future<Profile?> profile() {
    return (select(profiles)..where((t) => t.id.equals(1))).getSingleOrNull();
  }

  /// Writes or replaces the single status row.
  /// SG:EXP-06 SG:STA-01
  Future<void> saveStatus({
    required String statusText,
    required String emoji,
    required int? endAtMs,
    required String audience,
    required String source,
    required String? presetId,
    required int setAtMs,
    required int updatedAtMs,
  }) async {
    await into(statuses).insertOnConflictUpdate(
      StatusesCompanion.insert(
        id: const Value(1),
        statusText: statusText,
        emoji: emoji,
        endAtMs: Value(endAtMs),
        audience: audience,
        source: source,
        presetId: Value(presetId),
        setAtMs: setAtMs,
        updatedAtMs: updatedAtMs,
      ),
    );
  }

  /// Reads the current status row, or null when none is set.
  /// SG:EXP-06
  Future<Statuse?> status() {
    return (select(statuses)..where((t) => t.id.equals(1))).getSingleOrNull();
  }

  /// Removes the current status row.
  /// SG:EXP-06
  Future<void> clearStatus() {
    return (delete(statuses)..where((t) => t.id.equals(1))).go();
  }

  /// Updates the local account username, cooldown and old-name reservation.
  /// SG:ACC-10
  Future<void> updateLocalAccountUsername({
    required String username,
    required int changedAtMs,
    required String reservedUsername,
    required int reservedUntilMs,
  }) async {
    await (update(localAccounts)..where((t) => t.id.equals(1))).write(
      LocalAccountsCompanion(
        username: Value(username),
        usernameChangedAtMs: Value(changedAtMs),
        reservedUsername: Value(reservedUsername),
        reservedUntilMs: Value(reservedUntilMs),
      ),
    );
  }

  /// Rows returned by `PRAGMA integrity_check`; `ok` is a single row with value `ok`.
  Future<bool> integrityCheckOk() async {
    final rows = await customSelect('PRAGMA integrity_check').get();
    if (rows.length != 1) return false;
    final values = rows.single.data.values;
    return values.length == 1 && values.first == 'ok';
  }

  /// Cipher build string from SQLCipher, used to prove encryption is active.
  Future<String> cipherVersion() async {
    final rows = await customSelect('PRAGMA cipher_version').get();
    if (rows.isEmpty) return '';
    return rows.first.data.values.first?.toString() ?? '';
  }

  /// Counts for the repair "what changed" summary.
  Future<SgDatabaseCounts> rowCounts() async {
    final chatRows = await customSelect('SELECT COUNT(*) AS c FROM chats').get();
    final messageRows = await customSelect(
      'SELECT COUNT(*) AS c FROM messages',
    ).get();
    final outboxRows = await customSelect(
      'SELECT COUNT(*) AS c FROM outbox_entries',
    ).get();
    return SgDatabaseCounts(
      chats: _countOf(chatRows),
      messages: _countOf(messageRows),
      outbox: _countOf(outboxRows),
    );
  }

  /// Table and column names currently present in the SQLite schema.
  Future<Map<String, Set<String>>> schemaColumns() async {
    final tables = await customSelect(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
    ).get();
    final result = <String, Set<String>>{};
    for (final table in tables) {
      final name = table.data.values.first.toString();
      final escaped = name.replaceAll('"', '""');
      final columns = await customSelect('PRAGMA table_info("$escaped")').get();
      result[name] = columns
          .map((row) => row.data['name'].toString())
          .toSet();
    }
    return result;
  }
  /// Lists saved contacts ordered by username. SG:ACC-02
  Future<List<Contact>> listContacts() =>
      (select(contacts)..orderBy(<OrderingTerm Function($ContactsTable)>[
            (table) => OrderingTerm.asc(table.username),
          ]))
          .get();

  /// Adds or replaces one saved contact. SG:ACC-02
  Future<void> upsertContact({
    required String username,
    required String displayName,
    required String source,
    required int nowMs,
  }) async {
    await into(contacts).insertOnConflictUpdate(
      ContactsCompanion.insert(
        username: username,
        displayName: displayName,
        source: source,
        addedAtMs: nowMs,
      ),
    );
  }

  /// Removes one saved contact. SG:ACC-02
  Future<void> removeContact(String username) async {
    await (delete(contacts)..where((table) => table.username.equals(username))).go();
  }
}

int _countOf(List<QueryRow> rows) {
  if (rows.isEmpty) return 0;
  final value = rows.first.data.values.first;
  return value is int ? value : int.tryParse(value.toString()) ?? 0;
}

class SgDatabaseCounts {
  const SgDatabaseCounts({
    required this.chats,
    required this.messages,
    required this.outbox,
  });

  final int chats;
  final int messages;
  final int outbox;

  Map<String, Object> toJson() => <String, Object>{
    'chats': chats,
    'messages': messages,
    'outbox': outbox,
  };
}

/// Raw encrypted connection helper for integrity checks and snapshots. The
/// caller must dispose the returned handle.
sqlite.Database sgOpenRawEncrypted(File file, SgDatabaseKey key) {
  final db = sqlite.sqlite3.open(file.path);
  db.execute(sgSqlCipherKeyPragma(key));
  return db;
}
