// @summary Local sign-up persistence: stores the signed-up account, device keys and age profile in the encrypted database and reads them back for the age settings view.
// SG:ACC-01 — account row keeps the username, device ids, keys and tokens inside SQLCipher.
// SG:ACC-21 — age profile row keeps date of birth and age band on the device only.
// SG:STC-15 — reads the date of birth and age settings back from the encrypted row.
import 'dart:typed_data';

import 'sg_database_runtime.dart';
import 'sg_identity_revision.dart';
import 'sg_signup_models.dart';

/// Encrypted local storage used by the sign-up flow.
abstract interface class SgSignupStore {
  Future<void> saveAccount(SgSignupAccount account, {required int nowMs});
  Future<SgSignupAccount?> loadAccount();
  Future<void> saveAgeProfile(SgAgeProfile profile);
  Future<SgAgeProfile?> loadAgeProfile();
}

class RuntimeSgSignupStore implements SgSignupStore {
  RuntimeSgSignupStore(
    this.runtime, {
    int Function()? clockMs,
  }) : _clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final SgDatabaseRuntime runtime;
  final int Function() _clockMs;

  @override
  Future<void> saveAccount(SgSignupAccount account, {required int nowMs}) async {
    final db = await runtime.database();
    await db.saveLocalAccount(
      username: account.username,
      displayName: account.displayName,
      accountId: account.accountId,
      deviceId: account.deviceId,
      identitySecret: Uint8List.fromList(account.identitySecret),
      prekeySecrets: Uint8List.fromList(account.prekeySecrets),
      accessToken: account.accessToken,
      refreshToken: account.refreshToken,
      nowMs: nowMs,
    );
    sgBumpIdentityRevision();
  }

  @override
  Future<SgSignupAccount?> loadAccount() async {
    final db = await runtime.database();
    final row = await db.localAccount();
    if (row == null) return null;
    return SgSignupAccount(
      username: row.username,
      displayName: row.displayName,
      accountId: row.accountId,
      deviceId: row.deviceId,
      identitySecret: Uint8List.fromList(row.identitySecret),
      prekeySecrets: Uint8List.fromList(row.prekeySecrets),
      accessToken: row.accessToken,
      refreshToken: row.refreshToken,
    );
  }

  @override
  Future<void> saveAgeProfile(SgAgeProfile profile) async {
    final db = await runtime.database();
    await db.saveAgeProfile(
      dateOfBirth: profile.dateOfBirth,
      ageBand: profile.ageBand.wire,
      defaultsJson: profile.defaultsJson,
      setAtMs: profile.setAtMs,
    );
  }

  @override
  Future<SgAgeProfile?> loadAgeProfile() async {
    final db = await runtime.database();
    final row = await db.ageProfile();
    if (row == null) return null;
    return SgAgeProfile.fromRow(
      dateOfBirth: row.dateOfBirth,
      ageBand: row.ageBand,
      defaultsJson: row.defaultsJson,
      setAtMs: row.setAtMs,
    );
  }

  int nowMs() => _clockMs();
}
