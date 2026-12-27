// @summary Account lifecycle data: delete undo window, server data export archive, inactive account manager, account security alerts and settings metadata (SG:ACC-05, SG:ACC-15, SG:ACC-18, SG:ALR-01, SG:ALR-03, SG:ALR-04, SG:ALR-07, SG:STA-08, SG:STA-09, SG:STC-13).
// SG:ACC-05 — request deletion with a 7-day undo window and cancel it.
// SG:ACC-15 — download the server export and seal it with the Recovery Kit key.
// SG:ACC-18 — Off, 6, 12 or 24 month inactivity timer with keep-alive.
// SG:ALR-01 SG:ALR-03 SG:ALR-07 — server alerts saved into the local alert log.
// SG:ACC-15 — export file path and summary.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'sg_database_runtime.dart';
import 'sg_gateway_http.dart';

/// STA-08 metadata from docs/spec-data/settings.csv. Labels live in ARB files.
/// SG:STA-08 SG:ACC-15
abstract final class SgDataRequestSetting {
  static const String id = 'STA-08';
  static const String groupLetter = 'A';
  static const String labelKey = 'sta08Label';
  static const String scope = 'G';
  static const String featureId = 'ACC-15';
  static const String settingText = 'Request my data';
  static const String optionsText = 'Request';
  static const String defaultValueText = 'n/a';
}

/// STA-09 metadata from docs/spec-data/settings.csv. Labels live in ARB files.
/// SG:STA-09 SG:ACC-05
abstract final class SgDeleteAccountSetting {
  static const String id = 'STA-09';
  static const String groupLetter = 'A';
  static const String labelKey = 'sta09Label';
  static const String scope = 'G';
  static const String featureId = 'ACC-05';
  static const String settingText = 'Delete account';
  static const String optionsText = 'Delete';
  static const String defaultValueText = 'n/a';
}

/// STC-13 metadata from docs/spec-data/settings.csv. Labels live in ARB files.
/// SG:STC-13 SG:ACC-18
abstract final class SgInactiveAccountSetting {
  static const String id = 'STC-13';
  static const String groupLetter = 'C';
  static const String labelKey = 'stc13Label';
  static const String scope = 'G';
  static const String featureId = 'ACC-18';
  static const String settingText = 'Inactive account';
  static const String optionsText = 'Off, 6, 12, 24 months';
  static const String defaultValueText = '12 months';
  static const List<int> options = <int>[0, 6, 12, 24];
  static const int defaultValue = 12;
}

/// Days between the delete request and the final purge. SG:ACC-05
const int sgDeletionUndoDays = 7;

/// Inactivity reminder days before purge. SG:ACC-18
const List<int> sgInactivityReminderDays = <int>[30, 7, 1];

enum SgAccountLifecycleErrorKind {
  offline,
  rateLimited,
  unauthorized,
  permissionDenied,
  notFound,
  conflict,
  invalidResponse,
  server,
}

class SgAccountLifecycleException implements Exception {
  const SgAccountLifecycleException(
    this.kind, {
    this.code,
    this.retryAfterSeconds,
  });

  final SgAccountLifecycleErrorKind kind;
  final String? code;
  final int? retryAfterSeconds;

  @override
  String toString() => 'SgAccountLifecycleException(${kind.name})';
}

/// Scheduled deletion state. SG:ACC-05
class SgDeletionStatus {
  const SgDeletionStatus({
    required this.scheduled,
    this.requestedAtMs,
    this.purgeAtMs,
  });

  final bool scheduled;
  final int? requestedAtMs;
  final int? purgeAtMs;

  factory SgDeletionStatus.fromJson(Map<String, Object?> json) {
    final requested = json['requested_at'];
    final purge = json['purge_at'];
    return SgDeletionStatus(
      scheduled: json['scheduled'] == true && purge is int,
      requestedAtMs: requested is int ? requested * 1000 : null,
      purgeAtMs: purge is int ? purge * 1000 : null,
    );
  }
}

/// Inactivity timer state. SG:ACC-18
class SgInactiveStatus {
  const SgInactiveStatus({
    required this.months,
    required this.lastActiveAtMs,
    required this.nextDeletionAtMs,
    required this.reminderStage,
  });

  final int months;
  final int lastActiveAtMs;
  final int? nextDeletionAtMs;
  final int reminderStage;

  factory SgInactiveStatus.fromJson(Map<String, Object?> json) {
    final months = json['months'];
    final lastActive = json['last_active_at'];
    final next = json['next_deletion_at'];
    final stage = json['reminder_stage'];
    if (months is! int || lastActive is! int) {
      throw const SgAccountLifecycleException(
        SgAccountLifecycleErrorKind.invalidResponse,
      );
    }
    return SgInactiveStatus(
      months: months,
      lastActiveAtMs: lastActive * 1000,
      nextDeletionAtMs: next is int ? next * 1000 : null,
      reminderStage: stage is int ? stage : 0,
    );
  }
}

/// One alert queued by the gateway. SG:ALR-01 SG:ALR-03 SG:ALR-07
class SgServerAlert {
  const SgServerAlert({
    required this.id,
    required this.alertId,
    required this.payload,
    required this.createdAtMs,
  });

  final String id;
  final String alertId;
  final Map<String, Object?> payload;
  final int createdAtMs;

  factory SgServerAlert.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final alertId = json['alert_id'];
    final created = json['created_at'];
    final payload = json['payload'];
    if (id is! String || alertId is! String || created is! int) {
      throw const SgAccountLifecycleException(
        SgAccountLifecycleErrorKind.invalidResponse,
      );
    }
    return SgServerAlert(
      id: id,
      alertId: alertId,
      payload: payload is Map
          ? payload.cast<String, Object?>()
          : const <String, Object?>{},
      createdAtMs: created * 1000,
    );
  }
}

/// Gateway account lifecycle operations. SG:ACC-05 SG:ACC-15 SG:ACC-18 SG:ALR-01 SG:ALR-03 SG:ALR-07
abstract interface class SgAccountLifecycleApi {
  Future<SgDeletionStatus> getDeletion({required String accessToken});

  Future<SgDeletionStatus> requestDeletion({required String accessToken});

  Future<void> cancelDeletion({required String accessToken});

  Future<Map<String, Object?>> exportData({required String accessToken});

  Future<SgInactiveStatus> getInactive({required String accessToken});

  Future<SgInactiveStatus> setInactive({
    required String accessToken,
    required int months,
  });

  Future<SgInactiveStatus> keepAlive({required String accessToken});

  Future<List<SgServerAlert>> listAlerts({required String accessToken});

  Future<void> ackAlert({
    required String accessToken,
    required String alertId,
  });

  void close();
}

class SgGatewayAccountLifecycleApi implements SgAccountLifecycleApi {
  SgGatewayAccountLifecycleApi({
    Uri? baseUri,
    Duration timeout = const Duration(seconds: 20),
  }) : _http = SgGatewayHttp(baseUri: baseUri, timeout: timeout);

  final SgGatewayHttp _http;

  Future<Map<String, Object?>?> _send(
    String method,
    String path, {
    required String accessToken,
    Map<String, Object?>? body,
  }) async {
    try {
      return await _http.send(
        method,
        path,
        token: accessToken,
        body: body,
      );
    } on SgGatewayHttpException catch (error) {
      throw _mapError(error);
    }
  }

  SgAccountLifecycleException _mapError(SgGatewayHttpException error) {
    if (error.offline) {
      return const SgAccountLifecycleException(
        SgAccountLifecycleErrorKind.offline,
      );
    }
    if (error.invalidResponse) {
      return const SgAccountLifecycleException(
        SgAccountLifecycleErrorKind.invalidResponse,
      );
    }
    return switch (error.statusCode) {
      429 => SgAccountLifecycleException(
        SgAccountLifecycleErrorKind.rateLimited,
        retryAfterSeconds: error.retryAfterSeconds,
      ),
      401 => SgAccountLifecycleException(
        SgAccountLifecycleErrorKind.unauthorized,
        code: error.code,
      ),
      403 => SgAccountLifecycleException(
        SgAccountLifecycleErrorKind.permissionDenied,
        code: error.code,
      ),
      404 => const SgAccountLifecycleException(
        SgAccountLifecycleErrorKind.notFound,
      ),
      409 => SgAccountLifecycleException(
        SgAccountLifecycleErrorKind.conflict,
        code: error.code,
      ),
      _ => SgAccountLifecycleException(
        SgAccountLifecycleErrorKind.server,
        code: error.code,
      ),
    };
  }

  Map<String, Object?> _object(Map<String, Object?>? json) {
    if (json == null) {
      throw const SgAccountLifecycleException(
        SgAccountLifecycleErrorKind.invalidResponse,
      );
    }
    return json;
  }

  @override
  Future<SgDeletionStatus> getDeletion({required String accessToken}) async {
    final json = _object(
      await _send('GET', '/v1/accounts/deletion', accessToken: accessToken),
    );
    return SgDeletionStatus.fromJson(json);
  }

  @override
  Future<SgDeletionStatus> requestDeletion({
    required String accessToken,
  }) async {
    final json = _object(
      await _send(
        'POST',
        '/v1/accounts/deletion',
        accessToken: accessToken,
        body: <String, Object?>{'confirm': true},
      ),
    );
    return SgDeletionStatus.fromJson(json);
  }

  @override
  Future<void> cancelDeletion({required String accessToken}) async {
    await _send('DELETE', '/v1/accounts/deletion', accessToken: accessToken);
  }

  @override
  Future<Map<String, Object?>> exportData({required String accessToken}) async {
    return _object(
      await _send('GET', '/v1/accounts/export', accessToken: accessToken),
    );
  }

  @override
  Future<SgInactiveStatus> getInactive({required String accessToken}) async {
    final json = _object(
      await _send('GET', '/v1/accounts/inactive', accessToken: accessToken),
    );
    return SgInactiveStatus.fromJson(json);
  }

  @override
  Future<SgInactiveStatus> setInactive({
    required String accessToken,
    required int months,
  }) async {
    final json = _object(
      await _send(
        'PUT',
        '/v1/accounts/inactive',
        accessToken: accessToken,
        body: <String, Object?>{'months': months},
      ),
    );
    return SgInactiveStatus.fromJson(json);
  }

  @override
  Future<SgInactiveStatus> keepAlive({required String accessToken}) async {
    final json = _object(
      await _send(
        'POST',
        '/v1/accounts/inactive/keep-alive',
        accessToken: accessToken,
      ),
    );
    return SgInactiveStatus.fromJson(json);
  }

  @override
  Future<List<SgServerAlert>> listAlerts({
    required String accessToken,
  }) async {
    final json = _object(
      await _send('GET', '/v1/accounts/alerts', accessToken: accessToken),
    );
    final raw = json['alerts'];
    if (raw is! List) {
      throw const SgAccountLifecycleException(
        SgAccountLifecycleErrorKind.invalidResponse,
      );
    }
    return <SgServerAlert>[
      for (final item in raw.whereType<Map>())
        SgServerAlert.fromJson(item.cast<String, Object?>()),
    ];
  }

  @override
  Future<void> ackAlert({
    required String accessToken,
    required String alertId,
  }) async {
    await _send(
      'POST',
      '/v1/accounts/alerts/${Uri.encodeComponent(alertId)}/ack',
      accessToken: accessToken,
    );
  }

  @override
  void close() => _http.close();
}

/// Result of one encrypted data request. SG:ACC-15
class SgDataExportResult {
  const SgDataExportResult({
    required this.filePath,
    required this.byteLength,
    required this.generatedAtMs,
    required this.deviceCount,
    required this.backupBlobCount,
    required this.reportCount,
    required this.backupTruncated,
  });

  final String filePath;
  final int byteLength;
  final int generatedAtMs;
  final int deviceCount;
  final int backupBlobCount;
  final int reportCount;
  final bool backupTruncated;
}

/// Builds the readable server export, seals it with the backup key from the
/// Recovery Kit phrase and saves the archive on the device. SG:ACC-15
class SgDataExportService {
  SgDataExportService({
    required this.api,
    required this.seal,
    int Function()? clockMs,
    Future<Directory> Function()? exportDirectory,
  }) : _clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch),
       _exportDirectory = exportDirectory ?? _defaultExportDirectory;

  final SgAccountLifecycleApi api;
  final Future<Uint8List> Function(String phrase, List<int> payload) seal;
  final int Function() _clockMs;
  final Future<Directory> Function() _exportDirectory;

  static Future<Directory> _defaultExportDirectory() async {
    final support = await getApplicationSupportDirectory();
    final exports = Directory('${support.path}/exports');
    await exports.create(recursive: true);
    return exports;
  }

  /// Plain-language summary that also goes inside the readable archive.
  static String buildSummary({
    required String username,
    required int deviceCount,
    required int backupBlobCount,
    required int reportCount,
    required bool truncated,
  }) {
    final buffer = StringBuffer()
      ..writeln('Sargoshi data export for @$username')
      ..writeln('This archive holds the data the Sargoshi servers keep about you.')
      ..writeln('- Account profile and identifier: 1 account')
      ..writeln('- Linked devices: $deviceCount')
      ..writeln(
        '- Encrypted backup files: $backupBlobCount'
        '${truncated ? ' (large backup files are listed but not included)' : ''}',
      )
      ..writeln('- Reports you submitted: $reportCount')
      ..writeln(
        'The file is encrypted with the backup key from your Recovery Kit. '
        'Keep your Recovery Kit words safe to read it later.',
      );
    return buffer.toString();
  }

  Future<SgDataExportResult> export({
    required String accessToken,
    required String phrase,
    required String username,
  }) async {
    final server = await api.exportData(accessToken: accessToken);
    final devices = server['devices'] is List
        ? (server['devices']! as List).length
        : 0;
    final blobs = server['backup_blobs'] is List
        ? (server['backup_blobs']! as List).length
        : 0;
    final reports = server['reports_submitted'] is List
        ? (server['reports_submitted']! as List).length
        : 0;
    final truncated = server['backup_truncated'] == true;
    final generatedAtMs = _clockMs();
    final summary = buildSummary(
      username: username,
      deviceCount: devices,
      backupBlobCount: blobs,
      reportCount: reports,
      truncated: truncated,
    );
    final document = <String, Object?>{
      'format': 'sargoshi-data-export-v1',
      'generated_at_ms': generatedAtMs,
      'summary': summary,
      'server_data': server,
    };
    final payload = utf8.encode(jsonEncode(document));
    final archive = await seal(phrase, payload);
    final directory = await _exportDirectory();
    final safeName = username.replaceAll(RegExp(r'[^a-z0-9_]'), '_');
    final file = File(
      '${directory.path}${Platform.pathSeparator}sargoshi-export-$safeName-$generatedAtMs.sgar',
    );
    await file.writeAsBytes(archive, flush: true);
    return SgDataExportResult(
      filePath: file.path,
      byteLength: archive.length,
      generatedAtMs: generatedAtMs,
      deviceCount: devices,
      backupBlobCount: blobs,
      reportCount: reports,
      backupTruncated: truncated,
    );
  }
}

/// Alert log entry stored locally from a server alert. SG:ALR-01 SG:ALR-03 SG:ALR-07
class SgLocalAlertEntry {
  const SgLocalAlertEntry({
    required this.alertId,
    required this.severity,
    required this.titleKey,
    required this.bodyKey,
    required this.detailJson,
  });

  final String alertId;
  final String severity;
  final String titleKey;
  final String bodyKey;
  final String detailJson;
}

/// Maps a server alert to the local alert log keys. SG:ALR-01 SG:ALR-03 SG:ALR-07
SgLocalAlertEntry sgLocalAlertForServer(SgServerAlert alert) {
  final detail = jsonEncode(<String, Object?>{
    'server_alert_id': alert.id,
    'payload': alert.payload,
  });
  return switch (alert.alertId) {
    'ALR-01' => SgLocalAlertEntry(
      alertId: 'ALR-01',
      severity: 'critical',
      titleKey: 'alr01Title',
      bodyKey: 'alr01Body',
      detailJson: detail,
    ),
    'ALR-03' => SgLocalAlertEntry(
      alertId: 'ALR-03',
      severity: 'warning',
      titleKey: 'alr03Title',
      bodyKey: 'alr03Body',
      detailJson: detail,
    ),
    'ALR-07' => SgLocalAlertEntry(
      alertId: 'ALR-07',
      severity: 'critical',
      titleKey: 'alr07Title',
      bodyKey: 'alr07Body',
      detailJson: detail,
    ),
    'inactivity_reminder' => SgLocalAlertEntry(
      alertId: 'inactivity_reminder',
      severity: 'warning',
      titleKey: 'alrInactiveTitle',
      bodyKey: 'alrInactiveBody',
      detailJson: detail,
    ),
    _ => SgLocalAlertEntry(
      alertId: alert.alertId,
      severity: 'notice',
      titleKey: 'securityCentreGenericAlertTitle',
      bodyKey: 'securityCentreGenericAlertBody',
      detailJson: detail,
    ),
  };
}

/// Pulls server alerts into the encrypted alert log once each and acknowledges
/// them on the gateway. Returns the newly stored server alerts. SG:ALR-01 SG:ALR-03 SG:ALR-07 SG:ACC-18
Future<List<SgServerAlert>> sgSyncServerAlerts({
  required SgAccountLifecycleApi api,
  required String accessToken,
  required SgDatabaseRuntime runtime,
}) async {
  final alerts = await api.listAlerts(accessToken: accessToken);
  if (alerts.isEmpty) return const <SgServerAlert>[];
  final db = await runtime.database();
  final existing = await db.allSecurityAlerts();
  final seen = <String>{
    for (final alert in existing)
      if (alert.detailJson != null &&
          _serverAlertId(alert.detailJson!) != null)
        _serverAlertId(alert.detailJson!)!,
  };
  final added = <SgServerAlert>[];
  for (final alert in alerts) {
    if (!seen.contains(alert.id)) {
      final entry = sgLocalAlertForServer(alert);
      await db.insertSecurityAlert(
        alertId: entry.alertId,
        severity: entry.severity,
        titleKey: entry.titleKey,
        bodyKey: entry.bodyKey,
        detailJson: entry.detailJson,
        createdAtMs: alert.createdAtMs,
      );
      added.add(alert);
    }
    try {
      await api.ackAlert(accessToken: accessToken, alertId: alert.id);
    } on SgAccountLifecycleException {
      // The next sync sees the stored row and retries the acknowledgement.
    }
  }
  return added;
}

String? _serverAlertId(String detailJson) {
  try {
    final raw = jsonDecode(detailJson);
    if (raw is Map && raw['server_alert_id'] is String) {
      return raw['server_alert_id'] as String;
    }
  } on FormatException {
    return null;
  }
  return null;
}

/// Local ALR-04 log entry helper for wrong app PIN three times. SG:ALR-04
Future<void> sgRecordWrongPinAlert(SgDatabaseRuntime runtime) async {
  final db = await runtime.database();
  final alerts = await db.allSecurityAlerts();
  final recent = alerts.any(
    (alert) =>
        alert.alertId == 'ALR-04' &&
        DateTime.now().millisecondsSinceEpoch - alert.createdAt < 60000,
  );
  if (recent) return;
  await db.insertSecurityAlert(
    alertId: 'ALR-04',
    severity: 'critical',
    titleKey: 'alr04Title',
    bodyKey: 'alr04Body',
    createdAtMs: DateTime.now().millisecondsSinceEpoch,
  );
}
