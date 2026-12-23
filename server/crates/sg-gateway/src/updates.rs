//! @summary Offline-signed Ed25519 update manifest and bridge list with canonical bytes and manifest rollback rejection (SG:ENG-26).
use std::path::Path;

use axum::Json;
use axum::extract::{Query, State};
use serde::{Deserialize, Serialize};

use sg_crypto::asymmetric::{Ed25519Signature, Ed25519VerifyingKey};
use sg_store::StoreError;

use crate::GatewayState;
use crate::error::ApiError;

const MAX_DOCUMENT_BYTES: u64 = 64 * 1024;
const MAX_BRIDGES: usize = 64;

/// Offline-signed update manifest served at a fixed address.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct UpdateManifest {
    /// Monotonic manifest version; lower versions are rejected.
    pub version: u64,
    /// HTTPS URL of the APK download.
    pub apk_url: String,
    /// Lowercase hex SHA-256 of the APK.
    pub sha256: String,
    /// Lowercase hex SHA-256 fingerprint of the APK signing certificate.
    pub signing_cert_fingerprint: String,
    /// Human-readable release notes (plain text).
    pub release_notes: String,
    /// Oldest app version that may still update directly to this release.
    pub minimum_version: u64,
    /// Lowercase hex Ed25519 signature over [`manifest_signing_bytes`].
    pub signature: String,
}

/// One alternative gateway address with its signed fingerprint.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct BridgeEntry {
    /// Bridge URL (`https://` or `wss://`).
    pub address: String,
    /// Lowercase hex SHA-256 fingerprint of the bridge certificate or link.
    pub fingerprint: String,
}

/// Offline-signed list of alternative gateway addresses.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct SignedBridgeList {
    /// Monotonic list version.
    pub version: u64,
    /// Unix seconds when the list was signed.
    pub updated_at: u64,
    /// Alternative gateway addresses.
    pub bridges: Vec<BridgeEntry>,
    /// Lowercase hex Ed25519 signature over [`bridge_signing_bytes`].
    pub signature: String,
}

/// Verified signed documents loaded from operator-provided files.
#[derive(Debug, Clone)]
pub struct SignedUpdates {
    manifest: Option<UpdateManifest>,
    bridges: Option<SignedBridgeList>,
}

/// Reads signed update and bridge files from `SG_UPDATE_*` and `SG_BRIDGES_*`.
///
/// Variables:
/// - `SG_UPDATE_MANIFEST_PATH`, `SG_UPDATE_PUBLIC_KEY` (hex Ed25519 public key)
/// - `SG_BRIDGES_PATH`, `SG_BRIDGES_PUBLIC_KEY` (hex Ed25519 public key)
pub fn config_from_env() -> Result<Option<SignedUpdates>, StoreError> {
    let manifest_path = optional_env("SG_UPDATE_MANIFEST_PATH")?;
    let manifest_key = optional_env("SG_UPDATE_PUBLIC_KEY")?;
    let bridges_path = optional_env("SG_BRIDGES_PATH")?;
    let bridges_key = optional_env("SG_BRIDGES_PUBLIC_KEY")?;
    if manifest_path.is_none()
        && manifest_key.is_none()
        && bridges_path.is_none()
        && bridges_key.is_none()
    {
        return Ok(None);
    }
    let manifest = match (manifest_path, manifest_key) {
        (None, None) => None,
        (Some(path), Some(key)) => Some(load_manifest(Path::new(&path), &key)?),
        _ => return Err(StoreError::InvalidConfig("SG_UPDATE_MANIFEST_PATH")),
    };
    let bridges = match (bridges_path, bridges_key) {
        (None, None) => None,
        (Some(path), Some(key)) => Some(load_bridges(Path::new(&path), &key)?),
        _ => return Err(StoreError::InvalidConfig("SG_BRIDGES_PATH")),
    };
    Ok(Some(SignedUpdates { manifest, bridges }))
}

impl SignedUpdates {
    /// Loads and verifies the provided signed files. A bad signature or shape
    /// returns an invalid-configuration error and never starts the server.
    pub fn load(
        manifest: Option<(&Path, &str)>,
        bridges: Option<(&Path, &str)>,
    ) -> Result<Self, StoreError> {
        let manifest = manifest
            .map(|(path, key)| load_manifest(path, key))
            .transpose()?;
        let bridges = bridges
            .map(|(path, key)| load_bridges(path, key))
            .transpose()?;
        if manifest.is_none() && bridges.is_none() {
            return Err(StoreError::InvalidConfig("SG_UPDATE_MANIFEST_PATH"));
        }
        Ok(Self { manifest, bridges })
    }

    /// Returns the verified update manifest.
    #[must_use]
    pub fn manifest(&self) -> Option<&UpdateManifest> {
        self.manifest.as_ref()
    }

    /// Returns the verified bridge list.
    #[must_use]
    pub fn bridges(&self) -> Option<&SignedBridgeList> {
        self.bridges.as_ref()
    }
}

/// Canonical bytes signed for an update manifest.
#[must_use]
pub fn manifest_signing_bytes(manifest: &UpdateManifest) -> Vec<u8> {
    format!(
        "sargoshi.update.manifest.v1\n{}\n{}\n{}\n{}\n{}\n{}",
        manifest.version,
        manifest.apk_url,
        manifest.sha256,
        manifest.signing_cert_fingerprint,
        manifest.minimum_version,
        manifest.release_notes
    )
    .into_bytes()
}

/// Canonical bytes signed for a bridge list.
#[must_use]
pub fn bridge_signing_bytes(list: &SignedBridgeList) -> Vec<u8> {
    let mut text = format!(
        "sargoshi.bridge.list.v1\n{}\n{}\n",
        list.version, list.updated_at
    );
    for bridge in &list.bridges {
        text.push_str(&bridge.address);
        text.push('\n');
        text.push_str(&bridge.fingerprint);
        text.push('\n');
    }
    text.into_bytes()
}

/// Encodes bytes as lowercase hexadecimal.
#[must_use]
pub fn hex_encode(bytes: &[u8]) -> String {
    const DIGITS: &[u8; 16] = b"0123456789abcdef";
    let mut out = String::with_capacity(bytes.len().saturating_mul(2));
    for byte in bytes {
        let high = usize::from(byte >> 4);
        let low = usize::from(byte & 0x0f);
        if let (Some(&high_char), Some(&low_char)) = (DIGITS.get(high), DIGITS.get(low)) {
            out.push(char::from(high_char));
            out.push(char::from(low_char));
        }
    }
    out
}

/// Decodes an even-length lowercase or uppercase hex string.
#[must_use]
pub fn hex_decode(text: &str) -> Option<Vec<u8>> {
    let bytes = text.as_bytes();
    if !bytes.len().is_multiple_of(2) {
        return None;
    }
    let (pairs, remainder) = bytes.as_chunks::<2>();
    if !remainder.is_empty() {
        return None;
    }
    let mut out = Vec::with_capacity(pairs.len());
    for pair in pairs {
        let high = hex_nibble(pair[0])?;
        let low = hex_nibble(pair[1])?;
        out.push((high << 4) | low);
    }
    Some(out)
}

fn hex_nibble(byte: u8) -> Option<u8> {
    match byte {
        b'0'..=b'9' => Some(byte - b'0'),
        b'a'..=b'f' => Some(byte - b'a' + 10),
        b'A'..=b'F' => Some(byte - b'A' + 10),
        _ => None,
    }
}

/// `GET /v1/updates/manifest`: serves the verified signed manifest and rejects
/// rollback both against `current_version` and the highest served version.
pub async fn get_manifest(
    State(state): State<GatewayState>,
    Query(query): Query<ManifestQuery>,
) -> Result<Json<UpdateManifest>, ApiError> {
    let updates = state.updates().ok_or(ApiError::NotConfigured)?;
    let manifest = updates.manifest().ok_or(ApiError::NotConfigured)?;
    let mut tx = state.postgres().pool().begin().await?;
    let stored: Option<i64> =
        sqlx::query_scalar("SELECT max_version FROM update_manifest_state WHERE id = 1 FOR UPDATE")
            .fetch_optional(&mut *tx)
            .await?;
    let max_version = stored.map_or(0, |value| value.max(0) as u64);
    if manifest.version < max_version {
        return Err(ApiError::Conflict("manifest_rollback"));
    }
    if let Some(current) = query.current_version
        && manifest.version < current
    {
        return Err(ApiError::Conflict("manifest_rollback"));
    }
    if manifest.version > max_version {
        sqlx::query(
            "INSERT INTO update_manifest_state (id, max_version) VALUES (1, $1) \
             ON CONFLICT (id) DO UPDATE SET max_version = GREATEST(update_manifest_state.max_version, EXCLUDED.max_version), \
             updated_at = now()",
        )
        .bind(i64::try_from(manifest.version).map_err(|_| ApiError::Internal)?)
        .execute(&mut *tx)
        .await?;
    }
    tx.commit().await?;
    Ok(Json(manifest.clone()))
}

/// Query parameters for the manifest endpoint.
#[derive(Debug, Deserialize)]
pub struct ManifestQuery {
    /// App version already installed on the client, if known.
    pub current_version: Option<u64>,
}

/// `GET /v1/bridges`: serves the verified signed alternative gateway list.
pub async fn get_bridges(
    State(state): State<GatewayState>,
) -> Result<Json<SignedBridgeList>, ApiError> {
    let updates = state.updates().ok_or(ApiError::NotConfigured)?;
    let bridges = updates.bridges().ok_or(ApiError::NotConfigured)?;
    Ok(Json(bridges.clone()))
}

fn load_manifest(path: &Path, key_hex: &str) -> Result<UpdateManifest, StoreError> {
    let text = read_bounded(path, "SG_UPDATE_MANIFEST_PATH")?;
    let manifest: UpdateManifest = serde_json::from_str(&text)
        .map_err(|_| StoreError::InvalidConfig("SG_UPDATE_MANIFEST_PATH"))?;
    validate_manifest_shape(&manifest)?;
    verify_signature(
        key_hex,
        &manifest_signing_bytes(&manifest),
        &manifest.signature,
        "SG_UPDATE_PUBLIC_KEY",
    )?;
    Ok(manifest)
}

fn load_bridges(path: &Path, key_hex: &str) -> Result<SignedBridgeList, StoreError> {
    let text = read_bounded(path, "SG_BRIDGES_PATH")?;
    let list: SignedBridgeList =
        serde_json::from_str(&text).map_err(|_| StoreError::InvalidConfig("SG_BRIDGES_PATH"))?;
    validate_bridge_shape(&list)?;
    verify_signature(
        key_hex,
        &bridge_signing_bytes(&list),
        &list.signature,
        "SG_BRIDGES_PUBLIC_KEY",
    )?;
    Ok(list)
}

fn validate_manifest_shape(manifest: &UpdateManifest) -> Result<(), StoreError> {
    let invalid = StoreError::InvalidConfig("SG_UPDATE_MANIFEST_PATH");
    if manifest.version == 0 || manifest.minimum_version > manifest.version {
        return Err(invalid);
    }
    if manifest.apk_url.len() > 512
        || !manifest.apk_url.starts_with("https://")
        || manifest
            .apk_url
            .bytes()
            .any(|b| b.is_ascii_control() || b.is_ascii_whitespace())
    {
        return Err(invalid);
    }
    if !is_hex_64(&manifest.sha256) || !is_hex_64(&manifest.signing_cert_fingerprint) {
        return Err(invalid);
    }
    if manifest.release_notes.len() > 4096 {
        return Err(invalid);
    }
    if !is_hex_128(&manifest.signature) {
        return Err(invalid);
    }
    Ok(())
}

fn validate_bridge_shape(list: &SignedBridgeList) -> Result<(), StoreError> {
    let invalid = StoreError::InvalidConfig("SG_BRIDGES_PATH");
    if list.version == 0 || list.bridges.is_empty() || list.bridges.len() > MAX_BRIDGES {
        return Err(invalid);
    }
    if !is_hex_128(&list.signature) {
        return Err(invalid);
    }
    for bridge in &list.bridges {
        if bridge.address.len() > 256
            || !(bridge.address.starts_with("https://") || bridge.address.starts_with("wss://"))
            || bridge
                .address
                .bytes()
                .any(|b| b.is_ascii_control() || b.is_ascii_whitespace())
        {
            return Err(invalid);
        }
        if !is_hex_64(&bridge.fingerprint) {
            return Err(invalid);
        }
    }
    Ok(())
}

fn verify_signature(
    key_hex: &str,
    message: &[u8],
    signature_hex: &str,
    config_name: &'static str,
) -> Result<(), StoreError> {
    let invalid = || StoreError::InvalidConfig(config_name);
    let key_bytes = hex_decode(key_hex).ok_or_else(invalid)?;
    let key_array: [u8; 32] = key_bytes.try_into().map_err(|_| invalid())?;
    let verifying_key = Ed25519VerifyingKey::from_bytes(key_array).map_err(|_| invalid())?;
    let signature_bytes = hex_decode(signature_hex).ok_or_else(invalid)?;
    let signature = Ed25519Signature::from_slice(&signature_bytes).map_err(|_| invalid())?;
    verifying_key
        .verify_strict(message, &signature)
        .map_err(|_| invalid())?;
    Ok(())
}

fn read_bounded(path: &Path, config_name: &'static str) -> Result<String, StoreError> {
    let invalid = || StoreError::InvalidConfig(config_name);
    let metadata = std::fs::metadata(path).map_err(|_| invalid())?;
    if metadata.len() > MAX_DOCUMENT_BYTES {
        return Err(invalid());
    }
    std::fs::read_to_string(path).map_err(|_| invalid())
}

fn is_hex_64(value: &str) -> bool {
    value.len() == 64 && value.bytes().all(|b| b.is_ascii_hexdigit())
}

fn is_hex_128(value: &str) -> bool {
    value.len() == 128 && value.bytes().all(|b| b.is_ascii_hexdigit())
}

fn optional_env(name: &'static str) -> Result<Option<String>, StoreError> {
    match std::env::var(name) {
        Err(std::env::VarError::NotPresent) => Ok(None),
        Err(_) => Err(StoreError::InvalidConfig(name)),
        Ok(value) if value.trim().is_empty() => Ok(None),
        Ok(value) => Ok(Some(value)),
    }
}
