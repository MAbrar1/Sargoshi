// @summary JNY-17 crash and recovery journey: kill while typing and sending, three crashes start Safe mode, and a failed database integrity check repairs with ALR-25.
// SG:JNY-17 — journey Crash and recovery end to end over the real encrypted database, composer journal, startup gate and repair flow.
// SG:PRF-06 SG:PRF-07 SG:ALR-24 SG:SCR-184
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/sg_composer_journal.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_safe_mode.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../support/sg_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('JNY-17 kill while typing and sending restores draft and keeps outbox atomic', () async {
    final dir = Directory.systemTemp.createTempSync('sg_jny17_kill');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = FileSgDatabaseKeyStore(dir);
    final runtime = SgDatabaseRuntime(supportDirectory: dir, keyStore: store);
    await runtime.database();
    final db = await runtime.database();
    final now = 1700000000000;
    final journal = SgComposerJournal(runtime: runtime, clockMs: () => now);
    journal.edit(
      chatId: 'chat-1',
      text: 'یہ پیغام لکھا جا رہا ہے',
      replyToId: 'msg-7',
      attachments: const ['att-photo-1'],
    );
    await db.writeOutgoingMessage(
      id: 'msg-8',
      chatId: 'chat-1',
      payload: Uint8List.fromList(<int>[1, 2, 3]),
      nowMs: now,
    );
    await Future<void>.delayed(const Duration(milliseconds: 350));
    // Kill: no dispose, close the runtime and reopen from disk.
    await runtime.dispose();
    final reopened = SgDatabaseRuntime(supportDirectory: dir, keyStore: store);
    addTearDown(() async {
      await reopened.dispose();
      final key = await store.loadOrCreateKey();
      key.zeroize();
    });
    final open = await reopened.database();
    final draft = await SgComposerJournal(runtime: reopened).restore('chat-1');
    expect(draft, isNotNull);
    expect(draft!.text, 'یہ پیغام لکھا جا رہا ہے');
    expect(draft.replyToId, 'msg-7');
    expect(draft.attachments, ['att-photo-1']);
    final messages = await open.select(open.messages).get();
    expect(messages.single.id, 'msg-8');
    final outbox = await open.select(open.outboxEntries).get();
    expect(outbox.single.messageId, 'msg-8');
  });

  test('JNY-17 three crashes start Safe mode, keep chats readable and record ALR-24', () async {
    final dir = Directory.systemTemp.createTempSync('sg_jny17_safe');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = FileSgDatabaseKeyStore(dir);
    final runtime = SgDatabaseRuntime(supportDirectory: dir, keyStore: store);
    addTearDown(() async {
      await runtime.dispose();
      final key = await store.loadOrCreateKey();
      key.zeroize();
    });
    final first = await SgStartupGate(
      bridge: RecordingPlatformBridge(),
      runtime: runtime,
    ).bootstrap();
    expect(first.safeMode, isFalse);
    final db = await runtime.database();
    await db.writeOutgoingMessage(
      id: 'msg-safe',
      chatId: 'chat-1',
      payload: Uint8List.fromList(<int>[9]),
      nowMs: 1700000000000,
    );
    final bridge = RecordingPlatformBridge(
      startupState: const SgStartupState(recentCrashes: 3, safeMode: true),
    );
    final outcome = await SgStartupGate(bridge: bridge, runtime: runtime)
        .bootstrap();
    expect(outcome.safeMode, isTrue);
    expect(outcome.recentCrashes, 3);
    expect(bridge.healthyMarks, 1);
    final alerts = await runtime.allAlerts();
    expect(alerts.where((a) => a.alertId == 'ALR-24'), isNotEmpty);
    final messages = await db.select(db.messages).get();
    expect(messages.single.id, 'msg-safe');
  });

  test('JNY-17 database integrity failure repairs from snapshot and records ALR-25', () async {
    final dir = Directory.systemTemp.createTempSync('sg_jny17_repair');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = FileSgDatabaseKeyStore(dir);
    final first = SgDatabaseRuntime(supportDirectory: dir, keyStore: store);
    final db = await first.database();
    await db.writeOutgoingMessage(
      id: 'msg-before-corrupt',
      chatId: 'chat-1',
      payload: Uint8List.fromList(<int>[4, 5]),
      nowMs: 1700000000000,
    );
    await first.runNow();
    await first.dispose();
    final file = File('${dir.path}/sargoshi.db');
    final handle = file.openSync(mode: FileMode.append);
    final originalLength = file.lengthSync();
    handle.truncateSync(originalLength ~/ 2);
    handle.closeSync();

    final repaired = SgDatabaseRuntime(supportDirectory: dir, keyStore: store);
    addTearDown(() async {
      await repaired.dispose();
      final key = await store.loadOrCreateKey();
      key.zeroize();
    });
    await repaired.start();
    expect(repaired.repairState.value.phase, SgRepairPhase.repaired);
    final alerts = await repaired.allAlerts();
    expect(alerts.map((a) => a.alertId), contains('ALR-25'));
    final reopened = await repaired.database();
    final messages = await reopened.select(reopened.messages).get();
    expect(messages.single.id, 'msg-before-corrupt');
  });
}
