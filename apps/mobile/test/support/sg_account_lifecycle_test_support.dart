// @summary Test doubles for account lifecycle: recording API for deletion, export, inactive timer and alerts, plus a fixed recovery phrase vault.
// SG:ACC-05 SG:ACC-15 SG:ACC-18 SG:ALR-01 SG:ALR-03 SG:ALR-07
import 'package:sargoshi/data/sg_account_lifecycle.dart';
import 'package:sargoshi/data/sg_account_security.dart';

class FakeAccountLifecycleApi implements SgAccountLifecycleApi {
  SgDeletionStatus deletion = const SgDeletionStatus(scheduled: false);
  SgInactiveStatus inactive = const SgInactiveStatus(
    months: 12,
    lastActiveAtMs: 1700000000000,
    nextDeletionAtMs: 1731536000000,
    reminderStage: 0,
  );
  Map<String, Object?> exportDataJson = <String, Object?>{
    'devices': <Object?>[
      <String, Object?>{'id': 'dev-1'},
      <String, Object?>{'id': 'dev-2'},
    ],
    'backup_blobs': <Object?>[
      <String, Object?>{'key': 'b1'},
    ],
    'reports_submitted': <Object?>[],
    'backup_truncated': false,
  };
  List<SgServerAlert> alerts = <SgServerAlert>[];
  Object? error;
  int deletionRequests = 0;
  int deletionCancels = 0;
  int exportCalls = 0;
  final List<int> setMonths = <int>[];
  int keepAliveCalls = 0;
  final List<String> acked = <String>[];
  bool closed = false;

  void _fail() {
    final failure = error;
    if (failure != null) throw failure;
  }

  @override
  Future<SgDeletionStatus> getDeletion({required String accessToken}) async {
    _fail();
    return deletion;
  }

  @override
  Future<SgDeletionStatus> requestDeletion({
    required String accessToken,
  }) async {
    _fail();
    deletionRequests++;
    deletion = const SgDeletionStatus(
      scheduled: true,
      requestedAtMs: 1700000000000,
      purgeAtMs: 1700604800000,
    );
    return deletion;
  }

  @override
  Future<void> cancelDeletion({required String accessToken}) async {
    _fail();
    deletionCancels++;
    deletion = const SgDeletionStatus(scheduled: false);
  }

  @override
  Future<Map<String, Object?>> exportData({required String accessToken}) async {
    _fail();
    exportCalls++;
    return exportDataJson;
  }

  @override
  Future<SgInactiveStatus> getInactive({required String accessToken}) async {
    _fail();
    return inactive;
  }

  @override
  Future<SgInactiveStatus> setInactive({
    required String accessToken,
    required int months,
  }) async {
    _fail();
    setMonths.add(months);
    inactive = SgInactiveStatus(
      months: months,
      lastActiveAtMs: inactive.lastActiveAtMs,
      nextDeletionAtMs: months == 0
          ? null
          : inactive.lastActiveAtMs + months * 30 * 24 * 60 * 60 * 1000,
      reminderStage: 0,
    );
    return inactive;
  }

  @override
  Future<SgInactiveStatus> keepAlive({required String accessToken}) async {
    _fail();
    keepAliveCalls++;
    inactive = SgInactiveStatus(
      months: inactive.months,
      lastActiveAtMs: 1700500000000,
      nextDeletionAtMs: 1732036000000,
      reminderStage: 0,
    );
    return inactive;
  }

  @override
  Future<List<SgServerAlert>> listAlerts({
    required String accessToken,
  }) async {
    _fail();
    return alerts;
  }

  @override
  Future<void> ackAlert({
    required String accessToken,
    required String alertId,
  }) async {
    _fail();
    acked.add(alertId);
  }

  @override
  void close() {
    closed = true;
  }
}

class FakeRecoveryVault implements SgRecoveryKeyVault {
  FakeRecoveryVault(this.phrase);

  String? phrase;

  @override
  Future<String?> loadPhrase() async => phrase;

  @override
  Future<void> savePhrase(String phrase, {required int nowMs}) async {
    this.phrase = phrase;
  }
}
