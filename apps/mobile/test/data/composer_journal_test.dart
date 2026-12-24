// @summary Tests for PRF-06 composer journal: edits commit within 300 ms to the encrypted database and restore text, reply target and attachments after a kill.
// SG:PRF-06 — composer journal persistence, restore, clear, malformed data rejection and SgComposer onChanged wiring.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sargoshi/data/sg_composer_journal.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/l10n/generated/app_localizations.dart';
import 'package:sargoshi/shared/sg_messaging.dart';

import '../support/sg_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('PRF-06 journal commits edits within 300 ms and restores after a kill', () async {
    final dir = Directory.systemTemp.createTempSync('sg_composer_journal');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = FileSgDatabaseKeyStore(dir);
    var now = 1700000000000;
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: store,
      clockMs: () => now,
    );
    addTearDown(() async {
      await runtime.dispose();
      final key = await store.loadOrCreateKey();
      key.zeroize();
    });
    await runtime.database();
    final journal = SgComposerJournal(
      runtime: runtime,
      clockMs: () => now,
    );
    journal.edit(
      chatId: 'chat-1',
      text: 'old text',
      replyToId: 'm-0',
      attachments: const <String>['att-0'],
    );
    await Future<void>.delayed(const Duration(milliseconds: 60));
    now += 50;
    journal.edit(
      chatId: 'chat-1',
      text: 'کل ملتے ہیں',
      replyToId: 'm-1',
      attachments: const <String>['att-1', 'att-2'],
    );
    // The first edit scheduled the timer; the latest values must be committed
    // by the time 300 ms from the first edit has passed.
    await Future<void>.delayed(const Duration(milliseconds: 290));
    final db = await runtime.database();
    final row = await db.composerDraft('chat-1');
    expect(row, isNotNull);
    expect(row!.body, 'کل ملتے ہیں');
    expect(row.replyToId, 'm-1');
    expect(jsonDecode(row.attachmentsJson), <String>['att-1', 'att-2']);
    expect(row.updatedAt, now);

    // Simulate a kill: abandon the journal without dispose and close the
    // database, then open a fresh runtime and restore.
    await runtime.dispose();
    final reopened = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: store,
      clockMs: () => now,
    );
    addTearDown(reopened.dispose);
    addTearDown(() async {
      final key = await store.loadOrCreateKey();
      key.zeroize();
    });
    final restored = await SgComposerJournal(runtime: reopened).restore('chat-1');
    expect(restored, isNotNull);
    expect(restored!.text, 'کل ملتے ہیں');
    expect(restored.replyToId, 'm-1');
    expect(restored.attachments, <String>['att-1', 'att-2']);
  });

  test('PRF-06 journal clear removes the draft and malformed attachments fail loudly', () async {
    final dir = Directory.systemTemp.createTempSync('sg_composer_clear');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = FileSgDatabaseKeyStore(dir);
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: store,
    );
    addTearDown(() async {
      await runtime.dispose();
      final key = await store.loadOrCreateKey();
      key.zeroize();
    });
    final db = await runtime.database();
    final journal = SgComposerJournal(runtime: runtime);
    journal.edit(chatId: 'c1', text: 'draft', attachments: const ['a1']);
    await journal.flush();
    expect((await journal.restore('c1'))!.attachments, ['a1']);
    await journal.clear('c1');
    expect(await journal.restore('c1'), isNull);

    await db.saveComposerDraft(
      chatId: 'c2',
      text: 'bad',
      replyToId: null,
      attachmentsJson: '{"not":"a list"}',
      nowMs: 1,
    );
    await expectLater(journal.restore('c2'), throwsFormatException);
    await journal.dispose();
    await expectLater(journal.restore('c1'), throwsStateError);
  });

  testWidgets('PRF-06 SgComposer reports edits and the journal restores them', (tester) async {
    final dir = Directory.systemTemp.createTempSync('sg_composer_widget');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = FileSgDatabaseKeyStore(dir);
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: store,
    );
    addTearDown(() async {
      await tester.runAsync(runtime.dispose);
    });
    await tester.runAsync(runtime.database);
    final journal = SgComposerJournal(runtime: runtime);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: SgLocalizations.supportedLocales,
          localizationsDelegates: SgLocalizations.localizationsDelegates,
          home: sgControlTestApp(
            child: SizedBox(
              width: 360,
              child: SgComposer(
                hintText: 'Write a message',
                sendLabel: 'Send message',
                onChanged: (value) => journal.edit(
                  chatId: 'chat-widget',
                  text: value,
                  replyToId: 'm-9',
                  attachments: const ['photo-1'],
                ),
                onSend: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.enterText(find.byKey(const ValueKey('sg-composer-input')), 'سلام');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pump();
    late SgComposerDraft? restored;
    await tester.runAsync(() async {
      restored = await journal.restore('chat-widget');
    });
    final draft = restored!;
    expect(draft.text, 'سلام');
    expect(draft.replyToId, 'm-9');
    expect(draft.attachments, ['photo-1']);
    await tester.runAsync(journal.dispose);
  });
}
