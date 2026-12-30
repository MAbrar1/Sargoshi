// @summary Organisation and identity models for P07A-S06: labels, starred messages, pinned messages, saved notes, personas, burner usernames, chat info and media gallery items.
// SG:ORG-03 — starred message rows grouped by chat and date.
// SG:ORG-04 — saved notes with tags and capture source.
// SG:ORG-06 — several pinned messages per chat with order.
// SG:ORG-08 — many colour labels per chat.
// SG:PER-01 — personas with name, bio, avatar colour ring and photo.
// SG:PER-02 — burner usernames with end date, one auto-extend and expiry state.
// SG:SCR-031 — chat info model.
// SG:SCR-032 — chat media gallery item model.
import 'dart:typed_data';

/// Colour ids shared with the chat list label colours. SG:ORG-08
const List<String> sgOrgLabelColors = <String>[
  'accent',
  'info',
  'success',
  'warning',
  'danger',
  'vault',
];

/// One colour label that can be assigned to many chats. SG:ORG-08
class SgChatLabel {
  const SgChatLabel({
    required this.id,
    required this.name,
    required this.color,
    required this.sortOrder,
    required this.createdAtMs,
    required this.updatedAtMs,
  });

  final String id;
  final String name;
  final String color;
  final int sortOrder;
  final int createdAtMs;
  final int updatedAtMs;
}

/// A starred message row with its chat title for the grouped view. SG:ORG-03
class SgStarredEntry {
  const SgStarredEntry({
    required this.messageId,
    required this.chatId,
    required this.chatTitle,
    required this.body,
    required this.direction,
    required this.kind,
    required this.createdAtMs,
    required this.starredAtMs,
  });

  final String messageId;
  final String chatId;
  final String chatTitle;
  final String body;
  final String direction;
  final String kind;
  final int createdAtMs;
  final int starredAtMs;

  /// UTC date key `yyyy-mm-dd` used for the date group header. SG:ORG-03
  String get dateKey {
    final date = DateTime.fromMillisecondsSinceEpoch(
      createdAtMs,
      isUtc: true,
    );
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}

/// One pinned message in a chat. SG:ORG-06
class SgPinnedMessage {
  const SgPinnedMessage({
    required this.messageId,
    required this.chatId,
    required this.body,
    required this.direction,
    required this.createdAtMs,
    required this.pinnedAtMs,
    required this.pinOrder,
  });

  final String messageId;
  final String chatId;
  final String body;
  final String direction;
  final int createdAtMs;
  final int pinnedAtMs;
  final int pinOrder;
}

/// A note to self with optional tags and capture source. SG:ORG-04
class SgSavedNote {
  const SgSavedNote({
    required this.id,
    required this.body,
    required this.tags,
    required this.kind,
    required this.attachmentName,
    required this.createdAtMs,
    required this.updatedAtMs,
  });

  final String id;
  final String body;
  final List<String> tags;

  /// `text`, `voice` or `file`. Voice and file notes wait for the P08 media
  /// engine to store real attachments.
  final String kind;
  final String? attachmentName;
  final int createdAtMs;
  final int updatedAtMs;

  SgSavedNote copyWith({
    String? body,
    List<String>? tags,
    String? kind,
    String? attachmentName,
    int? updatedAtMs,
  }) => SgSavedNote(
    id: id,
    body: body ?? this.body,
    tags: tags ?? this.tags,
    kind: kind ?? this.kind,
    attachmentName: attachmentName ?? this.attachmentName,
    createdAtMs: createdAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
}

/// A persona with a display name, bio, colour ring and optional photo. SG:PER-01
class SgPersona {
  const SgPersona({
    required this.id,
    required this.name,
    required this.bio,
    required this.ringColor,
    required this.createdAtMs,
    required this.updatedAtMs,
    this.photo,
  });

  final String id;
  final String name;
  final String bio;
  final String ringColor;
  final int createdAtMs;
  final int updatedAtMs;
  final Uint8List? photo;

  SgPersona copyWith({
    String? name,
    String? bio,
    String? ringColor,
    Uint8List? photo,
    int? updatedAtMs,
  }) => SgPersona(
    id: id,
    name: name ?? this.name,
    bio: bio ?? this.bio,
    ringColor: ringColor ?? this.ringColor,
    createdAtMs: createdAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    photo: photo ?? this.photo,
  );
}

/// A temporary username that expires at [endAtMs]. SG:PER-02
class SgBurnerName {
  const SgBurnerName({
    required this.username,
    required this.endAtMs,
    required this.autoExtended,
    required this.createdAtMs,
    this.revokedAtMs,
  });

  final String username;
  final int endAtMs;
  final bool autoExtended;
  final int createdAtMs;
  final int? revokedAtMs;

  bool isActiveAt(int nowMs) =>
      revokedAtMs == null && endAtMs > nowMs;

  bool get isRevoked => revokedAtMs != null;

  bool get canAutoExtend => !autoExtended && !isRevoked;

  /// Remaining time clamped to zero. Auto-extend is allowed while more than a
  /// day remains; the UI shows the exact countdown chip. SG:PER-02
  int remainingMsAt(int nowMs) {
    final remaining = endAtMs - nowMs;
    return remaining < 0 ? 0 : remaining;
  }

  SgBurnerName copyWith({
    int? endAtMs,
    bool? autoExtended,
    int? revokedAtMs,
  }) => SgBurnerName(
    username: username,
    endAtMs: endAtMs ?? this.endAtMs,
    autoExtended: autoExtended ?? this.autoExtended,
    createdAtMs: createdAtMs,
    revokedAtMs: revokedAtMs ?? this.revokedAtMs,
  );
}

/// Real chat information shown on SCR-031. SG:SCR-031
class SgChatInfo {
  const SgChatInfo({
    required this.chatId,
    required this.title,
    required this.lastPreview,
    required this.messageCount,
    required this.starredCount,
    required this.pinnedCount,
    required this.labelIds,
    required this.personaId,
    required this.burnerUsername,
    required this.archived,
    required this.muted,
    required this.unreadCount,
  });

  final String chatId;
  final String title;
  final String lastPreview;
  final int messageCount;
  final int starredCount;
  final int pinnedCount;
  final List<String> labelIds;
  final String? personaId;
  final String? burnerUsername;
  final bool archived;
  final bool muted;
  final int unreadCount;
}

/// One media item in the chat gallery. SG:SCR-032
class SgMediaItem {
  const SgMediaItem({
    required this.messageId,
    required this.kind,
    required this.url,
    required this.title,
    required this.createdAtMs,
    this.imageUrl,
  });

  final String messageId;

  /// `link` for link preview images, or `file`/`voice` for later media kinds.
  final String kind;
  final String url;
  final String title;
  final int createdAtMs;
  final String? imageUrl;
}
