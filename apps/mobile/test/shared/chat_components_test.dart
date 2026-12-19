// @summary Widget tests for CMP-12 to CMP-22: avatars, badges, list tiles, cards, bubbles, rule badges, reaction bars, composer, app bars and navigation.
// SG:CMP-12 SG:CMP-13 SG:CMP-14 SG:CMP-15 SG:CMP-16 SG:CMP-17 SG:CMP-18 SG:CMP-19 SG:CMP-20 SG:CMP-21 SG:CMP-22
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';
import 'package:sargoshi/shared/sg_bidi_text.dart';
import 'package:sargoshi/shared/sg_icon.dart';
import 'package:sargoshi/shared/sg_identity.dart';
import 'package:sargoshi/shared/sg_inputs.dart';
import 'package:sargoshi/shared/sg_messaging.dart';
import 'package:sargoshi/shared/sg_pressable.dart';

import '../support/sg_test_support.dart';

void _noop() {}
void _noopText(String _) {}
void _noopBool(bool _) {}

void main() {
  final dusk = SgThemeData.resolve(
    themeId: 'dusk',
    accentId: 'dawn',
  ).tokenTheme;

  testWidgets('CMP-12 avatar renders all sizes, shapes and stable initials', (
    tester,
  ) async {
    await tester.pumpWidget(
      sgControlTestApp(
        child: Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            for (final size in SgAvatar.allowedSizes)
              SgAvatar(name: 'Sara Ali', size: size),
            SgAvatar(
              name: 'Sara Ali',
              size: 48,
              shape: SgAvatarShape.roundedSquare,
            ),
            SgAvatar(name: 'Sara Ali', size: 32, semanticLabel: 'Sara'),
          ],
        ),
      ),
    );
    for (final size in SgAvatar.allowedSizes) {
      final box = tester.getSize(
        find.byKey(ValueKey('sg-avatar-${size.toInt()}')).first,
      );
      expect(box, Size(size, size));
    }
    final avatars = find.byType(SgAvatar);
    expect(avatars, findsNWidgets(8));
    final firstBox = tester.widget<DecoratedBox>(
      find
          .descendant(of: avatars.at(0), matching: find.byType(DecoratedBox))
          .first,
    );
    final sameBox = tester.widget<DecoratedBox>(
      find
          .descendant(of: avatars.at(1), matching: find.byType(DecoratedBox))
          .first,
    );
    expect(
      (firstBox.decoration as BoxDecoration).color,
      (sameBox.decoration as BoxDecoration).color,
    );
    final rounded = tester.widget<DecoratedBox>(
      find
          .descendant(of: avatars.at(6), matching: find.byType(DecoratedBox))
          .first,
    );
    expect((rounded.decoration as BoxDecoration).shape, BoxShape.rectangle);
    expect(SgAvatar.initialsFor('Sara Ali'), 'SA');
    expect(SgAvatar.initialsFor('Sara'), 'S');
    expect(SgAvatar.initialsFor('  '), '?');
    expect(find.bySemanticsLabel('Sara'), findsOneWidget);
    expect(() => SgAvatar(name: 'Bad size', size: 30), throwsAssertionError);
  });

  testWidgets('CMP-13 badge counts unread chats, handles dot and caps counts', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      sgControlTestApp(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SgBadge(count: 3),
            const SgBadge(count: 120, maxCount: 99),
            const SgBadge(variant: SgBadgeVariant.dot, semanticLabel: 'Unread'),
            const SgBadge(count: 0),
          ],
        ),
      ),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('sg-badge-body')).first),
      const Size(22, 22),
    );
    expect(find.text('3'), findsOneWidget);
    expect(find.text('99+'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const ValueKey('sg-badge-dot-body'))).height,
      22,
    );
    expect(find.byKey(const ValueKey('sg-badge-dot')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-badge-body')), findsNWidgets(2));
    expect(find.bySemanticsLabel('Unread'), findsOneWidget);

    const chats = [
      SgBadgeChat(unread: true),
      SgBadgeChat(unread: true, muted: true),
      SgBadgeChat(unread: false),
      SgBadgeChat(unread: true),
    ];
    expect(SgBadge.countChats(chats), 2);
    expect(SgBadge.countChats(chats, includeMuted: true), 3);
    handle.dispose();
  });

  testWidgets(
    'CMP-14 list tile uses 56, 72 and 88 heights with leading and trailing actions',
    (tester) async {
      var trailing = 0;
      var tapped = 0;
      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 320,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SgListTile(
                  title: 'Chats',
                  leadingIcon: 'chat-circle-dots',
                  trailing: IconButton(
                    icon: const Icon(Icons.more_horiz),
                    onPressed: () => trailing++,
                  ),
                  onTap: () => tapped++,
                ),
                SgListTile(
                  title: 'Sara Ali',
                  subtitle: 'Sent the photos',
                  variant: SgListTileVariant.twoLine,
                  leading: SgAvatar(name: 'Sara Ali', size: 48),
                  onTap: _noop,
                ),
                SgListTile(
                  title: 'Backup ready',
                  subtitle: 'Last checked 10:42',
                  supportingText: 'Tap to see details',
                  variant: SgListTileVariant.threeLine,
                  leadingIcon: 'cloud-check',
                  trailing: const SgBadge(count: 2),
                  onTap: _noop,
                ),
              ],
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(SgListTile).at(0)).height, 56);
      expect(tester.getSize(find.byType(SgListTile).at(1)).height, 72);
      expect(tester.getSize(find.byType(SgListTile).at(2)).height, 88);
      await tester.tap(find.byIcon(Icons.more_horiz));
      expect(trailing, 1);
      await tester.tap(find.text('Chats'));
      expect(tapped, 1);
    },
  );

  testWidgets(
    'CMP-15 card renders surface, outlined and alert with a 5 dp severity edge',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 280,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SgCard(child: Text('Surface')),
                const SgCard(
                  variant: SgCardVariant.outlined,
                  child: Text('Outlined'),
                ),
                SgCard(
                  variant: SgCardVariant.alert,
                  severity: SgCardSeverity.warning,
                  onTap: () => taps++,
                  child: const Text('Alert'),
                ),
              ],
            ),
          ),
        ),
      );
      final surfaces = find.byKey(const ValueKey('sg-card-surface'));
      expect(surfaces, findsNWidgets(3));
      final surface = tester.widget<DecoratedBox>(surfaces.at(0));
      expect((surface.decoration as BoxDecoration).color, dusk.s1);
      expect(
        (surface.decoration as BoxDecoration).borderRadius,
        BorderRadius.circular(SgTokens.radius['card']!),
      );
      final outlined = tester.widget<DecoratedBox>(surfaces.at(1));
      expect(
        ((outlined.decoration as BoxDecoration).border as Border).top.width,
        1,
      );
      final edge = find.byKey(const ValueKey('sg-card-severity-edge'));
      expect(tester.getSize(edge).width, 5);
      expect(tester.widget<ColoredBox>(edge).color, dusk.warning);
      await tester.tap(find.text('Alert'));
      expect(taps, 1);

      await tester.pumpWidget(
        sgControlTestApp(
          direction: TextDirection.rtl,
          child: const SizedBox(
            width: 240,
            child: SgCard(
              variant: SgCardVariant.alert,
              severity: SgCardSeverity.critical,
              child: Text('خطرہ'),
            ),
          ),
        ),
      );
      expect(
        tester
            .getTopRight(find.byKey(const ValueKey('sg-card-severity-edge')))
            .dx,
        closeTo(
          tester.getTopRight(find.byKey(const ValueKey('sg-card-surface'))).dx,
          0.5,
        ),
      );
    },
  );

  testWidgets(
    'CMP-16 chat bubble variants keep padding, time and 78% width limits',
    (tester) async {
      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                SgChatBubble(
                  kind: SgChatBubbleKind.incoming,
                  text: 'Hello there',
                  time: '10:42',
                ),
                SgChatBubble(
                  kind: SgChatBubbleKind.outgoing,
                  text: 'Hello back',
                  time: '10:43',
                ),
                SgChatBubble(
                  kind: SgChatBubbleKind.whisper,
                  text: 'Only for a moment',
                  time: '10:44',
                  whisperLabel: 'Whisper',
                ),
                SgChatBubble(
                  kind: SgChatBubbleKind.system,
                  text: 'Messages are end-to-end encrypted',
                  time: '10:45',
                ),
              ],
            ),
          ),
        ),
      );
      final incoming = find.byKey(const ValueKey('sg-bubble-incoming'));
      final outgoing = find.byKey(const ValueKey('sg-bubble-outgoing'));
      final whisper = find.byKey(const ValueKey('sg-bubble-whisper'));
      final system = find.byKey(const ValueKey('sg-bubble-system'));
      expect(incoming, findsOneWidget);
      expect(outgoing, findsOneWidget);
      expect(whisper, findsOneWidget);
      expect(system, findsOneWidget);

      final incomingBox =
          tester.widget<Container>(incoming).decoration as BoxDecoration;
      expect(incomingBox.color, dusk.bubbleIn);
      expect(
        incomingBox.borderRadius,
        BorderRadius.circular(SgTokens.radius['bubble']!),
      );
      final outgoingBox =
          tester.widget<Container>(outgoing).decoration as BoxDecoration;
      expect((outgoingBox.gradient as LinearGradient).colors, [
        SgTokens.brand.ember,
        SgTokens.brand.rose,
      ]);
      final whisperOpacity = tester.widget<Opacity>(
        find.ancestor(of: whisper, matching: find.byType(Opacity)).first,
      );
      expect(whisperOpacity.opacity, 0.78);
      expect(
        find.descendant(of: whisper, matching: find.byType(SgIcon)),
        findsOneWidget,
      );

      final incomingRect = tester.getRect(incoming);
      final timeFinder = find.byWidgetPredicate(
        (widget) => widget is SgBidiText && widget.text == '10:42',
      );
      final timeRect = tester.getRect(timeFinder);
      expect(timeRect.right, closeTo(incomingRect.right - 14, 0.6));
      expect(timeRect.bottom, closeTo(incomingRect.bottom - 10, 0.6));
      expect(timeRect.right, greaterThan(incomingRect.center.dx));
      final whisperRect = tester.getRect(whisper);
      expect(whisperRect.width, lessThanOrEqualTo(360 * 0.6 + 0.5));

      await tester.pumpWidget(
        sgControlTestApp(
          child: const SizedBox(
            width: 360,
            child: SgChatBubble(
              kind: SgChatBubbleKind.outgoing,
              text: 'A much longer outgoing message that must wrap inside the seventy-eight percent bubble width instead of growing without a limit.',
              time: '10:46',
            ),
          ),
        ),
      );
      final longRect = tester.getRect(
        find.byKey(const ValueKey('sg-bubble-outgoing')),
      );
      expect(longRect.width, lessThanOrEqualTo(360 * 0.78 + 0.5));
    },
  );

  testWidgets('CMP-17 rule badge uses a 15 dp amber icon inside a pill', (
    tester,
  ) async {
    await tester.pumpWidget(
      sgControlTestApp(
        child: const SizedBox(
          width: 280,
          child: SgRuleBadge(
            icon: 'shield-check',
            label: 'Disappears after reading',
          ),
        ),
      ),
    );
    final icon = tester.widget<SgIcon>(find.byType(SgIcon));
    expect(icon.size, 15);
    expect(icon.color, dusk.warning);
    expect(find.byKey(const ValueKey('sg-rule-badge')), findsOneWidget);
    expect(find.text('Disappears after reading'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const ValueKey('sg-rule-badge'))).height,
      greaterThanOrEqualTo(24),
    );
  });

  testWidgets(
    'CMP-18 reaction bar keeps 44 high visual inside 48 targets and double-tap chooses an emoji',
    (tester) async {
      final reacted = <String>[];
      final chosen = <String>[];
      await tester.pumpWidget(
        sgControlTestApp(
          child: SgReactionBar(
            emojis: const ['👍', '❤️', '😂'],
            onReact: reacted.add,
            chosenEmoji: '👍',
            onChoose: chosen.add,
          ),
        ),
      );
      expect(
        tester
            .getSize(find.byKey(const ValueKey('sg-reaction-bar-body')))
            .height,
        44,
      );
      final targets = find.descendant(
        of: find.byType(SgReactionBar),
        matching: find.byType(SizedBox),
      );
      final cellSizes = targets
          .evaluate()
          .map((element) => tester.getSize(find.byWidget(element.widget)))
          .where((size) => size == const Size(48, 48));
      expect(cellSizes.length, greaterThanOrEqualTo(3));
      await tester.tap(find.text('👍'));
      await tester.pump();
      expect(reacted, ['👍']);

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgReactionBar(
            emojis: const ['👍', '❤️'],
            onReact: reacted.add,
            onChoose: chosen.add,
          ),
        ),
      );
      await tester.tap(find.text('❤️'));
      await tester.pump(const Duration(milliseconds: 20));
      await tester.tap(find.text('❤️'));
      await tester.pump();
      expect(reacted, ['👍', '❤️']);
      expect(chosen, ['❤️']);

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgReactionBar(
            variant: SgReactionBarVariant.full,
            emojis: const ['👍', '❤️', '😂', '😮', '😢'],
            onReact: reacted.add,
          ),
        ),
      );
      expect(find.byKey(const ValueKey('sg-reaction-full')), findsOneWidget);
      expect(find.text('😢'), findsOneWidget);
    },
  );

  testWidgets(
    'CMP-19 composer sends text, grows to six lines and reorders quick actions',
    (tester) async {
      final sent = <String>[];
      var attached = 0;
      final quick = <SgComposerQuickAction>[
        SgComposerQuickAction(
          id: 'attach',
          icon: 'paperclip',
          semanticLabel: 'Attach a file',
          onPressed: () => attached++,
        ),
        const SgComposerQuickAction(
          id: 'camera',
          icon: 'camera',
          semanticLabel: 'Camera',
          onPressed: _noop,
        ),
        const SgComposerQuickAction(
          id: 'photos',
          icon: 'image',
          semanticLabel: 'Photos',
          onPressed: _noop,
        ),
      ];
      List<String>? reordered;
      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 360,
            child: SgComposer(
              hintText: 'Write a message',
              sendLabel: 'Send message',
              attachLabel: 'Attach a file',
              onAttach: () => attached++,
              onSend: sent.add,
              quickActions: quick,
              onQuickActionsReordered: (actions) {
                reordered = actions.map((action) => action.id).toList();
              },
            ),
          ),
        ),
      );
      final bodyHeight = tester
          .getSize(find.byKey(const ValueKey('sg-composer-body')))
          .height;
      expect(bodyHeight, greaterThanOrEqualTo(56 + 48));
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-composer-send-visual'))),
        const Size(44, 44),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-composer-send-target'))),
        const Size(48, 48),
      );
      final input = tester.widget<TextField>(
        find.byKey(const ValueKey('sg-composer-input')),
      );
      expect(input.maxLines, 6);
      await tester.enterText(
        find.byKey(const ValueKey('sg-composer-input')),
        '  Hello there  ',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('sg-composer-send-target')));
      await tester.pump();
      expect(sent, ['Hello there']);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('sg-composer-input')))
            .controller!
            .text,
        isEmpty,
      );

      final reorderList = tester.widget<ReorderableListView>(
        find.byType(ReorderableListView),
      );
      reorderList.onReorderItem!(0, 2);
      await tester.pump();
      expect(reordered, ['camera', 'photos', 'attach']);

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgComposer(
            hintText: 'Write a message',
            sendLabel: 'Send message',
            onSend: sent.add,
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-composer-body'))).height,
        56,
      );
      expect(
        tester
            .widget<SgPressable>(
              find.byKey(const ValueKey('sg-composer-send-target')),
            )
            .onTap,
        isNull,
      );
    },
  );

  testWidgets(
    'CMP-19 composer supports voice, edit and reply variants with cancel',
    (tester) async {
      var recorded = 0;
      await tester.pumpWidget(
        sgControlTestApp(
          child: SgComposer(
            variant: SgComposerVariant.voice,
            sendLabel: 'Send',
            onSend: _noopText,
            recordLabel: 'Record voice message',
            hintText: 'Hold to record',
            onRecord: () => recorded++,
          ),
        ),
      );
      expect(find.byKey(const ValueKey('sg-composer-input')), findsNothing);
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-composer-record'))).height,
        48,
      );
      await tester.tap(find.byKey(const ValueKey('sg-composer-record')));
      expect(recorded, 1);

      var cancelled = 0;
      final controller = TextEditingController(text: 'Draft reply');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        sgControlTestApp(
          child: SgComposer(
            variant: SgComposerVariant.reply,
            controller: controller,
            hintText: 'Reply',
            sendLabel: 'Send reply',
            contextLabel: 'Replying to',
            contextText: 'Original message',
            cancelLabel: 'Cancel reply',
            onCancel: () => cancelled++,
            onSend: _noopText,
          ),
        ),
      );
      expect(find.byKey(const ValueKey('sg-composer-context')), findsOneWidget);
      expect(find.text('Original message'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('sg-composer-input')))
            .controller!
            .text,
        'Draft reply',
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('sg-composer-context')),
          matching: find.byType(SgPressable),
        ),
      );
      expect(cancelled, 1);

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgComposer(
            variant: SgComposerVariant.edit,
            controller: controller,
            hintText: 'Edit',
            sendLabel: 'Save edit',
            contextLabel: 'Editing message',
            contextText: 'Old text',
            onSend: _noopText,
          ),
        ),
      );
      expect(find.byKey(const ValueKey('sg-composer-context')), findsOneWidget);
      expect(find.byKey(const ValueKey('sg-composer-input')), findsOneWidget);
    },
  );

  testWidgets(
    'CMP-20 top app bars cover standard, large collapse, Vault and search',
    (tester) async {
      var actionTaps = 0;
      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 360,
            child: SgTopAppBar(
              title: 'Chats',
              subtitle: '12 unread',
              leadingAction: const SgTopBarAction(
                icon: 'chat-circle-dots',
                semanticLabel: 'Menu',
                onPressed: _noop,
              ),
              actions: [
                SgTopBarAction(
                  icon: 'magnifying-glass',
                  semanticLabel: 'Search chats',
                  onPressed: () => actionTaps++,
                ),
              ],
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-top-app-bar'))).height,
        64,
      );
      await tester.tap(find.byKey(const ValueKey('sg-top-bar-action-0')));
      expect(actionTaps, 1);

      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 360,
            height: 400,
            child: Column(
              children: [
                SgTopAppBar(
                  variant: SgTopAppBarVariant.large,
                  title: 'Chats',
                  controller: scrollController,
                ),
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: 30,
                    itemBuilder: (context, index) =>
                        SizedBox(height: 64, child: Text('Row $index')),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-top-app-bar'))).height,
        112,
      );
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pump();
      expect(scrollController.offset, greaterThan(48));
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-top-app-bar'))).height,
        64,
      );

      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 360,
            child: SgTopAppBar(
              variant: SgTopAppBarVariant.vault,
              title: 'Vault',
              leadingAction: const SgTopBarAction(
                icon: 'vault',
                semanticLabel: 'Vault',
                onPressed: _noop,
              ),
              actions: const [
                SgTopBarAction(
                  icon: 'lock-key',
                  semanticLabel: 'Lock Vault',
                  onPressed: _noop,
                ),
              ],
            ),
          ),
        ),
      );
      final vaultDecoration =
          tester
                  .widget<Container>(
                    find.byKey(const ValueKey('sg-top-app-bar')),
                  )
                  .decoration
              as BoxDecoration;
      expect(vaultDecoration.color, dusk.vault);
      final vaultIcon = tester.widget<SgIcon>(
        find.descendant(
          of: find.byKey(const ValueKey('sg-top-bar-leading')),
          matching: find.byType(SgIcon),
        ),
      );
      expect(vaultIcon.color, dusk.onVault);

      String? query;
      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 360,
            child: SgTopAppBar(
              variant: SgTopAppBarVariant.search,
              searchHintText: 'Search messages',
              searchSemanticLabel: 'Search messages',
              onSearchChanged: (value) => query = value,
            ),
          ),
        ),
      );
      expect(
        tester
            .getSize(
              find.descendant(
                of: find.byType(SgTopAppBar),
                matching: find.byKey(const ValueKey('sg-text-field-target')),
              ),
            )
            .height,
        48,
      );
      expect(
        tester
            .getSize(
              find.descendant(
                of: find.byType(SgTopAppBar),
                matching: find.byKey(const ValueKey('sg-text-field-box')),
              ),
            )
            .height,
        44,
      );
      await tester.enterText(
        find.byKey(const ValueKey('sg-text-field-input')),
        'hello',
      );
      expect(query, 'hello');
    },
  );

  testWidgets(
    'CMP-21 bottom navigation has four tabs, 80 high with labels and active pill',
    (tester) async {
      var selected = -1;
      const destinations = [
        SgNavigationDestination(icon: 'chat-circle-dots', label: 'Chats'),
        SgNavigationDestination(icon: 'aperture', label: 'Moments'),
        SgNavigationDestination(icon: 'phone', label: 'Calls'),
        SgNavigationDestination(icon: 'user-circle', label: 'You'),
      ];
      await tester.pumpWidget(
        sgControlTestApp(
          child: SizedBox(
            width: 360,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: SgBottomNavigation(
                destinations: destinations,
                currentIndex: 0,
                onSelected: (index) => selected = index,
              ),
            ),
          ),
        ),
      );
      expect(
        tester
            .getSize(find.byKey(const ValueKey('sg-bottom-navigation')))
            .height,
        80,
      );
      for (final destination in destinations) {
        expect(find.text(destination.label), findsOneWidget);
      }
      final activePill = tester.widget<Container>(
        find.byKey(const ValueKey('sg-bottom-nav-pill-0')),
      );
      expect(
        (activePill.decoration as BoxDecoration).color,
        dusk.accentFill.withValues(alpha: 0.22),
      );
      final activeIcon = tester.widget<SgIcon>(
        find.descendant(
          of: find.byKey(const ValueKey('sg-nav-destination-0')),
          matching: find.byType(SgIcon),
        ),
      );
      expect(activeIcon.active, isTrue);
      final inactiveIcon = tester.widget<SgIcon>(
        find.descendant(
          of: find.byKey(const ValueKey('sg-nav-destination-3')),
          matching: find.byType(SgIcon),
        ),
      );
      expect(inactiveIcon.active, isFalse);
      await tester.tap(find.byKey(const ValueKey('sg-nav-destination-2')));
      expect(selected, 2);

      expect(
        () => SgBottomNavigation(
          destinations: destinations.take(3).toList(),
          currentIndex: 0,
          onSelected: (_) {},
        ),
        throwsAssertionError,
      );
    },
  );

  testWidgets(
    'CMP-22 navigation rail is 72 wide, expands labels and supports four to six destinations',
    (tester) async {
      var selected = -1;
      final destinations = const [
        SgNavigationDestination(icon: 'chat-circle-dots', label: 'Chats'),
        SgNavigationDestination(icon: 'aperture', label: 'Moments'),
        SgNavigationDestination(icon: 'phone', label: 'Calls'),
        SgNavigationDestination(icon: 'user-circle', label: 'You'),
        SgNavigationDestination(icon: 'vault', label: 'Vault'),
      ];
      await tester.pumpWidget(
        sgControlTestApp(
          child: SgNavigationRail(
            destinations: destinations,
            currentIndex: 0,
            onSelected: (index) => selected = index,
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-navigation-rail'))).width,
        72,
      );
      expect(find.text('Chats'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('sg-rail-destination-1')));
      expect(selected, 1);

      await tester.pumpWidget(
        sgControlTestApp(
          child: SgNavigationRail(
            destinations: destinations,
            currentIndex: 2,
            expanded: true,
            onSelected: (index) => selected = index,
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('sg-navigation-rail'))).width,
        120,
      );
      for (final destination in destinations) {
        expect(find.text(destination.label), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('sg-rail-pill-2')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sg-rail-destination-4')));
      expect(selected, 4);

      expect(
        () => SgNavigationRail(
          destinations: destinations.take(3).toList(),
          currentIndex: 0,
          onSelected: (_) {},
        ),
        throwsAssertionError,
      );
      expect(
        () => SgNavigationRail(
          destinations: [
            ...destinations,
            const SgNavigationDestination(icon: 'gear', label: 'Settings'),
            const SgNavigationDestination(icon: 'bell', label: 'Alerts'),
          ],
          currentIndex: 0,
          onSelected: (_) {},
        ),
        throwsAssertionError,
      );
    },
  );

  testWidgets(
    'CMP-16 bubble uses the full cap when the parent width is unbounded',
    (tester) async {
      await tester.pumpWidget(
        sgControlTestApp(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SgChatBubble(
              text: 'A short message inside an unbounded horizontal parent still respects its maximum width.',
              time: '10:47',
              maxWidth: 300,
            ),
          ),
        ),
      );
      final rect = tester.getRect(
        find.byKey(const ValueKey('sg-bubble-incoming')),
      );
      expect(rect.width, lessThanOrEqualTo(300.5));
      expect(rect.width, greaterThan(150));
    },
  );

  testWidgets(
    'CMP-18 reaction visual is 44 dp and stale double-tap suppression clears',
    (tester) async {
      final reacted = <String>[];
      final chosen = <String>[];
      await tester.pumpWidget(
        sgControlTestApp(
          child: SgReactionBar(
            emojis: const ['👍', '❤️'],
            onReact: reacted.add,
            onChoose: chosen.add,
          ),
        ),
      );
      final visual = tester.widget<AnimatedContainer>(
        find
            .descendant(
              of: find.byType(SgReactionBar),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      expect(visual.constraints!.maxWidth, SgTokens.component.reactionVisual);
      expect(visual.constraints!.maxHeight, SgTokens.component.reactionVisual);

      final emoji = find.byWidgetPredicate(
        (widget) => widget is Text && widget.data == '👍',
      );
      await tester.tap(emoji);
      await tester.pump();
      await tester.tap(emoji);
      await tester.pump();
      expect(reacted, ['👍']);
      expect(chosen, ['👍']);

      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(emoji);
      await tester.pump();
      expect(reacted, ['👍', '👍']);
    },
  );

  testWidgets('CMP-09 toggle thumb follows the reading direction in RTL', (
    tester,
  ) async {
    await tester.pumpWidget(
      sgControlTestApp(
        direction: TextDirection.rtl,
        child: SgToggle(
          value: true,
          explanation: 'Show previews',
          onChanged: _noopBool,
        ),
      ),
    );
    final track = tester.getRect(find.byKey(const ValueKey('sg-toggle-track')));
    final thumb = tester.getRect(find.byKey(const ValueKey('sg-toggle-thumb')));
    expect(thumb.center.dx, lessThan(track.center.dx));
  });
}
