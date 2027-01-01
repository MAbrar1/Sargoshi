// @summary Golden tests for P07A-S05 new screens: message info sheet (SCR-033), Schedule message sheet, Remind me sheet and Wallpaper and accent sheet in dusk and amoled themes.
// SG:MSG-11 SG:MSG-12 SG:MSG-13 SG:MSG-15 SG:SCR-033
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_message_info.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/features/chats/application/sg_chat_controller.dart';
import 'package:sargoshi/features/chats/presentation/chat_appearance_widgets.dart';
import 'package:sargoshi/features/chats/presentation/message_info_sheet.dart';
import 'package:sargoshi/features/chats/presentation/schedule_sheet.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_messaging_test_support.dart';
import '../support/sg_scheduling_test_support.dart';

const SgTimelineEntry _entry = SgTimelineEntry(
  id: 'm1',
  direction: SgMessageDirection.outgoing,
  text: 'Salam, this is the message for the info sheet',
  timeMs: 1700000000000,
  state: SgMessageState.sent,
  edited: false,
  isTombstone: false,
);

SgMessageInfo _info() => sgBuildMessageInfo(
  messageId: 'm1',
  sentAtMs: 1700000000000,
  members: const <SgMemberReceipt>[
    SgMemberReceipt(
      memberId: 'ayesha',
      deliveredAtMs: 1700000001200,
      readAtMs: 1700000003400,
    ),
    SgMemberReceipt(memberId: 'bilal', deliveredAtMs: 1700000001800),
    SgMemberReceipt(memberId: 'sara'),
  ],
  totalMembers: 3,
);

Future<SgChatController> _controller(FakeSchedulingBackend scheduling) async {
  final controller = SgChatController(
    chatId: 'sara_k',
    backend: FakeChatBackend(),
    scheduling: scheduling,
    clockMs: () => 1700000050000,
  );
  addTearDown(controller.dispose);
  await controller.load();
  return controller;
}

void main() {
  for (final themeId in <String>['dusk', 'amoled']) {
    testWidgets('SCR-033 message info sheet golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final scheduling = FakeSchedulingBackend(info: _info());
      final controller = await _controller(scheduling);
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: themeId,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: SgMessageInfoSheet(entry: _entry, controller: controller),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgMessageInfoSheet),
        matchesGoldenFile('goldens/p07as05_message_info_$themeId.png'),
      );
    });

    testWidgets('MSG-11 schedule sheet golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final scheduling = FakeSchedulingBackend();
      final controller = await _controller(scheduling);
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: themeId,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: SgScheduleSheet(
                controller: controller,
                initialText: 'See you tonight',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgScheduleSheet),
        matchesGoldenFile('goldens/p07as05_schedule_$themeId.png'),
      );
    });

    testWidgets('MSG-12 reminder sheet golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final scheduling = FakeSchedulingBackend();
      final controller = await _controller(scheduling);
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: themeId,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: SgReminderSheet(controller: controller, entry: _entry),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgReminderSheet),
        matchesGoldenFile('goldens/p07as05_reminder_$themeId.png'),
      );
    });

    testWidgets('MSG-15 STE-14 appearance sheet golden $themeId', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final scheduling = FakeSchedulingBackend();
      final controller = await _controller(scheduling);
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: themeId,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: SgAppearanceSheet(controller: controller),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(SgAppearanceSheet),
        matchesGoldenFile('goldens/p07as05_appearance_$themeId.png'),
      );
    });
  }
}
