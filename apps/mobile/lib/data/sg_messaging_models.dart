// @summary Messaging domain models, timeline builder, emoji meaning search, queue models, settings metadata and wire envelope for P07A-S01.
// SG:MSG-02 — replies, reactions, mention ranking and emoji search by meaning in English, Urdu and Roman Urdu.
// SG:MSG-03 — edit and delete rows build the edited label and the hideable tombstone.
// SG:MSG-18 — undo setting Off or 5 seconds with default 5 seconds.
// SG:MSG-09 — outbox queue items carry retry time, large-item and Wi-Fi-only flags.
// SG:NET-06 — queue items carry a sort order for reorder, cancel and send-now.
// SG:STE-04 — Undo send setting metadata and persisted value.
// SG:STG-07 — Waiting-to-send queue setting metadata.
// SG:SCR-027 — reaction picker emoji data and search.
// SG:SCR-034 — waiting-to-send queue item model.
// SG:PRF-04 — message page model for cursor-paged, virtualised message lists.
// SG:MSG-06 — receipt timestamps and switches feed the compact glyph timeline.
// SG:MSG-07 SG:MSG-33 — typing, activity and presence control rows share the sealed message envelope.
// SG:MSG-14 SG:MSG-21 — quote context and the silent flag travel in the sealed message JSON.
// SG:MSG-19 — contact cards travel as sealed contact messages.
// SG:MSG-11 — time capsules travel as sealed text messages with an open stamp.
// SG:MSG-35 — forward count and hidden origin travel in the sealed message JSON.
// SG:MSG-38 — voice notes travel as sealed voice messages with duration and audio data.
// SG:MSG-34 — peeking reads a message without changing its read state.
// SG:MSG-23 SG:MSG-24 SG:MSG-25 — kept copies, thread replies, edit history and keep controls travel in the sealed row model.
import 'dart:convert';
import 'dart:typed_data';

import '../platform/sg_platform_bridge.dart';
import 'sg_conversation_structure.dart';

enum SgMessageDirection { outgoing, incoming }

enum SgMessageKind {
  text,
  edit,
  delete,
  reaction,
  contact,
  voice,
  typing,
  activity,
  presence,
  receipt,
  keepRequest,
  keepResponse,
}

/// Minimum forward count that shows the "Forwarded many times" label. SG:MSG-35
const int sgForwardManyThreshold = 4;

/// Largest voice note accepted in a sealed message body. SG:MSG-38
const int sgMaxVoiceNoteBytes = 1024 * 1024;
const int sgMaxVoiceNoteMs = 120000;

/// Decoded voice note body. SG:MSG-38
class SgVoiceNote {
  const SgVoiceNote({required this.durationMs, required this.base64});
  final int durationMs;
  final String base64;

  String encode() => 'voice:$durationMs:$base64';

  static SgVoiceNote? decode(String body) {
    if (!body.startsWith('voice:')) return null;
    final first = body.indexOf(':', 6);
    if (first <= 6) return null;
    final ms = int.tryParse(body.substring(6, first));
    final data = body.substring(first + 1).trim();
    if (ms == null || ms <= 0 || data.isEmpty) return null;
    return SgVoiceNote(durationMs: ms, base64: data);
  }
}

enum SgMessageState { undo, pending, sent, delivered, read, failed, cancelled }

extension SgMessageDirectionWire on SgMessageDirection {
  String get wireValue => name;
  static SgMessageDirection fromWire(String? value) {
    for (final item in SgMessageDirection.values) {
      if (item.name == value) return item;
    }
    return SgMessageDirection.outgoing;
  }
}

extension SgMessageKindWire on SgMessageKind {
  String get wireValue => name;
  static SgMessageKind fromWire(String? value) {
    for (final item in SgMessageKind.values) {
      if (item.name == value) return item;
    }
    return SgMessageKind.text;
  }
}

extension SgMessageStateWire on SgMessageState {
  String get wireValue => switch (this) {
    SgMessageState.undo => 'undo',
    SgMessageState.pending => 'pending',
    SgMessageState.sent => 'sent',
    SgMessageState.delivered => 'delivered',
    SgMessageState.read => 'read',
    SgMessageState.failed => 'failed',
    SgMessageState.cancelled => 'cancelled',
  };

  static SgMessageState fromWire(String? value) {
    for (final item in SgMessageState.values) {
      if (item.wireValue == value) return item;
    }
    return SgMessageState.pending;
  }
}

/// One stored message or control row from the encrypted database.
class SgStoredMessage {
  const SgStoredMessage({
    required this.id,
    required this.chatId,
    required this.direction,
    required this.kind,
    required this.body,
    required this.state,
    required this.createdAtMs,
    this.editedAtMs,
    this.replyToId,
    this.targetId,
    this.actor = 'self',
    this.hidden = false,
    this.payload = const <int>[],
    this.deliveredAtMs,
    this.readAtMs,
    this.quoteText,
    this.quoteId,
    this.quoteChatId,
    this.silent = false,
    this.opensAtMs,
    this.forwardCount = 0,
    this.originHidden = false,
    this.threadRootId,
    this.keptFromId,
  });

  final String id;
  final String chatId;
  final SgMessageDirection direction;
  final SgMessageKind kind;
  final String body;
  final SgMessageState state;
  final int createdAtMs;
  final int? editedAtMs;
  final String? replyToId;
  final String? targetId;
  final String actor;
  final bool hidden;
  final List<int> payload;
  final int? deliveredAtMs;
  final int? readAtMs;
  final String? quoteText;
  final String? quoteId;
  final String? quoteChatId;
  final bool silent;

  /// Open time of a time capsule; null for a normal message. SG:MSG-11
  final int? opensAtMs;

  /// How many times this message was forwarded. SG:MSG-35
  final int forwardCount;

  /// True when Forward as new hid the origin. SG:MSG-35
  final bool originHidden;

  /// Root message id for a thread reply. SG:MSG-25
  final String? threadRootId;

  /// Original message id for a kept copy. SG:MSG-23
  final String? keptFromId;

  SgStoredMessage copyWith({
    SgMessageState? state,
    int? editedAtMs,
    bool? hidden,
    String? actor,
    List<int>? payload,
    int? deliveredAtMs,
    int? readAtMs,
  }) => SgStoredMessage(
    id: id,
    chatId: chatId,
    direction: direction,
    kind: kind,
    body: body,
    state: state ?? this.state,
    createdAtMs: createdAtMs,
    editedAtMs: editedAtMs ?? this.editedAtMs,
    replyToId: replyToId,
    targetId: targetId,
    actor: actor ?? this.actor,
    hidden: hidden ?? this.hidden,
    payload: payload ?? this.payload,
    deliveredAtMs: deliveredAtMs ?? this.deliveredAtMs,
    readAtMs: readAtMs ?? this.readAtMs,
    quoteText: quoteText,
    quoteId: quoteId,
    quoteChatId: quoteChatId,
    silent: silent,
    opensAtMs: opensAtMs,
    forwardCount: forwardCount,
    originHidden: originHidden,
    threadRootId: threadRootId,
    keptFromId: keptFromId,
  );

  /// Plain message JSON sealed by the Rust ratchet before upload. SG:MSG-18
  Map<String, Object?> toWireJson() => <String, Object?>{
    'v': 1,
    'id': id,
    'kind': kind.wireValue,
    'body': body,
    'sent_at': createdAtMs,
    if (editedAtMs != null) 'edited_at': editedAtMs,
    if (replyToId != null) 'reply_to': replyToId,
    if (targetId != null) 'target': targetId,
    if (quoteText != null && quoteId != null)
      'quote': <String, Object?>{
        'chat_id': quoteChatId ?? chatId,
        'message_id': quoteId,
        'text': quoteText,
      },
    if (silent) 'silent': true,
    if (opensAtMs != null) 'opens_at': opensAtMs,
    if (forwardCount > 0) 'forward_count': forwardCount,
    if (originHidden) 'origin_hidden': true,
    if (threadRootId != null) 'thread_root': threadRootId,
    if (keptFromId != null) 'kept_from': keptFromId,
    'actor': actor,
  };

  Uint8List toWireBytes() =>
      Uint8List.fromList(utf8.encode(jsonEncode(toWireJson())));

  /// Reads a decrypted message JSON into an incoming row for [chatId].
  static SgStoredMessage fromWireJson(
    Map<String, Object?> json, {
    required String chatId,
    required String senderUsername,
    required int nowMs,
  }) {
    final id = json['id'];
    final kind = SgMessageKindWire.fromWire(json['kind'] as String?);
    final body = json['body'];
    final sentAt = json['sent_at'];
    final actor = json['actor'];
    if (id is! String || id.length < 8 || body is! String) {
      throw const FormatException('Message envelope needs an id and body');
    }
    final created = sentAt is int ? sentAt : nowMs;
    final edited = json['edited_at'];
    final reply = json['reply_to'];
    final target = json['target'];
    final quote = json['quote'];
    final opensAt = json['opens_at'];
    final threadRoot = json['thread_root'];
    final keptFrom = json['kept_from'];
    String? quoteText;
    String? quoteId;
    String? quoteChatId;
    if (quote is Map) {
      final qText = quote['text'];
      final qId = quote['message_id'];
      final qChat = quote['chat_id'];
      if (qText is String && qId is String && qText.trim().isNotEmpty) {
        quoteText = qText.trim();
        quoteId = qId;
        quoteChatId = qChat is String ? qChat : chatId;
      }
    }
    return SgStoredMessage(
      id: id,
      chatId: chatId,
      direction: SgMessageDirection.incoming,
      kind: kind,
      body: body,
      state: SgMessageState.delivered,
      createdAtMs: created,
      editedAtMs: edited is int ? edited : null,
      replyToId: reply is String ? reply : null,
      targetId: target is String ? target : null,
      quoteText: quoteText,
      quoteId: quoteId,
      quoteChatId: quoteChatId,
      silent: json['silent'] == true,
      opensAtMs: opensAt is int && opensAt > 0 ? opensAt : null,
      forwardCount: json['forward_count'] is int
          ? (json['forward_count'] as int).clamp(0, 100000)
          : 0,
      originHidden: json['origin_hidden'] == true,
      threadRootId: threadRoot is String && threadRoot.isNotEmpty
          ? threadRoot
          : null,
      keptFromId: keptFrom is String && keptFrom.isNotEmpty ? keptFrom : null,
      actor: actor is String && actor.isNotEmpty && actor != 'self'
          ? actor
          : senderUsername,
    );
  }
}

/// Final display form of one message after applying edits, deletes and
/// reactions in time order. Out-of-order arrivals resolve to the same view.
class SgTimelineEntry {
  const SgTimelineEntry({
    required this.id,
    required this.direction,
    required this.text,
    required this.timeMs,
    required this.state,
    required this.edited,
    required this.isTombstone,
    this.replyToId,
    this.replyPreview,
    this.reactions = const <String, int>{},
    this.myReactions = const <String>{},
    this.kind = SgMessageKind.text,
    this.quoteText,
    this.quoteId,
    this.quoteChatId,
    this.silent = false,
    this.deliveredAtMs,
    this.readAtMs,
    this.opensAtMs,
    this.forwardCount = 0,
    this.originHidden = false,
    this.threadRootId,
    this.keptFromId,
    this.threadReplyCount = 0,
    this.threadParticipants = const <String>[],
    this.threadUnread = 0,
  });

  final String id;
  final SgMessageDirection direction;
  final String text;
  final int timeMs;
  final SgMessageState state;
  final bool edited;
  final bool isTombstone;
  final String? replyToId;
  final String? replyPreview;
  final Map<String, int> reactions;
  final Set<String> myReactions;
  final SgMessageKind kind;
  final String? quoteText;
  final String? quoteId;
  final String? quoteChatId;
  final bool silent;
  final int? deliveredAtMs;
  final int? readAtMs;

  /// Open time of a time capsule; null for a normal message. SG:MSG-11
  final int? opensAtMs;

  /// How many times this message was forwarded. SG:MSG-35
  final int forwardCount;

  /// True when Forward as new hid the origin. SG:MSG-35
  final bool originHidden;

  /// Root message id for a thread reply. SG:MSG-25
  final String? threadRootId;

  /// Original message id when this row is a kept copy. SG:MSG-23
  final String? keptFromId;

  /// Number of replies in this message's thread. SG:MSG-25
  final int threadReplyCount;
  final List<String> threadParticipants;
  final int threadUnread;

  /// True for a kept copy shown with the Kept badge. SG:MSG-23
  bool get isKept => keptFromId != null;

  /// True when this message has a thread summary to show. SG:MSG-25
  bool get hasThread => threadReplyCount > 0 || threadUnread > 0;

  /// True for contact card messages. SG:MSG-19
  bool get isContactCard => kind == SgMessageKind.contact;
}

/// Builds the visible timeline from stored rows sorted by time then id.
List<SgTimelineEntry> sgBuildTimeline(
  List<SgStoredMessage> rows, {
  Map<String, SgThreadSummary> threads = const <String, SgThreadSummary>{},
  bool includeThreadReplies = false,
}) {
  final ordered = List<SgStoredMessage>.of(
    includeThreadReplies
        ? rows
        : rows.where((row) => row.threadRootId == null),
  )
    ..sort((a, b) {
      final byTime = a.createdAtMs.compareTo(b.createdAtMs);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });
  final bases = <String, SgStoredMessage>{};
  final edited = <String, String>{};
  final editsSeen = <String>{};
  final deleted = <String>{};
  final reactions = <String, Map<String, Set<String>>>{};
  for (final row in ordered) {
    if (row.kind == SgMessageKind.text ||
        row.kind == SgMessageKind.contact ||
        row.kind == SgMessageKind.voice) {
      bases[row.id] = row;
    }
  }
  for (final row in ordered) {
    final target = row.targetId;
    if (row.kind == SgMessageKind.edit && target != null) {
      edited[target] = row.body;
      editsSeen.add(target);
    } else if (row.kind == SgMessageKind.delete && target != null) {
      deleted.add(target);
    } else if (row.kind == SgMessageKind.reaction && target != null) {
      final byEmoji = reactions.putIfAbsent(
        target,
        () => <String, Set<String>>{},
      );
      final actors = byEmoji.putIfAbsent(row.body, () => <String>{});
      if (!actors.remove(row.actor)) actors.add(row.actor);
    }
  }
  final result = <SgTimelineEntry>[];
  for (final row in ordered) {
    if (row.kind != SgMessageKind.text &&
        row.kind != SgMessageKind.contact &&
        row.kind != SgMessageKind.voice) {
      continue;
    }
    if (row.hidden) continue;
    final isDeleted = deleted.contains(row.id);
    final reactionMap = <String, int>{};
    final mine = <String>{};
    final perEmoji = reactions[row.id];
    if (perEmoji != null) {
      for (final entry in perEmoji.entries) {
        if (entry.value.isEmpty) continue;
        reactionMap[entry.key] = entry.value.length;
        if (entry.value.contains('self')) mine.add(entry.key);
      }
    }
    final replyRow = row.replyToId == null ? null : bases[row.replyToId];
    result.add(
      SgTimelineEntry(
        id: row.id,
        direction: row.direction,
        text: isDeleted ? '' : (edited[row.id] ?? row.body),
        timeMs: row.createdAtMs,
        state: row.state,
        edited: !isDeleted && editsSeen.contains(row.id),
        isTombstone: isDeleted,
        replyToId: row.replyToId,
        replyPreview: isDeleted ? null : replyRow?.body,
        reactions: Map<String, int>.unmodifiable(reactionMap),
        myReactions: Set<String>.unmodifiable(mine),
        kind: row.kind,
        quoteText: isDeleted ? null : row.quoteText,
        quoteId: isDeleted ? null : row.quoteId,
        quoteChatId: isDeleted ? null : row.quoteChatId,
        silent: row.silent,
        deliveredAtMs: isDeleted ? null : row.deliveredAtMs,
        readAtMs: isDeleted ? null : row.readAtMs,
        opensAtMs: isDeleted ? null : row.opensAtMs,
        forwardCount: isDeleted ? 0 : row.forwardCount,
        originHidden: isDeleted ? false : row.originHidden,
        threadRootId: row.threadRootId,
        keptFromId: isDeleted ? null : row.keptFromId,
        threadReplyCount: threads[row.id]?.replyCount ?? 0,
        threadParticipants:
            threads[row.id]?.participantsWithRoot ?? const <String>[],
        threadUnread: threads[row.id]?.unreadCount ?? 0,
      ),
    );
  }
  return result;
}

/// One entry shown in the waiting-to-send queue view. SG:SCR-034
class SgQueueItem {
  const SgQueueItem({
    required this.messageId,
    required this.chatId,
    required this.preview,
    required this.kind,
    required this.messageState,
    required this.attempts,
    required this.nextAttemptAtMs,
    required this.createdAtMs,
    required this.sortOrder,
    required this.wifiOnly,
    required this.isLarge,
  });

  final String messageId;
  final String chatId;
  final String preview;
  final SgMessageKind kind;
  final SgMessageState messageState;
  final int attempts;
  final int nextAttemptAtMs;
  final int createdAtMs;
  final int sortOrder;
  final bool wifiOnly;
  final bool isLarge;
}

/// Payload size from which an item counts as large and waits for Wi-Fi. SG:MSG-09
const int sgLargeItemBytes = 8192;

/// Number of messages read per cursor page. SG:PRF-04
const int sgMessagePageSize = 50;

/// Chat list preview marker for a contact card message. SG:MSG-19
const String sgContactPreviewMarker = '\u0001contact';

/// Chat list preview marker for a voice note message. SG:MSG-38
const String sgVoicePreviewMarker = '\u0001voice';

/// One cursor page of messages in time order with a has-more flag. SG:PRF-04
class SgMessagePage {
  const SgMessagePage({required this.rows, required this.hasMore});
  final List<SgStoredMessage> rows;
  final bool hasMore;
}

/// Default undo window in milliseconds. SG:MSG-18
const int sgUndoSendWindowMs = 5000;

/// Emoji catalogue entry with meaning keywords in three languages. SG:MSG-02
class SgEmojiMeaning {
  const SgEmojiMeaning({
    required this.emoji,
    required this.english,
    required this.urdu,
    required this.romanUrdu,
  });

  final String emoji;
  final List<String> english;
  final List<String> urdu;
  final List<String> romanUrdu;
}

/// Meaning search used by the reaction picker. SG:SCR-027 SG:MSG-02
const List<SgEmojiMeaning> sgEmojiCatalog = <SgEmojiMeaning>[
  SgEmojiMeaning(
    emoji: '❤️',
    english: <String>['love', 'heart', 'like'],
    urdu: <String>['محبت', 'دل', 'پسند'],
    romanUrdu: <String>['mohabbat', 'dil', 'pasand'],
  ),
  SgEmojiMeaning(
    emoji: '😂',
    english: <String>['laugh', 'funny', 'lol', 'tears of joy'],
    urdu: <String>['ہنسی', 'مذاق', 'خوش'],
    romanUrdu: <String>['hansi', 'mazaq', 'khush', 'lol'],
  ),
  SgEmojiMeaning(
    emoji: '👍',
    english: <String>['yes', 'ok', 'thumbs up', 'agree'],
    urdu: <String>['ٹھیک', 'ہاں', 'پسند'],
    romanUrdu: <String>['theek', 'haan', 'acha'],
  ),
  SgEmojiMeaning(
    emoji: '😮',
    english: <String>['wow', 'surprise', 'shock'],
    urdu: <String>['حیرت', 'واہ'],
    romanUrdu: <String>['hairat', 'wow', 'waah'],
  ),
  SgEmojiMeaning(
    emoji: '😢',
    english: <String>['sad', 'cry', 'tear'],
    urdu: <String>['غم', 'اداسی', 'رونا'],
    romanUrdu: <String>['gham', 'udaasi', 'rona'],
  ),
  SgEmojiMeaning(
    emoji: '🙏',
    english: <String>['thanks', 'please', 'pray'],
    urdu: <String>['شکریہ', 'دعا', 'مهربانی'],
    romanUrdu: <String>['shukriya', 'dua', 'meharbani'],
  ),
  SgEmojiMeaning(
    emoji: '🔥',
    english: <String>['fire', 'hot', 'great'],
    urdu: <String>['آگ', 'زبردست'],
    romanUrdu: <String>['aag', 'zabardast'],
  ),
  SgEmojiMeaning(
    emoji: '🎉',
    english: <String>['party', 'celebrate', 'congrats'],
    urdu: <String>['جشن', 'مبارک'],
    romanUrdu: <String>['jashn', 'mubarak', 'party'],
  ),
  SgEmojiMeaning(
    emoji: '😍',
    english: <String>['smile', 'happy', 'love', 'adore'],
    urdu: <String>['خوش', 'مسکراہٹ', 'محبت'],
    romanUrdu: <String>['khush', 'muskurahat', 'mohabbat'],
  ),
  SgEmojiMeaning(
    emoji: '😊',
    english: <String>['smile', 'happy', 'blush'],
    urdu: <String>['خوش', 'مسکراہٹ', 'شرم'],
    romanUrdu: <String>['khush', 'muskurahat', 'sharm'],
  ),
  SgEmojiMeaning(
    emoji: '😭',
    english: <String>['cry', 'sad', 'sob'],
    urdu: <String>['رونا', 'غم', 'اداسی'],
    romanUrdu: <String>['rona', 'gham', 'udaasi'],
  ),
  SgEmojiMeaning(
    emoji: '🤔',
    english: <String>['think', 'hmm', 'wonder'],
    urdu: <String>['سوچ', 'شک'],
    romanUrdu: <String>['soch', 'shak', 'hmm'],
  ),
  SgEmojiMeaning(
    emoji: '👏',
    english: <String>['clap', 'bravo', 'well done'],
    urdu: <String>['تالی', 'شاباش'],
    romanUrdu: <String>['taali', 'shabash'],
  ),
  SgEmojiMeaning(
    emoji: '🤝',
    english: <String>['deal', 'agree', 'handshake'],
    urdu: <String>['معاہدہ', 'ساتھ'],
    romanUrdu: <String>['muahida', 'saath'],
  ),
  SgEmojiMeaning(
    emoji: '🥰',
    english: <String>['smile', 'happy', 'love', 'kind'],
    urdu: <String>['خوش', 'پیار', 'محبت'],
    romanUrdu: <String>['khush', 'pyar', 'mohabbat'],
  ),
  SgEmojiMeaning(
    emoji: '😎',
    english: <String>['cool', 'fine', 'style'],
    urdu: <String>['کول', 'شاندار'],
    romanUrdu: <String>['cool', 'shandar'],
  ),
  SgEmojiMeaning(
    emoji: '🌙',
    english: <String>['night', 'moon', 'eid'],
    urdu: <String>['رات', 'چاند', 'عید'],
    romanUrdu: <String>['raat', 'chand', 'eid'],
  ),
  SgEmojiMeaning(
    emoji: '🕌',
    english: <String>['mosque', 'pray', 'eid'],
    urdu: <String>['مسجد', 'نماز', 'عید'],
    romanUrdu: <String>['masjid', 'namaz', 'eid'],
  ),
  SgEmojiMeaning(
    emoji: '☕',
    english: <String>['tea', 'coffee', 'chai'],
    urdu: <String>['چائے', 'کافی'],
    romanUrdu: <String>['chai', 'coffee'],
  ),
  SgEmojiMeaning(
    emoji: '🌸',
    english: <String>['flower', 'pretty', 'spring'],
    urdu: <String>['پھول', 'خوبصورت'],
    romanUrdu: <String>['phool', 'khoobsurat'],
  ),
  SgEmojiMeaning(
    emoji: '💙',
    english: <String>['love', 'heart', 'blue'],
    urdu: <String>['محبت', 'دل', 'نیلا'],
    romanUrdu: <String>['mohabbat', 'dil', 'neela'],
  ),
  SgEmojiMeaning(
    emoji: '✨',
    english: <String>['sparkle', 'shine', 'special'],
    urdu: <String>['چمک', 'خاص'],
    romanUrdu: <String>['chamak', 'khaas'],
  ),
];

/// Six quick reactions for the bar. SG:MSG-02
const List<String> sgQuickReactionEmojis = <String>[
  '❤️',
  '😂',
  '👍',
  '😮',
  '😢',
  '🙏',
];

/// Searches emojis by English, Urdu or Roman Urdu meaning. Empty query lists all.
List<SgEmojiMeaning> sgSearchEmojisIn(
  List<SgEmojiMeaning> catalog,
  String query,
) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return List<SgEmojiMeaning>.unmodifiable(catalog);
  bool hit(String value) => value.toLowerCase().contains(q);
  return catalog
      .where(
        (entry) =>
            entry.english.any(hit) ||
            entry.urdu.any(hit) ||
            entry.romanUrdu.any(
              (word) => hit(word) || word.toLowerCase().startsWith(q),
            ),
      )
      .toList(growable: false);
}

List<SgEmojiMeaning> sgSearchEmojis(String query) =>
    sgSearchEmojisIn(sgEmojiCatalog, query);

/// Ranks mention candidates by recency first, then alphabetically. SG:MSG-02
List<String> sgRankMentions({
  required String query,
  required List<String> candidates,
  required List<String> recency,
}) {
  final q = query.trim().toLowerCase().replaceFirst('@', '');
  final ordered = <String>[];
  for (final name in recency) {
    if (candidates.contains(name) && !ordered.contains(name)) ordered.add(name);
  }
  final rest = candidates.where((name) => !ordered.contains(name)).toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  ordered.addAll(rest);
  return ordered
      .where((name) => q.isEmpty || name.toLowerCase().startsWith(q))
      .toList(growable: false);
}

/// Undo send options. SG:STE-04 SG:MSG-18
enum SgUndoSendChoice { off, fiveSeconds }

extension SgUndoSendChoiceWire on SgUndoSendChoice {
  String get wireValue => switch (this) {
    SgUndoSendChoice.off => 'off',
    SgUndoSendChoice.fiveSeconds => '5s',
  };

  int get windowMs =>
      this == SgUndoSendChoice.off ? 0 : sgUndoSendWindowMs;

  static SgUndoSendChoice fromWire(String? value) {
    for (final choice in SgUndoSendChoice.values) {
      if (choice.wireValue == value) return choice;
    }
    return SgUndoSendSetting.defaultValue;
  }
}

/// Metadata for `Undo send` from settings.csv. SG:STE-04
abstract final class SgUndoSendSetting {
  static const String id = 'STE-04';
  static const String groupLetter = 'E';
  static const String group = 'Chats';
  static const String labelKey = 'ste04Label';
  static const String scope = 'G';
  static const String featureId = 'MSG-18';
  static const String settingText = 'Undo send';
  static const String optionsText = 'Off, 5 seconds';
  static const String defaultValueText = '5 seconds';
  static const SgUndoSendChoice defaultValue = SgUndoSendChoice.fiveSeconds;
  static const List<SgUndoSendChoice> options = <SgUndoSendChoice>[
    SgUndoSendChoice.off,
    SgUndoSendChoice.fiveSeconds,
  ];
}

Future<SgUndoSendChoice> sgReadUndoSendSetting(SgPlatformBridge bridge) async {
  try {
    final raw = await bridge.readSetting(SgSettingKeys.undoSend);
    return SgUndoSendChoiceWire.fromWire(raw);
  } on Object {
    return SgUndoSendSetting.defaultValue;
  }
}

Future<void> sgWriteUndoSendSetting(
  SgPlatformBridge bridge,
  SgUndoSendChoice value,
) => bridge.writeSetting(SgSettingKeys.undoSend, value.wireValue);

/// Metadata for `Waiting-to-send queue` from settings.csv. SG:STG-07
abstract final class SgQueueSetting {
  static const String id = 'STG-07';
  static const String groupLetter = 'G';
  static const String group = 'Media and storage';
  static const String labelKey = 'stg07Label';
  static const String actionKey = 'stg07Action';
  static const String scope = 'G';
  static const String featureId = 'NET-06';
  static const String settingText = 'Waiting-to-send queue';
  static const String optionsText = 'View';
  static const String defaultValueText = 'n/a';
}

/// Recent mention usernames kept as a comma-separated setting. SG:MSG-02
abstract interface class SgMentionRecencyStore {
  Future<List<String>> load();
  Future<void> record(String username);
}

class BridgeMentionRecencyStore implements SgMentionRecencyStore {
  const BridgeMentionRecencyStore(this._bridge);
  final SgPlatformBridge _bridge;

  static const int _limit = 20;

  @override
  Future<List<String>> load() async {
    try {
      final raw = await _bridge.readSetting(SgSettingKeys.mentionRecency);
      if (raw == null || raw.trim().isEmpty) return const <String>[];
      return raw
          .split(',')
          .map((name) => name.trim())
          .where((name) => name.isNotEmpty)
          .toList(growable: false);
    } on Object {
      return const <String>[];
    }
  }

  @override
  Future<void> record(String username) async {
    final clean = username.trim().toLowerCase();
    if (clean.isEmpty) return;
    final current = await load();
    final next = <String>[
      clean,
      ...current.where((name) => name != clean),
    ].take(_limit).toList(growable: false);
    await _bridge.writeSetting(SgSettingKeys.mentionRecency, next.join(','));
  }
}

/// Wire envelope sealed by the Rust ratchet: optional handshake and ciphertext.
class SgSealedEnvelope {
  const SgSealedEnvelope({this.handshake, required this.ciphertext});
  final Uint8List? handshake;
  final Uint8List ciphertext;

  Uint8List toBytes() => Uint8List.fromList(
    utf8.encode(
      jsonEncode(<String, Object?>{
        'v': 1,
        'h': handshake == null ? null : base64Encode(handshake!),
        'c': base64Encode(ciphertext),
      }),
    ),
  );

  static SgSealedEnvelope fromBytes(Uint8List bytes) {
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map || decoded['v'] != 1) {
      throw const FormatException('Unsupported envelope version');
    }
    final h = decoded['h'];
    final c = decoded['c'];
    if (c is! String) {
      throw const FormatException('Envelope has no ciphertext');
    }
    return SgSealedEnvelope(
      handshake: h is String ? base64Decode(h) : null,
      ciphertext: base64Decode(c),
    );
  }
}
