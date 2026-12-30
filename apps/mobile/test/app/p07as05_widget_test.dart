// @summary Widget tests for P07A-S05: schedule sheet presets, capsule, offline error and retry, cancel; reminder sheet save, snooze and cancel; message info SCR-033 states, 50 and 51 members, STE-15 switch; wallpaper and per-chat accent with reset; tape response, RTL Urdu at 200% text, semantics and four themes.
// SG:MSG-11 SG:MSG-12 SG:MSG-13 SG:MSG-15 STE-14 STE-15 SCR-033
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_gateway_http.dart';
import 'package:sargoshi/data/sg_message_info.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/data/sg_wallpapers.dart';
import 'package:sargoshi/features/chats/application/sg_chat_controller.dart';
import 'package:sargoshi/features/chats/presentation/chat_appearance_widgets.dart';
import 'package:sargoshi/features/chats/presentation/chat_screen.dart';
import 'package:sargoshi/features/chats/presentation/message_info_sheet.dart';
import 'package:sargoshi/features/chats/presentation/schedule_sheet.dart';
import 'package:sargoshi/l10n/generated/app_localizations.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_messaging_test_support.dart';
import '../support/sg_scheduling_test_support.dart';

const int _now = 1700000050000;

SgStoredMessage _row(
  String id,
  String body, {
  SgMessageDirection direction = SgMessageDirection.incoming,
  int createdAt = 1700000000000,
  int? opensAtMs,
}) => SgStoredMessage(
  id: id,
  chatId: 'sara_k',
  direction: direction,
  kind: SgMessageKind.text,
  body: body,
  state: SgMessageState.sent,
  createdAtMs: createdAt,
  opensAtMs: opensAtMs,
);

Future<SgChatController> _controller(
  FakeChatBackend backend,
  FakeSchedulingBackend scheduling, {
  SgPlatformBridge? bridge,
}) async {
  final controller = SgChatController(
    chatId: 'sara_k',
    backend: backend,
    scheduling: scheduling,
    bridge: bridge,
    clockMs: () => _now,
  );
  addTearDown(controller.dispose);
  await controller.load();
  return controller;
}

SgTimelineEntry _entry({
  String id = 'm1',
  SgMessageDirection direction = SgMessageDirection.outgoing,
  String text = 'Salam, this is a long message for info',
}) => SgTimelineEntry(
  id: id,
  direction: direction,
  text: text,
  timeMs: 1700000000000,
  state: SgMessageState.sent,
  edited: false,
  isTombstone: false,
);

SgMessageInfo _info({required int members}) => sgBuildMessageInfo(
  messageId: 'm1',
  sentAtMs: 1700000000000,
  members: <SgMemberReceipt>[
    for (var i = 1; i <= members; i++)
      SgMemberReceipt(
        memberId: 'u$i',
        deliveredAtMs: 1700000001000 + i,
        readAtMs: i.isEven ? 1700000002000 + i : null,
      ),
  ],
  totalMembers: members,
);

void main() {
  testWidgets('MSG-11 schedule sheet shows presets, time-zone note, capsule, offline error with retry and cancel', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend();
    final scheduling = FakeSchedulingBackend();
    final controller = await _controller(backend, scheduling);
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'sara_k', controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('sg-chat-schedule-button')),
      findsOneWidget,
    );
    // Warm the sheet route with one open and close before timing the tap.
    await tester.tap(find.byKey(const ValueKey('sg-chat-schedule-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-bottom-sheet-close')).last);
    await tester.pumpAndSettle();
    final watch = Stopwatch()..start();
    await tester.tap(find.byKey(const ValueKey('sg-chat-schedule-button')));
    watch.stop();
    // ignore: avoid_print
    print('SG_TAP_RESPONSE_MS P07A-S05 ${watch.elapsedMilliseconds}');
    expect(watch.elapsedMilliseconds, lessThan(100));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-schedule-sheet')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-schedule-preset-tonight')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('sg-schedule-preset-tomorrowMorning')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('sg-schedule-preset-afterFajr')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('sg-schedule-timezone')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-schedule-empty')), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('sg-schedule-text')),
      'See you tonight',
    );
    await tester.tap(find.byKey(const ValueKey('sg-schedule-preset-tomorrowMorning')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sg-schedule-capsule')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sg-schedule-confirm')));
    await tester.pumpAndSettle();
    expect(scheduling.scheduleCalls, 1);
    expect(find.byKey(const ValueKey('sg-schedule-sheet')), findsNothing);
    final saved = scheduling.scheduledList.single;
    expect(saved.body, 'See you tonight');
    expect(saved.capsule, isTrue);
    expect(saved.opensAtMs, isNotNull);
    expect(saved.releaseAtMs, _now);

    // Offline error with retry, then cancel the scheduled row.
    await tester.tap(find.byKey(const ValueKey('sg-chat-schedule-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('sg-schedule-text')),
      'Later message',
    );
    scheduling.scheduleError = const SgGatewayHttpException.offline();
    await tester.tap(find.byKey(const ValueKey('sg-schedule-confirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-schedule-error')), findsOneWidget);
    expect(find.text('You are offline. Connect to schedule this message.'), findsOneWidget);
    expect(scheduling.scheduleCalls, 2);
    scheduling.scheduleError = null;
    await tester.tap(find.byKey(const ValueKey('sg-schedule-retry')));
    await tester.pumpAndSettle();
    expect(scheduling.scheduleCalls, 3);
    expect(find.byKey(const ValueKey('sg-schedule-sheet')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('sg-chat-schedule-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-schedule-row-sch-fake-1')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-schedule-cancel-sch-fake-1')));
    await tester.pumpAndSettle();
    expect(scheduling.cancelCalls, 1);
    expect(scheduling.scheduledList.first.state.name, 'cancelled');
  });

  testWidgets('MSG-12 reminder sheet saves a preset, shows the active reminder, snoozes and cancels', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[
        _row('m1', 'Remember the book'),
      ],
    );
    final scheduling = FakeSchedulingBackend();
    final controller = await _controller(backend, scheduling);
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'sara_k', controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('sg-message-m1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-menu-remind')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-chat-menu-remind')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-reminder-sheet')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-reminder-empty')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-reminder-preset-inOneHour')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-reminder-preset-tomorrowMorning')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sg-reminder-save')));
    await tester.pumpAndSettle();
    expect(scheduling.reminderSaves, 1);
    expect(find.byKey(const ValueKey('sg-reminder-sheet')), findsNothing);
    final saved = scheduling.remindersList.single;
    expect(saved.messageId, 'm1');
    expect(saved.chatId, 'sara_k');
    expect(saved.preview, 'Remember the book');

    await tester.longPress(find.byKey(const ValueKey('sg-message-m1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-chat-menu-remind')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-reminder-active')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-reminder-snooze')));
    await tester.pumpAndSettle();
    expect(scheduling.reminderSnoozes, 1);
    expect(
      scheduling.remindersList.single.remindAtMs,
      _now + 10 * 60000,
    );
    await tester.tap(find.byKey(const ValueKey('sg-reminder-cancel')));
    await tester.pumpAndSettle();
    expect(scheduling.reminderCancels, 1);
    expect(scheduling.remindersList.single.state.name, 'done');
    expect(find.byKey(const ValueKey('sg-reminder-empty')), findsOneWidget);
  });

  testWidgets('MSG-13 SCR-033 message info shows 50 members with a timeline, degrades to counts above 50 and covers all states', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final scheduling = FakeSchedulingBackend(info: _info(members: 50));
    final controller = await _controller(FakeChatBackend(), scheduling);
    final entry = _entry();
    await tester.pumpWidget(
      sgLockTestApp(
        home: Scaffold(
          body: SgMessageInfoSheet(entry: entry, controller: controller),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-msg-info-sheet')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-msg-info-counts')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-msg-info-event-sent')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-msg-info-event-delivered')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-msg-info-event-read')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-msg-info-member-u1')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-msg-info-member-u50')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-msg-info-counts-only')), findsNothing);

    // 51 members: counts only, no per-person list.
    scheduling.info = _info(members: 51);
    await tester.pumpWidget(
      sgLockTestApp(
        home: Scaffold(
          body: SgMessageInfoSheet(entry: entry, controller: controller),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-msg-info-counts-only')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-msg-info-member-u1')), findsNothing);

    // Loading skeleton, then error with retry, offline, permission and empty.
    final gate = Completer<SgMessageInfo>();
    scheduling.infoGate = gate;
    await tester.pumpWidget(
      sgLockTestApp(
        home: Scaffold(
          body: SgMessageInfoSheet(entry: entry, controller: controller),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('sg-msg-info-loading')), findsOneWidget);
    gate.complete(_info(members: 2));
    scheduling.infoGate = null;
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-msg-info-counts')), findsOneWidget);

    scheduling.infoError = const SgGatewayHttpException.status(500);
    await tester.pumpWidget(
      sgLockTestApp(
        home: Scaffold(
          body: SgMessageInfoSheet(entry: entry, controller: controller),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-msg-info-error')), findsOneWidget);
    scheduling.infoError = null;
    scheduling.info = _info(members: 2);
    await tester.tap(find.byKey(const ValueKey('sg-msg-info-retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-msg-info-counts')), findsOneWidget);

    scheduling.infoError = const SgGatewayHttpException.offline();
    await tester.pumpWidget(
      sgLockTestApp(
        home: Scaffold(
          body: SgMessageInfoSheet(entry: entry, controller: controller),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-msg-info-offline')), findsOneWidget);

    scheduling.infoError = const SgGatewayHttpException.status(403);
    await tester.pumpWidget(
      sgLockTestApp(
        home: Scaffold(
          body: SgMessageInfoSheet(entry: entry, controller: controller),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-msg-info-permission')), findsOneWidget);
    scheduling.infoError = null;

    scheduling.info = sgBuildMessageInfo(
      messageId: 'm1',
      sentAtMs: 0,
      members: const <SgMemberReceipt>[],
      totalMembers: 0,
    );
    await tester.pumpWidget(
      sgLockTestApp(
        home: Scaffold(
          body: SgMessageInfoSheet(entry: entry, controller: controller),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-msg-info-empty')), findsOneWidget);

    // STE-15 Off shows the disabled state instead of loading info.
    await controller.setMessageInfoEnabled(false);
    await tester.pumpWidget(
      sgLockTestApp(
        home: Scaffold(
          body: SgMessageInfoSheet(entry: entry, controller: controller),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-msg-info-disabled')), findsOneWidget);
  });

  // SG:STE-15 Message info action follows the global setting.
  testWidgets('MSG-13 STE-15 message info action is in the message menu only while On and the settings toggle writes', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[
        _row('m-mine', 'My outgoing message', direction: SgMessageDirection.outgoing),
      ],
    );
    final scheduling = FakeSchedulingBackend(info: _info(members: 2));
    final controller = await _controller(backend, scheduling);
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'sara_k', controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('sg-message-m-mine')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-menu-info')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-chat-menu-info')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-msg-info-sheet')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-bottom-sheet-close')).last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-msg-info-sheet')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('sg-chat-settings-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-message-info-toggle')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-chat-appearance-button')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-chat-message-info-toggle')));
    await tester.pumpAndSettle();
    expect(scheduling.messageInfoWrites, 1);
    expect(scheduling.messageInfo, isFalse);
  });

  // SG:STE-14 Wallpaper and accent sheet with per-chat resolution and reset.
  testWidgets('MSG-15 STE-14 appearance sheet picks a wallpaper and accent, resets and paints the chat wallpaper; closed capsule stays covered', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[
        _row(
          'm-capsule',
          'Secret body',
          opensAtMs: _now + 3600000,
          createdAt: 1700000000000,
        ),
        _row(
          'm-open',
          'Opened body',
          opensAtMs: _now - 60000,
          createdAt: 1700000000500,
        ),
      ],
    );
    final scheduling = FakeSchedulingBackend(
      appearance: const SgChatAppearance(
        perChat: true,
        wallpaperId: 'dusk_blur',
        accentId: 'ocean',
      ),
    );
    final controller = await _controller(backend, scheduling);
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'sara_k', controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('sg-chat-wallpaper-dusk_blur')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('sg-capsule-cover-m-capsule')), findsOneWidget);
    expect(find.text('Secret body'), findsNothing);
    expect(find.text('Opened body'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('sg-chat-settings-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-chat-appearance-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-appearance-sheet')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-appearance-preview')), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('sg-appearance-wallpaper-harbor_blur')),
    );
    await tester.pumpAndSettle();
    expect(scheduling.appearance.wallpaperId, 'harbor_blur');
    await tester.ensureVisible(
      find.byKey(const ValueKey('sg-appearance-accent-teal')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-appearance-accent-teal')));
    await tester.pumpAndSettle();
    expect(scheduling.appearance.accentId, 'teal');
    expect(scheduling.appearance.perChat, isTrue);
    await tester.ensureVisible(
      find.byKey(const ValueKey('sg-appearance-reset')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-appearance-reset')));
    await tester.pumpAndSettle();
    expect(scheduling.appearance.perChat, isFalse);
    expect(scheduling.appearance.effectiveWallpaperId, sgWallpaperDefaultId);
  });

  testWidgets('SCR-033 and the sheets work in RTL Urdu at 200% text, four themes, and expose semantics labels', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final scheduling = FakeSchedulingBackend(
      info: _info(members: 4),
      appearance: const SgChatAppearance(perChat: true, wallpaperId: 'sabz_motif'),
    );
    final controller = await _controller(FakeChatBackend(), scheduling);
    final entry = _entry();

    for (final themeId in <String>['dusk', 'parchment', 'amoled', 'hc-dark']) {
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: themeId,
          home: Scaffold(
            body: SgMessageInfoSheet(entry: entry, controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('sg-msg-info-counts')), findsOneWidget);
    }

    await tester.pumpWidget(
      sgLockTestApp(
        locale: const Locale('ur'),
        textScaler: const TextScaler.linear(2.0),
        home: Scaffold(
          body: SgMessageInfoSheet(entry: entry, controller: controller),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('sg-msg-info-sheet')), findsOneWidget);

    await tester.pumpWidget(
      sgLockTestApp(
        locale: const Locale('ur'),
        textScaler: const TextScaler.linear(2.0),
        home: Scaffold(body: SgScheduleSheet(controller: controller)),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('sg-schedule-sheet')), findsOneWidget);

    await tester.pumpWidget(
      sgLockTestApp(
        locale: const Locale('ur'),
        textScaler: const TextScaler.linear(2.0),
        home: Scaffold(body: SgReminderSheet(controller: controller, entry: entry)),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('sg-reminder-sheet')), findsOneWidget);

    await tester.pumpWidget(
      sgLockTestApp(
        home: Scaffold(body: SgAppearanceSheet(controller: controller)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-appearance-sheet')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-appearance-preview')), findsOneWidget);

    final handle = tester.ensureSemantics();
    scheduling.infoError = const SgGatewayHttpException.status(500);
    await tester.pumpWidget(
      sgLockTestApp(
        home: Scaffold(
          body: SgMessageInfoSheet(
            entry: _entry(id: 'm2'),
            controller: controller,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final l10n = await SgLocalizations.delegate.load(const Locale('en'));
    expect(find.bySemanticsLabel(l10n.msgInfoRetry), findsWidgets);
    handle.dispose();
  });
}
