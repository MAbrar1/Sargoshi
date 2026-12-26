// @summary Multi-account store ACC-08: lists local accounts, switches the active account in SQLCipher and wipes all local account data for ACC-16.
// SG:ACC-08 — account switcher loads every local account, keeps per-account colour rings and lock settings, and switches the active row.
// SG:ACC-16 — clearForWipe erases chats, keys, contacts and account rows in one transaction.
// SG:SCR-019 — account switcher data source.
import 'sg_database_runtime.dart';
import 'sg_identity_revision.dart';
import 'sg_identity_store.dart';

abstract interface class SgAccountsStore {
  Future<List<SgLocalIdentity>> loadAccounts();

  Future<void> switchAccount(String accountId);

  Future<void> updateActiveLockSettings({
    required String lockMode,
    required String lockAfter,
  });

  Future<void> clearForWipe();
}

class RuntimeSgAccountsStore implements SgAccountsStore {
  RuntimeSgAccountsStore(this.runtime);

  final SgDatabaseRuntime runtime;

  @override
  Future<List<SgLocalIdentity>> loadAccounts() async {
    final db = await runtime.database();
    final rows = await db.listLocalAccounts();
    return <SgLocalIdentity>[
      for (final row in rows) SgLocalIdentity.fromAccountRow(row),
    ];
  }

  @override
  Future<void> switchAccount(String accountId) async {
    final db = await runtime.database();
    final rows = await db.listLocalAccounts();
    for (final row in rows) {
      if (row.accountId == accountId) {
        await db.setActiveLocalAccount(row.id);
        sgBumpIdentityRevision();
        return;
      }
    }
    throw StateError('Unknown local account');
  }

  @override
  Future<void> updateActiveLockSettings({
    required String lockMode,
    required String lockAfter,
  }) async {
    final db = await runtime.database();
    await db.updateActiveAccountLockSettings(
      lockMode: lockMode,
      lockAfter: lockAfter,
    );
  }

  @override
  Future<void> clearForWipe() async {
    final db = await runtime.database();
    await db.wipeLocalData();
    sgBumpIdentityRevision();
  }
}
