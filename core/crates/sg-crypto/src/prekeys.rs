//! @summary Prekey lifecycle: one-time prekey batches, signed prekey rotation and grace (SG:ENG-11).

use sg_proto::SgError;
use sg_proto::bundle::{IdentityPublicBundle, OneTimePreKeyPublic, PqSignedPreKeyPublic};

use crate::SgResult;
use crate::asymmetric::X25519SecretKey;
use crate::identity::{IdentityKeys, OneTimePreKey, SignedPreKey};

/// Number of one-time prekeys a device keeps published (blueprint 19).
pub const OPK_TARGET_COUNT: usize = 100;
/// Replenish one-time prekeys when fewer than this remain (blueprint 19).
pub const OPK_REPLENISH_THRESHOLD: usize = 25;
/// Signed prekey rotation interval in seconds (7 days).
pub const SPK_ROTATION_INTERVAL_SECS: u64 = 7 * 24 * 60 * 60;
/// How long the previous signed prekey stays accepted after rotation (7 days).
pub const SPK_GRACE_INTERVAL_SECS: u64 = 7 * 24 * 60 * 60;

/// Result of one rotation and replenishment check.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct RotationOutcome {
    /// True when the signed prekey was replaced.
    pub signed_prekey_rotated: bool,
    /// Number of new one-time prekeys generated in this check.
    pub one_time_prekeys_created: usize,
}

/// Per-device prekey state with rotation and replenishment rules. It has no
/// `Debug` and clears its secrets on drop.
pub struct PreKeyRotation {
    current_signed_prekey: SignedPreKey,
    previous_signed_prekey: Option<(SignedPreKey, u64)>,
    one_time_prekeys: Vec<OneTimePreKey>,
    next_opk_id: u32,
}

impl PreKeyRotation {
    /// Creates the first signed prekey and [`OPK_TARGET_COUNT`] one-time
    /// prekeys. One-time prekey ids start at `opk_start_id` and increase by
    /// one; ids are never reused.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidParameters`] when the id range overflows, or
    /// a key generation error from randomness or signing.
    pub fn initialize(
        identity: &IdentityKeys,
        spk_id: u32,
        opk_start_id: u32,
        now: u64,
    ) -> SgResult<Self> {
        Self::initialize_with_count(identity, spk_id, opk_start_id, OPK_TARGET_COUNT, now)
    }

    /// Creates the first signed prekey and `opk_count` one-time prekeys, up to
    /// [`OPK_TARGET_COUNT`]. One-time prekey ids start at `opk_start_id` and
    /// increase by one; ids are never reused.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidParameters`] when `opk_count` is too large or
    /// the id range overflows, or a key generation error from randomness or
    /// signing.
    pub fn initialize_with_count(
        identity: &IdentityKeys,
        spk_id: u32,
        opk_start_id: u32,
        opk_count: usize,
        now: u64,
    ) -> SgResult<Self> {
        if opk_count > OPK_TARGET_COUNT {
            return Err(SgError::InvalidParameters);
        }
        let current_signed_prekey = SignedPreKey::generate(identity, spk_id, now)?;
        let mut state = Self {
            current_signed_prekey,
            previous_signed_prekey: None,
            one_time_prekeys: Vec::with_capacity(opk_count),
            next_opk_id: opk_start_id,
        };
        state.generate_one_time_prekeys(opk_count)?;
        Ok(state)
    }

    /// Rebuilds prekey state from persisted parts. The caller must have already
    /// validated the signed prekey signatures against the identity.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidParameters`] for too many one-time prekeys,
    /// duplicate ids, ids not below `next_opk_id`, or identical current and
    /// previous signed prekey ids.
    pub fn from_parts(
        current_signed_prekey: SignedPreKey,
        previous_signed_prekey: Option<(SignedPreKey, u64)>,
        one_time_prekeys: Vec<OneTimePreKey>,
        next_opk_id: u32,
    ) -> SgResult<Self> {
        if one_time_prekeys.len() > OPK_TARGET_COUNT {
            return Err(SgError::InvalidParameters);
        }
        if let Some((previous, _)) = &previous_signed_prekey
            && previous.id() == current_signed_prekey.id()
        {
            return Err(SgError::InvalidParameters);
        }
        let mut seen_ids = std::collections::BTreeSet::new();
        for prekey in &one_time_prekeys {
            if prekey.id() >= next_opk_id || !seen_ids.insert(prekey.id()) {
                return Err(SgError::InvalidParameters);
            }
        }
        Ok(Self {
            current_signed_prekey,
            previous_signed_prekey,
            one_time_prekeys,
            next_opk_id,
        })
    }

    fn generate_one_time_prekeys(&mut self, count: usize) -> SgResult<usize> {
        if self.one_time_prekeys.len().saturating_add(count) > OPK_TARGET_COUNT {
            return Err(SgError::InvalidParameters);
        }
        let mut created = 0_usize;
        for _ in 0..count {
            let id = self.next_opk_id;
            let next_id = id.checked_add(1).ok_or(SgError::InvalidParameters)?;
            let prekey = OneTimePreKey::generate(id)?;
            self.one_time_prekeys.push(prekey);
            self.next_opk_id = next_id;
            created += 1;
        }
        Ok(created)
    }

    /// Returns the current signed prekey.
    #[must_use]
    pub const fn current_signed_prekey(&self) -> &SignedPreKey {
        &self.current_signed_prekey
    }

    /// Returns the previous signed prekey and its retirement time, if present.
    #[must_use]
    pub const fn previous_signed_prekey(&self) -> Option<(&SignedPreKey, u64)> {
        match &self.previous_signed_prekey {
            Some((prekey, retired_at)) => Some((prekey, *retired_at)),
            None => None,
        }
    }

    /// Returns the next unused one-time prekey id.
    #[must_use]
    pub const fn next_opk_id(&self) -> u32 {
        self.next_opk_id
    }

    /// Returns all one-time prekeys held locally for encrypted persistence or
    /// server upload.
    #[must_use]
    pub fn one_time_prekeys(&self) -> &[OneTimePreKey] {
        &self.one_time_prekeys
    }

    /// Returns the number of one-time prekeys held locally.
    #[must_use]
    pub fn one_time_prekey_count(&self) -> usize {
        self.one_time_prekeys.len()
    }

    /// Returns the public records of all one-time prekeys held locally, for
    /// upload to the server.
    #[must_use]
    pub fn one_time_prekey_public_records(&self) -> Vec<OneTimePreKeyPublic> {
        self.one_time_prekeys
            .iter()
            .map(OneTimePreKey::public_record)
            .collect()
    }

    /// Returns a borrowed one-time prekey secret without removing it.
    ///
    /// The first-message handshake path uses this to authenticate the initial
    /// Double Ratchet message before committing the one-time prekey removal.
    #[must_use]
    pub fn one_time_prekey_secret(&self, id: u32) -> Option<&X25519SecretKey> {
        self.one_time_prekeys
            .iter()
            .find(|prekey| prekey.id() == id)
            .map(OneTimePreKey::secret_key)
    }

    /// Removes a one-time prekey by id and returns it, or `None` when the id
    /// is unknown. Bundle fetch consumes an OPK on the server (P03); call this
    /// after a session accepts a bundle that used that OPK.
    #[must_use]
    pub fn consume_one_time_prekey(&mut self, id: u32) -> Option<OneTimePreKey> {
        let position = self
            .one_time_prekeys
            .iter()
            .position(|prekey| prekey.id() == id)?;
        Some(self.one_time_prekeys.swap_remove(position))
    }

    /// Returns the secret X25519 key for a signed prekey id at time `now`.
    ///
    /// The current signed prekey is accepted. The previous signed prekey is
    /// accepted only while `now - retired_at < SPK_GRACE_INTERVAL_SECS`.
    #[must_use]
    pub fn signed_prekey_secret(&self, id: u32, now: u64) -> Option<&X25519SecretKey> {
        if self.current_signed_prekey.id() == id {
            return Some(self.current_signed_prekey.secret_key());
        }
        let (previous, retired_at) = self.previous_signed_prekey.as_ref()?;
        if previous.id() == id && now.saturating_sub(*retired_at) < SPK_GRACE_INTERVAL_SECS {
            return Some(previous.secret_key());
        }
        None
    }

    /// Builds the public bundle for upload with the current signed prekey.
    /// The one-time prekey field stays empty.
    #[must_use]
    pub fn publish_bundle(
        &self,
        identity: &IdentityKeys,
        pq_signed_prekey: Option<PqSignedPreKeyPublic>,
    ) -> IdentityPublicBundle {
        identity.publish_bundle(&self.current_signed_prekey, pq_signed_prekey)
    }

    /// Applies the rotation and replenishment rules at time `now`:
    /// - Rotate the signed prekey when its age is at least
    ///   [`SPK_ROTATION_INTERVAL_SECS`]. The new id is the old id plus one and
    ///   the previous key stays accepted for [`SPK_GRACE_INTERVAL_SECS`].
    /// - Replenish one-time prekeys back to [`OPK_TARGET_COUNT`] when fewer
    ///   than [`OPK_REPLENISH_THRESHOLD`] remain.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidParameters`] when a signed prekey id would
    /// overflow, or a key generation error.
    pub fn rotate_if_needed(
        &mut self,
        identity: &IdentityKeys,
        now: u64,
    ) -> SgResult<RotationOutcome> {
        let mut signed_prekey_rotated = false;
        if now.saturating_sub(self.current_signed_prekey.created_at()) >= SPK_ROTATION_INTERVAL_SECS
        {
            let next_id = self
                .current_signed_prekey
                .id()
                .checked_add(1)
                .ok_or(SgError::InvalidParameters)?;
            let new_signed_prekey = SignedPreKey::generate(identity, next_id, now)?;
            let old_signed_prekey =
                std::mem::replace(&mut self.current_signed_prekey, new_signed_prekey);
            self.previous_signed_prekey = Some((old_signed_prekey, now));
            signed_prekey_rotated = true;
        }

        let mut one_time_prekeys_created = 0_usize;
        if self.one_time_prekeys.len() < OPK_REPLENISH_THRESHOLD {
            let needed = OPK_TARGET_COUNT.saturating_sub(self.one_time_prekeys.len());
            one_time_prekeys_created = self.generate_one_time_prekeys(needed)?;
        }

        Ok(RotationOutcome {
            signed_prekey_rotated,
            one_time_prekeys_created,
        })
    }
}
