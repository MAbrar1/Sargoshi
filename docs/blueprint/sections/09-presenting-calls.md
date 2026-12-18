## 9. Presenting, screen sharing and calls

### 9.1 Call design

| Part | Design |
| --- | --- |
| Signalling | Sent inside the encrypted chat session. The server learns that a call happened and when |
| 1-on-1 media | WebRTC peer to peer with relay fallback. With PRV-12 (always relay) the other person never sees your IP address |
| Group media | WebRTC through an open-source SFU such as LiveKit, with frame-level end-to-end encryption. Confirm E2EE support for Flutter before committing (unverified) |
| Media keys | Derived from the chat session, rotated when anyone joins or leaves. A 4-emoji code (CAL-14) lets both sides verify the call |
| Native integration | Android: self-managed Telecom connection and a high-priority incoming-call notification. iOS: PushKit and CallKit |
| Network changes | Wi-Fi to mobile data handover without dropping the call (CAL-16) |
| Low data | Low-data mode caps video resolution and prefers audio |
| What the server sees | Who is in a call and when. Say so in the privacy policy |

### 9.2 What each Android version allows (verified 20 Nov 2026 from Android developer documentation unless noted)

Roughly 35% of Android phones in Pakistan run Android 14, 15 or 16, and about 45% run Android 11 to 13 (StatCounter, July 2026). That makes in-app presenting essential, because it is the only app-scoped option on older phones.

| Source | Android 8 to 13 | Android 14 | Android 15 and up |
| --- | --- | --- | --- |
| Entire screen (SHR-01) | Yes. The system asks for consent every session | Yes | Yes. A status-bar stop chip shows (from 15 QPR1, secondary source) |
| One app (SHR-02) | **No** | Only on phones that include the single-app picker (it reached Pixel in 14 QPR2) | Yes on all devices. The picker excludes the status bar, navigation bar and notifications from what viewers see |
| Present from inside Sargoshi (SHR-03, SHR-04, SHR-06) | Yes | Yes | Yes |
| Device audio (SHR-05) | Android 10 and up, only from apps that allow capture | Same | Same |
| Switch app mid-share | Not possible | Not possible | A task-switcher feature was seen in development but not confirmed as shipped. Plan on a new consent (SHR-10) |
| Share ends on screen lock | Behaviour varies | Behaviour varies | Ends (15 QPR1 per a secondary source). Show "Sharing stopped" and offer restart |

### 9.3 The source sheet

Tapping **Present** in a call opens one sheet. Unavailable choices are shown with a short reason, never hidden without explanation.

| Choice | What viewers see | Version needs | Notes |
| --- | --- | --- | --- |
| Entire screen | Your whole display | All | Notification text hidden (SHR-07). Do Not Disturb prompt |
| One app | Only that app's window | Android 14 and up where offered | The system picker chooses the app. Sargoshi cannot choose for the user |
| File or photo | The item, page by page, with a laser pointer | All | PDF, image, video, slides, note. Nothing else on the phone is visible |
| Camera | Rear or front camera | All | Flip, torch, zoom. For "show me this" moments |
| Whiteboard | A shared canvas | All | Pen, shapes, text, laser pointer, cursors with names. Export to the Vault |
| Audio only | Sound from your phone | Android 10 and up | Apps that block capture stay silent |

### 9.4 Presenter experience and safety

| Moment | What happens |
| --- | --- |
| Before sharing | A short checklist: Turn on Do Not Disturb, close private apps, hide notification text. One tap applies the first and third |
| Consent | The system consent dialog appears every session. The consent token works once, so the app asks again after a stop |
| While sharing | A persistent red bar "You're sharing your screen" with Pause and Stop (ALR-14). An optional floating control needs the "draw over other apps" permission and is off by default. The status-bar stop chip is the fallback |
| Secure windows | Apps that mark their windows secure appear black to viewers. Sargoshi's own Vault and PIN screens always do |
| Pause | Viewers see "Presenter paused" while the presenter works privately |
| Quality | **Text and slides**: sharp, 5 to 10 frames per second. **Smooth motion**: up to 30. **Auto** adapts. Static screens send few frames, so slides cost little data |
| Switching source | Opens the sheet again. A new system consent may be needed |
| Stopping | Stop, screen lock (on versions that end the share), call end, another projection starting, or the app being killed. Each shows a clear message |
| After | Nothing about the share is stored unless the presenter recorded it |

### 9.5 Audience, collaboration and recording

- **Who can view and present (SHR-11).** The host chooses everyone, selected people, or admins only. Viewers can zoom, pan, pin the presenter, or follow the presenter.
- **Viewer pointer (SHR-13).** A viewer holds to draw a temporary laser pointer on the shared view. There is no remote control, by design: Android does not allow it without an accessibility service, and Sargoshi will not ask for one.
- **Whiteboard (SHR-06).** Up to 8 people draw at once. Each cursor carries a name. Export to the Vault as an image or PDF.
- **Recording (SHR-12).** Only the host can start it. Every participant sees a recording indicator and a one-line notice. The file is saved straight into the Vault, never the gallery.
- **Viewer screenshots.** Cannot be prevented. A one-time hint says so (R-19).
- **Two presenters (SHR-14).** Version 2.

### 9.6 Technical notes for the builders

1. A projection token is single-use on Android 14 and up. Reusing it throws a security exception. Create the virtual display once per token and handle the stop callback.
2. A foreground service of the media-projection type, with its permission, must run during the share on Android 14 and up.
3. Register the projection callbacks (resize, visibility, stop) and update the UI.
4. Android 15 lets other apps detect that they are being captured. Banking apps may blank themselves. Tell the presenter that blank windows are expected.
5. Frame rate and resolution come from the quality mode. Use a WebRTC screen capturer (LiveKit's screen share API) rather than a custom capture loop.
6. On iOS, use a broadcast upload extension started from the system picker. Extensions have strict memory limits (verify), so cap resolution.
7. In desktop (v2), share a window or a monitor through the desktop app (DSK-04).

### 9.7 Presenting additions in v5

- **Presenter notes and timer (SHR-15).** Notes attach to a slide or file page and show only on the presenter's device, with a private timer.
- **Freeze frame (SHR-16).** A button freezes the current frame for viewers so the presenter can annotate it, then releases it.
- **Scenes (SHR-17, v2).** Save layouts such as "slides with small camera" and switch with one tap.
- **Live progress notification (NTF-16).** The ongoing share notification uses the Android 16 progress style where available, with Pause and Stop actions, and a standard ongoing notification on older Android. Text is generic.
- **Quality report (CAL-23).** After a share with dropped frames, one tap sends network statistics only.
- **Classroom mode (CAL-22, v2).** Up to 100 viewers with speakers on stage. Because this needs an SFU and is costly, it ships behind a flag after cost per active user is measured.

### 9.8 Calls and presenting in v6

v6 adds nine call rows (CAL-26 to CAL-34) without changing the call state machine of Engine spec D. How they fit:

1. **Large calls (CAL-26).** Above 8 people the client switches to simulcast: it sends three layers and receives only the layers it displays, so a 32-person call on a T2 phone shows 6 to 9 tiles and keeps the rest as audio.
2. **Recording with consent (CAL-27).** Recording starts only after every participant sees the indicator and the host's device has the saved file. The file is encrypted into the Vault or a chosen folder; it is never uploaded by default.
3. **Layouts (CAL-28), studio audio (CAL-29), push-to-talk (CAL-30).** All are client-side choices that change what is rendered or captured, not what the server relays.
4. **Breakout rooms (CAL-31).** The host device assigns participants to rooms; each room is a separate end-to-end encrypted call with its own keys. Recalling everyone closes the rooms.
5. **Live streams (CAL-32).** One-to-many audio or video with comments and reactions through a relay that scales by cascading. Viewers cannot be seen by each other unless they speak. Cost per viewer-minute is measured in the beta before limits are set (R-52).
6. **Per-person quality (CAL-33), speed dial (CAL-34).** The ring on each tile reads local statistics, never server logs.

Captions in calls use the on-device speech model (AI-06) and are labelled "on this phone". Where the model is not available the caption button is hidden, not disabled.
