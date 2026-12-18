## 13. Settings and customisation

### 13.1 Information architecture

Settings opens to a search bar (SET-01), the **Security checkup** card, a **Simple mode** switch (SET-17) and 14 groups in a fixed order: Account and profile, Privacy, Security, Vault, Chats, Notifications, Media and storage, Calls and presenting, AI, Backup, Appearance, Language and region, Accessibility, Advanced and About. Every setting has a one-line explanation. A setting that differs from the default shows a small dot, and "Changed settings" lists them.

### 13.2 Presets (SET-02)

Applying a preset shows the exact list of changes before confirming, and can be undone once.

| Setting | Standard | Private | Maximum privacy | Low data | Battery saver |
| --- | --- | --- | --- | --- | --- |
| Read receipts and typing | On | Off | Off | On | On |
| Last seen and online | Contacts | Nobody | Nobody | Contacts | Contacts |
| Notification content | Name and text | Name only | Hidden | Name and text | Name only |
| Link previews | On | Off | Off | Off | On |
| Auto-download on mobile data | Photos | Off | Off | Off | Photos |
| Disappearing default | Off | 1 week | 1 day | Off | Off |
| Always relay calls (PRV-12) | Off | On | On | Off | Off |
| App lock | Off | On | On | Off | Off |
| Screenshot blocking | Off | Vault only | Everywhere | Off | Off |
| AI on-device features | On | On | On, no cloud | Off | Off |
| Visual effects | Per tier | Per tier | Per tier | Reduced | Minimal |
| Backup | Daily, Wi-Fi | Daily, Wi-Fi | Local only | Weekly, Wi-Fi | Weekly, charging |


### 13.3 Settings catalogue

276 settings in 14 groups. Scope: G global, C per chat, P per contact, D per device. The last column points to the feature the setting controls. ❖ is new in v6. Every setting has a default, is searchable, and can be reset on its own.

**A. Account and profile**

| ID | Setting | Options | Default | Scope | Feature |
|---|---|---|---|---|---|
| STA-01 | Name, photo, bio | Text and image | Name set at sign-up | G | ACC-06 |
| STA-02 | Who sees each profile field | Everyone, Contacts, Nobody | Contacts | G | ACC-06 |
| STA-03 | Username | Change (30-day cooldown) | As chosen | G | ACC-10 |
| STA-04 | Contact link and QR | Reset (revokes old) | Active | G | ACC-14 |
| STA-05 | Burner usernames | Create, set end date, revoke | None | G | PER-02 |
| STA-06 | Personas | Create, assign to a chat or group | None | C | PER-01 |
| STA-07 | Contact nickname and private note | Text | Empty | P | ACC-11 |
| STA-08 | Request my data | Request | n/a | G | ACC-15 |
| STA-09 | Delete account | Delete | n/a | G | ACC-05 |
| STA-10 | ❖ Status and end time | Text, emoji, end time, audience | None | G | EXP-06 |
| STA-11 | ❖ Profile card | Accent, banner, links, name audio | Accent only | G | EXP-07 |
| STA-12 | ❖ Share card style | Light, Dark, Print | Dark | G | ACC-22 |

**B. Privacy**

| ID | Setting | Options | Default | Scope | Feature |
|---|---|---|---|---|---|
| STB-01 | Last seen and online | Everyone, Contacts, Nobody | Contacts | G, P | PRV-02 |
| STB-02 | Profile photo visibility | Everyone, Contacts, Nobody | Contacts | G | PRV-09 |
| STB-03 | Who can add me to groups | Everyone, Contacts, Nobody | Contacts | G | PRV-03 |
| STB-04 | Who can call me | Everyone, Contacts, Nobody | Contacts | G | PRV-03 |
| STB-05 | Who can message me first | Everyone (goes to Requests), Contacts | Everyone to Requests | G | SAF-03 |
| STB-06 | Read receipts | On, Off | On | G, C | MSG-06, PRV-11 |
| STB-07 | Typing indicator | On, Off | On | G, C | MSG-07, PRV-11 |
| STB-08 | Link previews | On, Off | On | G | MSG-08 |
| STB-09 | Strip tracking from links | On, Off | On | G | PRV-06 |
| STB-10 | Strip photo location and camera data | On, Off | On | G | MED-08 |
| STB-11 | Always relay calls | On, Off | Off | G | PRV-12 |
| STB-12 | Clipboard guard | On, Off | On | G | PRV-15 |
| STB-13 | Hide previews in chat list | Off, Hide text, Hide text and photos | Off | G | PRV-16 |
| STB-14 | Hide app preview in recents | On, Off | On | G, D | PRV-07 |
| STB-15 | Block screenshots | Off, Vault only, Chosen chats, Everywhere | Vault only | G, C | PRV-05 |
| STB-16 | Incognito keyboard | On, Off | On | G | PRV-08 |
| STB-17 | What Sargoshi knows about me | View | n/a | G | PRV-13 |
| STB-18 | Privacy checkup | Start | n/a | G | PRV-10 |
| STB-19 | Lockdown mode | Off, On | Off | G | PRV-17 |
| STB-20 | Quick lock gesture | Off, Shake, Double power press, Tile | Off | D | PRV-18 |
| STB-21 | Capture notice | On, Off | On | G, C | PRV-20 |
| STB-22 | ❖ Who can find me by username | Everyone, Contacts, Nobody, QR only | Contacts | G | PRV-21 |
| STB-23 | ❖ Metadata shield | Off, Balanced, Strict | Off | G, C | PRV-22 |
| STB-24 | ❖ Peek without read receipt | Off, On | On | G | MSG-34 |
| STB-25 | ❖ Activity indicators | Typing, Recording, Choosing media: each On or Off | On | G, C | MSG-33 |
| STB-26 | ❖ Audience lists | Create, edit, use for last seen, Moments, calls | None | G | ORG-16 |

**C. Security**

| ID | Setting | Options | Default | Scope | Feature |
|---|---|---|---|---|---|
| STC-01 | App lock | Off, PIN, Biometrics | Off (suggested at setup) | G, D | PRV-14 |
| STC-02 | Lock after | Immediately, 1 min, 5 min, 30 min | 1 min | D | PRV-14 |
| STC-03 | Registration lock PIN | Set, change, remove | Off (suggested) | G | ACC-09 |
| STC-04 | Passkey | Add, remove | None | G | ACC-07 |
| STC-05 | Sign in with recovery key | Allow, Disallow | Allow | G | ACC-13 |
| STC-06 | New-device approval | On (cannot be turned off) | On | G | ACC-12 |
| STC-07 | Linked devices | List, rename, sign out | n/a | G | ACC-03, ACC-04 |
| STC-08 | Email alerts for security events | Off, On | Off | G | Section 11.7 |
| STC-09 | Safety numbers and key changes | View, verify | n/a | P | SAF-09 |
| STC-10 | Security centre | Open | n/a | G | SET-14 |
| STC-11 | Remote wipe on sign-out | Ask, Always, Never | Ask | G | ACC-16 |
| STC-12 | Device-link scam warnings | On (cannot be turned off) | On | G | ACC-17 |
| STC-13 | Inactive account | Off, 6, 12, 24 months | 12 months | G | ACC-18 |
| STC-14 | Several passkeys and security keys | Add, remove | None | G | ACC-20 |
| STC-15 | Date of birth and age settings | View | n/a | G | ACC-21 |
| STC-16 | ❖ Hardware key unlock | Off, App lock, Vault, Both | Off | G | PRV-24 |
| STC-17 | ❖ Open untrusted files in sandbox | Always, Ask, Never | Always | G | PRV-23 |

**D. Vault**

| ID | Setting | Options | Default | Scope | Feature |
|---|---|---|---|---|---|
| STD-01 | Vault lock type | PIN (6 or more digits), passphrase (8 or more characters) | Chosen at setup | G | VLT-01 |
| STD-02 | Biometric unlock | Off, On | On if available | G, D | VLT-14 |
| STD-03 | Auto-lock | Immediately, 30 s, 1 min, 5 min | 30 s | G | VLT-14 |
| STD-04 | Lock on screen off | On, Off | On | G | VLT-14 |
| STD-05 | Lock on app switch | On, Off | On | G | VLT-14 |
| STD-06 | Wipe after wrong attempts | Off, 5, 10, 20 | Off | G | VLT-14 |
| STD-07 | Privacy blur grid | On, Off | On | G | VLT-23 |
| STD-08 | Show vault entry | Tab, Hidden behind gesture | Tab | G | VLT-17 |
| STD-09 | Decoy vault and duress PIN | Set up, edit content | Off | G | VLT-15, VLT-16 |
| STD-10 | Disguised icon and name | Default, Calculator, Notes, Clock | Default | G | VLT-17 |
| STD-11 | Intruder log | Off, Log only, Log with photo | Log only | G | VLT-18 |
| STD-12 | Vault chat notifications | New message, Silent | New message | G | Section 11.3 |
| STD-13 | Trash retention | 7, 30 days | 30 days | G | VLT-19 |
| STD-14 | Vault checkup | Run now | n/a | G | VLT-26 |
| STD-15 | Footprint scan | Run now | n/a | G | VLT-27 |
| STD-16 | Vault AI features | Off, On | On | G | VLT-22 |
| STD-17 | Include Vault in backups | Off, On | Off | G | BKP-08 |

**E. Chats**

| ID | Setting | Options | Default | Scope | Feature |
|---|---|---|---|---|---|
| STE-01 | Disappearing messages | Off, 1 hour, 1 day, 1 week, 4 weeks | Off | G default, C | PRV-01 |
| STE-02 | Chat rules | Block export, block auto-download, block AI, block forwarding | Off | C | RSL-02 |
| STE-03 | Default rule template for new chats | None, Whisper, Confidential, Ephemeral | None | G | RSL-04 |
| STE-04 | Undo send | Off, 5 seconds | 5 seconds | G | MSG-18 |
| STE-05 | Enter key | Sends, New line | New line | G | MSG-01 |
| STE-06 | Rich text | On, Off | On | G | MSG-20 |
| STE-07 | Translate language | Per chat language, Auto | Off | C | AI-02 |
| STE-08 | Swipe actions | Reply, Archive, Mute, Pin, Mark unread, Delete | Right Reply, Left Archive | G | SET-07 |
| STE-09 | Double-tap reaction | Any emoji or Off | Heart | G | SET-07 |
| STE-10 | Long-press menu order | Reorder | Default | G | SET-07 |
| STE-11 | Composer quick-action bar | Reorder or hide | Default | G | SET-07 |
| STE-12 | Archived chats | Stay archived, Unarchive on new message | Stay archived | G | ORG-01 |
| STE-13 | Chat folders | Create, order, auto-rules | None | G | ORG-02 |
| STE-14 | Wallpaper and accent | Per chat | Theme default | C | MSG-15 |
| STE-15 | Message info | On, Off | On | G | MSG-13 |
| STE-16 | Edit history | Off, On | Off | C | MSG-24 |
| STE-17 | Keep this message | Ask sender, Never | Ask sender | C | MSG-23 |
| STE-18 | Threads | On, Off | On | G | MSG-25 |
| STE-19 | Repeating scheduled messages | View, edit | None | C | MSG-27 |
| STE-20 | Saved collections | Create, edit | None | G | MSG-26 |
| STE-21 | Custom reactions | Choose favourites | Default set | G | MSG-29 |
| STE-22 | Chat lock (light) | Off, On per chat | Off | C | ORG-09 |
| STE-23 | Smart folders | Create, rules | None | G | ORG-10 |
| STE-24 | Mentions and replies filter | On, Off | On | G | ORG-11 |
| STE-25 | Needs-reply markers | On, Off | On | G | ORG-12 |
| STE-26 | Automatic face blur | Off, On | Off | C | MED-23 |
| STE-27 | Member label | Set, clear | None | C | GRP-14 |
| STE-28 | Join captcha and welcome message | Admins only | Off | C | GRP-16 |
| STE-29 | Auto-moderation rules | Admins only | Off | C | GRP-17 |
| STE-30 | ❖ Chat list density | Compact, Comfortable, Cards | Comfortable | G, P | ORG-13 |
| STE-31 | ❖ Space for this chat | One or more Spaces | Personal | C | SPC-01 |
| STE-32 | ❖ Spaces | Create, reorder, per-Space lock and notifications | Personal only | G | SPC-01 |
| STE-33 | ❖ Today view | Off, On, Start tab | Off | G | SPC-02 |
| STE-34 | ❖ Snippets | Create, edit, import | None | G | SPC-08 |
| STE-35 | ❖ Tasks reminders | Default time, Focus aware | Morning | G | SPC-04 |
| STE-36 | ❖ Message effects | Off, Subtle, Full | Subtle | G, C | EXP-01 |
| STE-37 | ❖ Keyword effect triggers | Off, On | Off | G | EXP-01 |
| STE-38 | ❖ Animated stickers | Always, Wi-Fi only, Off | Wi-Fi only | G | EXP-02 |
| STE-39 | ❖ Nastaliq message style | Off, Urdu only, Everywhere | Off | G, C | EXP-09 |
| STE-40 | ❖ Shared chat theme | Ask, Auto-accept from contacts, Off | Ask | G, C | EXP-11 |
| STE-41 | ❖ Forwarded many times pause | Off, On | On | G | MSG-35 |
| STE-42 | ❖ Show their local time | Off, On | On | G, C | MSG-37 |
| STE-43 | ❖ Auto-archive inactive chats | Off, 30, 90, 180 days | Off | G | ORG-15 |

**F. Notifications**

| ID | Setting | Options | Default | Scope | Feature |
|---|---|---|---|---|---|
| STF-01 | Notification content | Name and text, Name only, Hidden | Name only | G | NTF-05 |
| STF-02 | Per-chat sound and vibration | Choose or Mute | Default | C, P | NTF-03 |
| STF-03 | Mute | 1 hour, 8 hours, 1 week, Always | Off | C | ORG-01 |
| STF-04 | Hush mode schedule | Days and times | Off | G | NTF-04 |
| STF-05 | Priority contacts | Choose | None | P | NTF-11 |
| STF-06 | Allow repeat calls | On, Off | On | G | NTF-12 |
| STF-07 | Urgent detection (AI) | Off, On | Off | G | AI-19 |
| STF-08 | Grouping and rate limits | On, Off | On | G | NTF-10 |
| STF-09 | Badge counts | Chats, Messages, Off | Chats | G | NTF-13 |
| STF-10 | Reactions notify | On, Off | Off | G | Section 11.4 |
| STF-11 | Notification actions | Reply, Mark read, Mute 1 hour | All | G | NTF-09 |
| STF-12 | Notification check | Run | n/a | G, D | NTF-07 |
| STF-13 | Alert history | Open | n/a | G | NTF-08 |
| STF-14 | Group notifications | All, Highlights, None | All | C | NTF-18 |
| STF-15 | Focus profiles | Work, Study, Sleep, Prayer, Driving, custom | None | G | NTF-19 |
| STF-16 | Prayer times city and method | Choose or manual | None | G | NTF-14 |
| STF-17 | Driving mode trigger | Off, Car Bluetooth, Manual | Off | G, D | NTF-17 |
| STF-18 | Live progress notifications | On, Off | On | D | NTF-16 |
| STF-19 | ❖ Digest delivery | Off, Times of day | Off | G | NTF-20 |
| STF-20 | ❖ Dismiss on other devices | Off, On | On | G | NTF-21 |
| STF-21 | ❖ Ramadan mode | Off, Auto from Hijri date, On | Off | G | LOC-09 |
| STF-22 | ❖ Hijri date in headers | Off, On | Off | G | LOC-10 |
| STF-23 | ❖ Birthday reminders | Off, Contacts who share, All | Contacts who share | G | SPC-06 |

**G. Media and storage**

| ID | Setting | Options | Default | Scope | Feature |
|---|---|---|---|---|---|
| STG-01 | Auto-download on Wi-Fi | Photos, Audio, Video, Files | Photos, Audio | G | MED-05 |
| STG-02 | Auto-download on mobile data | Photos, Audio, Video, Files | Off | G | MED-05 |
| STG-03 | Auto-download when roaming | Off | Off | G | MED-05 |
| STG-04 | Upload quality | Standard, Original | Standard | G | MED-07 |
| STG-05 | Data saver | Off, Medium, Strict | Off | G | NET-02 |
| STG-06 | Lite UI | Auto, On, Off | Auto | G, D | NET-01 |
| STG-07 | Waiting-to-send queue | View | n/a | G | NET-06 |
| STG-08 | Storage manager | By chat, by type | n/a | G | NET-05 |
| STG-09 | Keep media for | Forever, 1 year, 6 months, 30 days | Forever | G, C | NET-05 |
| STG-10 | Offload old media | Off, On | Off | G | BKP-15 |
| STG-11 | Connect through proxy | None, SOCKS5, HTTP | None | G | NET-07 |
| STG-12 | Data usage monitor | View | n/a | G | NET-11 |
| STG-13 | Monthly data cap alert | Off, set a limit | Off | G | NET-11 |
| STG-14 | Smart image and video formats | Auto, Off | Auto | G | MED-20 |
| STG-15 | Preview size before send | On, Off | Off | G | NET-12 |
| STG-16 | Background data guard | Auto, Strict | Auto | G | NET-13 |
| STG-17 | ❖ Memories | Off, On | On | G | MED-28 |
| STG-18 | ❖ Voice clean-up default | Off, Ask, Always | Ask | G | MED-26 |
| STG-19 | ❖ Motion photos | Play, Still only | Play | G | MED-27 |
| STG-20 | ❖ Image cache size | Auto, Small, Large | Auto | G | PRF-10 |

**H. Calls and presenting**

| ID | Setting | Options | Default | Scope | Feature |
|---|---|---|---|---|---|
| STH-01 | Low-data calls | Auto, Always | Auto | G | CAL-05 |
| STH-02 | Picture-in-picture | On, Off | On | G | CAL-13 |
| STH-03 | Call verification code | Show, Hide | Show | G | CAL-14 |
| STH-04 | Default presenting quality | Auto, Text and slides, Smooth motion | Auto | G | SHR-09 |
| STH-05 | Hide notification text while presenting | On (cannot be turned off) | On | G | SHR-07 |
| STH-06 | Show Do Not Disturb prompt | On, Off | On | G | SHR-07 |
| STH-07 | Floating presenter control | Off, On (needs permission) | Off | D | SHR-08 |
| STH-08 | Who can present in my calls | Everyone, Selected, Admins | Selected | G | SHR-11 |
| STH-09 | Recording | Host only, Off | Off | G | SHR-12 |
| STH-10 | Captions in calls | Off, On | Off | G | AI-17 |
| STH-11 | Caller screening | Off, Unknown callers | Unknown callers | G | CAL-24 |
| STH-12 | Missed-call message | Off, On | On | G | CAL-17 |
| STH-13 | Call waiting | On, Off | On | G | CAL-08 |
| STH-14 | Video effects | Off, Blur, Background | Off | G | CAL-20 |
| STH-15 | Audio routing | Auto, Earpiece, Speaker, Bluetooth | Auto | G | CAL-25 |
| STH-16 | Call quality report | Ask, Never | Ask | G | CAL-23 |
| STH-17 | Presenter notes | On, Off | On | G | SHR-15 |
| STH-18 | ❖ Call recording | Never, Ask each time | Never | G | CAL-27 |
| STH-19 | ❖ Call layout default | Gallery, Speaker, Sidebar | Speaker | G | CAL-28 |
| STH-20 | ❖ Studio audio | Off, Voice isolation, Music | Voice isolation | G | CAL-29 |
| STH-21 | ❖ Push-to-talk | Off, On per chat | Off | G, C | CAL-30 |
| STH-22 | ❖ Favourites for speed dial | Choose people | None | G | CAL-34 |

**I. AI**

| ID | Setting | Options | Default | Scope | Feature |
|---|---|---|---|---|---|
| STI-01 | Master switch | On, Off | On | G | Section 10.1 |
| STI-02 | Each feature (AI-01 to AI-36) | On, Off | On except AI-19, AI-20, AI-23, AI-33, AI-34, AI-36 | G | Section 10.4 |
| STI-03 | Cloud assistant | Never, Ask each time | Never | G | AI-22 |
| STI-04 | Model manager | Download, remove, Wi-Fi only | Wi-Fi only | G | AI-24 |
| STI-05 | Allow AI in a chat | On, Off | On | C | RSL-02 |
| STI-06 | Translation packs | Choose languages | English, Urdu | G | AI-01 |
| STI-07 | Pakistan scam packs | On, Off | On | G | AI-31 |
| STI-08 | OTP and secret guard | On, Off | On | G | AI-35 |
| STI-09 | Add a description to images | Off, On | Off | G | AI-33 |
| STI-10 | Voice-note translation | Off, On | Off | G | AI-34 |
| STI-11 | Calm send | Off, On | Off | G | AI-36 |
| STI-12 | ❖ Ask everything scope | Current Space, All Spaces, Include Vault when unlocked | Current Space | G | AI-37 |
| STI-13 | ❖ Assistant actions | Always ask, Ask for sends only | Always ask | G | AI-43 |
| STI-14 | ❖ Smart compose | Off, On | Off | G | AI-45 |
| STI-15 | ❖ Write like me profile | Off, On, Delete profile | Off | G | AI-46 |
| STI-16 | ❖ Language for smart replies | Match message, Urdu, Roman Urdu, English | Match message | G, C | AI-41 |
| STI-17 | ❖ Relationship notes | Off, Per contact | Off | G, C | AI-56 |
| STI-18 | ❖ AI activity log | View, Clear, Keep for 30 days | Keep for 30 days | G | AI-60 |
| STI-19 | ❖ Bring your own model | Off, Endpoint and key | Off | G | AI-62 |
| STI-20 | ❖ Heavy AI only when charging | Off, On | On | G | AI-61 |
| STI-21 | ❖ Voice mode language | Urdu, English, Auto | Auto | G | AI-44 |
| STI-22 | ❖ Study helper | Off, On | On | G | AI-64 |

**J. Backup**

| ID | Setting | Options | Default | Scope | Feature |
|---|---|---|---|---|---|
| STJ-01 | Destinations | Local, Sargoshi cloud, Drive, S3, WebDAV | Local | G | BKP-01 to BKP-03 |
| STJ-02 | Schedule | Off, Daily, Weekly | Daily | G | BKP-06 |
| STJ-03 | Only on Wi-Fi, only when charging | On, Off | Wi-Fi on, charging off | G | BKP-06 |
| STJ-04 | What to include | Chats, media types, size cap, last N days | Chats and recent media | G | BKP-07 |
| STJ-05 | Versions to keep | Preset, Custom | 7 daily, 4 weekly, 6 monthly | G | BKP-05 |
| STJ-06 | Recovery key | View, test, change | Set at setup | G | BKP-04, BKP-16 |
| STJ-07 | Restore drill | Monthly, Off | Monthly | G | BKP-09 |
| STJ-08 | Export chats | Choose | n/a | G | BKP-13 |
| STJ-09 | Settings file | Export, import | n/a | G | SET-04 |
| STJ-10 | Phone-to-phone transfer | Start | n/a | G | BKP-11 |
| STJ-11 | Recovery key quiz reminders | On, Off | On | G | BKP-18 |
| STJ-12 | Storage forecast | View | n/a | G | BKP-19 |

**K. Appearance**

| ID | Setting | Options | Default | Scope | Feature |
|---|---|---|---|---|---|
| STK-01 | Theme | Dusk, AMOLED, Midnight Sky, Deep Sabz, Jamni Night, Parchment, Chandni, Sabzazar, Gulab, High contrast dark, High contrast light, System, From wallpaper | Dusk | G, D | SET-05 |
| STK-02 | Accent colour | 12 presets or custom | Dawn (brand) | G | SET-05 |
| STK-03 | Text size | 5 steps and custom | Default | G | SET-05 |
| STK-04 | Font | Inter, Plus Jakarta Sans, System, Dyslexia-friendly | Inter | G | SET-05 |
| STK-05 | Bubble style | Soft, Flat, Compact | Soft | G, C | SET-05 |
| STK-06 | Corner radius | 0 to 24 slider | 18 | G | SET-05 |
| STK-07 | Chat density | Comfortable, Compact | Comfortable | G | SET-05 |
| STK-08 | Avatar shape | Circle, Rounded square | Circle | G | SET-05 |
| STK-09 | App icon | Default or branded set | Default | G | SET-06 |
| STK-10 | Tabs | Reorder, hide, start tab | Chats first | G | SET-08 |
| STK-11 | Navigation on large screens | Rail, Bar | Rail | G, D | SET-08 |
| STK-12 | Performance profile | Auto, Lite, Standard, Full | Auto | D | SET-11 |
| STK-13 | Sounds | Per event | Default | G | SET-10 |
| STK-14 | Haptics | Off, Light, Standard, Strong | Standard | G, D | SET-10 |
| STK-15 | Quick Settings tiles and widgets | Add | None | D | SET-13 |
| STK-16 | Simple mode | Off, On | Off | G, D | SET-17 |
| STK-17 | Digital wellbeing | Off, Insights, Insights and limits | Off | G | SET-18 |
| STK-18 | Theme pack | Import, export | None | G | SET-20 |
| STK-19 | Launcher shortcuts | On, Off | On | D | SET-21 |
| STK-20 | Guided tour and demo mode | Start | n/a | G | SET-19 |
| STK-21 | ❖ Theme builder | Surface, accent, contrast check | Off | G | SET-22 |
| STK-22 | ❖ Theme schedule | Time, Sunset, Prayer, System | System | G | SET-23 |
| STK-23 | ❖ Occasion themes | Ramadan, Eid, 14 August, Winter: Off or Auto | Off | G | EXP-08 |
| STK-24 | ❖ Message density | Tight, Normal, Roomy | Normal | G | SET-24 |
| STK-25 | ❖ Per-Space profile | Link a preset to a Space | None | G | SET-25 |

**L. Language and region**

| ID | Setting | Options | Default | Scope | Feature |
|---|---|---|---|---|---|
| STL-01 | App language | English, Urdu (more in version 2) | System | G | LOC-01 |
| STL-02 | Numbers | Western, Eastern Arabic | Western | G | SET-09 |
| STL-03 | Calendar | Gregorian, Gregorian with Hijri dates | Gregorian | G | SET-09 |
| STL-04 | Roman Urdu converter | Off, Chip, Auto-suggest | Chip | G | AI-10 |
| STL-05 | Week starts on | Saturday, Sunday, Monday | System | G | SET-09 |
| STL-06 | Urdu typing aids | Off, Phonetic layout, Phonetic with suggestions | Phonetic layout | G | LOC-06 |
| STL-07 | ❖ Pakistani formats | CNIC mask, phone format, rupee words | On | G | LOC-13 |
| STL-08 | ❖ Qibla compass | Open | n/a | G | LOC-11 |

**M. Accessibility**

| ID | Setting | Options | Default | Scope | Feature |
|---|---|---|---|---|---|
| STM-01 | High-contrast theme | Off, On | Off | G | SET-12 |
| STM-02 | Colour-blind-safe palette | Off, On | Off | G | SET-12 |
| STM-03 | Reduce motion | System, On, Off | System | G | LOC-03 |
| STM-04 | One-handed mode | Off, On | Off | G, D | SET-12 |
| STM-05 | Screen-reader detail | Brief, Standard, Verbose | Standard | G | SET-12 |
| STM-06 | Read messages aloud | Off, On | Off | G | LOC-04 |
| STM-07 | Captions | Off, On | Off | G | AI-17 |
| STM-08 | Visual call alerts | Off, Flash, Flash and vibrate | Off | D | LOC-07 |
| STM-09 | Per-contact haptic pattern | Choose | Default | P | LOC-07 |
| STM-10 | Switch access and TalkBack actions | On | On | G | LOC-07 |
| STM-11 | Large-print reading mode | Off, On | Off | G | LOC-07 |
| STM-12 | ❖ Haptic captions in calls | Off, On | Off | G | LOC-14 |

**N. Advanced and About**

| ID | Setting | Options | Default | Scope | Feature |
|---|---|---|---|---|---|
| STN-01 | Network diagnostics | Run | n/a | G | NET-04 |
| STN-02 | Experiments | Off, On per feature | Off | G | SET-16 |
| STN-03 | Export redacted logs | Export | n/a | G | Section 14.6 |
| STN-04 | Reset settings | Reset all or by group | n/a | G | SET-04 |
| STN-05 | About and transparency | Versions, audit, licences, SBOM, transparency report, build hash | n/a | G | SET-15 |
| STN-06 | Help and safety centre | Open | n/a | G | ADM-06 |
| STN-07 | Connection fallbacks | Auto, Off | Auto | G | NET-09 |
| STN-08 | Outage mode | Auto, Off | Auto | G | NET-10 |
| STN-09 | Proxy link | Open or share a signed link | None | G | NET-07, NET-09 |
| STN-10 | Update channel | Store, Verified direct download | Store | D | ADM-08 |
| STN-11 | Send feedback | Open | n/a | G | ADM-10 |
| STN-12 | What’s new cards | On, Off | On | G | ADM-11 |
| STN-13 | ❖ Performance HUD | Off, On | Off | G | PRF-17 |
| STN-14 | ❖ Safe mode | Restart in Safe mode | n/a | G | PRF-07 |
| STN-15 | ❖ Database check | Run now, Daily | Daily | G | PRF-05 |
| STN-16 | ❖ Changed settings review | Open | n/a | G | SET-26 |
| STN-17 | ❖ Share crash reports | Off, Ask, On | Off | G | PRF-09 |
