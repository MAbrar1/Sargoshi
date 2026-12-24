// @summary Database integrity checks, verified encrypted snapshots, repair from the latest backup, ALR-25 alert records and backup checks.
// SG:ENG-27 — integrity check, verified snapshot creation and repair path for the encrypted local database.
// SG:PRF-05 — daily integrity check, automatic repair from the latest valid snapshot, and forward-only rebuild when no snapshot is valid.
// SG:ALR-25 — repairs and failed checks record a Warning alert with a "what changed" detail for the next-open sheet and Security centre.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../platform/sg_database_key.dart';
import 'sg_database.dart';
import 'sg_database_check_setting.dart';

/// Files matching this pattern are local snapshots created by `VACUUM INTO`.
final RegExp sgSnapshotFilePattern = RegExp(r'^snapshot_(\d+)\.db$');

const String _sqliteOk = 'ok';

/// Snapshot retention count; older snapshots are pruned after a new one is verified.
const int sgSnapshotRetention = 3;

/// Daily check interval in milliseconds.
const int sgDailyCheckIntervalMs = 24 * 60 * 60 * 1000;

/// Result of one integrity check.
class SgIntegrityCheck {
  const SgIntegrityCheck({
    required this.ok,
    required this.checkedAtMs,
    required this.detail,
  });

  final bool ok;
  final int checkedAtMs;

  /// Short machine-readable detail such as `ok`, `corrupt`, or `missing`.
  final String detail;
}

/// Where a repaired database came from.
enum SgRepairSource { none, backup, rebuild }

extension SgRepairSourceWire on SgRepairSource {
  String get wireValue => name;

  static SgRepairSource fromWire(String? value) {
    for (final source in SgRepairSource.values) {
      if (source.name == value) return source;
    }
    return SgRepairSource.none;
  }
}

/// Steps shown by the `/repair` progress screen.
enum SgRepairStep {
  detect,
  findBackup,
  verifyBackup,
  restoreBackup,
  rebuild,
  verify,
  record,
  done,
}

/// Progress emitted while a repair runs, with a value between 0 and 1.
class SgRepairProgress {
  const SgRepairProgress({required this.step, required this.fraction});

  final SgRepairStep step;
  final double fraction;
}

/// What changed during a repair, stored in the ALR-25 alert detail.
class SgRepairDetail {
  const SgRepairDetail({
    required this.source,
    required this.completedAtMs,
    required this.chats,
    required this.messages,
    required this.outbox,
    this.snapshotAtMs,
    this.quarantinedFileName,
  });

  final SgRepairSource source;
  final int completedAtMs;
  final int chats;
  final int messages;
  final int outbox;
  final int? snapshotAtMs;
  final String? quarantinedFileName;

  Map<String, Object?> toJson() => <String, Object?>{
    'source': source.name,
    'completedAtMs': completedAtMs,
    'chats': chats,
    'messages': messages,
    'outbox': outbox,
    'snapshotAtMs': snapshotAtMs,
    'quarantinedFileName': quarantinedFileName,
  };

  /// Parses alert detail JSON. Malformed or hostile JSON returns null instead of throwing.
  static SgRepairDetail? tryParse(String? raw) {
    if (raw == null || raw.isEmpty || raw.length > 4096) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final source = decoded['source'];
      final completed = decoded['completedAtMs'];
      final chats = decoded['chats'];
      final messages = decoded['messages'];
      final outbox = decoded['outbox'];
      final snapshotAt = decoded['snapshotAtMs'];
      final quarantine = decoded['quarantinedFileName'];
      if (source is! String || completed is! int) return null;
      if (chats is! int || messages is! int || outbox is! int) return null;
      if (chats < 0 || messages < 0 || outbox < 0) return null;
      if (snapshotAt != null && snapshotAt is! int) return null;
      if (quarantine != null && (quarantine is! String || quarantine.length > 128)) {
        return null;
      }
      return SgRepairDetail(
        source: SgRepairSourceWire.fromWire(source),
        completedAtMs: completed,
        chats: chats,
        messages: messages,
        outbox: outbox,
        snapshotAtMs: snapshotAt as int?,
        quarantinedFileName: quarantine as String?,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}

/// Report returned after a repair completes.
class SgRepairReport {
  const SgRepairReport({
    required this.source,
    required this.detail,
    required this.summary,
  });

  final SgRepairSource source;
  final SgRepairDetail detail;

  /// Machine-readable summary such as `repaired_from_backup` or `rebuilt_empty`.
  final String summary;

  bool get recoveredFromBackup => source == SgRepairSource.backup;
}

/// Result of the "Run backup check" action.
class SgBackupCheckResult {
  const SgBackupCheckResult({
    required this.ok,
    required this.detail,
    required this.checkedAtMs,
    this.snapshotAtMs,
  });

  final bool ok;
  final String detail;
  final int checkedAtMs;
  final int? snapshotAtMs;
}

/// Alert record surfaced by the next-open sheet and Security centre.
class SgDatabaseAlert {
  const SgDatabaseAlert({
    required this.id,
    required this.alertId,
    required this.severity,
    required this.titleKey,
    required this.bodyKey,
    required this.createdAtMs,
    this.detail,
  });

  final int id;
  final String alertId;
  final String severity;
  final String titleKey;
  final String bodyKey;
  final int createdAtMs;
  final SgRepairDetail? detail;

  static SgDatabaseAlert fromRow(SecurityAlert row) => SgDatabaseAlert(
    id: row.id,
    alertId: row.alertId,
    severity: row.severity,
    titleKey: row.titleKey,
    bodyKey: row.bodyKey,
    createdAtMs: row.createdAt,
    detail: SgRepairDetail.tryParse(row.detailJson),
  );
}

/// Encrypted database health operations. File-level work uses raw SQLCipher
/// connections so a failed integrity check can still repair the file.
class SgDatabaseHealthService {
  SgDatabaseHealthService({
    required this.databaseFile,
    required this.snapshotDirectory,
    required this.key,
    int Function()? clockMs,
    this.snapshotRetention = sgSnapshotRetention,
    this.dailyIntervalMs = sgDailyCheckIntervalMs,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final File databaseFile;
  final Directory snapshotDirectory;
  final SgDatabaseKey key;
  final int Function() clockMs;
  final int snapshotRetention;
  final int dailyIntervalMs;

  /// Runs `PRAGMA integrity_check` on a database or snapshot file.
  SgIntegrityCheck checkFile(File file) {
    final now = clockMs();
    if (!file.existsSync()) {
      return SgIntegrityCheck(ok: false, checkedAtMs: now, detail: 'missing');
    }
    sqlite.Database? db;
    try {
      db = sgOpenRawEncrypted(file, key);
      final rows = db.select('PRAGMA integrity_check');
      final ok =
          rows.length == 1 &&
          rows.first.values.length == 1 &&
          rows.first.values.first == _sqliteOk;
      return SgIntegrityCheck(
        ok: ok,
        checkedAtMs: now,
        detail: ok ? _sqliteOk : 'corrupt',
      );
    } on sqlite.SqliteException {
      return SgIntegrityCheck(ok: false, checkedAtMs: now, detail: 'corrupt');
    } on StateError {
      return SgIntegrityCheck(ok: false, checkedAtMs: now, detail: 'corrupt');
    } finally {
      db?.close();
    }
  }

  /// Opens the Drift database on the encrypted file.
  Future<SgDatabase> openDatabase() async {
    final db = SgDatabase(sgOpenEncryptedExecutor(databaseFile, key));
    final cipher = await db.cipherVersion();
    if (cipher.isEmpty) {
      await db.close();
      throw StateError('SQLCipher is not active for the local database');
    }
    return db;
  }

  /// Lists snapshot files newest first.
  List<File> snapshotsNewestFirst() {
    if (!snapshotDirectory.existsSync()) return <File>[];
    final entries = <(int, File)>[];
    for (final entity in snapshotDirectory.listSync()) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      final match = sgSnapshotFilePattern.firstMatch(name);
      if (match == null) continue;
      final stamp = int.tryParse(match.group(1)!);
      if (stamp != null) entries.add((stamp, entity));
    }
    entries.sort((a, b) => b.$1.compareTo(a.$1));
    return entries.map((entry) => entry.$2).toList(growable: false);
  }

  /// Creates and verifies a new encrypted snapshot with `VACUUM INTO`. Returns
  /// the snapshot file, or null when the main database is not healthy.
  Future<File?> createSnapshot() async {
    final check = checkFile(databaseFile);
    if (!check.ok) return null;
    await snapshotDirectory.create(recursive: true);
    var now = clockMs();
    var target = File(
      '${snapshotDirectory.path}${Platform.pathSeparator}snapshot_$now.db',
    );
    while (target.existsSync()) {
      now++;
      target = File(
        '${snapshotDirectory.path}${Platform.pathSeparator}snapshot_$now.db',
      );
    }
    final escaped = target.path.replaceAll("'", "''");
    sqlite.Database? db;
    try {
      db = sgOpenRawEncrypted(databaseFile, key);
      db.execute("VACUUM INTO '$escaped'");
    } finally {
      db?.close();
    }
    final snapshotCheck = checkFile(target);
    if (!snapshotCheck.ok) {
      if (target.existsSync()) target.deleteSync();
      return null;
    }
    await _pruneSnapshots(keep: target);
    return target;
  }

  Future<void> _pruneSnapshots({required File keep}) async {
    final snapshots = snapshotsNewestFirst();
    var kept = 0;
    for (final snapshot in snapshots) {
      if (snapshot.path == keep.path || kept < snapshotRetention - 1) {
        kept++;
        continue;
      }
      try {
        snapshot.deleteSync();
      } on FileSystemException {
        // A snapshot that cannot be pruned stays harmless on disk.
      }
    }
  }

  /// Restores the newest valid snapshot, or rebuilds an empty database when no
  /// snapshot passes verification. Emits progress for the `/repair` screen.
  Future<SgRepairReport> repairFromLatestBackup({
    void Function(SgRepairProgress progress)? onProgress,
  }) async {
    void emit(SgRepairStep step, double fraction) =>
        onProgress?.call(SgRepairProgress(step: step, fraction: fraction));

    emit(SgRepairStep.detect, 0.05);
    final quarantined = await _quarantineDatabase();
    emit(SgRepairStep.findBackup, 0.15);
    final snapshots = snapshotsNewestFirst();
    for (var index = 0; index < snapshots.length; index++) {
      final snapshot = snapshots[index];
      final fraction = snapshots.isEmpty
          ? 0.3
          : 0.2 + (0.3 * (index + 1) / snapshots.length);
      emit(SgRepairStep.verifyBackup, fraction);
      final check = checkFile(snapshot);
      if (!check.ok) continue;
      emit(SgRepairStep.restoreBackup, 0.6);
      final restored = await _restoreSnapshot(snapshot);
      if (!restored) continue;
      emit(SgRepairStep.verify, 0.8);
      if (!checkFile(databaseFile).ok) continue;
      final stamp = sgSnapshotFilePattern.firstMatch(
        snapshot.uri.pathSegments.last,
      );
      final snapshotAtMs = stamp == null ? null : int.tryParse(stamp.group(1)!);
      final db = await openDatabase();
      try {
        final counts = await db.rowCounts();
        final now = clockMs();
        final detail = SgRepairDetail(
          source: SgRepairSource.backup,
          completedAtMs: now,
          chats: counts.chats,
          messages: counts.messages,
          outbox: counts.outbox,
          snapshotAtMs: snapshotAtMs,
          quarantinedFileName: quarantined,
        );
        emit(SgRepairStep.done, 1.0);
        return SgRepairReport(
          source: SgRepairSource.backup,
          detail: detail,
          summary: 'repaired_from_backup',
        );
      } finally {
        await db.close();
      }
    }
    emit(SgRepairStep.rebuild, 0.7);
    final db = await openDatabase();
    try {
      final counts = await db.rowCounts();
      final now = clockMs();
      final detail = SgRepairDetail(
        source: SgRepairSource.rebuild,
        completedAtMs: now,
        chats: counts.chats,
        messages: counts.messages,
        outbox: counts.outbox,
        quarantinedFileName: quarantined,
      );
      emit(SgRepairStep.done, 1.0);
      return SgRepairReport(
        source: SgRepairSource.rebuild,
        detail: detail,
        summary: 'rebuilt_empty',
      );
    } finally {
      await db.close();
    }
  }

  Future<String?> _quarantineDatabase() async {
    _deleteSidecars();
    if (!databaseFile.existsSync()) return null;
    final stamp = clockMs();
    final target = File('${databaseFile.path}.corrupt-$stamp');
    try {
      await databaseFile.rename(target.path);
      return target.uri.pathSegments.last;
    } on FileSystemException {
      return null;
    }
  }

  Future<bool> _restoreSnapshot(File snapshot) async {
    _deleteSidecars();
    final staging = File('${databaseFile.path}.restore');
    try {
      await snapshot.copy(staging.path);
      if (databaseFile.existsSync()) await databaseFile.delete();
      await staging.rename(databaseFile.path);
      return true;
    } on FileSystemException {
      if (staging.existsSync()) {
        try {
          staging.deleteSync();
        } on FileSystemException {
          // Best effort cleanup; the next repair retries.
        }
      }
      return false;
    }
  }

  void _deleteSidecars() {
    for (final suffix in <String>['-wal', '-shm']) {
      final sidecar = File('${databaseFile.path}$suffix');
      if (sidecar.existsSync()) {
        try {
          sidecar.deleteSync();
        } on FileSystemException {
          // Sidecars are removed by SQLite on next open when possible.
        }
      }
    }
  }

  /// Writes the ALR-25 alert and repair state after a repair.
  Future<void> recordRepair(SgDatabase db, SgRepairReport report) async {
    final now = report.detail.completedAtMs;
    final previous = await db.checkState();
    await db.insertSecurityAlert(
      alertId: 'ALR-25',
      severity: 'warning',
      titleKey: 'alr25Title',
      bodyKey: 'alr25Body',
      detailJson: jsonEncode(report.detail.toJson()),
      createdAtMs: now,
    );
    await db.saveCheckState(
      DatabaseCheckStatesCompanion(
        id: const Value(1),
        mode: Value(previous?.mode ?? SgDatabaseCheckSetting.defaultMode.wireValue),
        lastCheckAt: Value(now),
        lastResult: Value(report.summary),
        lastRepairAt: Value(now),
        lastRepairSource: Value(report.source.name),
        lastRepairSummary: Value(report.summary),
        lastSnapshotAt: Value(previous?.lastSnapshotAt),
      ),
    );
  }

  /// Records a successful check and snapshot timestamp in the state row.
  Future<void> recordCheckOk(
    SgDatabase db, {
    required SgDatabaseCheckMode mode,
    required int checkedAtMs,
    int? snapshotAtMs,
  }) async {
    final previous = await db.checkState();
    await db.saveCheckState(
      DatabaseCheckStatesCompanion(
        id: const Value(1),
        mode: Value(mode.wireValue),
        lastCheckAt: Value(checkedAtMs),
        lastResult: const Value(_sqliteOk),
        lastRepairAt: Value(previous?.lastRepairAt),
        lastRepairSource: Value(previous?.lastRepairSource),
        lastRepairSummary: Value(previous?.lastRepairSummary),
        lastSnapshotAt: Value(snapshotAtMs ?? previous?.lastSnapshotAt),
      ),
    );
  }

  /// True when the daily mode should run an integrity check now.
  Future<bool> isDailyCheckDue(SgDatabase db) async {
    final state = await db.checkState();
    if (state?.lastCheckAt == null) return true;
    return clockMs() - state!.lastCheckAt! >= dailyIntervalMs;
  }

  /// "Run backup check" action: verifies the newest snapshot; when no valid
  /// snapshot exists and the main database is healthy, creates a fresh one.
  Future<SgBackupCheckResult> runBackupCheck() async {
    final now = clockMs();
    for (final snapshot in snapshotsNewestFirst()) {
      final check = checkFile(snapshot);
      if (check.ok) {
        final stamp = sgSnapshotFilePattern.firstMatch(
          snapshot.uri.pathSegments.last,
        );
        return SgBackupCheckResult(
          ok: true,
          detail: 'snapshot_ok',
          checkedAtMs: now,
          snapshotAtMs: stamp == null ? null : int.tryParse(stamp.group(1)!),
        );
      }
    }
    final fresh = await createSnapshot();
    if (fresh != null) {
      final stamp = sgSnapshotFilePattern.firstMatch(
        fresh.uri.pathSegments.last,
      );
      return SgBackupCheckResult(
        ok: true,
        detail: 'snapshot_created',
        checkedAtMs: now,
        snapshotAtMs: stamp == null ? null : int.tryParse(stamp.group(1)!),
      );
    }
    return SgBackupCheckResult(
      ok: false,
      detail: 'no_valid_snapshot',
      checkedAtMs: now,
    );
  }
}
