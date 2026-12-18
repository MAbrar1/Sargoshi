## 11. Notifications and alerts

### 11.1 Principles

1. The server never knows what a message says. Push messages are wake-ups with no sender, no text, no count.
2. The phone builds the notification after fetching and decrypting, so privacy rules run locally.
3. Alerts are for decisions, notifications are for news.
4. Quiet by default: grouping, rate limits and Hush mode are on from day one.
5. Never silent about security. Critical alerts cannot be muted.

### 11.2 Delivery pipeline

| Step | What happens |
| --- | --- |
| 1 | The server queues the encrypted envelope for the device and sends a wake-up through FCM (Android) or APNs (iOS) with a fixed payload such as `{"v":1,"t":"wake"}` |
| 2 | The app wakes, fetches waiting envelopes, decrypts them. Messages for Vault chats are sealed into the Vault inbox (Section 8.5) |
| 3 | The rules engine (11.3) decides whether to show anything, and how |
| 4 | The app posts a local notification, or a generic "You have new messages" if the fetch fails within about 10 seconds |
| 5 | On iOS the same work runs in a notification service extension with a tight memory limit. Test decryption in it before promising iOS parity |
| 6 | The notification health check (NTF-07) tests the whole path and names the weak step |

### 11.3 Rules engine, in this exact order (fixed from v3)

| Order | Rule | Result |
| --- | --- | --- |
| 1 | Is it a Critical alert? | Always shown. Skips every later rule |
| 2 | Is the chat muted? | Silent. Counts show only in the app |
| 3 | Is Hush mode on? | Hold unless the sender is a priority contact (NTF-11), it is a repeat call (NTF-12), or AI-19 marks it urgent |
| 4 | Is it a Vault chat? | "New message", or nothing if the person chose silent. Never name or text |
| 5 | Privacy level (NTF-05) | Show name and text, or name only, or "New message" |
| 6 | Grouping (NTF-10) | One notification per chat. After 5 messages in 30 seconds, collapse to "5 new messages" |
| 7 | Rate limit | At most one sound per chat per 30 seconds, then vibrate only |
| 8 | Badge (NTF-13) | Number of chats with unread messages. Muted chats excluded unless the person turns that on |

### 11.4 Channels (Android)

| Channel | Importance | Default sound | Contains |
| --- | --- | --- | --- |
| Messages | High | Sargoshi chime | Chat messages |
| Mentions and replies | High | Chime | Mentions, replies, reactions (reactions off by default) |
| Calls | Max (ring) | Ringtone | Incoming and missed calls |
| Moments | Default | None | New moments from close friends |
| Group activity | Low | None | Joins, events, polls |
| Reminders | High | Soft tone | Message reminders, event reminders, ID document reminders |
| Security alerts | High | Alert tone | ALR alerts. Cannot be switched off |
| Safety check-in | High | Alert tone | SAF-11 timers |
| Safety and account | Default | None | Report outcomes, ban notices, appeal updates |
| Backup and restore | Low | None | Backup finished, restore progress |
| System | Low | None | Updates |
| Calls and sharing in progress | Low | None | Ongoing notification the system requires |

### 11.5 Permission and reliability handling

| Case | Handling |
| --- | --- |
| Notification permission denied (Android 13 and up) | The app keeps working. A card in the chat list explains the cost and opens system settings. Asked in context, not at first launch |
| Aggressive battery rules (Xiaomi, Oppo, Vivo, Samsung and others) | Health check detects, shows the exact settings page per brand with a short guide, re-checks after return |
| Phones without Google services | Not supported at launch because FCM is unavailable. State this on the store page. Alternatives (maker push services or a persistent connection) are a later scope decision |
| Push token changes | Re-register on every launch. Server drops stale tokens |
| Flood after a long offline period | One summary notification per chat, not hundreds |

### 11.6 Hush mode

| Setting | Options |
| --- | --- |
| Turn on | Schedule (days and times), or manual: 1 hour, until tomorrow, until I turn it off |
| Allowed through | Priority contacts, repeat callers, urgent messages (AI-19), all security alerts (locked on) |
| While on | A moon icon shows in the chat list header |
| Auto-reply | Optional (AI-23) |

### 11.7 Alert system

| Level | Colour | How it looks | Can Hush mode hold it? |
| --- | --- | --- | --- |
| Info | Sky | Banner for 4 seconds, or an entry in the notification centre | Yes |
| Notice | Mist | Dismissible card in the chat list or Settings | Yes |
| Warning | Amber | Persistent card or banner until the person acts or dismisses. A notification with the default sound | Yes |
| Critical | Coral | Bottom sheet that needs a choice, plus a high-importance notification | **No, never** |

28 alerts. Critical alerts always show, even in Hush mode. Alerts never contain message text.

| ID | Trigger | Severity | Where it shows | Actions |
|---|---|---|---|---|
| ALR-01 | A new device was linked | Critical | Push on all your devices, sheet, notification centre | Review device, This wasn't me |
| ALR-02 | A contact's safety number changed | Warning | A banner at the top of that chat. It is a chat banner, not a notification, so Hush mode does not affect it. It cannot be dismissed without a choice | Verify, Continue anyway |
| ALR-03 | A sign-in code was requested | Warning | Push to your existing devices | This was me, This wasn't me |
| ALR-04 | Wrong Vault or app PIN 3 times | Critical | Local sheet and a saved log entry | Try later, Reset |
| ALR-05 | No backup, or backup older than 7 days with failures, or older than 30 days | Notice, then Warning | Card in Settings and the chat list | Back up now |
| ALR-06 | Push health check failed | Warning | Card in the chat list | Fix notifications |
| ALR-07 | Registration lock or recovery key changed | Critical | Push on all devices | Review, This wasn't me |
| ALR-08 | Scam or phishing risk (AI-11) | Warning | Banner above the message | Why?, Report, Ignore |
| ALR-09 | Integrity check failed, or rooted or jailbroken | Warning | Card in Settings > Security | Learn more. Never blocks use |
| ALR-10 | Storage low | Notice, then Warning | Card in Settings | Free up space |
| ALR-11 | App too old for the protocol | Critical | Full-screen sheet | Update now |
| ALR-12 | Invite or call link about to expire | Info | Banner | Make a new link |
| ALR-13 | Moderator action on your account | Critical | Push, sheet, notification centre | See the reason, Appeal |
| ALR-14 | Screen share or call in progress | Notice (persistent) | Ongoing notification and in-app bar | Stop sharing, Return to call |
| ALR-15 | Vault checkup found a risk | Warning | Card in Security centre | Fix now |
| ALR-16 | Check-in timer about to expire | Warning | Notification with sound. The one Warning that Hush mode never holds, because the person set the timer | I'm safe, Add time |
| ALR-17 | Restore drill failed | Warning | Card in Backup dashboard | Back up again, Learn more |
| ALR-18 | Suspicious device-link request (ACC-17) | Critical | Push on all devices and a sheet | Deny, Review |
| ALR-19 | Lockdown mode is on | Notice (persistent) | Card in the chat list and Security centre | Review, Turn off |
| ALR-20 | This device was signed out and wiped by you (ACC-16) | Notice | Sheet on the next open | Sign in again, Learn more |
| ALR-21 | Update available from the verified channel (ADM-08) | Notice, Critical for security fixes | Card, or a full-screen sheet for Critical | Update now, Later |
| ALR-22 | Network outage detected (NET-10) | Info | Banner in the chat list | See options |
| ALR-23 | Data cap near (NET-11) | Notice | Card in Settings | See usage, Change cap |
| ALR-24 | ❖ Safe mode started after repeated crashes (PRF-07) | Notice | Card in the chat list and Settings > Advanced | Export diagnostics, Restart normally |
| ALR-25 | ❖ Database repaired from backup or integrity check failed (PRF-05) | Warning | Sheet on next open and Security centre | See what changed, Run backup check |
| ALR-26 | ❖ A feature was switched off remotely (PRF-14) | Info | Banner on that feature and What is new | Learn why |
| ALR-27 | ❖ A call or presentation is being recorded (CAL-27, SHR-12) | Notice (persistent) | Ongoing notification and in-call bar for everyone | Leave, Ask to stop |
| ALR-28 | ❖ AI used the cloud for one request (AI-22, AI-62) | Info | Entry in the AI activity log and a quiet toast | Review, Turn cloud AI off |

**Optional email alerts.** "Email me about security events" sends only ALR-01, ALR-03, ALR-07 and ALR-18, with no message content. Off until a verified email is added.
