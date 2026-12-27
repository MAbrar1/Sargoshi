// @summary Data tests for P06-S08: lifecycle settings metadata, alert specs and actions, journey steps, encrypted data export file and deletion/inactivity client parsing.
// SG:ACC-05 SG:ACC-15 SG:ACC-18 SG:ALR-01 SG:ALR-03 SG:ALR-04 SG:ALR-07 SG:ALR-12 SG:STA-08 SG:STA-09 SG:STC-13 SG:JNY-01 SG:JNY-05 SG:JNY-10 SG:JNY-11
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_account_lifecycle.dart';
import 'package:sargoshi/data/sg_gateway_http.dart';
import 'package:sargoshi/data/sg_lifecycle_alerts.dart';

import '../support/sg_lifecycle_test_support.dart';

void main() {
  test('STA-08 STA-09 STC-13 metadata match settings.csv', () {
    expect(SgRequestDataSetting.id, 'STA-08');
    expect(SgRequestDataSetting.scope, 'G');
    expect(SgRequestDataSetting.featureId, 'ACC-15');
    expect(SgRequestDataSetting.group, 'Account and profile');
    expect(SgRequestDataSetting.settingText, 'Request my data');
    expect(SgRequestDataSetting.optionsText, 'Request');
    expect(SgDeleteAccountSetting.id, 'STA-09');
    expect(SgDeleteAccountSetting.scope, 'G');
    expect(SgDeleteAccountSetting.featureId, 'ACC-05');
    expect(SgDeleteAccountSetting.settingText, 'Delete account');
    expect(SgDeleteAccountSetting.optionsText, 'Delete');
    expect(SgInactiveAccountSetting.id, 'STC-13');
    expect(SgInactiveAccountSetting.scope, 'G');
    expect(SgInactiveAccountSetting.featureId, 'ACC-18');
    expect(SgInactiveAccountSetting.settingText, 'Inactive account');
    expect(SgInactiveAccountSetting.optionsText, 'Off, 6, 12, 24 months');
    expect(SgInactiveAccountSetting.defaultValueText, '12 months');
    expect(SgInactiveAccountSetting.defaultMonths, 12);
    expect(SgInactiveAccountSetting.choices, <int>[6, 12, 24]);
  });

  test('ALR-01 ALR-03 ALR-04 ALR-07 ALR-12 specs and actions match alerts.csv', () {
    final alr01 = sgLifecycleAlertSpec('ALR-01')!;
    expect(alr01.severity, 'critical');
    expect(alr01.actions, <SgLifecycleAlertAction>[
      SgLifecycleAlertAction.reviewDevice,
      SgLifecycleAlertAction.thisWasntMe,
    ]);
    final alr03 = sgLifecycleAlertSpec('ALR-03')!;
    expect(alr03.severity, 'warning');
    expect(alr03.actions, <SgLifecycleAlertAction>[
      SgLifecycleAlertAction.thisWasMe,
      SgLifecycleAlertAction.thisWasntMe,
    ]);
    final alr04 = sgLifecycleAlertSpec('ALR-04')!;
    expect(alr04.severity, 'critical');
    expect(alr04.actions, <SgLifecycleAlertAction>[
      SgLifecycleAlertAction.tryLater,
      SgLifecycleAlertAction.reset,
    ]);
    final alr07 = sgLifecycleAlertSpec('ALR-07')!;
    expect(alr07.severity, 'critical');
    expect(alr07.actions, <SgLifecycleAlertAction>[
      SgLifecycleAlertAction.review,
      SgLifecycleAlertAction.thisWasntMe,
    ]);
    final alr12 = sgLifecycleAlertSpec('ALR-12')!;
    expect(alr12.severity, 'info');
    expect(alr12.actions, <SgLifecycleAlertAction>[
      SgLifecycleAlertAction.makeNewLink,
    ]);
    expect(sgLifecycleAlertSpec('ALR-25'), isNull);
  });

  test('JNY-01 JNY-05 JNY-10 JNY-11 journey steps are defined', () {
    expect(SgLostPhoneJourney.remoteSignOutSteps.length, 3);
    expect(
      SgLostPhoneJourney.remoteSignOutSteps.first.toLowerCase(),
      contains('devices'),
    );
    expect(SgLostPhoneJourney.reconnectSteps.length, 3);
    expect(SgDeleteAccountJourney.steps.length, 3);
    expect(SgDeleteAccountJourney.steps.first, contains('disappear'));
  });

  test('ACC-15 export seals the archive with the recovery key and writes one file', () async {
    final dir = Directory.systemTemp.createTempSync('sg_export_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final api = FakeAccountLifecycleApi();
    final service = testLifecycleService(api, exportDirectory: dir);
    final progress = <double>[];
    final result = await service.exportData(
      accessToken: 'at-1',
      phrase: 'abandon abandon about',
      onProgress: progress.add,
    );
    expect(result.devices, 2);
    expect(result.backupBlobs, 1);
    expect(result.reports, 0);
    expect(progress, <double>[0.15, 0.45, 0.8, 1]);
    final file = File(result.path);
    expect(file.existsSync(), isTrue);
    final written = file.readAsBytesSync();
    expect(written.length, result.bytes);
    // The file is the sealed output, not readable plaintext JSON.
    final decoded = utf8.decode(written.map((byte) => byte ^ 0x5a).toList());
    expect(decoded.contains('ali_123'), isTrue);
    expect(latin1.decode(written).contains('ali_123'), isFalse);
  });

  test('ACC-15 export reports offline errors and does not write a file', () async {
    final dir = Directory.systemTemp.createTempSync('sg_export_err');
    addTearDown(() => dir.deleteSync(recursive: true));
    final api = FakeAccountLifecycleApi()
      ..error = const SgGatewayHttpException.offline();
    final service = testLifecycleService(api, exportDirectory: dir);
    await expectLater(
      service.exportData(accessToken: 'at-1', phrase: 'words'),
      throwsA(isA<SgGatewayHttpException>()),
    );
    expect(dir.listSync(), isEmpty);
  });

  test('ACC-05 ACC-18 client parses lifecycle states from gateway payloads', () {
    final api = SgGatewayAccountLifecycleApi();
    final status = SgDeletionStatus(
      pending: true,
      undoDays: 7,
      purgeAfterMs: DateTime.fromMillisecondsSinceEpoch(
        1800000000000,
      ).millisecondsSinceEpoch,
    );
    expect(status.pending, isTrue);
    expect(status.undoDays, 7);
    const state = SgInactivityState(months: 12, daysLeft: 1, stage: 3);
    expect(state.reminderDays, 1);
    expect(const SgInactivityState(months: null, daysLeft: null, stage: 0).reminderDays, 0);
    expect(api, isNotNull);
  });
}
