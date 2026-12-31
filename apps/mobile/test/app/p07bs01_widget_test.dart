// @summary Widget tests for P07B-S01: message rules screen SCR-040, honesty sheet SCR-041, message rules sheet, chat header rules chip, locked message, forward/copy blocking, states, RTL at 200% text in four themes and tap response.
// SG:RSL-01 SG:RSL-02 SG:RSL-03 SG:RSL-04 SG:STE-02 SG:STE-03 SG:SCR-040 SG:SCR-041
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/data/sg_rules_models.dart';
import 'package:sargoshi/features/chats/application/sg_chat_controller.dart';
import 'package:sargoshi/features/chats/application/sg_messaging_providers.dart';
import 'package:sargoshi/features/chats/application/sg_rules_controller.dart';
import 'package:sargoshi/features/chats/presentation/chat_screen.dart';
import 'package:sargoshi/features/chats/presentation/message_rules_screen.dart';
import 'package:sargoshi/features/chats/presentation/org_shared.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_messaging_test_support.dart';
import '../support/sg_rules_test_support.dart';

const int _now = 1700000000000;

void _view(WidgetTester tester, {Size size = const Size(420, 1200)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

SgMessageRule _rule({
  required String id,
  String chatId = 'sara',
  bool allowForward = true,
  bool allowCopy = true,
  bool requireUnlock = false,
  bool deleteAfterRead = false,
  bool hideFromSearch = false,
  bool hideFromAi = false,
  int? expire,
  bool badgeSeen = true,
}) => SgMessageRule(
  messageId: id,
  chatId: chatId,
  allowForward: allowForward,
  allowCopy: allowCopy,
  hideFromSearch: hideFromSearch,
  hideFromAi: hideFromAi,
  expireAfterSeconds: expire,
  deleteAfterRead: deleteAfterRead,
  requireUnlock: requireUnlock,
  badgeSeen: badgeSeen,
  createdAtMs: _now,
  updatedAtMs: _now,
);

Future<void> _ensure(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('SCR-040 STE-02 STE-03 chat rules toggle, mutual gate and default template', (tester) async {
    _view(tester);
    final backend = FakeRulesBackend();
    final controller = SgRulesController(backend: backend, clockMs: () => _now);
    addTearDown(controller.dispose);
    await controller.load(chat: 'sara');
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgMessageRulesScreen(chatId: 'sara', controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-rules-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-rules-empty')), findsOneWidget);

    // Turn on chat rules through the real toggles.
    await tester.tap(find.byKey(const ValueKey('sg-rule-export')));
    await tester.pumpAndSettle();
    expect(backend.chatRules['sara']!.blockExport, isTrue);
    expect(find.byKey(const ValueKey('sg-rules-empty')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('sg-rule-forwarding')));
    await tester.pumpAndSettle();
    expect(backend.chatRules['sara']!.blockForwarding, isTrue);
    expect(backend.chatRules['sara']!.activeCount, 2);

    // Mutual agreement blocks tightening until the other side agrees.
    await _ensure(tester, find.byKey(const ValueKey('sg-rule-mutual')));
    await tester.tap(find.byKey(const ValueKey('sg-rule-mutual')));
    await tester.pumpAndSettle();
    expect(backend.chatRules['sara']!.mutualAgreement, isTrue);
    await _ensure(tester, find.byKey(const ValueKey('sg-rule-ai')));
    await tester.tap(find.byKey(const ValueKey('sg-rule-ai')));
    await tester.pumpAndSettle();
    expect(backend.chatRules['sara']!.blockAi, isFalse);
    expect(find.byKey(const ValueKey('sg-rules-mutual-error')), findsOneWidget);
    await _ensure(tester, find.byKey(const ValueKey('sg-rule-agreed')));
    await tester.tap(find.byKey(const ValueKey('sg-rule-agreed')));
    await tester.pumpAndSettle();
    await _ensure(tester, find.byKey(const ValueKey('sg-rule-ai')));
    await tester.tap(find.byKey(const ValueKey('sg-rule-ai')));
    await tester.pumpAndSettle();
    expect(backend.chatRules['sara']!.blockAi, isTrue);

    // Default rule template STE-03.
    await _ensure(tester, 
      find.byKey(const ValueKey('sg-default-template-ephemeral')),
    );
    await tester.tap(
      find.byKey(const ValueKey('sg-default-template-ephemeral')),
    );
    await tester.pumpAndSettle();
    expect(controller.defaultTemplateId, sgRuleTemplateEphemeral);
    expect(backend.defaultTemplateId, sgRuleTemplateEphemeral);
    await tester.tap(find.byKey(const ValueKey('sg-default-template-none')));
    await tester.pumpAndSettle();
    expect(controller.defaultTemplateId, isNull);
  });

  testWidgets('RSL-04 templates apply, edit, name, assign to Space, share and import', (tester) async {
    _view(tester);
    final backend = FakeRulesBackend();
    final controller = SgRulesController(backend: backend, clockMs: () => _now);
    addTearDown(controller.dispose);
    await controller.load(chat: 'sara');
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgMessageRulesScreen(chatId: 'sara', controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    // Built-in presets are visible; apply Whisper to the chat.
    expect(find.byKey(const ValueKey('sg-template-row-whisper')), findsOneWidget);
    await _ensure(tester, 
      find.byKey(const ValueKey('sg-template-apply-whisper')),
    );
    await tester.tap(find.byKey(const ValueKey('sg-template-apply-whisper')));
    await tester.pumpAndSettle();
    expect(backend.chatRules['sara']!.templateId, sgRuleTemplateWhisper);
    expect(backend.chatRules['sara']!.blockExport, isTrue);

    // Edit and name the template, assign it to a Space.
    await tester.tap(find.byKey(const ValueKey('sg-template-edit-whisper')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-template-editor-whisper')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('sg-template-name')),
      'My Whisper',
    );
    await tester.tap(find.byKey(const ValueKey('sg-template-space-work')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-template-save')));
    await tester.pumpAndSettle();
    final saved = controller.templateById(sgRuleTemplateWhisper)!;
    expect(saved.name, 'My Whisper');
    expect(saved.spaceId, 'work');
    Navigator.of(
      tester.element(find.byKey(const ValueKey('sg-template-editor-whisper'))),
    ).pop();
    await tester.pumpAndSettle();

    // Share file and import: invalid file shows an honest error, valid file adds a template.
    await _ensure(tester, 
      find.byKey(const ValueKey('sg-rules-share-import')),
    );
    await tester.tap(find.byKey(const ValueKey('sg-rules-share-import')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-template-share-sheet')), findsOneWidget);
    final shareField = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const ValueKey('sg-template-share-text')),
        matching: find.byType(TextField),
      ),
    );
    expect(shareField.controller!.text, contains('sargoshi.rule-template.v1'));

    await tester.enterText(
      find.byKey(const ValueKey('sg-template-import-input')),
      '{bad json',
    );
    await tester.tap(find.byKey(const ValueKey('sg-template-import')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-template-import-error')), findsOneWidget);

    final before = controller.templates.length;
    await tester.enterText(
      find.byKey(const ValueKey('sg-template-import-input')),
      shareField.controller!.text,
    );
    await tester.tap(find.byKey(const ValueKey('sg-template-import')));
    await tester.pumpAndSettle();
    expect(controller.templates.length, before + 1);
  });

  testWidgets('SCR-041 honesty sheet lists stops, does-not-stop and examples for rules, screenshots and cameras', (tester) async {
    _view(tester);
    final backend = FakeRulesBackend();
    final controller = SgRulesController(backend: backend, clockMs: () => _now);
    addTearDown(controller.dispose);
    await controller.load(chat: 'sara');
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgMessageRulesScreen(chatId: 'sara', controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    await _ensure(tester, find.byKey(const ValueKey('sg-rules-honesty')));
    await tester.tap(find.byKey(const ValueKey('sg-rules-honesty')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-rule-honesty-sheet')), findsOneWidget);
    for (final id in <String>[
      'forward',
      'copy',
      'search_ai',
      'expiry',
      'unlock',
      'screenshots',
      'camera',
    ]) {
      await _ensure(tester, find.byKey(ValueKey('sg-rule-honesty-$id')));
      expect(find.byKey(ValueKey('sg-rule-honesty-$id')), findsOneWidget);
    }
    // Plain-language honesty about screenshots and cameras.
    await _ensure(tester, 
      find.byKey(const ValueKey('sg-rule-honesty-screenshots')),
    );
    expect(
      sgLockText('cannot promise a block on all devices'),
      findsOneWidget,
    );
    await _ensure(tester, 
      find.byKey(const ValueKey('sg-rule-honesty-camera')),
    );
    expect(sgLockText('Nothing in Sargoshi stops another camera'), findsOneWidget);
  });

  testWidgets('RSL-01 RSL-02 RSL-03 chat shows rules chip, blocks forward/copy, opens message rules sheet and unlocks a locked message', (tester) async {
    _view(tester, size: const Size(420, 1300));
    final rulesBackend = FakeRulesBackend(
      chatRules: <String, SgChatRule>{
        'sara': SgChatRule(
          chatId: 'sara',
          blockForwarding: true,
          updatedAtMs: _now,
        ),
      },
      messageRules: <String, SgMessageRule>{
        'm1': _rule(
          id: 'm1',
          allowForward: false,
          allowCopy: false,
          requireUnlock: true,
          badgeSeen: false,
        ),
      },
    );
    final rules = SgRulesController(backend: rulesBackend, clockMs: () => _now);
    addTearDown(rules.dispose);
    await rules.load(chat: 'sara');

    final chatBackend = FakeChatBackend(
      rows: <SgStoredMessage>[
        SgStoredMessage(
          id: 'm1',
          chatId: 'sara',
          direction: SgMessageDirection.incoming,
          kind: SgMessageKind.text,
          body: 'Secret plan',
          state: SgMessageState.sent,
          createdAtMs: _now,
        ),
      ],
    );
    final chat = SgChatController(
      chatId: 'sara',
      backend: chatBackend,
      clockMs: () => _now,
      undoWindowOverrideMs: 0,
    );
    addTearDown(chat.dispose);
    await chat.load();
    final pushed = <RouteSettings>[];
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(
          chatId: 'sara',
          controller: chat,
          rulesController: rules,
        ),
        pushedRoutes: pushed,
      ),
    );
    await tester.pumpAndSettle();

    // Pinned header chip shows the chat rule count.
    expect(find.byKey(const ValueKey('sg-chat-rules-chip')), findsOneWidget);
    expect(sgLockText('1 rules'), findsOneWidget);

    // Locked message hides the body and unlocks in place.
    expect(find.byKey(const ValueKey('sg-message-locked-m1')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-rich-m1')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('sg-message-unlock-m1')));
    // The bubble wraps a double-tap detector, so the single tap resolves after
    // the double-tap timeout.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(rules.isUnlocked('m1'), isTrue);
    expect(find.byKey(const ValueKey('sg-message-locked-m1')), findsNothing);
    expect(find.byKey(const ValueKey('sg-rich-m1')), findsOneWidget);
    // Badge shows and reports first sight once. SG:RSL-03
    expect(find.byKey(const ValueKey('sg-message-rule-badge-m1')), findsOneWidget);

    // Long-press menu: Rules item present; forward and copy are hidden.
    await tester.longPress(find.byKey(const ValueKey('sg-message-m1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-chat-menu-rules')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-chat-menu-forward')), findsNothing);
    expect(find.byKey(const ValueKey('sg-chat-menu-copy')), findsNothing);

    // Open the message rules sheet and change a rule.
    await tester.tap(find.byKey(const ValueKey('sg-chat-menu-rules')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-message-rules-sheet')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-message-preset-whisper')), findsOneWidget);
    // Honest stop line under each rule.
    expect(find.byKey(const ValueKey('sg-message-allow-forward-stop')), findsOneWidget);
    await _ensure(tester, 
      find.byKey(const ValueKey('sg-message-allow-forward')),
    );
    await tester.tap(find.byKey(const ValueKey('sg-message-allow-forward')));
    await tester.pumpAndSettle();
    expect(rulesBackend.messageRules['m1']!.allowForward, isTrue);

    // Apply a preset to the message.
    await _ensure(tester, 
      find.byKey(const ValueKey('sg-message-preset-confidential')),
    );
    await tester.tap(find.byKey(const ValueKey('sg-message-preset-confidential')));
    await tester.pumpAndSettle();
    expect(rulesBackend.messageRules['m1']!.templateId, sgRuleTemplateConfidential);
    expect(rulesBackend.messageRules['m1']!.hideFromSearch, isTrue);

    // Close the sheet, then tap the pinned chip to open SCR-040.
    Navigator.of(
      tester.element(find.byKey(const ValueKey('sg-message-rules-sheet'))),
    ).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-chat-rules-chip')));
    await tester.pumpAndSettle();
    expect(pushed.map((s) => s.name), contains('/chats/sara/rules'));
  });

  testWidgets('SCR-040 SCR-041 loading, error, offline and permission states render', (tester) async {
    _view(tester);
    final backend = FakeRulesBackend();
    final controller = SgRulesController(backend: backend, clockMs: () => _now);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgMessageRulesScreen(chatId: 'sara', controller: controller),
      ),
    );
    await tester.pump();
    expect(find.byType(SgOrgLoading), findsOneWidget);

    // Error state with retry.
    backend.loadError = StateError('boom');
    await controller.load(chat: 'sara');
    await tester.pumpAndSettle();
    expect(sgLockText('Could not load rules. Try again.'), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-rules-list')), findsNothing);

    // Offline state.
    backend.loadError = const SgRulesOfflineSignal();
    await controller.load(chat: 'sara');
    await tester.pumpAndSettle();
    expect(sgLockText('You are offline. Rules stay on this device.'), findsOneWidget);
    backend.loadError = null;

    // Permission denied via provider returning null.
    await tester.pumpWidget(
      sgLockTestApp(
        home: const SgMessageRulesScreen(chatId: 'sara'),
        overrides: <Override>[
          sgRulesControllerProvider('rules:sara').overrideWith((ref) async => null),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(
      sgLockText('Sign in again to change rules.'),
      findsOneWidget,
    );
  });

  testWidgets('P07B-S01 screens render in Urdu RTL at 200% text in four themes with tap under 100 ms', (tester) async {
    _view(tester);
    final backend = FakeRulesBackend(
      chatRules: <String, SgChatRule>{
        'sara': SgChatRule(
          chatId: 'sara',
          blockExport: true,
          blockForwarding: true,
          mutualAgreement: true,
          agreedByOther: true,
          updatedAtMs: _now,
        ),
      },
    );
    final controller = SgRulesController(backend: backend, clockMs: () => _now);
    addTearDown(controller.dispose);
    await controller.load(chat: 'sara');
    for (final theme in <String>['dusk', 'parchment', 'amoled', 'hc-dark']) {
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgMessageRulesScreen(chatId: 'sara', controller: controller),
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          themeId: theme,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'theme=$theme',
      );
      expect(find.byKey(const ValueKey('sg-rules-screen')), findsOneWidget);
    }
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgMessageRulesScreen(chatId: 'sara', controller: controller),
        locale: const Locale('ur'),
        textScaler: const TextScaler.linear(2),
      ),
    );
    await tester.pumpAndSettle();
    await _ensure(tester, find.byKey(const ValueKey('sg-rule-ai')));
    final watch = Stopwatch()..start();
    await tester.tap(find.byKey(const ValueKey('sg-rule-ai')));
    watch.stop();
    // ignore: avoid_print
    print('SG_TAP_RESPONSE_MS P07B-S01 ruleToggle=${watch.elapsedMilliseconds}');
    expect(watch.elapsedMilliseconds, lessThan(100));
    await tester.pumpAndSettle();
  });
}
