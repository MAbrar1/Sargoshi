// @summary Controllers for P07B-S04: chat-level structure controller for edit history, Keep consent and message links, the side-thread controller for SCR-044 and the Threads inbox controller.
// SG:MSG-23 — Keep this message request, approval and decline states.
// SG:MSG-24 — edit history loading with the Message Rules lock gate.
// SG:MSG-25 — thread view loading, replies, follow toggle and read state; Threads inbox.
// SG:MSG-30 — private message link creation.
// SG:STE-16 — Edit history per-chat setting.
// SG:STE-17 — Keep this message per-chat setting.
import 'package:flutter/foundation.dart';

import '../../../data/sg_message_structure.dart';
import '../../../data/sg_message_structure_repository.dart';

enum SgStructureStatus {
  loading,
  ready,
  empty,
  error,
  offline,
  permissionDenied,
}

/// Marker thrown by test doubles to emulate an offline transport failure.
class SgStructureOfflineSignal implements Exception {
  const SgStructureOfflineSignal();
}

SgStructureStatus _statusFor(Object error) {
  if (error is SgStructureOfflineSignal) return SgStructureStatus.offline;
  if (error is SgStructureException) {
    if (error.code == 'offline') return SgStructureStatus.offline;
    if (error.code == 'permission_denied') {
      return SgStructureStatus.permissionDenied;
    }
  }
  return SgStructureStatus.error;
}

String? _codeFor(Object error) =>
    error is SgStructureException ? error.code : null;

/// Drives the edit history sheet, Keep consent sheet and message link sheet
/// for one chat. SG:MSG-23 SG:MSG-24 SG:MSG-30
class SgStructureController extends ChangeNotifier {
  SgStructureController({
    required this.backend,
    required this.chatId,
    int Function()? clockMs,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final SgMessageStructureBackend backend;
  final String chatId;
  final int Function() clockMs;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  bool editHistoryEnabled = SgEditHistorySetting.defaultValue;
  bool keepAllowed = true;
  bool settingsLoaded = false;

  SgStructureStatus editStatus = SgStructureStatus.loading;
  List<SgMessageEdit> edits = const <SgMessageEdit>[];
  String? editErrorCode;

  SgStructureStatus keepStatus = SgStructureStatus.loading;
  SgKeepRequest? keepRequest;
  String? keepErrorCode;

  SgStructureStatus linkStatus = SgStructureStatus.loading;
  SgMessageLink? link;
  String? linkErrorCode;

  Future<void> loadSettings() async {
    try {
      editHistoryEnabled = await backend.editHistoryEnabled(chatId);
      keepAllowed = await backend.keepAllowed(chatId);
      settingsLoaded = true;
    } on Object {
      // Defaults stay in place; the toggles retry when used.
    }
    _notify();
  }

  Future<void> setEditHistoryEnabled(bool value) async {
    try {
      await backend.setEditHistoryEnabled(chatId, value);
      editHistoryEnabled = value;
    } on Object catch (error) {
      editErrorCode = _codeFor(error);
    }
    _notify();
  }

  Future<void> setKeepAllowed(bool value) async {
    try {
      await backend.setKeepAllowed(chatId, value);
      keepAllowed = value;
    } on Object catch (error) {
      keepErrorCode = _codeFor(error);
    }
    _notify();
  }

  /// Loads earlier versions of one edited message. Respects Message Rules:
  /// a locked message (`require_unlock`) or a disabled chat setting refuses.
  /// SG:MSG-24
  Future<void> loadEditHistory(String messageId, {bool locked = false}) async {
    editStatus = SgStructureStatus.loading;
    editErrorCode = null;
    _notify();
    try {
      if (!settingsLoaded) {
        editHistoryEnabled = await backend.editHistoryEnabled(chatId);
        settingsLoaded = true;
      }
      if (!editHistoryEnabled) {
        edits = const <SgMessageEdit>[];
        editErrorCode = 'edit_history_off';
        editStatus = SgStructureStatus.empty;
        _notify();
        return;
      }
      if (locked) {
        edits = const <SgMessageEdit>[];
        editErrorCode = 'rules_locked';
        editStatus = SgStructureStatus.permissionDenied;
        _notify();
        return;
      }
      edits = await backend.loadEdits(messageId);
      editStatus = edits.isEmpty
          ? SgStructureStatus.empty
          : SgStructureStatus.ready;
    } on Object catch (error) {
      editErrorCode = _codeFor(error);
      editStatus = _statusFor(error);
    }
    _notify();
  }

  /// Loads the latest keep request for a message. SG:MSG-23
  Future<void> loadKeep(String messageId) async {
    keepStatus = SgStructureStatus.loading;
    keepErrorCode = null;
    _notify();
    try {
      if (!settingsLoaded) {
        keepAllowed = await backend.keepAllowed(chatId);
        settingsLoaded = true;
      }
      keepRequest = await backend.loadKeepRequest(messageId);
      keepStatus = SgStructureStatus.ready;
    } on Object catch (error) {
      keepErrorCode = _codeFor(error);
      keepStatus = _statusFor(error);
    }
    _notify();
  }

  Future<void> requestKeep(String messageId, int durationSeconds) async {
    keepStatus = SgStructureStatus.loading;
    keepErrorCode = null;
    _notify();
    try {
      keepRequest = await backend.requestKeep(
        chatId: chatId,
        messageId: messageId,
        durationSeconds: durationSeconds,
        nowMs: clockMs(),
      );
      keepStatus = SgStructureStatus.ready;
    } on Object catch (error) {
      keepErrorCode = _codeFor(error);
      keepStatus = _statusFor(error);
    }
    _notify();
  }

  Future<void> decideKeep(SgKeepRequest request, bool approve) async {
    // The asker cannot approve their own keep request. SG:MSG-23
    if (request.askedBySelf) {
      keepErrorCode = 'not_decider';
      keepStatus = SgStructureStatus.permissionDenied;
      _notify();
      return;
    }
    keepStatus = SgStructureStatus.loading;
    keepErrorCode = null;
    _notify();
    try {
      keepRequest =
          await backend.decideKeep(
            request.id,
            approve: approve,
            nowMs: clockMs(),
          ) ??
          request;
      keepStatus = SgStructureStatus.ready;
    } on Object catch (error) {
      keepErrorCode = _codeFor(error);
      keepStatus = _statusFor(error);
    }
    _notify();
  }

  /// Records the sender's answer arriving for this device's request.
  /// SG:MSG-23
  Future<void> recordKeepDecision(String messageId, bool approve) async {
    try {
      final result = await backend.recordKeepDecision(
        messageId,
        approve: approve,
        nowMs: clockMs(),
      );
      if (result != null) {
        keepRequest = result;
        keepStatus = SgStructureStatus.ready;
        keepErrorCode = null;
      }
    } on Object catch (error) {
      keepErrorCode = _codeFor(error);
    }
    _notify();
  }

  Future<void> createLink(String messageId) async {
    linkStatus = SgStructureStatus.loading;
    linkErrorCode = null;
    _notify();
    try {
      link = await backend.createMessageLink(
        chatId,
        messageId,
        nowMs: clockMs(),
      );
      linkStatus = SgStructureStatus.ready;
    } on Object catch (error) {
      linkErrorCode = _codeFor(error);
      linkStatus = _statusFor(error);
    }
    _notify();
  }
}

/// Drives the Thread view SCR-044. SG:MSG-25
class SgThreadController extends ChangeNotifier {
  SgThreadController({
    required this.backend,
    required this.chatId,
    required this.rootMessageId,
    int Function()? clockMs,
    this.onSend,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final SgMessageStructureBackend backend;
  final String chatId;
  final String rootMessageId;
  final int Function() clockMs;

  /// Optional hook to deliver queued replies after insert. Tests omit it.
  final Future<void> Function()? onSend;

  bool _disposed = false;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  SgStructureStatus status = SgStructureStatus.loading;
  String? errorCode;
  SgThreadView? view;
  bool sending = false;
  bool followBusy = false;

  Future<void> load({bool markRead = false}) async {
    status = SgStructureStatus.loading;
    errorCode = null;
    _notify();
    try {
      final loaded = await backend.loadThread(chatId, rootMessageId);
      view = loaded;
      if (loaded == null) {
        errorCode = 'thread_not_found';
        status = SgStructureStatus.error;
      } else {
        if (markRead && loaded.unread) {
          await backend.markThreadRead(
            chatId,
            rootMessageId,
            nowMs: clockMs(),
          );
          view = await backend.loadThread(chatId, rootMessageId) ?? loaded;
        }
        status = SgStructureStatus.ready;
      }
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
    }
    _notify();
  }

  /// Sends one side-thread reply. Returns false when the body is empty or the
  /// backend fails. SG:MSG-25
  Future<bool> sendReply(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || sending) return false;
    sending = true;
    errorCode = null;
    _notify();
    var ok = false;
    try {
      await backend.sendThreadReply(
        chatId,
        rootMessageId,
        trimmed,
        nowMs: clockMs(),
      );
      view = await backend.loadThread(chatId, rootMessageId) ?? view;
      status = SgStructureStatus.ready;
      ok = true;
      final deliver = onSend;
      if (deliver != null) await deliver();
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
    } finally {
      sending = false;
      _notify();
    }
    return ok;
  }

  Future<void> toggleFollow() async {
    final current = view;
    if (current == null || followBusy) return;
    followBusy = true;
    try {
      await backend.followThread(
        chatId,
        rootMessageId,
        !current.followed,
        nowMs: clockMs(),
      );
      view = await backend.loadThread(chatId, rootMessageId) ?? current;
    } on Object catch (error) {
      errorCode = _codeFor(error);
    } finally {
      followBusy = false;
      _notify();
    }
  }

  Future<void> markRead() async {
    try {
      await backend.markThreadRead(
        chatId,
        rootMessageId,
        nowMs: clockMs(),
      );
      view = await backend.loadThread(chatId, rootMessageId) ?? view;
    } on Object catch (error) {
      errorCode = _codeFor(error);
    }
    _notify();
  }
}

/// Drives the Threads inbox. SG:MSG-25
class SgThreadsInboxController extends ChangeNotifier {
  SgThreadsInboxController({required this.backend});

  final SgMessageStructureBackend backend;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  SgStructureStatus status = SgStructureStatus.loading;
  String? errorCode;
  List<SgThreadInboxItem> items = const <SgThreadInboxItem>[];

  Future<void> load() async {
    status = SgStructureStatus.loading;
    errorCode = null;
    _notify();
    try {
      items = await backend.listFollowedThreads();
      status = items.isEmpty
          ? SgStructureStatus.empty
          : SgStructureStatus.ready;
    } on Object catch (error) {
      errorCode = _codeFor(error);
      status = _statusFor(error);
    }
    _notify();
  }
}
