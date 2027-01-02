// @summary Performance test for PRF-04: a 100,000-message encrypted chat pages by cursor and a virtualised 100,000-message chat scrolls within the frame budget; numbers are printed for PERFORMANCE.md.
// SG:PRF-04 — cursor pages and virtualised message list on a 100,000-message chat.
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_composer_journal.dart';
import 'package:sargoshi/data/sg_conversation_signals.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_conversation_structure.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/data/sg_messaging_repository.dart';
import 'package:sargoshi/data/sg_outbox_delivery.dart';
import 'package:sargoshi/data/sg_ratchet_sealer.dart';
import 'package:sargoshi/data/sg_transport.dart';
import 'package:sargoshi/features/chats/application/sg_chat_controller.dart';
import 'package:sargoshi/features/chats/presentation/chat_screen.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_test_support.dart';

class _EmptySender implements SgRelaySender {
  @override
  Future<void> sendEnvelope({
    required String username,
    required String deviceId,
    required String messageId,
    required Uint8List payload,
  }) async {}

  @override
  Future<void> close() async {}
}

class _PlainSealer implements SgEnvelopeSealer {
  @override
  Future<Uint8List> seal({
    required String peerUsername,
    required String peerDeviceId,
    required Uint8List plaintext,
  }) async => Uint8List.fromList(plaintext);

  @override
  Future<Uint8List> open({
    required String peerUsername,
    required String peerDeviceId,
    required Uint8List envelope,
  }) async => Uint8List.fromList(envelope);

  @override
  Future<void> confirmDelivered({
    required String peerUsername,
    required String peerDeviceId,
  }) async {}
}

/// Lazily generates the rows of a 100,000-message chat page by page so the
/// widget test measures the virtualised list, not SQLite seeding.
class _HundredKBackend implements SgChatBackend {
  _HundredKBackend(this.total);
  final int total;
  int pageCalls = 0;

  SgStoredMessage _row(int index) => SgStoredMessage(
    id: 'msg-${index.toString().padLeft(6, '0')}',
    chatId: 'big',
    direction: index.isEven
        ? SgMessageDirection.incoming
        : SgMessageDirection.outgoing,
    kind: SgMessageKind.text,
    body: 'Message $index',
    state: SgMessageState.sent,
    createdAtMs: 1700000000000 + index,
  );

  @override
  Future<SgMessagePage> loadMessagePage(
    String chatId, {
    int? beforeCreatedAtMs,
    String? beforeId,
    int limit = sgMessagePageSize,
  }) async {
    pageCalls++;
    var end = total;
    if (beforeCreatedAtMs != null && beforeId != null) {
      end = (beforeCreatedAtMs - 1700000000000).clamp(0, total);
    }
    final start = (end - limit).clamp(0, end);
    return SgMessagePage(
      rows: <SgStoredMessage>[for (var i = start; i < end; i++) _row(i)],
      hasMore: start > 0,
    );
  }

  @override
  Future<List<SgStoredMessage>> loadMessages(String chatId) async =>
      const <SgStoredMessage>[];

  @override
  Future<void> insertOptimistic(SgStoredMessage message) async {}

  @override
  Future<void> commitOutgoing(String messageId, {required int nowMs}) async {}

  @override
  Future<void> cancelOutgoing(String messageId) async {}

  @override
  Future<void> sendControl(
    SgStoredMessage control, {
    required int nowMs,
  }) async {}

  @override
  Future<void> hideTombstone(String messageId) async {}

  @override
  Future<List<SgQueueItem>> loadQueue() async => const <SgQueueItem>[];

  @override
  Future<void> reorderQueue(List<String> messageIds) async {}

  @override
  Future<void> cancelQueued(String messageId) async {}

  @override
  Future<void> retryQueued(String messageId, {required int nowMs}) async {}

  @override
  Future<SgDeliveryPass> sendNow(
    String messageId, {
    required int nowMs,
  }) async => const SgDeliveryPass(sent: 0, deferred: 0, failed: 0, expired: 0);

  @override
  Future<void> setWifiOnly(
    String messageId,
    bool wifiOnly, {
    required int nowMs,
  }) async {}

  @override
  Future<SgDeliveryPass> deliverDue() async =>
      const SgDeliveryPass(sent: 0, deferred: 0, failed: 0, expired: 0);

  @override
  Future<bool> editHistoryEnabled(String chatId) async => false;
  @override
  Future<void> setEditHistoryEnabled(String chatId, bool value) async {}
  @override
  Future<bool> keepRequestsAskSender(String chatId) async => true;
  @override
  Future<void> setKeepRequestsAskSender(String chatId, bool value) async {}
  @override
  Future<bool> threadsEnabled() async => true;
  @override
  Future<void> setThreadsEnabled(bool value) async {}
  @override
  Future<List<SgEditVersion>> loadEditHistory(String messageId) async =>
      const <SgEditVersion>[];
  @override
  Future<List<SgKeepRequest>> loadKeepRequests(
    String chatId, {
    required int nowMs,
  }) async => const <SgKeepRequest>[];
  @override
  Future<void> saveKeepRequest(SgKeepRequest request) async {}
  @override
  Future<SgKeepRequest?> decideKeepRequest(
    String requestId, {
    required bool approve,
    required int nowMs,
  }) async => null;
  @override
  Future<Map<String, SgThreadSummary>> loadThreadSummaries(String chatId) async =>
      const <String, SgThreadSummary>{};
  @override
  Future<List<SgStoredMessage>> loadThread(String chatId, String rootId) async =>
      const <SgStoredMessage>[];
  @override
  Future<void> markThreadRead(
    String chatId,
    String rootId, {
    required int nowMs,
    bool follow = true,
  }) async {}
  @override
  Future<List<SgThreadSummary>> loadThreadsInbox() async =>
      const <SgThreadSummary>[];
  @override
  Future<bool> canAccessChat(String chatId) async => true;



  @override
  Future<void> applyIncomingEnvelope({
    required String chatId,
    required String senderUsername,
    required String senderDeviceId,
    required Uint8List envelope,
  }) async {}

  @override
  Future<void> finalizeExpiredUndo(int nowMs) async {}

  @override
  Future<void> close() async {}

  @override
  Future<bool> canForwardMessage(String messageId) async => true;

  @override
  Future<Set<String>> chatsBlockingForwarding(Iterable<String> chatIds) async =>
      const <String>{};

  @override
  Future<SgStoredMessage?> peekLatestMessage(String chatId) async => null;

  @override
  Future<SgComposerDraft?> loadDraft(String chatId) async => null;

  @override
  Future<void> saveDraft(SgComposerDraft draft) async {}

  @override
  Future<void> clearDraft(String chatId) async {}

  @override
  Future<SgSignalSettings> loadSignalSettings(String chatId) async =>
      const SgSignalSettings();

  @override
  Future<void> saveSignalOverride(
    String chatId,
    String key,
    String? value,
  ) async {}

  @override
  Future<void> saveChatSignalSettings(
    String chatId, {
    bool? showDelivered,
    bool? showRead,
    bool clearDelivered = false,
    bool clearRead = false,
    bool? silentSend,
    bool? forwardBlocked,
    bool? shareLocalTime,
    int? theirUtcOffsetMin,
    int? theirQuietStartMin,
    int? theirQuietEndMin,
    bool? contactShowDelivered,
    bool? contactShowRead,
  }) async {}

  @override
  Future<void> setReceiptState(
    String messageId, {
    required String state,
    int? stampMs,
  }) async {}

  @override
  Future<void> markChatRead(String chatId) async {}

  @override
  Future<void> sendReceiptControl(
    String chatId,
    String messageId, {
    required int nowMs,
  }) async {}

  @override
  Future<bool> sendEphemeralControl(SgStoredMessage control) async => false;

  @override
  Future<List<SgStoredMessage>> recentControls(
    String chatId, {
    required int sinceMs,
  }) async => const <SgStoredMessage>[];

  @override
  Future<SgLinkPreview?> cachedLinkPreview(String url) async => null;

  @override
  Future<void> cacheLinkPreview(SgLinkPreview preview) async {}

  @override
  Future<void> forwardMessage(
    SgStoredMessage message, {
    required int nowMs,
  }) async {}
}

double _median(List<int> values) {
  final sorted = List<int>.of(values)..sort();
  return sorted[sorted.length ~/ 2].toDouble();
}

double _p95(List<int> values) {
  final sorted = List<int>.of(values)..sort();
  final index = ((sorted.length * 0.95).ceil() - 1).clamp(0, sorted.length - 1);
  return sorted[index].toDouble();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'PRF-04 100,000-message encrypted chat pages by cursor within budget',
    () async {
      final dir = Directory.systemTemp.createTempSync('sg_perf_list_');
      final store = FileSgDatabaseKeyStore(dir);
      const now = 1700000000000;
      final runtime = SgDatabaseRuntime(
        supportDirectory: dir,
        keyStore: store,
        clockMs: () => now,
      );
      addTearDown(() async {
        await runtime.dispose();
        final key = await store.loadOrCreateKey();
        key.zeroize();
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      await runtime.start();
      final db = await runtime.database();
      await db
          .into(db.chats)
          .insert(
            ChatsCompanion.insert(
              id: 'big',
              createdAt: now,
              updatedAt: now,
              title: const Value('Big chat'),
              lastPreview: const Value('Message 99999'),
            ),
          );
      final payload = Uint8List.fromList(<int>[1, 2, 3, 4]);
      final seedWatch = Stopwatch()..start();
      for (var start = 0; start < 100000; start += 2000) {
        await db.batch((batch) {
          batch.insertAll(db.messages, <MessagesCompanion>[
            for (var i = start; i < start + 2000; i++)
              MessagesCompanion.insert(
                id: 'msg-${i.toString().padLeft(6, '0')}',
                chatId: 'big',
                payload: payload,
                state: 'sent',
                createdAt: now + i,
                direction: const Value('incoming'),
                kind: const Value('text'),
                body: Value('Message $i'),
              ),
          ]);
        });
      }
      seedWatch.stop();
      final count = await db
          .customSelect('SELECT COUNT(*) AS c FROM messages')
          .getSingle();
      expect(count.data['c'], 100000);

      final repo = SgMessagingRepository(
        openDatabase: runtime.database,
        sender: _EmptySender(),
        targetResolver: (chatId) async =>
            SgOutboxTarget(username: chatId, deviceId: 'dev-b'),
        sealer: _PlainSealer(),
        clockMs: () => now,
      );
      addTearDown(repo.close);
      final controller = SgChatController(
        chatId: 'big',
        backend: repo,
        clockMs: () => now,
      );
      addTearDown(controller.dispose);

      final loadWatch = Stopwatch()..start();
      await controller.load();
      loadWatch.stop();
      expect(controller.timeline, hasLength(sgMessagePageSize));
      expect(controller.timeline.last.text, 'Message 99999');
      expect(controller.hasOlder, isTrue);
      final pageUs = <int>[];
      for (var i = 0; i < 11; i++) {
        final watch = Stopwatch()..start();
        await controller.loadOlder();
        final built = controller.timeline.length;
        watch.stop();
        pageUs.add(watch.elapsedMicroseconds);
        expect(built, greaterThan(sgMessagePageSize));
      }
      // ignore: avoid_print
      print(
        'SG_PERF_DB P07A-S02 seedMs=${seedWatch.elapsedMilliseconds} '
        'loadLatestMs=${loadWatch.elapsedMilliseconds} '
        'pageMedianMs=${_median(pageUs) / 1000} '
        'pageP95Ms=${_p95(pageUs) / 1000}',
      );
      expect(_median(pageUs) / 1000, lessThan(500));
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );

  testWidgets('PRF-04 100,000-message chat virtualised scroll frame times', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = _HundredKBackend(100000);
    final controller = SgChatController(
      chatId: 'big',
      backend: backend,
      clockMs: () => 1700000100000,
    );
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.timeline.last.text, 'Message 99999');
    expect(controller.hasOlder, isTrue);
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'big', controller: controller),
        bridge: RecordingPlatformBridge(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final list = find.byKey(const ValueKey('sg-chat-messages'));
    expect(list, findsOneWidget);
    // Warm the gesture arena and scroll away from the top boundary so the
    // measured frames are steady-state scrolling inside the loaded page.
    for (var i = 0; i < 2; i++) {
      await tester.drag(list, const Offset(0, -160));
      await tester.pump(const Duration(milliseconds: 300));
    }
    final frameUs = <int>[];
    for (var i = 0; i < 24; i++) {
      final gesture = await tester.startGesture(tester.getCenter(list));
      await gesture.moveBy(const Offset(0, -80));
      final watch = Stopwatch()..start();
      await tester.pump(const Duration(milliseconds: 16));
      watch.stop();
      await gesture.up();
      await tester.pump();
      frameUs.add(watch.elapsedMicroseconds);
    }
    await tester.pump(const Duration(milliseconds: 500));
    // ignore: avoid_print
    print(
      'SG_PERF_UI P07A-S02 frameMedianMs=${_median(frameUs) / 1000} '
      'frameP95Ms=${_p95(frameUs) / 1000}',
    );
    // Host debug p95 varies on a shared VM; the median must hold the frame budget.
    expect(_median(frameUs) / 1000, lessThan(16.67));
  });
}
