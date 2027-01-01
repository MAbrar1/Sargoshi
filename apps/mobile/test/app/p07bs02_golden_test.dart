// @summary Goldens for P07B-S02: Peek overlay SCR-207 and the Whisper Send fade preview SCR-042 in the dusk and amoled themes.
// SG:SCR-042 SCR-207 MSG-17 MSG-34
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/features/chats/application/sg_chat_controller.dart';
import 'package:sargoshi/features/chats/application/sg_rules_controller.dart';
import 'package:sargoshi/features/chats/presentation/chat_screen.dart';
import 'package:sargoshi/features/chats/presentation/peek_overlay.dart';
import 'package:sargoshi/shared/sg_buttons.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_chat_list_test_support.dart';
import '../support/sg_messaging_test_support.dart';
import '../support/sg_rules_test_support.dart';

const int _now = 1700000000000;

void main() {
  for (final theme in <String>['dusk', 'amoled']) {
    testWidgets('P07B-S02 peek overlay golden $theme', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        sgLockTestApp(
          themeId: theme,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: SgPrimaryButton(
                  key: const ValueKey('open-peek'),
                  label: 'Peek',
                  onPressed: () => showSgPeekOverlay(
                    context,
                    chat: testChat('sara_k', title: 'Sara Khan'),
                    message: null,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-peek')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-peek-overlay')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/p07bs02_peek_overlay_$theme.png'),
      );
    });

    testWidgets('SCR-042 whisper send preview golden $theme', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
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
          themeId: theme,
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
        'Quiet words for you',
      );
      await tester.pump();
      final gesture = await tester.startGesture(
        tester.getCenter(
          find.byKey(const ValueKey('sg-composer-send-long-press')),
        ),
      );
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      await gesture.moveBy(const Offset(0, -80));
      await tester.pump();
      expect(find.byKey(const ValueKey('sg-whisper-preview')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/p07bs02_whisper_send_$theme.png'),
      );
      await gesture.up();
      await tester.pumpAndSettle();
      expect(rulesBackend.messageRules, isNotEmpty);
    });
  }
}
