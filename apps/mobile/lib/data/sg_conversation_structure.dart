// @summary Models and helpers for keep requests, edit history diffs, threads, message links and their settings.
// SG:MSG-23 — keep request window, kept copies and one-tap decisions.
// SG:MSG-24 SG:STE-16 — edit history versions and word-level before/after diff.
// SG:MSG-25 SG:STE-17 — thread summaries, inbox entries and reply metadata.
// SG:MSG-30 — private message link format and route parsing.
// SG:STE-18 — per-chat edit history, keep request and thread settings metadata.
import 'dart:convert';

import 'sg_conversation_signals.dart';
import 'sg_database.dart';

/// Hours a keep request stays open before it expires. SG:MSG-23
const int sgKeepRequestWindowMs = 24 * 60 * 60 * 1000;

/// Setting keys stored in `setting_overrides`. SG:STE-16 SG:STE-17 SG:STE-18
const String sgKeyEditHistory = 'message_edit_history';
const String sgKeyKeepRequests = 'message_keep_requests';
const String sgKeyThreads = 'message_threads';
const String sgGlobalOverrideScope = 'global';
const String sgGlobalOverrideTarget = 'global';

/// Setting metadata rows from settings.csv. SG:STE-16 SG:STE-17 SG:STE-18
abstract final class SgEditHistorySetting {
  static const String id = 'STE-16';
  static const String labelKey = 'ste16Label';
  static const String settingText = 'Edit history';
  static const String defaultValueText = 'Off';
  static const bool defaultValue = false;
}

abstract final class SgKeepRequestsSetting {
  static const String id = 'STE-17';
  static const String labelKey = 'ste17Label';
  static const String settingText = 'Keep requests in disappearing chats';
  static const String defaultValueText = 'Ask me';
  static const bool defaultValue = true;
}

abstract final class SgThreadsSetting {
  static const String id = 'STE-18';
  static const String labelKey = 'ste18Label';
  static const String settingText = 'Threads';
  static const String defaultValueText = 'On';
  static const bool defaultValue = true;
}

/// One earlier version of an edited message. SG:MSG-24
class SgEditVersion {
  const SgEditVersion({
    required this.body,
    required this.editedAtMs,
    required this.editor,
    required this.createdAtMs,
  });

  final String body;
  final int editedAtMs;
  final String editor;
  final int createdAtMs;
}

/// How a word changed in an edit history comparison. SG:MSG-24
enum SgDiffKind { same, added, removed }

class SgDiffSegment {
  const SgDiffSegment(this.text, this.kind);
  final String text;
  final SgDiffKind kind;
}

List<String> _sgDiffTokens(String text) {
  final matches = RegExp(r'\S+|\s+').allMatches(text);
  return matches.map((m) => m.group(0)!).toList(growable: false);
}

/// Word-level diff between the previous and current message text. SG:MSG-24
List<SgDiffSegment> sgWordDiff(String before, String after) {
  final a = _sgDiffTokens(before);
  final b = _sgDiffTokens(after);
  final n = a.length;
  final m = b.length;
  final lcs = List<List<int>>.generate(
    n + 1,
    (_) => List<int>.filled(m + 1, 0),
  );
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      lcs[i][j] = a[i] == b[j]
          ? lcs[i + 1][j + 1] + 1
          : (lcs[i + 1][j] >= lcs[i][j + 1]
                ? lcs[i + 1][j]
                : lcs[i][j + 1]);
    }
  }
  final segments = <SgDiffSegment>[];
  void push(String text, SgDiffKind kind) {
    if (text.isEmpty) return;
    if (segments.isNotEmpty && segments.last.kind == kind) {
      segments[segments.length - 1] = SgDiffSegment(
        segments.last.text + text,
        kind,
      );
    } else {
      segments.add(SgDiffSegment(text, kind));
    }
  }

  var i = 0;
  var j = 0;
  while (i < n && j < m) {
    if (a[i] == b[j]) {
      push(a[i], SgDiffKind.same);
      i++;
      j++;
    } else if (lcs[i + 1][j] >= lcs[i][j + 1]) {
      push(a[i], SgDiffKind.removed);
      i++;
    } else {
      push(b[j], SgDiffKind.added);
      j++;
    }
  }
  while (i < n) {
    push(a[i++], SgDiffKind.removed);
  }
  while (j < m) {
    push(b[j++], SgDiffKind.added);
  }
  return segments;
}

/// Status of one keep request. SG:MSG-23
enum SgKeepRequestStatus { pending, approved, declined, expired }

extension SgKeepRequestStatusWire on SgKeepRequestStatus {
  String get wireValue => name;
  static SgKeepRequestStatus fromWire(String? value) {
    for (final item in SgKeepRequestStatus.values) {
      if (item.name == value) return item;
    }
    return SgKeepRequestStatus.pending;
  }
}

/// A keep request for a disappearing message. SG:MSG-23 SCR-048
class SgKeepRequest {
  const SgKeepRequest({
    required this.id,
    required this.chatId,
    required this.messageId,
    required this.requestedBy,
    required this.requestedAtMs,
    required this.expiresAtMs,
    required this.status,
    this.decidedAtMs,
    this.keptMessageId,
  });

  final String id;
  final String chatId;
  final String messageId;
  final String requestedBy;
  final int requestedAtMs;
  final int expiresAtMs;
  final SgKeepRequestStatus status;
  final int? decidedAtMs;
  final String? keptMessageId;

  bool get isPending => status == SgKeepRequestStatus.pending;
  bool get bySelf => requestedBy == 'self';
  bool isExpiredAt(int nowMs) =>
      status == SgKeepRequestStatus.pending && nowMs > expiresAtMs;
  int remainingMsAt(int nowMs) {
    final left = expiresAtMs - nowMs;
    return left < 0 ? 0 : left;
  }

  SgKeepRequest copyWith({
    SgKeepRequestStatus? status,
    int? decidedAtMs,
    String? keptMessageId,
  }) => SgKeepRequest(
    id: id,
    chatId: chatId,
    messageId: messageId,
    requestedBy: requestedBy,
    requestedAtMs: requestedAtMs,
    expiresAtMs: expiresAtMs,
    status: status ?? this.status,
    decidedAtMs: decidedAtMs ?? this.decidedAtMs,
    keptMessageId: keptMessageId ?? this.keptMessageId,
  );
}

/// Summary row for a message thread. SG:MSG-25
class SgThreadSummary {
  const SgThreadSummary({
    required this.rootMessageId,
    required this.chatId,
    required this.rootAuthor,
    required this.rootPreview,
    required this.followed,
    required this.unreadCount,
    required this.replyCount,
    required this.participants,
    required this.createdAtMs,
    required this.updatedAtMs,
  });

  final String rootMessageId;
  final String chatId;
  final String rootAuthor;
  final String rootPreview;
  final bool followed;
  final int unreadCount;
  final int replyCount;
  final List<String> participants;
  final int createdAtMs;
  final int updatedAtMs;

  bool get hasUnread => unreadCount > 0;

  List<String> get participantsWithRoot {
    final all = <String>[];
    if (rootAuthor.isNotEmpty) all.add(rootAuthor);
    for (final name in participants) {
      if (name.isNotEmpty && !all.contains(name)) all.add(name);
    }
    return all;
  }

  static List<String> decodeParticipants(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<String>().toList(growable: false);
      }
    } on Object {
      // A malformed row keeps the thread without participant names.
    }
    return const <String>[];
  }
}

/// Private message link for a chat member. SG:MSG-30
String sgMessageLink(String chatId, String messageId) =>
    'https://sargoshi.app/chats/${Uri.encodeComponent(chatId)}?msg=${Uri.encodeComponent(messageId)}';

/// In-app route for a message link. SG:MSG-30
String sgMessageRoute(String chatId, String messageId) =>
    '/chats/${Uri.encodeComponent(chatId)}?msg=${Uri.encodeComponent(messageId)}';

/// Parsed chat route with an optional message target. SG:MSG-30
class SgMessageRoute {
  const SgMessageRoute({required this.chatId, this.messageId});
  final String chatId;
  final String? messageId;
}

/// Parses `/chats/{chatId}?msg={id}`. Returns null for other routes. SG:MSG-30
SgMessageRoute? sgParseChatRoute(String route) {
  final uri = Uri.tryParse(route);
  if (uri == null) return null;
  final segments = uri.pathSegments;
  if (segments.length != 2 || segments[0] != 'chats') return null;
  final chatId = segments[1].trim();
  if (chatId.isEmpty) return null;
  final msg = (uri.queryParameters['msg'] ?? '').trim();
  return SgMessageRoute(
    chatId: chatId,
    messageId: msg.isEmpty ? null : msg,
  );
}

/// Parses a thread route `/chats/{chatId}/thread/{msgId}`. SG:MSG-25 SCR-044
({String chatId, String rootId})? sgParseThreadRoute(String route) {
  final uri = Uri.tryParse(route);
  if (uri == null) return null;
  final segments = uri.pathSegments;
  if (segments.length != 4 ||
      segments[0] != 'chats' ||
      segments[2] != 'thread') {
    return null;
  }
  final chatId = segments[1].trim();
  final rootId = segments[3].trim();
  if (chatId.isEmpty || rootId.isEmpty) return null;
  return (chatId: chatId, rootId: rootId);
}

/// Reads a per-chat boolean setting stored in `setting_overrides`. SG:STE-16 SG:STE-17
Future<bool> sgReadChatStructureFlag({
  required SgDatabase db,
  required String chatId,
  required String key,
  required bool fallback,
}) async {
  final raw = await sgResolveOverrideValue(
    db: db,
    key: key,
    chatId: chatId,
  );
  if (raw == 'on') return true;
  if (raw == 'off') return false;
  return fallback;
}

/// Reads a global boolean setting from `setting_overrides`. SG:STE-18
Future<bool> sgReadGlobalStructureFlag({
  required SgDatabase db,
  required String key,
  required bool fallback,
}) async {
  final rows = await db.settingOverridesFor(
    sgGlobalOverrideScope,
    sgGlobalOverrideTarget,
  );
  final raw = rows[key];
  if (raw == 'on') return true;
  if (raw == 'off') return false;
  return fallback;
}
