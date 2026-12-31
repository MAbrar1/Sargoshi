// @summary Goldens for P07B-S01 screens SCR-040 (message rules) and SCR-041 (what this does and does not stop) in the dusk and amoled themes.
// SG:SCR-040 SG:SCR-041 SG:RSL-02 SG:RSL-03
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_rules_models.dart';
import 'package:sargoshi/features/chats/application/sg_rules_controller.dart';
import 'package:sargoshi/features/chats/presentation/message_rules_screen.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_rules_test_support.dart';

const int _now = 1700000000000;

void main() {
  for (final theme in <String>['dusk', 'amoled']) {
    testWidgets('P07B-S01 goldens $theme', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final backend = FakeRulesBackend(
        chatRules: <String, SgChatRule>{
          'sara': SgChatRule(
            chatId: 'sara',
            blockExport: true,
            blockForwarding: true,
            mutualAgreement: true,
            templateId: sgRuleTemplateWhisper,
            updatedAtMs: _now,
          ),
        },
      );
      final controller = SgRulesController(backend: backend, clockMs: () => _now);
      addTearDown(controller.dispose);
      await controller.load(chat: 'sara');

      await tester.pumpWidget(
        sgLockTestApp(
          home: SgMessageRulesScreen(chatId: 'sara', controller: controller),
          themeId: theme,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/p07bs01_rules_screen_$theme.png'),
      );

      await tester.tap(find.byKey(const ValueKey('sg-rules-honesty')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-rule-honesty-sheet')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/p07bs01_rules_honesty_$theme.png'),
      );
    });
  }
}
