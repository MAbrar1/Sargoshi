## 16. Screens and copy

### 16.1 Navigation

Compact: bottom bar with **Chats, Moments, Calls, You**, and the Vault reachable from You (or from the logo gesture if hidden). Medium and expanded: a navigation rail with the same items. The AI assistant is not a tab: it lives in the composer, the long-press menu and Settings > AI. The full map, rules, route table and deep links are in Section 6.12.


### 16.2 Screen inventory

253 screens, each with a route (deep links in `docs/spec-data/routes.csv`). Figures show the key screens; every screen is specified as text here and in Section 6.11.

**Built in P06**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-001 | Welcome (3 pages) | `/welcome` | Fig10 16.3 |
| SCR-002 | Sign-up: phone or email | `/signup` | ACC-01 |
| SCR-003 | Verify code | `/signup/verify` | ACC-01 |
| SCR-004 | Choose username | `/signup/username` | ACC-01 |
| SCR-005 | Age gate (date of birth) | `/signup/age` | ACC-21 |
| SCR-006 | Secure setup | `/setup` | 16.5 |
| SCR-007 | App lock setup and gate | `/lock` | PRV-14 |
| SCR-008 | Recovery key: show, print kit, quiz | `/you/recovery` | ACC-13 BKP-18 |
| SCR-009 | Add a friend (QR, link, scan) | `/add` | ACC-02 GRW-03 |
| SCR-010 | Public profile preview /u/{username} | `/u/{username}` | ACC-02 |
| SCR-011 | Linked devices list | `/you/devices` | ACC-03 ACC-04 |
| SCR-012 | Link a new device (QR) | `/you/devices/link` | ACC-03 |
| SCR-013 | New-device approval sheet | `sheet` | ACC-12 |
| SCR-014 | Device detail, rename, sign out, remote wipe | `/you/devices/{id}` | ACC-04 ACC-16 |
| SCR-015 | Profile and field visibility | `/you/profile` | ACC-06 |
| SCR-016 | Contact link and QR manager | `/you/links` | ACC-14 |
| SCR-017 | Registration lock PIN | `/security/reglock` | ACC-09 |
| SCR-018 | Passkeys and security keys | `/security/passkeys` | ACC-07 ACC-20 |
| SCR-019 | Multi-account switcher | `sheet` | ACC-08 |
| SCR-020 | Username change | `/you/username` | ACC-10 |
| SCR-021 | Inactive account manager | `/security/inactive` | ACC-18 |
| SCR-022 | Request my data | `/you/data-request` | ACC-15 |
| SCR-023 | Delete account | `/you/delete` | ACC-05 |
| SCR-201 | Status picker | `sheet` | EXP-06 |
| SCR-202 | Profile card and share card editor | `/you/card` | EXP-07 ACC-22 |

**Built in P07A**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-024 | Chat list | `/chats` | Fig6 |
| SCR-025 | Chat | `/chats/{chatId}` | Fig4 6.11 |
| SCR-026 | Message long-press menu | `sheet` | 16.3 |
| SCR-027 | Reaction picker | `sheet` | MSG-02 |
| SCR-028 | Forward picker | `sheet` | MSG-04 |
| SCR-029 | Search in chat | `sheet` | MSG-10 |
| SCR-030 | Global search | `overlay` | MSG-10 |
| SCR-031 | Chat info | `/chats/{chatId}/info` | 6.12 |
| SCR-032 | Chat media gallery | `/chats/{chatId}/media` | MED-06 |
| SCR-033 | Message info | `sheet` | MSG-13 |
| SCR-034 | Waiting-to-send queue | `/chats/queue` | NET-06 |
| SCR-035 | Folders manager | `/chats/folders` | ORG-02 |
| SCR-036 | Archived chats | `/chats/archived` | ORG-01 |
| SCR-037 | Starred messages | `/chats/starred` | ORG-03 |
| SCR-038 | Saved Messages | `/chats/saved` | ORG-04 |
| SCR-039 | Personas manager | `/you/personas` | PER-01 PER-02 |

**Built in P07B**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-040 | Message rules sheet | `/chats/{chatId}/rules` | RSL-01 RSL-02 |
| SCR-041 | What this does and does not stop | `sheet` | RSL-03 |
| SCR-042 | Whisper Send gesture | `gesture` | MSG-17 |
| SCR-043 | Scheduled and repeating messages | `/chats/{chatId}/scheduled` | MSG-11 MSG-27 |
| SCR-044 | Thread view | `/chats/{chatId}/thread/{msgId}` | MSG-25 |
| SCR-045 | Saved collections | `/chats/collections` | MSG-26 |
| SCR-046 | Advanced search filters | `overlay` | MSG-22 |
| SCR-047 | Edit history sheet | `sheet` | MSG-24 |
| SCR-048 | Keep this message consent | `sheet` | MSG-23 |
| SCR-049 | Bulk select bar | `bar` | MSG-31 |
| SCR-050 | Smart folders editor | `/chats/folders/smart` | ORG-10 |
| SCR-051 | Needs-reply markers | `chat-list` | ORG-12 |
| SCR-052 | Text sticker maker and custom reactions | `sheet` | MSG-28 MSG-29 |
| SCR-187 | Space switcher | `sheet` | SPC-01 |
| SCR-188 | Space editor | `/spaces/{id}` | SPC-01 |
| SCR-189 | Today | `/today` | SPC-02 |
| SCR-190 | Command palette | `overlay` | SPC-03 |
| SCR-191 | Tasks | `/tasks` | SPC-04 |
| SCR-192 | Task detail | `sheet` | SPC-04 |
| SCR-195 | Calendar view | `/calendar` | SPC-07 |
| SCR-196 | Snippets manager | `/settings/snippets` | SPC-08 |
| SCR-205 | Shared chat theme proposal | `sheet` | EXP-11 |
| SCR-206 | Broadcast lists | `/chats/broadcast` | MSG-32 |
| SCR-207 | Peek preview | `overlay` | MSG-34 |
| SCR-208 | Audience lists manager | `/chats/lists` | ORG-16 |
| SCR-209 | Bulk chat action bar | `bar` | ORG-14 |
| SCR-210 | Clean-up rules | `/settings/chats/cleanup` | ORG-15 |

**Built in P07C**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-053 | Trust screen (safety number, QR) | `/chats/{chatId}/trust` | SAF-09 14.2 |
| SCR-054 | Key-change banner and sheet | `banner` | ALR-02 |
| SCR-055 | Requests inbox | `/requests` | SAF-03 |
| SCR-056 | Disappearing timer sheet | `sheet` | PRV-01 |
| SCR-057 | Privacy settings pages | `/settings/privacy` | PRV-02 PRV-03 PRV-09 |
| SCR-058 | Report flow | `sheet` | SAF-01 SAF-02 |
| SCR-059 | Block list | `/settings/privacy/blocked` | SAF-01 |
| SCR-060 | Appeal flow | `/appeal` | SAF-06 |
| SCR-061 | Child safety standards page | `/help/csae` | SAF-05 |
| SCR-229 | Username privacy | `/settings/privacy/username` | PRV-21 |
| SCR-230 | Metadata shield | `/settings/privacy/metadata` | PRV-22 |
| SCR-231 | Hardware key unlock | `/security/hardware-key` | PRV-24 |

**Built in P08**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-062 | Camera | `/camera` | MED-01 |
| SCR-063 | Media compose preview and quality | `sheet` | MED-07 NET-12 |
| SCR-064 | Photo editor | `/edit` | MED-12 |
| SCR-065 | Document scanner | `/scan` | MED-15 |
| SCR-066 | Video trim and compress | `/video/trim` | MED-16 |
| SCR-067 | Voice recorder and player | `inline` | MED-03 MED-19 |
| SCR-068 | Media viewer | `/viewer` | MED-01 MED-04 |
| SCR-069 | Shared albums | `/chats/{chatId}/albums` | MED-17 |
| SCR-070 | Location and arrival share | `sheet` | MED-11 MED-22 |
| SCR-071 | GIF and sticker picker | `sheet` | MED-09 MED-10 |
| SCR-072 | Video note recorder | `inline` | MED-18 |
| SCR-193 | Contact hub | `/contacts/{id}/hub` | SPC-05 |
| SCR-197 | Message effects picker | `sheet` | EXP-01 |
| SCR-198 | Sticker pack manager | `/stickers` | EXP-03 |
| SCR-199 | Sticker pack creator | `/stickers/new` | EXP-03 |
| SCR-200 | Ink canvas | `/chats/{chatId}/ink` | EXP-04 |
| SCR-204 | Greeting card maker | `/cards` | EXP-12 |
| SCR-211 | Editor Pro | `/editor` | MED-25 |
| SCR-212 | Memories | `/memories` | MED-28 |
| SCR-213 | Multi-select composer | `sheet` | MED-30 |
| SCR-214 | Audio player | `/player` | MED-29 |
| SCR-215 | Sandboxed viewer | `/viewer/sandbox` | PRV-23 |
| SCR-216 | Verse and poetry cards | `/cards/verse` | LOC-12 |

**Built in P09**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-073 | Notification centre and alert history | `/alerts` | NTF-08 |
| SCR-074 | Alert sheet (Critical) | `sheet` | 11.7 |
| SCR-075 | Hush mode | `/settings/notifications/hush` | NTF-04 |
| SCR-076 | Priority contacts | `/settings/notifications/priority` | NTF-11 |
| SCR-077 | Notification health check | `/settings/notifications/health` | NTF-07 |
| SCR-078 | Focus profiles | `/focus` | NTF-19 Fig12 |
| SCR-079 | Prayer times settings | `/settings/notifications/prayer` | NTF-14 |
| SCR-080 | Driving mode | `/driving` | NTF-17 |
| SCR-194 | Birthdays and occasions | `/today/occasions` | SPC-06 |
| SCR-235 | Ramadan mode | `/settings/ramadan` | LOC-09 |
| SCR-236 | Qibla compass | `/qibla` | LOC-11 |
| SCR-237 | Hijri calendar and events | `/calendar/hijri` | LOC-10 |

**Built in P10**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-081 | Vault lock | `vault` | Fig7 8.8 |
| SCR-082 | Vault setup | `vault` | VLT-01 |
| SCR-083 | Vault home | `vault` | Fig7 |
| SCR-084 | Vault gallery and albums | `vault` | VLT-02 VLT-23 |
| SCR-085 | Vault viewer | `vault` | VLT-12 |
| SCR-086 | Vault files and viewer | `vault` | VLT-03 |
| SCR-087 | Vault audio | `vault` | VLT-04 |
| SCR-088 | Vault camera and recorder | `vault` | VLT-09 |
| SCR-089 | Vault import and remove originals | `vault` | VLT-10 |
| SCR-090 | Vault export | `vault` | VLT-11 |
| SCR-091 | Vault chats | `vault` | VLT-06 |
| SCR-092 | Vault trash | `vault` | VLT-19 |

**Built in P11**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-093 | Vault notes and editor | `vault` | VLT-05 |
| SCR-094 | Vault contacts | `vault` | VLT-07 |
| SCR-095 | ID wallet | `vault` | VLT-08 |
| SCR-096 | Decoy and duress setup | `vault` | VLT-15 VLT-16 |
| SCR-097 | Disguise and hidden entry | `/settings/vault/disguise` | VLT-17 |
| SCR-098 | Intruder log | `vault` | VLT-18 |
| SCR-099 | Vault storage manager | `vault` | VLT-25 |
| SCR-100 | Vault checkup | `vault` | VLT-26 |
| SCR-101 | Footprint scan | `vault` | VLT-27 |

**Built in P13**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-102 | Backup dashboard | `/backup` | Fig8 BKP-14 |
| SCR-103 | Destinations setup | `/backup/destinations` | BKP-01 BKP-02 BKP-03 |
| SCR-104 | Versions list | `/backup/versions` | BKP-05 |
| SCR-105 | Scope and schedule | `/backup/scope` | BKP-06 BKP-07 |
| SCR-106 | Recovery key manager | `/backup/key` | BKP-04 BKP-16 |
| SCR-107 | Restore wizard and progress | `/backup/restore` | BKP-10 |
| SCR-108 | Restore drill result | `/backup/drill` | BKP-09 |
| SCR-109 | Export chats | `/backup/export` | BKP-13 |
| SCR-110 | Import from WhatsApp and Telegram | `/backup/import` | GRW-01 GRW-02 |
| SCR-111 | Phone-to-phone transfer | `/backup/transfer` | BKP-11 |
| SCR-112 | Storage forecast and smart storage | `/backup/storage` | BKP-15 BKP-19 |
| SCR-113 | Vault backup and restore | `/backup/vault` | BKP-08 |

**Built in P14A**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-114 | Create group | `/groups/new` | GRP-01 |
| SCR-115 | Group info, members, roles | `/chats/{chatId}/info` | GRP-01 GRP-14 |
| SCR-116 | Join links and approvals | `sheet` | GRP-04 GRP-08 |
| SCR-117 | Admin log | `/chats/{chatId}/admin-log` | GRP-09 |
| SCR-118 | Events and RSVP | `/chats/{chatId}/events` | GRP-10 |
| SCR-119 | Polls | `sheet` | MSG-16 |
| SCR-120 | Slow mode, announcement-only, mentions | `sheet` | GRP-06 GRP-07 GRP-13 |
| SCR-121 | Ban list and timed mute | `sheet` | GRP-19 |
| SCR-226 | Shared expenses | `/groups/{id}/expenses` | GRP-26 |
| SCR-227 | Group roles editor | `/groups/{id}/roles` | GRP-27 |
| SCR-228 | Admin digest | `/groups/{id}/digest` | GRP-29 |

**Built in P14B**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-122 | Community | `/communities/{id}` | GRP-15 Fig12 |
| SCR-123 | Broadcast channel | `/chats/{chatId}` | GRP-05 |
| SCR-124 | Captcha and welcome | `sheet` | GRP-16 |
| SCR-125 | Auto-moderation rules | `sheet` | GRP-17 |
| SCR-126 | Ownership succession | `sheet` | GRP-18 |
| SCR-127 | Group templates | `sheet` | GRP-21 |
| SCR-128 | Moments feed | `/moments` | MOM-01 |
| SCR-129 | Moment viewer and creator | `/moments/new` | MOM-01 MOM-06 |
| SCR-130 | Close friends and highlights | `/moments/friends` | MOM-04 MOM-07 |
| SCR-222 | Channel comments | `/channels/{id}/post/{pid}/comments` | GRP-22 |
| SCR-223 | Channel insights | `/channels/{id}/insights` | GRP-23 |
| SCR-224 | Public directory | `/discover` | GRP-24 |
| SCR-225 | Channel post scheduler | `/channels/{id}/queue` | GRP-28 |

**Built in P15**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-131 | Call history | `/calls` | CAL-04 |
| SCR-132 | Call screen | `/calls/{callId}` | Fig8 CAL-01 CAL-02 |
| SCR-133 | Incoming call (Telecom) | `native` | CAL-03 |
| SCR-134 | Join by link and lobby | `/j/{token}` | CAL-09 CAL-15 |
| SCR-135 | Scheduled calls | `/calls/scheduled` | CAL-18 |
| SCR-136 | Missed-call message | `sheet` | CAL-17 |
| SCR-137 | Audio routing sheet | `sheet` | CAL-25 |
| SCR-138 | In-call chat and reactions | `sheet` | CAL-11 CAL-12 |
| SCR-217 | Large group call grid | `/calls/{id}` | CAL-26 CAL-28 |
| SCR-218 | Call recording consent | `sheet` | CAL-27 |
| SCR-219 | Push-to-talk | `/calls/ptt/{chatId}` | CAL-30 |
| SCR-220 | Favourites and speed dial | `/calls/favourites` | CAL-34 |
| SCR-221 | Breakout rooms | `sheet` | CAL-31 |

**Built in P16**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-139 | Present sheet | `overlay` | Fig8 9.3 |
| SCR-140 | Presenter bar and floating control | `overlay` | SHR-08 |
| SCR-141 | Whiteboard | `/calls/{callId}/whiteboard` | SHR-06 |
| SCR-142 | Presenter notes and timer | `overlay` | SHR-15 |
| SCR-143 | Audience controls | `sheet` | SHR-11 |

**Built in P17**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-144 | AI sheet | `sheet` | Fig9 10.4 |
| SCR-145 | AI and models | `/ai` | AI-24 |
| SCR-146 | Catch me up | `sheet` | AI-04 |
| SCR-147 | Translate and rewrite sheets | `sheet` | AI-01 AI-07 |
| SCR-148 | Scam and OTP guard sheets | `sheet` | AI-11 AI-35 |
| SCR-149 | Redact assist | `sheet` | AI-29 |
| SCR-242 | Ask everything | `/ask` | AI-37 |
| SCR-243 | Assistant | `/assistant` | AI-43 AI-59 |
| SCR-244 | Voice mode | `/assistant/voice` | AI-44 |
| SCR-245 | AI activity log | `/settings/ai/log` | AI-60 |
| SCR-246 | Model hub and routing | `/settings/ai/models` | AI-24 AI-61 |
| SCR-247 | Study helper | `/study` | AI-64 |
| SCR-248 | Decisions and action items card | `card` | AI-42 |
| SCR-249 | Relationship notes | `/contacts/{id}/notes` | AI-56 |
| SCR-250 | Duplicate and clutter finder | `/storage/clutter` | AI-63 |

**Built in P18**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-150 | Settings home | `/settings` | Fig9 13.1 |
| SCR-151 | Settings group pages (14) | `/settings/{group}` | 13.3 |
| SCR-152 | Settings search and changed settings | `overlay` | SET-01 |
| SCR-153 | Preset diff and undo | `sheet` | SET-02 |
| SCR-154 | Overrides overview | `/settings/overrides` | SET-03 |
| SCR-155 | Security centre | `/security` | SET-14 |
| SCR-156 | Privacy checkup | `/security/privacy-checkup` | PRV-10 |
| SCR-157 | Lockdown mode | `/security/lockdown` | PRV-17 Fig12 |
| SCR-158 | Appearance studio | `/settings/appearance` | SET-05 |
| SCR-159 | Gestures, navigation, theme packs | `/settings/appearance/*` | SET-07 SET-08 SET-20 |
| SCR-160 | Simple mode | `/simple` | SET-17 Fig12 |
| SCR-161 | Digital wellbeing | `/settings/wellbeing` | SET-18 |
| SCR-162 | Guided tour and demo mode | `/tour` | SET-19 |
| SCR-163 | Accessibility pages | `/settings/accessibility` | SET-12 LOC-07 |
| SCR-164 | Alternative icons and shortcuts | `/settings/appearance/icons` | SET-06 SET-21 |
| SCR-165 | Rules on my phone | `/settings/automation` | BOT-04 |
| SCR-166 | About and transparency | `/settings/about` | SET-15 |
| SCR-203 | Occasion themes | `/settings/appearance/occasions` | EXP-08 |
| SCR-238 | Theme builder | `/settings/appearance/builder` | SET-22 |
| SCR-239 | Theme schedule | `/settings/appearance/schedule` | SET-23 |
| SCR-240 | Changed settings review | `/settings/changed` | SET-26 |
| SCR-241 | Per-Space profiles | `/settings/spaces` | SET-25 |

**Built in P19**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-167 | Data usage | `/data` | NET-11 Fig12 |
| SCR-168 | Network diagnostics and outage mode | `/settings/advanced/network` | NET-04 NET-10 |
| SCR-169 | Proxy link opener | `sheet` | NET-07 NET-09 |
| SCR-170 | Update available | `sheet` | ADM-08 |
| SCR-171 | Help and safety centre | `/help` | ADM-06 |
| SCR-172 | Send feedback | `/feedback` | ADM-10 |
| SCR-173 | What is new cards | `card` | ADM-11 |
| SCR-174 | Storage manager | `/settings/storage` | NET-05 |
| SCR-175 | Switch kit and group move tracker | `/switch` | GRW-04 GRW-08 |
| SCR-176 | What Sargoshi knows about you | `/settings/privacy/knows` | PRV-13 |
| SCR-186 | Performance HUD overlay | `overlay` | PRF-17 |

**Built in P20**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-177 | SOS | `/safety/sos` | SAF-14 |
| SCR-178 | Check-in timer | `/safety/checkin` | SAF-11 |
| SCR-179 | Local help directory | `/safety/help` | SAF-15 |
| SCR-180 | QR scanner with safety check | `/scan-qr` | SAF-17 |
| SCR-181 | Restrict and keyword filters | `sheet` | SAF-16 |
| SCR-232 | Trusted circle | `/security/circle` | SAF-18 |
| SCR-233 | Intimate-image abuse help | `/safety/image-abuse` | SAF-19 |
| SCR-234 | Safety Academy | `/safety/academy` | SAF-20 |

**Built in P22**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-182 | Tablet and desktop three panes | `adaptive` | Fig11 DSK-03 |
| SCR-183 | Right-to-left variants of all screens | `adaptive` | Fig13 |
| SCR-251 | Multi-window and drag and drop | `adaptive` | DSK-11 |

**Built in P05**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-184 | Safe mode screen | `/safe-mode` | PRF-07 |
| SCR-185 | Database repair progress | `/repair` | PRF-05 |

**Built in P21B**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-252 | Desktop shell (Linux, Windows) | `desktop` | DSK-01 DSK-09 |

**Built in P00**

| ID | Screen | Route | Refs |
|---|---|---|---|
| SCR-253 | Developer handover pack viewer | `tools` | ADM-13 |

### 16.3 Core copy table (English source text)

| Where | Text |
| --- | --- |
| Welcome 1 | **Private by default.** Only you and the people you message can read your chats. |
| Welcome 2 | **Your language, your way.** Use English or Urdu. Type in Roman Urdu and convert it any time. |
| Welcome 3 | **No contact upload.** Find people by username or QR code. Your contacts stay on your phone. |
| Secure setup | "Protect your account" · **Turn on app lock** · **Save your recovery key** · **Set up your Vault** · "Skip for now" · "We'll remind you in 3 days." |
| Primary buttons | Continue · Get started · Verify code · Create username |
| Sign-up | "Enter your phone number or email" · "We sent a 6-digit code to {contact}" · "Choose a username" · "That username is taken. Try another." |
| Chat list empty | "No chats yet" / "Add a friend by username or scan their QR code." / **Add a friend** |
| Message states | Sending · Sent · Delivered · Read · "Not sent. Tap to try again." |
| Undo | "Message sent" · **Undo** (5 seconds) |
| Message menu | Reply · React · Copy · Forward · Edit · Star · Pin · Remind me · Translate · Rules · Delete |
| Rules sheet | "Message rules" · Allow forwarding · Allow copying · Hide from search and AI · Expire after · "Rules are respected by Sargoshi. They can't stop screenshots or a camera pointed at a screen." |
| Delete dialog | "Delete this message?" · **Delete for everyone** · **Delete for me** · Cancel |
| Requests | "Message requests" · "{name} wants to message you." · Accept · Delete · Block · Report |
| Safety number | "Safety number" · "Compare these numbers or scan the code to confirm your chat is private." · **Mark as verified** |
| Key change (ALR-02) | "Safety number changed" / "{name}'s safety number changed. This can happen when they get a new phone. Verify it before sharing anything sensitive." / **Verify** · **Continue anyway** |
| Vault lock | "Your Vault" · "Enter your PIN" · "Wrong PIN. Try again in {time}." · **Use biometrics** · "Forgot PIN? Use recovery key" |
| Vault setup | "Create your Vault" · "Your Vault has its own lock. Items inside never appear in your gallery, in search, or in backups unless you choose." · **Choose PIN** · **Use a passphrase** · "A passphrase is stronger. We recommend one if your phone could be borrowed or searched." |
| Vault empty | "Nothing here yet" / "Add photos, files and notes. They stay private." / **Add to Vault** |
| Vault import | "Move to Vault" · "Remove originals from your gallery?" · **Remove originals** · **Keep originals** · "Moved {n} items. Check Google Photos and chat apps for other copies." |
| Vault export | "Export from Vault?" · "The exported file will no longer be protected by your Vault." · **Export** · Cancel |
| Vault limits | "The Vault protects what is inside Sargoshi. It can't stop a camera pointed at your screen or copies you saved elsewhere." |
| Footprint scan | "Find leftover copies" · "We'll compare your Vault with photos on this phone. Nothing leaves your phone." · **Scan** · "Found {n} copies. Remove them?" |
| Decoy | "Decoy Vault" · "A second PIN opens a Vault with content you choose." |
| Present sheet | "Present" · Entire screen · One app · File or photo · Camera · Whiteboard · Audio only · "Your phone will ask for permission each time." |
| Sharing bar | "You're sharing your screen" · **Pause** · **Stop** · "Presenter paused" · "Sharing stopped. Start again?" |
| Recording | "Recording started. Everyone in this call can see this." |
| Hush mode | "Hush mode" · "Mute everything except what matters." · Schedule · Priority contacts · "Security alerts always come through." |
| Notification health | "Notification check" · "Notifications are working." / "Notifications may be delayed on this phone." · **Fix now** |
| New device (ALR-01) | "New device linked" / "A new device was added to your account. If this wasn't you, remove it now." / **Review device** · **This wasn't me** |
| New-device approval | "Approve new device?" · "Someone is signing in as you on {device}." · **Approve** · **Don't approve** |
| Backup | "Back up your chats" · "Your recovery key unlocks your backup. We can't restore it without the key." · **Show recovery key** |
| Backup health | "Backup is healthy" · "Last backup {time}. Last restore test passed on {date}." · **Back up now** · **Test restore** |
| Restore | "Restore your chats" · "Chats first. Photos and videos continue in the background." · **Restore** |
| Drill failed | "Restore test failed" / "We couldn't read part of your backup. Back up again to fix it." / **Back up again** |
| AI settings | "AI features" · "Everything runs on this phone unless you choose Cloud." |
| AI unsupported | "Not available on this phone" · "This feature needs a newer device or a downloaded language pack." · **Learn more** |
| Cloud sheet | "Send to cloud assistant?" / "This text will leave your phone: {preview}" / **Send** · **Cancel** |
| Check-in | "Safety check-in" · "Tell me when I'm home safe in {time}" · **I'm safe** · **Add time** · "If you don't confirm, {name} gets your last shared location." |
| Errors | "No connection. Messages will send when you're back online." · "Something went wrong. Try again." · "This link has expired." · "Update Sargoshi to keep chatting." |
| Report | "Report" · "Choose what to include" · "We only receive the messages you select." |
| Account | "Delete your account?" / "Your chats and backups are removed from our servers. Copies on your own devices and in backups you control stay until you delete them." / **Delete account** · Cancel |
| Lockdown mode | "Lockdown mode" · "Strict privacy in one tap. For high-risk moments." · **Review what changes** · **Turn on** · "Nothing is deleted. You can turn it off any time." · "Lockdown reduces risk. It can’t protect a phone that is already compromised." |
| Remote wipe | "Sign out and wipe this device?" / "Chats and keys on {device} will be removed the next time it connects. Until then your app lock protects it." / **Sign out and wipe** · Cancel |
| Device-link scam | "Someone is asking to link a device" / "This request came right after a code request. If you didn’t start it, deny it." / **Deny** · **Review** |
| Focus profiles | "Focus profiles" · "Quiet time that fits your day." · "Security alerts always come through." |
| Data usage | "Data usage" · "{n} GB this month" · "Wi-Fi use is not counted." · **Set monthly cap** |
| Outage | "Can’t reach Sargoshi" / "This looks like {cause}. Messages will send when you’re back online." / **See options** |
| OTP guard | "Send this?" / "This looks like a code or password. Never share codes with anyone who asks." / **Send anyway** · **Cancel** |
| Scam pack | "This looks like a {scam type}" / "Real {organisation} will never ask for your code or PIN in a chat." / **Why?** · **Report** · **Ignore** |
| Simple mode | "Good evening" · "Tap what you need." · **Messages** · **Calls** · **Photos** · **Help** · "Speak to send" |
| SOS | "Hold to send SOS" / "{name} will get your location and a short audio clip." / "This depends on your signal and battery." |
| Restrict | "Restrict {name}?" / "Their messages go to Requests. They won’t be told." / **Restrict** · Cancel |

### 16.4 Every state is designed

Empty chat list, no network, sending, failed with retry, blocked, low storage, expired link, key changed, update required, Hush mode on, AI model missing, AI unsupported, share active, share stopped, Vault locked, Vault empty, Vault importing, Vault checkup warning, backup running, backup failed, backup healthy, restore in progress, restore interrupted, first run with one suggested action.

Added in v5: Lockdown on, remote wipe pending, outage detected, proxy link opened, data cap near, update available (store and verified), Simple mode on, focus profile active, family-managed account, community join pending, nearby relay active.

### 16.5 First-run flow

Welcome (3 screens) → sign-up and username → **Secure setup** (app lock, recovery key, optional Vault, each skippable and re-offered at 3 days, 7 days and 30 days) → add your first friend (invite card, QR, link, WhatsApp import) → Chats. Target: first chat within 60 seconds and no required permission before it is useful.
