// @summary Data tests for account lifecycle: delete window parsing, encrypted data export archive, inactive status, server alert sync into the local alert log and ALR-12 link expiry helper.
// SG:ACC-05 — deletion status JSON and 7-day undo.
// SG:ACC-15 — export archive sealed with the Recovery Kit key and summary counts.
// SG:ACC-18 — inactive status JSON and reminders.
// SG:ALR-01 SG:ALR-03 SG:ALR-04 SG:ALR-07 — alert mapping, local log sync and wrong-PIN log entry.
// SG:ALR-12 — contact link expiry warning window.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_account_lifecycle.dart';
import 'package:sargoshi/data/sg_contacts.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';

import '../support/sg_account_lifecycle_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ALR-12 link expiry warning covers the 3 days before expiry only', () {
    const link = SgContactLink(
      active: true,
      schedule: 'weekly',
      rotatedAtMs: 0,
      expiresAtMs: 100000000,
      token: 't',
    );
    const day = 24 * 60 * 60 * 1000;
    expect(sgLinkExpiresSoon(link, 100000000 - 3 * day), isTrue);
    expect(sgLinkExpiresSoon(link, 100000000 - 4 * day), isFalse);
    expect(sgLinkExpiresSoon(link, 100000000), isFalse);
    expect(sgLinkExpiresSoon(link, 100000001), isFalse);
    const inactive = SgContactLink(
      active: false,
      schedule: 'weekly',
      rotatedAtMs: 0,
      expiresAtMs: 100000000,
      token: 't',
    );
    expect(sgLinkExpiresSoon(inactive, 100000000 - day), isFalse);
  });

  test('ACC-05 deletion and ACC-18 inactive status parse gateway JSON', () {
    final scheduled = SgDeletionStatus.fromJson(<String, Object?>{
      'scheduled': true,
      'requested_at': 100,
      'purge_at': 200,
    });
    expect(scheduled.scheduled, isTrue);
    expect(scheduled.requestedAtMs, 100000);
    expect(scheduled.purgeAtMs, 200000);
    expect(
      SgDeletionStatus.fromJson(<String, Object?>{
        'scheduled': true,
      }).scheduled,
      isFalse,
    );
    final inactive = SgInactiveStatus.fromJson(<String, Object?>{
      'months': 6,
      'last_active_at': 50,
      'next_deletion_at': 90,
      'reminder_stage': 2,
    });
    expect(inactive.months, 6);
    expect(inactive.lastActiveAtMs, 50000);
    expect(inactive.nextDeletionAtMs, 90000);
    expect(inactive.reminderStage, 2);
    expect(
      () => SgInactiveStatus.fromJson(<String, Object?>{'months': 'x'}),
      throwsA(isA<SgAccountLifecycleException>()),
    );
  });

  test('ALR-01 ALR-03 ALR-07 alert mapping uses known keys', () {
    SgServerAlert alert(String id) => SgServerAlert(
      id: 'row-$id',
      alertId: id,
      payload: const <String, Object?>{},
      createdAtMs: 1000,
    );
    expect(sgLocalAlertForServer(alert('ALR-01')).titleKey, 'alr01Title');
    expect(sgLocalAlertForServer(alert('ALR-03')).severity, 'warning');
    expect(sgLocalAlertForServer(alert('ALR-07')).bodyKey, 'alr07Body');
    expect(
      sgLocalAlertForServer(alert('inactivity_reminder')).bodyKey,
      'alrInactiveBody',
    );
    expect(
      sgLocalAlertForServer(alert('OTHER')).titleKey,
      'securityCentreGenericAlertTitle',
    );
    expect(
      sgLocalAlertForServer(alert('ALR-01')).detailJson,
      contains('row-ALR-01'),
    );
  });

  test('ACC-15 export seals the readable archive with the Recovery Kit key', () async {
    final dir = Directory.systemTemp.createTempSync('sg_export_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final api = FakeAccountLifecycleApi();
    String? sealedPhrase;
    List<int>? sealedPayload;
    final service = SgDataExportService(
      api: api,
      clockMs: () => 1700000000000,
      exportDirectory: () async => dir,
      seal: (phrase, payload) async {
        sealedPhrase = phrase;
        sealedPayload = payload;
        return Uint8List.fromList(<int>[1, 2, 3, ...payload]);
      },
    );
    final result = await service.export(
      accessToken: 'at-1',
      phrase: 'word one two',
      username: 'ali_123',
    );
    expect(api.exportCalls, 1);
    expect(sealedPhrase, 'word one two');
    final document =
        jsonDecode(utf8.decode(sealedPayload!)) as Map<String, Object?>;
    expect(document['format'], 'sargoshi-data-export-v1');
    final summary = document['summary']! as String;
    expect(summary, contains('@ali_123'));
    expect(summary, contains('Linked devices: 2'));
    expect(summary, contains('Encrypted backup files: 1'));
    expect(summary, contains('Reports you submitted: 0'));
    expect(result.deviceCount, 2);
    expect(result.backupBlobCount, 1);
    expect(result.reportCount, 0);
    expect(result.backupTruncated, isFalse);
    final file = File(result.filePath);
    expect(file.existsSync(), isTrue);
    expect(await file.length(), 3 + sealedPayload!.length);
    expect(result.filePath, contains('sargoshi-export-ali_123-1700000000000.sgar'));
  });

  test('ACC-18 ALR-01 alert sync stores each server alert once and acks it', () async {
    final dir = Directory.systemTemp.createTempSync('sg_alert_sync');
    addTearDown(() => dir.deleteSync(recursive: true));
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: FileSgDatabaseKeyStore(dir),
      clockMs: () => 1700000000000,
    );
    await runtime.start();
    addTearDown(() async {
      await runtime.dispose();
    });
    final api = FakeAccountLifecycleApi()
      ..alerts = <SgServerAlert>[
        const SgServerAlert(
          id: 'row-1',
          alertId: 'ALR-01',
          payload: <String, Object?>{'device': 'Pixel'},
          createdAtMs: 1699999000000,
        ),
        const SgServerAlert(
          id: 'row-2',
          alertId: 'inactivity_reminder',
          payload: <String, Object?>{'days_left': 7},
          createdAtMs: 1699999100000,
        ),
      ];
    final added = await sgSyncServerAlerts(
      api: api,
      accessToken: 'at-1',
      runtime: runtime,
    );
    expect(added.map((alert) => alert.alertId), <String>[
      'ALR-01',
      'inactivity_reminder',
    ]);
    expect(api.acked, <String>['row-1', 'row-2']);
    final db = await runtime.database();
    var rows = await db.allSecurityAlerts();
    expect(rows.length, 2);
    expect(rows.map((row) => row.alertId), containsAll(<String>[
      'ALR-01',
      'inactivity_reminder',
    ]));
    final again = await sgSyncServerAlerts(
      api: api,
      accessToken: 'at-1',
      runtime: runtime,
    );
    expect(again, isEmpty);
    rows = await db.allSecurityAlerts();
    expect(rows.length, 2);

    await sgRecordWrongPinAlert(runtime);
    await sgRecordWrongPinAlert(runtime);
    rows = await db.allSecurityAlerts();
    expect(
      rows.where((row) => row.alertId == 'ALR-04').length,
      1,
      reason: 'ALR-04 is saved once per minute',
    );
  });
}
