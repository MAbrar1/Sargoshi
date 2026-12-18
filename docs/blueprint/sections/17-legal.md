## 17. Store, legal and Pakistan compliance

This is a research checklist, not legal advice. Confirm each item on the store's current page and with a Pakistani technology lawyer before launch.

| Area | Requirement | Status |
| --- | --- | --- |
| Google Play: target level | Target Android 16 (API 36) for new apps and updates from 31 Aug 2026. Expect the next level (37) to be required about a year later, following the usual pattern | Carried. The 2027 step is a pattern, unverified |
| Google Play: child safety | Self-certify: public CSAE standards page, in-app report and block, CSAM reporting process, named contact | Carried |
| Google Play: broad media permission | Play restricts broad photo and video access permissions to apps whose core function needs them. Use the system Photo Picker first. The footprint scan (VLT-27) must fall back to Photo Picker or a user-chosen folder if Play refuses broad access | New, unverified. Check the current policy |
| Google Play: foreground services | Screen share needs a foreground service of the media-projection type and its permission, declared in the Play Console | Verified 20 Nov 2026 from Android docs. Declaration form is a Play step |
| Google Play: disguised icons | Offer only person-chosen alternative icons and names, never deceptive defaults | Unverified. Check policy before VLT-17 |
| Google Play: accessibility API | Sargoshi does not use the accessibility service API | Design rule |
| Google Play: listing | Data Safety form, content rating, privacy policy, $25 once. New personal accounts need a 14-day closed test with 12 testers | Carried |
| Android backup | `allowBackup="false"` with data-extraction rules for cloud backup and device transfer | Verified 20 Nov 2026 |
| Apple: export | Set `ITSAppUsesNonExemptEncryption`. Answer the questionnaire | Carried. Ask an adviser |
| Apple: listing | Privacy labels, privacy manifest, user-generated-content controls, in-app account deletion, $99 per year | Carried |
| US launch | State app-store age-verification laws can reach messaging apps | Carried, one secondary source |
| Pakistan: OTT licensing | July 2024 PTA draft: 15-year licence, local registration, data stored in Pakistan, 12 months to comply | Carried. Proposed, not law |
| Pakistan: data law | No comprehensive personal-data law enacted as of reviews dated May to Sept 2026. Data offences run through PECA | Carried |
| Recording and intruder photos | Local consent rules vary. Show consent text. Off by default. Check with counsel | New, unverified |
| Chat import | The person imports their own export. Do not read other apps' protected data | Design rule |
| Your paperwork | Privacy policy, terms, copyright takedown, minimum age, CSAE page, transparency policy, trademark search and filing, disclosure policy | Your task |
| Android 16 progress notifications | `Notification.ProgressStyle` is a platform API with promoted-visibility rules. Use the standard ongoing notification on older Android | Verified 22 Nov 2026 from Android docs |
| Distribution outside Play | Direct APK downloads need signed manifests and clear fingerprints. Other stores have their own rules | Unverified. Check each store |
| Minors and age | Pakistani courts were reported to be examining social media and minors, and a PTA and Meta online-safety letter of intent was reported. Build the age gate (ACC-21) and family accounts (SAF-12) and ask counsel what age and parental rules apply | Unverified detail. Ask counsel |
| Connection resilience in Pakistan | NET-08, NET-09 and proxy links may attract regulatory attention. Get a legal opinion before shipping them | Your task, R-33 |
| Logo and name | Run a trademark and design-mark search for the name and the mark before launch (R-39) | Your task |
| Payment links | PAY-02 deep links to local payment apps need a legal and technical review. Sargoshi never holds money | Unverified |
| Help directory | SAF-15 numbers and links must be verified before each release | Design rule |
| Prayer times | Calculated on the phone from a chosen city and method. No data collected | Design rule |

**Practical approach.** Build to GDPR-level privacy now, keep region-pinned storage possible, and ask counsel early what lawful-access or registration duties would apply to an encrypted messenger.
