// @summary Models and helpers for P07B-S04: Keep this message consent, edit history versions with word-level diff, side threads, private message links and the STE-16/17/18 settings metadata.
// SG:MSG-23 — Keep this message requests, durations, decisions and the kept badge.
// SG:MSG-24 — edit history versions and before/after word-level diff; respects Message Rules.
// SG:MSG-25 — side threads, reply counts, participants, unread dots and the Threads inbox.
// SG:MSG-30 — private message link tokens and the graceful no-access result.
// SG:STE-16 — Edit history setting metadata (scope C, default Off).
// SG:STE-17 — Keep this message setting metadata (scope C, default Ask sender).
// SG:STE-18 — Threads setting metadata (scope G, default On).
import 'sg_database.dart';
import 'sg_messaging_models.dart';

/// STE-16 per-chat setting: Edit history. SG:MSG-24
abstract final class SgEditHistorySetting {
  static const String id = 'STE-16';
  static const String key = 'edit_history';
  static const String scope = 'chat';
  static const bool defaultValue = false;
}

/// STE-17 per-chat setting: Keep this message. SG:MSG-23
abstract final class SgKeepMessageSetting {
  static const String id = 'STE-17';
  static const String key = 'keep_this_message';
  static const String scope = 'chat';
  static const String askSender = 'ask_sender';
  static const String never = 'never';
  static const String defaultValue = askSender;
}

/// Keep durations offered by SCR-048. Seconds 0 means forever. SG:MSG-23
const List<int> sgKeepDurationSeconds = <int>[
  7 * 24 * 60 * 60,
  30 * 24 * 60 * 60,
  0,
];

/// One earlier version of an edited message. SG:MSG-24
class SgMessageEdit {
  const SgMessageEdit({
    required this.messageId,
    required this.chatId,
    required this.version,
    required this.body,
    required this.editedAtMs,
  });

  final String messageId;
  final String chatId;
  final int version;
  final String body;
  final int editedAtMs;
}

/// One word-level diff part. Changed parts are highlighted in the sheet. SG:MSG-24
class SgDiffPart {
  const SgDiffPart(this.text, {this.changed = false});
  final String text;
  final bool changed;
}

/// Before/after word-level diff of two message versions. SG:MSG-24
class SgEditDiff {
  const SgEditDiff({required this.before, required this.after});
  final List<SgDiffPart> before;
  final List<SgDiffPart> after;
}

List<String> _diffWords(String text) =>
    text.trim().isEmpty ? const <String>[] : text.trim().split(RegExp(r'\s+'));

/// Largest word table the diff builds on the UI isolate. Longer middle blocks
/// are marked as one change instead of allocating a huge table. SG:MSG-24
const int sgMaxDiffCells = 250000;

/// Computes a word-level diff using a longest-common-subsequence table.
/// Deleted words are marked in [SgEditDiff.before] and inserted words in
/// [SgEditDiff.after]. Common prefix and suffix words are trimmed first and
/// very large changes fall back to a whole-block highlight to keep the UI
/// isolate fast. SG:MSG-24
SgEditDiff sgWordDiff(String beforeText, String afterText) {
  final a = _diffWords(beforeText);
  final b = _diffWords(afterText);
  var start = 0;
  while (start < a.length && start < b.length && a[start] == b[start]) {
    start++;
  }
  var endA = a.length;
  var endB = b.length;
  while (endA > start && endB > start && a[endA - 1] == b[endB - 1]) {
    endA--;
    endB--;
  }
  final midA = a.sublist(start, endA);
  final midB = b.sublist(start, endB);
  final before = <SgDiffPart>[];
  final after = <SgDiffPart>[];
  void add(List<SgDiffPart> parts, String word, bool changed) {
    if (parts.isNotEmpty && parts.last.changed == changed) {
      parts[parts.length - 1] = SgDiffPart(
        '${parts.last.text} $word',
        changed: changed,
      );
    } else {
      parts.add(SgDiffPart(word, changed: changed));
    }
  }

  for (var k = 0; k < start; k++) {
    add(before, a[k], false);
    add(after, b[k], false);
  }
  final n = midA.length;
  final m = midB.length;
  if (n * m > sgMaxDiffCells) {
    for (final word in midA) {
      add(before, word, true);
    }
    for (final word in midB) {
      add(after, word, true);
    }
  } else {
    final table = List<List<int>>.generate(
      n + 1,
      (_) => List<int>.filled(m + 1, 0),
    );
    for (var i = n - 1; i >= 0; i--) {
      for (var j = m - 1; j >= 0; j--) {
        table[i][j] = midA[i] == midB[j]
            ? table[i + 1][j + 1] + 1
            : (table[i + 1][j] >= table[i][j + 1]
                  ? table[i + 1][j]
                  : table[i][j + 1]);
      }
    }
    var i = 0;
    var j = 0;
    while (i < n && j < m) {
      if (midA[i] == midB[j]) {
        add(before, midA[i], false);
        add(after, midB[j], false);
        i++;
        j++;
      } else if (table[i + 1][j] >= table[i][j + 1]) {
        add(before, midA[i], true);
        i++;
      } else {
        add(after, midB[j], true);
        j++;
      }
    }
    while (i < n) {
      add(before, midA[i], true);
      i++;
    }
    while (j < m) {
      add(after, midB[j], true);
      j++;
    }
  }
  for (var k = endA; k < a.length; k++) {
    add(before, a[k], false);
  }
  for (var k = endB; k < b.length; k++) {
    add(after, b[k], false);
  }
  return SgEditDiff(before: before, after: after);
}

/// One side-thread reply count and participant summary for a message bubble.
/// SG:MSG-25
class SgThreadSummary {
  const SgThreadSummary({
    required this.rootMessageId,
    required this.chatId,
    required this.replyCount,
    required this.participants,
    required this.unread,
    required this.followed,
    required this.lastReplyAtMs,
  });

  final String rootMessageId;
  final String chatId;
  final int replyCount;

  /// Participant ids: `self` for this device and the chat id for the other side.
  final List<String> participants;
  final bool unread;
  final bool followed;
  final int lastReplyAtMs;
}

/// One thread row in the Threads inbox. SG:MSG-25
class SgThreadInboxItem {
  const SgThreadInboxItem({
    required this.chatId,
    required this.chatTitle,
    required this.rootMessageId,
    required this.rootPreview,
    required this.replyCount,
    required this.participants,
    required this.unread,
    required this.followed,
    required this.updatedAtMs,
    this.rootLocked = false,
  });

  final String chatId;
  final String chatTitle;
  final String rootMessageId;
  final String rootPreview;
  final int replyCount;
  final List<String> participants;
  final bool unread;
  final bool followed;
  final int updatedAtMs;

  /// True when a Message Rule hides the root body until unlock. SG:MSG-25
  final bool rootLocked;
}

/// Decision state of one keep request. SG:MSG-23
enum SgKeepRequestState { pending, approved, declined }

SgKeepRequestState _keepStateFromWire(String value) => switch (value) {
  'approved' => SgKeepRequestState.approved,
  'declined' => SgKeepRequestState.declined,
  _ => SgKeepRequestState.pending,
};

/// One Keep this message request. SG:MSG-23
class SgKeepRequest {
  const SgKeepRequest({
    required this.id,
    required this.messageId,
    required this.chatId,
    required this.askedBy,
    required this.durationSeconds,
    required this.askedAtMs,
    required this.expiresAtMs,
    required this.state,
    this.decidedAtMs,
  });

  final String id;
  final String messageId;
  final String chatId;

  /// `self` when this device asked; `other` when the other side asked.
  final String askedBy;
  final int durationSeconds;
  final int askedAtMs;
  final int expiresAtMs;
  final SgKeepRequestState state;
  final int? decidedAtMs;

  bool get askedBySelf => askedBy == 'self';
  bool get isPending => state == SgKeepRequestState.pending;
  bool get isApproved => state == SgKeepRequestState.approved;
  bool get isForever => durationSeconds <= 0;

  factory SgKeepRequest.fromRow(KeepRequest row) => SgKeepRequest(
    id: row.id,
    messageId: row.messageId,
    chatId: row.chatId,
    askedBy: row.askedBy,
    durationSeconds: row.durationSeconds,
    askedAtMs: row.askedAtMs,
    expiresAtMs: row.expiresAtMs,
    state: _keepStateFromWire(row.state),
    decidedAtMs: row.decidedAtMs,
  );
}

/// One private message link. Only devices with the chat row have the token.
/// SG:MSG-30
class SgMessageLink {
  const SgMessageLink({
    required this.token,
    required this.chatId,
    required this.messageId,
    required this.createdAtMs,
    this.threadRootId,
  });

  final String token;
  final String chatId;
  final String messageId;
  final int createdAtMs;

  /// Side-thread root when the linked message is a thread reply. SG:MSG-30
  final String? threadRootId;

  /// Shareable link. The route is `/m/<token>`. SG:MSG-30
  String get url => sgMessageLinkUrl(token);
}

/// Private message link URL. SG:MSG-30
String sgMessageLinkUrl(String token) =>
    'https://sargoshi.app/m/${Uri.encodeComponent(token)}';

/// Parses a keep duration label key. SG:MSG-23
String sgKeepDurationLabelKey(int seconds) {
  if (seconds <= 0) return 'keepDurationForever';
  if (seconds == 7 * 24 * 60 * 60) return 'keepDuration7d';
  return 'keepDuration30d';
}

/// Full content of one side thread for SCR-044. SG:MSG-25
class SgThreadView {
  const SgThreadView({
    required this.chatId,
    required this.rootMessageId,
    required this.root,
    required this.replies,
    required this.followed,
    required this.lastReadAtMs,
    required this.participants,
    required this.unread,
    this.lockedIds = const <String>{},
  });

  final String chatId;
  final String rootMessageId;

  /// Root message row, or null when it was deleted or hidden.
  final SgStoredMessage? root;
  final List<SgStoredMessage> replies;
  final bool followed;
  final int lastReadAtMs;
  final List<String> participants;
  final bool unread;

  /// Messages locked by a Message Rule (`require_unlock`). Bodies stay out of
  /// the thread UI until the rule is changed. SG:MSG-25
  final Set<String> lockedIds;
}
