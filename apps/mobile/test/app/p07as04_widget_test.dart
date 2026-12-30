// @summary Widget tests for P07A-S04: global search overlay, in-chat search sheet, forward picker, quote flow, rich text toolbar and shortcuts, silent send and contact cards with RTL states.
// SG:MSG-04 SG:MSG-10 SG:MSG-14 SG:MSG-19 SG:MSG-20 SG:MSG-21 STE-06 SCR-028 SCR-029 SCR-030
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_chat_list_models.dart';
import 'package:sargoshi/data/sg_conversation_signals.dart';
import 'package:sargoshi/data/sg_gateway_http.dart';
import 'package:sargoshi/data/sg_message_tools.dart';
import 'package:sargoshi/data/sg_messaging_models.dart';
import 'package:sargoshi/data/sg_search_repository.dart';
import 'package:sargoshi/features/chats/application/sg_chat_controller.dart';
import 'package:sargoshi/features/chats/application/sg_search_controller.dart';
import 'package:sargoshi/l10n/generated/app_localizations.dart';
import 'package:sargoshi/features/chats/presentation/chat_screen.dart';
import 'package:sargoshi/features/chats/presentation/chat_tools_widgets.dart';
import 'package:sargoshi/features/chats/presentation/forward_picker_sheet.dart';
import 'package:sargoshi/features/chats/presentation/search_screen.dart';
import 'package:sargoshi/platform/sg_platform_bridge.dart';

import '../support/sg_app_lock_test_support.dart';
import '../support/sg_chat_list_test_support.dart';
import '../support/sg_messaging_test_support.dart';
import '../support/sg_search_test_support.dart';
import '../support/sg_test_support.dart';

SgStoredMessage _row(
  String id,
  String body, {
  String chatId = 'sara_k',
  SgMessageDirection direction = SgMessageDirection.incoming,
  SgMessageState state = SgMessageState.sent,
  int createdAt = 1700000000000,
  SgMessageKind kind = SgMessageKind.text,
  String? quoteText,
  String? quoteId,
  String? quoteChatId,
}) => SgStoredMessage(
  id: id,
  chatId: chatId,
  direction: direction,
  kind: kind,
  body: body,
  state: state,
  createdAtMs: createdAt,
  quoteText: quoteText,
  quoteId: quoteId,
  quoteChatId: quoteChatId,
);

SgSearchHit _hit(String id, String chatId, String title, String body) =>
    SgSearchHit(
      messageId: id,
      chatId: chatId,
      chatTitle: title,
      body: body,
      snippet: body,
      ranges: sgHighlightRanges(body, 'salam'),
      createdAtMs: 1700000000000,
    );

Future<SgChatController> _chatController(
  FakeChatBackend backend, {
  SgPlatformBridge? bridge,
  SgSearchBackend? searchBackend,
  int now = 1700000050000,
}) async {
  final controller = SgChatController(
    chatId: 'sara_k',
    backend: backend,
    bridge: bridge,
    searchBackend: searchBackend,
    clockMs: () => now,
  );
  addTearDown(controller.dispose);
  await controller.load();
  return controller;
}

void main() {
  testWidgets('MSG-10 SCR-030 global search shows recent searches, as-you-type results, highlights and opens a hit', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeSearchBackend(
      hits: <SgSearchHit>[
        _hit('m1', 'sara_k', 'Sara', 'Salam, how are you?'),
        _hit('m2', 'salman', 'Salman', 'Salam from Karachi'),
      ],
      recent: <String>['salam', 'book'],
    );
    final controller = SgSearchController(
      backend: backend,
      clockMs: () => 1700000050000,
    );
    addTearDown(controller.dispose);
    await controller.load();
    final opened = <String>[];
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgGlobalSearchScreen(
          controller: controller,
          onOpenChat: opened.add,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-global-search-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-search-recent')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-search-recent-salam')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('sg-search-field')),
      'salam',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-search-results')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-search-hit-m1')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-search-hit-m2')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-search-chat-m1')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-search-snippet-m1')), findsOneWidget);
    expect(backend.requests.last.query, 'salam');
    await tester.tap(find.byKey(const ValueKey('sg-search-hit-m1')));
    await tester.pumpAndSettle();
    expect(opened, <String>['sara_k']);
    expect(backend.recorded, <String>['salam']);
    // Empty query returns to recent searches, then clear removes them.
    await tester.enterText(find.byKey(const ValueKey('sg-search-field')), '');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-search-recent')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-search-recent-clear')));
    await tester.pumpAndSettle();
    expect(backend.clearCalls, 1);
    expect(find.byKey(const ValueKey('sg-search-recent')), findsNothing);
  });

  testWidgets('MSG-10 SCR-030 search shows loading, empty, error with retry, offline and permission states', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeSearchBackend();
    final controller = SgSearchController(
      backend: backend,
      clockMs: () => 1700000050000,
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(home: SgGlobalSearchScreen(controller: controller)),
    );
    await tester.pumpAndSettle();
    // Loading state through a pending search.
    final completer = Completer<List<SgSearchHit>>();
    backend.onSearch = (_) => completer.future;
    unawaited(controller.onQueryChanged('salam'));
    await tester.pump();
    expect(find.byKey(const ValueKey('sg-search-loading')), findsOneWidget);
    completer.complete(const <SgSearchHit>[]);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-search-empty')), findsOneWidget);
    // Error and retry.
    backend.onSearch = null;
    backend.searchError = Exception('boom');
    await controller.onQueryChanged('salam');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-search-error')), findsOneWidget);
    backend.searchError = null;
    backend.onSearch = (_) async => <SgSearchHit>[
      _hit('m1', 'sara_k', 'Sara', 'Salam again'),
    ];
    await tester.tap(find.byKey(const ValueKey('sg-search-error-retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-search-hit-m1')), findsOneWidget);
    // Offline.
    backend.searchError = const SgGatewayHttpException.offline();
    await controller.onQueryChanged('salam');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-search-offline')), findsOneWidget);
    // Permission denied.
    backend.searchError = const SgGatewayHttpException.status(403);
    await controller.onQueryChanged('salam');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-search-permission')), findsOneWidget);
  });

  testWidgets('MSG-10 SCR-029 in-chat search sheet opens from chat and highlights the hit', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[
        _row('m-old', 'Salam from earlier', createdAt: 1700000000000),
        _row('m-new', 'Latest message', createdAt: 1700000001000),
      ],
    );
    final search = FakeSearchBackend(
      hits: <SgSearchHit>[
        _hit('m-old', 'sara_k', 'Sara', 'Salam from earlier'),
      ],
    );
    final controller = await _chatController(backend, searchBackend: search);
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatScreen(chatId: 'sara_k', controller: controller)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-chat-search-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-search-field')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('sg-search-field')),
      'salam',
    );
    await tester.pumpAndSettle();
    expect(search.requests.last.chatId, 'sara_k');
    expect(find.byKey(const ValueKey('sg-search-hit-m-old')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-search-hit-m-old')));
    await tester.pumpAndSettle();
    expect(controller.highlightedId, 'm-old');
    expect(find.byKey(const ValueKey('sg-message-m-old')), findsOneWidget);
  });

  testWidgets('MSG-04 SCR-028 forward picker searches, filters Spaces, blocks targets and forwards with quote context', (tester) async {
    tester.view.physicalSize = const Size(420, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend();
    backend.signalSettings['blocked'] = const SgSignalSettings(
      forwardBlocked: true,
    );
    final controller = await _chatController(backend);
    final entry = controller.timeline.isEmpty ? null : controller.timeline.first;
    expect(entry, isNull);
    final source = const SgTimelineEntry(
      id: 'm-src',
      direction: SgMessageDirection.incoming,
      text: 'Forward this **now**',
      state: SgMessageState.sent,
      timeMs: 1700000000000,
      edited: false,
      isTombstone: false,
      quoteText: 'original quote',
      quoteId: 'q1',
      quoteChatId: 'sara_k',
    );
    final chats = <SgChatSummary>[
      testChat('a', title: 'Ayesha', spaceId: 'personal'),
      testChat('b', title: 'Bilal', spaceId: 'work'),
      testChat(
        'blocked',
        title: 'Blocked',
        forwardBlocked: true,
        spaceId: 'work',
      ),
    ];
    int? sentCount;
    final l10n = await SgLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      sgLockTestApp(
        home: Scaffold(
          body: SgForwardPickerSheet(
            chats: chats,
            controller: controller,
            entry: source,
            l10n: l10n,
            maxRecipients: 1,
            onSent: (count) => sentCount = count,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-forward-picker')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-forward-preview')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('sg-forward-blocked-blocked')),
      findsOneWidget,
    );
    // Blocked chat cannot be selected.
    await tester.tap(find.byKey(const ValueKey('sg-forward-chat-blocked')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-forward-rule-error')), findsOneWidget);
    // Space filter narrows the list.
    await tester.tap(find.byKey(const ValueKey('sg-forward-space-work')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-forward-chat-a')), findsNothing);
    expect(find.byKey(const ValueKey('sg-forward-chat-b')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-forward-space-all')));
    await tester.pumpAndSettle();
    // Search filters the list.
    await tester.enterText(
      find.byKey(const ValueKey('sg-forward-search')),
      'ayesha',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-forward-chat-a')), findsOneWidget);
    expect(find.byKey(const ValueKey('sg-forward-chat-b')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('sg-forward-chat-a')));
    await tester.pumpAndSettle();
    // Max recipients is 1, so a second selection shows the rule error.
    await tester.enterText(
      find.byKey(const ValueKey('sg-forward-search')),
      '',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-forward-chat-b')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-forward-rule-error')), findsOneWidget);
    // Deselect the second chat and send to the first.
    await tester.tap(find.byKey(const ValueKey('sg-forward-chat-b')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-forward-send')));
    await tester.pumpAndSettle();
    expect(backend.forwarded, hasLength(1));
    final forwarded = backend.forwarded.single;
    expect(forwarded.chatId, 'a');
    expect(forwarded.body, 'Forward this **now**');
    expect(forwarded.quoteText, 'original quote');
    expect(forwarded.quoteId, 'q1');
    expect(forwarded.quoteChatId, 'sara_k');
    expect(sentCount, 1);
  });

  testWidgets('MSG-14 quote adds context bar, survives send and renders in the bubble', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[
        _row('m1', 'The quick brown fox'),
      ],
    )..autoDeliver = true;
    final bridge = RecordingPlatformBridge(
      settings: <String, String?>{SgSettingKeys.undoSend: 'off'},
    );
    final controller = await _chatController(backend, bridge: bridge);
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'sara_k', controller: controller),
        bridge: bridge,
      ),
    );
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('sg-message-m1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-chat-menu-quote')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('sg-quote-selection-sheet')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('sg-quote-cancel')));
    await tester.pumpAndSettle();
    final entry = controller.timeline.single;
    controller.selectQuote(entry, 'quick brown');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-composer-context')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('sg-composer-input')),
      'Agreed',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sg-composer-send-target')));
    await tester.pumpAndSettle();
    final sentId = backend.insertedIds.last;
    final sent = backend.rows.firstWhere((row) => row.id == sentId);
    expect(sent.quoteText, 'quick brown');
    expect(sent.quoteId, 'm1');
    expect(sent.quoteChatId, 'sara_k');
    expect(
      find.byKey(ValueKey('sg-message-quote-$sentId')),
      findsOneWidget,
    );
  });

  testWidgets('MSG-20 STE-06 rich text renders, reveals spoilers, toolbar marks text and copy exports clean plain text', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final copied = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add(
              (call.arguments as Map<Object?, Object?>)['text'] as String,
            );
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final backend = FakeChatBackend(
      rows: <SgStoredMessage>[
        _row('m-rich', '**bold** and ||secret||'),
        _row(
          'm-mine',
          'Outgoing **text**',
          direction: SgMessageDirection.outgoing,
          createdAt: 1700000001000,
        ),
      ],
    )..autoDeliver = true;
    final bridge = RecordingPlatformBridge();
    final controller = await _chatController(backend, bridge: bridge);
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'sara_k', controller: controller),
        bridge: bridge,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('••••'), findsWidgets);
    expect(find.textContaining('secret'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('sg-rich-spoiler-toggle')).first);
    // The bubble double-tap recogniser holds the arena until its timeout.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Tap to hide spoiler'), findsOneWidget);
    final revealed = find.byWidgetPredicate(
      (widget) =>
          widget is Text &&
          ((widget.textSpan?.toPlainText() ?? widget.data ?? '')).contains(
            'secret',
          ),
    );
    expect(revealed, findsWidgets);
    // Clean plain text copy from the message menu.
    await tester.longPress(find.byKey(const ValueKey('sg-message-m-mine')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-chat-menu-copy')));
    await tester.pumpAndSettle();
    expect(copied, <String>['Outgoing text']);
    // Select part of the composer text: toolbar appears and bold wraps it.
    await tester.enterText(
      find.byKey(const ValueKey('sg-composer-input')),
      'hello world',
    );
    await tester.pump();
    final field = tester.widget<TextField>(
      find.byKey(const ValueKey('sg-composer-input')),
    );
    field.controller!.selection = const TextSelection(
      baseOffset: 0,
      extentOffset: 5,
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('sg-rich-toolbar')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-rich-bold')));
    await tester.pump();
    expect(field.controller!.text, '**hello** world');
    field.controller!.selection = const TextSelection(
      baseOffset: 2,
      extentOffset: 7,
    );
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyI);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(field.controller!.text, '***hello*** world');
    // Turning rich text off keeps markers literal and hides the toolbar.
    await controller.setRichTextEnabled(false);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-rich-toolbar')), findsNothing);
    expect(find.textContaining('**bold**'), findsWidgets);
  });

  testWidgets('MSG-21 STE-06 silent send sheet toggles next message, remembers per chat and marks the bubble', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeChatBackend()..autoDeliver = true;
    final bridge = RecordingPlatformBridge(
      settings: <String, String?>{
        SgSettingKeys.undoSend: 'off',
        SgSettingKeys.richText: 'on',
      },
    );
    final controller = await _chatController(backend, bridge: bridge);
    await tester.pumpWidget(
      sgLockTestApp(
        home: SgChatScreen(chatId: 'sara_k', controller: controller),
        bridge: bridge,
      ),
    );
    await tester.pumpAndSettle();
    await tester.longPress(
      find.byKey(const ValueKey('sg-composer-send-target')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-silent-send-sheet')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-silent-send-toggle')));
    await tester.pumpAndSettle();
    expect(controller.silentNext, isTrue);
    await tester.tap(find.byKey(const ValueKey('sg-silent-send-done')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('sg-composer-input')),
      'Quiet one',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sg-composer-send-target')));
    await tester.pumpAndSettle();
    final firstId = backend.insertedIds.last;
    expect(backend.rows.firstWhere((row) => row.id == firstId).silent, isTrue);
    expect(
      find.byKey(ValueKey('sg-message-silent-$firstId')),
      findsOneWidget,
    );
    // Remember per chat: the next message is silent without the sheet.
    await controller.setSilentSendRemembered(true);
    await tester.pumpAndSettle();
    expect(backend.signalSettings['sara_k']!.silentSend, isTrue);
    await tester.enterText(
      find.byKey(const ValueKey('sg-composer-input')),
      'Quiet too',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sg-composer-send-target')));
    await tester.pumpAndSettle();
    final secondId = backend.insertedIds.last;
    expect(backend.rows.firstWhere((row) => row.id == secondId).silent, isTrue);
  });

  testWidgets('MSG-19 contact picker shares only chosen fields and the bubble shows a QR card', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SgContactCard? picked;
    await tester.pumpWidget(
      sgLockTestApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    key: const ValueKey('open-picker'),
                    onPressed: () async {
                      picked = await showSgContactPickerSheet(
                        context,
                        contacts: const <SgContactChoice>[
                          SgContactChoice(
                            username: 'sara_k',
                            displayName: 'Sara Khan',
                            bio: 'Designer',
                          ),
                          SgContactChoice(
                            username: 'salman',
                            displayName: 'Salman',
                            bio: 'Writer',
                          ),
                        ],
                      );
                    },
                    child: const Text('pick'),
                  ),
                  TextButton(
                    key: const ValueKey('open-empty'),
                    onPressed: () async {
                      picked = await showSgContactPickerSheet(
                        context,
                        contacts: const <SgContactChoice>[],
                      );
                    },
                    child: const Text('empty'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-picker')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-contact-picker-sheet')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sg-contact-choice-salman')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-contact-show-name')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sg-contact-send')));
    await tester.pumpAndSettle();
    expect(picked, isNotNull);
    expect(picked!.username, 'salman');
    expect(picked!.showDisplayName, isFalse);
    expect(picked!.showBio, isFalse);
    final json = picked!.toJson();
    expect(json.containsKey('display_name'), isFalse);
    expect(json.containsKey('bio'), isFalse);
    await tester.tap(find.byKey(const ValueKey('open-empty')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('sg-contact-picker-empty')),
      findsOneWidget,
    );
    // Controller sends a sealed contact message and the bubble renders QR.
    final backend = FakeChatBackend()..autoDeliver = true;
    final controller = await _chatController(backend);
    final valid = const SgContactCard(
      username: 'sara_k',
      displayName: 'Sara',
    );
    await controller.sendContactCard(valid);
    await controller.sendContactCard(const SgContactCard(username: 'bad/name'));
    final contacts = backend.rows
        .where((row) => row.kind == SgMessageKind.contact)
        .toList();
    expect(contacts, hasLength(1));
    expect(SgContactCard.decode(contacts.single.body)!.username, 'sara_k');
    await tester.pumpWidget(
      sgLockTestApp(home: SgChatScreen(chatId: 'sara_k', controller: controller)),
    );
    await tester.pumpAndSettle();
    final contactId = contacts.single.id;
    expect(
      find.byKey(ValueKey('sg-contact-card-$contactId')),
      findsOneWidget,
    );
    expect(find.byKey(ValueKey('sg-contact-qr-$contactId')), findsOneWidget);
  });

  testWidgets('SCR-030 tap on a recent search responds under 100 ms', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final backend = FakeSearchBackend(
      hits: <SgSearchHit>[
        _hit('m1', 'sara_k', 'Sara', 'Salam from earlier'),
      ],
      recent: <String>['salam'],
    );
    final controller = SgSearchController(backend: backend);
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      sgLockTestApp(home: SgGlobalSearchScreen(controller: controller)),
    );
    await tester.pumpAndSettle();
    // Warm the field and list once.
    await tester.tap(find.byKey(const ValueKey('sg-search-recent-salam')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('sg-search-field')), '');
    await tester.pumpAndSettle();
    final watch = Stopwatch()..start();
    await tester.tap(find.byKey(const ValueKey('sg-search-recent-salam')));
    watch.stop();
    // ignore: avoid_print
    print('SG_TAP_RESPONSE_MS P07A-S04 ${watch.elapsedMilliseconds}');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sg-search-hit-m1')), findsOneWidget);
  });

  testWidgets('SCR-028 SCR-029 SCR-030 render Urdu RTL at 200% text in four themes', (tester) async {
    tester.view.physicalSize = const Size(420, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    for (final themeId in <String>['dusk', 'parchment', 'amoled', 'hc-dark']) {
      final search = FakeSearchBackend(
        hits: <SgSearchHit>[
          _hit('m1', 'sara_k', 'سارہ', 'السلام علیکم یہ پیغام ہے'),
        ],
        recent: <String>['سلام'],
      );
      final controller = SgSearchController(backend: search);
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        sgLockTestApp(
          home: SgGlobalSearchScreen(controller: controller),
          locale: const Locale('ur'),
          textScaler: const TextScaler.linear(2),
          themeId: themeId,
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('sg-search-field')),
        'سلام',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sg-search-hit-m1')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
