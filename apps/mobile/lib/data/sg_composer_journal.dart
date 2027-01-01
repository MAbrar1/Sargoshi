// @summary Composer journal: persists unsent text, reply target and attachment ids to the encrypted database within 300 ms of every edit and restores them after a crash or kill.
// SG:PRF-06 — the composer journals every edit within 300 ms and restores text, reply target and attachments after a crash or kill.
// SG:MSG-05 — drafts restore cursor and selection together with the reply target and attachments.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'sg_database.dart';
import 'sg_database_runtime.dart';

/// Maximum delay between an edit and its committed journal row.
const Duration sgComposerJournalDebounce = Duration(milliseconds: 300);

/// One restored composer draft.
@immutable
class SgComposerDraft {
  const SgComposerDraft({
    required this.chatId,
    required this.text,
    this.replyToId,
    this.attachments = const <String>[],
    required this.updatedAtMs,
    this.selectionStart = 0,
    this.selectionEnd = 0,
  });

  final String chatId;
  final String text;
  final String? replyToId;
  final List<String> attachments;
  final int updatedAtMs;
  final int selectionStart;
  final int selectionEnd;

  /// Reads a database row, rejecting a malformed attachments list.
  factory SgComposerDraft.fromRow(ComposerJournal row) {
    final decoded = jsonDecode(row.attachmentsJson);
    if (decoded is! List) {
      throw const FormatException('Composer attachments must be a JSON list');
    }
    final attachments = <String>[];
    for (final item in decoded) {
      if (item is! String) {
        throw const FormatException('Composer attachment ids must be strings');
      }
      attachments.add(item);
    }
    return SgComposerDraft(
      chatId: row.chatId,
      text: row.body,
      replyToId: row.replyToId,
      attachments: List<String>.unmodifiable(attachments),
      updatedAtMs: row.updatedAt,
      selectionStart: row.selectionStart.clamp(0, row.body.length),
      selectionEnd: row.selectionEnd.clamp(0, row.body.length),
    );
  }
}

class _PendingDraft {
  _PendingDraft({
    required this.text,
    required this.replyToId,
    required this.attachments,
    required this.selectionStart,
    required this.selectionEnd,
  });

  final String text;
  final String? replyToId;
  final List<String> attachments;
  final int selectionStart;
  final int selectionEnd;
}

/// Debounced, serialized writer for composer drafts.
///
/// The first edit schedules a write at most 300 ms later; later edits inside
/// the same window replace the pending values so the latest text is written.
/// Writes run one after another so an older draft never overwrites a newer one.
class SgComposerJournal {
  SgComposerJournal({
    required this.runtime,
    int Function()? clockMs,
    this.debounce = sgComposerJournalDebounce,
  }) : clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  final SgDatabaseRuntime runtime;
  final int Function() clockMs;
  final Duration debounce;

  final Map<String, _PendingDraft> _pending = <String, _PendingDraft>{};
  Timer? _timer;
  Future<void> _writes = Future<void>.value();
  Object? _lastError;
  bool _disposed = false;

  /// Last write failure, kept for diagnostics without exposing draft content.
  Object? get lastError => _lastError;

  /// Records an edit for [chatId]. A committed write follows within [debounce].
  void edit({
    required String chatId,
    required String text,
    String? replyToId,
    List<String> attachments = const <String>[],
    int selectionStart = 0,
    int selectionEnd = 0,
  }) {
    if (_disposed) throw StateError('Composer journal is disposed');
    final start = selectionStart.clamp(0, text.length);
    _pending[chatId] = _PendingDraft(
      text: text,
      replyToId: replyToId,
      attachments: List<String>.unmodifiable(attachments),
      selectionStart: start,
      selectionEnd: selectionEnd.clamp(start, text.length),
    );
    _timer ??= Timer(debounce, () {
      _timer = null;
      unawaited(_flushPending());
    });
  }

  Future<void> _flushPending() {
    if (_pending.isEmpty) return _writes;
    final batch = Map<String, _PendingDraft>.from(_pending);
    _pending.clear();
    final now = clockMs();
    _writes = _writes.then((_) async {
      try {
        final db = await runtime.database();
        for (final entry in batch.entries) {
          await db.saveComposerDraft(
            chatId: entry.key,
            text: entry.value.text,
            replyToId: entry.value.replyToId,
            attachmentsJson: jsonEncode(entry.value.attachments),
            nowMs: now,
            selectionStart: entry.value.selectionStart,
            selectionEnd: entry.value.selectionEnd,
          );
        }
        _lastError = null;
      } on Object catch (error) {
        _lastError = error;
      }
    });
    return _writes;
  }

  /// Writes every pending draft now and waits for earlier writes to finish.
  Future<void> flush() async {
    if (_disposed) return;
    _timer?.cancel();
    _timer = null;
    if (_pending.isNotEmpty) {
      unawaited(_flushPending());
    }
    await _writes;
  }

  /// Restores the saved draft for [chatId], or null when the chat has none.
  Future<SgComposerDraft?> restore(String chatId) async {
    if (_disposed) throw StateError('Composer journal is disposed');
    await flush();
    final db = await runtime.database();
    final row = await db.composerDraft(chatId);
    return row == null ? null : SgComposerDraft.fromRow(row);
  }

  /// Removes the saved draft after it is sent or discarded.
  Future<void> clear(String chatId) async {
    if (_disposed) throw StateError('Composer journal is disposed');
    await flush();
    final db = await runtime.database();
    await db.clearComposerDraft(chatId);
  }

  /// Flushes pending edits and stops the journal.
  Future<void> dispose() async {
    if (_disposed) return;
    await flush();
    _disposed = true;
  }
}
