//! @summary Backup retention policy (7 daily, 4 weekly, 6 monthly) and mark-and-sweep chunk GC that never deletes referenced chunks (SG:ENG-33).
use crate::{BackupManifest, CHUNK_ID_LEN};

/// Retention policy counts for daily, weekly and monthly snapshots.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct RetentionPolicy {
    /// Number of daily snapshots to keep.
    pub daily: usize,
    /// Number of weekly snapshots to keep.
    pub weekly: usize,
    /// Number of monthly snapshots to keep.
    pub monthly: usize,
}

impl Default for RetentionPolicy {
    fn default() -> Self {
        Self {
            daily: 7,
            weekly: 4,
            monthly: 6,
        }
    }
}

/// Metadata for one stored snapshot used by retention selection.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SnapshotMeta {
    /// Snapshot identifier (monotonic counter).
    pub id: u64,
    /// Creation time in Unix seconds.
    pub created_at_secs: i64,
}

/// Retention decision split into kept and deleted snapshot ids.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RetentionPlan {
    /// Snapshot ids to keep, newest first.
    pub keep: Vec<u64>,
    /// Snapshot ids to delete, newest first.
    pub delete: Vec<u64>,
}

/// Result of a mark-and-sweep chunk GC pass.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct GcPlan {
    /// Chunk object keys referenced by retained manifests.
    pub referenced: Vec<String>,
    /// Existing chunk object keys safe to delete.
    pub delete: Vec<String>,
}

const SECS_PER_DAY: i64 = 86_400;

/// Returns the civil year and month for days since 1970-01-01.
fn civil_year_month(days: i64) -> (i64, i64) {
    let z = days + 719_468;
    let era = if z >= 0 { z } else { z - 146_096 } / 146_097;
    let doe = z - era * 146_097;
    let yoe = (doe - doe / 1_460 + doe / 36_524 - doe / 146_096) / 365;
    let y = yoe + era * 400;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let month = if mp < 10 { mp + 3 } else { mp - 9 };
    let year = if month <= 2 { y + 1 } else { y };
    (year, month)
}

/// Selects snapshots to keep under daily, weekly and monthly buckets.
#[must_use]
pub fn select_retained(snapshots: &[SnapshotMeta], policy: RetentionPolicy) -> RetentionPlan {
    let mut ordered = snapshots.to_vec();
    ordered.sort_by(|a, b| {
        b.created_at_secs
            .cmp(&a.created_at_secs)
            .then(b.id.cmp(&a.id))
    });
    let mut keep = Vec::new();
    let mut delete = Vec::new();
    let mut daily_seen = std::collections::BTreeSet::new();
    let mut weekly_seen = std::collections::BTreeSet::new();
    let mut monthly_seen = std::collections::BTreeSet::new();
    let mut daily_count = 0_usize;
    let mut weekly_count = 0_usize;
    let mut monthly_count = 0_usize;
    for snapshot in ordered {
        let days = snapshot.created_at_secs.div_euclid(SECS_PER_DAY);
        let (year, month) = civil_year_month(days);
        let daily_bucket = days;
        let weekly_bucket = days.div_euclid(7);
        let monthly_bucket = year * 12 + (month - 1);
        let mut chosen = false;
        if daily_count < policy.daily && daily_seen.insert(daily_bucket) {
            daily_count += 1;
            chosen = true;
        }
        if weekly_count < policy.weekly && weekly_seen.insert(weekly_bucket) {
            weekly_count += 1;
            chosen = true;
        }
        if monthly_count < policy.monthly && monthly_seen.insert(monthly_bucket) {
            monthly_count += 1;
            chosen = true;
        }
        if chosen {
            keep.push(snapshot.id);
        } else {
            delete.push(snapshot.id);
        }
    }
    RetentionPlan { keep, delete }
}

/// Encodes a chunk id as its store object key.
#[must_use]
pub fn chunk_store_key(id: &[u8; CHUNK_ID_LEN]) -> String {
    let mut key = String::with_capacity(7 + CHUNK_ID_LEN * 2);
    key.push_str("chunks/");
    for byte in id {
        key.push_str(&format!("{byte:02x}"));
    }
    key
}

/// Marks chunks referenced by retained manifests and sweeps unreferenced chunk
/// objects. Keys outside `chunks/` are never deleted by GC.
#[must_use]
pub fn mark_and_sweep(store_keys: &[String], retained_manifests: &[BackupManifest]) -> GcPlan {
    let mut referenced_set = std::collections::BTreeSet::new();
    for manifest in retained_manifests {
        for chunk in &manifest.chunks {
            referenced_set.insert(chunk_store_key(&chunk.id));
        }
    }
    let mut delete = Vec::new();
    for key in store_keys {
        if key.starts_with("chunks/") && !referenced_set.contains(key) {
            delete.push(key.clone());
        }
    }
    delete.sort();
    GcPlan {
        referenced: referenced_set.into_iter().collect(),
        delete,
    }
}

/// Deletes swept chunk objects from a destination after a GC decision.
///
/// # Errors
/// Returns the first destination error encountered.
pub fn sweep_destination(
    destination: &dyn crate::destinations::BackupDestination,
    plan: &GcPlan,
) -> crate::SgResult<usize> {
    for key in &plan.delete {
        destination.delete(key)?;
    }
    Ok(plan.delete.len())
}

#[cfg(test)]
mod tests {
    // SG:ENG-33
    use super::*;
    use crate::ManifestChunk;
    use proptest::prelude::*;

    fn meta(id: u64, day: i64) -> SnapshotMeta {
        SnapshotMeta {
            id,
            created_at_secs: day * SECS_PER_DAY + 3_600,
        }
    }

    #[test]
    fn retention_keeps_7_daily_4_weekly_6_monthly() -> Result<(), String> {
        let policy = RetentionPolicy::default();
        assert_eq!((policy.daily, policy.weekly, policy.monthly), (7, 4, 6));
        let snapshots: Vec<SnapshotMeta> = (0..400_i64)
            .map(|i| meta(u64::try_from(i + 1).unwrap_or(0), i))
            .collect();
        let plan = select_retained(&snapshots, policy);
        assert!(plan.keep.len() <= 7 + 4 + 6, "keep={}", plan.keep.len());
        assert!(plan.keep.contains(&400));
        assert!(!plan.keep.contains(&1));
        assert_eq!(plan.keep.len() + plan.delete.len(), snapshots.len());
        let monthly: Vec<SnapshotMeta> = (0..24_i64)
            .map(|i| SnapshotMeta {
                id: u64::try_from(i + 1).unwrap_or(0),
                created_at_secs: (i * 31) * SECS_PER_DAY,
            })
            .collect();
        let month_plan = select_retained(&monthly, policy);
        assert!(month_plan.keep.len() <= 7 + 4 + 6);
        assert!(month_plan.delete.len() >= 7);
        Ok(())
    }

    #[test]
    fn gc_deletes_unreferenced_chunk_keys_only() {
        let id_a = [1_u8; CHUNK_ID_LEN];
        let id_b = [2_u8; CHUNK_ID_LEN];
        let manifest = BackupManifest {
            counter: 3,
            chunks: vec![ManifestChunk { id: id_a, len: 4 }],
        };
        let store = vec![
            chunk_store_key(&id_a),
            chunk_store_key(&id_b),
            "snapshots/0003.sgb".to_owned(),
        ];
        let plan = mark_and_sweep(&store, &[manifest]);
        assert_eq!(plan.referenced, vec![chunk_store_key(&id_a)]);
        assert_eq!(plan.delete, vec![chunk_store_key(&id_b)]);
    }

    proptest! {
        #[test]
        fn gc_never_deletes_referenced_chunks(ids in prop::collection::vec(any::<[u8; CHUNK_ID_LEN]>(), 0..24), extra in prop::collection::vec(any::<[u8; CHUNK_ID_LEN]>(), 0..24)) {
            let manifest = BackupManifest {
                counter: 1,
                chunks: ids.iter().map(|id| ManifestChunk { id: *id, len: 3 }).collect(),
            };
            let mut store: Vec<String> = ids.iter().map(chunk_store_key).collect();
            store.extend(extra.iter().map(chunk_store_key));
            store.sort();
            store.dedup();
            let plan = mark_and_sweep(&store, std::slice::from_ref(&manifest));
            for id in &ids {
                let key = chunk_store_key(id);
                prop_assert!(plan.referenced.contains(&key));
                prop_assert!(!plan.delete.contains(&key));
            }
            for key in &plan.delete {
                prop_assert!(!plan.referenced.contains(key));
            }
        }
    }
}
