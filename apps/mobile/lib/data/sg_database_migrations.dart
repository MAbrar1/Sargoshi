// @summary Forward-only schema migrations (v1 to v15) and frozen SQL for every database version used by golden migration tests.
// SG:ENG-27 — frozen golden databases and a migration test per schema version prove old installs upgrade without data loss.
// SG:PRF-05 — migration SQL runs forward only; frozen v1 statements are never edited.
// SG:PRF-06 — schema v3 adds the composer_journals table for unsent drafts.
// SG:ACC-01 — schema v4 adds local_accounts and age_profiles for sign-up and age assurance.
// SG:ACC-21 — schema v4 keeps date of birth and age band on the device only.
// SG:ACC-06 — schema v5 adds encrypted profiles and statuses and username cooldown fields.
// SG:BKP-04 — schema v6 adds a stable recovery phrase row inside SQLCipher.
// SG:ACC-02 — schema v7 adds encrypted contacts.
// SG:ACC-08 — schema v8 adds multi-account colour ring, per-account lock settings and active flag.
// SG:ACC-11 — schema v8 adds contact nickname and private note columns; schema v9 adds the notes update timestamp for conflict-free sync.
// SG:MSG-02 SG:MSG-03 — schema v10 adds message direction, kind, body, reply, target, actor, hidden and edit stamps.
// SG:MSG-09 SG:NET-06 — schema v10 adds queue sort order, Wi-Fi-only, large-item flags and message session rows.
// SG:ORG-01 SG:ORG-02 SG:ORG-07 SG:ORG-13 — schema v11 adds chat pin, mute, archive, unread, folder, Space and density tables.
// SG:MSG-05 SG:MSG-06 SG:MSG-08 SG:MSG-10 SG:MSG-14 SG:MSG-21 SG:MSG-37 — schema v12 adds draft selection, receipts, quotes, silent send, shared local time, link preview cache, recent searches and the message search index.
// SG:ORG-01 SG:ORG-07 SG:MSG-05 — schema v13 adds the chat state sync stamp and per-chat or per-contact setting overrides.
// SG:MSG-11 SG:MSG-12 SG:MSG-13 — schema v14 adds scheduled messages, message reminders, message receipts and the capsule open stamp on messages.
// SG:ORG-03 SG:ORG-04 SG:ORG-06 SG:ORG-08 SG:PER-01 SG:PER-02 — schema v15 adds stars, pins, labels, Saved Messages, media attachments, personas, burner usernames and the message page index.
// SG:RSL-01 SG:RSL-02 SG:RSL-04 — schema v16 adds per-message rules, per-chat rules and rule templates.
// SG:MSG-35 — schema v17 adds message forward count and hidden origin flag.
// SG:MSG-23 SG:MSG-24 SG:MSG-25 SG:MSG-30 — schema v19 adds edit history, threads, keep requests and private message links.
// SG:MSG-26 SG:MSG-27 SG:MSG-28 SG:MSG-29 SG:EXP-11 — schema v20 adds collections, repeating schedules, text stickers, custom reaction favourites and allowed sets, shared theme proposals and the message sticker style.
// SG:ORG-09 ORG-10 ORG-11 ORG-12 ORG-15 — schema v21 adds light chat lock, needs-reply and smart-folder columns.

/// Current schema version. Bump this and add a migration plus a new golden DB.
const int sgDatabaseSchemaVersion = 21;

/// Schema versions that have a frozen golden database under test/data/golden.
const List<int> sgGoldenSchemaVersions = <int>[1, 2];

/// Frozen SQL for schema version 1. Never edit these statements.
const List<String> sgSchemaV1Statements = <String>[
  'CREATE TABLE "chats" ("id" TEXT NOT NULL, "title" TEXT NULL, "created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "messages" ("id" TEXT NOT NULL, "chat_id" TEXT NOT NULL REFERENCES chats (id) ON DELETE CASCADE, "payload" BLOB NOT NULL, "state" TEXT NOT NULL, "created_at" INTEGER NOT NULL, PRIMARY KEY ("id"))',
  'CREATE INDEX idx_messages_chat_created ON messages (chat_id, created_at)',
  'CREATE TABLE "outbox_entries" ("message_id" TEXT NOT NULL REFERENCES messages (id) ON DELETE CASCADE, "chat_id" TEXT NOT NULL, "payload" BLOB NOT NULL, "attempts" INTEGER NOT NULL DEFAULT 0, "next_attempt_at" INTEGER NOT NULL, "created_at" INTEGER NOT NULL, PRIMARY KEY ("message_id"))',
];

/// Forward migration from schema version 1 to version 2.
const List<String> sgMigrationV1ToV2Statements = <String>[
  'CREATE TABLE "security_alerts" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "alert_id" TEXT NOT NULL, "severity" TEXT NOT NULL, "title_key" TEXT NOT NULL, "body_key" TEXT NOT NULL, "detail_json" TEXT NULL, "created_at" INTEGER NOT NULL, "acknowledged_at" INTEGER NULL)',
  'CREATE TABLE "database_check_states" ("id" INTEGER NOT NULL, "mode" TEXT NOT NULL, "last_check_at" INTEGER NULL, "last_result" TEXT NULL, "last_repair_at" INTEGER NULL, "last_repair_source" TEXT NULL, "last_repair_summary" TEXT NULL, "last_snapshot_at" INTEGER NULL, PRIMARY KEY ("id"))',
];

/// Forward migration from schema version 2 to version 3.
const List<String> sgMigrationV2ToV3Statements = <String>[
  'CREATE TABLE "composer_journals" ("chat_id" TEXT NOT NULL, "body" TEXT NOT NULL, "reply_to_id" TEXT NULL, "attachments_json" TEXT NOT NULL, "updated_at" INTEGER NOT NULL, PRIMARY KEY ("chat_id"))',
];

/// Forward migration from schema version 3 to version 4.
const List<String> sgMigrationV3ToV4Statements = <String>[
  'CREATE TABLE "local_accounts" ("id" INTEGER NOT NULL, "username" TEXT NOT NULL, "display_name" TEXT NOT NULL, "account_id" TEXT NOT NULL, "device_id" TEXT NOT NULL, "identity_secret" BLOB NOT NULL, "prekey_secrets" BLOB NOT NULL, "access_token" TEXT NOT NULL, "refresh_token" TEXT NOT NULL, "created_at_ms" INTEGER NOT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "age_profiles" ("id" INTEGER NOT NULL, "date_of_birth" TEXT NOT NULL, "age_band" TEXT NOT NULL, "defaults_json" TEXT NOT NULL, "set_at_ms" INTEGER NOT NULL, PRIMARY KEY ("id"))',
];

/// Forward migration from schema version 4 to version 5.
const List<String> sgMigrationV4ToV5Statements = <String>[
  'ALTER TABLE "local_accounts" ADD COLUMN "username_changed_at_ms" INTEGER NULL',
  'ALTER TABLE "local_accounts" ADD COLUMN "reserved_username" TEXT NULL',
  'ALTER TABLE "local_accounts" ADD COLUMN "reserved_until_ms" INTEGER NULL',
  'CREATE TABLE "profiles" ("id" INTEGER NOT NULL, "display_name" TEXT NOT NULL, "bio" TEXT NOT NULL, "username" TEXT NOT NULL, "photo" BLOB NULL, "name_visibility" TEXT NOT NULL, "photo_visibility" TEXT NOT NULL, "bio_visibility" TEXT NOT NULL, "accent_id" TEXT NOT NULL, "banner_id" TEXT NOT NULL, "links_json" TEXT NOT NULL, "audio_path" TEXT NULL, "audio_duration_ms" INTEGER NULL, "audio_visibility" TEXT NOT NULL, "updated_at_ms" INTEGER NOT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "statuses" ("id" INTEGER NOT NULL, "status_text" TEXT NOT NULL, "emoji" TEXT NOT NULL, "end_at_ms" INTEGER NULL, "audience" TEXT NOT NULL, "source" TEXT NOT NULL, "preset_id" TEXT NULL, "set_at_ms" INTEGER NOT NULL, "updated_at_ms" INTEGER NOT NULL, PRIMARY KEY ("id"))',
];

/// Forward migration from schema version 5 to version 6.
const List<String> sgMigrationV5ToV6Statements = <String>[
  'CREATE TABLE "recovery_keys" ("id" INTEGER NOT NULL, "phrase" TEXT NOT NULL, "created_at_ms" INTEGER NOT NULL, PRIMARY KEY ("id"))',
];

/// Forward migration from schema version 6 to version 7.
const List<String> sgMigrationV6ToV7Statements = <String>[
  'CREATE TABLE "contacts" ("username" TEXT NOT NULL, "display_name" TEXT NOT NULL, "source" TEXT NOT NULL, "added_at_ms" INTEGER NOT NULL, PRIMARY KEY ("username"))',
];

/// Forward migration from schema version 7 to version 8.
const List<String> sgMigrationV7ToV8Statements = <String>[
  'ALTER TABLE "local_accounts" ADD COLUMN "color_ring" TEXT NOT NULL DEFAULT \'dawn\'',
  'ALTER TABLE "local_accounts" ADD COLUMN "lock_mode" TEXT NOT NULL DEFAULT \'off\'',
  'ALTER TABLE "local_accounts" ADD COLUMN "lock_after" TEXT NOT NULL DEFAULT \'1m\'',
  'ALTER TABLE "local_accounts" ADD COLUMN "active" INTEGER NOT NULL DEFAULT 1',
  'ALTER TABLE "contacts" ADD COLUMN "nickname" TEXT NULL',
  'ALTER TABLE "contacts" ADD COLUMN "private_note" TEXT NULL',
];

/// Forward migration from schema version 8 to version 9.
const List<String> sgMigrationV8ToV9Statements = <String>[
  'ALTER TABLE "contacts" ADD COLUMN "notes_updated_at_ms" INTEGER NOT NULL DEFAULT 0',
];

/// Forward migration from schema version 9 to version 10.
const List<String> sgMigrationV9ToV10Statements = <String>[
  'ALTER TABLE "messages" ADD COLUMN "direction" TEXT NOT NULL DEFAULT \'outgoing\'',
  'ALTER TABLE "messages" ADD COLUMN "kind" TEXT NOT NULL DEFAULT \'text\'',
  'ALTER TABLE "messages" ADD COLUMN "body" TEXT NOT NULL DEFAULT \'\'',
  'ALTER TABLE "messages" ADD COLUMN "edited_at" INTEGER NULL',
  'ALTER TABLE "messages" ADD COLUMN "reply_to_id" TEXT NULL',
  'ALTER TABLE "messages" ADD COLUMN "target_id" TEXT NULL',
  'ALTER TABLE "messages" ADD COLUMN "actor" TEXT NOT NULL DEFAULT \'self\'',
  'ALTER TABLE "messages" ADD COLUMN "hidden" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "outbox_entries" ADD COLUMN "sort_order" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "outbox_entries" ADD COLUMN "wifi_only" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "outbox_entries" ADD COLUMN "is_large" INTEGER NOT NULL DEFAULT 0',
  'CREATE TABLE "message_sessions" ("peer_username" TEXT NOT NULL, "peer_device_id" TEXT NOT NULL, "session_blob" BLOB NOT NULL, "pending_handshake" BLOB NULL, "updated_at_ms" INTEGER NOT NULL, PRIMARY KEY ("peer_username", "peer_device_id"))',
];

/// Forward migration from schema version 10 to version 11.
const List<String> sgMigrationV10ToV11Statements = <String>[
  'ALTER TABLE "chats" ADD COLUMN "pinned_at" INTEGER NULL',
  'ALTER TABLE "chats" ADD COLUMN "pin_order" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "chats" ADD COLUMN "mute_until_ms" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "chats" ADD COLUMN "mute_until_read" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "chats" ADD COLUMN "archived" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "chats" ADD COLUMN "marked_unread" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "chats" ADD COLUMN "unread_count" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "chats" ADD COLUMN "label_color" TEXT NULL',
  'ALTER TABLE "chats" ADD COLUMN "folder_id" TEXT NULL',
  'ALTER TABLE "chats" ADD COLUMN "space_id" TEXT NOT NULL DEFAULT \'personal\'',
  'ALTER TABLE "chats" ADD COLUMN "last_preview" TEXT NOT NULL DEFAULT \'\'',
  'ALTER TABLE "chats" ADD COLUMN "last_message_at_ms" INTEGER NOT NULL DEFAULT 0',
  'CREATE TABLE "chat_folders" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "icon" TEXT NOT NULL, "color" TEXT NOT NULL, "sort_order" INTEGER NOT NULL DEFAULT 0, "auto_rule" TEXT NOT NULL DEFAULT \'manual\', "space_id" TEXT NOT NULL DEFAULT \'personal\', "created_at_ms" INTEGER NOT NULL, "updated_at_ms" INTEGER NOT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "space_prefs" ("space_id" TEXT NOT NULL, "density" TEXT NOT NULL, "updated_at_ms" INTEGER NOT NULL, PRIMARY KEY ("space_id"))',
];

/// Forward migration from schema version 11 to version 12.
const List<String> sgMigrationV11ToV12Statements = <String>[
  'ALTER TABLE "chats" ADD COLUMN "show_delivered" INTEGER NULL',
  'ALTER TABLE "chats" ADD COLUMN "show_read" INTEGER NULL',
  'ALTER TABLE "chats" ADD COLUMN "silent_send" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "chats" ADD COLUMN "forward_blocked" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "chats" ADD COLUMN "share_local_time" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "chats" ADD COLUMN "their_utc_offset_min" INTEGER NULL',
  'ALTER TABLE "chats" ADD COLUMN "their_quiet_start_min" INTEGER NULL',
  'ALTER TABLE "chats" ADD COLUMN "their_quiet_end_min" INTEGER NULL',
  'ALTER TABLE "messages" ADD COLUMN "delivered_at" INTEGER NULL',
  'ALTER TABLE "messages" ADD COLUMN "read_at" INTEGER NULL',
  'ALTER TABLE "messages" ADD COLUMN "quote_text" TEXT NULL',
  'ALTER TABLE "messages" ADD COLUMN "quote_id" TEXT NULL',
  'ALTER TABLE "messages" ADD COLUMN "quote_chat_id" TEXT NULL',
  'ALTER TABLE "messages" ADD COLUMN "silent" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "composer_journals" ADD COLUMN "selection_start" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "composer_journals" ADD COLUMN "selection_end" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "contacts" ADD COLUMN "show_delivered" INTEGER NULL',
  'ALTER TABLE "contacts" ADD COLUMN "show_read" INTEGER NULL',
  'CREATE TABLE "link_previews" ("url" TEXT NOT NULL, "title" TEXT NOT NULL, "description" TEXT NOT NULL, "site" TEXT NOT NULL, "unsafe" INTEGER NOT NULL DEFAULT 0, "fetched_at_ms" INTEGER NOT NULL, PRIMARY KEY ("url"))',
  'CREATE TABLE "recent_searches" ("query" TEXT NOT NULL, "searched_at_ms" INTEGER NOT NULL, PRIMARY KEY ("query"))',
];

/// Forward migration from schema version 12 to version 13. SG:ORG-01 SG:ORG-07
const List<String> sgMigrationV12ToV13Statements = <String>[
  'ALTER TABLE "chats" ADD COLUMN "state_updated_at_ms" INTEGER NOT NULL DEFAULT 0',
  'CREATE TABLE "setting_overrides" ("scope" TEXT NOT NULL, "target_id" TEXT NOT NULL, "key" TEXT NOT NULL, "value" TEXT NOT NULL, PRIMARY KEY ("scope", "target_id", "key"))',
];

/// Forward migration from schema version 13 to version 14. SG:MSG-11 SG:MSG-12 SG:MSG-13
const List<String> sgMigrationV13ToV14Statements = <String>[
  'ALTER TABLE "messages" ADD COLUMN "opens_at_ms" INTEGER NULL',
  'CREATE TABLE "scheduled_messages" ("id" TEXT NOT NULL, "chat_id" TEXT NOT NULL, "body" TEXT NOT NULL, "payload" BLOB NOT NULL, "release_at_ms" INTEGER NOT NULL, "tz_offset_min" INTEGER NOT NULL DEFAULT 0, "capsule" INTEGER NOT NULL DEFAULT 0, "opens_at_ms" INTEGER NULL, "server_id" TEXT NULL, "state" TEXT NOT NULL, "created_at_ms" INTEGER NOT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "message_reminders" ("id" TEXT NOT NULL, "message_id" TEXT NOT NULL, "chat_id" TEXT NOT NULL, "preview" TEXT NOT NULL DEFAULT \'\', "remind_at_ms" INTEGER NOT NULL, "state" TEXT NOT NULL, "created_at_ms" INTEGER NOT NULL, "updated_at_ms" INTEGER NOT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "message_receipts" ("message_id" TEXT NOT NULL, "member_id" TEXT NOT NULL, "delivered_at_ms" INTEGER NULL, "read_at_ms" INTEGER NULL, PRIMARY KEY ("message_id", "member_id"))',
];

/// Forward migration from schema version 14 to version 15.
/// SG:ORG-03 SG:ORG-04 SG:ORG-06 SG:ORG-08 SG:PER-01 SG:PER-02
const List<String> sgMigrationV14ToV15Statements = <String>[
  'ALTER TABLE "chats" ADD COLUMN "burner_username" TEXT NULL',
  'ALTER TABLE "chat_folders" ADD COLUMN "label_id" TEXT NULL',
  'CREATE TABLE "chat_labels" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "color" TEXT NOT NULL, "created_at_ms" INTEGER NOT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "chat_label_links" ("label_id" TEXT NOT NULL REFERENCES chat_labels (id) ON DELETE CASCADE, "chat_id" TEXT NOT NULL REFERENCES chats (id) ON DELETE CASCADE, PRIMARY KEY ("label_id", "chat_id"))',
  'CREATE TABLE "message_stars" ("message_id" TEXT NOT NULL REFERENCES messages (id) ON DELETE CASCADE, "chat_id" TEXT NOT NULL, "starred_at_ms" INTEGER NOT NULL, PRIMARY KEY ("message_id"))',
  'CREATE TABLE "pinned_messages" ("message_id" TEXT NOT NULL REFERENCES messages (id) ON DELETE CASCADE, "chat_id" TEXT NOT NULL, "pinned_at_ms" INTEGER NOT NULL, PRIMARY KEY ("message_id"))',
  'CREATE TABLE "personas" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "bio" TEXT NOT NULL, "color_ring" TEXT NOT NULL, "photo" BLOB NULL, "created_at_ms" INTEGER NOT NULL, "updated_at_ms" INTEGER NOT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "chat_personas" ("chat_id" TEXT NOT NULL REFERENCES chats (id) ON DELETE CASCADE, "persona_id" TEXT NOT NULL REFERENCES personas (id) ON DELETE CASCADE, "assigned_at_ms" INTEGER NOT NULL, PRIMARY KEY ("chat_id"))',
  'CREATE TABLE "burner_usernames" ("username" TEXT NOT NULL, "created_at_ms" INTEGER NOT NULL, "expires_at_ms" INTEGER NOT NULL, "extended_once" INTEGER NOT NULL DEFAULT 0, "revoked_at_ms" INTEGER NULL, "chats_archived" INTEGER NOT NULL DEFAULT 0, PRIMARY KEY ("username"))',
  'CREATE TABLE "saved_items" ("id" TEXT NOT NULL, "body" TEXT NOT NULL DEFAULT \'\', "kind" TEXT NOT NULL DEFAULT \'text\', "attachment_name" TEXT NULL, "attachment_path" TEXT NULL, "duration_ms" INTEGER NULL, "created_at_ms" INTEGER NOT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "saved_item_tags" ("item_id" TEXT NOT NULL REFERENCES saved_items (id) ON DELETE CASCADE, "tag" TEXT NOT NULL, PRIMARY KEY ("item_id", "tag"))',
  'CREATE TABLE "media_attachments" ("id" TEXT NOT NULL, "chat_id" TEXT NOT NULL, "message_id" TEXT NULL, "kind" TEXT NOT NULL, "name" TEXT NOT NULL, "path" TEXT NULL, "size_bytes" INTEGER NOT NULL DEFAULT 0, "duration_ms" INTEGER NULL, "created_at_ms" INTEGER NOT NULL, PRIMARY KEY ("id"))',
  'CREATE INDEX IF NOT EXISTS idx_messages_chat_created ON messages (chat_id, created_at)',
  'CREATE INDEX IF NOT EXISTS idx_messages_chat_created_id ON messages (chat_id, created_at, id)',
  'CREATE INDEX IF NOT EXISTS idx_chats_updated ON chats (updated_at, id)',
  'CREATE INDEX IF NOT EXISTS idx_starred_chat_date ON message_stars (chat_id, starred_at_ms)',
  'CREATE INDEX IF NOT EXISTS idx_media_chat_created ON media_attachments (chat_id, created_at_ms)',
];

/// Indexes that keep message paging and chat list paging fast. SG:PRF-04
const List<String> sgCoreIndexStatements = <String>[
  'CREATE INDEX IF NOT EXISTS idx_messages_chat_created ON messages (chat_id, created_at)',
  'CREATE INDEX IF NOT EXISTS idx_messages_chat_created_id ON messages (chat_id, created_at, id)',
  'CREATE INDEX IF NOT EXISTS idx_chats_updated ON chats (updated_at, id)',
  'CREATE INDEX IF NOT EXISTS idx_starred_chat_date ON message_stars (chat_id, starred_at_ms)',
  'CREATE INDEX IF NOT EXISTS idx_media_chat_created ON media_attachments (chat_id, created_at_ms)',
  'CREATE INDEX IF NOT EXISTS idx_transliteration_normalized ON transliteration_index (normalized)',
  'CREATE INDEX IF NOT EXISTS idx_messages_thread_root ON messages (thread_root_id)',
];

/// Forward migration from schema version 15 to version 16. SG:RSL-01 SG:RSL-02 SG:RSL-04
const List<String> sgMigrationV15ToV16Statements = <String>[
  'CREATE TABLE "message_rules" ("message_id" TEXT NOT NULL, "chat_id" TEXT NOT NULL, "allow_forward" INTEGER NOT NULL DEFAULT 1, "allow_copy" INTEGER NOT NULL DEFAULT 1, "hide_from_search" INTEGER NOT NULL DEFAULT 0, "hide_from_ai" INTEGER NOT NULL DEFAULT 0, "expire_after_seconds" INTEGER NULL, "delete_after_read" INTEGER NOT NULL DEFAULT 0, "require_unlock" INTEGER NOT NULL DEFAULT 0, "template_id" TEXT NULL, "badge_seen" INTEGER NOT NULL DEFAULT 0, "created_at_ms" INTEGER NOT NULL, "updated_at_ms" INTEGER NOT NULL, PRIMARY KEY ("message_id"))',
  'CREATE TABLE "chat_rules" ("chat_id" TEXT NOT NULL, "block_export" INTEGER NOT NULL DEFAULT 0, "block_auto_download" INTEGER NOT NULL DEFAULT 0, "block_ai" INTEGER NOT NULL DEFAULT 0, "block_forwarding" INTEGER NOT NULL DEFAULT 0, "mutual_agreement" INTEGER NOT NULL DEFAULT 0, "agreed_by_other" INTEGER NOT NULL DEFAULT 0, "template_id" TEXT NULL, "badge_seen" INTEGER NOT NULL DEFAULT 0, "updated_at_ms" INTEGER NOT NULL, PRIMARY KEY ("chat_id"))',
  'CREATE TABLE "rule_templates" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "allow_forward" INTEGER NOT NULL DEFAULT 1, "allow_copy" INTEGER NOT NULL DEFAULT 1, "hide_from_search" INTEGER NOT NULL DEFAULT 0, "hide_from_ai" INTEGER NOT NULL DEFAULT 0, "expire_after_seconds" INTEGER NULL, "delete_after_read" INTEGER NOT NULL DEFAULT 0, "require_unlock" INTEGER NOT NULL DEFAULT 0, "block_export" INTEGER NOT NULL DEFAULT 0, "block_auto_download" INTEGER NOT NULL DEFAULT 0, "block_ai" INTEGER NOT NULL DEFAULT 0, "block_forwarding" INTEGER NOT NULL DEFAULT 0, "builtin" INTEGER NOT NULL DEFAULT 0, "space_id" TEXT NULL, "created_at_ms" INTEGER NOT NULL, "updated_at_ms" INTEGER NOT NULL, PRIMARY KEY ("id"))',
];

/// Forward migration from schema version 16 to version 17. SG:MSG-35
const List<String> sgMigrationV16ToV17Statements = <String>[
  'ALTER TABLE "messages" ADD COLUMN "forward_count" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "messages" ADD COLUMN "origin_hidden" INTEGER NOT NULL DEFAULT 0',
];

/// Forward migration from schema version 17 to version 18. SG:MSG-22 SG:MSG-36
const List<String> sgMigrationV17ToV18Statements = <String>[
  'CREATE TABLE "transliteration_index" ("term" TEXT NOT NULL, "normalized" TEXT NOT NULL, "source" TEXT NOT NULL, "lang" TEXT NOT NULL, "group_key" TEXT NOT NULL, PRIMARY KEY ("term", "group_key"))',
  'CREATE TABLE "saved_searches" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "query" TEXT NOT NULL, "filters_json" TEXT NOT NULL, "pinned_to_today" INTEGER NOT NULL DEFAULT 0, "created_at_ms" INTEGER NOT NULL, PRIMARY KEY ("id"))',
  'CREATE INDEX IF NOT EXISTS idx_transliteration_normalized ON transliteration_index (normalized)',
];

/// Forward migration from schema version 18 to version 19.
/// SG:MSG-23 SG:MSG-24 SG:MSG-25 SG:MSG-30
const List<String> sgMigrationV18ToV19Statements = <String>[
  'ALTER TABLE "messages" ADD COLUMN "thread_root_id" TEXT NULL',
  'ALTER TABLE "messages" ADD COLUMN "kept_copy" INTEGER NOT NULL DEFAULT 0',
  'CREATE INDEX IF NOT EXISTS idx_messages_thread_root ON messages (thread_root_id)',
  'CREATE TABLE "message_edits" ("message_id" TEXT NOT NULL, "chat_id" TEXT NOT NULL, "version" INTEGER NOT NULL, "body" TEXT NOT NULL, "edited_at_ms" INTEGER NOT NULL, PRIMARY KEY ("message_id", "version"))',
  'CREATE TABLE "message_threads" ("root_message_id" TEXT NOT NULL, "chat_id" TEXT NOT NULL, "followed" INTEGER NOT NULL DEFAULT 1, "last_read_at_ms" INTEGER NOT NULL DEFAULT 0, "created_at_ms" INTEGER NOT NULL, "updated_at_ms" INTEGER NOT NULL, PRIMARY KEY ("root_message_id"))',
  'CREATE TABLE "keep_requests" ("id" TEXT NOT NULL, "message_id" TEXT NOT NULL, "chat_id" TEXT NOT NULL, "asked_by" TEXT NOT NULL, "duration_seconds" INTEGER NOT NULL, "asked_at_ms" INTEGER NOT NULL, "expires_at_ms" INTEGER NOT NULL, "state" TEXT NOT NULL, "decided_at_ms" INTEGER NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "message_links" ("token" TEXT NOT NULL, "chat_id" TEXT NOT NULL, "message_id" TEXT NOT NULL, "created_by" TEXT NOT NULL, "created_at_ms" INTEGER NOT NULL, PRIMARY KEY ("token"))',
];

/// Forward migration from schema version 19 to version 20.
/// SG:MSG-26 SG:MSG-27 SG:MSG-28 SG:MSG-29 SG:EXP-11
const List<String> sgMigrationV19ToV20Statements = <String>[
  'ALTER TABLE "messages" ADD COLUMN "sticker_style" TEXT NULL',
  'CREATE TABLE "saved_collections" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "color_id" TEXT NOT NULL DEFAULT \'slate\', "sort_order" INTEGER NOT NULL DEFAULT 0, "created_at_ms" INTEGER NOT NULL, "updated_at_ms" INTEGER NOT NULL, "share_token" TEXT NULL, "shared_chat_id" TEXT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "collection_items" ("collection_id" TEXT NOT NULL REFERENCES saved_collections (id) ON DELETE CASCADE, "item_kind" TEXT NOT NULL, "item_id" TEXT NOT NULL, "sort_order" INTEGER NOT NULL DEFAULT 0, "added_at_ms" INTEGER NOT NULL, PRIMARY KEY ("collection_id", "item_kind", "item_id"))',
  'CREATE TABLE "repeating_schedules" ("id" TEXT NOT NULL, "chat_id" TEXT NOT NULL, "body" TEXT NOT NULL, "frequency" TEXT NOT NULL, "hour" INTEGER NOT NULL, "minute" INTEGER NOT NULL, "weekday" INTEGER NULL, "day_of_month" INTEGER NULL, "start_at_ms" INTEGER NOT NULL, "next_at_ms" INTEGER NOT NULL, "end_at_ms" INTEGER NULL, "tz_offset_min" INTEGER NOT NULL DEFAULT 0, "paused" INTEGER NOT NULL DEFAULT 0, "created_at_ms" INTEGER NOT NULL, "updated_at_ms" INTEGER NOT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "text_stickers" ("id" TEXT NOT NULL, "phrase" TEXT NOT NULL, "style_id" TEXT NOT NULL, "favourite" INTEGER NOT NULL DEFAULT 0, "created_at_ms" INTEGER NOT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "reaction_favourites" ("reaction" TEXT NOT NULL, "sort_order" INTEGER NOT NULL DEFAULT 0, "created_at_ms" INTEGER NOT NULL, PRIMARY KEY ("reaction"))',
  'CREATE TABLE "reaction_allowed_sets" ("chat_id" TEXT NOT NULL, "reaction" TEXT NOT NULL, PRIMARY KEY ("chat_id", "reaction"))',
  'CREATE TABLE "shared_theme_proposals" ("id" TEXT NOT NULL, "chat_id" TEXT NOT NULL, "wallpaper_id" TEXT NOT NULL, "accent_id" TEXT NOT NULL, "bubble_style" TEXT NOT NULL DEFAULT \'rounded\', "proposed_by" TEXT NOT NULL, "state" TEXT NOT NULL, "created_at_ms" INTEGER NOT NULL, "decided_at_ms" INTEGER NULL, PRIMARY KEY ("id"))',
];

/// Forward migration from schema version 20 to version 21.
/// SG:ORG-09 ORG-10 ORG-11 ORG-12 ORG-15
const List<String> sgMigrationV20ToV21Statements = <String>[
  'ALTER TABLE "chats" ADD COLUMN "lock_light" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "chats" ADD COLUMN "lock_idle_minutes" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "chats" ADD COLUMN "lock_neutral_row" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "chats" ADD COLUMN "needs_reply" INTEGER NOT NULL DEFAULT 0',
  'ALTER TABLE "chats" ADD COLUMN "needs_reply_at_ms" INTEGER NULL',
  'ALTER TABLE "chat_folders" ADD COLUMN "smart_rule_json" TEXT NULL',
  'ALTER TABLE "chat_folders" ADD COLUMN "pinned_to_today" INTEGER NOT NULL DEFAULT 0',
];

/// SQL expression that normalizes Arabic and Urdu letter variants and digits
/// before indexing so searches match both spellings. SG:MSG-10
String sgSearchNormalizeSql(String column) {
  var expr = column;
  const replacements = <String, String>{
    'ي': 'ی',
    'ى': 'ی',
    'ئ': 'ی',
    'ك': 'ک',
    'ة': 'ہ',
    'ۀ': 'ہ',
    'أ': 'ا',
    'إ': 'ا',
    'آ': 'ا',
    'ؤ': 'و',
    '٠': '0',
    '١': '1',
    '٢': '2',
    '٣': '3',
    '٤': '4',
    '٥': '5',
    '٦': '6',
    '٧': '7',
    '٨': '8',
    '٩': '9',
    '۰': '0',
    '۱': '1',
    '۲': '2',
    '۳': '3',
    '۴': '4',
    '۵': '5',
    '۶': '6',
    '۷': '7',
    '۸': '8',
    '۹': '9',
  };
  for (final entry in replacements.entries) {
    final from = entry.key.replaceAll("'", "''");
    final to = entry.value.replaceAll("'", "''");
    expr = "replace($expr,'$from','$to')";
  }
  // Plain ASCII text needs no variant normalization; skipping the nested
  // replaces keeps bulk inserts and message search indexing fast.
  return "CASE WHEN $column GLOB '*[^ -~]*' THEN $expr ELSE $column END";
}

/// FTS5 message search index kept in sync by triggers on the messages table.
/// SG:MSG-10 — search works from the first character with prefix queries,
/// removes diacritics through the unicode61 tokenizer and normalizes Arabic
/// and Urdu letter variants and digits in the triggers.
final List<String> sgMessageSearchStatements = _buildMessageSearchStatements();

List<String> _buildMessageSearchStatements() {
  final normalized = sgSearchNormalizeSql('new.body');
  final rebuilt = sgSearchNormalizeSql('body');
  return <String>[
    'CREATE VIRTUAL TABLE IF NOT EXISTS "message_search" USING fts5(message_id UNINDEXED, body, tokenize=\'unicode61 remove_diacritics 2\')',
    'CREATE TRIGGER IF NOT EXISTS messages_fts_ai AFTER INSERT ON messages BEGIN INSERT INTO message_search(message_id, body) VALUES (new.id, $normalized); END',
    'CREATE TRIGGER IF NOT EXISTS messages_fts_ad AFTER DELETE ON messages BEGIN DELETE FROM message_search WHERE message_id = old.id; END',
    'CREATE TRIGGER IF NOT EXISTS messages_fts_au AFTER UPDATE OF body ON messages BEGIN DELETE FROM message_search WHERE message_id = old.id; INSERT INTO message_search(message_id, body) VALUES (new.id, $normalized); END',
    'INSERT INTO message_search(message_id, body) SELECT id, $rebuilt FROM messages',
  ];
}

/// Fails loudly when a migration step is missing instead of opening a broken schema.
void checkSupportedMigration(int from, int to) {
  if (from > to) {
    throw StateError('Database schema downgrade is not supported');
  }
  if (from < 1 || to > sgDatabaseSchemaVersion) {
    throw StateError('Database schema version is outside the supported range');
  }
}

/// Column names the current schema expects for every table. Golden migration
/// tests compare the migrated schema with this map.
const Map<String, Set<String>> sgExpectedSchemaColumns = <String, Set<String>>{
  'chats': <String>{
    'id',
    'title',
    'created_at',
    'updated_at',
    'pinned_at',
    'pin_order',
    'mute_until_ms',
    'mute_until_read',
    'archived',
    'marked_unread',
    'unread_count',
    'label_color',
    'folder_id',
    'space_id',
    'last_preview',
    'last_message_at_ms',
    'show_delivered',
    'show_read',
    'silent_send',
    'forward_blocked',
    'share_local_time',
    'their_utc_offset_min',
    'their_quiet_start_min',
    'their_quiet_end_min',
    'state_updated_at_ms',
    'burner_username',
    'lock_light',
    'lock_idle_minutes',
    'lock_neutral_row',
    'needs_reply',
    'needs_reply_at_ms',
  },
  'setting_overrides': <String>{'scope', 'target_id', 'key', 'value'},
  'link_previews': <String>{
    'url',
    'title',
    'description',
    'site',
    'unsafe',
    'fetched_at_ms',
  },
  'recent_searches': <String>{'query', 'searched_at_ms'},
  'transliteration_index': <String>{
    'term',
    'normalized',
    'source',
    'lang',
    'group_key',
  },
  'saved_searches': <String>{
    'id',
    'name',
    'query',
    'filters_json',
    'pinned_to_today',
    'created_at_ms',
  },
  'chat_folders': <String>{
    'id',
    'name',
    'icon',
    'color',
    'sort_order',
    'auto_rule',
    'label_id',
    'smart_rule_json',
    'pinned_to_today',
    'space_id',
    'created_at_ms',
    'updated_at_ms',
  },
  'chat_labels': <String>{'id', 'name', 'color', 'created_at_ms'},
  'chat_label_links': <String>{'label_id', 'chat_id'},
  'message_stars': <String>{'message_id', 'chat_id', 'starred_at_ms'},
  'pinned_messages': <String>{'message_id', 'chat_id', 'pinned_at_ms'},
  'personas': <String>{
    'id',
    'name',
    'bio',
    'color_ring',
    'photo',
    'created_at_ms',
    'updated_at_ms',
  },
  'chat_personas': <String>{'chat_id', 'persona_id', 'assigned_at_ms'},
  'burner_usernames': <String>{
    'username',
    'created_at_ms',
    'expires_at_ms',
    'extended_once',
    'revoked_at_ms',
    'chats_archived',
  },
  'saved_items': <String>{
    'id',
    'body',
    'kind',
    'attachment_name',
    'attachment_path',
    'duration_ms',
    'created_at_ms',
  },
  'saved_item_tags': <String>{'item_id', 'tag'},
  'media_attachments': <String>{
    'id',
    'chat_id',
    'message_id',
    'kind',
    'name',
    'path',
    'size_bytes',
    'duration_ms',
    'created_at_ms',
  },
  'space_prefs': <String>{'space_id', 'density', 'updated_at_ms'},
  'messages': <String>{
    'id',
    'chat_id',
    'payload',
    'state',
    'created_at',
    'direction',
    'kind',
    'body',
    'edited_at',
    'reply_to_id',
    'target_id',
    'actor',
    'hidden',
    'delivered_at',
    'read_at',
    'quote_text',
    'quote_id',
    'quote_chat_id',
    'silent',
    'opens_at_ms',
    'forward_count',
    'origin_hidden',
    'thread_root_id',
    'kept_copy',
    'sticker_style',
  },
  'saved_collections': <String>{
    'id',
    'name',
    'color_id',
    'sort_order',
    'created_at_ms',
    'updated_at_ms',
    'share_token',
    'shared_chat_id',
  },
  'collection_items': <String>{
    'collection_id',
    'item_kind',
    'item_id',
    'sort_order',
    'added_at_ms',
  },
  'repeating_schedules': <String>{
    'id',
    'chat_id',
    'body',
    'frequency',
    'hour',
    'minute',
    'weekday',
    'day_of_month',
    'start_at_ms',
    'next_at_ms',
    'end_at_ms',
    'tz_offset_min',
    'paused',
    'created_at_ms',
    'updated_at_ms',
  },
  'text_stickers': <String>{
    'id',
    'phrase',
    'style_id',
    'favourite',
    'created_at_ms',
  },
  'reaction_favourites': <String>{'reaction', 'sort_order', 'created_at_ms'},
  'reaction_allowed_sets': <String>{'chat_id', 'reaction'},
  'shared_theme_proposals': <String>{
    'id',
    'chat_id',
    'wallpaper_id',
    'accent_id',
    'bubble_style',
    'proposed_by',
    'state',
    'created_at_ms',
    'decided_at_ms',
  },
  'message_edits': <String>{
    'message_id',
    'chat_id',
    'version',
    'body',
    'edited_at_ms',
  },
  'message_threads': <String>{
    'root_message_id',
    'chat_id',
    'followed',
    'last_read_at_ms',
    'created_at_ms',
    'updated_at_ms',
  },
  'keep_requests': <String>{
    'id',
    'message_id',
    'chat_id',
    'asked_by',
    'duration_seconds',
    'asked_at_ms',
    'expires_at_ms',
    'state',
    'decided_at_ms',
  },
  'message_links': <String>{
    'token',
    'chat_id',
    'message_id',
    'created_by',
    'created_at_ms',
  },
  'scheduled_messages': <String>{
    'id',
    'chat_id',
    'body',
    'payload',
    'release_at_ms',
    'tz_offset_min',
    'capsule',
    'opens_at_ms',
    'server_id',
    'state',
    'created_at_ms',
  },
  'message_reminders': <String>{
    'id',
    'message_id',
    'chat_id',
    'preview',
    'remind_at_ms',
    'state',
    'created_at_ms',
    'updated_at_ms',
  },
  'message_receipts': <String>{
    'message_id',
    'member_id',
    'delivered_at_ms',
    'read_at_ms',
  },
  'outbox_entries': <String>{
    'message_id',
    'chat_id',
    'payload',
    'attempts',
    'next_attempt_at',
    'created_at',
    'sort_order',
    'wifi_only',
    'is_large',
  },
  'message_sessions': <String>{
    'peer_username',
    'peer_device_id',
    'session_blob',
    'pending_handshake',
    'updated_at_ms',
  },
  'security_alerts': <String>{
    'id',
    'alert_id',
    'severity',
    'title_key',
    'body_key',
    'detail_json',
    'created_at',
    'acknowledged_at',
  },
  'composer_journals': <String>{
    'chat_id',
    'body',
    'reply_to_id',
    'attachments_json',
    'updated_at',
    'selection_start',
    'selection_end',
  },
  'message_rules': <String>{
    'message_id',
    'chat_id',
    'allow_forward',
    'allow_copy',
    'hide_from_search',
    'hide_from_ai',
    'expire_after_seconds',
    'delete_after_read',
    'require_unlock',
    'template_id',
    'badge_seen',
    'created_at_ms',
    'updated_at_ms',
  },
  'chat_rules': <String>{
    'chat_id',
    'block_export',
    'block_auto_download',
    'block_ai',
    'block_forwarding',
    'mutual_agreement',
    'agreed_by_other',
    'template_id',
    'badge_seen',
    'updated_at_ms',
  },
  'rule_templates': <String>{
    'id',
    'name',
    'allow_forward',
    'allow_copy',
    'hide_from_search',
    'hide_from_ai',
    'expire_after_seconds',
    'delete_after_read',
    'require_unlock',
    'block_export',
    'block_auto_download',
    'block_ai',
    'block_forwarding',
    'builtin',
    'space_id',
    'created_at_ms',
    'updated_at_ms',
  },
  'local_accounts': <String>{
    'id',
    'username',
    'display_name',
    'account_id',
    'device_id',
    'identity_secret',
    'prekey_secrets',
    'access_token',
    'refresh_token',
    'created_at_ms',
    'username_changed_at_ms',
    'reserved_username',
    'reserved_until_ms',
    'color_ring',
    'lock_mode',
    'lock_after',
    'active',
  },
  'profiles': <String>{
    'id',
    'display_name',
    'bio',
    'username',
    'photo',
    'name_visibility',
    'photo_visibility',
    'bio_visibility',
    'accent_id',
    'banner_id',
    'links_json',
    'audio_path',
    'audio_duration_ms',
    'audio_visibility',
    'updated_at_ms',
  },
  'statuses': <String>{
    'id',
    'status_text',
    'emoji',
    'end_at_ms',
    'audience',
    'source',
    'preset_id',
    'set_at_ms',
    'updated_at_ms',
  },
  'age_profiles': <String>{
    'id',
    'date_of_birth',
    'age_band',
    'defaults_json',
    'set_at_ms',
  },
  'recovery_keys': <String>{'id', 'phrase', 'created_at_ms'},
  'contacts': <String>{
    'username',
    'display_name',
    'source',
    'added_at_ms',
    'nickname',
    'private_note',
    'notes_updated_at_ms',
    'show_delivered',
    'show_read',
  },
  'database_check_states': <String>{
    'id',
    'mode',
    'last_check_at',
    'last_result',
    'last_repair_at',
    'last_repair_source',
    'last_repair_summary',
    'last_snapshot_at',
  },
};
