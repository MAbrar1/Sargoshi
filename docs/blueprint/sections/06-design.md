## 6. Design language and UX system

Design is a specification here, not decoration: every colour, size, curve and duration is a token, every token is generated into the app from one JSON file (`docs/blueprint/design-tokens.json`), and every pair of colours that carries text was checked for contrast by a script (367 checks, 0 failures; results in `docs/spec-data/contrast-report.csv`). v6 replaces the v5 look with the **Dawn** language: a warm gradient from Ember through Rose to Orchid, deep ink surfaces, generous space, one confident typeface family and a complete Urdu typography stack.

### 6.1 Principles

1. **Calm first.** Chat is the product. Colour is used for meaning (who is speaking, what needs you, what is private), never for decoration.
2. **Fast is a visual property.** A tap answers within 100 ms: pressed state first, work second. Skeletons, not spinners. No layout jumps.
3. **Urdu is a first-class citizen.** Every screen is designed right-to-left first, then checked left-to-right. Nastaliq is available, Naskh is the reading default.
4. **One idea per screen, one primary action per section.** Everything else is a quiet action.
5. **Safe by default, powerful on request.** Advanced controls live one level down and are searchable; nothing needs a manual.
6. **Private spaces look different.** The Vault turns the whole surface Indigo, so you always know where you are.
7. **Everyone can use it.** 48 dp targets, 200% text, screen-reader order, reduced motion, high-contrast themes, one-handed reach.
8. **Honest interfaces.** No fake urgency, no hidden decline, no pre-ticked sharing. A feature that is unavailable says why.

### 6.2 Colour system

**Brand.** Ember `#C2410C`, Rose `#BE185D`, Orchid `#6D28D9`. The **Dawn gradient** runs Ember to Rose to Orchid at 135 degrees and is used for the logo mark, the primary button, outgoing bubbles (Ember to Rose only, for 5.18:1 white text) and celebratory moments. The Vault uses Indigo `#4A3FD6` to `#2B2397` and never the Dawn gradient.

**Surface themes (11).** Each theme defines the same 20 tokens: `bg`, `s1`, `s2`, `s3` (four surface levels, lighter means closer), `line`, `outline`, `text`, `text2`, `bubbleIn`, `onBubbleIn`, `scrim`, `success`, `warning`, `danger`, `info`, `vault`, `vaultInk`, `onVault`. Depth is shown by surface level, not by shadow.

| Theme | Scheme | bg | s1 | s2 | text | Use |
|---|---|---|---|---|---|---|
| Dusk | dark | #0B0D1A | #161A33 | #20254A | #EDEBFF | Default. Indigo-black with warm accents, calm at night |
| AMOLED | dark | #000000 | #0E0F18 | #181A28 | #F3F2FF | True black for OLED phones, saves battery |
| Midnight Sky | dark | #050A1C | #0C1530 | #132046 | #E8F0FF | Deep blue-black, cooler than Dusk |
| Deep Sabz | dark | #06110D | #0E1D17 | #16291F | #E6F5EC | Dark green, a nod to local taste |
| Jamni Night | dark | #12081A | #1E1029 | #2B1A3A | #F6EBFF | Dark plum with violet light |
| Parchment | light | #FAF7F2 | #FFFFFF | #F1ECE3 | #1B1D2E | Default light. Warm paper, easy in daylight |
| Chandni | light | #F4F6FF | #FFFFFF | #E9EDFB | #14182E | Cool white, crisp and modern |
| Sabzazar | light | #F2F8F4 | #FFFFFF | #E4F0E8 | #10201A | Light mint, soft and fresh |
| Gulab | light | #FFF5F7 | #FFFFFF | #FCE7EC | #2A1219 | Light rose, warm and friendly |
| High contrast dark | dark | #000000 | #0A0A0A | #141414 | #FFFFFF | High contrast dark, 7:1 on all text |
| High contrast light | light | #FFFFFF | #FFFFFF | #F2F2F2 | #000000 | High contrast light, 7:1 on all text |


**Accents (12).** The accent colours buttons, links, the selected tab, toggles and the focus ring. It changes per theme so contrast holds: the same accent is lighter on dark themes and deeper on light ones. Default is **Dawn (brand)**.

| Accent | Light themes | Dusk | AMOLED | High contrast dark |
|---|---|---|---|---|
| Dawn (brand) | #BE185D | #F073A1 | #EC5A92 | #E94B89 |
| Ember | #C2410C | #F37A49 | #F35E1C | #EA510C |
| Saffron | #B45309 | #F6791C | #EB6909 | #DC6309 |
| Rose | #BE185D | #F073A1 | #EC5A92 | #E94B89 |
| Orchid | #7E22CE | #BD87F1 | #B173ED | #A965EA |
| Indigo | #4F46E5 | #9593F3 | #8684F2 | #7C7AF0 |
| Ocean | #0369A1 | #0CA3FC | #0393E7 | #038DDD |
| Teal | #0F766E | #1DB1A6 | #19A196 | #16958A |
| Emerald | #047857 | #04B487 | #04A57B | #049B73 |
| Forest | #15803D | #22B457 | #1EA44F | #1C9C4B |
| Slate | #475569 | #919FB5 | #8290AB | #7987A5 |
| Mono | #3F3F46 | #9C9CAC | #8D8DA2 | #84849C |


**Dynamic colour.** On Android 12 and later the person may choose "From wallpaper". The accent is taken from the system palette, then run through the same contrast check; if a pair fails, the nearest passing tone is used. The Vault and danger colours never change.

**Contrast rules (checked by script, failing any blocks the build).** Body text on every surface 4.5:1 or more (7:1 in high-contrast themes). Secondary text 4.5:1. Input outlines and icons 3:1. Accent as text on its surface 4.5:1. White on the primary button fill 4.5:1. Status colours (success, warning, danger, info) 4.5:1 on `bg`. Colour is never the only signal: every state also has an icon, a label or a shape.

**Theme builder (SET-24).** The person picks a surface theme and an accent, then optionally bubble style (Gradient, Flat, Outlined), corner roundness (Sharp, Soft, Round), density (Comfortable, Compact) and chat wallpaper (None, Pattern, Photo from the device, Gradient). A custom combination that fails a contrast check cannot be saved; the screen shows which pair fails and offers the nearest fix.

### 6.3 Typography

**Families.** Plus Jakarta Sans (display and titles), Inter (body, messages, labels), JetBrains Mono (codes, safety numbers, recovery words), Noto Naskh Arabic (Urdu reading text), Noto Nastaliq Urdu (Urdu display and optional message style). All are open licence (OFL), bundled as subsetted WOFF2 or TTF files; Nastaliq ships as an optional pack to protect install size (PRF-16).

| Role | Family | Weight | Size / line height (sp) |
|---|---|---|---|
| displayL | PlusJakartaSans | 800 | 36 / 44 |
| display | PlusJakartaSans | 700 | 30 / 38 |
| headline | PlusJakartaSans | 700 | 24 / 32 |
| title | PlusJakartaSans | 600 | 20 / 28 |
| titleS | Inter | 600 | 17 / 24 |
| bodyL | Inter | 400 | 16 / 24 |
| message | Inter | 400 | 16 / 22 |
| body | Inter | 400 | 15 / 22 |
| label | Inter | 600 | 13 / 18 |
| caption | Inter | 400 | 12 / 16 |
| mono | JetBrainsMono | 600 | 15 / 22 |
| urduBody | NotoNaskhArabic | 400 | 17 / 30 |
| urduMessage | NotoNastaliqUrdu | 400 | 17 / 34 |
| urduDisplay | NotoNastaliqUrdu | 700 | 26 / 48 |


The user's system font scale is honoured from 85% to 200%. Layouts reflow rather than clip: rows grow, two-line labels are allowed, icon-only controls gain labels at 150% and above. Message text size has its own slider (SET-05) on top of the system scale. Tabular figures are used for times, counts and codes so columns do not jitter.

### 6.4 Iconography

Icons are **Phosphor** (MIT licence), drawn on a 24 dp grid in the Regular weight (1.5 dp stroke) for resting state and the Fill weight for active state; Duotone is used only for 64 to 96 dp empty-state art. Every icon the app uses is listed in `docs/spec-data/icons.csv` (96 entries, each verified to exist in the Phosphor package) and is drawn only through the `SgIcon` widget, which applies size, colour token, RTL mirroring and the accessibility label. Directional icons (back, forward, send, reply, undo, redo, arrows) mirror in right-to-left; clocks, play, checkmarks, the logo and media controls do not. Icon-only buttons always have a tooltip and a screen-reader label.

### 6.5 Shape, depth, glass and motion

**Shape.** Radii: button 14, field 12, card 16, bubble 18 (the tail corner is 6), sheet 28, chip and avatar fully round. One radius per component, never mixed.

**Depth.** Four surface levels (`bg`, `s1`, `s2`, `s3`), a 1 dp `line` between neighbours and one soft shadow only on floating items (FAB, menus). No stacked shadows.

**Glass.** A blurred, translucent surface is used only on the top bar of a scrolling list and on sheets over media, only on T3 devices and only when battery saver is off. T1 and T2 devices get the solid surface. Contrast is checked against the worst case behind the blur.

**Motion.** Durations: micro 120 ms, standard 200 ms, screen 320 ms, emphasis 480 ms. Easing: standard decelerate for entering, accelerate for leaving, a spring (stiffness 400, damping 0.8) for sheets. Every animation runs on the GPU thread and is cancelable; none blocks input. "Reduce motion" (system or app) turns all movement into cross-fades of 120 ms or less, stops message effects and sticker loops, and disables parallax.

### 6.6 Responsive layouts and device tiers

**Window classes.** Compact (under 600 dp), Medium (600 to 839), Expanded (840 to 1199), Large (1200 to 1599) and Extra large (1600 and up). The same code serves phones, foldables, tablets, desktop windows and a resized window.

| Class | Navigation | Panes | Notes |
|---|---|---|---|
| Compact | Bottom bar, 4 tabs | 1 (list or chat) | Predictive back, sheets from the bottom, one-handed mode (SET-12) |
| Medium | Rail 72 dp | 2 (list + chat) | Foldable book posture; tabletop posture splits media above and controls below |
| Expanded | Rail 72 dp | 3 (list + chat + info) | Hover states, keyboard shortcuts, drag and drop (DSK-11) |
| Large | Expandable rail (labels) | 3 + optional inspector | Chat column readable width, bubbles up to 560 dp |
| Extra large | Expandable rail | 3 + inspector + multi-window | Chats pop into windows; Today view (SPC-02) can pin beside the list |


**Device tiers.** T1: 3 GB RAM, Android 11, a weak CPU. T2: 4 GB, Android 13, the typical entry phone. T3: a recent flagship on Android 15 or 16. The tier is detected once and decides: glass blur, message effects, sticker animation, image cache size, local AI model size, video resolution and background work. T1 must still feel instant: if a feature cannot meet its PERFORMANCE.md budget on T1 it ships in a lighter form rather than being skipped.

### 6.7 UX patterns

1. **Undo over confirm.** Destructive actions run at once and offer Undo for 6 seconds (delete message, archive, leave). Real confirmation is reserved for what cannot be undone (delete account, wipe Vault).
2. **Progressive disclosure.** The first view shows the common choice; "More" opens the rest. Settings are grouped, searchable and have presets.
3. **Thumb zone.** Primary actions, search and the composer sit in the lower half. The top bar holds identity and secondary actions.
4. **Optimistic UI with honest failure.** A sent message appears at once with a clock; if it fails it shows a red retry, never silent loss.
5. **Skeletons and cached shells.** Screens render their frame from cache on the first frame and fill in; spinners appear only after 400 ms.
6. **Empty states teach.** One calm line, one action, no mascots.
7. **Consistent gestures.** Swipe right replies, swipe left archives (both configurable), long-press selects, pull down opens search and the command palette, pinch zooms media.
8. **Never block on the network.** Every screen works offline from local data and says what will sync later.
9. **Permissions asked in context.** The permission sheet appears when the feature is first used, explains why in one line, and a denial leaves a working alternative.
10. **Equal-weight choices.** Accept and Decline have the same size and prominence.

### 6.8 Accessibility targets

WCAG 2.2 AA everywhere, AAA contrast in the two high-contrast themes. Targets 48 dp, 200% text, TalkBack and Switch Access paths for every flow, focus order that follows reading order in both directions, captions for every voice note and call (AI-06, CAL-30), no content that flashes more than three times a second, and a full keyboard path on tablet and desktop. The accessibility suite (LOC-04 to LOC-08) is tested by the G3 and G4 design gates (Section 18.6).

### 6.9 Label and copy rules

Verb first on buttons ("Send code", not "OK"). One idea per sentence. No jargon: say "end-to-end encrypted", not "E2EE with a hybrid KEM". Never promise what the system cannot prove: "post-quantum protected (beta)", "hidden from the gallery", never "unhackable". Every string exists in English and Urdu, Urdu is reviewed by a native speaker (BLOCKERS.md), and strings are written to survive 40% expansion.

### 6.10 Brand identity and logo

**The mark.** A rounded speech bubble with a single tapered "whisper S" cut out of its body and a small breath dot beside it. The S is the first letter of Sargoshi and, drawn as a thin curling line, also reads as a whispered sound leaving a bubble. The cut-out is a true negative shape, so the mark works in one colour. v5 used three arcs; at 16 dp they were under half a pixel wide and read as a Wi-Fi sign, so v6 replaced them with a single stroke that stays at least 1.5 dp wide at the smallest size (an optical small variant removes the dot and thickens the line).

**Wordmarks.** "Sargoshi" in Plus Jakarta Sans 800, and "سرگوشی" in Noto Nastaliq Urdu 700, both converted to outlines in the kit so they render identically everywhere. Horizontal and stacked lockups exist for dark and light backgrounds.

**Versions.** Gradient (Dawn), white, ink (single colour), small optical variant, app icon (1024), store icon (512), Android adaptive icon with background, foreground and monochrome layers for themed icons, 24 dp notification icon, the Vault mark (an Indigo squircle with a keyhole and a lock arc), and a splash. Files are in `docs/blueprint/logo/`.

**Rules.** Clear space equals the height of the breath dot on every side. Minimum size 16 dp (small variant) or 24 dp (full mark). Never recolour outside the listed versions, add effects, rotate, stretch, or put the Dawn mark on a busy photo. The Vault mark is used only inside the Vault and in the disguised-icon choices. A trademark search is an owner task (BLOCKERS.md); until it clears, the name and mark are "working".

![Figure 1: Logo system](../screens/fig-01-logo-system.png)

### 6.11 Layout system

**Spacing scale (dp).** 4, 8, 12, 16, 20, 24, 32, 40, 48, 64. Anything else needs a reason. Touch targets are at least 48 by 48 dp even when the icon is smaller. Gaps between targets are at least 8 dp.

**Grid by window class.**

| Class | Width | Columns | Margins | Gutter | Max content width |
|---|---|---|---|---|---|
| Compact | under 600 dp | 4 | 16 dp | 8 dp | Full width |
| Medium | 600 to 839 dp | 8 | 24 dp | 16 dp | Full width, list pane 340 dp |
| Expanded | 840 to 1199 dp | 12 | 32 dp | 16 dp | Chat pane readable width: bubbles up to 560 dp, text lines near 66 characters |
| Large | 1200 to 1599 dp | 12 | 40 dp | 24 dp | Same readable width; optional inspector pane 320 dp |
| Extra large | 1600 dp and up | 12 | 48 dp | 24 dp | Content centred; extra width goes to panes and windows, never to wider lines |

![Figure 3: Layout by window size class](../screens/fig-03-layout-classes.png)

**Scaffold anatomy (compact).**

| Region | Size | Rules |
| --- | --- | --- |
| System status bar | System inset | Content draws behind it (edge to edge) with a scrim only when text would collide |
| Top app bar | 64 dp | Identity and secondary actions only. Collapses on scroll in lists and in landscape |
| Search | 44 dp field | Sits in the lower reach zone when the list is long (pull down reveals it) |
| Content | Fills the rest | Scrolls under both bars. Bottom content padding equals the bar height |
| Bottom navigation | 80 dp including indicator | 4 tabs. Hidden inside a chat and inside the Vault. Active tab uses the Fill icon weight and an accent pill (22% accent) |
| Floating action button | 56 dp, radius 18 | 16 dp above the bottom bar, right aligned (left in right-to-left) |
| Composer | 56 dp minimum | Grows to 6 lines. Sits above the keyboard and the gesture inset |
| Bottom sheet | Radius 28, drag handle 5 by 60 dp | Opens to 50% or full height. Dim scrim 55% |
| Gesture inset | System | Never place a target in it |

![Figure 4: Chat screen anatomy](../screens/fig-04-chat-anatomy.png)

**Chat screen parts (numbers match Figure 4).**

| # | Part | Specification |
| --- | --- | --- |
| 1 | Status bar and inset | Edge to edge. Content respects system bar insets. Nothing interactive under the bars |
| 2 | Top bar | 64 dp. Back target 48 dp, avatar 38 dp, name Title S 17/24, trust line Caption 12 with lock and success-green check |
| 3 | Date chip | Caption on an S2 pill, sticky while scrolling the day |
| 4 | Incoming bubble | S2 surface, radius 18, padding 14/10, max width 78% of the pane and never over 560 dp, time inside bottom right |
| 5 | Outgoing bubble | Ember to Rose gradient fill, white text (5.18:1 on Ember), status ticks in success green |
| 6 | Voice note | Play button 40 dp, waveform bars 3.5 dp wide, speed chip, transcript link when AI-06 is on |
| 7 | Whisper bubble | Smaller and 78% opaque, ghost badge, vanishes after reading (RSL-04) |
| 8 | Rule badge | Amber icon on the bubble corner plus a one-line rule pill. Visible to both sides (RSL-03) |
| 9 | AI chips | 34 dp high, sparkle icon, never auto-send, hidden when unsupported (AI-03) |
| 10 | Composer | Minimum 56 dp. Attach target 48 dp, send 44 dp gradient circle, grows to 6 lines then scrolls |
| 11 | Bottom inset | Composer lifts above the keyboard and the gesture bar. Last message stays visible |

**Screen blueprints.** Each row lists regions from top to bottom with their size, so a developer can build the layout from text alone. Pictures are in Figures 6 to 13.

| Screen | Figure | Blueprint (compact) |
| --- | --- | --- |
| Chat list | 6 | Top bar 64 (mark, title Headline 24, Hush moon, overflow) · Search 44 · Filter chips 32 · Requests row 46 · Chat rows 72 each (avatar 48, name Title S, preview Body, time Caption, unread badge 22) · FAB 56 · Bottom bar 80 |
| Chat | 6 | Top bar 64 (back, avatar 38, name, trust line, video, call) · Messages (date chips, bubbles, voice, media grid) · AI chips 34 (conditional) · Composer 56 |
| Vault lock | 7 | Gradient Indigo to Ink · Vault mark 100 · Title Display 28 · PIN dots 6 · Custom pin pad 4 rows of 52 dp keys · Recovery link · Hint |
| Vault home | 7 | Top bar 64 in the Vault tint · Storage card 124 (ring 80, counts, checkup pill) · 2 by 4 tiles 82 high · Speed-dial 56 · Lock timer strip |
| Vault gallery | 7 | Top bar · Album chips 32 · 3 column grid, 110 dp cells, 6 dp gaps, blur on · Footer hint strip |
| Present sheet | 8 | Dimmed call behind · Sheet radius 28 · Six source tiles 100 by 84 · Version reason line · Pre-share toggles · Quality segmented control · Start button 44 |
| Call with presenting | 8 | Red sharing bar 28 · Presented content 300 high · Participant tiles 100 high · Status pills · Call controls (5 circles of 54) |
| Backup | 8 | Top bar · Readiness card 150 (ring 92, status, test button) · Destinations 50 each · Versions list · Two buttons 48 |
| Settings home | 9 | Title · Search 44 · Security checkup card 64 · Preset chips 30 · 14 group rows 34 · Bottom bar |
| Alerts | 9 | Title · Severity cards (84 or 118) with 5 dp colour edge and icon · Footnote |
| AI sheet | 9 | Chat dimmed · Sheet · Header with "On this phone" tag · Four action cards 58 · Model manager and Settings buttons |
| Welcome and setup | 10 | Mark 168 on a rose glow · Headline 27 · Three-dot pager · Primary button 52 · Language toggle. Setup: three 100 dp cards with status, Continue 50, Skip link |
| Add a friend | 10 | QR card 220 with centre mark · Username Title · Four action tiles 150 by 50 |
| Lockdown | 12 | Top bar · Amber card with toggle · Six change rows 52 · Review button |
| Focus profiles | 12 | Title · Five profile cards 74 with toggle · Add button · Bottom bar |
| Data usage | 12 | Top bar · Month card 120 with cap bar · By-feature bars · Network note · Cap button |
| Communities | 12 | Gradient banner 150 · Announcements row 64 · Group rows 64 · Invite button |
| Simple mode | 12 | Greeting · 2 by 2 large tiles 152 by 184 with 80 dp icons · Voice tile 84 |
| Tablet and desktop | 11 | Rail 66 · List 250 (340 dp at full scale) · Chat · Info pane |

**Foldables, landscape and large text.** Tabletop posture puts the picture above the fold and the controls below. Book posture shows list and chat as two pages. Landscape phones keep the composer visible and collapse the top bar. At 200% text everything reflows to one column and no name is cut without an ellipsis and a long-press to read it in full.

**Right to left.** The entire layout mirrors (Figure 13): the back arrow, bubble sides, send button, FAB, swipe actions, rail position and progress bars. Do not mirror clocks, media play, checkmarks, the logo, or phone numbers.

**One-handed reach.** Primary actions, search and the composer sit in the lower half. The top bar holds only identity and secondary actions. One-handed mode (SET-12) moves the top bar actions to a bottom strip.

### 6.12 Navigation architecture

![Figure 5: Navigation map](../screens/fig-05-navigation-map.png)

**Rules.**

1. Four tabs on compact: **Chats, Moments, Calls, You**. Rail on medium and expanded. The Vault is a separate space entered from You, or from the logo gesture when the entry is hidden (VLT-17).
2. Every tab keeps its own back stack and scroll position. Switching tabs never resets them.
3. Tapping the active tab scrolls to the top. A second tap pops to the tab root.
4. Back never exits the app from a nested screen. From a tab root, Back goes to the Chats tab, then leaves the app.
5. Predictive back previews every pop. Sheets close before screens pop.
6. On medium and expanded windows, list, chat and info are panes. Opening a chat replaces the chat pane. Opening info opens the third pane. Nothing pushes a full screen except settings sub-pages.
7. The Vault space has its own back stack. Locking the Vault clears it and returns to the previous normal screen. No screen of the Vault is ever kept in the normal back stack.
8. Switching into the Vault changes the surface to Indigo and plays a 200 ms cross-fade. Leaving restores the surface the same way. The colour shift is the signal that you are in a different space.
9. Search is global from the Chats tab and per chat inside a chat. The Vault has its own search (VLT-21) that never reads normal chats.
10. Alerts open as a sheet above the current screen and return to it. Critical alerts that need a choice cannot be swiped away.
11. Every error state offers a way forward: retry, settings, or learn more.

**Routes and deep links.** Deep links use the scheme `sargoshi://` and the HTTPS domain chosen for the product (to be registered). Vault routes are never deep-linkable.

| Screen | Route | Entry points | Notes |
| --- | --- | --- | --- |
| Chat list | `/chats` | Tab, notification, launcher | Start tab by default (SET-08) |
| Chat | `/chats/{chatId}` | List, notification, share target, deep link | `?msg={id}` jumps to a message (MSG-30) |
| Chat info | `/chats/{chatId}/info` | Chat top bar | Third pane on large screens |
| Message rules | `/chats/{chatId}/rules` | Chat info, long-press | |
| Trust screen | `/chats/{chatId}/trust` | Lock icon in the top bar | Safety number, QR |
| Requests | `/requests` | Chat list row | |
| Add friend | `/add` and `/u/{username}` | Invite link, QR, deep link | Shows a preview before adding |
| Moments | `/moments` | Tab | |
| Calls | `/calls` | Tab, missed-call notification | |
| Call | `/calls/{callId}` | Incoming call, call link | Present sheet opens as an overlay |
| Join by link | `/j/{token}` | Call or group link | Lobby when set (CAL-15) |
| Community | `/communities/{id}` | List, invite link | |
| You | `/you` | Tab | |
| Settings | `/settings` and `/settings/{group}/{id}` | You, search, widget | Deep link to any setting (SET-01) |
| Security centre | `/security` | Settings, alert | |
| Backup | `/backup` | Settings, alert, progress notification | |
| Focus profiles | `/focus` | Quick Settings tile, widget | |
| Data usage | `/data` | Settings, cap alert | |
| AI and models | `/ai` | Settings, AI sheet | |
| Vault | not linkable | You, logo gesture | Always passes through the Vault lock |
| Share target | `/share` | Android share sheet | Vault chats never listed |

**Launcher shortcuts (SET-21)** offer New chat, Scan QR and Record voice note. No shortcut ever names a Vault chat.



**v6 navigation additions.**

1. **Space switcher.** When more than one Space exists (SPC-01) a pill in the top bar shows the current Space; tap to switch, long-press to open Space settings. Each Space keeps its own folders, notification profile, lock and accent, and its own back stack.
2. **Command palette (SPC-03).** Pull down on the chat list, press Ctrl K on a keyboard, or tap the search field and type a slash. It finds chats, people, messages, settings and actions and runs them from the local index, without a network call.
3. **Today (SPC-02).** An optional block above the chat list: needs-reply, reminders, events, missed calls and birthdays. Off by default for Simple mode.
4. **Assistant entry (AI-37).** A sparkle button in the composer opens the assistant sheet; in the chat list the same sheet answers "Ask everything" across the Spaces the person allows. The assistant is never a tab and never a floating button over content.
5. **Desktop.** Menus, shortcuts and the palette are generated from one action table so they cannot disagree (DSK-04).

### 6.13 Component library

Every component has states: default, pressed (8% overlay), focused (2 dp ring in the accent), disabled (38% opacity), error (danger colour with icon and text), loading (skeleton or ring). Targets are at least 48 dp. Each exists in LTR and RTL and in all 11 themes, and has a golden test. ❖ is new in v6.

![Figure 2: Design system at a glance](../screens/fig-02-design-system.png)

| ID | Component | Variants | Size and shape | Notes |
|---|---|---|---|---|
| CMP-01 | Primary button | Gradient (Ember to Rose), Vault (Indigo) | Height 48, radius 14, label Label 13 to 15 | One per screen section. Verb first |
| CMP-02 | Tonal button | Default, Danger outline | Height 48, S2 surface fill | Secondary actions |
| CMP-03 | Ghost button | Default | 1.5 dp Line border | Cancel, Learn more |
| CMP-04 | Icon button | Plain, Filled, Toggle | 48 target, 24 icon | Fill weight when on |
| CMP-05 | FAB | Default, Vault, Extended | 56 by 56, radius 18, one soft shadow | Compose, Add to Vault |
| CMP-06 | Chip | Filter, Assist, Input, Suggestion | Height 32, radius 999 | Filter chips use the accent (Indigo in the Vault) |
| CMP-07 | Segmented control | 2 to 4 options | Height 36, radius 18 | Quality mode, theme |
| CMP-08 | Text field | Filled, Search, PIN, Passphrase | Height 56 (search 44), radius 14 | Helper text 12, error line in Coral with icon |
| CMP-09 | Toggle | Default, Vault | 46 by 26, thumb 20 | Always paired with a one-line explanation |
| CMP-10 | Slider | Continuous, Stepped | Track 4, thumb 20 | Value shown |
| CMP-11 | Checkbox and radio | Standard | 24 | Large target |
| CMP-12 | Avatar | Circle, Rounded square | 24, 32, 38, 48, 64, 96 | Initials fallback on a stable colour |
| CMP-13 | Badge | Count, Dot | 22 high | Counts chats, not messages (NTF-13) |
| CMP-14 | List tile | One, two, three line | 56, 72, 88 | Leading icon or avatar, trailing action |
| CMP-15 | Card | Surface, Outlined, Alert | Radius 16 | S1 fill, 5 dp severity edge for alerts |
| CMP-16 | Chat bubble | Incoming, Outgoing, Whisper, System | Radius 18, padding 14 by 10 | Time inside bottom right |
| CMP-17 | Rule badge | Per rule icon | 15 dp icon plus pill | Amber, visible to both sides |
| CMP-18 | Reaction bar | Quick, Full picker | Height 44 | Double-tap uses the chosen emoji |
| CMP-19 | Composer | Text, Voice, Edit, Reply | Min 56 | Quick-action bar is reorderable (SET-07) |
| CMP-20 | Top app bar | Standard, Large, Vault, Search | 64, Large 112 | Collapses on scroll |
| CMP-21 | Bottom navigation | 4 destinations | 80 | Labels always shown |
| CMP-22 | Navigation rail | 4 to 6 destinations | 72 wide | Labels shown when expanded |
| CMP-23 | Bottom sheet | Modal, Standard | Radius 28 | Lifts above keyboard |
| CMP-24 | Dialog | Confirm destructive only | Radius 28, max width 360 | Everything else uses sheets |
| CMP-25 | Snackbar | With Undo | 5 seconds | Undo over confirm (Section 6.7) |
| CMP-26 | Banner | Info, Warning | Full width | Persistent until acted on |
| CMP-27 | Alert card | Info, Notice, Warning, Critical | 84 or 118 high | Section 11.7 |
| CMP-28 | PIN pad | 3 by 4, scrambled option | Keys 52, gap 12 | Custom in-app widget, no sounds that leak digits |
| CMP-29 | Stat ring | Storage, Readiness | 80 to 92, stroke 9 to 10 | Colour plus number plus word |
| CMP-30 | Progress | Linear, Ring, Segmented | 4 to 10 | Known durations only |
| CMP-31 | Skeleton | List row, Grid cell, Card | Matches final | Never a blocking spinner under 400 ms |
| CMP-32 | Empty state | Chat, Vault, Backup | Icon 64 to 96 duotone, one line, one action | Teaches, never blames |
| CMP-33 | ❖ Space switcher | Chip, Sheet | Chip height 32, sheet radius 28 | Shows unread dots per Space |
| CMP-34 | ❖ Status chip | Inline, Picker | Height 28, radius 999 | Emoji plus text, end-time ring |
| CMP-35 | ❖ Command palette | Overlay, Sheet | Max width 640, row 52 | Keyboard first, recent on top |
| CMP-36 | ❖ Effect layer | Confetti, Balloons, Hearts, Whisper fade, Lanterns | Full screen, pointer-events none | Under 800 ms of GPU work, off under reduce-motion |
| CMP-37 | ❖ Call tile | Video, Audio, Presenting | 16:9 and 1:1, radius 16 | Quality ring, speaker glow, hand raise |
| CMP-38 | ❖ Ink canvas | Pen, Marker, Eraser | Full screen, 60 fps | Palm rejection, pressure curve, undo 50 |
| CMP-39 | ❖ Today card | Reminder, Needs reply, Event, Birthday | Radius 16, 72 to 120 high | Swipe to snooze or done |
| CMP-40 | ❖ Theme swatch and contrast meter | Swatch, Meter | Swatch 44, meter 8 high | Shows ratio and AA pass or fail |
| CMP-41 | ❖ Audience picker | Lists, People | Sheet, row 56 | Used by Status, Moments, privacy |
| CMP-42 | ❖ Sticker tile | Static, Animated, Pack header | Grid 72, header 48 | Lazy decode, pause off screen |
| CMP-43 | ❖ Error boundary card | Inline, Full screen | Radius 16 | Retry, Report, never a red screen |
| CMP-44 | ❖ AI action card | Draft, Task, Reminder, Schedule | Radius 16, buttons Approve and Edit | Shows on-device or cloud label |
| CMP-45 | ❖ Citation chip | Message, File, Page | Height 28, radius 999 | Opens the source at the exact place |


### 6.14 Design tokens

One file, `docs/blueprint/design-tokens.json`, is the source. A script in `tools/` (written in P01) generates the Dart theme classes from it and fails when a token is missing in any theme. Contents: brand colours and gradients, 11 themes with 20 tokens each, 12 accents with a fill per theme, spacing (4, 8, 12, 16, 20, 24, 32, 40, 48, 64, 80), radii, motion durations and spring, type roles, window classes, target sizes and font-scale limits. No colour, size or duration literal is allowed outside the generated files; `tools/check-reality.mjs` enforces it.

### 6.15 Urdu and bidirectional typography

| Topic | Rule |
| --- | --- |
| Body font | Noto Naskh Arabic for Urdu runs in chat, settings and lists, 16 to 17 sp, line height 1.7 to 1.8 |
| Display font | Noto Nastaliq Urdu for large text of 20 sp and up, and for message text when the person turns on the Nastaliq message style (EXP-09) at 18 sp or more. Nastaliq needs line height near 2.0 and extra top padding because glyphs stack diagonally |
| Mixed text | Each run uses its own font: Inter for Latin, Naskh for Arabic script. Isolate numbers, usernames and links with bidirectional isolates so punctuation does not jump |
| Direction | Direction follows the first strong character of each message. The bubble side follows the author, not the language |
| Numerals | Western digits by default. Eastern Arabic digits optional (SET-09). Safety numbers, codes and recovery words always use JetBrains Mono and Western digits |
| Truncation | Ellipsis at the end of the reading direction. Long names use a long-press to read in full |
| Roman Urdu | Chip offers conversion (AI-10). The original is kept, the converted text replaces it only on tap |
| Alignment | Text aligns to its own direction in lists. Timestamps sit at the end of the bubble in the reading direction |
| Icons | Mirror directional icons (back, forward, send, undo, redo). Do not mirror clocks, play, checks, the logo |
| Search | Normalise Urdu letter variants (for example Arabic and Urdu forms of ye and kaf) so search finds both |
| Testing | Pseudo-locale with long strings, a right-to-left golden at five widths for every main screen, and a native Urdu reviewer for all copy |


### 6.16 Illustration, motion, sound and haptics

| Topic | Rule |
| --- | --- |
| Illustration | Duotone Phosphor icons at 64 to 96 dp in Glow on Dusk. No people illustrations, no mascots. Empty states are calm and short |
| Imagery | Real photos only when they are the person's own. Store graphics use the mark on Ink with a rose glow |
| Motion catalogue | Send: bubble rises 8 dp and fades in over 200 ms. Whisper Send: spring scale 0.96 to 1 with a soft fade. Sheet: spring from the bottom, 320 ms. Vault enter: 200 ms cross-fade to Indigo. Check-in tick: 120 ms. Reduce motion replaces every spring with a 120 ms fade |
| Sound | Send, receive, call, alert, Hush on and off, Vault lock. Short, soft, original. Different pitch family for the Vault so it is recognisable without looking |
| Haptics | Tick on send, medium pulse on long-press, double tick on Whisper arm, buzz on wrong PIN. Per-contact patterns for the hearing suite (LOC-07) |
| Dark patterns | Banned: fake urgency, hidden decline buttons, confirm-shaming, pre-ticked sharing. Every consent has equal-weight Accept and Decline |


### 6.17 Screen gallery

Every figure is drawn from the tokens above, so the pictures and the app cannot drift apart. Each is also a PNG in `docs/blueprint/screens/`. The tables in Sections 6.11 and 16 describe the same screens as text, so nothing exists only as a picture.

![Figure 6: Chat list and chat](../screens/fig-06-chat-list-and-chat.png)

**Chat list and chat.** Chat list and chat: identity and the Hush moon on top, search, filter chips, Requests row, 72 dp rows; in the chat the lock and Verified line open the Trust screen.

![Figure 7: The Vault](../screens/fig-07-vault.png)

**The Vault.** The Vault: its own lock screen with an in-app PIN pad, an Indigo surface, a storage ring with the checkup state, tiles by content type and a blurred gallery.

![Figure 8: Presenting, calls and backup](../screens/fig-08-present-backup.png)

**Presenting, calls and backup.** Presenting, calls and backup: six sources with the reason when one is unavailable, a red sharing bar with Pause and Stop, and a readiness score on the backup screen.

![Figure 9: Settings, alerts and AI](../screens/fig-09-settings-alerts-ai.png)

**Settings, alerts and AI.** Settings, alerts and AI: search, Security checkup, presets and 14 groups; alerts as cards with a coloured edge; the AI sheet says where each action runs.

![Figure 10: First run](../screens/fig-10-onboarding.png)

**First run.** First run: welcome, Secure setup and Add a friend in under a minute, with no contact upload.

![Figure 11: Tablet and desktop](../screens/fig-11-tablet.png)

**Tablet and desktop.** Tablet and desktop: rail, list, chat and info panes with shortcuts and drag and drop.

![Figure 12: Lockdown, Focus, Data usage and Simple mode](../screens/fig-12-new-screens.png)

**Lockdown, Focus, Data usage and Simple mode.** Lockdown mode, Focus profiles, Data usage and Simple mode.

![Figure 13: Right to left (Urdu)](../screens/fig-13-rtl.png)

**Right to left (Urdu).** Right to left: the full layout mirrors for Urdu; Section 6.15 holds the typography rules.

![Figure 14: Eleven themes](../screens/fig-14-themes.png)

**Eleven themes.** The eleven surface themes on the same chat screen.

![Figure 15: Accents and typography](../screens/fig-15-accents-typography.png)

**Accents and typography.** Twelve accents and the type scale in Latin, Naskh and Nastaliq.

![Figure 16: AI assistant with approval cards](../screens/fig-16-ai-assistant.png)

**AI assistant with approval cards.** The assistant: Ask everything with cited sources, and an approval card that waits for Approve before anything changes.

![Figure 17: Spaces, Today, command palette and Communities](../screens/fig-17-spaces-today-palette.png)

**Spaces, Today, command palette and Communities.** Spaces with a switcher, the Today view, the command palette searched on the phone, and Communities with announcements and sub-groups.

![Figure 18: Expression: effects, stickers, ink, status and profile cards](../screens/fig-18-expression.png)

**Expression: effects, stickers, ink, status and profile cards.** Expression: message effects, sticker packs, ink messages, status and profile cards.

![Figure 19: Calls and presenting in v6](../screens/fig-19-calls-v6.png)

**Calls and presenting in v6.** Calls in v6: layouts, live captions, per-person quality rings and breakout rooms.

![Figure 20: Desktop three-pane layout](../screens/fig-20-desktop.png)

**Desktop three-pane layout.** Desktop at 1440 dp: rail, list, chat, inspector, menu bar and shortcut hints.

![Figure 21: Architecture and data flow](../screens/fig-21-architecture.png)

**Architecture and data flow.** Architecture and data flow: client, Rust core, gateway and stores.

![Figure 22: Performance budgets](../screens/fig-22-performance.png)

**Performance budgets.** Performance budgets against the T1 reference phone.

![Figure 23: Build phases and prompt pack](../screens/fig-23-roadmap.png)

**Build phases and prompt pack.** Build phases and the 148-slice prompt pack.

![Figure 24: Icon sheet](../screens/fig-24-icons.png)

**Icon sheet.** The icon sheet: every Phosphor icon the app uses, with its function.
