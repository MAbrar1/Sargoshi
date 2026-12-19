// @summary Golden tests for CMP-12 to CMP-22 in Dusk, Parchment, AMOLED and High-contrast Dark, RTL in Dusk, and each bubble at 200% text.
// SG:CMP-12 SG:CMP-13 SG:CMP-14 SG:CMP-15 SG:CMP-16 SG:CMP-17 SG:CMP-18 SG:CMP-19 SG:CMP-20 SG:CMP-21 SG:CMP-22
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/core/theme/generated/sargoshi_tokens.g.dart';
import 'package:sargoshi/core/theme/sg_theme.dart';
import 'package:sargoshi/shared/sg_identity.dart';
import 'package:sargoshi/shared/sg_messaging.dart';

const _themes = ['dusk', 'parchment', 'amoled', 'hc-dark'];
const _components = [
  'avatar',
  'badge',
  'list_tile',
  'card',
  'bubble',
  'rule_badge',
  'reaction_bar',
  'composer',
  'top_app_bar',
  'bottom_navigation',
  'navigation_rail',
];

void _noop() {}
void _noopText(String _) {}

String _t(bool rtl, String en, String ur) => rtl ? ur : en;

Widget _gap(double size) => SizedBox(height: size);

Widget _demo(String name, {required bool rtl}) {
  switch (name) {
    case 'avatar':
      return Wrap(
        spacing: SgTokens.space[1],
        runSpacing: SgTokens.space[1],
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SgAvatar(name: _t(rtl, 'Sara Ali', 'سارا علی'), size: 24),
          SgAvatar(name: _t(rtl, 'Sara Ali', 'سارا علی'), size: 32),
          SgAvatar(name: _t(rtl, 'Sara Ali', 'سارا علی'), size: 38),
          SgAvatar(name: _t(rtl, 'Sara Ali', 'سارا علی'), size: 48),
          SgAvatar(name: _t(rtl, 'Sara Ali', 'سارا علی'), size: 64),
          SgAvatar(
            name: _t(rtl, 'Sara Ali', 'سارا علی'),
            size: 96,
            shape: SgAvatarShape.roundedSquare,
          ),
        ],
      );
    case 'badge':
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SgBadge(count: 3),
          SizedBox(width: SgTokens.space[2]),
          const SgBadge(count: 120, maxCount: 99),
          SizedBox(width: SgTokens.space[2]),
          const SgBadge(
            variant: SgBadgeVariant.dot,
            semanticLabel: 'Unread',
          ),
        ],
      );
    case 'list_tile':
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SgListTile(
            title: _t(rtl, 'Chats', 'چیٹس'),
            leadingIcon: 'chat-circle-dots',
            trailing: const SgBadge(count: 3),
            onTap: _noop,
          ),
          SgListTile(
            title: _t(rtl, 'Sara Ali', 'سارا علی'),
            subtitle: _t(rtl, 'Sent the photos', 'تصاویر بھیج دیں'),
            variant: SgListTileVariant.twoLine,
            leading: SgAvatar(name: _t(rtl, 'Sara Ali', 'سارا علی'), size: 38),
            trailing: const SgBadge(count: 2),
            onTap: _noop,
          ),
          SgListTile(
            title: _t(rtl, 'Backup ready', 'بیک اپ تیار'),
            subtitle: _t(rtl, 'Last checked 10:42', 'آخری جانچ 10:42'),
            supportingText: _t(rtl, 'Tap to see details', 'تفصیل دیکھیں'),
            variant: SgListTileVariant.threeLine,
            leadingIcon: 'cloud-check',
            trailing: const SgBadge(count: 1),
            onTap: _noop,
          ),
        ],
      );
    case 'card':
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SgCard(
            child: Text(_t(rtl, 'Backup is ready', 'بیک اپ تیار ہے')),
          ),
          _gap(SgTokens.space[1]),
          SgCard(
            variant: SgCardVariant.outlined,
            child: Text(_t(rtl, 'Outlined card', 'خاکہ دار کارڈ')),
          ),
          _gap(SgTokens.space[1]),
          SgCard(
            variant: SgCardVariant.alert,
            severity: SgCardSeverity.warning,
            child: Text(_t(rtl, 'Check this device', 'یہ ڈیوائس جانچیں')),
          ),
        ],
      );
    case 'bubble':
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SgChatBubble(
            kind: SgChatBubbleKind.incoming,
            text: _t(rtl, 'Hello there', 'السلام علیکم'),
            time: '10:42',
          ),
          _gap(SgTokens.space[1]),
          SgChatBubble(
            kind: SgChatBubbleKind.outgoing,
            text: _t(rtl, 'Hello back', 'وعلیکم السلام'),
            time: '10:43',
          ),
          _gap(SgTokens.space[1]),
          SgChatBubble(
            kind: SgChatBubbleKind.whisper,
            text: _t(rtl, 'Only for a moment', 'صرف ایک لمحے کے لیے'),
            time: '10:44',
            whisperLabel: _t(rtl, 'Whisper', 'سرگوشی'),
          ),
          _gap(SgTokens.space[1]),
          SgChatBubble(
            kind: SgChatBubbleKind.system,
            text: _t(
              rtl,
              'Messages are end-to-end encrypted',
              'پیغامات سرے سے سرے تک خفیف ہیں',
            ),
            time: '10:45',
          ),
        ],
      );
    case 'rule_badge':
      return Wrap(
        spacing: SgTokens.space[1],
        runSpacing: SgTokens.space[1],
        children: [
          SgRuleBadge(
            icon: 'shield-check',
            label: _t(rtl, 'Visible to both sides', 'دونوں کو نظر آتا ہے'),
          ),
          SgRuleBadge(
            icon: 'eye-slash',
            label: _t(rtl, 'Disappears after reading', 'پڑھنے کے بعد غائب'),
          ),
        ],
      );
    case 'reaction_bar':
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SgReactionBar(
            emojis: const ['👍', '❤️', '😂', '😮'],
            chosenEmoji: '❤️',
            onReact: _noopText,
            onChoose: _noopText,
          ),
          _gap(SgTokens.space[1]),
          SgReactionBar(
            variant: SgReactionBarVariant.full,
            emojis: const ['👍', '❤️', '😂', '😮', '😢'],
            chosenEmoji: '👍',
            onReact: _noopText,
          ),
        ],
      );
    case 'composer':
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SgComposer(
            hintText: _t(rtl, 'Write a message', 'پیغام لکھیں'),
            sendLabel: _t(rtl, 'Send message', 'پیغام بھیجیں'),
            attachLabel: _t(rtl, 'Attach a file', 'فائل لگائیں'),
            onAttach: _noop,
            onSend: _noopText,
            quickActions: [
              SgComposerQuickAction(
                id: 'attach',
                icon: 'paperclip',
                semanticLabel: _t(rtl, 'Attach', 'لگائیں'),
                onPressed: _noop,
              ),
              SgComposerQuickAction(
                id: 'camera',
                icon: 'camera',
                semanticLabel: _t(rtl, 'Camera', 'کیمرہ'),
                onPressed: _noop,
              ),
              SgComposerQuickAction(
                id: 'photos',
                icon: 'image',
                semanticLabel: _t(rtl, 'Photos', 'تصاویر'),
                onPressed: _noop,
              ),
            ],
          ),
          _gap(SgTokens.space[1]),
          SgComposer(
            variant: SgComposerVariant.reply,
            hintText: _t(rtl, 'Reply', 'جواب'),
            sendLabel: _t(rtl, 'Send reply', 'جواب بھیجیں'),
            contextLabel: _t(rtl, 'Replying to', 'جواب دیں'),
            contextText: _t(rtl, 'Original message', 'اصل پیغام'),
            cancelLabel: _t(rtl, 'Cancel reply', 'جواب منسوخ کریں'),
            onCancel: _noop,
            onSend: _noopText,
          ),
        ],
      );
    case 'top_app_bar':
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SgTopAppBar(
            title: _t(rtl, 'Chats', 'چیٹس'),
            subtitle: _t(rtl, '12 unread', '12 ان پڑھے'),
            leadingAction: SgTopBarAction(
              icon: 'chat-circle-dots',
              semanticLabel: _t(rtl, 'Menu', 'مینو'),
              onPressed: _noop,
            ),
            actions: [
              SgTopBarAction(
                icon: 'magnifying-glass',
                semanticLabel: _t(rtl, 'Search', 'تلاش'),
                onPressed: _noop,
              ),
              SgTopBarAction(
                icon: 'gear',
                semanticLabel: _t(rtl, 'Settings', 'ترتیبات'),
                onPressed: _noop,
              ),
            ],
          ),
          _gap(SgTokens.space[1]),
          SgTopAppBar(
            variant: SgTopAppBarVariant.large,
            title: _t(rtl, 'Moments', 'لمحات'),
            leadingAction: SgTopBarAction(
              icon: 'aperture',
              semanticLabel: _t(rtl, 'Moments', 'لمحات'),
              onPressed: _noop,
            ),
          ),
        ],
      );
    case 'bottom_navigation':
      return SgBottomNavigation(
        destinations: [
          SgNavigationDestination(
            icon: 'chat-circle-dots',
            label: _t(rtl, 'Chats', 'چیٹس'),
          ),
          SgNavigationDestination(
            icon: 'aperture',
            label: _t(rtl, 'Moments', 'لمحات'),
          ),
          SgNavigationDestination(
            icon: 'phone',
            label: _t(rtl, 'Calls', 'کالز'),
          ),
          SgNavigationDestination(
            icon: 'user-circle',
            label: _t(rtl, 'You', 'آپ'),
          ),
        ],
        currentIndex: 0,
        onSelected: (_) {},
      );
    case 'navigation_rail':
      final destinations = [
        SgNavigationDestination(
          icon: 'chat-circle-dots',
          label: _t(rtl, 'Chats', 'چیٹس'),
        ),
        SgNavigationDestination(
          icon: 'aperture',
          label: _t(rtl, 'Moments', 'لمحات'),
        ),
        SgNavigationDestination(
          icon: 'phone',
          label: _t(rtl, 'Calls', 'کالز'),
        ),
        SgNavigationDestination(
          icon: 'user-circle',
          label: _t(rtl, 'You', 'آپ'),
        ),
      ];
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SgNavigationRail(
            destinations: destinations,
            currentIndex: 0,
            onSelected: (_) {},
          ),
          SizedBox(width: SgTokens.space[2]),
          SgNavigationRail(
            destinations: destinations,
            currentIndex: 1,
            expanded: true,
            onSelected: (_) {},
          ),
        ],
      );
    default:
      throw ArgumentError.value(name, 'name');
  }
}

Widget _preview(
  String name,
  String theme, {
  required bool rtl,
  double textScale = 1,
}) {
  final resolved = SgThemeData.resolve(themeId: theme, accentId: 'dawn');
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: resolved.themeData,
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
      ),
      child: app ?? const SizedBox.shrink(),
    ),
    home: Scaffold(
      backgroundColor: resolved.tokenTheme.bg,
      body: SingleChildScrollView(
        child: Center(
          child: Directionality(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: RepaintBoundary(
              key: const ValueKey('sg-preview'),
              child: Container(
                width: 360,
                padding: EdgeInsets.all(SgTokens.space[3]),
                color: resolved.tokenTheme.bg,
                child: _demo(name, rtl: rtl),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Widget _bubblePreview(
  SgChatBubbleKind kind, {
  required bool rtl,
  required double textScale,
}) {
  final resolved = SgThemeData.resolve(themeId: 'dusk', accentId: 'dawn');
  final text = switch (kind) {
    SgChatBubbleKind.incoming => _t(rtl, 'Hello there', 'السلام علیکم'),
    SgChatBubbleKind.outgoing => _t(rtl, 'Hello back', 'وعلیکم السلام'),
    SgChatBubbleKind.whisper => _t(
      rtl,
      'Only for a moment',
      'صرف ایک لمحے کے لیے',
    ),
    SgChatBubbleKind.system => _t(
      rtl,
      'Messages are end-to-end encrypted',
      'پیغامات سرے سے سرے تک خفیف ہیں',
    ),
  };
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: resolved.themeData,
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
      ),
      child: app ?? const SizedBox.shrink(),
    ),
    home: Scaffold(
      backgroundColor: resolved.tokenTheme.bg,
      body: Center(
        child: Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: RepaintBoundary(
            key: const ValueKey('sg-preview'),
            child: Container(
              width: 360,
              padding: EdgeInsets.all(SgTokens.space[3]),
              color: resolved.tokenTheme.bg,
              child: SgChatBubble(
                kind: kind,
                text: text,
                time: '10:42',
                whisperLabel: kind == SgChatBubbleKind.whisper
                    ? _t(rtl, 'Whisper', 'سرگوشی')
                    : null,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  for (final theme in _themes) {
    for (final name in _components) {
      testWidgets('$name golden in $theme', (tester) async {
        await tester.pumpWidget(_preview(name, theme, rtl: false));
        await expectLater(
          find.byKey(const ValueKey('sg-preview')),
          matchesGoldenFile('goldens/chat_${theme}_$name.png'),
        );
      });
    }
  }
  for (final name in _components) {
    testWidgets('$name RTL golden in dusk', (tester) async {
      await tester.pumpWidget(_preview(name, 'dusk', rtl: true));
      await expectLater(
        find.byKey(const ValueKey('sg-preview')),
        matchesGoldenFile('goldens/chat_dusk_${name}_rtl.png'),
      );
    });
  }
  for (final kind in SgChatBubbleKind.values) {
    final variants = [
      ('ltr', false, 1.0),
      ('rtl', true, 1.0),
      ('200_ltr', false, 2.0),
      ('200_rtl', true, 2.0),
    ];
    for (final entry in variants) {
      testWidgets('bubble ${kind.name} golden ${entry.$1}', (tester) async {
        await tester.pumpWidget(
          _bubblePreview(kind, rtl: entry.$2, textScale: entry.$3),
        );
        await expectLater(
          find.byKey(const ValueKey('sg-preview')),
          matchesGoldenFile('goldens/bubble_${kind.name}_${entry.$1}.png'),
        );
      });
    }
  }
}
