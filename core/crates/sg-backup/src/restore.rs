//! @summary Restore planner (chats first, media later), resumable journal, one-chat newer-wins merge, time travel and readiness score (SG:ENG-35).
use crate::SgResult;
use sg_proto::SgError;
use std::collections::BTreeMap;
use std::fs;
use std::path::PathBuf;

/// Item category used by the restore planner.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub enum RestoreKind {
    /// Chat messages and conversation metadata restored first.
    Chats,
    /// Media attachments restored after chats.
    Media,
}

/// One item to restore from a backup.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RestoreItem {
    /// Stable item identifier used in progress logs.
    pub key: String,
    /// Item category.
    pub kind: RestoreKind,
    /// Original item bytes.
    pub bytes: Vec<u8>,
    /// Last update timestamp in milliseconds.
    pub updated_at_ms: u64,
}

/// Ordered restore plan with chats before media.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RestorePlan {
    /// Planned items in restore order.
    pub items: Vec<RestoreItem>,
    /// Sum of item byte lengths.
    pub total_bytes: u64,
}

/// Builds a restore plan that restores chats first and media later while
/// preserving input order inside each category.
#[must_use]
pub fn plan_restore(items: Vec<RestoreItem>) -> RestorePlan {
    let mut chats = Vec::new();
    let mut media = Vec::new();
    for item in items {
        match item.kind {
            RestoreKind::Chats => chats.push(item),
            RestoreKind::Media => media.push(item),
        }
    }
    let total_bytes = chats
        .iter()
        .chain(media.iter())
        .map(|item| item.bytes.len() as u64)
        .sum();
    chats.extend(media);
    RestorePlan {
        items: chats,
        total_bytes,
    }
}

/// Journal recording the next restore index so an interrupted restore resumes
/// without redoing completed items.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RestoreJournal {
    /// Next item index to apply.
    pub next_index: usize,
}

impl RestoreJournal {
    /// Creates an empty journal.
    #[must_use]
    pub fn new() -> Self {
        Self { next_index: 0 }
    }

    /// Encodes the journal in a strict line format.
    #[must_use]
    pub fn encode(&self) -> String {
        format!("SGRJ1\nnext={}\n", self.next_index)
    }

    /// Parses a journal, rejecting malformed or trailing data.
    ///
    /// # Errors
    /// Returns [`SgError::MalformedStream`] for invalid journal data.
    pub fn decode(data: &str) -> SgResult<Self> {
        let mut lines = data.split('\n');
        if lines.next() != Some("SGRJ1") {
            return Err(SgError::MalformedStream);
        }
        let next_line = lines.next().ok_or(SgError::MalformedStream)?;
        let digits = next_line
            .strip_prefix("next=")
            .ok_or(SgError::MalformedStream)?;
        if digits.is_empty() || !digits.bytes().all(|b| b.is_ascii_digit()) {
            return Err(SgError::MalformedStream);
        }
        let next_index = digits
            .parse::<usize>()
            .map_err(|_| SgError::MalformedStream)?;
        let rest: Vec<&str> = lines.collect();
        if rest != vec![""] {
            return Err(SgError::MalformedStream);
        }
        Ok(Self { next_index })
    }
}

impl Default for RestoreJournal {
    fn default() -> Self {
        Self::new()
    }
}

/// Persistence abstraction for restore journal.
pub trait JournalStore {
    /// Loads the saved journal, or `None` if none exists.
    fn load(&self) -> SgResult<Option<RestoreJournal>>;
    /// Persists the journal atomically.
    fn save(&self, journal: &RestoreJournal) -> SgResult<()>;
}

/// Local file journal store backed by an atomic temp-file rename.
#[derive(Debug, Clone)]
pub struct LocalJournalStore {
    path: PathBuf,
}

impl LocalJournalStore {
    /// Creates a file journal store at `path`.
    #[must_use]
    pub fn new(path: impl Into<PathBuf>) -> Self {
        Self { path: path.into() }
    }
}

impl JournalStore for LocalJournalStore {
    fn load(&self) -> SgResult<Option<RestoreJournal>> {
        match fs::read_to_string(&self.path) {
            Ok(text) => Ok(Some(RestoreJournal::decode(&text)?)),
            Err(error) if error.kind() == std::io::ErrorKind::NotFound => Ok(None),
            Err(_) => Err(SgError::Io),
        }
    }

    fn save(&self, journal: &RestoreJournal) -> SgResult<()> {
        if let Some(parent) = self.path.parent() {
            fs::create_dir_all(parent).map_err(|_| SgError::Io)?;
        }
        let temp = self.path.with_extension("sgpart");
        fs::write(&temp, journal.encode()).map_err(|_| SgError::Io)?;
        fs::rename(&temp, &self.path).map_err(|_| SgError::Io)?;
        Ok(())
    }
}

/// Result of one restore resume call.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RestoreProgress {
    /// True when every planned item was applied.
    pub completed: bool,
    /// Next item index to apply on the next resume call.
    pub next_index: usize,
    /// Items applied during this call.
    pub applied: usize,
}

/// Resumes a restore from `journal.next_index`. When `interrupt_after` is set,
/// returns after applying that many items without marking completion, leaving
/// the journal at the next unapplied index.
///
/// # Errors
/// Returns the first apply error without advancing past the failed item.
pub fn resume_restore(
    plan: &RestorePlan,
    journal: &mut RestoreJournal,
    interrupt_after: Option<usize>,
    apply: &mut dyn FnMut(&RestoreItem) -> SgResult<()>,
) -> SgResult<RestoreProgress> {
    if journal.next_index > plan.items.len() {
        return Err(SgError::InvalidParameters);
    }
    let mut applied = 0_usize;
    while journal.next_index < plan.items.len() {
        let Some(item) = plan.items.get(journal.next_index) else {
            break;
        };
        apply(item)?;
        journal.next_index += 1;
        applied += 1;
        if interrupt_after == Some(applied) {
            return Ok(RestoreProgress {
                completed: false,
                next_index: journal.next_index,
                applied,
            });
        }
    }
    Ok(RestoreProgress {
        completed: true,
        next_index: journal.next_index,
        applied,
    })
}

/// Resumes a restore with journal persistence after every applied item.
///
/// # Errors
/// Returns apply, journal load or journal save errors.
pub fn resume_restore_persisted(
    plan: &RestorePlan,
    store: &dyn JournalStore,
    interrupt_after: Option<usize>,
    apply: &mut dyn FnMut(&RestoreItem) -> SgResult<()>,
) -> SgResult<RestoreProgress> {
    let mut journal = store.load()?.unwrap_or_default();
    let mut applied = 0_usize;
    if journal.next_index > plan.items.len() {
        return Err(SgError::InvalidParameters);
    }
    while journal.next_index < plan.items.len() {
        let Some(item) = plan.items.get(journal.next_index) else {
            break;
        };
        apply(item)?;
        journal.next_index += 1;
        store.save(&journal)?;
        applied += 1;
        if interrupt_after == Some(applied) {
            return Ok(RestoreProgress {
                completed: false,
                next_index: journal.next_index,
                applied,
            });
        }
    }
    Ok(RestoreProgress {
        completed: true,
        next_index: journal.next_index,
        applied,
    })
}

/// One chat message considered by a one-chat merge.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ChatMessage {
    /// Stable message identifier.
    pub id: String,
    /// Message body bytes.
    pub body: Vec<u8>,
    /// Send time in milliseconds.
    pub sent_at_ms: u64,
}

/// Merges incoming chat messages into existing messages: messages with newer
/// timestamps win, older copies never overwrite newer ones, and new ids are
/// added. Output is sorted by send time then id.
#[must_use]
pub fn merge_chat(existing: &[ChatMessage], incoming: &[ChatMessage]) -> Vec<ChatMessage> {
    let mut merged: BTreeMap<String, ChatMessage> = BTreeMap::new();
    for message in existing {
        match merged.get(&message.id) {
            Some(current) if current.sent_at_ms >= message.sent_at_ms => {}
            _ => {
                merged.insert(message.id.clone(), message.clone());
            }
        }
    }
    for message in incoming {
        match merged.get(&message.id) {
            Some(current) if current.sent_at_ms >= message.sent_at_ms => {}
            _ => {
                merged.insert(message.id.clone(), message.clone());
            }
        }
    }
    let mut out: Vec<ChatMessage> = merged.into_values().collect();
    out.sort_by(|a, b| a.sent_at_ms.cmp(&b.sent_at_ms).then(a.id.cmp(&b.id)));
    out
}

/// Snapshot entry in a time-travel timeline.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TimelineSnapshot {
    /// Snapshot id.
    pub id: u64,
    /// Snapshot time in milliseconds.
    pub taken_at_ms: u64,
    /// Snapshot payload bytes.
    pub payload: Vec<u8>,
}

/// Timeline of snapshots supporting point-in-time selection.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SnapshotTimeline {
    snapshots: Vec<TimelineSnapshot>,
}

impl SnapshotTimeline {
    /// Creates a timeline sorted ascending by snapshot time.
    #[must_use]
    pub fn new(mut snapshots: Vec<TimelineSnapshot>) -> Self {
        snapshots.sort_by_key(|snapshot| snapshot.taken_at_ms);
        Self { snapshots }
    }

    /// Returns the newest snapshot taken at or before `timestamp_ms`.
    #[must_use]
    pub fn at(&self, timestamp_ms: u64) -> Option<&TimelineSnapshot> {
        self.snapshots
            .iter()
            .rev()
            .find(|snapshot| snapshot.taken_at_ms <= timestamp_ms)
    }

    /// Returns all snapshots in ascending time order.
    #[must_use]
    pub fn snapshots(&self) -> &[TimelineSnapshot] {
        &self.snapshots
    }
}

/// Inputs for the recovery readiness score.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ReadinessInput {
    /// Age of the latest successful backup in seconds, when one exists.
    pub last_backup_age_secs: Option<u64>,
    /// Age of the latest successful restore drill in seconds, when one exists.
    pub last_drill_age_secs: Option<u64>,
    /// Recovery phrase quiz was passed.
    pub recovery_quiz_passed: bool,
    /// A second backup destination is configured.
    pub second_destination: bool,
}

/// Recovery readiness score report (0..=100).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ReadinessReport {
    /// Total readiness score.
    pub score: u8,
    /// True when the score is below 60 and the UI should warn.
    pub needs_attention: bool,
}

/// Score component values: backup 40, drill 30, quiz 20, second destination 10.
pub const READINESS_BACKUP_POINTS: u8 = 40;
/// Drill freshness points.
pub const READINESS_DRILL_POINTS: u8 = 30;
/// Recovery quiz points.
pub const READINESS_QUIZ_POINTS: u8 = 20;
/// Second destination points.
pub const READINESS_SECOND_DESTINATION_POINTS: u8 = 10;
/// Warning threshold.
pub const READINESS_WARNING_THRESHOLD: u8 = 60;

/// Computes the readiness score with weights 40/30/20/10 and a warning below 60.
#[must_use]
pub fn readiness_score(input: ReadinessInput) -> ReadinessReport {
    let mut score = 0_u8;
    if input
        .last_backup_age_secs
        .is_some_and(|age| age <= 24 * 60 * 60)
    {
        score = score.saturating_add(READINESS_BACKUP_POINTS);
    }
    if input
        .last_drill_age_secs
        .is_some_and(|age| age <= 30 * 24 * 60 * 60)
    {
        score = score.saturating_add(READINESS_DRILL_POINTS);
    }
    if input.recovery_quiz_passed {
        score = score.saturating_add(READINESS_QUIZ_POINTS);
    }
    if input.second_destination {
        score = score.saturating_add(READINESS_SECOND_DESTINATION_POINTS);
    }
    ReadinessReport {
        score,
        needs_attention: score < READINESS_WARNING_THRESHOLD,
    }
}

#[cfg(test)]
mod tests {
    // SG:ENG-35
    use super::*;
    use proptest::prelude::*;

    fn item(index: usize, kind: RestoreKind) -> RestoreItem {
        RestoreItem {
            key: format!(
                "{}-{index}",
                if kind == RestoreKind::Chats {
                    "chat"
                } else {
                    "media"
                }
            ),
            kind,
            bytes: vec![index as u8; 8],
            updated_at_ms: index as u64,
        }
    }

    #[test]
    fn planner_restores_chats_first_then_media() {
        let input = vec![
            item(0, RestoreKind::Media),
            item(1, RestoreKind::Chats),
            item(2, RestoreKind::Media),
            item(3, RestoreKind::Chats),
        ];
        let plan = plan_restore(input);
        let kinds: Vec<RestoreKind> = plan.items.iter().map(|i| i.kind).collect();
        assert_eq!(
            kinds,
            vec![
                RestoreKind::Chats,
                RestoreKind::Chats,
                RestoreKind::Media,
                RestoreKind::Media
            ]
        );
        assert_eq!(plan.items[0].key, "chat-1");
        assert_eq!(plan.items[1].key, "chat-3");
        assert_eq!(plan.total_bytes, 32);
    }

    #[test]
    fn journal_roundtrip_and_strict_parse() -> Result<(), String> {
        let journal = RestoreJournal { next_index: 12 };
        let encoded = journal.encode();
        assert_eq!(
            RestoreJournal::decode(&encoded).map_err(|e| format!("{e:?}"))?,
            journal
        );
        assert!(RestoreJournal::decode("SGRJ1\nnext=x\n").is_err());
        assert!(RestoreJournal::decode("SGRJ1\nnext=1\nextra\n").is_err());
        assert!(RestoreJournal::decode("BAD\nnext=1\n").is_err());
        assert!(RestoreJournal::decode("SGRJ1\nnext=1").is_err());
        Ok(())
    }

    #[test]
    fn fifty_random_interruption_points_resume_without_duplicates() -> Result<(), String> {
        let plan = plan_restore(
            (0..25)
                .map(|i| {
                    item(
                        i,
                        if i % 3 == 0 {
                            RestoreKind::Media
                        } else {
                            RestoreKind::Chats
                        },
                    )
                })
                .collect(),
        );
        for seed in 0_u64..50 {
            let mut journal = RestoreJournal::new();
            let mut applied_keys: Vec<String> = Vec::new();
            let mut rounds = 0_usize;
            loop {
                rounds += 1;
                assert!(rounds < 100, "seed {seed} did not finish");
                let remaining = plan.items.len() - journal.next_index;
                let interrupt = if remaining > 1 {
                    let raw = ((seed
                        .wrapping_mul(6364136223846793005)
                        .wrapping_add(1442695040888963407))
                        >> 17) as usize;
                    Some((raw % remaining).max(1))
                } else {
                    None
                };
                let mut apply = |item: &RestoreItem| {
                    applied_keys.push(item.key.clone());
                    Ok(())
                };
                let progress = resume_restore(&plan, &mut journal, interrupt, &mut apply)
                    .map_err(|e| format!("{e:?}"))?;
                if progress.completed {
                    break;
                }
            }
            let expected: Vec<String> = plan.items.iter().map(|i| i.key.clone()).collect();
            assert_eq!(applied_keys, expected, "seed {seed}");
            assert_eq!(journal.next_index, plan.items.len());
        }
        Ok(())
    }

    #[test]
    fn persisted_journal_resumes_after_interrupt() -> Result<(), String> {
        let plan = plan_restore(vec![
            item(0, RestoreKind::Chats),
            item(1, RestoreKind::Media),
            item(2, RestoreKind::Chats),
        ]);
        let dir = std::env::temp_dir().join(format!(
            "sg-restore-journal-{}-{}",
            std::process::id(),
            std::time::SystemTime::now()
                .duration_since(std::time::UNIX_EPOCH)
                .map(|d| d.as_nanos())
                .unwrap_or(0)
        ));
        let store = LocalJournalStore::new(dir.join("restore.journal"));
        let mut applied = Vec::new();
        let mut apply = |item: &RestoreItem| {
            applied.push(item.key.clone());
            Ok(())
        };
        let first = resume_restore_persisted(&plan, &store, Some(1), &mut apply)
            .map_err(|e| format!("{e:?}"))?;
        assert!(!first.completed);
        assert_eq!(first.next_index, 1);
        let saved = store
            .load()
            .map_err(|e| format!("{e:?}"))?
            .ok_or_else(|| "missing journal".to_owned())?;
        assert_eq!(saved.next_index, 1);
        let second = resume_restore_persisted(&plan, &store, None, &mut apply)
            .map_err(|e| format!("{e:?}"))?;
        assert!(second.completed);
        assert_eq!(second.applied, 2);
        assert_eq!(applied.len(), 3);
        let _ = fs::remove_dir_all(&dir);
        Ok(())
    }

    #[test]
    fn merge_chat_newer_wins_and_combines() {
        let existing = vec![
            ChatMessage {
                id: "a".to_owned(),
                body: b"old".to_vec(),
                sent_at_ms: 100,
            },
            ChatMessage {
                id: "b".to_owned(),
                body: b"newer-existing".to_vec(),
                sent_at_ms: 300,
            },
        ];
        let incoming = vec![
            ChatMessage {
                id: "a".to_owned(),
                body: b"new".to_vec(),
                sent_at_ms: 200,
            },
            ChatMessage {
                id: "b".to_owned(),
                body: b"older-incoming".to_vec(),
                sent_at_ms: 200,
            },
            ChatMessage {
                id: "c".to_owned(),
                body: b"added".to_vec(),
                sent_at_ms: 150,
            },
        ];
        let merged = merge_chat(&existing, &incoming);
        assert_eq!(merged.len(), 3);
        assert_eq!(merged[0].id, "c");
        assert_eq!(merged[1].id, "a");
        assert_eq!(merged[1].body, b"new");
        assert_eq!(merged[2].id, "b");
        assert_eq!(merged[2].body, b"newer-existing");
    }

    proptest! {
        #[test]
        fn merge_never_overwrites_newer_messages(existing_ms in prop::collection::vec(any::<u64>(), 1..8), incoming_ms in prop::collection::vec(any::<u64>(), 1..8)) {
            let existing: Vec<ChatMessage> = existing_ms.iter().enumerate().map(|(i, ms)| ChatMessage { id: format!("m{}", i % 4), body: vec![1], sent_at_ms: *ms }).collect();
            let incoming: Vec<ChatMessage> = incoming_ms.iter().enumerate().map(|(i, ms)| ChatMessage { id: format!("m{}", i % 4), body: vec![2], sent_at_ms: *ms }).collect();
            let merged = merge_chat(&existing, &incoming);
            for message in &merged {
                let newest_existing = existing.iter().filter(|m| m.id == message.id).map(|m| m.sent_at_ms).max();
                let newest_incoming = incoming.iter().filter(|m| m.id == message.id).map(|m| m.sent_at_ms).max();
                let newest = newest_existing.into_iter().chain(newest_incoming).max();
                prop_assert_eq!(Some(message.sent_at_ms), newest);
            }
            prop_assert!(merged.windows(2).all(|w| w[0].sent_at_ms <= w[1].sent_at_ms));
        }
    }

    #[test]
    fn timeline_time_travel_selects_latest_snapshot_at_or_before_time() {
        let timeline = SnapshotTimeline::new(vec![
            TimelineSnapshot {
                id: 3,
                taken_at_ms: 3000,
                payload: b"three".to_vec(),
            },
            TimelineSnapshot {
                id: 1,
                taken_at_ms: 1000,
                payload: b"one".to_vec(),
            },
            TimelineSnapshot {
                id: 2,
                taken_at_ms: 2000,
                payload: b"two".to_vec(),
            },
        ]);
        assert!(timeline.at(999).is_none());
        assert_eq!(timeline.at(1000).map(|s| s.id), Some(1));
        assert_eq!(timeline.at(2500).map(|s| s.id), Some(2));
        assert_eq!(timeline.at(9999).map(|s| s.id), Some(3));
        assert_eq!(timeline.snapshots().len(), 3);
    }

    #[test]
    fn readiness_score_uses_40_30_20_10_and_warns_below_60() {
        let full = readiness_score(ReadinessInput {
            last_backup_age_secs: Some(3_600),
            last_drill_age_secs: Some(86_400),
            recovery_quiz_passed: true,
            second_destination: true,
        });
        assert_eq!(full.score, 100);
        assert!(!full.needs_attention);
        let backup_only = readiness_score(ReadinessInput {
            last_backup_age_secs: Some(3_600),
            last_drill_age_secs: None,
            recovery_quiz_passed: false,
            second_destination: false,
        });
        assert_eq!(backup_only.score, 40);
        assert!(backup_only.needs_attention);
        let no_backup = readiness_score(ReadinessInput {
            last_backup_age_secs: Some(48 * 60 * 60),
            last_drill_age_secs: Some(86_400),
            recovery_quiz_passed: true,
            second_destination: true,
        });
        assert_eq!(no_backup.score, 60);
        assert!(!no_backup.needs_attention);
        let drill_quiz = readiness_score(ReadinessInput {
            last_backup_age_secs: None,
            last_drill_age_secs: Some(86_400),
            recovery_quiz_passed: true,
            second_destination: false,
        });
        assert_eq!(drill_quiz.score, 50);
        assert!(drill_quiz.needs_attention);
    }
}
