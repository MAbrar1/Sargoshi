// @summary Rules controller for P07B-S01: loads and saves message and chat rules, drives templates, the default template setting, the mutual-agreement gate, badge first-sight marks and enforcement.
// SG:RSL-01 — per-message rule toggles, expiry choices and enforcement calls.
// SG:RSL-02 — chat rule toggles, mutual agreement tightening gate and default templates for new chats.
// SG:RSL-03 — badge-seen marking and honest line data.
// SG:RSL-04 — template edit, name, share file, import and per-Space assignment.
// SG:STE-02 — chat rule toggles for export, auto-download, AI and forwarding.
// SG:STE-03 — default rule template selection for new chats.
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/sg_rules_models.dart';
import '../../../data/sg_rules_repository.dart';

enum SgRulesStatus { loading, ready, error, offline, permissionDenied }

/// Drives SCR-040, the message rules sheet and the honesty sheet. SG:RSL-01
/// SG:RSL-02 SG:RSL-04
class SgRulesController extends ChangeNotifier {
  SgRulesController({required this.backend, int Function()? clockMs})
    : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final SgRulesBackend backend;
  final int Function() clockMs;

  SgRulesStatus _status = SgRulesStatus.loading;
  SgRulesStatus get status => _status;
  String? errorCode;
  String? mutualAgreementErrorCode;
  bool _disposed = false;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _expiryTimer?.cancel();
    _expiryTimer = null;
    super.dispose();
  }

  String? chatId;
  String? messageId;
  SgChatRule? chatRule;
  SgMessageRule? messageRule;
  Map<String, SgMessageRule> chatMessageRules = <String, SgMessageRule>{};
  List<SgRuleTemplate> templates = <SgRuleTemplate>[];
  String? defaultTemplateId;
  final Set<String> _unlocked = <String>{};
  int enforceExpired = 0;
  int enforceDeletedAfterRead = 0;

  /// Increases when enforcement hid one or more messages. SG:RSL-01
  int enforcementRevision = 0;
  Timer? _expiryTimer;

  /// Schedules one timer for the next expiry moment in this chat, so an
  /// expired message hides from time alone while the chat stays open. SG:RSL-01
  Future<void> _scheduleExpiry() async {
    _expiryTimer?.cancel();
    _expiryTimer = null;
    final id = chatId;
    if (id == null || _disposed) return;
    int? nextMs;
    try {
      nextMs = await backend.nextExpiryMs(id);
    } on Object {
      nextMs = null;
    }
    if (nextMs == null || _disposed) return;
    final delayMs = nextMs - clockMs();
    _expiryTimer = Timer(
      Duration(milliseconds: delayMs <= 0 ? 1 : delayMs),
      () {
        unawaited(_onExpiryDue());
      },
    );
  }

  Future<void> _onExpiryDue() async {
    await runEnforcement();
    await _scheduleExpiry();
  }

  /// Cancels any pending expiry timer, for screens that stop watching.
  void stopWatch() {
    _expiryTimer?.cancel();
    _expiryTimer = null;
  }

  bool isUnlocked(String id) => _unlocked.contains(id);

  /// Records an explicit unlock for the locked message this session. SG:RSL-01
  void unlockMessage(String id) {
    _unlocked.add(id);
    _notify();
  }

  SgRuleTemplate? templateById(String? id) {
    if (id == null) return null;
    for (final template in templates) {
      if (template.id == id) return template;
    }
    return null;
  }

  Future<void> _expose(Future<void> Function() action) async {
    _status = SgRulesStatus.loading;
    errorCode = null;
    mutualAgreementErrorCode = null;
    _notify();
    try {
      await action();
      _status = SgRulesStatus.ready;
    } on SgRulesException catch (error) {
      errorCode = error.code;
      _status = SgRulesStatus.error;
    } on Object catch (error) {
      if (error is SgRulesOfflineSignal) {
        _status = SgRulesStatus.offline;
      } else {
        _status = SgRulesStatus.error;
      }
    }
    _notify();
  }

  /// Loads chat rules, message rules (when [message] is set), templates and the
  /// default template. Runs expiry and delete-after-read enforcement. SG:RSL-01
  Future<void> load({String? chat, String? message}) async {
    if (chat != null) chatId = chat;
    if (message != null) messageId = message;
    await _expose(() async {
      final now = clockMs();
      final id = chatId;
      if (id != null) {
        chatRule = await backend.loadChatRule(id);
        chatMessageRules = await backend.loadMessageRulesForChat(id);
        enforceExpired = await backend.enforceExpiry(nowMs: now, chatId: id);
        enforceDeletedAfterRead = await backend.enforceDeleteAfterRead(
          chatId: id,
        );
      }
      final mid = messageId;
      if (mid != null) {
        messageRule = await backend.loadMessageRule(mid);
      }
      templates = await backend.loadTemplates(nowMs: now);
      defaultTemplateId = await backend.loadDefaultTemplateId();
    });
    await _scheduleExpiry();
  }

  Future<void> _saveChat(SgChatRule next) async {
    await backend.saveChatRule(next);
    chatRule = await backend.loadChatRule(next.chatId);
    _notify();
  }

  /// Toggles one chat rule. Tightening waits for agreement when mutual
  /// agreement is on. Returns false when the change was held. SG:RSL-02 STE-02
  Future<bool> toggleChatRule(String key, bool value) async {
    final current = chatRule;
    final id = chatId;
    if (current == null || id == null) return false;
    final next = switch (key) {
      'export' => current.copyWith(blockExport: value, updatedAtMs: clockMs()),
      'auto_download' => current.copyWith(
        blockAutoDownload: value,
        updatedAtMs: clockMs(),
      ),
      'ai' => current.copyWith(blockAi: value, updatedAtMs: clockMs()),
      'forwarding' => current.copyWith(
        blockForwarding: value,
        updatedAtMs: clockMs(),
      ),
      _ => current,
    };
    if (!current.tighteningAllowed(next)) {
      mutualAgreementErrorCode = 'mutual_agreement_required';
      _notify();
      return false;
    }
    try {
      await _saveChat(next);
      return true;
    } on Object catch (error) {
      _status = error is SgRulesOfflineSignal
          ? SgRulesStatus.offline
          : SgRulesStatus.error;
      _notify();
      return false;
    }
  }

  Future<void> setMutualAgreement(bool value) async {
    final current = chatRule;
    if (current == null) return;
    await _saveChat(
      current.copyWith(mutualAgreement: value, updatedAtMs: clockMs()),
    );
  }

  /// Records that the other side agreed to a tightened rule. The transport
  /// sync of that agreement is later work; the gate itself is real. SG:RSL-02
  Future<void> setAgreedByOther(bool value) async {
    final current = chatRule;
    if (current == null) return;
    await _saveChat(
      current.copyWith(agreedByOther: value, updatedAtMs: clockMs()),
    );
  }

  /// Toggles one per-message rule. SG:RSL-01
  Future<void> toggleMessageRule(String key, bool value) async {
    final mid = messageId;
    final cid = chatId;
    if (mid == null || cid == null) return;
    final now = clockMs();
    final current =
        messageRule ??
        SgMessageRule(
          messageId: mid,
          chatId: cid,
          createdAtMs: now,
          updatedAtMs: now,
        );
    final next = switch (key) {
      'forward' => current.copyWith(allowForward: value, updatedAtMs: now),
      'copy' => current.copyWith(allowCopy: value, updatedAtMs: now),
      'search' => current.copyWith(hideFromSearch: value, updatedAtMs: now),
      'ai' => current.copyWith(hideFromAi: value, updatedAtMs: now),
      'delete_after_read' => current.copyWith(
        deleteAfterRead: value,
        updatedAtMs: now,
      ),
      'unlock' => current.copyWith(requireUnlock: value, updatedAtMs: now),
      _ => current,
    };
    try {
      await backend.saveMessageRule(next);
      messageRule = await backend.loadMessageRule(mid) ?? next;
      chatMessageRules = <String, SgMessageRule>{
        ...chatMessageRules,
        mid: messageRule!,
      };
      _notify();
      unawaited(_scheduleExpiry());
    } on Object catch (error) {
      _status = error is SgRulesOfflineSignal
          ? SgRulesStatus.offline
          : SgRulesStatus.error;
      _notify();
    }
  }

  /// Sets the expiry choice (seconds), or null to turn expiry off. SG:RSL-01
  Future<void> setMessageExpiry(int? seconds) async {
    final mid = messageId;
    final cid = chatId;
    if (mid == null || cid == null) return;
    final now = clockMs();
    final current =
        messageRule ??
        SgMessageRule(
          messageId: mid,
          chatId: cid,
          createdAtMs: now,
          updatedAtMs: now,
        );
    final next = seconds == null
        ? current.copyWith(clearExpireAfter: true, updatedAtMs: now)
        : current.copyWith(expireAfterSeconds: seconds, updatedAtMs: now);
    try {
      await backend.saveMessageRule(next);
      messageRule = await backend.loadMessageRule(mid) ?? next;
      chatMessageRules = <String, SgMessageRule>{
        ...chatMessageRules,
        mid: messageRule!,
      };
      _notify();
      unawaited(_scheduleExpiry());
    } on Object catch (error) {
      _status = error is SgRulesOfflineSignal
          ? SgRulesStatus.offline
          : SgRulesStatus.error;
      _notify();
    }
  }

  /// Applies a template's chat rules to this chat. Tightening waits for
  /// agreement when mutual agreement is on. SG:RSL-04 SG:RSL-02
  Future<bool> applyTemplateToChat(SgRuleTemplate template) async {
    final id = chatId;
    final current = chatRule;
    if (id == null || current == null) return false;
    final next = current.copyWith(
      blockExport: template.blockExport,
      blockAutoDownload: template.blockAutoDownload,
      blockAi: template.blockAi,
      blockForwarding: template.blockForwarding,
      templateId: template.id,
      updatedAtMs: clockMs(),
    );
    if (!current.tighteningAllowed(next)) {
      mutualAgreementErrorCode = 'mutual_agreement_required';
      _notify();
      return false;
    }
    try {
      await backend.applyTemplateToChat(id, template, nowMs: clockMs());
      chatRule = await backend.loadChatRule(id);
      _notify();
      return true;
    } on Object catch (error) {
      _status = error is SgRulesOfflineSignal
          ? SgRulesStatus.offline
          : SgRulesStatus.error;
      _notify();
      return false;
    }
  }

  /// Per-chat default send template, for the Whisper default action. SG:MSG-17
  Future<String?> loadChatDefaultTemplate(String chatId) =>
      backend.loadChatDefaultTemplateId(chatId);

  Future<void> setChatDefaultTemplate(String chatId, String? id) async {
    await backend.saveChatDefaultTemplateId(chatId, id);
  }

  /// Applies a template to the current message. SG:RSL-04
  Future<void> applyTemplateToMessage(SgRuleTemplate template) async {
    final mid = messageId;
    final cid = chatId;
    if (mid == null || cid == null) return;
    try {
      await backend.applyTemplateToMessage(
        mid,
        cid,
        template,
        nowMs: clockMs(),
      );
      messageRule = await backend.loadMessageRule(mid);
      if (messageRule != null) {
        chatMessageRules = <String, SgMessageRule>{
          ...chatMessageRules,
          mid: messageRule!,
        };
      }
      _notify();
      unawaited(_scheduleExpiry());
    } on Object catch (error) {
      _status = error is SgRulesOfflineSignal
          ? SgRulesStatus.offline
          : SgRulesStatus.error;
      _notify();
    }
  }

  /// Saves an edited or new template. Validates name and expiry. SG:RSL-04
  Future<void> saveTemplate(SgRuleTemplate template) async {
    if (template.name.trim().isEmpty ||
        (template.expireAfterSeconds != null &&
            !sgRuleExpirySeconds.contains(template.expireAfterSeconds))) {
      errorCode = 'invalid_template';
      _status = SgRulesStatus.error;
      _notify();
      return;
    }
    await _expose(() async {
      await backend.saveTemplate(template.copyWith(name: template.name.trim()));
      templates = await backend.loadTemplates(nowMs: clockMs());
    });
  }

  Future<void> deleteTemplate(String id) async {
    await _expose(() async {
      await backend.deleteTemplate(id);
      templates = await backend.loadTemplates(nowMs: clockMs());
    });
  }

  /// STE-03: sets the default template for new chats. SG:STE-03 RSL-04
  Future<void> setDefaultTemplate(String? id) async {
    await _expose(() async {
      await backend.saveDefaultTemplateId(id);
      defaultTemplateId = await backend.loadDefaultTemplateId();
    });
  }

  /// Assigns a template to a Space. SG:RSL-04
  Future<void> assignTemplateToSpace(String id, String? spaceId) async {
    final template = templateById(id);
    if (template == null) return;
    final next = spaceId == null
        ? template.copyWith(clearSpace: true, updatedAtMs: clockMs())
        : template.copyWith(spaceId: spaceId, updatedAtMs: clockMs());
    await saveTemplate(next);
  }

  /// Exports a template as a theme-style JSON file. SG:RSL-04
  String exportTemplate(String id) {
    final template = templateById(id);
    if (template == null) throw const SgRulesException('template_not_found');
    return sgRuleTemplateToFile(template);
  }

  /// Imports a template from a shared JSON file. SG:RSL-04
  Future<SgRuleTemplate?> importTemplate(String raw) async {
    try {
      final imported = sgRuleTemplateFromFile(raw, nowMs: clockMs());
      await saveTemplate(imported);
      return imported;
    } on FormatException {
      errorCode = 'invalid_template';
      _notify();
      return null;
    }
  }

  /// Marks a message badge as seen so the badge animates only once. SG:RSL-03
  Future<void> markMessageBadgeSeen(String messageId) async {
    final now = clockMs();
    await backend.markMessageBadgeSeen(messageId, nowMs: now);
    if (this.messageId == messageId && messageRule != null) {
      messageRule = messageRule!.copyWith(badgeSeen: true, updatedAtMs: now);
      _notify();
    }
  }

  Future<void> markChatBadgeSeen() async {
    final id = chatId;
    if (id == null) return;
    final now = clockMs();
    await backend.markChatBadgeSeen(id, nowMs: now);
    if (chatRule != null) {
      chatRule = chatRule!.copyWith(badgeSeen: true, updatedAtMs: now);
      _notify();
    }
  }

  /// Re-runs expiry and delete-after-read enforcement for the chat. SG:RSL-01
  Future<void> runEnforcement() async {
    final id = chatId;
    final now = clockMs();
    if (id == null) return;
    try {
      final expired = await backend.enforceExpiry(nowMs: now, chatId: id);
      final deleted = await backend.enforceDeleteAfterRead(chatId: id);
      if (expired != enforceExpired || deleted != enforceDeletedAfterRead) {
        enforceExpired = expired;
        enforceDeletedAfterRead = deleted;
        if (expired > 0 || deleted > 0) {
          enforcementRevision++;
        }
        _notify();
      }
    } on Object {
      // Enforcement retries on the next tick or chat open.
    }
  }
}

/// Marker thrown by test doubles to emulate an offline transport failure.
class SgRulesOfflineSignal implements Exception {
  const SgRulesOfflineSignal();
}
