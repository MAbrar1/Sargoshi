// @summary Controllers for a message thread (SCR-044) and the Threads inbox, with optimistic replies and state coverage.
// SG:MSG-25 — thread screen loads the root and replies, marks the thread read, sends replies and lists followed threads.
// SG:MSG-30 — links open threads and chats only for chat members.
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/sg_conversation_structure.dart';
import '../../../data/sg_gateway_http.dart';
import '../../../data/sg_messaging_models.dart';
import '../../../data/sg_messaging_repository.dart';
import '../../../data/sg_transport.dart';
import 'sg_chat_controller.dart';

bool _threadOffline(Object error) =>
    (error is SgGatewayHttpException && error.offline) ||
    error is SgTransientSendError;

bool _threadPermission(Object error) =>
    (error is SgGatewayHttpException &&
        (error.statusCode == 401 || error.statusCode == 403)) ||
    (error is SgPermanentSendError &&
        (error.statusCode == 401 || error.statusCode == 403));

/// Drives one thread screen. SG:MSG-25 SCR-044
class SgThreadController extends ChangeNotifier {
  SgThreadController({
    required this.chatId,
    required this.rootId,
    required this.backend,
    int Function()? clockMs,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final String chatId;
  final String rootId;
  final SgChatBackend backend;
  final int Function() clockMs;

  SgChatStatus _status = SgChatStatus.loading;
  SgChatStatus get status => _status;
  List<SgStoredMessage> _rows = <SgStoredMessage>[];
  List<SgTimelineEntry> get timeline =>
      sgBuildTimeline(_rows, includeThreadReplies: true);
  SgTimelineEntry? get root => timeline.isEmpty ? null : timeline.first;
  bool _sending = false;
  bool get sending => _sending;
  String? _errorNotice;
  String? get errorNotice => _errorNotice;
  int _idCounter = 0;

  Future<void> load() async {
    _status = SgChatStatus.loading;
    _errorNotice = null;
    _notify();
    try {
      await backend.markThreadRead(chatId, rootId, nowMs: clockMs());
      var rows = await backend.loadThread(chatId, rootId);
      if (rows.isEmpty) {
        _status = SgChatStatus.empty;
        _rows = const <SgStoredMessage>[];
        _notify();
        return;
      }
      rows = await backend.loadThread(chatId, rootId);
      _rows = rows;
      _status = SgChatStatus.ready;
    } on Object catch (error) {
      _status = _threadOffline(error)
          ? SgChatStatus.offline
          : _threadPermission(error)
          ? SgChatStatus.permissionDenied
          : SgChatStatus.error;
    }
    _notify();
  }

  /// Sends one reply in the thread; the reply hides from the main timeline. SG:MSG-25
  Future<bool> send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _sending) return false;
    _sending = true;
    _errorNotice = null;
    final now = clockMs();
    final id = 'thr_${now}_${_idCounter++}';
    final message = SgStoredMessage(
      id: id,
      chatId: chatId,
      direction: SgMessageDirection.outgoing,
      kind: SgMessageKind.text,
      body: trimmed,
      state: SgMessageState.pending,
      createdAtMs: now,
      actor: 'self',
      threadRootId: rootId,
    );
    _rows = <SgStoredMessage>[..._rows, message];
    _status = SgChatStatus.ready;
    _notify();
    try {
      await backend.insertOptimistic(message);
      await backend.commitOutgoing(id, nowMs: now);
      try {
        await backend.deliverDue();
      } on Object {
        // The outbox keeps the reply and retries later.
      }
      _rows = await backend.loadThread(chatId, rootId);
      await backend.markThreadRead(chatId, rootId, nowMs: clockMs());
      _status = _rows.isEmpty ? SgChatStatus.empty : SgChatStatus.ready;
      _sending = false;
      _notify();
      return true;
    } on Object catch (error) {
      _errorNotice = _threadOffline(error)
          ? 'offline'
          : _threadPermission(error)
          ? 'permission'
          : 'error';
      _rows = <SgStoredMessage>[
        for (final row in _rows)
          if (row.id == id)
            SgStoredMessage(
              id: row.id,
              chatId: row.chatId,
              direction: row.direction,
              kind: row.kind,
              body: row.body,
              state: SgMessageState.failed,
              createdAtMs: row.createdAtMs,
              actor: row.actor,
              threadRootId: row.threadRootId,
            )
          else
            row,
      ];
      _sending = false;
      _notify();
      return false;
    }
  }

  void clearNotice() {
    _errorNotice = null;
    _notify();
  }

  void _notify() {
    if (!hasListeners) return;
    notifyListeners();
  }
}

/// Drives the Threads inbox list. SG:MSG-25
class SgThreadsInboxController extends ChangeNotifier {
  SgThreadsInboxController({required this.backend});

  final SgChatBackend backend;
  SgChatStatus _status = SgChatStatus.loading;
  SgChatStatus get status => _status;
  List<SgThreadSummary> _entries = const <SgThreadSummary>[];
  List<SgThreadSummary> get entries =>
      List<SgThreadSummary>.unmodifiable(_entries);

  Future<void> load() async {
    _status = SgChatStatus.loading;
    _notify();
    try {
      final entries = await backend.loadThreadsInbox();
      _entries = entries;
      _status = entries.isEmpty ? SgChatStatus.empty : SgChatStatus.ready;
    } on Object catch (error) {
      _status = _threadOffline(error)
          ? SgChatStatus.offline
          : _threadPermission(error)
          ? SgChatStatus.permissionDenied
          : SgChatStatus.error;
    }
    _notify();
  }

  void _notify() {
    if (!hasListeners) return;
    notifyListeners();
  }
}

/// Checks whether the local account is a member of a chat before a message
/// link opens. Returns null when the link has no access. SG:MSG-30
Future<bool> sgCanOpenLinkedChat(
  SgChatBackend? backend,
  String chatId,
) async {
  if (backend == null) return false;
  try {
    return await backend.canAccessChat(chatId);
  } on Object {
    return false;
  }
}

/// Delay for the message-link highlight to settle before scrolling. SG:MSG-30
const Duration sgMessageHighlightDelay = Duration(milliseconds: 60);

Future<void> sgJumpToLinkedMessage(
  SgChatController controller,
  String messageId,
) async {
  await Future<void>.delayed(sgMessageHighlightDelay);
  await controller.jumpToMessage(messageId);
}
