//! @summary Backup scheduling constraints for WorkManager, archive verification and deterministic monthly restore drill sampling (SG:ENG-34).
use crate::destinations::BackupDestination;
use crate::{
    BackupManifest, SgResult, chunk_aad, chunk_id, chunk_key, chunk_nonce, parse_archive,
    restore_archive,
};
use sg_crypto::aead::chacha20poly1305_decrypt;
use sg_crypto::secret::SecretKey;
use sg_proto::SgError;
use zeroize::Zeroizing;

/// Scheduling constraints matching Android WorkManager backup work.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct WorkConstraints {
    /// Run only while charging.
    pub charging_only: bool,
    /// Run only on an unmetered network.
    pub unmetered_network: bool,
    /// Run only when the battery is not low.
    pub battery_not_low: bool,
    /// Run only when the device is idle.
    pub idle: bool,
}

/// Persistent backup work specification.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct WorkSpec {
    /// Unique periodic work name.
    pub unique_name: String,
    /// Required device state.
    pub constraints: WorkConstraints,
    /// Repeat interval in seconds.
    pub interval_secs: u64,
    /// Retry backoff in seconds.
    pub backoff_secs: u64,
}

/// Current device state considered by the scheduler.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct DeviceState {
    /// Device is charging.
    pub charging: bool,
    /// Network is unmetered.
    pub unmetered: bool,
    /// Battery percentage 0..=100.
    pub battery_percent: u8,
    /// Device is idle.
    pub idle: bool,
}

/// Minimum battery percentage for the not-low constraint.
pub const LOW_BATTERY_PERCENT: u8 = 15;
/// Daily backup interval in seconds (24 hours).
pub const BACKUP_INTERVAL_SECS: u64 = 24 * 60 * 60;

/// Default periodic backup work: daily, charging, unmetered, battery not low.
#[must_use]
pub fn backup_work_spec() -> WorkSpec {
    WorkSpec {
        unique_name: "sg-backup-daily".to_owned(),
        constraints: WorkConstraints {
            charging_only: true,
            unmetered_network: true,
            battery_not_low: true,
            idle: false,
        },
        interval_secs: BACKUP_INTERVAL_SECS,
        backoff_secs: 15 * 60,
    }
}

impl WorkSpec {
    /// Serialises the work specification for the platform WorkManager bridge.
    #[must_use]
    pub fn to_work_manager_json(&self) -> String {
        serde_json::json!({
            "uniqueName": self.unique_name,
            "intervalSeconds": self.interval_secs,
            "backoffSeconds": self.backoff_secs,
            "constraints": {
                "requiresCharging": self.constraints.charging_only,
                "requiresUnmeteredNetwork": self.constraints.unmetered_network,
                "requiresBatteryNotLow": self.constraints.battery_not_low,
                "requiresDeviceIdle": self.constraints.idle,
            }
        })
        .to_string()
    }
}

/// Returns whether a backup is due and allowed by constraints.
#[must_use]
pub fn should_run(
    now_secs: u64,
    last_backup_secs: Option<u64>,
    state: DeviceState,
    spec: &WorkSpec,
) -> bool {
    let due = match last_backup_secs {
        None => true,
        Some(last) => now_secs.saturating_sub(last) >= spec.interval_secs,
    };
    if !due {
        return false;
    }
    let c = spec.constraints;
    if c.charging_only && !state.charging {
        return false;
    }
    if c.unmetered_network && !state.unmetered {
        return false;
    }
    if c.battery_not_low && state.battery_percent < LOW_BATTERY_PERCENT {
        return false;
    }
    if c.idle && !state.idle {
        return false;
    }
    true
}

/// Full archive verification report.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct VerificationReport {
    /// Manifest snapshot counter.
    pub counter: u64,
    /// Number of manifest chunk references verified.
    pub chunks_verified: usize,
    /// Plaintext byte length restored.
    pub plaintext_len: usize,
    /// True when every chunk authenticated and decoded.
    pub ok: bool,
}

/// Verifies every chunk of an archive and returns a report.
///
/// # Errors
/// Returns framing or decryption errors for a malformed or tampered archive.
pub fn verify_archive(key: &SecretKey, archive: &[u8]) -> SgResult<VerificationReport> {
    let manifest = crate::inspect_archive(key, archive)?;
    let payload = restore_archive(key, archive)?;
    Ok(VerificationReport {
        counter: manifest.counter,
        chunks_verified: manifest.chunks.len(),
        plaintext_len: payload.len(),
        ok: true,
    })
}

/// Restore drill report.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct DrillReport {
    /// Total chunks referenced by the manifest.
    pub total_chunks: usize,
    /// Zero-based chunk indexes sampled and decrypted.
    pub sampled: Vec<usize>,
    /// True when every sampled chunk authenticated and matched its id.
    pub passed: bool,
    /// First failed chunk index when `passed` is false.
    pub failed_index: Option<usize>,
}

/// Number of chunks sampled by a monthly drill: at least 20 chunks or 5%.
#[must_use]
pub fn drill_sample_size(total_chunks: usize) -> usize {
    let five_percent = total_chunks.div_ceil(20);
    five_percent.max(20).min(total_chunks)
}

/// Deterministic chunk sample selection using a seeded xorshift generator.
#[must_use]
pub fn select_sample_indices(total_chunks: usize, seed: u64) -> Vec<usize> {
    let sample = drill_sample_size(total_chunks);
    if sample == 0 {
        return Vec::new();
    }
    if sample == total_chunks {
        return (0..total_chunks).collect();
    }
    let mut indices: Vec<usize> = (0..total_chunks).collect();
    let mut state = seed ^ 0x9E37_79B9_7F4A_7C15;
    for position in (1..total_chunks).rev() {
        state ^= state << 13;
        state ^= state >> 7;
        state ^= state << 17;
        let swap = usize::try_from(state % (position as u64 + 1)).unwrap_or(0);
        indices.swap(position, swap);
    }
    let mut chosen = indices[..sample].to_vec();
    chosen.sort_unstable();
    chosen
}

/// Runs a restore drill: samples at least 20 chunks or 5%, decrypts each
/// sampled chunk, checks its length and keyed id, and reports the first
/// corruption instead of skipping it.
///
/// # Errors
/// Returns manifest/framing errors when the archive cannot be parsed.
pub fn run_restore_drill(key: &SecretKey, archive: &[u8], seed: u64) -> SgResult<DrillReport> {
    let parsed = parse_archive(key, archive)?;
    let total = parsed.manifest.chunks.len();
    let sampled = select_sample_indices(total, seed);
    for &index in &sampled {
        let Some(entry) = parsed.manifest.chunks.get(index) else {
            return Ok(DrillReport {
                total_chunks: total,
                sampled,
                passed: false,
                failed_index: Some(index),
            });
        };
        let Some(ciphertext) = parsed
            .chunks
            .iter()
            .find(|(id, _)| *id == entry.id)
            .map(|(_, bytes)| bytes)
        else {
            return Ok(DrillReport {
                total_chunks: total,
                sampled,
                passed: false,
                failed_index: Some(index),
            });
        };
        let final_flag = index + 1 == total;
        let decoded = decode_chunk(key, entry.id, entry.len, final_flag, ciphertext);
        if decoded.is_err() {
            return Ok(DrillReport {
                total_chunks: total,
                sampled,
                passed: false,
                failed_index: Some(index),
            });
        }
    }
    Ok(DrillReport {
        total_chunks: total,
        sampled,
        passed: true,
        failed_index: None,
    })
}

fn decode_chunk(
    key: &SecretKey,
    id: [u8; crate::CHUNK_ID_LEN],
    len: u32,
    final_flag: bool,
    ciphertext: &[u8],
) -> SgResult<()> {
    if ciphertext.len() != len as usize + 16 {
        return Err(SgError::MalformedStream);
    }
    let derived_key = chunk_key(key, &id)?;
    let nonce = chunk_nonce(key, &id)?;
    let aad = chunk_aad(&id, len, final_flag);
    let plaintext = Zeroizing::new(chacha20poly1305_decrypt(
        &derived_key,
        &nonce,
        &aad,
        ciphertext,
    )?);
    if plaintext.len() != len as usize {
        return Err(SgError::MalformedStream);
    }
    let dedupe_key = crate::base_key(key, crate::CHUNK_ID_INFO)?;
    let expected = chunk_id(&dedupe_key, &plaintext, final_flag)?;
    if expected != id {
        return Err(SgError::MalformedStream);
    }
    Ok(())
}

/// Stores a snapshot archive at `snapshots/{counter:08}.sgb` and updates the
/// latest pointer object used by verification and restore drill scheduling.
///
/// # Errors
/// Returns destination or archive creation errors.
pub fn store_snapshot(
    destination: &dyn BackupDestination,
    counter: u64,
    archive: &[u8],
) -> SgResult<String> {
    let key = format!("snapshots/{counter:08}.sgb");
    destination.put(&key, archive)?;
    destination.put("snapshots/latest.sgb", archive)?;
    Ok(key)
}

/// Loads the latest snapshot archive and its manifest for verification.
///
/// # Errors
/// Returns destination or manifest parsing errors and
/// [`SgError::InvalidParameters`] when no snapshot exists.
pub fn load_latest_snapshot(
    key: &SecretKey,
    destination: &dyn BackupDestination,
) -> SgResult<(Vec<u8>, BackupManifest)> {
    let archive = destination
        .get("snapshots/latest.sgb")?
        .ok_or(SgError::InvalidParameters)?;
    let manifest = crate::inspect_archive(key, &archive)?;
    Ok((archive, manifest))
}

#[cfg(test)]
mod tests {
    // SG:ENG-34
    use super::*;
    use crate::destinations::{DestinationKind, LocalDestination};
    use crate::{backup_key_from_phrase_bytes, create_archive};
    use std::collections::BTreeMap;
    use std::sync::Mutex;

    const PHRASE: &str = "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon art";

    fn key() -> Result<SecretKey, String> {
        backup_key_from_phrase_bytes(PHRASE).map_err(|e| format!("{e:?}"))
    }

    #[test]
    fn work_spec_json_and_constraints() {
        let spec = backup_work_spec();
        assert_eq!(spec.interval_secs, 86_400);
        let json = spec.to_work_manager_json();
        assert!(json.contains("\"uniqueName\":\"sg-backup-daily\""));
        assert!(json.contains("\"requiresCharging\":true"));
        assert!(json.contains("\"requiresUnmeteredNetwork\":true"));
        let good = DeviceState {
            charging: true,
            unmetered: true,
            battery_percent: 80,
            idle: false,
        };
        assert!(should_run(100_000, None, good, &spec));
        assert!(should_run(100_000, Some(13_600), good, &spec));
        assert!(!should_run(20_000, Some(13_600), good, &spec));
        let mut bad = good;
        bad.charging = false;
        assert!(!should_run(100_000, None, bad, &spec));
        let mut bad = good;
        bad.unmetered = false;
        assert!(!should_run(100_000, None, bad, &spec));
        let mut bad = good;
        bad.battery_percent = 4;
        assert!(!should_run(100_000, None, bad, &spec));
    }

    #[test]
    fn drill_samples_minimum_20_or_5_percent() {
        assert_eq!(drill_sample_size(0), 0);
        assert_eq!(drill_sample_size(5), 5);
        assert_eq!(drill_sample_size(100), 20);
        assert_eq!(drill_sample_size(1000), 50);
        assert_eq!(drill_sample_size(1001), 51);
        let sample = select_sample_indices(1000, 42);
        assert_eq!(sample.len(), 50);
        assert!(sample.windows(2).all(|w| w[0] < w[1]));
        assert_eq!(select_sample_indices(4, 9), vec![0, 1, 2, 3]);
    }

    #[test]
    fn drill_passes_valid_archive_and_fails_corrupt_chunk() -> Result<(), String> {
        let key = key()?;
        let payload = vec![7_u8; crate::CHUNK_SIZE * 2 + 9];
        let archive = create_archive(&key, &payload, 4).map_err(|e| format!("{e:?}"))?;
        let report = run_restore_drill(&key, &archive, 11).map_err(|e| format!("{e:?}"))?;
        assert!(report.passed);
        assert_eq!(report.total_chunks, 3);
        assert_eq!(report.sampled, vec![0, 1, 2]);
        let verify = verify_archive(&key, &archive).map_err(|e| format!("{e:?}"))?;
        assert!(verify.ok);
        assert_eq!(verify.chunks_verified, 3);
        let mut corrupt = archive.clone();
        let last = corrupt
            .last_mut()
            .ok_or_else(|| "empty archive".to_owned())?;
        *last ^= 0xff;
        let bad = run_restore_drill(&key, &corrupt, 11).map_err(|e| format!("{e:?}"))?;
        assert!(!bad.passed);
        assert_eq!(bad.failed_index, Some(2));
        Ok(())
    }

    struct MemoryDestination(Mutex<BTreeMap<String, Vec<u8>>>);
    impl BackupDestination for MemoryDestination {
        fn kind(&self) -> DestinationKind {
            DestinationKind::SargoshiCloud
        }
        fn list(&self) -> SgResult<Vec<String>> {
            let Ok(map) = self.0.lock() else {
                return Err(SgError::Io);
            };
            Ok(map.keys().cloned().collect())
        }
        fn get(&self, key: &str) -> SgResult<Option<Vec<u8>>> {
            let Ok(map) = self.0.lock() else {
                return Err(SgError::Io);
            };
            Ok(map.get(key).cloned())
        }
        fn put(&self, key: &str, data: &[u8]) -> SgResult<()> {
            let Ok(mut map) = self.0.lock() else {
                return Err(SgError::Io);
            };
            map.insert(key.to_owned(), data.to_vec());
            Ok(())
        }
        fn delete(&self, key: &str) -> SgResult<()> {
            let Ok(mut map) = self.0.lock() else {
                return Err(SgError::Io);
            };
            map.remove(key);
            Ok(())
        }
    }

    #[test]
    fn snapshot_store_load_and_drill_roundtrip() -> Result<(), String> {
        let key = key()?;
        let archive = create_archive(&key, b"snapshot payload", 7).map_err(|e| format!("{e:?}"))?;
        let dest = MemoryDestination(Mutex::new(BTreeMap::new()));
        let stored = store_snapshot(&dest, 7, &archive).map_err(|e| format!("{e:?}"))?;
        assert_eq!(stored, "snapshots/00000007.sgb");
        let (loaded, manifest) = load_latest_snapshot(&key, &dest).map_err(|e| format!("{e:?}"))?;
        assert_eq!(manifest.counter, 7);
        let report = run_restore_drill(&key, &loaded, 3).map_err(|e| format!("{e:?}"))?;
        assert!(report.passed);

        let dir = std::env::temp_dir().join(format!(
            "sg-backup-scheduling-{}-{}",
            std::process::id(),
            std::time::SystemTime::now()
                .duration_since(std::time::UNIX_EPOCH)
                .map(|d| d.as_nanos())
                .unwrap_or(0)
        ));
        let local = LocalDestination::new(&dir).map_err(|e| format!("{e:?}"))?;
        store_snapshot(&local, 8, &archive).map_err(|e| format!("{e:?}"))?;
        let (loaded, manifest) =
            load_latest_snapshot(&key, &local).map_err(|e| format!("{e:?}"))?;
        assert_eq!(manifest.counter, 7);
        assert_eq!(loaded, archive);
        let _ = std::fs::remove_dir_all(&dir);
        Ok(())
    }
}
