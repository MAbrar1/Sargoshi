// @summary Account lifecycle client and service: 7-day deletion undo window (ACC-05), encrypted server data export archive with summary (ACC-15) and inactive account manager with 30/7/1-day reminders (ACC-18).
// SG:ACC-05 — deletion request, cancel and status against the gateway.
// SG:ACC-15 — data export fetches the server archive, encrypts it with the Recovery Kit key and writes one file.
// SG:ACC-18 — inactivity timer get/set/checkin and reminder stage values.
// SG:STA-08 — metadata row for Request my data.
// SG:STA-09 — metadata row for Delete account.
// SG:STC-13 — metadata row for Inactive account.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'sg_gateway_http.dart';

/// Thrown when a file write needs a permission the platform denied.
class PermissionDeniedException implements Exception {
  const PermissionDeniedException();
}

/// Metadata for `Request my data` from `settings.csv`. SG:STA-08
abstract final class SgRequestDataSetting {
  static const String id = 'STA-08';
  static const String scope = 'G';
  static const String featureId = 'ACC-15';
  static const String group = 'Account and profile';
  static const String settingText = 'Request my data';
  static const String optionsText = 'Request';
  static const String defaultValueText = 'n/a';
}

/// Metadata for `Delete account` from `settings.csv`. SG:STA-09
abstract final class SgDeleteAccountSetting {
  static const String id = 'STA-09';
  static const String scope = 'G';
  static const String featureId = 'ACC-05';
  static const String group = 'Account and profile';
  static const String settingText = 'Delete account';
  static const String optionsText = 'Delete';
  static const String defaultValueText = 'n/a';
}

/// Metadata for `Inactive account` from `settings.csv`. SG:STC-13
abstract final class SgInactiveAccountSetting {
  static const String id = 'STC-13';
  static const String scope = 'G';
  static const String featureId = 'ACC-18';
  static const String group = 'Security';
  static const String settingText = 'Inactive account';
  static const String optionsText = 'Off, 6, 12, 24 months';
  static const String defaultValueText = '12 months';
  static const int defaultMonths = 12;
  static const List<int> choices = <int>[6, 12, 24];
}

/// Deletion undo state returned by the gateway. SG:ACC-05
class SgDeletionStatus {
  const SgDeletionStatus({
    required this.pending,
    required this.undoDays,
    this.purgeAfterMs,
  });

  final bool pending;
  final int undoDays;
  final int? purgeAfterMs;
}

/// Server-side export archive plus its plain-language summary. SG:ACC-15
class SgServerDataExport {
  const SgServerDataExport({
    required this.archive,
    required this.devices,
    required this.backupBlobs,
    required this.reports,
  });

  final Map<String, Object?> archive;
  final int devices;
  final int backupBlobs;
  final int reports;
}

/// Encrypted export file written on the device. SG:ACC-15
class SgDataExportResult {
  const SgDataExportResult({
    required this.path,
    required this.bytes,
    required this.devices,
    required this.backupBlobs,
    required this.reports,
  });

  final String path;
  final int bytes;
  final int devices;
  final int backupBlobs;
  final int reports;
}

/// Inactive account timer and reminder stage. SG:ACC-18
class SgInactivityState {
  const SgInactivityState({
    required this.months,
    required this.daysLeft,
    required this.stage,
  });

  /// `null` when the timer is off, otherwise 6, 12 or 24.
  final int? months;
  final int? daysLeft;
  final int stage;

  /// Reminder stage names: 1 = 30 days, 2 = 7 days, 3 = 1 day.
  int get reminderDays => switch (stage) {
    1 => 30,
    2 => 7,
    3 => 1,
    _ => 0,
  };
}

/// Gateway calls for account lifecycle. SG:ACC-05 SG:ACC-15 SG:ACC-18
abstract interface class SgAccountLifecycleApi {
  Future<SgDeletionStatus> requestDelete({required String accessToken});
  Future<void> cancelDelete({required String accessToken});
  Future<SgDeletionStatus> deletionStatus({required String accessToken});
  Future<SgServerDataExport> requestDataExport({required String accessToken});
  Future<SgInactivityState> inactivity({required String accessToken});
  Future<void> setInactivity({
    required String accessToken,
    required int? months,
  });
  Future<void> inactivityCheckin({required String accessToken});
  void close();
}

/// Real HTTP client for `/v1/accounts` lifecycle routes.
/// SG:ACC-05 SG:ACC-15 SG:ACC-18
class SgGatewayAccountLifecycleApi implements SgAccountLifecycleApi {
  SgGatewayAccountLifecycleApi({SgGatewayHttp? http})
    : _http = http ?? SgGatewayHttp();

  final SgGatewayHttp _http;

  SgDeletionStatus _parseDeletion(Map<String, Object?>? json) {
    if (json == null) {
      throw const SgGatewayHttpException.invalidResponse();
    }
    final pending = json['pending'] == true || json['scheduled'] == true;
    final undoDays = json['undo_days'];
    final purgeAfter = json['purge_after'];
    return SgDeletionStatus(
      pending: pending,
      undoDays: undoDays is int ? undoDays : 7,
      purgeAfterMs: purgeAfter is int && purgeAfter > 0 ? purgeAfter * 1000 : null,
    );
  }

  @override
  Future<SgDeletionStatus> requestDelete({required String accessToken}) async {
    final json = await _http.send(
      'POST',
      '/v1/accounts/delete-request',
      token: accessToken,
    );
    return _parseDeletion(json);
  }

  @override
  Future<void> cancelDelete({required String accessToken}) async {
    await _http.send(
      'POST',
      '/v1/accounts/delete-cancel',
      token: accessToken,
    );
  }

  @override
  Future<SgDeletionStatus> deletionStatus({required String accessToken}) async {
    final json = await _http.send(
      'GET',
      '/v1/accounts/deletion',
      token: accessToken,
    );
    return _parseDeletion(json);
  }

  @override
  Future<SgServerDataExport> requestDataExport({
    required String accessToken,
  }) async {
    final json = await _http.send(
      'POST',
      '/v1/accounts/data-export',
      token: accessToken,
    );
    if (json == null || json['archive'] is! Map || json['summary'] is! Map) {
      throw const SgGatewayHttpException.invalidResponse();
    }
    final summary = (json['summary']! as Map).cast<String, Object?>();
    return SgServerDataExport(
      archive: (json['archive']! as Map).cast<String, Object?>(),
      devices: summary['devices'] is int ? summary['devices']! as int : 0,
      backupBlobs: summary['backup_blobs'] is int
          ? summary['backup_blobs']! as int
          : 0,
      reports: summary['reports'] is int ? summary['reports']! as int : 0,
    );
  }

  @override
  Future<SgInactivityState> inactivity({required String accessToken}) async {
    final json = await _http.send(
      'GET',
      '/v1/accounts/inactivity',
      token: accessToken,
    );
    if (json == null) throw const SgGatewayHttpException.invalidResponse();
    final months = json['months'];
    final days = json['days_left'];
    final stage = json['reminder_stage'];
    return SgInactivityState(
      months: months is int ? months : null,
      daysLeft: days is int ? days : null,
      stage: stage is int ? stage : 0,
    );
  }

  @override
  Future<void> setInactivity({
    required String accessToken,
    required int? months,
  }) async {
    await _http.send(
      'PUT',
      '/v1/accounts/inactivity',
      token: accessToken,
      body: <String, Object?>{'months': months},
    );
  }

  @override
  Future<void> inactivityCheckin({required String accessToken}) async {
    await _http.send(
      'POST',
      '/v1/accounts/inactivity/checkin',
      token: accessToken,
    );
  }

  @override
  void close() => _http.close();
}

typedef SgSealExportArchive =
    Future<Uint8List> Function(String phrase, List<int> payload);
typedef SgExportProgress = void Function(double value);

/// High-level account lifecycle service. Export seals the server archive with
/// the Recovery Kit key and writes one encrypted file; all crypto and file work
/// runs off the UI isolate through the bridge and async file IO.
/// SG:ACC-05 SG:ACC-15 SG:ACC-18
class SgAccountLifecycleService {
  SgAccountLifecycleService({
    required this.api,
    required this.seal,
    required this.exportDirectory,
    int Function()? clockMs,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final SgAccountLifecycleApi api;
  final SgSealExportArchive seal;
  final Directory exportDirectory;
  final int Function() clockMs;

  /// Maximum archive size accepted before sealing.
  static const int maxArchiveBytes = 2 * 1024 * 1024;

  Future<SgDataExportResult> exportData({
    required String accessToken,
    required String phrase,
    SgExportProgress? onProgress,
  }) async {
    onProgress?.call(0.15);
    final server = await api.requestDataExport(accessToken: accessToken);
    onProgress?.call(0.45);
    final payload = utf8.encode(jsonEncode(server.archive));
    if (payload.length > maxArchiveBytes) {
      throw const SgGatewayHttpException.invalidResponse();
    }
    final sealed = await seal(phrase, payload);
    onProgress?.call(0.8);
    try {
      if (!await exportDirectory.exists()) {
        await exportDirectory.create(recursive: true);
      }
      final file = File(
        '${exportDirectory.path}${Platform.pathSeparator}sargoshi-data-export-${clockMs()}.sgx',
      );
      await file.writeAsBytes(sealed, flush: true);
      onProgress?.call(1);
      return SgDataExportResult(
        path: file.path,
        bytes: sealed.length,
        devices: server.devices,
        backupBlobs: server.backupBlobs,
        reports: server.reports,
      );
    } on FileSystemException {
      throw const PermissionDeniedException();
    }
  }
}
