// @summary Encrypted local identity persistence: account, profile, status and username change rows in SQLCipher.
// SG:ACC-06 — reads and writes the encrypted profile row with visibility, photo and fields.
// SG:ACC-10 — updates the local account username, cooldown and reserved old username.
// SG:ACC-22 — persists profile card banner, links and audio pronunciation.
// SG:EXP-06 — reads, writes and clears the current status row.
// SG:ACC-08 — account identity carries the per-account colour ring, lock settings and active flag.
import 'dart:typed_data';

import 'sg_database.dart' show LocalAccount;
import 'sg_database_runtime.dart';
import 'sg_identity_revision.dart';
import 'sg_profile_models.dart';

/// Local account identity used by the profile, username, status and card screens.
class SgLocalIdentity {
  const SgLocalIdentity({
    required this.username,
    required this.displayName,
    required this.accountId,
    required this.deviceId,
    required this.accessToken,
    required this.refreshToken,
    this.usernameChangedAtMs,
    this.reservedUsername,
    this.reservedUntilMs,
    this.identitySecret,
    this.colorRing = 'dawn',
    this.lockMode = 'off',
    this.lockAfter = '1m',
    this.isActive = true,
  });

  /// Builds the identity view from one encrypted local account row. SG:ACC-08
  factory SgLocalIdentity.fromAccountRow(LocalAccount row) => SgLocalIdentity(
    username: row.username,
    displayName: row.displayName,
    accountId: row.accountId,
    deviceId: row.deviceId,
    accessToken: row.accessToken,
    refreshToken: row.refreshToken,
    usernameChangedAtMs: row.usernameChangedAtMs,
    reservedUsername: row.reservedUsername,
    reservedUntilMs: row.reservedUntilMs,
    identitySecret: Uint8List.fromList(row.identitySecret),
    colorRing: row.colorRing,
    lockMode: row.lockMode,
    lockAfter: row.lockAfter,
    isActive: row.active,
  );

  final String username;
  final String displayName;
  final String accountId;
  final String deviceId;
  final String accessToken;
  final String refreshToken;
  final int? usernameChangedAtMs;
  final String? reservedUsername;
  final int? reservedUntilMs;
  final Uint8List? identitySecret;
  final String colorRing;
  final String lockMode;
  final String lockAfter;
  final bool isActive;

  @override
  String toString() => 'SgLocalIdentity($username)';
}

/// Encrypted identity storage used by the profile feature.
abstract interface class SgIdentityStore {
  Future<SgLocalIdentity?> loadAccount();
  Future<SgProfile?> loadProfile();
  Future<void> saveProfile(SgProfile profile);
  Future<SgStatus?> loadStatus();
  Future<void> saveStatus(SgStatus status);
  Future<void> clearStatus();
  Future<void> applyUsernameChange({
    required String username,
    required int changedAtMs,
    required String reservedUsername,
    required int reservedUntilMs,
  });
}

class RuntimeSgIdentityStore implements SgIdentityStore {
  RuntimeSgIdentityStore(this.runtime);

  final SgDatabaseRuntime runtime;

  @override
  Future<SgLocalIdentity?> loadAccount() async {
    final db = await runtime.database();
    final row = await db.localAccount();
    if (row == null) return null;
    return SgLocalIdentity.fromAccountRow(row);
  }

  @override
  Future<SgProfile?> loadProfile() async {
    final db = await runtime.database();
    final row = await db.profile();
    if (row == null) return null;
    final photo = row.photo;
    return SgProfile(
      displayName: row.displayName,
      bio: row.bio,
      username: row.username,
      photo: photo == null ? null : Uint8List.fromList(photo),
      nameVisibility: _visibility(row.nameVisibility),
      photoVisibility: _visibility(row.photoVisibility),
      bioVisibility: _visibility(row.bioVisibility),
      accentId: row.accentId,
      bannerId: row.bannerId,
      links: sgDecodeProfileLinks(row.linksJson),
      audioPath: row.audioPath,
      audioDurationMs: row.audioDurationMs,
      audioVisibility: _visibility(row.audioVisibility),
      updatedAtMs: row.updatedAtMs,
    );
  }

  @override
  Future<void> saveProfile(SgProfile profile) async {
    final db = await runtime.database();
    await db.saveProfile(
      displayName: profile.displayName,
      bio: profile.bio,
      username: profile.username,
      photo: profile.photo == null ? null : Uint8List.fromList(profile.photo!),
      nameVisibility: profile.nameVisibility.wire,
      photoVisibility: profile.photoVisibility.wire,
      bioVisibility: profile.bioVisibility.wire,
      accentId: profile.accentId,
      bannerId: profile.bannerId,
      linksJson: sgEncodeProfileLinks(profile.links),
      audioPath: profile.audioPath,
      audioDurationMs: profile.audioDurationMs,
      audioVisibility: profile.audioVisibility.wire,
      updatedAtMs: profile.updatedAtMs,
    );
    sgBumpIdentityRevision();
  }

  @override
  Future<SgStatus?> loadStatus() async {
    final db = await runtime.database();
    final row = await db.status();
    if (row == null) return null;
    return SgStatus(
      text: row.statusText,
      emoji: row.emoji,
      endAtMs: row.endAtMs,
      audience: SgStatusAudience.fromWire(row.audience),
      audienceListIds: await db.statusAudienceListIds(),
      source: SgStatusSource.fromWire(row.source),
      presetId: row.presetId,
      setAtMs: row.setAtMs,
      updatedAtMs: row.updatedAtMs,
    );
  }

  @override
  Future<void> saveStatus(SgStatus status) async {
    final db = await runtime.database();
    await db.saveStatus(
      statusText: status.text,
      emoji: status.emoji,
      endAtMs: status.endAtMs,
      audience: status.audience.wire,
      source: status.source.wire,
      presetId: status.presetId,
      setAtMs: status.setAtMs,
      updatedAtMs: status.updatedAtMs,
    );
    await db.setStatusAudienceLists(
      status.audienceListIds,
      nowMs: status.updatedAtMs,
    );
    sgBumpIdentityRevision();
  }

  @override
  Future<void> clearStatus() async {
    final db = await runtime.database();
    await db.clearStatus();
    sgBumpIdentityRevision();
  }

  @override
  Future<void> applyUsernameChange({
    required String username,
    required int changedAtMs,
    required String reservedUsername,
    required int reservedUntilMs,
  }) async {
    final db = await runtime.database();
    await db.updateLocalAccountUsername(
      username: username,
      changedAtMs: changedAtMs,
      reservedUsername: reservedUsername,
      reservedUntilMs: reservedUntilMs,
    );
    sgBumpIdentityRevision();
  }

  SgVisibility _visibility(String value) {
    try {
      return SgVisibility.fromWire(value);
    } on FormatException {
      return SgVisibility.contacts;
    }
  }
}
