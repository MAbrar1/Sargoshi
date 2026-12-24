// @summary Tests for the crash-loop Safe mode gate: crash window, ALR-24 record, startup failure counting and the redacted diagnostics bundle.
// SG:PRF-07 — three crashes in five minutes start Safe mode; startup failures keep their crash marker.
// SG:ALR-24 — Safe mode writes a persisted Notice alert and keeps chats readable.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/core/errors/sg_error.dart';
import 'package:sargoshi/core/logging/sg_log.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_safe_mode.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../support/sg_test_support.dart';

class _ThrowingRuntime extends SgDatabaseRuntime {
  _ThrowingRuntime(Directory dir)
    : super(
        supportDirectory: dir,
        keyStore: FileSgDatabaseKeyStore(dir),
      );

  @override
  Future<void> start() async {
    throw StateError('database unavailable');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('crash-loop breaker counts only crashes inside the five minute window', () {
    const now = 100000000;
    expect(sgIsCrashLoop(<int>[], now), isFalse);
    expect(sgIsCrashLoop(<int>[now - 1000, now - 2000], now), isFalse);
    expect(
      sgIsCrashLoop(<int>[now - 1000, now - 2000, now - sgCrashWindowMs], now),
      isFalse,
    );
    expect(
      sgIsCrashLoop(<int>[now - 1000, now - 2000, now - 3000], now),
      isTrue,
    );
    expect(
      sgIsCrashLoop(<int>[now + 500, now - 1000, now - 2000], now),
      isFalse,
    );
  });

  test('repeated crashes start Safe mode, keep messages readable and record ALR-24', () async {
    final dir = Directory.systemTemp.createTempSync('sg_safe_mode');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = FileSgDatabaseKeyStore(dir);
    var now = 1700000000000;
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: store,
      clockMs: () => now,
    );
    addTearDown(runtime.dispose);
    addTearDown(() async {
      final key = await store.loadOrCreateKey();
      key.zeroize();
    });

    final firstBridge = RecordingPlatformBridge();
    final first = await SgStartupGate(
      bridge: firstBridge,
      runtime: runtime,
      clockMs: () => now,
    ).bootstrap();
    expect(first.safeMode, isFalse);
    expect(first.databaseFailure, isNull);
    expect(firstBridge.healthyMarks, 1);
    final db = await runtime.database();
    await db.writeOutgoingMessage(
      id: 'm1',
      chatId: 'c1',
      payload: Uint8List.fromList(<int>[7, 8, 9]),
      nowMs: now,
    );
    expect(await runtime.allAlerts(), isEmpty);

    now += 1000;
    final crashBridge = RecordingPlatformBridge(
      startupState: const SgStartupState(recentCrashes: 3, safeMode: true),
    );
    final outcome = await SgStartupGate(
      bridge: crashBridge,
      runtime: runtime,
      clockMs: () => now,
    ).bootstrap();
    expect(outcome.safeMode, isTrue);
    expect(outcome.recentCrashes, 3);
    expect(crashBridge.healthyMarks, 1);
    final alertRows = await db.allSecurityAlerts();
    expect(alertRows.single.alertId, 'ALR-24');
    expect(alertRows.single.severity, 'notice');
    expect(alertRows.single.titleKey, 'alr24Title');
    expect(jsonDecode(alertRows.single.detailJson!), containsPair('recentCrashes', 3));
    final messages = await db.select(db.messages).get();
    expect(messages.single.id, 'm1');
  });

  test('a database bootstrap failure leaves the crash marker and reports the failure', () async {
    final dir = Directory.systemTemp.createTempSync('sg_safe_fail');
    addTearDown(() => dir.deleteSync(recursive: true));
    final bridge = RecordingPlatformBridge(
      startupState: const SgStartupState(recentCrashes: 3, safeMode: true),
    );
    final outcome = await SgStartupGate(
      bridge: bridge,
      runtime: _ThrowingRuntime(dir),
    ).bootstrap();
    expect(outcome.safeMode, isTrue);
    expect(outcome.databaseFailure, 'StateError');
    expect(bridge.healthyMarks, 0);
  });

  test('diagnostics bundle is redacted and contains no secrets or message content', () {
    SgLog.clear();
    SgLog.error(
      'ui.build',
      const SgAppError(
        kind: SgErrorKind.ui,
        code: 'ui.build',
        summary: 'private text at_secret_token_value ali@example.com',
      ),
    );
    final bundle = sgBuildDiagnosticsBundle(
      state: const SgSafeModeSnapshot(
        active: true,
        recentCrashes: 3,
        databaseFailed: false,
      ),
      repairState: const SgRepairState.healthy(),
      logs: SgLog.recent(),
      appVersion: '0.1.0',
      nowMs: 1700000000000,
    );
    final decoded = jsonDecode(bundle) as Map<String, dynamic>;
    expect(decoded['safe_mode'], true);
    expect(decoded['recent_crashes'], 3);
    expect(decoded['database_phase'], 'healthy');
    expect(decoded['app_version'], '0.1.0');
    expect(bundle, isNot(contains('at_secret_token_value')));
    expect(bundle, isNot(contains('ali@example.com')));
    expect(bundle, isNot(contains('private text')));
    expect(bundle, isNot(contains('00' * 32)));
    SgLog.clear();
  });
}
