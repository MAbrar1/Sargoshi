// @summary Drift tables for the encrypted local store: chats, messages, outbox, security alerts, database check state, account, profile, status, recovery phrase, scheduled messages, reminders and message receipts.
// SG:ENG-27 — the local schema is versioned and migrated forward only.
// SG:PRF-05 — outbox rows share a transaction with their message rows for atomic writes.
// SG:PRF-06 — composer journal rows keep unsent text, reply target and attachments inside the encrypted database.
// SG:ACC-02 — contacts added by username, QR or invite link stay in the encrypted local store.
// SG:MSG-02 — reactions, replies and mention rows live in the encrypted message table.
// SG:MSG-03 — edit and delete control messages travel as message rows.
// SG:MSG-09 — outbox rows keep retry order, Wi-Fi-only flags and large-item flags.
// SG:NET-06 — queue rows keep a sort order for reorder, cancel and send-now.
// SG:ORG-01 — chats keep pin order, mute presets and archive flags in SQLCipher.
// SG:ORG-02 — chats keep their folder and Space; chat_folders keeps icons, colours and auto-rules.
// SG:ORG-05 — the chat list keeps the remappable swipe action and first-use preview flags.
// SG:ORG-07 — chats keep the unread mark, unread count and label colour for the unread dot.
// SG:ORG-13 — space_prefs keeps the chat list density per Space.
// SG:ORG-03 SG:ORG-04 SG:ORG-06 SG:ORG-08 SG:PER-01 SG:PER-02 — schema v15 adds stars, pins, labels, saved notes, personas, chat personas, burner names and link preview images.
// SG:MSG-11 — scheduled_messages keeps sealed scheduled payloads and time capsules.
// SG:RSL-01 SG:RSL-02 SG:RSL-04 — schema v16 adds per-message rules, per-chat rules and rule templates.
// SG:MSG-12 — message_reminders keeps reminder times and states.
// SG:MSG-13 — message_receipts keeps per-member delivery and read times.
import 'package:drift/drift.dart';

/// Chats known on this device. Only opaque identifiers and local timestamps are stored.
class Chats extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  // SG:ORG-01 — pin up to five chats, mute presets, mute until I read, archive.
  IntColumn get pinnedAt => integer().nullable()();
  IntColumn get pinOrder => integer().withDefault(const Constant(0))();
  IntColumn get muteUntilMs => integer().withDefault(const Constant(0))();
  BoolColumn get muteUntilRead => boolean().withDefault(const Constant(false))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();

  // SG:ORG-07 — mark as unread and label colour for the unread dot.
  BoolColumn get markedUnread => boolean().withDefault(const Constant(false))();
  IntColumn get unreadCount => integer().withDefault(const Constant(0))();
  TextColumn get labelColor => text().nullable()();

  // SG:ORG-02 — folder membership and Space membership.
  TextColumn get folderId => text().nullable()();
  TextColumn get spaceId => text().withDefault(const Constant('personal'))();

  // SG:PRF-04 — preview and last activity for the paged chat list.
  TextColumn get lastPreview => text().withDefault(const Constant(''))();
  IntColumn get lastMessageAtMs => integer().withDefault(const Constant(0))();

  // SG:ORG-01 SG:ORG-07 — last pin, mute, archive or unread change for the encrypted state sync.
  IntColumn get stateUpdatedAtMs => integer().withDefault(const Constant(0))();

  // SG:PER-02 — chats started with a burner username archive when it expires.
  TextColumn get burnerUsername => text().nullable()();

  // SG:MSG-06 — per-chat receipt switches; null follows the contact or global default.
  BoolColumn get showDelivered => boolean().nullable()();
  BoolColumn get showRead => boolean().nullable()();

  // SG:MSG-21 — silent send remembered per chat. SG:MSG-04 — block forwarding.
  BoolColumn get silentSend => boolean().withDefault(const Constant(false))();
  BoolColumn get forwardBlocked => boolean().withDefault(const Constant(false))();

  // SG:MSG-37 — contact shared local time and quiet hours in the chat header.
  BoolColumn get shareLocalTime => boolean().withDefault(const Constant(false))();
  IntColumn get theirUtcOffsetMin => integer().nullable()();
  IntColumn get theirQuietStartMin => integer().nullable()();
  IntColumn get theirQuietEndMin => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Chat folders with an icon, a colour, an order and an optional auto-rule.
/// SG:ORG-02 — folders show unread counts and live in the Space switcher.
class ChatFolders extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get icon => text()();
  TextColumn get color => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  TextColumn get autoRule => text().withDefault(const Constant('manual'))();
  TextColumn get spaceId => text().withDefault(const Constant('personal'))();
  IntColumn get createdAtMs => integer()();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Per-Space chat list density. STE-30 allows a global default and a per-Space choice.
/// SG:ORG-13
class SpacePrefs extends Table {
  TextColumn get spaceId => text()();
  TextColumn get density => text()();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {spaceId};
}

/// Encrypted message records. Payload bytes stay ciphertext produced by the Rust core.
/// SG:MSG-02 SG:MSG-03 — body, kind, reply target, actor and hidden flags describe
/// text, edit, delete and reaction rows inside the SQLCipher database.
class Messages extends Table {
  TextColumn get id => text()();
  TextColumn get chatId => text().references(Chats, #id, onDelete: KeyAction.cascade)();
  BlobColumn get payload => blob()();
  TextColumn get state => text()();
  IntColumn get createdAt => integer()();

  // SG:MSG-02 — direction, body, replies and reaction actor.
  TextColumn get direction => text().withDefault(const Constant('outgoing'))();
  TextColumn get kind => text().withDefault(const Constant('text'))();
  TextColumn get body => text().withDefault(const Constant(''))();
  IntColumn get editedAt => integer().nullable()();
  TextColumn get replyToId => text().nullable()();
  TextColumn get targetId => text().nullable()();
  TextColumn get actor => text().withDefault(const Constant('self'))();
  BoolColumn get hidden => boolean().withDefault(const Constant(false))();

  // SG:MSG-06 — receipt timestamps for the compact glyph timeline.
  IntColumn get deliveredAt => integer().nullable()();
  IntColumn get readAt => integer().nullable()();

  // SG:MSG-14 — quote context keeps the original message link. SG:MSG-21 — silent send.
  TextColumn get quoteText => text().nullable()();
  TextColumn get quoteId => text().nullable()();
  TextColumn get quoteChatId => text().nullable()();
  BoolColumn get silent => boolean().withDefault(const Constant(false))();

  // SG:MSG-11 — time capsule open time; null for a normal message.
  IntColumn get opensAtMs => integer().nullable()();

  // SG:ORG-03 SG:ORG-06 SG:PER-01 — stars, pinned order and sending persona.
  IntColumn get starredAt => integer().nullable()();
  IntColumn get pinnedAt => integer().nullable()();
  IntColumn get pinOrder => integer().withDefault(const Constant(0))();
  TextColumn get personaId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Durable outbox entries written atomically with their message row.
/// SG:MSG-09 SG:NET-06 — sort order, Wi-Fi-only and large-item flags drive the queue view.
class OutboxEntries extends Table {
  TextColumn get messageId => text().references(Messages, #id, onDelete: KeyAction.cascade)();
  TextColumn get chatId => text()();
  BlobColumn get payload => blob()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  IntColumn get nextAttemptAt => integer()();
  IntColumn get createdAt => integer()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get wifiOnly => boolean().withDefault(const Constant(false))();
  BoolColumn get isLarge => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {messageId};
}

/// Ratchet session state per remote device inside SQLCipher.
/// SG:MSG-18 — outgoing envelopes are sealed by the Rust core before upload.
class MessageSessions extends Table {
  TextColumn get peerUsername => text()();
  TextColumn get peerDeviceId => text()();
  BlobColumn get sessionBlob => blob()();
  BlobColumn get pendingHandshake => blob().nullable()();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {peerUsername, peerDeviceId};
}

/// Security alert records shown in the alert sheet and later in the Security centre.
class SecurityAlerts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get alertId => text()();
  TextColumn get severity => text()();
  TextColumn get titleKey => text()();
  TextColumn get bodyKey => text()();
  TextColumn get detailJson => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get acknowledgedAt => integer().nullable()();
}

/// Single-row state for the daily integrity check and repair history.
class DatabaseCheckStates extends Table {
  IntColumn get id => integer()();
  TextColumn get mode => text()();
  IntColumn get lastCheckAt => integer().nullable()();
  TextColumn get lastResult => text().nullable()();
  IntColumn get lastRepairAt => integer().nullable()();
  TextColumn get lastRepairSource => text().nullable()();
  TextColumn get lastRepairSummary => text().nullable()();
  IntColumn get lastSnapshotAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}


/// Local account row for the signed-in device. Secret key material and tokens
/// stay inside the SQLCipher database and are never logged.
/// SG:ACC-01 — sign-up stores the account, device ids, tokens and device keys locally.
class LocalAccounts extends Table {
  IntColumn get id => integer()();
  TextColumn get username => text()();
  TextColumn get displayName => text()();
  TextColumn get accountId => text()();
  TextColumn get deviceId => text()();
  BlobColumn get identitySecret => blob()();
  BlobColumn get prekeySecrets => blob()();
  TextColumn get accessToken => text()();
  TextColumn get refreshToken => text()();
  IntColumn get createdAtMs => integer()();
  IntColumn get usernameChangedAtMs => integer().nullable()();
  TextColumn get reservedUsername => text().nullable()();
  IntColumn get reservedUntilMs => integer().nullable()();

  // SG:ACC-08 — multi-account switch keeps a colour ring, per-account lock
  // settings and the active row inside SQLCipher.
  TextColumn get colorRing => text().withDefault(const Constant('dawn'))();
  TextColumn get lockMode => text().withDefault(const Constant('off'))();
  TextColumn get lockAfter => text().withDefault(const Constant('1m'))();
  BoolColumn get active => boolean().withDefault(const Constant(true))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Profile and field visibility kept encrypted on this device.
/// SG:ACC-06 — display name, bio, photo, accent, banner and field visibility.
/// SG:ACC-22 — profile card banner, links, audio pronunciation and share fields.
class Profiles extends Table {
  IntColumn get id => integer()();
  TextColumn get displayName => text()();
  TextColumn get bio => text()();
  TextColumn get username => text()();
  BlobColumn get photo => blob().nullable()();
  TextColumn get nameVisibility => text()();
  TextColumn get photoVisibility => text()();
  TextColumn get bioVisibility => text()();
  TextColumn get accentId => text()();
  TextColumn get bannerId => text()();
  TextColumn get linksJson => text()();
  TextColumn get audioPath => text().nullable()();
  IntColumn get audioDurationMs => integer().nullable()();
  TextColumn get audioVisibility => text()();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Current status with emoji, text, end time, audience and source.
/// SG:EXP-06 — manual status with optional expiry and audience.
/// SG:STA-01 — focus profile quick statuses share the same row.
class Statuses extends Table {
  IntColumn get id => integer()();
  TextColumn get statusText => text()();
  TextColumn get emoji => text()();
  IntColumn get endAtMs => integer().nullable()();
  TextColumn get audience => text()();
  TextColumn get source => text()();
  TextColumn get presetId => text().nullable()();
  IntColumn get setAtMs => integer()();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Date of birth and age band kept on this device only. The server receives
/// only the age band, never the date of birth.
/// SG:ACC-21 — age assurance stores the date of birth and band locally.
/// SG:STC-15 — Date of birth and age settings are readable from this row.
class AgeProfiles extends Table {
  IntColumn get id => integer()();
  TextColumn get dateOfBirth => text()();
  TextColumn get ageBand => text()();
  TextColumn get defaultsJson => text()();
  IntColumn get setAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Composer journal rows: unsent text, reply target and attachment ids per chat.
/// SG:PRF-06
class ComposerJournals extends Table {
  TextColumn get chatId => text()();
  TextColumn get body => text()();
  TextColumn get replyToId => text().nullable()();
  TextColumn get attachmentsJson => text()();
  IntColumn get updatedAt => integer()();

  // SG:MSG-05 — draft cursor and selection restore with the text.
  IntColumn get selectionStart => integer().withDefault(const Constant(0))();
  IntColumn get selectionEnd => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {chatId};
}

/// Cached link previews fetched on the sender phone. Unsafe links keep a
/// collapsed card and never hit the network. SG:MSG-08
class LinkPreviews extends Table {
  TextColumn get url => text()();
  TextColumn get title => text()();
  TextColumn get description => text()();
  TextColumn get site => text()();
  BoolColumn get unsafe => boolean().withDefault(const Constant(false))();
  IntColumn get fetchedAtMs => integer()();

  // SG:SCR-032 — optional preview image shown in the chat media gallery.
  TextColumn get imageUrl => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {url};
}

/// Recent searches shown before typing in the search sheets. SG:MSG-10
class RecentSearches extends Table {
  TextColumn get query => text()();
  IntColumn get searchedAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {query};
}

/// Per-chat or per-contact setting overrides, resolved as contact over chat over
/// global. SG:MSG-06 SG:MSG-07 SG:MSG-33 SG:STE-42
class SettingOverrides extends Table {
  TextColumn get scope => text()();
  TextColumn get targetId => text()();
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {scope, targetId, key};
}

/// Scheduled messages and time capsules waiting on the gateway. Payload bytes
/// stay sealed ciphertext. SG:MSG-11
class ScheduledMessages extends Table {
  TextColumn get id => text()();
  TextColumn get chatId => text()();
  TextColumn get body => text()();
  BlobColumn get payload => blob()();
  IntColumn get releaseAtMs => integer()();
  IntColumn get tzOffsetMin => integer().withDefault(const Constant(0))();
  BoolColumn get capsule => boolean().withDefault(const Constant(false))();
  IntColumn get opensAtMs => integer().nullable()();
  TextColumn get serverId => text().nullable()();
  TextColumn get state => text()();
  IntColumn get createdAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Reminders set on messages with their local notification schedule.
/// SG:MSG-12
class MessageReminders extends Table {
  TextColumn get id => text()();
  TextColumn get messageId => text()();
  TextColumn get chatId => text()();
  TextColumn get preview => text().withDefault(const Constant(''))();
  IntColumn get remindAtMs => integer()();
  TextColumn get state => text()();
  IntColumn get createdAtMs => integer()();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Per-member delivery and read receipts for message info. SG:MSG-13
class MessageReceipts extends Table {
  TextColumn get messageId => text()();
  TextColumn get memberId => text()();
  IntColumn get deliveredAtMs => integer().nullable()();
  IntColumn get readAtMs => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {messageId, memberId};
}

/// Colour labels assignable to many chats. SG:ORG-08
class ChatLabels extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get color => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get createdAtMs => integer()();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Many labels per chat. SG:ORG-08
class ChatLabelLinks extends Table {
  TextColumn get chatId => text()();
  TextColumn get labelId => text()();

  @override
  Set<Column<Object>> get primaryKey => {chatId, labelId};
}

/// Notes to self with tags and capture source. SG:ORG-04
class SavedNotes extends Table {
  TextColumn get id => text()();
  TextColumn get body => text()();
  TextColumn get tagsJson => text()();
  TextColumn get kind => text().withDefault(const Constant('text'))();
  TextColumn get attachmentName => text().nullable()();
  IntColumn get createdAtMs => integer()();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Per-chat personas with a name, bio, colour ring and optional photo. SG:PER-01
class Personas extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get bio => text()();
  TextColumn get ringColor => text()();
  BlobColumn get photo => blob().nullable()();
  IntColumn get createdAtMs => integer()();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Persona assigned to one chat. SG:PER-01
class ChatPersonas extends Table {
  TextColumn get chatId => text()();
  TextColumn get personaId => text()();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {chatId};
}

/// Temporary burner usernames with end date and one auto-extend flag. SG:PER-02
class BurnerNames extends Table {
  TextColumn get username => text()();
  IntColumn get endAtMs => integer()();
  BoolColumn get autoExtended => boolean().withDefault(const Constant(false))();
  IntColumn get revokedAtMs => integer().nullable()();
  IntColumn get createdAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {username};
}

/// Per-message rules: allow forward, allow copy, hide from search and AI, expire
/// after, delete after read and require unlock to open. SG:RSL-01
class MessageRules extends Table {
  TextColumn get messageId => text()();
  TextColumn get chatId => text()();
  BoolColumn get allowForward => boolean().withDefault(const Constant(true))();
  BoolColumn get allowCopy => boolean().withDefault(const Constant(true))();
  BoolColumn get hideFromSearch => boolean().withDefault(const Constant(false))();
  BoolColumn get hideFromAi => boolean().withDefault(const Constant(false))();
  IntColumn get expireAfterSeconds => integer().nullable()();
  BoolColumn get deleteAfterRead => boolean().withDefault(const Constant(false))();
  BoolColumn get requireUnlock => boolean().withDefault(const Constant(false))();
  TextColumn get templateId => text().nullable()();
  BoolColumn get badgeSeen => boolean().withDefault(const Constant(false))();
  IntColumn get createdAtMs => integer()();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {messageId};
}

/// Per-chat rules for everything in a chat plus the mutual-agreement gate.
/// SG:RSL-02
class ChatRules extends Table {
  TextColumn get chatId => text()();
  BoolColumn get blockExport => boolean().withDefault(const Constant(false))();
  BoolColumn get blockAutoDownload => boolean().withDefault(const Constant(false))();
  BoolColumn get blockAi => boolean().withDefault(const Constant(false))();
  BoolColumn get blockForwarding => boolean().withDefault(const Constant(false))();
  BoolColumn get mutualAgreement => boolean().withDefault(const Constant(false))();
  BoolColumn get agreedByOther => boolean().withDefault(const Constant(false))();
  TextColumn get templateId => text().nullable()();
  BoolColumn get badgeSeen => boolean().withDefault(const Constant(false))();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {chatId};
}

/// Editable, nameable rule templates (Whisper, Confidential, Ephemeral, Custom)
/// that can be shared as a theme-style file and assigned per Space. SG:RSL-04
class RuleTemplates extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  BoolColumn get allowForward => boolean().withDefault(const Constant(true))();
  BoolColumn get allowCopy => boolean().withDefault(const Constant(true))();
  BoolColumn get hideFromSearch => boolean().withDefault(const Constant(false))();
  BoolColumn get hideFromAi => boolean().withDefault(const Constant(false))();
  IntColumn get expireAfterSeconds => integer().nullable()();
  BoolColumn get deleteAfterRead => boolean().withDefault(const Constant(false))();
  BoolColumn get requireUnlock => boolean().withDefault(const Constant(false))();
  BoolColumn get blockExport => boolean().withDefault(const Constant(false))();
  BoolColumn get blockAutoDownload => boolean().withDefault(const Constant(false))();
  BoolColumn get blockAi => boolean().withDefault(const Constant(false))();
  BoolColumn get blockForwarding => boolean().withDefault(const Constant(false))();
  BoolColumn get builtin => boolean().withDefault(const Constant(false))();
  TextColumn get spaceId => text().nullable()();
  IntColumn get createdAtMs => integer()();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Stable recovery phrase stored inside the encrypted database so the Recovery
/// Kit words stay the same on every visit.
/// SG:BKP-04 SG:ENG-32
class RecoveryKeys extends Table {
  IntColumn get id => integer()();
  TextColumn get phrase => text()();
  IntColumn get createdAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Saved contacts added by username, contact link or invite.
/// SG:ACC-02 — no address-book upload; only the chosen contact is stored locally.
class Contacts extends Table {
  TextColumn get username => text()();
  TextColumn get displayName => text()();
  TextColumn get source => text()();
  IntColumn get addedAtMs => integer()();

  // SG:ACC-11 SG:STA-07 — contact nickname and private note stay in SQLCipher.
  TextColumn get nickname => text().nullable()();
  TextColumn get privateNote => text().nullable()();
  IntColumn get notesUpdatedAtMs => integer().withDefault(const Constant(0))();

  // SG:MSG-06 — per-contact receipt defaults (PRV-11).
  BoolColumn get showDelivered => boolean().nullable()();
  BoolColumn get showRead => boolean().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {username};
}

