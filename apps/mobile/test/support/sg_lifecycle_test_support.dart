// @summary Test doubles for account lifecycle screens and data tests: fake gateway API, seal callback and helper creating a real service with a temp export directory.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:sargoshi/data/sg_account_lifecycle.dart';
import 'package:sargoshi/data/sg_identity_store.dart';
import 'package:sargoshi/features/profile/application/sg_account_lifecycle_providers.dart';

class FakeAccountLifecycleApi implements SgAccountLifecycleApi {
  SgDeletionStatus deletion = const SgDeletionStatus(
    pending: false,
    undoDays: 7,
  );
  SgInactivityState inactivityState = const SgInactivityState(
    months: 12,
    daysLeft: 200,
    stage: 0,
  );
  SgServerDataExport export = const SgServerDataExport(
    archive: <String, Object?>{
      'v': 1,
      'account': <String, Object?>{'username': 'ali_123'},
    },
    devices: 2,
    backupBlobs: 1,
    reports: 0,
  );
  Object? error;
  final List<int?> savedMonths = <int?>[];
  int checkins = 0;
  int deleteRequests = 0;
  int deleteCancels = 0;

  void _maybeThrow() {
    final failure = error;
    if (failure != null) throw failure;
  }

  @override
  Future<SgDeletionStatus> requestDelete({required String accessToken}) async {
    _maybeThrow();
    deleteRequests++;
    deletion = const SgDeletionStatus(
      pending: true,
      undoDays: 7,
      purgeAfterMs: 1800000000000,
    );
    return deletion;
  }

  @override
  Future<void> cancelDelete({required String accessToken}) async {
    _maybeThrow();
    deleteCancels++;
    deletion = const SgDeletionStatus(pending: false, undoDays: 7);
  }

  @override
  Future<SgDeletionStatus> deletionStatus({required String accessToken}) async {
    _maybeThrow();
    return deletion;
  }

  @override
  Future<SgServerDataExport> requestDataExport({
    required String accessToken,
  }) async {
    _maybeThrow();
    return export;
  }

  @override
  Future<SgInactivityState> inactivity({required String accessToken}) async {
    _maybeThrow();
    return inactivityState;
  }

  @override
  Future<void> setInactivity({
    required String accessToken,
    required int? months,
  }) async {
    _maybeThrow();
    savedMonths.add(months);
    inactivityState = SgInactivityState(
      months: months,
      daysLeft: months == null ? null : 100,
      stage: 0,
    );
  }

  @override
  Future<void> inactivityCheckin({required String accessToken}) async {
    _maybeThrow();
    checkins++;
    inactivityState = SgInactivityState(
      months: inactivityState.months,
      daysLeft: inactivityState.months == null ? null : 180,
      stage: 0,
    );
  }

  @override
  void close() {}
}

Future<Uint8List> fakeSeal(String phrase, List<int> payload) async =>
    Uint8List.fromList(payload.map((byte) => byte ^ 0x5a).toList());

SgAccountLifecycleService testLifecycleService(
  FakeAccountLifecycleApi api, {
  Directory? exportDirectory,
}) {
  return SgAccountLifecycleService(
    api: api,
    seal: fakeSeal,
    exportDirectory:
        exportDirectory ??
        Directory.systemTemp.createTempSync('sg_lifecycle_test'),
    clockMs: () => 1700000000000,
  );
}

List<Override> sgLifecycleOverrides({
  required SgAccountLifecycleService service,
}) => <Override>[
  sgAccountLifecycleServiceProvider.overrideWithValue(service),
];

SgLocalIdentity testLifecycleAccount() => SgLocalIdentity(
  username: 'ali_123',
  displayName: 'Ali Raza',
  accountId: 'acct-1',
  deviceId: 'dev-1',
  accessToken: 'at-1',
  refreshToken: 'rf-1',
  identitySecret: Uint8List.fromList(<int>[1, 2, 3, 4]),
);
