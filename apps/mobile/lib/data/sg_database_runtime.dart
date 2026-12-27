// @summary Runtime owner for the encrypted local database: key custody, startup integrity check, repair progress, ALR-25 sheet state and backup checks.
// SG:ENG-27 — owns the SQLCipher key, the Drift database and the repair flow; zeroizes the key on dispose.
// SG:PRF-05 — runs the daily check, repairs from the latest backup with progress, and keeps the outbox atomic through the database layer.
// SG:ALR-25 — exposes the pending Warning alert for the next-open sheet and Security centre.
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:drift/drift.dart' show Value;

import '../platform/sg_database_key.dart';
import 'sg_database.dart';
import 'sg_database_check_setting.dart';
import 'sg_database_health.dart';
import 'sg_database_key_rotation.dart';
import 'sg_identity_revision.dart';

/// Phase of the database health runtime for the `/repair` screen.
enum SgRepairPhase { idle, checking, healthy, repairing, repaired, failed }

/// UI state for the database repair progress screen.
class SgRepairState {
  const SgRepairState({
    required this.phase,
    this.progress = 0,
    this.step = SgRepairStep.detect,
    this.report,
    this.detail = 'idle',
  });

  const SgRepairState.idle() : this(phase: SgRepairPhase.idle);
  const SgRepairState.checking()
    : this(
        phase: SgRepairPhase.checking,
        progress: 0.02,
        detail: 'checking',
      );
  const SgRepairState.healthy()
    : this(phase: SgRepairPhase.healthy, progress: 1.0, detail: 'ok');
  const SgRepairState.failed()
    : this(phase: SgRepairPhase.failed, progress: 0, detail: 'failed');

  const SgRepairState.repairing({
    required double progress,
    required SgRepairStep step,
  }) : this(
         phase: SgRepairPhase.repairing,
         progress: progress,
         step: step,
         detail: 'repairing',
       );

  SgRepairState.repaired({required SgRepairReport report})
    : this(
        phase: SgRepairPhase.repaired,
        progress: 1.0,
        step: SgRepairStep.done,
        report: report,
        detail: report.summary,
      );

  final SgRepairPhase phase;
  final double progress;
  final SgRepairStep step;
  final SgRepairReport? report;
  final String detail;

  bool get isRepairing => phase == SgRepairPhase.repairing;
  bool get isRepaired => phase == SgRepairPhase.repaired;
}

/// Owns the local encrypted database for one app run.
class SgDatabaseRuntime {
  SgDatabaseRuntime({
    required this.supportDirectory,
    required this.keyStore,
    this.mode = SgDatabaseCheckSetting.defaultMode,
    int Function()? clockMs,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final Directory supportDirectory;
  final SgDatabaseKeyStore keyStore;
  final int Function() clockMs;
  SgDatabaseCheckMode mode;

  final ValueNotifier<SgRepairState> repairState =
      ValueNotifier<SgRepairState>(const SgRepairState.idle());
  final ValueNotifier<SgDatabaseAlert?> pendingAlert =
      ValueNotifier<SgDatabaseAlert?>(null);

  File get databaseFile =>
      File('${supportDirectory.path}${Platform.pathSeparator}$sgDatabaseFileName');

  Directory get snapshotDirectory => Directory(
    '${supportDirectory.path}${Platform.pathSeparator}$sgSnapshotDirectoryName',
  );

  SgDatabaseKey? _key;
  SgDatabase? _db;
  SgDatabaseHealthService? _health;
  Future<void>? _startFuture;
  bool _disposed = false;

  bool get isStarted => _db != null;

  /// Opens the database, checks it, repairs when needed and records ALR-25.
  Future<void> start() {
    final existing = _startFuture;
    if (existing != null) return existing;
    final future = _start().then<void>(
      (_) => sgBumpIdentityRevision(),
      onError: (_) => sgBumpIdentityRevision(),
    );
    _startFuture = future;
    return future;
  }

  Future<void> _start() async {
    if (_disposed) throw StateError('Database runtime is disposed');
    repairState.value = const SgRepairState.checking();
    try {
      await supportDirectory.create(recursive: true);
      final key = await keyStore.loadOrCreateKey();
      _key = key;
      final health = SgDatabaseHealthService(
        databaseFile: databaseFile,
        snapshotDirectory: snapshotDirectory,
        key: key,
        clockMs: clockMs,
      );
      _health = health;
      final existed = databaseFile.existsSync();
      SgRepairReport? report;
      if (existed && !health.checkFile(databaseFile).ok) {
        report = await _repairWithProgress(health);
      }
      var db = await health.openDatabase();
      if (report != null) {
        await health.recordRepair(db, report);
      } else {
        final due =
            mode == SgDatabaseCheckMode.daily &&
            await health.isDailyCheckDue(db);
        if (!existed || due) {
          final check = health.checkFile(databaseFile);
          if (check.ok) {
            final snapshot = await health.createSnapshot();
            await health.recordCheckOk(
              db,
              mode: mode,
              checkedAtMs: clockMs(),
              snapshotAtMs: snapshot == null ? null : _snapshotStamp(snapshot),
            );
          } else {
            await db.close();
            report = await _repairWithProgress(health);
            db = await health.openDatabase();
            await health.recordRepair(db, report);
          }
        }
      }
      _db = db;
      await _syncMode(db, health);
      repairState.value = report != null
          ? SgRepairState.repaired(report: report)
          : const SgRepairState.healthy();
      await _refreshPendingAlert();
    } on Object {
      repairState.value = const SgRepairState.failed();
      rethrow;
    }
  }

  Future<SgRepairReport> _repairWithProgress(SgDatabaseHealthService health) {
    repairState.value = const SgRepairState.repairing(
      progress: 0.05,
      step: SgRepairStep.detect,
    );
    return health.repairFromLatestBackup(
      onProgress: (progress) {
        repairState.value = SgRepairState.repairing(
          progress: progress.fraction,
          step: progress.step,
        );
      },
    );
  }

  Future<void> _syncMode(SgDatabase db, SgDatabaseHealthService health) async {
    final state = await db.checkState();
    if (state == null) {
      await health.recordCheckOk(db, mode: mode, checkedAtMs: clockMs());
      return;
    }
    if (state.mode == mode.wireValue) return;
    await db.saveCheckState(
      DatabaseCheckStatesCompanion(
        id: const Value(1),
        mode: Value(mode.wireValue),
        lastCheckAt: Value(state.lastCheckAt),
        lastResult: Value(state.lastResult),
        lastRepairAt: Value(state.lastRepairAt),
        lastRepairSource: Value(state.lastRepairSource),
        lastRepairSummary: Value(state.lastRepairSummary),
        lastSnapshotAt: Value(state.lastSnapshotAt),
      ),
    );
  }

  int? _snapshotStamp(File snapshot) {
    final match = sgSnapshotFilePattern.firstMatch(
      snapshot.uri.pathSegments.last,
    );
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  Future<void> _refreshPendingAlert() async {
    final db = _db;
    if (db == null) {
      pendingAlert.value = null;
      return;
    }
    final alerts = await db.pendingSecurityAlerts();
    pendingAlert.value = alerts.isEmpty
        ? null
        : SgDatabaseAlert.fromRow(alerts.first);
  }

  /// Erases all local rows, rewrites the encrypted file and removes snapshots
  /// and quarantine copies so no old chats remain after a remote wipe.
  /// SG:ACC-16
  Future<void> wipeLocalData() async {
    final db = await database();
    await db.wipeLocalData();
    if (snapshotDirectory.existsSync()) {
      for (final entity in snapshotDirectory.listSync()) {
        if (entity is File) entity.deleteSync();
      }
    }
    if (supportDirectory.existsSync()) {
      for (final entity in supportDirectory.listSync()) {
        if (entity is File &&
            entity.uri.pathSegments.last.startsWith(
              '$sgDatabaseFileName.corrupt-',
            )) {
          entity.deleteSync();
        }
      }
    }
  }

  /// Opens the database if needed and returns it.
  Future<SgDatabase> database() async {
    await start();
    final db = _db;
    if (db == null) {
      throw StateError('Database is not open');
    }
    return db;
  }

  /// The latest snapshot timestamp in the state row, for diagnostics.
  Future<int?> lastSnapshotAt() async {
    final db = await database();
    return (await db.checkState())?.lastSnapshotAt;
  }

  /// Runs an integrity check now ("Run now" and the scheduled daily check).
  /// A failed check automatically repairs from the latest valid snapshot.
  Future<SgIntegrityCheck> runNow() async {
    await start();
    final health = _health;
    final db = _db;
    if (health == null || db == null) {
      throw StateError('Database is not open');
    }
    final check = health.checkFile(databaseFile);
    if (check.ok) {
      final snapshot = await health.createSnapshot();
      await health.recordCheckOk(
        db,
        mode: mode,
        checkedAtMs: clockMs(),
        snapshotAtMs: snapshot == null ? null : _snapshotStamp(snapshot),
      );
      repairState.value = const SgRepairState.healthy();
      return check;
    }
    await db.close();
    _db = null;
    final report = await _repairWithProgress(health);
    final reopened = await health.openDatabase();
    _db = reopened;
    await health.recordRepair(reopened, report);
    await _syncMode(reopened, health);
    repairState.value = SgRepairState.repaired(report: report);
    await _refreshPendingAlert();
    return check;
  }

  /// "Run backup check" action for ALR-25. Verifies the latest snapshot and
  /// creates a fresh snapshot when the main database is healthy.
  Future<SgBackupCheckResult> runBackupCheck() async {
    await start();
    final health = _health;
    final db = _db;
    if (health == null || db == null) {
      throw StateError('Database is not open');
    }
    final result = await health.runBackupCheck();
    if (result.ok && result.snapshotAtMs != null) {
      final state = await db.checkState();
      await db.saveCheckState(
        DatabaseCheckStatesCompanion(
          id: const Value(1),
          mode: Value(mode.wireValue),
          lastCheckAt: Value(state?.lastCheckAt),
          lastResult: Value(state?.lastResult),
          lastRepairAt: Value(state?.lastRepairAt),
          lastRepairSource: Value(state?.lastRepairSource),
          lastRepairSummary: Value(state?.lastRepairSummary),
          lastSnapshotAt: Value(result.snapshotAtMs),
        ),
      );
    }
    return result;
  }

  /// Changes the STN-15 check mode for this run and the state row.
  Future<void> setCheckMode(SgDatabaseCheckMode next) async {
    mode = next;
    final db = _db;
    final health = _health;
    if (db != null && health != null && !_disposed) {
      await _syncMode(db, health);
    }
  }

  /// Rotates the SQLCipher key for the open database and every verified
  /// snapshot, then switches this runtime to the new key.
  Future<SgKeyRotationResult> rotateKey() async {
    await start();
    final db = _db;
    final key = _key;
    if (db == null || key == null || _disposed) {
      throw StateError('Database is not open');
    }
    final result = await sgRotateDatabaseKey(
      db: db,
      databaseFile: databaseFile,
      snapshotDirectory: snapshotDirectory,
      keyStore: keyStore,
      oldKey: key,
      generation: clockMs(),
    );
    final nextKey = await keyStore.loadOrCreateKey();
    key.zeroize();
    _key = nextKey;
    _health = SgDatabaseHealthService(
      databaseFile: databaseFile,
      snapshotDirectory: snapshotDirectory,
      key: nextKey,
      clockMs: clockMs,
    );
    return result;
  }

  /// Recovers the database key from a recovery-phrase handoff, stores it,
  /// repairs a corrupt database from rekeyed snapshots and restarts the runtime.
  Future<SgKeyRecoveryResult> recoverFromHandoff({
    required String recoveryPhrase,
    required String envelope,
  }) async {
    if (_disposed) throw StateError('Database runtime is disposed');
    final db = _db;
    _db = null;
    _startFuture = null;
    _health = null;
    if (db != null) await db.close();
    _key?.zeroize();
    _key = null;
    final handoff = SgDatabaseKeyHandoff();
    final result = await handoff.recoverDatabase(
      recoveryPhrase: recoveryPhrase,
      envelope: envelope,
      keyStore: keyStore,
      databaseFile: databaseFile,
      snapshotDirectory: snapshotDirectory,
      clockMs: clockMs,
    );
    await start();
    return result;
  }

  /// All persisted alert records for the Security centre; newest first.
  Future<List<SgDatabaseAlert>> allAlerts() async {
    final db = await database();
    final rows = await db.allSecurityAlerts();
    return rows.map(SgDatabaseAlert.fromRow).toList(growable: false);
  }

  /// Pending alert records for the Security centre; newest first.
  Future<List<SgDatabaseAlert>> pendingAlerts() async {
    final db = await database();
    final rows = await db.pendingSecurityAlerts();
    return rows.map(SgDatabaseAlert.fromRow).toList(growable: false);
  }

  /// Stores one security alert row for the Security centre and next-open sheet.
  /// SG:ALR-01 SG:ALR-03 SG:ALR-04 SG:ALR-07 SG:ALR-12
  Future<int> recordSecurityAlert({
    required String alertId,
    required String severity,
    required String titleKey,
    required String bodyKey,
    String? detailJson,
  }) async {
    final db = await database();
    return db.insertSecurityAlert(
      alertId: alertId,
      severity: severity,
      titleKey: titleKey,
      bodyKey: bodyKey,
      detailJson: detailJson,
      createdAtMs: clockMs(),
    );
  }

  /// Acknowledges one alert row so it no longer shows on open.
  Future<void> acknowledgeAlertById(int id) async {
    final db = await database();
    await db.acknowledgeSecurityAlert(id, nowMs: clockMs());
    await _refreshPendingAlert();
  }

  /// Dismisses the current ALR-25 alert and loads the next pending one.
  Future<void> acknowledgePendingAlert() async {
    final current = pendingAlert.value;
    final db = _db;
    if (current == null || db == null) return;
    await db.acknowledgeSecurityAlert(current.id, nowMs: clockMs());
    await _refreshPendingAlert();
  }

  /// Closes the database and zeroizes the key. Safe to call more than once.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    final db = _db;
    _db = null;
    if (db != null) {
      await db.close();
    }
    _key?.zeroize();
    _key = null;
  }
}
