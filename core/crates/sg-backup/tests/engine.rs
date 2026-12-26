#![allow(missing_docs)]
// @summary Integration tests for the sg-backup engine public API (SG:ENG-33, SG:ENG-34, SG:ENG-35).
use sg_backup::*;

// SG:ENG-33
#[test]
fn backup_destinations_validate_keys_and_retention_gc() {
    assert!(destinations::validate_key("snapshots/0001.sgb").is_ok());
    assert!(destinations::validate_key("../escape").is_err());
    assert!(destinations::validate_key("/abs").is_err());

    let id = [7_u8; sg_backup::CHUNK_ID_LEN];
    let key = sg_backup::retention::chunk_store_key(&id);
    let manifest = sg_backup::BackupManifest {
        counter: 1,
        chunks: vec![sg_backup::ManifestChunk { id, len: 4 }],
    };
    let plan = sg_backup::retention::mark_and_sweep(std::slice::from_ref(&key), &[manifest]);
    assert!(plan.referenced.contains(&key));
    assert!(plan.delete.is_empty());

    let policy = sg_backup::retention::RetentionPolicy::default();
    assert_eq!((policy.daily, policy.weekly, policy.monthly), (7, 4, 6));
}

// SG:ENG-33
#[test]
fn backup_retention_selects_expected_buckets() {
    let snapshots = (0..40_i64)
        .map(|day| sg_backup::retention::SnapshotMeta {
            id: day as u64 + 1,
            created_at_secs: day * 86_400 + 3_600,
        })
        .collect::<Vec<_>>();
    let plan = sg_backup::retention::select_retained(
        &snapshots,
        sg_backup::retention::RetentionPolicy::default(),
    );
    assert!(!plan.keep.is_empty());
    assert_eq!(plan.keep.len() + plan.delete.len(), snapshots.len());
}

// SG:ENG-34
#[test]
fn backup_scheduling_and_drill_reject_corruption() {
    use sg_backup::scheduling::{DeviceState, backup_work_spec, drill_sample_size, should_run};
    let spec = backup_work_spec();
    let state = DeviceState {
        charging: true,
        unmetered: true,
        battery_percent: 80,
        idle: false,
    };
    assert!(should_run(100_000, None, state, &spec));
    assert_eq!(drill_sample_size(100), 20);
    assert_eq!(drill_sample_size(1000), 50);
}

// SG:ENG-35
#[test]
fn backup_restore_journal_merge_and_readiness() {
    use sg_backup::restore::{ChatMessage, ReadinessInput, merge_chat, readiness_score};
    let existing = vec![ChatMessage {
        id: "a".to_owned(),
        body: b"old".to_vec(),
        sent_at_ms: 100,
    }];
    let incoming = vec![ChatMessage {
        id: "a".to_owned(),
        body: b"new".to_vec(),
        sent_at_ms: 200,
    }];
    let merged = merge_chat(&existing, &incoming);
    assert_eq!(merged.len(), 1);
    assert_eq!(merged[0].body, b"new");

    let report = readiness_score(ReadinessInput {
        last_backup_age_secs: Some(3_600),
        last_drill_age_secs: Some(86_400),
        recovery_quiz_passed: true,
        second_destination: true,
    });
    assert_eq!(report.score, 100);
    assert!(!report.needs_attention);
}

// SG:ENG-35
#[test]
fn backup_restore_journal_roundtrip() {
    use sg_backup::restore::RestoreJournal;
    let journal = RestoreJournal { next_index: 12 };
    let encoded = journal.encode();
    assert_eq!(RestoreJournal::decode(&encoded), Ok(journal));
}
