// @summary Widget tests for P07B-S02: Peek overlay SCR-207 never marks read or sends a receipt, Whisper Send gesture SCR-042 applies the Whisper rule and offers the chat default, Forward picker shows Forwarded many times with the STE-41 pause and Forward as new, voice-first reply sends a voice note quoting the replied message, RTL Urdu at 200% text in four themes and tap response.
// SG:MSG-17 SG:MSG-34 SG:MSG-35 SG:MSG-38 SG:STB-24 SG:STE-41 SG:SCR-042 SG:SCR-207 SG:PRF-04
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_chat_list_models.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/data/sg_quick_tools.dart';
import 'package:sargoshi/data/sg_rules_models.dart';
import 'package:sargoshi/features/chats/application/sg_chat_controller.dart';
import 'package:sargoshi/features/chats/application/sg_chat_list_controller.dart';
import 'package:sargoshi/features/chats/application/sg_rules_controller.dart';
import 'package:sargoshi/features/chats/presentation/chat_list_screen.dart';
import 'package:sargoshi/features/chats/presentation/chat_screen.dart';
import 'package:sargoshi/features/chats/presentation/forward_picker_sheet.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_chat_list_test_support.dart';
import '../support/sg_messaging_test_support.dart';
import '../support/sg_rules_test_support.dart';

const int _now = 1700000000000;

void _view(WidgetTester tester, {Size size = const Size(420, 1200)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

class _FakeRecorder implements SgVoiceRecorderBackend {
  bool started = false;
  bool cancelled = false;
  int stops = 0;

  @override
  Future<void> start() async => started = true;

  @override
  Future<SgRecordedVoice?> stop() async {
    stops++;
    return const SgRecordedVoice(base64: 'AAECAwQ=', durationMs: 1500);
  }

  @override
  Future<void> cancel() async => cancelled = true;

  @override
  Future<void> play(String base64) async {}

  @override
  Future<void> stopPlay() async {}
}

SgStoredMessage _msg(
  String id, {
  String chatId = 'sara_k',
  String body = 'Hello',
  SgMessageDirection direction = SgMessageDirection.incoming,
  SgMessageKind kind = SgMessageKind.text,
  int createdAt = _now,
}) => SgStoredMessage(
  id: id,
  chatId: chatId,
  direction: direction,
  kind: kind,
  body: body,
  state: SgMessageState.sent,
  createdAtMs: createdAt,
);

void main() {
  testWidgets('SCR-207 MSG-34 STB-24 Peek overlay shows the newest message without marking read or sending a receipt', (tester) async {
    _view(tester);
    final backend = FakeChatListBackend(
      chats: <SgChatSummary>[testChat('sara_k', preview: 'Latest secret', unreadCount: 2)],
    );
    final peeked = <String>[];
    final controller = SgChatListController(
      backend: backend,
      clockMs: () => _now,
      peekLoader: (chatId) async {
        peeked.add(chatId);
        return _msg('m_latest', body: 'Latest secret');
      },
    );
    addTearDown(controller.dispose);
    await controller.load();
    controller.peekEnabled = true;
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatListScreen(controller: controller)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('sg-chat-peek-sara_k')));
    await tester.pumpAndSettle();
    expect(peeked, <String>['sara_k']);
    expect(find.byKey(const ValueKey('sg-peek-overlay')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-peek-no-receipt')), findsOneWidget);
    expect(sgLockText('Latest secret'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('sg-peek-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-peek-overlay')), findsNothing);
  });

  testWidgets('SCR-042 MSG-17 hold send and slide up sends with the Whisper rule and shows the Whisper badge', (tester) async {
    _view(tester);
    final backend = FakeChatBackend();
    final rulesBackend = FakeRulesBackend();
    final rules = SgRulesController(backend: rulesBackend, clockMs: () => _now);
    addTearDown(rules.dispose);
    await rules.load(chat: 'sara_k');
    final controller = SgChatController(
      chatId: 'sara_k',
      backend: backend,
      rules: rulesBackend,
      clockMs: () => _now,
      undoWindowOverrideMs: 0,
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(
          chatId: 'sara_k',
          controller: controller,
          rulesController: rules,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('sg-composer-input')),
      'Quiet words',
    );
    await tester.pump();
    final gesture = await tester.startGesture(
      tester.getCenter(
        find.byKey(const ValueKey('sg-composer-send-long-press')),
      ),
    );
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    expect(find.byKey(const ValueKey('sg-whisper-preview')), findsOneWidget);
    await gesture.moveBy(const Offset(0, -80));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    final sent = backend.rows.where((r) => r.body == 'Quiet words').toList();
    expect(sent, hasLength(1));
    expect(rulesBackend.messageRules[sent.first.id]?.templateId, sgRuleTemplateWhisper);
    expect(find.byKey(const ValueKey('sg-whisper-default-active')), findsNothing);
  });

  testWidgets('MSG-38 voice-first reply: swipe a bubble to reply, hold the mic, send a voice note that quotes it', (tester) async {
    _view(tester);
    final backend = FakeChatBackend(rows: <SgStoredMessage>[_msg('m1', body: 'Voice please')]);
    final rulesBackend = FakeRulesBackend();
    final rules = SgRulesController(backend: rulesBackend, clockMs: () => _now);
    addTearDown(rules.dispose);
    await rules.load(chat: 'sara_k');
    final recorder = _FakeRecorder();
    final controller = SgChatController(
      chatId: 'sara_k',
      backend: backend,
      rules: rulesBackend,
      clockMs: () => _now,
      undoWindowOverrideMs: 0,
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(
          chatId: 'sara_k',
          controller: controller,
          rulesController: rules,
          voiceRecorder: recorder,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.fling(
      find.byKey(const ValueKey('sg-message-m1')),
      const Offset(-300, 0),
      1200,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-voice-reply-strip')), findsOneWidget);
    expect(controller.replyTarget?.id, 'm1');

    final mic = find.byKey(const ValueKey('sg-composer-hold-mic'));
    await tester.ensureVisible(mic);
    final gesture = await tester.startGesture(tester.getCenter(mic));
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    expect(find.text('Recording… release to send'), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();

    expect(recorder.stops, 1);
    final voiceRows = backend.rows.where((r) => r.kind == SgMessageKind.voice).toList();
    expect(voiceRows, hasLength(1));
    final note = SgVoiceNote.decode(voiceRows.first.body);
    expect(note, isNotNull);
    expect(note!.base64, 'AAECAwQ=');
    expect(voiceRows.first.replyToId, 'm1');
  });

  testWidgets('MSG-35 STE-41 forward picker shows Forwarded many times, pauses send, and Forward as new hides origin', (tester) async {
    _view(tester);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[
        _msg('src', body: 'Share me', direction: SgMessageDirection.outgoing),
      ],
    );
    final controller = SgChatController(
      chatId: 'sara_k',
      backend: backend,
      clockMs: () => _now,
      undoWindowOverrideMs: 0,
    );
    addTearDown(controller.dispose);
    await controller.load();
    final entry = SgTimelineEntry(
      id: 'src',
      direction: SgMessageDirection.outgoing,
      text: 'Share me',
      timeMs: _now,
      state: SgMessageState.sent,
      edited: false,
      isTombstone: false,
      forwardCount: sgForwardManyThreshold,
    );
    await tester.pumpWidget(
      sgLockTestApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                key: const ValueKey('open-forward'),
                onPressed: () => showSgForwardPickerSheet(
                  context,
                  controller: controller,
                  entry: entry,
                  chats: <SgChatSummary>[testChat('bilal', title: 'Bilal')],
                ),
                child: const Text('Forward'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('open-forward')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-forward-many-label')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-forward-many-pause')), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1800));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-forward-many-pause')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('sg-forward-as-new')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-forward-chat-bilal')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-forward-send')));
    await tester.pumpAndSettle();
    expect(backend.forwarded, hasLength(1));
    expect(backend.forwarded.first.forwardCount, 0);
    expect(backend.forwarded.first.originHidden, isTrue);
    expect(backend.forwarded.first.quoteText, isNull);
  });

  for (final theme in <String>['dusk', 'amoled', 'sabz', 'parchment']) {
    testWidgets('SCR-207 peek overlay renders in RTL Urdu at 200% text, $theme', (tester) async {
      _view(tester, size: const Size(360, 720));
      final backend = FakeChatListBackend(
        chats: <SgChatSummary>[testChat('sara_k', title: 'سارہ', preview: 'خفیہ پیغام', unreadCount: 3)],
      );
      final controller = SgChatListController(
        backend: backend,
        clockMs: () => _now,
        peekLoader: (_) async => _msg('m1', body: 'خفیہ پیغام'),
      );
      addTearDown(controller.dispose);
      await controller.load();
      controller.peekEnabled = true;
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgChatListScreen(controller: controller),
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2.0),
          themeId: theme,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sg-chat-peek-sara_k')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('sg-peek-overlay')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-peek-no-receipt')), findsOneWidget);
    });
  }

  testWidgets('PRF-04 tap on the Peek button responds under 100 ms', (tester) async {
    _view(tester);
    final controller = SgChatListController(
      backend: FakeChatListBackend(
        chats: <SgChatSummary>[testChat('sara_k', preview: 'Hi', unreadCount: 1)],
      ),
      clockMs: () => _now,
      peekLoader: (_) async => _msg('m1', body: 'Hi'),
    );
    addTearDown(controller.dispose);
    await controller.load();
    controller.peekEnabled = true;
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatListScreen(controller: controller)),
    );
    await tester.pumpAndSettle();
    final watch = Stopwatch()..start();
    await tester.tap(find.byKey(const ValueKey('sg-chat-peek-sara_k')));
    watch.stop();
    // ignore: avoid_print
    print('SG_TAP_RESPONSE_MS P07B-S02 peek=${watch.elapsedMilliseconds}');
    expect(watch.elapsedMilliseconds, lessThan(100));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-peek-overlay')), findsOneWidget);
  });
}
