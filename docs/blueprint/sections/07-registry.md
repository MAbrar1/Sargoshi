## 7. Master feature registry

452 features, each with one stable ID and listed once. ★ is Beta Core (the true minimum for the closed beta, 65 rows). ✦ was new in v4, ◆ new in v5, ❖ new in v6. **MVP** is the closed beta, **v1** is the public launch and the months after, **v2** needs a team, licences or a partner. The last column says what v6 adds to the feature: every one of the 452 rows was reviewed and strengthened, none was only renamed. The phase column of the ledger (P00 to P23) is in `ledger/status.csv`. Settings that only expose a feature are listed in Section 13, not here.

### 7.1 Accounts and identity (ACC)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| ACC-01 | ★ Sign up with phone or email and a one-time code, then choose a unique username | MVP | Code by SMS, email or in-app voice call; auto-fill from the SMS Retriever API without SMS permission; resend back-off with plain timer; works on 2G. |
| ACC-02 | ★ Add contacts by username, QR code or invite link. No mandatory contact upload | MVP | Add by tapping phones (QR on screen), Nearby handshake, or paste a link from the clipboard banner; show a safe preview card before adding. |
| ACC-03 | ★ Linked devices (start with 4) and QR sign-in for a new device | MVP | Link by QR in under 10 seconds with a progress ring; linked devices show an icon per platform and a health dot; limit raised from 4 to 6. |
| ACC-04 | Device management: last active time, rename, remote sign-out | MVP | Device rows show location class (city only if you allow), app version and last IP class; one-tap "Not me" jumps to Lockdown flow. |
| ACC-05 | ★ Delete account inside the app | MVP | Deletion wizard lists what disappears (server data, backups, Vault keys), offers export first, and a 7-day undo window before final purge. |
| ACC-06 | Profile: name, photo, short bio, per-field visibility | MVP | Profile gets live preview per audience ("see it as Contacts / Everyone"), audio name pronunciation and shareable QR card. |
| ACC-07 | Passkey sign-in | v1 | Passkey creation inside onboarding with a clear "what is this" sheet; cross-device passkey prompt; fallback always visible. |
| ACC-08 | Multi-account switch | v1 | Account switcher with per-account colour ring, separate notification channels and lock settings; switch in under 300 ms from a long-press on the avatar. |
| ACC-09 | Registration lock PIN, so nobody can re-register your number or email | v1 | Registration lock PIN with hint-free recovery, rate-limited retries, and reminder to re-enter every 14 days so it is never forgotten. |
| ACC-10 | Username change with a 30-day cooldown | v1 | Username change shows availability instantly with look-alike warnings and keeps old username reserved for 30 days for you only. |
| ACC-11 | Contact nicknames and private notes, stored only on your devices | v1 | Nicknames and notes are searchable, sync encrypted between your own devices, and can be shown in lists instead of the public name. |
| ACC-12 | ★ ✦ New-device approval: a new device needs approval from an existing device. If none is reachable, a 24-hour wait with alerts on every device | MVP | Approval sheet shows device model, approximate place class and a 4-emoji match code; approve with biometrics; countdown card for the 24-hour path. |
| ACC-13 | ✦ Sign in with the recovery key instead of a code | v1 | Recovery-key sign-in supports scanning the Recovery Kit QR and typing with word autocomplete and checksum feedback per word. |
| ACC-14 | ✦ Rotating contact link and QR that revoke the old ones | v1 | Rotating link/QR has a schedule (weekly, monthly) and a "revoke now" widget; old QR shows a friendly expired screen. |
| ACC-15 | ✦ Request a copy of the data our servers hold about you, as an encrypted file | v1 | Data request shows progress, encrypts with your recovery key, and the export is a readable archive plus a plain-language summary. |
| ACC-16 | ◆ Remote wipe: signing out a lost device from another device also queues a wipe of Sargoshi chats, keys and Vault keys on it, applied on its next connection. App lock and Vault lock protect it until then | v1 | Remote wipe confirmation requires biometrics, shows what will be erased, and returns a signed receipt when the device confirms. |
| ACC-17 | ◆ Device-link scam signals: an extra warning when a link request arrives during a call, right after a code request, or from an unusual context, with a plain reason | v1 | Scam signals use a calm amber card with the reason and a "This is not me" shortcut; rule packs update through signed packs. |
| ACC-18 | ◆ Inactive account manager: delete after 6, 12 or 24 months without use, with reminders on every device and by email | v1 | Inactivity timer reminders escalate gently (30, 7, 1 day), with one-tap "I am still here" on any device. |
| ACC-19 | ◆ Legacy contact: a trusted person can ask to close the account or post a memorial notice. Never gives access to chats | v2 | Legacy contact flow has a written verification checklist, delay period and a memorial profile style; never reveals content. |
| ACC-20 | ◆ Several passkeys and hardware security keys (FIDO2) | v1 | Security keys can be named, tested and listed with last use; NFC and USB-C keys supported; recovery path always explained. |
| ACC-21 | ◆ Age assurance: date-of-birth gate with no ID upload, age-appropriate defaults, and a parent-managed route for pre-teens (SAF-12) | MVP | Age gate uses a friendly wheel picker, no ID upload, explains defaults chosen for the age band and how a parent route works. |
| ACC-22 | ❖ Share card: your name, photo, QR and username as a beautiful card image you can share or print, with the same per-field privacy as your profile | v1 | New in v6 |

### 7.2 Personas (PER)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| PER-01 | ✦ Personas: a different name, photo and bio per chat or group | v1 | Persona picker is a horizontal strip in the composer header; each persona has its own colour ring and avatar, and a clear "speaking as" label. |
| PER-02 | ✦ Burner usernames: temporary usernames with an end date, revocable any time | v1 | Burner usernames show a visible countdown chip, can auto-extend once, and archive their chats when they expire. |
| PER-03 | ✦ Join public channels as a persona | v1 | Joining a channel as a persona previews exactly what the channel will see before you confirm. |

### 7.3 Messaging core (MSG)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| MSG-01 | ★ 1-on-1 and group chat | MVP | Send path is fully optimistic: bubble appears in under 50 ms, tick states animate, group send fans out in parallel with per-recipient retry. |
| MSG-02 | ★ Replies, reactions, mentions | MVP | Double-tap reactions with a quick bar of your 6 favourites, full picker with search by meaning (EXP-05), mention autocomplete ranks by recency. |
| MSG-03 | ★ Edit and delete for everyone | MVP | Edit shows a subtle "edited" label with optional history (MSG-24); delete for everyone leaves a tidy tombstone that can be hidden. |
| MSG-04 | ✦ Forward messages (limits are set by Message Rules, RSL-01 and RSL-02) | MVP | Forward picker supports multi-select across chats, search and Spaces, with a preview of what the recipient sees and rule checks before send. |
| MSG-05 | Drafts saved per chat | MVP | Drafts restore the cursor, selection, reply target and attachments; a draft badge in the list; synced across your devices encrypted. |
| MSG-06 | Delivered and read states, each optional | MVP | Receipts are a single compact glyph with a long-press timeline; both states are optional per chat and per contact (PRV-11). |
| MSG-07 | Typing indicator, optional | MVP | Typing indicator uses animated dots with the person name in groups (max 2 shown), sends at most once per 3 seconds to save data. |
| MSG-08 | Link previews generated on the sender's phone | MVP | Previews fetch through your own phone with a 5 second budget, cache for offline, strip trackers, and show a collapsed card for unsafe links. |
| MSG-09 | ★ Offline queue with automatic retry | MVP | Outbox shows true state per message with automatic exponential retry, manual retry, and "send later on Wi-Fi" for large items. |
| MSG-10 | Full-text search on the phone | MVP | Search is instant (FTS5) with as-you-type results from the first character, highlights, recent searches and cross-script matching (MSG-36). |
| MSG-11 | ✦ Scheduled send and time capsules (deliver now, opens on the date you choose) | v1 | Scheduling uses a time picker with presets (tonight, tomorrow morning, after Fajr), time-zone aware, shown in the Calendar view (SPC-07). |
| MSG-12 | Remind me about this message | v1 | Reminders appear in Today (SPC-02), can be snoozed from the notification, and respect Focus profiles. |
| MSG-13 | Message info: who got and read it (groups up to 50) | v1 | Message info lists times with a compact timeline, and degrades to counts above 50 members with no per-person list. |
| MSG-14 | Quote part of a message | v1 | Quote selection works by long-press-drag handles; quotes keep the original context link and survive forwarding rules. |
| MSG-15 | Chat wallpapers and per-chat accent colour | v1 | Wallpapers include blurred presets, patterns tuned for Urdu text legibility, dim-on-dark and battery-friendly static modes. |
| MSG-16 | Polls, with optional anonymous voting | v1 | Poll creator has live preview, deadline, quiz mode with correct answer, and results bar charts accessible to screen readers. |
| MSG-17 | Whisper Send (signature): hold send and slide up. Applies the Whisper rule set (RSL-04) with a small, faded bubble that vanishes after reading. Works for text, voice and photos | v1 | Whisper Send adds a soft rising haptic, a visible fade preview and a one-tap "make this my default for this chat". |
| MSG-18 | ✦ Undo send within 5 seconds | MVP | Undo send shows a circular countdown in the send button itself and cancels the network request before it leaves. |
| MSG-19 | ✦ Share a contact card | v1 | Contact cards are scannable, show only chosen fields, and can be sent as QR images. |
| MSG-20 | ✦ Rich text: bold, italic, monospace, strikethrough, quote and spoiler | v1 | Rich text uses a floating toolbar, Markdown shortcuts, keyboard shortcuts on tablets, and exports clean plain text on copy. |
| MSG-21 | ✦ Silent send (no notification for the receiver) | v1 | Silent send gets a quick toggle on the send button long-press and remembers per chat if you choose. |
| MSG-22 | ◆ Advanced search: filters for person, chat, date range, type, has link and has file; jump to a date; saved searches | v1 | Advanced search offers natural phrases ("photos from Ayesha last Eid"), saved searches pinned to Today, and a calendar date jump. |
| MSG-23 | ◆ Keep this message: in a disappearing chat, ask to keep a message and the sender approves. The kept copy is marked | v1 | Keep requests show who asked and for how long, with a one-tap approve and a visible "kept" badge on both sides. |
| MSG-24 | ◆ Edit history: optional per chat, shows earlier versions of an edited message to everyone in the chat | v1 | Edit history uses a before/after diff view with word-level highlights and respects Message Rules. |
| MSG-25 | ◆ Threads: reply in a side thread in any chat or group without flooding the timeline | v1 | Threads show unread dot, reply count and participants; a Threads inbox gathers every thread you follow. |
| MSG-26 | ◆ Saved collections: put starred messages and saved items into named collections | v1 | Collections have colours, drag order, shared read-only links within a chat, and offline export. |
| MSG-27 | ◆ Repeating scheduled messages: daily, weekly or monthly, with an end date | v1 | Repeating messages show the next 3 send times, skip-next, and pause without deleting. |
| MSG-28 | ◆ Text stickers: turn a short phrase into a styled sticker | v1 | Text stickers offer 24 typographic styles including Nastaliq and Naskh, with live preview and saved favourites. |
| MSG-29 | ◆ Custom reactions: any emoji or sticker as a reaction, with favourites | v1 | Custom reactions allow any emoji or sticker with animated previews and per-group allowed sets. |
| MSG-30 | ◆ Link to message: a private link that opens that message for members of the chat only | v1 | Message links open with a clear scroll-to highlight, and show a graceful screen for people without access. |
| MSG-31 | ◆ Bulk actions: select many messages to forward, star, delete, export or move to the Vault | v1 | Bulk mode keeps a sticky action bar, supports select-all-from-here, and shows a running size for exports. |
| MSG-32 | ❖ Broadcast lists: send one message to many people as separate private chats. Replies come back privately. Recipients must have you as a contact | v1 | New in v6 |
| MSG-33 | ❖ Activity indicators: typing, recording a voice note, choosing a photo or video, each optional and following the per-chat overrides | v1 | New in v6 |
| MSG-34 | ❖ Peek: preview a message from the chat list without sending a read receipt. Clearly labelled, and the read state changes only when you open the chat | v1 | New in v6 |
| MSG-35 | ❖ Forward as new (hide origin) and a "Forwarded many times" label with a short pause before sending highly forwarded content | v1 | New in v6 |
| MSG-36 | ❖ Cross-script search: Urdu, Roman Urdu and English spellings find each other, using a transliteration index built on the phone | v1 | New in v6 |
| MSG-37 | ❖ Their local time: the chat header shows a contact's local time and a quiet-hours hint when they choose to share it | v1 | New in v6 |
| MSG-38 | ❖ Voice-first reply: swipe to reply, then hold the mic to reply with a voice note that quotes the message | v1 | New in v6 |

### 7.4 Message Rules (RSL)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| RSL-01 | ✦ Message rules per message: allow forward, allow copy, hide from search and AI, expire after (30 seconds to 4 weeks), delete after read, require unlock to open | v1 | Rules sheet is a compact chip row with presets and honest "stops / does not stop" lines under each rule. |
| RSL-02 | ✦ Chat rules for everything in a chat: block export, block auto-download, block AI processing, block forwarding. Default rules for new chats | v1 | Chat rules display as a pinned header chip with a count and can require both sides to agree before tightening. |
| RSL-03 | ✦ Rule badges visible to both sides, and a "What this does and does not stop" sheet that is honest about screenshots and cameras | v1 | Badges animate once on first sight, then stay still; the honesty sheet uses plain Urdu and English with examples. |
| RSL-04 | ✦ Rule templates: Whisper, Confidential, Ephemeral, Custom (view-once media is MED-04) | v1 | Templates can be edited, named, shared as a theme-style file and assigned per Space. |

### 7.5 Media and files (MED)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| MED-01 | ★ Photos and video | MVP | Capture and send photos with instant thumbnail, background compression and EXIF stripping with a visible "location removed" chip. |
| MED-02 | ★ Documents up to 2 GB, resumable | MVP | Large files show real ETA, pause/resume, parallel chunking on Wi-Fi and background transfer that survives app kill. |
| MED-03 | ★ Voice notes with waveform and speed control | MVP | Voice notes record with one-hand lock slide, live waveform, 2x speed memory per sender and haptic ticks at start/stop. |
| MED-04 | ✦ View-once photos, videos and voice notes | MVP | View-once shows an unmistakable one-time frame, blocks save and forward, and tells the sender honestly what is and is not enforceable. |
| MED-05 | Auto-download rules per network type | MVP | Auto-download rules have per-network matrices with a plain preview of expected data per month. |
| MED-06 | Chat media gallery with filters: photos, videos, files, links, voice | MVP | Gallery uses a virtualised grid with date jump, section sticky headers, and instant switch between media, links and docs. |
| MED-07 | "Send in original quality" toggle | MVP | Original quality toggle shows both sizes and applies to a single send or as a chat default. |
| MED-08 | Strip location and camera data (EXIF) from every sent photo, on by default | MVP | Metadata stripping also removes MakerNotes, thumbnails and GPS from video and documents (images inside PDF flagged). |
| MED-09 | GIFs through a privacy-preserving proxy | v1 | GIF search is private by proxy, supports Urdu keyword search and favourites, and plays with a battery-aware cap. |
| MED-10 | Stickers | v1 | Sticker tray has recents, favourites, search by meaning and a smooth 60 fps scrolling grid. |
| MED-11 | Location sharing, then live location | v1 | Location sharing offers pin, live and approximate area with a visible stop control and expiry presets. |
| MED-12 | Photo editor: crop, draw, text, blur faces by hand (automatic blur is MED-23) | v1 | Editor opens in under 250 ms; blur brush with smart edge, face hints and undo stack of 30 steps. |
| MED-13 | On-device sticker maker | v1 | Sticker maker cuts subjects on-device, adds outlines and Nastaliq text, and exports packs (EXP-03). |
| MED-14 | Nearby share with no internet, over local Wi-Fi | v2 | Nearby share uses Wi-Fi Direct with a QR handshake and shows speed and verification emoji. |
| MED-15 | ✦ Document scanner with edge detection and multi-page PDF, with "Scan to Vault" | v1 | Scanner auto-captures, corrects perspective, enhances text, runs OCR in the background and supports "Scan to Vault". |
| MED-16 | ✦ Trim and compress video before sending | v1 | Trim and compress shows target size slider with estimated quality and a frame-accurate trimmer. |
| MED-17 | ✦ Shared albums inside a chat | v1 | Shared albums allow contribution rules, an album cover, and slideshow with captions. |
| MED-18 | ◆ Video notes: round videos up to 60 seconds | v1 | Video notes record in a round viewfinder with one-hand controls and background audio cleanup. |
| MED-19 | ◆ Voice-note upgrades: lock recording, pause and resume, trim, play consecutive notes as a queue, keep playing in the background | v1 | Voice notes support a preview scrubber, noise clean-up (MED-26) and per-contact playback speed. |
| MED-20 | ◆ Smart formats: AVIF or WebP images and HEVC or AV1 video where the phone supports them, with fallback, to cut data | v1 | Smart formats negotiate per recipient capability, transcode once, and cache results to avoid re-encoding. |
| MED-21 | ◆ Content credentials: show provenance (C2PA) on photos that carry it. Never claims to detect fakes | v2 | Content credentials display as an info glyph with a plain explanation; no claims about authenticity detection. |
| MED-22 | ◆ Arrival share: share live location with an ETA that ends by itself on arrival | v1 | Arrival share offers presets (ETA from now) and ends with a gentle confirmation to both sides. |
| MED-23 | ◆ Automatic face blur: a per-chat option that blurs every detected face before a photo or video is sent | v1 | Auto face blur previews before send, with a tap to unblur chosen faces and a per-chat default. |
| MED-24 | ◆ Document preview in chat for PDF, Word, Excel and PowerPoint, rendered on the phone | v2 | Document preview renders on-device in a sandboxed viewer (PRV-23) with page thumbnails and text selection. |
| MED-25 | ❖ Editor Pro: filters, light and colour adjustments, stickers, Urdu text styles (Naskh, Nastaliq, display), layers with undo history, and templates | v1 | New in v6 |
| MED-26 | ❖ Voice clean-up: on-device noise reduction and loudness levelling for voice notes, with a before and after preview | v1 | New in v6 |
| MED-27 | ❖ Motion photos: send and view short looping photos, with a still fallback on phones that cannot play them | v1 | New in v6 |
| MED-28 | ❖ Memories: "On this day" and automatic highlight reels built only from media in your own chats, shown on the phone and never uploaded | v1 | New in v6 |
| MED-29 | ❖ Audio player in chat: music and audio files with cover art, lock-screen controls, speed and a sleep timer | v1 | New in v6 |
| MED-30 | ❖ Multi-select composer: send up to 100 items as one album with reorder, per-item caption, per-item quality and grid or carousel layout | v1 | New in v6 |

### 7.6 Chat organisation (ORG)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| ORG-01 | ★ Pin, mute, archive | MVP | Pin up to 5 chats with drag-reorder; mute with presets and an "until I read" option; archive can auto-unarchive on mentions. |
| ORG-02 | ★ Chat folders | MVP | Folders get icons and colours, show unread counts, and live in the Space switcher (SPC-01). |
| ORG-03 | Starred messages | MVP | Starred view groups by chat and date, with search and bulk actions. |
| ORG-04 | ★ Saved Messages (note to self) | MVP | Saved Messages supports tags, voice, files and quick capture from share sheet and widget. |
| ORG-05 | Unread filter and swipe actions | MVP | Swipe actions are previewed on first use, remappable, and have an accessible menu alternative. |
| ORG-06 | Several pinned messages per chat | MVP | Pinned messages show as a stacked bar with a count and tap-to-cycle, plus a full list sheet. |
| ORG-07 | Mark chat as unread | MVP | Mark as unread is one tap and syncs; unread dot colour follows label colour. |
| ORG-08 | Colour labels for chats | v1 | Labels can be many per chat, shown as small dots, and used by smart folders. |
| ORG-09 | ◆ Chat lock (light): hide a chat behind app unlock and biometrics without moving it into the Vault. The Vault stays the strong option | v1 | Chat lock biometrics re-auth after a configurable idle time; locked chats appear as a neutral row if you choose. |
| ORG-10 | ◆ Smart folders that fill by rules: unread, mentions, groups, people, labels | v1 | Smart folders support AND/OR rules, preview counts and can be pinned to Today. |
| ORG-11 | ◆ Mentions and replies filter in the chat list | MVP | Mentions and replies filter shows a jump strip and clears as you read. |
| ORG-12 | ◆ Needs-reply and follow-up markers with reminders | v1 | Needs-reply markers learn from your habits locally and appear in Today with one-tap quick reply. |
| ORG-13 | ❖ Chat list density: Compact, Comfortable and Cards, with live preview and a per-Space choice | v1 | New in v6 |
| ORG-14 | ❖ Bulk chat actions: select many chats to archive, mute, label, move to a Space or folder, or mark read | v1 | New in v6 |
| ORG-15 | ❖ Clean-up rules: archive chats that are inactive for N days and suggest clearing large media, always with an undo | v1 | New in v6 |
| ORG-16 | ❖ Audience lists: named lists (Family, Colleagues) used for Moments, Status, Broadcast, last seen and call permissions | v1 | New in v6 |

### 7.7 Groups and communities (GRP)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| GRP-01 | ★ Groups up to 100 with owner, admin and member roles | MVP | Group creation is a 3-step flow with a template picker; roles show in the member list with icons. |
| GRP-02 | Groups up to 1,000 | v1 | Large groups use cursor-paged members, fast mention search, and rate-limited join flows. |
| GRP-03 | Topics (threads) inside large groups | v1 | Topics have icons and colours, a topic list with unread dots, and per-topic notifications. |
| GRP-04 | Join links with approval and a member limit | v1 | Join links can be one-time, expiring or per-source, with analytics counts only. |
| GRP-05 | Broadcast channels | v1 | Broadcast channels show post reach, allow reactions and comment threads (GRP-22). |
| GRP-06 | Slow mode | v1 | Slow mode shows a countdown on the send button and exempts admins; presets 10 s to 6 h. |
| GRP-07 | Announcement-only mode | v1 | Announcement-only shows a clear banner and a "request to post" action. |
| GRP-08 | Join questions that admins review | v1 | Join questions support multiple types (text, choice) and bulk approve/deny with templates. |
| GRP-09 | Admin log: who changed what | v1 | Admin log is searchable and filterable by admin and action, exportable for owners. |
| GRP-10 | ◆ Events with RSVP (yes, maybe, no), plus one, end time, pinning and reminders | v1 | Events add map, time zones, calendar export (ICS), and a countdown card in Today. |
| GRP-11 | Shared checklists | v1 | Shared checklists promoted: assignees, due dates, reminders and live sync; no longer v2 only. |
| GRP-12 | ✦ Group history for new members: admins choose 0, 25 or 100 recent messages, sent encrypted | v1 | History for new members shows a clear "older messages are not shown" separator. |
| GRP-13 | ✦ Mention everyone, with an admin switch | v1 | Mention everyone is rate-limited, has a confirmation for large groups and a per-member mute. |
| GRP-14 | ◆ Member labels: self-chosen or admin-set tags shown next to names (separate from the admin role) | v1 | Member labels support colours, emoji and a per-group approved list for admins. |
| GRP-15 | ◆ Communities: an umbrella with an announcement channel, linked groups, shared rules and one invite link | v1 | Communities show a landing page with group cards, rules and join status; one invite for all. |
| GRP-16 | ◆ Join captcha and a welcome message for new members | v1 | Captcha is accessible (audio, simple puzzle), supports Urdu, and has a retry limit with admin override. |
| GRP-17 | ◆ Auto-moderation rules (keywords, links from new members, rate limits) that run on online admin devices, with honest labels about that limit | v1 | Auto-moderation rules have a dry-run mode, a clear "who enforces this" label and an undo log. |
| GRP-18 | ◆ Ownership succession: if the owner leaves or is inactive, ownership moves to an admin after 7 days | v1 | Succession shows a countdown card, lets the owner choose a successor in advance and notifies the group. |
| GRP-19 | ◆ Ban list and timed mute for members, with an expiry | v1 | Ban list supports note and expiry, bulk import and appeal link. |
| GRP-20 | ◆ Group notes: one pinned, editable note | v1 | Group notes promoted: rich text, version history, pinned at top, editable by roles. |
| GRP-21 | ◆ Group templates: Class, Family, Team and Neighbourhood, each a preset of roles, rules and notification defaults | v1 | Templates add School (class mode), Mosque/Community and Business Team presets with roles and rules. |
| GRP-22 | ❖ Channel comments: each channel post can open a discussion thread in a linked group, with moderation tools | v1 | New in v6 |
| GRP-23 | ❖ Channel insights: views, reactions, joins and leaves per post, counted without identities | v1 | New in v6 |
| GRP-24 | ❖ Public directory: opt-in listing of public channels and groups with search, categories and languages, reviewed by moderators | v1 | New in v6 |
| GRP-25 | ❖ Watch together: synchronised playback of a video or audio file that every device already has, inside a call or group | v2 | New in v6 |
| GRP-26 | ❖ Shared expenses: log who paid what in a group, see who owes whom, settle outside the app. Sargoshi holds no money | v1 | New in v6 |
| GRP-27 | ❖ Custom group roles with fine-grained permissions (pin, invite, delete, manage topics, manage events) beyond owner, admin and member | v1 | New in v6 |
| GRP-28 | ❖ Scheduled and queued channel posts, with a preview as subscribers see it and per-time-zone sending | v1 | New in v6 |
| GRP-29 | ❖ Admin digest: a weekly summary of joins, reports and removed spam for group admins, with no message content | v1 | New in v6 |

### 7.8 Privacy controls (PRV)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| PRV-01 | ★ Disappearing timers per chat, plus a default timer for new chats (a single message can override it with RSL-01) | MVP | Timer picker has presets plus custom, a visible chip in the header, and a system message to both sides. |
| PRV-02 | ★ Hide last seen and online status | MVP | Last-seen audience supports lists (ORG-16) and a "approximate" option (today, this week). |
| PRV-03 | ★ Control who can add you and who can call you | MVP | Who-can-add and who-can-call each have lists, exceptions and an overview card showing effective result. |
| PRV-04 | Sealed sender: the server cannot see who sent a message. Envelope designed in MVP, shipped in v1 | v1 | Sealed sender status is shown in Security centre with a plain explanation and a test button. |
| PRV-05 | ★ Android: block screenshots. iOS: alert on screenshot or screen recording (iOS cannot block them) | MVP | Screenshot blocking toggles per chat and Vault with a clear honest label for iOS/desktop. |
| PRV-06 | Strip tracking parameters from links | MVP | Link cleaner shows a small "tracking removed" chip and supports custom parameter lists. |
| PRV-07 | ★ Hide app preview in the app switcher | MVP | App switcher privacy hides content with the Sargoshi mark; option to show only when locked. |
| PRV-08 | Incognito keyboard flag in text fields | MVP | Incognito keyboard flag is a per-chat setting with a keyboard-compatibility note. |
| PRV-09 | Hide profile photo from people who are not contacts | MVP | Profile photo audience supports lists and a "blur for non-contacts" style. |
| PRV-10 | Privacy checkup: a 5-step review of your settings | v1 | Privacy checkup is an animated 5-card stack with fix-it buttons and a final score that never claims "perfect". |
| PRV-11 | Per-chat overrides for read receipts and typing indicator | v1 | Per-chat overrides gather in one overview, with a "reset all overrides" action. |
| PRV-12 | "Always relay calls": all call traffic goes through our relay, so the other person never sees your IP address | v1 | Always-relay shows data and latency cost and auto-suggests when on public Wi-Fi. |
| PRV-13 | ✦ "What Sargoshi knows about you": a screen listing exactly what our servers store | v1 | "What Sargoshi knows" pulls from a real server data inventory and shows retention periods per item. |
| PRV-14 | ★ ✦ App lock for the whole app with PIN or biometrics, separate from the Vault | MVP | App lock supports biometrics with PIN fallback, quick lock timer presets and attempt delays. |
| PRV-15 | ✦ Clipboard guard: sensitive copy flag, auto-clear after 30 seconds, no copying from the Vault or Whisper messages | MVP | Clipboard guard shows a toast on copy of sensitive items and clears after 30 s even if app is backgrounded. |
| PRV-16 | ✦ Privacy blur in the chat list: hide previews and photos until tapped | MVP | Privacy blur supports "blur until hold" and rapid reveal with a long press. |
| PRV-17 | ◆ Lockdown mode: one tap applies strict settings (no links or media from non-contacts, no previews, calls only from contacts and relayed, new linked devices paused). Shows the exact list first and can be undone | v1 | Lockdown has a before/after preview of what changes and a scheduled auto-exit. |
| PRV-18 | ◆ Quick lock gesture: shake, double power press or a tile locks the app and the Vault and clears the recents entry | v1 | Quick lock gesture can be tested in settings and has a lock tile and widget. |
| PRV-19 | ◆ Private link viewer: opens links in an isolated in-app tab with no stored cookies or history and trackers removed | v2 | Private link viewer shows blocked trackers and never stores cookies. |
| PRV-20 | ◆ Capture notice: where Android reports a screenshot or recording, show a notice in chats with Whisper or Confidential rules. Does not prevent capture | v1 | Capture notice appears as a slim banner and logs to the chat only if both sides agreed. |
| PRV-21 | ❖ Username privacy: choose who can find you by username (everyone, contacts, nobody, QR only). Lookups are rate-limited and blinded to resist enumeration | v1 | New in v6 |
| PRV-22 | ❖ Metadata shield: optional send jitter, padding buckets and relay-only mode, with the measured cost in data and delay shown | v1 | New in v6 |
| PRV-23 | ❖ Sandboxed viewers: untrusted files open in an isolated, network-less viewer with no access to the rest of the app | v1 | New in v6 |
| PRV-24 | ❖ Hardware-key unlock: unlock the app lock or the Vault with a FIDO2 key over NFC or USB-C | v1 | New in v6 |

### 7.9 Private Vault (VLT)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| VLT-01 | ★ ✦ Vault space with its own lock: PIN (6 or more digits) or passphrase (8 or more characters), optional biometrics | MVP | Vault unlock animates a keyhole-arc, supports biometric plus PIN, and offers a calm "Hold to lock now" bar inside. |
| VLT-02 | ★ ✦ Vault Gallery: photos, videos and GIFs with albums, favourites, slideshow and encrypted thumbnails | MVP | Gallery decrypts thumbnails lazily on a background isolate, shows a blur grid until tap, and supports albums, favourites and slideshow at 60 fps. |
| VLT-03 | ★ ✦ Vault Files: documents, PDFs, archives and any file type, with an in-app viewer | MVP | Files viewer streams decrypt, supports page thumbnails for PDF, archive browsing and share-out through VLT-24 only. |
| VLT-04 | ★ ✦ Vault Audio: audio files and voice notes with player, speed control and local transcript | MVP | Audio player has speed, sleep timer, A-B loop and on-device transcript (VLT-22), with lock-screen controls hidden. |
| VLT-05 | ✦ Vault Notes: rich text, checklists and attachments | v1 | Notes support markdown, checklists, tags, inline images and a distraction-free focus mode. |
| VLT-06 | ★ ✦ Vault Chats: move any chat in, including history and media. Messages that arrive while locked wait sealed | MVP | Moving chats in shows a progress ring and a post-move checklist (notifications off, shortcuts removed). |
| VLT-07 | ✦ Vault Contacts: private contact cards that never enter the phone Contacts | v1 | Private contacts support groups, birthdays and a "call without saving" action. |
| VLT-08 | ✦ ID wallet: scans of CNIC, passport, licence and cards, with expiry reminders | v1 | ID wallet cards have expiry timeline, masked display, copy-with-guard and print-safe export. |
| VLT-09 | ★ ✦ Vault camera and recorder: photos, video and voice go straight into the Vault and are never written to the gallery | MVP | Vault camera opens fast, shows a green "saving to Vault" indicator and never writes outside. |
| VLT-10 | ★ ✦ Import from gallery or files with "Remove original" (system consent) and a leftover-trace report | MVP | Import supports multi-select, progress, original removal prompt and a trace report with fix-it steps. |
| VLT-11 | ✦ Export with unlock and a warning, to a place you choose, with location and camera data removed | MVP | Export strips metadata, shows destination and logs the event locally. |
| VLT-12 | ★ ✦ Viewers that decrypt on the fly: no temporary plaintext file, no local web server. Screenshots, recording and casting blocked. Hidden from recent apps | MVP | Viewers decrypt in memory, support pinch zoom, video seek and prevent screenshots where possible. |
| VLT-13 | ★ ✦ Zero system footprint: nothing in MediaStore, shared storage, system thumbnails, search, widgets, shortcuts, notifications, autofill, clipboard, Android backup or the global AI index | MVP | Footprint scan results are listed per vector with pass/fail and re-run. |
| VLT-14 | ★ ✦ Lock model: auto-lock choices, lock on screen off, lock on app switch, biometric re-authentication on each open, escalating lockout | MVP | Lock model presets (Strict, Balanced, Relaxed) with explanations and a test button. |
| VLT-15 | ✦ Decoy vault: a second PIN opens a believable vault with content you choose | v1 | Decoy vault has a content wizard and a believable activity timeline. |
| VLT-16 | ✦ Duress PIN: opens the decoy, hides the real Vault entry, can quietly alert a trusted contact | v1 | Duress PIN actions are configurable (alert, wipe on third use) with a rehearsal mode. |
| VLT-17 | ✦ Disguised app icon and name (Calculator, Notes, Clock) chosen by you, with the Vault entry hidden behind a gesture | v1 | Disguise picker previews icon and name, and warns about recovery steps. |
| VLT-18 | ✦ Intruder log: time and count of wrong attempts, with an optional front-camera photo kept inside the Vault (off by default) | v1 | Intruder log shows time, attempt count and optional photo with a one-tap clear. |
| VLT-19 | ✦ Vault trash with 30-day auto-purge, inside the Vault | MVP | Vault trash shows days left and bulk restore or purge. |
| VLT-20 | ✦ Secure delete: destroy the item key, plus best-effort overwrite (honest note for flash storage) | MVP | Secure delete shows an honest explanation per storage type. |
| VLT-21 | ✦ Vault search across names, notes and text found in images, indexed only inside the Vault | v1 | Vault search has instant results, filters and recent queries kept inside the Vault. |
| VLT-22 | ✦ Vault AI on the phone: text-in-image search, auto-albums (documents, receipts, screenshots), duplicate finder | v1 | Vault AI runs scheduled indexing on charge with a visible progress card and can be paused. |
| VLT-23 | ✦ Privacy blur grid: Vault thumbnails stay blurred until tapped | MVP | Privacy blur grid supports quick peek and a global "blur all" button. |
| VLT-24 | ✦ Send from the Vault straight into a chat with no cache or gallery copy. The attachment follows Message Rules | v1 | Send-from-Vault applies Message Rules by default and shows a "no cache" confirmation. |
| VLT-25 | ✦ Vault storage manager: size per album, compress photos, recompress video | v1 | Storage manager lists size by album and offers a safe compress preview. |
| VLT-26 | ✦ Vault checkup: verifies every item decrypts, finds stray temporary files, warns about risky settings (accessibility services, overlay permission, screen recorders, USB debugging, root) | v1 | Checkup runs in the background with notification on risk and a clear score. |
| VLT-27 | ✦ Footprint scan: finds leftover copies of Vault items in the gallery, Downloads and chat media folders using on-device image hashes, and offers to remove them (needs media access, with a Photo Picker fallback) | v1 | Footprint scan can run on a schedule and compare to the last run. |
| VLT-28 | ✦ Optional encrypted Vault sync to a linked device | v2 | Vault sync uses its own key with per-device approval and a bandwidth cap. |
| VLT-29 | ◆ Smart ID capture: detect the document type and expiry date with on-device text recognition (Latin digits first) and set the reminder | v1 | Smart ID capture adds guided framing, glare detection and manual correction. |
| VLT-30 | ◆ Vault secrets: logins, recovery codes, Wi-Fi keys and card notes with no autofill and no clipboard by default | v2 | Secrets have copy-with-timer, hidden by default, and breach-safe templates. |
| VLT-31 | ◆ Secure one-time share link: a view-only copy for one recipient that expires. Leaves the Vault by design and says so | v2 | One-time share link shows exactly what leaves the Vault and expires on first view. |

### 7.10 Safety and moderation (SAF)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| SAF-01 | ★ Report and block, from chats, groups, channels and profiles | MVP | Report flows are 3 taps with categories, evidence selection and a receipt. |
| SAF-02 | A report sends the selected messages from the reporter's phone, nothing else | MVP | Report preview shows exactly which messages are sent and franked (SAF-10). |
| SAF-03 | ★ Requests inbox: messages from unknown senders wait for approval, with no media or links until you accept | MVP | Requests inbox groups senders, previews safely, and supports accept-and-block patterns. |
| SAF-04 | Spam filter: on-device rules plus server rate limits | MVP | Spam filter explains why a message was filtered and learns from your feedback on the phone. |
| SAF-05 | ★ Child-safety reporting, public CSAE standards page, named safety contact | MVP | Child-safety page has a direct reporting route and region-aware helplines. |
| SAF-06 | ★ Appeals reviewed by a human, with a clear reason for every ban | MVP | Appeal tracker shows status, reason and next step in plain language. |
| SAF-07 | Added to a group by a non-contact: show a preview and "Leave and report" in one tap | MVP | Group-add preview shows members and an instant leave-and-report in one button. |
| SAF-08 | Link safety warnings | v1 | Link warnings use a calm amber card with the reason and a safe preview. |
| SAF-09 | Look-alike warning when a new contact's username is close to one you already have; green verified badge after you compare safety numbers | v1 | Look-alike checks include photo and display name similarity, shown only locally. |
| SAF-10 | ✦ Message franking so moderators can verify that a reported message was really sent | v1 | Franking is invisible in normal use and shown in report receipts. |
| SAF-11 | ✦ Safety check-in timer: if you do not confirm, trusted contacts get your last shared location and a message | v1 | Check-in timer has presets, a pre-expiry vibration and a lock-screen shortcut. |
| SAF-12 | ◆ Family accounts: parent-managed accounts for pre-teens. Visible to the child, no message reading, no hidden mode. The parent controls who can contact the child and which groups they join | v2 | Family accounts show a transparent parent dashboard with child-visible rules. |
| SAF-13 | ◆ Pakistan scam library: signed, versioned rule packs for wallet-agent fraud, prize and aid scams, fake officers, job offers and OTP requests | v1 | Scam library updates through signed packs with changelogs and an in-app "report a new scam" route. |
| SAF-14 | ◆ SOS: hold a button to send an alert, the last location and an optional 10-second audio clip to trusted contacts. Different from the check-in timer | v1 | SOS can be triggered by hold, volume sequence or widget, with a test mode. |
| SAF-15 | ◆ Local help directory: offline list of reporting and helpline contacts for cybercrime, harassment and child safety. Numbers verified before each release | v1 | Help directory is searchable, offline and region-aware, with call and message buttons. |
| SAF-16 | ◆ Restrict: a person’s messages go quietly to Requests and they are not told. Plus keyword filters | v1 | Restrict shows a subtle indicator for you only and supports keyword filters per chat. |
| SAF-17 | ◆ QR scanner with a safety check before a link or payment code opens | v1 | QR scanner shows a destination preview and risk label before opening. |
| SAF-18 | ❖ Trusted circle: one place to choose up to 5 trusted people used by SOS, check-in, duress alerts and Lockdown help. Each person accepts explicitly | v1 | New in v6 |
| SAF-19 | ❖ Intimate-image abuse help: a guided flow to keep evidence encrypted, report, request takedown through hash-matching services, and reach helplines. Honest about what can be removed | v1 | New in v6 |
| SAF-20 | ❖ Safety Academy: short offline lessons in Urdu and English on scams, OTP safety, privacy and harassment, with quizzes and no tracking | v1 | New in v6 |

### 7.11 Calls (CAL)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| CAL-01 | ★ 1-on-1 voice call, end-to-end encrypted | MVP | Calls connect in under 2 seconds on 4G with pre-warmed media paths and a clear connecting ladder. |
| CAL-02 | ★ 1-on-1 video call | MVP | Video call has adaptive resolution, tap-to-focus and a self-view that snaps to corners. |
| CAL-03 | Native call screen (Telecom on Android, CallKit on iOS) | MVP | Native call UI integration shows the verified mark and call quality hints. |
| CAL-04 | Call history | MVP | Call history groups by person, supports search and one-tap callback. |
| CAL-05 | Low-data call mode | MVP | Low-data mode shows live data meter and auto-switches below a threshold. |
| CAL-06 | Missed-call quick actions: Message, Call back, Remind me | MVP | Missed-call quick actions include templated messages and scheduled call-back. |
| CAL-07 | Group calls up to 8 people | v1 | Group calls use SFU with active speaker, hand raise and per-person volume. |
| CAL-08 | ◆ Call waiting and hold | v1 | Hold and waiting show a clear switch card and a mini bar for the held call. |
| CAL-09 | Call links | v1 | Call links support expiry, lobby, host-only start and calendar attach. |
| CAL-10 | Noise suppression and adaptive bitrate | v1 | Noise suppression has selectable levels with a live meter. |
| CAL-11 | Raise hand and call reactions | v1 | Reactions float with reduced-motion fallback and host controls. |
| CAL-12 | In-call chat | v1 | In-call chat supports quick replies, files and pinning. |
| CAL-13 | Picture-in-picture during video calls | v1 | PiP keeps controls minimal and supports resizing. |
| CAL-14 | ✦ Call verification with a 4-emoji code | v1 | Verification shows emoji and a QR option, and remembers verified calls. |
| CAL-15 | ✦ Lobby for call links: the host admits people | v1 | Lobby shows who is waiting with approve all and block. |
| CAL-16 | ✦ Network handover without dropping the call (Wi-Fi to mobile data) | v1 | Handover shows a subtle badge, never freezes video and falls back to audio. |
| CAL-17 | ◆ Missed-call message: when a call is not answered, the caller can leave a voice or video message | v1 | Missed-call messages support voice and video with preview before send. |
| CAL-18 | ◆ Scheduled calls with a calendar entry, reminder and join link | v1 | Scheduled calls sync with Calendar view and send reminders to all participants. |
| CAL-19 | ◆ Huddles: a drop-in audio room inside a group | v2 | Huddles show a pill in the chat header and join in one tap. |
| CAL-20 | ◆ Video effects: background blur and replacement, low-light boost, framing (T2 and above) | v1 | Effects are tiered, preview before apply, and are disabled automatically on thermal pressure. |
| CAL-21 | ◆ Call handoff between linked devices | v2 | Handoff shows a nearby-device chip and transfers in under 3 seconds. |
| CAL-22 | ◆ Classroom and webinar mode: up to 100 viewers, speakers on stage, raise-hand queue, view-only audience. The SFU sees participants, not content | v2 | Classroom mode supports hand queue, stage controls and attendance counts. |
| CAL-23 | ◆ Call quality report: after a poor call, one tap sends network statistics only | v1 | Quality report is one tap and shows what is sent. |
| CAL-24 | ◆ Caller screening: calls from unknown people ring silently with a prompt and appear in Requests | v1 | Caller screening supports custom prompts and an allow-list. |
| CAL-25 | ◆ Audio routing: earpiece, speaker, Bluetooth and hearing-aid choices with a remembered preference and proximity sensor | v1 | Audio routing remembers choices per device and handles headset hot-swap. |
| CAL-26 | ❖ Large group calls: up to 32 people with simulcast, active-speaker detection and paged grids; audio-only up to 50 | v1 | New in v6 |
| CAL-27 | ❖ Call recording with consent: everyone is told, a recording indicator stays visible, saved to the Vault or the chat. Off by default and blocked by chat rules | v1 | New in v6 |
| CAL-28 | ❖ Layouts: gallery, speaker, sidebar, spotlight and pin, remembered per call type and friendly to reduce-motion | v1 | New in v6 |
| CAL-29 | ❖ Studio audio: voice isolation, music mode and echo-guard presets, plus a hearing-aid friendly mode | v1 | New in v6 |
| CAL-30 | ❖ Push-to-talk: hold to talk instant voice in groups and 1-on-1, low data, works with Bluetooth headsets | v1 | New in v6 |
| CAL-31 | ❖ Breakout rooms for classroom and team calls: the host splits people into rooms and recalls them | v2 | New in v6 |
| CAL-32 | ❖ Live streams in channels: audio or video live with comments and reactions, scaled through a relay | v2 | New in v6 |
| CAL-33 | ❖ Per-person call quality: a ring on each tile with a plain reason (their network or yours) and automatic fallback to audio | v1 | New in v6 |
| CAL-34 | ❖ Favourites and speed dial: favourite people with a one-tap call widget and a lock-screen call shortcut behind biometrics | v1 | New in v6 |

### 7.12 Presenting and screen sharing (SHR)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| SHR-01 | ✦ Share the entire screen | v1 | Entire-screen share starts with a 3-second privacy countdown and a visible status chip. |
| SHR-02 | ✦ Share one app through the system picker (Android 14 and up where the phone offers it) | v1 | App share lists apps with icons and remembers the last choice. |
| SHR-03 | ✦ Present from inside Sargoshi: photo, video, PDF, slides, document or note. Works on every supported Android version | v1 | In-app presenting opens files instantly with page prefetch and a presenter view. |
| SHR-04 | ✦ Share the camera as a source, with flip, torch and zoom | v1 | Camera source adds a mirror toggle, quality presets and a safe zone. |
| SHR-05 | ✦ Share device audio alone or with the screen | v1 | Device audio share has a loudness meter and per-source mute. |
| SHR-06 | ✦ Shared whiteboard: pen, shapes, text, laser pointer, per-person cursors, export to the Vault | v1 | Whiteboard uses vector strokes, infinite canvas and export to Vault or PDF. |
| SHR-07 | ✦ Presenter privacy shield: hides Sargoshi notification text, prompts for Do Not Disturb, shows black for secure windows | v1 | Privacy shield shows a checklist before start and auto-enables DND. |
| SHR-08 | ✦ Pause, resume and stop from a floating control (optional permission) or the status chip | v1 | Floating control is draggable, collapsible and haptic-aware. |
| SHR-09 | ✦ Quality modes: Text and slides, Smooth motion, Auto, with frame rate and resolution caps | v1 | Quality modes show estimated bandwidth and auto-adapt on weak networks. |
| SHR-10 | ✦ Switch source in the middle of a call (asks the system for new consent) | v1 | Source switch preserves audience view with a smooth transition. |
| SHR-11 | ✦ Audience controls: who can view, who can present, viewer zoom and pan, follow presenter | v1 | Audience controls include a viewer list, mute all and presenter handover. |
| SHR-12 | ✦ Record the session with a recording indicator for everyone, saved into the Vault | v1 | Recording shows an indicator to all, saves in chunks and survives crashes. |
| SHR-13 | ✦ Viewer pointer: viewers draw a temporary laser pointer on the presented screen. No remote control, by design | v1 | Viewer pointer has colours per viewer and a presenter mute. |
| SHR-14 | ✦ Two presenters at the same time | v2 | Two presenters use side-by-side or picture-in-picture scenes. |
| SHR-15 | ◆ Presenter notes and a private timer for slides and files | v1 | Presenter notes support Urdu text and a large readable mode. |
| SHR-16 | ◆ Freeze frame: pause a video or screen and annotate the still | v1 | Freeze frame supports annotation layers and a share-image action. |
| SHR-17 | ◆ Scenes: save and switch layouts such as slides with camera | v2 | Scenes can be saved as presets and switched with one tap. |

### 7.13 Moments (MOM)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| MOM-01 | 24-hour moments with audience control, encrypted | v1 | Moments support text, photo, video and voice with background templates in Urdu and English. |
| MOM-02 | Replies go to the chat | v1 | Replies include voice and sticker replies and land in the chat. |
| MOM-03 | Optional view list | v1 | View list is optional, shows counts only by default and can be disabled. |
| MOM-04 | Close friends list | v1 | Close friends is an audience list (ORG-16) with a clear visual ring. |
| MOM-05 | Mute someone's moments | v1 | Mute supports temporary mute and a manage list. |
| MOM-06 | ◆ Question and poll stickers in moments | v1 | Question and poll stickers show results to you only unless shared. |
| MOM-07 | ◆ Highlights: keep chosen moments on the profile with audience control | v1 | Highlights have covers, order and audience. |

### 7.14 Backup, restore and export (BKP)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| BKP-01 | ★ ✦ Local encrypted backup to a folder you choose, including SD card or USB-OTG storage | MVP | Local backup runs incrementally with a visible progress card and verifies on finish. |
| BKP-02 | ✦ Sargoshi Secure Backup in the cloud, zero-knowledge | v1 | Cloud backup shows estimated cost, bandwidth caps and clear zero-knowledge explanation. |
| BKP-03 | ✦ Your own cloud: Google Drive app data, S3-compatible storage or WebDAV | v1 | Own-cloud destinations validate access and show a test restore. |
| BKP-04 | ★ ✦ 24-word recovery key with optional passphrase, and a printable Recovery Kit with QR | MVP | Recovery key screen offers print kit, QR, word autocomplete and a quiz with spaced reminders. |
| BKP-05 | ✦ Incremental, deduplicated backups with versions (7 daily, 4 weekly, 6 monthly) | v1 | Versions show size diffs and a restore-from-version preview. |
| BKP-06 | ✦ Schedules and conditions: daily, weekly or manual; Wi-Fi only; charging only; battery above 30% | MVP | Conditions UI shows what will block a run and when it will run next. |
| BKP-07 | ✦ Scope control: chats, media types, size caps, last N days of media, text only | v1 | Scope control shows size estimates and per-chat toggles. |
| BKP-08 | ✦ Vault backup with its own key, off by default | v1 | Vault backup requires a separate key confirmation and a drill. |
| BKP-09 | ✦ Verification: integrity checks and monthly restore drills on a random sample | v1 | Drills run on charge and show a pass card with details. |
| BKP-10 | ★ ✦ Restore wizard: new phone, same phone, one chat or a chosen version. Chats first, media in the background, resumes after interruption | MVP | Restore wizard shows a live "chats ready" counter and lets you start using chats first. |
| BKP-11 | ✦ Phone-to-phone transfer over local Wi-Fi, encrypted, no internet | v1 | Phone-to-phone transfer supports QR pairing and shows speed and ETA. |
| BKP-12 | ✦ Cross-platform restore (Android, iOS, desktop) | v2 | Cross-platform restore uses a documented format and shows compatibility notes. |
| BKP-13 | ✦ Export a chat or all chats as HTML, PDF, JSON or text with media, optionally encrypted | v1 | Export supports date ranges, media inclusion options and Urdu typography in PDF. |
| BKP-14 | ✦ Backup health dashboard: last success, size, next run, restore-readiness score | MVP | Dashboard shows a readiness ring, last drill and 3 fix-it actions. |
| BKP-15 | ✦ Smart storage: offload old media to your backup and keep thumbnails, restore on tap | v1 | Smart storage proposes space to free with previews and a safe undo. |
| BKP-16 | ✦ Change or revoke the recovery key, delete cloud backups | v1 | Key rotation flow shows steps and automatically re-encrypts safely. |
| BKP-17 | ✦ Encrypted history sync to a newly linked device | v1 | History sync to a new device shows progress by chat and supports pause. |
| BKP-18 | ◆ Recovery key quiz with reminders at 7, 30 and 90 days, feeding the readiness score | MVP | Quiz uses spaced repetition and gentle reminders that never nag. |
| BKP-19 | ◆ Storage forecast: how big the backup will be in 3 and 12 months at the current rate, and what each destination will cost to hold | v1 | Forecast shows a chart and per-destination cost estimates. |

### 7.15 Notifications and alerts (NTF)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| NTF-01 | ★ Content-free push payloads | MVP | Push payloads are fixed-size and content-free; wake-up latency is measured per OEM. |
| NTF-02 | ★ Notification channels by category | MVP | Channels are created lazily with plain names and descriptions in Urdu and English. |
| NTF-03 | ★ Per-chat sound, vibration and mute | MVP | Per-chat sound has a preview and a picker with originals. |
| NTF-04 | ★ Hush mode: scheduled quiet hours with exceptions | MVP | Hush has quick toggles, exceptions list and a "until next prayer" option. |
| NTF-05 | ★ Notification privacy levels | MVP | Privacy levels preview on a sample notification. |
| NTF-06 | ★ Alert system with four severity levels (ALR-01 to ALR-23) | MVP | Alert system shows a consistent card style and history filter. |
| NTF-07 | ★ Notification health check in Settings: shows whether battery rules are blocking pushes | MVP | Health check offers OEM-specific guidance with deep links to the right settings page. |
| NTF-08 | In-app notification centre with alert history | MVP | Notification centre supports search, filters and swipe actions. |
| NTF-09 | ✦ Reply, Mark as read and Mute for 1 hour from the notification | MVP | Notification actions are customisable and include Snooze. |
| NTF-10 | Smart grouping and rate limits | MVP | Grouping is by Space and chat with smart summaries. |
| NTF-11 | Priority contacts that can break through Hush mode | MVP | Priority contacts have a visible star and a test ring. |
| NTF-12 | Repeat-caller breakthrough: a second call within 3 minutes rings through | MVP | Repeat-call breakthrough shows why it rang. |
| NTF-13 | Badge count rules (count chats, not messages; muted chats excluded) | MVP | Badge rules preview the number and sync with the launcher. |
| NTF-14 | ◆ Prayer-time engine: times calculated on the phone from a city and method you choose. No location permission needed | v1 | Prayer engine supports multiple methods, adjustments and a gentle adhan preview. |
| NTF-15 | ◆ Push fallback for phones without Google services: UnifiedPush or a battery-guarded persistent connection | v2 | UnifiedPush support shows a status card and guided setup. |
| NTF-16 | ◆ Live progress notifications: Android 16 progress style for backup, restore, large uploads, presenting and check-in timers. Older Android uses a standard ongoing notification | v1 | Progress notifications use consistent steps and cancel actions. |
| NTF-17 | ◆ Driving mode: starts on a car Bluetooth connection or by hand. Reads messages aloud, takes voice replies, rings only priority contacts | v1 | Driving mode has a minimal UI, voice-first replies and a safe auto-reply. |
| NTF-18 | ◆ Highlights mode per group: notify only for mentions, replies and saved contacts | MVP | Highlights mode has a clear preview of what will notify. |
| NTF-19 | ◆ Focus profiles: Work, Study, Sleep, Prayer, Driving and custom. Each bundles a Hush schedule, allowed contacts and which chats show | v1 | Focus profiles can start by calendar, location-free triggers or manual and apply Status (EXP-06). |
| NTF-20 | ❖ Smart delivery: scheduled digests for low-priority chats, collapsed group bursts, and quiet notifications for chats you are actively reading elsewhere | v1 | New in v6 |
| NTF-21 | ❖ Cross-device dismiss: reading a message on one device clears its notification on the others within seconds | v1 | New in v6 |

### 7.16 Settings and customisation (SET)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| SET-01 | ★ ✦ Settings search with deep links and recent settings | MVP | Search understands synonyms in Urdu and English and shows a path breadcrumb. |
| SET-02 | ✦ Presets: Standard, Private, Maximum privacy, Low data, Battery saver. Each shows exactly what changes before you apply it | v1 | Preset diff view lists exactly what changes and can be undone. |
| SET-03 | ✦ Per-chat and per-contact overrides, with one overview of everything you overrode | v1 | Overrides overview is searchable and bulk resettable. |
| SET-04 | ✦ Settings file: export, import, and automatic inclusion in every backup | v1 | Settings file has a version, a diff preview before import and a safe rollback. |
| SET-05 | ✦ Appearance studio: theme, accent colour (12 plus custom), text size, font choice, bubble style, corner radius, density, avatar shape | MVP | Appearance studio becomes the live theme builder (SET-22) with preview on a real chat. |
| SET-06 | ✦ Alternative branded app icons | v1 | Icon variants include seasonal packs and honest launcher notes. |
| SET-07 | ✦ Gestures and quick actions: remap swipes, double-tap, long-press menu order and the composer quick-action bar | v1 | Gestures editor has a test area and conflict warnings. |
| SET-08 | ✦ Navigation: reorder or hide tabs, choose the start tab, rail or bar on large screens | v1 | Navigation editor previews layout and keeps a safe default. |
| SET-09 | ✦ Language and region: UI language, per-chat translation language, number style (Western or Eastern Arabic), Gregorian calendar with optional Hijri dates | MVP | Language settings support per-chat translation and mixed-language typing. |
| SET-10 | ✦ Sounds and haptics: per-event sounds, ringtone, haptic strength | MVP | Sounds and haptics have a preview lab. |
| SET-11 | ✦ Performance profile: automatic device tier with manual override | MVP | Performance profile explains what each tier changes and shows a live meter. |
| SET-12 | ✦ Accessibility suite: high-contrast theme, dyslexia-friendly font, colour-blind-safe palette, one-handed mode, screen-reader verbosity | v1 | Accessibility suite includes a one-tap "make it easier" wizard. |
| SET-13 | ✦ Quick Settings tiles and privacy-safe widgets (Hush, Lock Vault, Present screen). Widgets show counts, never message text | v1 | Widgets support small, medium and large with privacy-safe content. |
| SET-14 | ✦ Security centre: devices, sessions, recovery key status, alert log, vault checkup and security checkup in one place | MVP | Security centre shows a score, top risks and fix-it buttons. |
| SET-15 | ✦ About and transparency: versions, protocol version, audit report, licences, SBOM, transparency report, build hash | MVP | Transparency page links to audits and has a verify-build helper. |
| SET-16 | ✦ Experiments: opt-in early features behind flags | v1 | Experiments are labelled with risk and can be turned off instantly. |
| SET-17 | ◆ Simple mode: larger text, four big tiles, voice prompts and fewer features for first-time and older users, set up by a family member | v1 | Simple mode can be set up by a family member with a guided flow. |
| SET-18 | ◆ Digital wellbeing: local usage insights, daily limit nudges, bedtime. Nothing leaves the phone | v1 | Wellbeing insights are local, with gentle nudges and a clear data delete. |
| SET-19 | ◆ Guided tour and demo mode with sample content, so the Vault and rules can be tried before real data goes in | v1 | Demo mode uses a clearly marked sandbox and exits cleanly. |
| SET-20 | ◆ Theme packs: export and import a theme file | v1 | Theme packs include preview, signature check and contrast guard. |
| SET-21 | ◆ Launcher shortcuts: New chat, Scan QR and Record voice note. Never a Vault chat | v1 | Shortcuts can be edited, reordered and tested. |
| SET-22 | ❖ Live theme builder: pick any surface and accent, see contrast results live, auto-fix anything below WCAG AA, save as a theme pack (SET-20) | v1 | New in v6 |
| SET-23 | ❖ Automatic theme schedule: switch by time, sunset, prayer time or follow the system, per Space | v1 | New in v6 |
| SET-24 | ❖ Message and list density, with text size separate from the system font scale inside safe accessibility limits | v1 | New in v6 |
| SET-25 | ❖ Per-Space settings profiles: bundles of notification, privacy and appearance options that switch with the Space | v1 | New in v6 |
| SET-26 | ❖ Changed-settings review: a list of everything you changed from default, each with a one-line reason and a reset button | v1 | New in v6 |

### 7.17 Localisation and accessibility (LOC)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| LOC-01 | ★ English and Urdu with full right-to-left mirroring | MVP | RTL mirroring covers gestures, progress bars, charts and swipe-back; verified by RTL goldens at five widths. |
| LOC-02 | ★ Text scales to 200%; TalkBack and VoiceOver labels; WCAG AA contrast; no meaning by colour alone | MVP | Accessibility audit is automated in CI with semantic checks for every screen. |
| LOC-03 | ✦ Reduce-motion setting | MVP | Reduce-motion replaces transitions with fades and disables effects (EXP-01). |
| LOC-04 | Read messages aloud with the system voice | v1 | Read-aloud supports Urdu voices, speed and queue. |
| LOC-05 | Interface in Punjabi, Pashto and Sindhi | v2 | Languages arrive as downloadable packs with native review tags. |
| LOC-06 | ◆ Urdu typing aids: phonetic Urdu layout in the composer, Roman Urdu conversion and word suggestions from an on-device lexicon | v1 | Urdu typing aids include next-word suggestions and Roman Urdu mapping learned on device. |
| LOC-07 | ◆ Hearing and vision suite: flash and vibration call alerts, per-contact haptic patterns, TalkBack custom actions on messages, switch access support, large-print reading mode | v1 | Hearing and vision suite has a setup wizard and per-contact patterns. |
| LOC-08 | ◆ Interface in Saraiki and Balochi, with community translation review | v2 | Community translation uses a review workflow with versioned packs. |
| LOC-09 | ❖ Ramadan mode: Sehri and Iftar reminders from the prayer engine, Hush at Taraweeh, greeting packs and quiet defaults | v1 | New in v6 |
| LOC-10 | ❖ Hijri calendar and Islamic events: optional Hijri date in chat headers and reminders for Eid and other dates, with a note that moon sighting differs by region | v1 | New in v6 |
| LOC-11 | ❖ Qibla compass computed on the phone from sensors and an offline model, with no location upload | v1 | New in v6 |
| LOC-12 | ❖ Poetry and verse cards: share a couplet or a verse as a card with correct Nastaliq or Arabic typography. Text only from verified, licensed sources | v1 | New in v6 |
| LOC-13 | ❖ Pakistani formats: CNIC masking, local mobile number formats, rupee amounts in Urdu words and local date styles | v1 | New in v6 |
| LOC-14 | ❖ Assistive technology suite: Switch Access and Braille display tested, a TalkBack actions menu on every message, and haptic captions in calls | v1 | New in v6 |
| LOC-15 | ❖ More languages: Arabic, Persian, Hindi, Bengali, Turkish and Indonesian interfaces as downloadable packs | v2 | New in v6 |

### 7.18 Low-end and weak-network mode (NET)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| NET-01 | ★ Lite UI profile | MVP | Lite UI removes blur, shadows and animations with a fast path for lists. |
| NET-02 | ★ Data saver and image quality caps | MVP | Data saver shows estimated savings and caps image quality adaptively. |
| NET-03 | ★ Resumable uploads and sync that survives dropped connections | MVP | Uploads resume across app kills with checksum verification. |
| NET-04 | Network diagnostics in Settings > Advanced, real measurements only | v1 | Diagnostics shows real measurements and a one-tap share of results. |
| NET-05 | Storage manager: clear media by chat | MVP | Storage manager shows by chat with safe clear and preview. |
| NET-06 | Waiting-to-send queue view ("3 messages waiting") | MVP | Queue view supports reorder, cancel and send-now. |
| NET-07 | Connect through your own proxy | v1 | Proxy settings validate and fall back automatically. |
| NET-08 | ◆ Nearby messaging: short text and voice notes over Bluetooth and Wi-Fi Direct when the network is down, relayed through nearby Sargoshi phones, end to end encrypted. No media relaying | v2 | Nearby messaging uses a rate cap and a visible radio indicator. |
| NET-09 | ◆ Connection resilience: transport fallbacks (WebSocket over 443, QUIC, long polling), signed shareable proxy links and bridge-list updates. No domain fronting | v1 | Fallback transports are selected automatically with a status chip. |
| NET-10 | ◆ Outage mode: when the network is down, show the likely cause class, the retry plan and the options (proxy link, Nearby) | v1 | Outage mode shows likely cause class and offline actions. |
| NET-11 | ◆ Data usage monitor: per feature (messages, media, calls, presenting, backup) and per network, with a monthly cap alert | MVP | Data monitor charts by feature and gives monthly caps with alerts. |
| NET-12 | ◆ Preview size before send: shows the size before and after compression and lets you choose | v1 | Size preview shows before/after and a quality slider. |
| NET-13 | ◆ Background data and battery guard: a budget for background sync with adaptive behaviour | v1 | Background budget shows a daily allowance and adaptive behaviour. |

### 7.19 Operations (ADM)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| ADM-01 | ★ Abuse dashboard | MVP | Abuse dashboard is access-controlled with audit trails and anonymised metrics. |
| ADM-02 | Feature flags | MVP | Flags are typed, versioned and testable with a kill-switch path (PRF-14). |
| ADM-03 | Content-free analytics, opt-in | MVP | Analytics are opt-in with a visible sample of what is sent. |
| ADM-04 | Support tooling | MVP | Support tooling never exposes content and logs every access. |
| ADM-05 | Transparency report generator | MVP | Transparency generator publishes machine-readable stats. |
| ADM-06 | Help and safety centre inside the app | MVP | Help centre is searchable offline with Urdu content. |
| ADM-07 | Service status banner | v1 | Status banner links to a public status page and can be dismissed per incident. |
| ADM-08 | ◆ Verified update channel for direct APK downloads: signed update manifest, in-app update check, signature fingerprint shown | v1 | Update channel shows signature fingerprint and release notes with checksums. |
| ADM-09 | ◆ Reproducible builds and a public guide to verify a build | v2 | Reproducible build guide includes a verification script. |
| ADM-10 | ◆ In-app feedback with a redacted diagnostics bundle the person reviews before sending | MVP | Feedback bundle preview is line-by-line redacted and optional. |
| ADM-11 | ◆ What’s new cards with a switch to turn them off | v1 | What is new cards are brief, skippable and honour reduce motion. |
| ADM-12 | ❖ Public changelog and in-app "What changed in security" notes in plain Urdu and English with every release | v1 | New in v6 |
| ADM-13 | ★ ❖ Developer handover pack: living STATUS, VERIFICATION and CODEMAP files, regenerated by tools, so any new session continues without reading the whole codebase | MVP | New in v6 |

### 7.20 Growth and migration (GRW)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| GRW-01 | ✦ Import WhatsApp chat exports (text with media) on the phone | v1 | WhatsApp import previews chats, dates and media before importing and keeps timestamps. |
| GRW-02 | ✦ Import Telegram exports (JSON) | v1 | Telegram import supports folders and media mapping. |
| GRW-03 | ★ ✦ Invite cards, links and QR with deep links that open the right chat after install | MVP | Invite cards are shareable images with a QR and a deferred deep link. |
| GRW-04 | ✦ Switch kit: checklist to move your circle, and a group-move announcement template | v1 | Switch kit checklist tracks progress and has a copyable announcement in Urdu. |
| GRW-05 | ✦ Share to Sargoshi from any app and Direct Share targets (Vault chats excluded) | MVP | Share targets list recent chats and Spaces and exclude Vault. |
| GRW-06 | ✦ Find friends privately: contact matching that never uploads your address book | v2 | Private contact matching uses private set intersection and never uploads the address book. |
| GRW-07 | ◆ Public username page: a web landing page with a safe install fallback and no tracking | v1 | Landing page is static, fast and has a safe install fallback. |
| GRW-08 | ◆ Group move tracker: bulk-invite a group to a new Sargoshi group and see who has joined | v1 | Move tracker shows joined count only, with reminders. |
| GRW-09 | ❖ Import from Facebook Messenger (JSON) and Viber exports on the phone, mapped like the WhatsApp import | v1 | New in v6 |

### 7.21 Desktop, web and large screens (DSK)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| DSK-01 | ✦ Windows desktop app as a linked device | v2 | Windows client reuses the Rust core, supports keyboard-first use and tray notifications. |
| DSK-02 | ✦ Web app as a linked device | v2 | Web client uses a WASM core and IndexedDB with explicit security caveats. |
| DSK-03 | ✦ Tablet and foldable layouts | v1 | Tablet layouts use three panes with drag and drop. |
| DSK-04 | ✦ Present a desktop window or monitor from the desktop app | v2 | Desktop presenting offers window and monitor pickers with preview. |
| DSK-05 | ◆ Wear OS companion: notification actions, quick replies and the Hush toggle. No Vault | v2 | Wear OS offers quick replies, Hush toggle and voice reply. |
| DSK-06 | ◆ Android Auto: read aloud and voice reply, tied to Driving mode. No Vault | v2 | Android Auto reads and replies by voice with safe layouts. |
| DSK-07 | ◆ Keyboard, mouse and Chromebook support: hover, right-click menus, shortcuts | v1 | Keyboard shortcuts are discoverable via a cheat sheet and command palette. |
| DSK-08 | ❖ iOS app from the same Flutter and Rust core, with CallKit, APNs and Keychain-backed keys | v2 | New in v6 |
| DSK-09 | ❖ Linux desktop app as a linked device | v2 | New in v6 |
| DSK-10 | ❖ macOS desktop app as a linked device | v2 | New in v6 |
| DSK-11 | ❖ Multi-window and drag and drop on tablets and desktop: pop a chat into its own window and drag files between panes and other apps | v1 | New in v6 |
| DSK-12 | ❖ Apple Watch companion with quick replies and the Hush toggle (needs the iOS app) | v2 | New in v6 |

### 7.22 Speed, size and battery (PRF)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| PRF-01 | ★ ❖ Performance budgets as code: cold start, frame time, memory, install size, battery and data, measured on three reference phones; CI fails the build when a budget regresses ("perf gate") | MVP | New in v6 |
| PRF-02 | ★ ❖ Off-main-thread architecture: crypto, database, media, parsing and network run in isolates or native threads. A lint forbids blocking calls on the UI isolate | MVP | New in v6 |
| PRF-03 | ★ ❖ Instant start: first frame under 400 ms on a T2 phone from a cached shell, the chat list hydrates progressively, baseline profiles and ahead-of-time warm-up ship in release builds | MVP | New in v6 |
| PRF-04 | ★ ❖ Windowed lists: chat list and message list are cursor-paged and virtualised, so a 100,000-message chat scrolls at the screen refresh rate with flat memory | MVP | New in v6 |
| PRF-05 | ★ ❖ Crash-safe storage: write-ahead logging, atomic outbox writes, a daily integrity check, automatic repair from the latest backup, and migration tests against frozen golden databases | MVP | New in v6 |
| PRF-06 | ★ ❖ Never lose a typed word: the composer journals every edit within 300 ms; after a crash or kill it restores text, reply target and attachments | MVP | New in v6 |
| PRF-07 | ★ ❖ Crash-loop breaker and Safe mode: after 3 crashes in 5 minutes the app starts with extras off, keeps messages readable, and offers a redacted diagnostics bundle | MVP | New in v6 |
| PRF-08 | ★ ❖ Error containment: every screen sits in an error boundary, a failed widget shows a retry card instead of a red screen, and native and FFI errors map to typed results | MVP | New in v6 |
| PRF-09 | ❖ Jank and ANR watchdog: main-thread stalls over 100 ms are recorded locally with a stack (sent only if you opt in), and thresholds are enforced in CI traces | v1 | New in v6 |
| PRF-10 | ❖ Media pipeline caches with memory-pressure handling: decoded image cache sized by device tier, thumbnails first, release on trim-memory, hardware decode preferred | v1 | New in v6 |
| PRF-11 | ❖ Lean wire protocol: binary framing, zstd for text and metadata, batching, delta sync, and HTTP/3 or QUIC where available, measured on 2G and 3G profiles | v1 | New in v6 |
| PRF-12 | ❖ Battery guard audit: a wakelock and alarm budget per feature, Doze and App Standby tests, all background work through the platform scheduler | v1 | New in v6 |
| PRF-13 | ❖ Chaos and soak suite: kill during write, flapping network, full storage, clock skew, low battery, and a 24-hour soak with 10,000 messages on every release candidate | v1 | New in v6 |
| PRF-14 | ❖ Signed remote kill-switches: any feature can be switched off from the server without an update, with a safe fallback. A switch can only disable, never enable, a local-only feature | v1 | New in v6 |
| PRF-15 | ❖ Staged rollouts with automatic halt: 1%, 5%, 25%, 100%, gated on crash-free sessions and message-send success | v1 | New in v6 |
| PRF-16 | ❖ Install size budget: base install under 40 MB, per-ABI splits, models and fonts as optional packs, dead-code and asset audits in CI | v1 | New in v6 |
| PRF-17 | ❖ Performance HUD (debug and opt-in): frame times, memory, database time, queue depth and network round trip, with no message content | v1 | New in v6 |
| PRF-18 | ❖ Property-based and deterministic-replay tests for sync, ordering and idempotency (15.5): thousands of randomised histories must converge to the same state | v1 | New in v6 |

### 7.23 Spaces: one app for chat, work and family (SPC)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| SPC-01 | ❖ Spaces: Personal, Work, Family, School and custom. Each has its own folders, notification profile, lock, accent colour and chat list, with a quick switch in the top bar. A chat can belong to more than one Space | v1 | New in v6 |
| SPC-02 | ❖ Today: an optional home view of what needs you now: needs-reply, reminders, events, missed calls, birthdays and scheduled sends. Built on the phone from local data only | v1 | New in v6 |
| SPC-03 | ❖ Command palette: pull down on the chat list or press Ctrl K to jump to any chat, setting, action or message. It learns your recent actions on the phone only | v1 | New in v6 |
| SPC-04 | ❖ Tasks: turn any message into a task with a due date and reminder, keep lists and checklists per Space. Stored encrypted on the device and in backups | v1 | New in v6 |
| SPC-05 | ❖ Contact hub: everything with one person in one place: shared photos, links, files, voice notes, events, tasks and notes, with search inside it | v1 | New in v6 |
| SPC-06 | ❖ Birthdays and occasions: dates a contact chooses to share, reminders and greeting suggestions, all computed on the phone | v1 | New in v6 |
| SPC-07 | ❖ Calendar view: scheduled messages, events, calls and reminders in one calendar, with ICS export and import | v1 | New in v6 |
| SPC-08 | ❖ Snippets: personal text shortcuts such as /addr that expand as you type, with variables like {name}, synced encrypted between your devices | v1 | New in v6 |

### 7.24 Expression and identity (EXP)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| EXP-01 | ❖ Message effects: confetti, balloons, hearts, a soft whisper fade and Eid lanterns, played once per message, optional keyword triggers, and always off under reduce-motion or battery saver | v1 | New in v6 |
| EXP-02 | ❖ Animated stickers and emoji (Lottie, WebP, APNG) with playback capped by device tier and paused on battery saver | v1 | New in v6 |
| EXP-03 | ❖ Sticker packs: create, share and install by link, up to 120 stickers a pack, synced between your devices and searchable by meaning | v1 | New in v6 |
| EXP-04 | ❖ Ink messages: draw or handwrite and send as an image or a short replayable stroke animation, with pressure and palm rejection | v1 | New in v6 |
| EXP-05 | ❖ Emoji and sticker search by meaning in English, Urdu and Roman Urdu ("khush" finds smiling faces), with recents and skin-tone memory | v1 | New in v6 |
| EXP-06 | ❖ Status: a short status with emoji and an end time (At work, Praying, Driving, Away), set by hand or by a Focus profile, with per-audience visibility | v1 | New in v6 |
| EXP-07 | ❖ Profile cards: accent colour, banner, links and an audio recording of how to pronounce your name, each with per-field visibility | v1 | New in v6 |
| EXP-08 | ❖ Occasion themes: Ramadan, Eid, 14 August and Winter. Opt-in, expire by themselves, never the default, and always contrast-checked | v1 | New in v6 |
| EXP-09 | ❖ Nastaliq message style: show Urdu text in Nastaliq with correct line height, per chat or everywhere, with a Naskh fallback for small sizes | v1 | New in v6 |
| EXP-10 | ❖ Avatar maker: build an illustrated avatar on the phone for your profile or your stickers | v2 | New in v6 |
| EXP-11 | ❖ Shared chat theme: two people can agree on a wallpaper, accent and bubble style that both see. Either can switch it off | v1 | New in v6 |
| EXP-12 | ❖ Greeting cards: Eid, birthday, condolence and congratulation templates with Urdu calligraphy, rendered on the phone and sent as an image | v1 | New in v6 |

### 7.25 Version 2: bots and mini-apps (BOT)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| BOT-01 | Bot API and webhooks | v2 | Bot API has scoped tokens, rate limits and a test console. |
| BOT-02 | Mini-app container for polls, tools and services | v2 | Mini-apps run in a sandboxed webview with a permission sheet. |
| BOT-03 | ◆ Bot permission labels: every bot declares which messages it can read | v2 | Permission labels show on the bot profile and chat header. |
| BOT-04 | ◆ Rules on my phone: if-then automation (auto-reply, auto-archive, remind) that runs locally and gives no bot access to messages | v1 | Local rules have a visual builder, test mode and activity log. |

### 7.26 Version 2: payments (PAY)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| PAY-01 | Wallet and transfers through licensed local partners. Needs regulatory approval first | v2 | Wallet integration is partner-led and compliance-first. |
| PAY-02 | ◆ Payment request cards with deep links to local payment apps. Sargoshi holds no money and takes no custody. Needs a legal and technical review | v2 | Payment cards deep-link to local apps and never touch funds. |

### 7.27 Version 2: business (BIZ)

| ID | Feature | Phase | v6 upgrade |
|---|---|---|---|
| BIZ-01 | Verified business profile and catalogue | v2 | Business profiles include catalogue and verified badge via domain proof. |
| BIZ-02 | Quick replies | v2 | Quick replies support variables and multilingual templates. |
| BIZ-03 | Business hours and away message | v2 | Away message supports schedules and exceptions. |
| BIZ-04 | API for shops and schools | v2 | API supports webhooks, templates and rate limits. |
| BIZ-05 | ◆ Verified official accounts through domain proof | v2 | Official accounts show proof and a clear badge. |
