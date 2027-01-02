// @summary Real-database tests for P07B-S01: message rules, chat rules, editable templates, default template setting and real enforcement for forward, copy, search, AI, expiry, delete-after-read, export and auto-download on SQLCipher.
// SG:RSL-01 SG:RSL-02 SG:RSL-03 SG:RSL-04 SG:STE-02 SG:STE-03
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/generated/sg_settings_catalog.g.dart';
import 'package:sargoshi/data/sg_database.dart';
import 'package:sargoshi/data/sg_database_key_file.dart';
import 'package:sargoshi/data/sg_database_migrations.dart';
import 'package:sargoshi/data/sg_database_runtime.dart';
import 'package:sargoshi/data/sg_rules_models.dart';
import 'package:sargoshi/data/sg_rules_repository.dart';
import 'package:sargoshi/data/sg_search_repository.dart';
import 'package:sargoshi/features/chats/application/sg_rules_controller.dart';

class _Device {
  _Device(this.dir, this.store, this.runtime, this.db);
  final Directory dir;
  final FileSgDatabaseKeyStore store;
  final SgDatabaseRuntime runtime;
  final SgDatabase db;

  static Future<_Device> open(String label, int clockMs) async {
    final dir = Directory.systemTemp.createTempSync('sg_rules_${label}_');
    final store = FileSgDatabaseKeyStore(dir);
    final runtime = SgDatabaseRuntime(
      supportDirectory: dir,
      keyStore: store,
      clockMs: () => clockMs,
    );
    await runtime.start();
    final db = await runtime.database();
    return _Device(dir, store, runtime, db);
  }

  Future<void> dispose() async {
    await runtime.dispose();
    final key = await store.loadOrCreateKey();
    key.zeroize();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }
}

Future<_Device> _seed(String label, {int now = 1700000000000}) async {
  final device = await _Device.open(label, now);
  addTearDown(device.dispose);
  final db = device.db;
  for (final chat in <(String, String)>[('sara', 'Sara Khan'), ('bilal', 'Bilal')]) {
    await db
        .into(db.chats)
        .insert(
          ChatsCompanion.insert(
            id: chat.$1,
            createdAt: now,
            updatedAt: now,
            title: Value(chat.$2),
          ),
        );
  }
  final payload = Uint8List.fromList(<int>[1, 2, 3]);
  for (final chat in <String>['sara', 'bilal']) {
    for (var n = 0; n < 3; n++) {
      await db
          .into(db.messages)
          .insert(
            MessagesCompanion.insert(
              id: 'm_${chat}_$n',
              chatId: chat,
              payload: payload,
              state: 'sent',
              createdAt: now + n * 1000,
              direction: Value(n.isEven ? 'incoming' : 'outgoing'),
              body: Value('Secret $chat $n'),
            ),
          );
    }
  }
  return device;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const now = 1700000000000;

  test('RSL-01 real database enforces forward, copy, search, AI, expiry and delete-after-read per message', () async {
    final device = await _seed('message_rules', now: now);
    final repo = SgRulesRepository(
      openDatabase: device.runtime.database,
      clockMs: () => now,
    );
    final controller = SgRulesController(backend: repo, clockMs: () => now);
    addTearDown(controller.dispose);

    // Defaults: no rule means allowed.
    expect(await repo.canForwardMessage('m_sara_0'), isTrue);
    expect(await repo.canCopyMessage('m_sara_0'), isTrue);
    expect(
      await repo.isEligibleForAi('m_sara_0', chatId: 'sara'),
      isTrue,
    );

    // Forward and copy blocked on m_sara_0.
    await controller.load(chat: 'sara', message: 'm_sara_0');
    expect(controller.status, SgRulesStatus.ready);
    await controller.toggleMessageRule('forward', false);
    await controller.toggleMessageRule('copy', false);
    expect(controller.messageRule!.allowForward, isFalse);
    expect(await repo.canForwardMessage('m_sara_0'), isFalse);
    expect(await repo.canCopyMessage('m_sara_0'), isFalse);
    // Toolbar copy guard reads the rule.
    expect(await repo.canCopyMessage('m_sara_1'), isTrue);

    // Hide from search: FTS result disappears only for the ruled message.
    final searchRepo = SgSearchRepository(openDatabase: device.runtime.database);
    final before = await searchRepo.search(
      const SgSearchRequest(query: 'Secret', chatId: 'sara'),
    );
    expect(before.map((hit) => hit.messageId), contains('m_sara_0'));
    await controller.toggleMessageRule('search', true);
    final after = await searchRepo.search(
      const SgSearchRequest(query: 'Secret', chatId: 'sara'),
    );
    expect(after.map((hit) => hit.messageId), isNot(contains('m_sara_0')));
    expect(after.map((hit) => hit.messageId), contains('m_sara_1'));

    // Hide from AI.
    await controller.toggleMessageRule('ai', true);
    expect(await repo.isEligibleForAi('m_sara_0', chatId: 'sara'), isFalse);
    expect(await repo.isEligibleForAi('m_sara_1', chatId: 'sara'), isTrue);

    // Require unlock is persisted for the UI lock.
    await controller.toggleMessageRule('unlock', true);
    expect(controller.messageRule!.requireUnlock, isTrue);
    expect((await repo.loadMessageRule('m_sara_0'))!.requireUnlock, isTrue);

    // Expiry: 30 seconds after creation hides the message.
    await controller.setMessageExpiry(30);
    expect(controller.messageRule!.expireAfterSeconds, 30);
    expect(
      await repo.enforceExpiry(nowMs: now + 29 * 1000, chatId: 'sara'),
      0,
    );
    expect(
      await repo.enforceExpiry(nowMs: now + 30 * 1000, chatId: 'sara'),
      1,
    );
    final expired = await (device.db.select(
      device.db.messages,
    )..where((t) => t.id.equals('m_sara_0'))).getSingle();
    expect(expired.hidden, isTrue);

    // Delete after read: an unread message stays, a read one is hidden.
    await controller.load(chat: 'sara', message: 'm_sara_1');
    await controller.toggleMessageRule('delete_after_read', true);
    expect(
      await repo.enforceDeleteAfterRead(chatId: 'sara'),
      0,
    );
    await (device.db.update(device.db.messages)
          ..where((t) => t.id.equals('m_sara_1')))
        .write(const MessagesCompanion(readAt: Value(now + 5000)));
    expect(await repo.enforceDeleteAfterRead(chatId: 'sara'), 1);
    final deleted = await (device.db.select(
      device.db.messages,
    )..where((t) => t.id.equals('m_sara_1'))).getSingle();
    expect(deleted.hidden, isTrue);

    // Badge seen flag persists so the badge animates only once. SG:RSL-03
    await controller.load(chat: 'sara', message: 'm_sara_2');
    await controller.toggleMessageRule('copy', false);
    expect(controller.messageRule!.badgeSeen, isFalse);
    await controller.markMessageBadgeSeen('m_sara_2');
    expect((await repo.loadMessageRule('m_sara_2'))!.badgeSeen, isTrue);
  });

  test('RSL-02 STE-02 real database enforces chat rules and the mutual-agreement gate', () async {
    final device = await _seed('chat_rules', now: now);
    final repo = SgRulesRepository(
      openDatabase: device.runtime.database,
      clockMs: () => now,
    );
    final controller = SgRulesController(backend: repo, clockMs: () => now);
    addTearDown(controller.dispose);
    await controller.load(chat: 'sara');

    // Defaults are off.
    expect(controller.chatRule!.activeCount, 0);
    expect(await repo.chatBlocks('sara', 'export'), isFalse);

    // Switch every STE-02 option through the controller.
    await controller.toggleChatRule('export', true);
    await controller.toggleChatRule('auto_download', true);
    await controller.toggleChatRule('ai', true);
    await controller.toggleChatRule('forwarding', true);
    expect(controller.chatRule!.activeCount, 4);
    expect(await repo.chatBlocks('sara', 'export'), isTrue);
    expect(await repo.chatBlocks('sara', 'auto_download'), isTrue);
    expect(await repo.chatBlocks('sara', 'ai'), isTrue);
    expect(await repo.chatBlocks('sara', 'forwarding'), isTrue);

    // Chat block forwarding also blocks every message in the chat.
    expect(await repo.canForwardMessage('m_sara_0'), isFalse);
    // Chat block AI makes every message ineligible for AI.
    expect(await repo.isEligibleForAi('m_sara_0'), isFalse);
    // The other chat stays untouched.
    expect(await repo.chatBlocks('bilal', 'export'), isFalse);

    // Mutual agreement: tightening waits for the other side; loosening works.
    await controller.setMutualAgreement(true);
    final loosened = await controller.toggleChatRule('forwarding', false);
    expect(loosened, isTrue);
    expect(controller.chatRule!.blockForwarding, isFalse);
    controller.mutualAgreementErrorCode = null;
    final blocked = await controller.toggleChatRule('forwarding', true);
    expect(blocked, isFalse);
    expect(controller.mutualAgreementErrorCode, 'mutual_agreement_required');
    expect(controller.chatRule!.blockForwarding, isFalse);
    await controller.setAgreedByOther(true);
    final allowed = await controller.toggleChatRule('forwarding', true);
    expect(allowed, isTrue);
    expect(controller.chatRule!.blockForwarding, isTrue);

    // Chat badge seen flag persists. SG:RSL-03
    expect(controller.chatRule!.badgeSeen, isFalse);
    await controller.markChatBadgeSeen();
    expect((await repo.loadChatRule('sara')).badgeSeen, isTrue);
  });

  test('RSL-04 STE-03 templates are built in, editable, shareable as a file and assignable per Space', () async {
    final device = await _seed('templates', now: now);
    final repo = SgRulesRepository(
      openDatabase: device.runtime.database,
      clockMs: () => now,
    );
    final controller = SgRulesController(backend: repo, clockMs: () => now);
    addTearDown(controller.dispose);
    await controller.load(chat: 'sara');

    // Built-in templates use the STE-03 option names.
    final names = controller.templates.map((t) => t.id).toList();
    expect(
      names,
      containsAll(<String>[
        sgRuleTemplateWhisper,
        sgRuleTemplateConfidential,
        sgRuleTemplateEphemeral,
        sgRuleTemplateCustom,
      ]),
    );
    final whisper = controller.templateById(sgRuleTemplateWhisper)!;
    expect(whisper.name, 'Whisper');
    expect(whisper.allowForward, isFalse);
    expect(whisper.blockForwarding, isTrue);
    expect(whisper.expireAfterSeconds, 24 * 60 * 60);

    // Apply a template to the chat and message.
    await controller.applyTemplateToChat(whisper);
    expect(controller.chatRule!.blockForwarding, isTrue);
    expect(controller.chatRule!.blockExport, isTrue);
    expect(controller.chatRule!.templateId, sgRuleTemplateWhisper);
    await controller.load(chat: 'sara', message: 'm_sara_0');
    await controller.applyTemplateToMessage(whisper);
    expect(controller.messageRule!.allowForward, isFalse);
    expect(controller.messageRule!.requireUnlock, isTrue);
    expect(controller.messageRule!.deleteAfterRead, isTrue);
    expect(controller.messageRule!.templateId, sgRuleTemplateWhisper);
    expect(await repo.canForwardMessage('m_sara_0'), isFalse);

    // Edit and name a built-in template; built-ins cannot be deleted.
    await controller.saveTemplate(
      whisper.copyWith(name: 'My Whisper', updatedAtMs: now),
    );
    expect(controller.templateById(sgRuleTemplateWhisper)!.name, 'My Whisper');
    await expectLater(
      controller.deleteTemplate(sgRuleTemplateWhisper),
      completes,
    );
    // Delete is refused in the repository for built-ins.
    await expectLater(
      repo.deleteTemplate(sgRuleTemplateWhisper),
      throwsA(isA<SgRulesException>()),
    );

    // Share as a theme-style file, then import it as a new template.
    final file = controller.exportTemplate(sgRuleTemplateConfidential);
    expect(file, contains('sargoshi.rule-template.v1'));
    final imported = await controller.importTemplate(file);
    expect(imported, isNotNull);
    expect(imported!.builtin, isFalse);
    expect(imported.allowForward, isFalse);
    expect(controller.templates.any((t) => t.id == imported.id), isTrue);
    // Bad files are rejected honestly.
    expect(await controller.importTemplate('{not json'), isNull);
    expect(controller.errorCode, 'invalid_template');

    // Assign a template to a Space.
    await controller.assignTemplateToSpace(imported.id, 'work');
    expect(controller.templateById(imported.id)!.spaceId, 'work');
    await controller.assignTemplateToSpace(imported.id, null);
    expect(controller.templateById(imported.id)!.spaceId, isNull);

    // STE-03 default template for new chats persists in setting overrides.
    expect(controller.defaultTemplateId, isNull);
    await controller.setDefaultTemplate(sgRuleTemplateEphemeral);
    expect(controller.defaultTemplateId, sgRuleTemplateEphemeral);
    await controller.load(chat: 'sara');
    expect(controller.defaultTemplateId, sgRuleTemplateEphemeral);
    await controller.setDefaultTemplate(null);
    expect(controller.defaultTemplateId, isNull);
    final overrides = await device.db.settingOverridesFor(
      sgRuleDefaultTemplateScope,
      sgRuleDefaultTemplateTarget,
    );
    expect(overrides[sgRuleDefaultTemplateKey], sgRuleDefaultTemplateNone);
  });

  test('STE-02 STE-03 settings catalogue rows match the rule names and options', () {
    final ste02 = sgSettingDefinitions.firstWhere((d) => d.id == 'STE-02');
    expect(ste02.setting, 'Chat rules');
    expect(ste02.scopes, contains(SgSettingScope.chat));
    expect(ste02.optionsText.toLowerCase(), contains('block export'));
    expect(ste02.optionsText.toLowerCase(), contains('block auto-download'));
    expect(ste02.optionsText.toLowerCase(), contains('block ai'));
    expect(ste02.optionsText.toLowerCase(), contains('block forwarding'));
    final ste03 = sgSettingDefinitions.firstWhere((d) => d.id == 'STE-03');
    expect(ste03.setting, 'Default rule template for new chats');
    expect(ste03.defaultValue, 'None');
    expect(ste03.options, <String>['None', 'Whisper', 'Confidential', 'Ephemeral']);
    expect(sgDatabaseSchemaVersion, 21);
  });
}
