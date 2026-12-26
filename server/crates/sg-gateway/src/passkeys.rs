//! @summary Server-side WebAuthn passkey and security-key registration, listing, removal, testing and sign-in verification (SG:ACC-07, SG:ACC-20).
use std::sync::OnceLock;

use axum::Json;
use axum::extract::{Path, State};
use axum::http::StatusCode;
use axum::http::request::Parts;
use base64::Engine;
use base64::engine::general_purpose::URL_SAFE_NO_PAD;
use serde::{Deserialize, Serialize};
use serde_json::{Value, json};
use sqlx::{Postgres, Row, Transaction};
use webauthn_rs::prelude::{
    Passkey, PasskeyAuthentication, PasskeyRegistration, PublicKeyCredential,
    RegisterPublicKeyCredential, Url, Uuid, Webauthn, WebauthnBuilder,
};

use crate::GatewayState;
use crate::accounts::{self, VerifyOtpResponse};
use crate::error::ApiError;
use crate::security::{
    AuthConfig, ClientIp, REGISTRATION_TOKEN_TTL_MINUTES, SecretString, authenticate,
    enforce_rate_limit, hex_encode, is_uuid,
};

/// Lifetime of a passkey ceremony challenge in seconds.
pub const PASSKEY_CHALLENGE_TTL_SECS: u64 = 300;

/// Request body for `POST /v1/accounts/passkeys/options`.
#[derive(Deserialize)]
pub struct PasskeyRegistrationOptionsRequest {
    /// Human-readable name for the new key.
    pub name: String,
    /// `passkey` for a synced or device passkey, `security_key` for a FIDO2 key.
    pub kind: String,
}

/// Response with a server-created WebAuthn creation challenge.
#[derive(Serialize)]
pub struct PasskeyChallengeResponse {
    /// One-time challenge id that must be sent back with the response.
    pub challenge_id: String,
    /// PublicKeyCredentialCreationOptions JSON for the platform Credential Manager.
    pub options: Value,
}

/// Request body for `POST /v1/accounts/passkeys`.
#[derive(Deserialize)]
pub struct PasskeyRegistrationVerifyRequest {
    /// Challenge id returned by the options endpoint.
    pub challenge_id: String,
    /// WebAuthn registration response JSON from the authenticator.
    pub credential: Value,
}

/// Request body for `POST /v1/accounts/passkeys/{id}/test`.
#[derive(Deserialize)]
pub struct PasskeyAssertionVerifyRequest {
    /// Challenge id returned by an options endpoint.
    pub challenge_id: String,
    /// WebAuthn assertion response JSON from the authenticator.
    pub credential: Value,
}

/// Request body for `POST /v1/auth/passkey/options`.
#[derive(Deserialize)]
pub struct PasskeySignInOptionsRequest {
    /// Email address or E.164 phone number of the account.
    pub identifier: Option<String>,
    /// Username of the account when the person knows it instead of an identifier.
    pub username: Option<String>,
}

/// Request body for `POST /v1/auth/passkey/verify`.
#[derive(Deserialize)]
pub struct PasskeySignInVerifyRequest {
    /// Challenge id returned by the options endpoint.
    pub challenge_id: String,
    /// WebAuthn assertion response JSON from the authenticator.
    pub credential: Value,
}

/// Public metadata for one stored passkey or security key.
#[derive(Serialize)]
pub struct PasskeyRecord {
    /// Server row id used for testing and removal.
    pub id: String,
    /// Base64url credential id.
    pub credential_id: String,
    /// Human-readable key name.
    pub name: String,
    /// `passkey` or `security_key`.
    pub kind: String,
    /// Creation time in Unix milliseconds.
    pub created_at_ms: i64,
    /// Last successful assertion time in Unix milliseconds.
    pub last_used_at_ms: Option<i64>,
    /// Last named test time in Unix milliseconds.
    pub tested_at_ms: Option<i64>,
}

fn webauthn() -> Result<&'static Webauthn, ApiError> {
    static INSTANCE: OnceLock<Result<Webauthn, String>> = OnceLock::new();
    let entry = INSTANCE.get_or_init(|| {
        let rp_id = std::env::var("SG_WEBAUTHN_RP_ID")
            .ok()
            .filter(|value| !value.trim().is_empty())
            .unwrap_or_else(|| "sargoshi.app".to_owned());
        let origin = std::env::var("SG_WEBAUTHN_ORIGIN")
            .ok()
            .filter(|value| !value.trim().is_empty())
            .unwrap_or_else(|| "https://sargoshi.app".to_owned());
        build_webauthn(&rp_id, &origin).map_err(|error| error.to_string())
    });
    match entry {
        Ok(instance) => Ok(instance),
        Err(error) => {
            tracing::error!(error = %error, "webauthn relying party configuration is invalid");
            Err(ApiError::Internal)
        }
    }
}

fn build_webauthn(
    rp_id: &str,
    origin: &str,
) -> Result<Webauthn, Box<dyn std::error::Error + Send + Sync>> {
    let origin_url = Url::parse(origin)?;
    let builder = WebauthnBuilder::new(rp_id, &origin_url)?.rp_name("Sargoshi");
    Ok(builder.build()?)
}

fn now_secs(state: &GatewayState) -> i64 {
    i64::try_from(state.clock().now_unix()).unwrap_or(i64::MAX)
}

fn validate_kind(raw: &str) -> Result<&'static str, ApiError> {
    match raw.trim() {
        "passkey" => Ok("passkey"),
        "security_key" => Ok("security_key"),
        _ => Err(ApiError::BadRequest("invalid_passkey_kind")),
    }
}

fn parse_credential_id(raw: &str) -> Result<Vec<u8>, ApiError> {
    URL_SAFE_NO_PAD
        .decode(raw.trim())
        .map_err(|_| ApiError::Internal)
}

fn options_from_value(value: Value) -> Result<Value, ApiError> {
    match value {
        Value::Object(mut map) => map.remove("publicKey").ok_or(ApiError::Internal),
        _ => Err(ApiError::Internal),
    }
}

async fn store_challenge(
    state: &GatewayState,
    account_id: &str,
    purpose: &str,
    credential_row: Option<&str>,
    name: Option<&str>,
    kind: Option<&str>,
    state_json: &str,
) -> Result<String, ApiError> {
    let now = now_secs(state);
    let id: String = sqlx::query_scalar(
        "INSERT INTO passkey_challenges \
         (account_id, purpose, credential_row, name, kind, state_json, created_at, expires_at) \
         VALUES ($1::uuid, $2, $3::uuid, $4, $5, $6, to_timestamp($7::double precision), \
                 to_timestamp($7::double precision) + make_interval(secs => $8)) \
         RETURNING id::text",
    )
    .bind(account_id)
    .bind(purpose)
    .bind(credential_row)
    .bind(name)
    .bind(kind)
    .bind(state_json)
    .bind(now as f64)
    .bind(PASSKEY_CHALLENGE_TTL_SECS as i32)
    .fetch_one(state.postgres().pool())
    .await?;
    Ok(id)
}

fn row_to_record(row: &sqlx::postgres::PgRow) -> Result<PasskeyRecord, ApiError> {
    Ok(PasskeyRecord {
        id: row.try_get("id")?,
        credential_id: row.try_get("credential_id")?,
        name: row.try_get("name")?,
        kind: row.try_get("kind")?,
        created_at_ms: row.try_get("created_at_ms")?,
        last_used_at_ms: row.try_get("last_used_at_ms")?,
        tested_at_ms: row.try_get("tested_at_ms")?,
    })
}

const RECORD_SELECT: &str = "SELECT id::text AS id, credential_id, name, kind, \
     (EXTRACT(EPOCH FROM created_at) * 1000)::bigint AS created_at_ms, \
     CASE WHEN last_used_at IS NULL THEN NULL \
          ELSE (EXTRACT(EPOCH FROM last_used_at) * 1000)::bigint END AS last_used_at_ms, \
     CASE WHEN tested_at IS NULL THEN NULL \
          ELSE (EXTRACT(EPOCH FROM tested_at) * 1000)::bigint END AS tested_at_ms \
     FROM passkey_credentials";

/// `POST /v1/accounts/passkeys/options`: creates a server challenge for adding a
/// passkey or security key to the authenticated account. SG:ACC-07 SG:ACC-20
pub async fn registration_options(
    State(state): State<GatewayState>,
    parts: Parts,
    Json(request): Json<PasskeyRegistrationOptionsRequest>,
) -> Result<Json<PasskeyChallengeResponse>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:passkey:regopts:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        20,
        60,
    )
    .await?;
    let kind = validate_kind(&request.kind)?;
    accounts::validate_display_name(&request.name)?;
    let name = request.name.trim().to_owned();
    let account: Option<(String, String)> = sqlx::query_as(
        "SELECT username::text, display_name FROM accounts \
         WHERE id = $1::uuid AND deleted_at IS NULL",
    )
    .bind(&auth.account_id)
    .fetch_optional(state.postgres().pool())
    .await?;
    let Some((username, display_name)) = account else {
        return Err(ApiError::Unauthorized);
    };
    let existing: Vec<String> = sqlx::query_scalar(
        "SELECT credential_id FROM passkey_credentials WHERE account_id = $1::uuid",
    )
    .bind(&auth.account_id)
    .fetch_all(state.postgres().pool())
    .await?;
    let mut exclude = Vec::with_capacity(existing.len());
    for id in existing {
        exclude.push(parse_credential_id(&id)?);
    }
    let account_uuid = Uuid::parse_str(&auth.account_id).map_err(|_| ApiError::Internal)?;
    let (ccr, registration) = webauthn()?
        .start_passkey_registration(
            account_uuid,
            &username,
            &display_name,
            if exclude.is_empty() {
                None
            } else {
                Some(exclude)
            },
        )
        .map_err(|error| {
            tracing::warn!(error = ?error, "passkey registration options failed");
            ApiError::Internal
        })?;
    let state_json = serde_json::to_string(&registration).map_err(|_| ApiError::Internal)?;
    let challenge_id = store_challenge(
        &state,
        &auth.account_id,
        "register",
        None,
        Some(&name),
        Some(kind),
        &state_json,
    )
    .await?;
    let raw = serde_json::to_value(&ccr).map_err(|_| ApiError::Internal)?;
    let mut options = options_from_value(raw)?;
    if kind == "security_key"
        && let Some(object) = options.as_object_mut()
    {
        object.insert(
            "authenticatorSelection".to_owned(),
            json!({
                "authenticatorAttachment": "cross-platform",
                "residentKey": "discouraged",
                "userVerification": "required",
            }),
        );
    }
    Ok(Json(PasskeyChallengeResponse {
        challenge_id,
        options,
    }))
}

/// `POST /v1/accounts/passkeys`: verifies the WebAuthn attestation with the
/// stored challenge and saves the credential for the account. SG:ACC-07 SG:ACC-20
pub async fn register_passkey(
    State(state): State<GatewayState>,
    parts: Parts,
    Json(request): Json<PasskeyRegistrationVerifyRequest>,
) -> Result<(StatusCode, Json<PasskeyRecord>), ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:passkey:reg:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        20,
        60,
    )
    .await?;
    if !is_uuid(&request.challenge_id) {
        return Err(ApiError::BadRequest("invalid_challenge"));
    }
    let credential: RegisterPublicKeyCredential = serde_json::from_value(request.credential)
        .map_err(|_| ApiError::BadRequest("invalid_passkey_response"))?;
    let now = now_secs(&state);
    let mut tx = state.postgres().pool().begin().await?;
    let challenge = sqlx::query(
        "SELECT state_json, name, kind FROM passkey_challenges \
         WHERE id = $1::uuid AND account_id = $2::uuid AND purpose = 'register' \
           AND consumed_at IS NULL AND expires_at > to_timestamp($3::double precision) \
         FOR UPDATE",
    )
    .bind(&request.challenge_id)
    .bind(&auth.account_id)
    .bind(now as f64)
    .fetch_optional(&mut *tx)
    .await?;
    let Some(challenge) = challenge else {
        return Err(ApiError::BadRequest("invalid_challenge"));
    };
    let state_json: String = challenge.try_get("state_json")?;
    let name: Option<String> = challenge.try_get("name")?;
    let kind: Option<String> = challenge.try_get("kind")?;
    let (Some(name), Some(kind)) = (name, kind) else {
        return Err(ApiError::Internal);
    };
    let registration: PasskeyRegistration =
        serde_json::from_str(&state_json).map_err(|_| ApiError::Internal)?;
    let passkey = webauthn()?
        .finish_passkey_registration(&credential, &registration)
        .map_err(|error| {
            tracing::warn!(error = ?error, "passkey registration verification failed");
            ApiError::BadRequest("invalid_passkey_response")
        })?;
    let credential_id = URL_SAFE_NO_PAD.encode(passkey.cred_id());
    let passkey_json = serde_json::to_string(&passkey).map_err(|_| ApiError::Internal)?;
    let consumed = sqlx::query(
        "UPDATE passkey_challenges SET consumed_at = to_timestamp($2::double precision) \
         WHERE id = $1::uuid",
    )
    .bind(&request.challenge_id)
    .bind(now as f64)
    .execute(&mut *tx)
    .await?;
    if consumed.rows_affected() != 1 {
        return Err(ApiError::BadRequest("invalid_challenge"));
    }
    let record_id: String = match sqlx::query_scalar(
        "INSERT INTO passkey_credentials \
         (account_id, credential_id, passkey_json, name, kind, created_at) \
         VALUES ($1::uuid, $2, $3, $4, $5, to_timestamp($6::double precision)) \
         RETURNING id::text",
    )
    .bind(&auth.account_id)
    .bind(&credential_id)
    .bind(&passkey_json)
    .bind(&name)
    .bind(&kind)
    .bind(now as f64)
    .fetch_one(&mut *tx)
    .await
    {
        Ok(id) => id,
        Err(error) if accounts::is_unique_violation(&error) => {
            return Err(ApiError::Conflict("passkey_already_registered"));
        }
        Err(error) => return Err(error.into()),
    };
    let row = sqlx::query(sqlx::AssertSqlSafe(format!(
        "{RECORD_SELECT} WHERE id = $1::uuid"
    )))
    .bind(&record_id)
    .fetch_one(&mut *tx)
    .await?;
    let record = row_to_record(&row)?;
    tx.commit().await?;
    Ok((StatusCode::CREATED, Json(record)))
}

/// `GET /v1/accounts/passkeys`: lists the account's stored keys. SG:ACC-07 SG:ACC-20
pub async fn list_passkeys(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    let rows = sqlx::query(sqlx::AssertSqlSafe(format!(
        "{RECORD_SELECT} WHERE account_id = $1::uuid ORDER BY created_at, id"
    )))
    .bind(&auth.account_id)
    .fetch_all(state.postgres().pool())
    .await?;
    let mut records = Vec::with_capacity(rows.len());
    for row in rows {
        records.push(row_to_record(&row)?);
    }
    Ok(Json(json!({ "passkeys": records })))
}

/// `DELETE /v1/accounts/passkeys/{id}`: removes one of the account's keys. SG:ACC-07 SG:ACC-20
pub async fn remove_passkey(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
) -> Result<StatusCode, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:passkey:del:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        20,
        60,
    )
    .await?;
    if !is_uuid(&id) {
        return Err(ApiError::NotFound);
    }
    let done = sqlx::query(
        "DELETE FROM passkey_credentials WHERE id = $1::uuid AND account_id = $2::uuid",
    )
    .bind(&id)
    .bind(&auth.account_id)
    .execute(state.postgres().pool())
    .await?;
    if done.rows_affected() == 0 {
        return Err(ApiError::NotFound);
    }
    Ok(StatusCode::NO_CONTENT)
}

async fn load_account_passkeys(
    tx: &mut Transaction<'_, Postgres>,
    account_id: &str,
) -> Result<Vec<(String, Passkey)>, ApiError> {
    let rows = sqlx::query(
        "SELECT id::text, passkey_json FROM passkey_credentials \
         WHERE account_id = $1::uuid ORDER BY created_at, id",
    )
    .bind(account_id)
    .fetch_all(&mut **tx)
    .await?;
    let mut keys = Vec::with_capacity(rows.len());
    for row in rows {
        let id: String = row.try_get("id")?;
        let text: String = row.try_get("passkey_json")?;
        let passkey: Passkey = serde_json::from_str(&text).map_err(|_| ApiError::Internal)?;
        keys.push((id, passkey));
    }
    Ok(keys)
}

/// `POST /v1/accounts/passkeys/{id}/test/options`: creates a server challenge
/// so the account can test one stored key. SG:ACC-20
pub async fn test_options(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
) -> Result<Json<PasskeyChallengeResponse>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:passkey:testopts:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        20,
        60,
    )
    .await?;
    if !is_uuid(&id) {
        return Err(ApiError::NotFound);
    }
    let mut tx = state.postgres().pool().begin().await?;
    let row = sqlx::query(
        "SELECT passkey_json FROM passkey_credentials \
         WHERE id = $1::uuid AND account_id = $2::uuid",
    )
    .bind(&id)
    .bind(&auth.account_id)
    .fetch_optional(&mut *tx)
    .await?
    .ok_or(ApiError::NotFound)?;
    let text: String = row.try_get("passkey_json")?;
    let passkey: Passkey = serde_json::from_str(&text).map_err(|_| ApiError::Internal)?;
    let (rcr, authentication) = webauthn()?
        .start_passkey_authentication(&[passkey])
        .map_err(|error| {
            tracing::warn!(error = ?error, "passkey test options failed");
            ApiError::Internal
        })?;
    let state_json = serde_json::to_string(&authentication).map_err(|_| ApiError::Internal)?;
    let challenge_id = store_challenge(
        &state,
        &auth.account_id,
        "test",
        Some(&id),
        None,
        None,
        &state_json,
    )
    .await?;
    tx.commit().await?;
    let raw = serde_json::to_value(&rcr).map_err(|_| ApiError::Internal)?;
    Ok(Json(PasskeyChallengeResponse {
        challenge_id,
        options: options_from_value(raw)?,
    }))
}

/// `POST /v1/accounts/passkeys/{id}/test`: verifies the test assertion and
/// records the tested and last-used times. SG:ACC-20
pub async fn test_verify(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
    Json(request): Json<PasskeyAssertionVerifyRequest>,
) -> Result<Json<PasskeyRecord>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    if !is_uuid(&id) || !is_uuid(&request.challenge_id) {
        return Err(ApiError::NotFound);
    }
    let assertion: PublicKeyCredential = serde_json::from_value(request.credential)
        .map_err(|_| ApiError::BadRequest("invalid_passkey_response"))?;
    let now = now_secs(&state);
    let mut tx = state.postgres().pool().begin().await?;
    let challenge = sqlx::query(
        "SELECT state_json FROM passkey_challenges \
         WHERE id = $1::uuid AND account_id = $2::uuid AND purpose = 'test' \
           AND credential_row = $3::uuid AND consumed_at IS NULL \
           AND expires_at > to_timestamp($4::double precision) FOR UPDATE",
    )
    .bind(&request.challenge_id)
    .bind(&auth.account_id)
    .bind(&id)
    .bind(now as f64)
    .fetch_optional(&mut *tx)
    .await?;
    let Some(challenge) = challenge else {
        return Err(ApiError::BadRequest("invalid_challenge"));
    };
    let state_json: String = challenge.try_get("state_json")?;
    let authentication: PasskeyAuthentication =
        serde_json::from_str(&state_json).map_err(|_| ApiError::Internal)?;
    let result = webauthn()?
        .finish_passkey_authentication(&assertion, &authentication)
        .map_err(|error| {
            tracing::warn!(error = ?error, "passkey test verification failed");
            ApiError::BadRequest("invalid_passkey_response")
        })?;
    let row = sqlx::query(
        "SELECT passkey_json FROM passkey_credentials \
         WHERE id = $1::uuid AND account_id = $2::uuid FOR UPDATE",
    )
    .bind(&id)
    .bind(&auth.account_id)
    .fetch_optional(&mut *tx)
    .await?
    .ok_or(ApiError::NotFound)?;
    let text: String = row.try_get("passkey_json")?;
    let mut passkey: Passkey = serde_json::from_str(&text).map_err(|_| ApiError::Internal)?;
    if URL_SAFE_NO_PAD.encode(passkey.cred_id()) != URL_SAFE_NO_PAD.encode(result.cred_id()) {
        return Err(ApiError::BadRequest("invalid_passkey_response"));
    }
    let _ = passkey.update_credential(&result);
    let updated = serde_json::to_string(&passkey).map_err(|_| ApiError::Internal)?;
    sqlx::query(
        "UPDATE passkey_credentials SET passkey_json = $2, \
         tested_at = to_timestamp($3::double precision), \
         last_used_at = to_timestamp($3::double precision) WHERE id = $1::uuid",
    )
    .bind(&id)
    .bind(&updated)
    .bind(now as f64)
    .execute(&mut *tx)
    .await?;
    sqlx::query(
        "UPDATE passkey_challenges SET consumed_at = to_timestamp($2::double precision) \
         WHERE id = $1::uuid",
    )
    .bind(&request.challenge_id)
    .bind(now as f64)
    .execute(&mut *tx)
    .await?;
    let record_row = sqlx::query(sqlx::AssertSqlSafe(format!(
        "{RECORD_SELECT} WHERE id = $1::uuid"
    )))
    .bind(&id)
    .fetch_one(&mut *tx)
    .await?;
    let record = row_to_record(&record_row)?;
    tx.commit().await?;
    Ok(Json(record))
}

/// `POST /v1/auth/passkey/options`: starts a passkey sign-in for an account by
/// identifier or username. SG:ACC-07
pub async fn sign_in_options(
    State(state): State<GatewayState>,
    Json(request): Json<PasskeySignInOptionsRequest>,
) -> Result<Json<PasskeyChallengeResponse>, ApiError> {
    let (account_id, rate_key) = resolve_signin_account(&state, &request).await?;
    enforce_rate_limit(
        &state,
        &format!("rl:passkey:signinopts:{}", hex_encode(&rate_key)),
        20,
        900,
    )
    .await?;
    let mut tx = state.postgres().pool().begin().await?;
    let keys = load_account_passkeys(&mut tx, &account_id).await?;
    if keys.is_empty() {
        return Err(ApiError::Unauthorized);
    }
    let passkeys: Vec<Passkey> = keys.into_iter().map(|(_, passkey)| passkey).collect();
    let (rcr, authentication) = webauthn()?
        .start_passkey_authentication(&passkeys)
        .map_err(|error| {
            tracing::warn!(error = ?error, "passkey sign-in options failed");
            ApiError::Internal
        })?;
    let state_json = serde_json::to_string(&authentication).map_err(|_| ApiError::Internal)?;
    let challenge_id =
        store_challenge(&state, &account_id, "signin", None, None, None, &state_json).await?;
    tx.commit().await?;
    let raw = serde_json::to_value(&rcr).map_err(|_| ApiError::Internal)?;
    Ok(Json(PasskeyChallengeResponse {
        challenge_id,
        options: options_from_value(raw)?,
    }))
}

async fn resolve_signin_account(
    state: &GatewayState,
    request: &PasskeySignInOptionsRequest,
) -> Result<(String, Vec<u8>), ApiError> {
    if let Some(identifier) = request.identifier.as_deref() {
        let identifier = crate::otp::Identifier::parse(identifier)?;
        let id_hmac = state
            .auth()
            .otp_mac(b"otp-identifier-v1", identifier.as_str().as_bytes());
        let account_id: Option<String> = sqlx::query_scalar(
            "SELECT a.id::text FROM account_identifiers i \
             JOIN accounts a ON a.id = i.account_id \
             WHERE i.identifier_hmac = $1 AND a.deleted_at IS NULL",
        )
        .bind(id_hmac.as_slice())
        .fetch_optional(state.postgres().pool())
        .await?;
        let Some(account_id) = account_id else {
            return Err(ApiError::Unauthorized);
        };
        return Ok((account_id, id_hmac.to_vec()));
    }
    if let Some(username) = request.username.as_deref() {
        let username = accounts::validate_username(username)?;
        let account_id: Option<String> = sqlx::query_scalar(
            "SELECT id::text FROM accounts \
             WHERE username = CAST($1 AS citext) AND deleted_at IS NULL",
        )
        .bind(&username)
        .fetch_optional(state.postgres().pool())
        .await?;
        let Some(account_id) = account_id else {
            return Err(ApiError::Unauthorized);
        };
        let rate_key = AuthConfig::hash_token(&format!("username:{username}")).to_vec();
        return Ok((account_id, rate_key));
    }
    Err(ApiError::BadRequest("identifier_required"))
}

/// `POST /v1/auth/passkey/verify`: verifies a WebAuthn assertion on the server
/// and returns a registration token for device linking. SG:ACC-07
pub async fn sign_in_verify(
    State(state): State<GatewayState>,
    ClientIp(ip): ClientIp,
    Json(request): Json<PasskeySignInVerifyRequest>,
) -> Result<Json<VerifyOtpResponse>, ApiError> {
    if !is_uuid(&request.challenge_id) {
        return Err(ApiError::Unauthorized);
    }
    enforce_rate_limit(
        &state,
        &format!(
            "rl:passkey:signinverify:{}",
            hex_encode(&AuthConfig::hash_token(&request.challenge_id))
        ),
        20,
        60,
    )
    .await?;
    let assertion: PublicKeyCredential =
        serde_json::from_value(request.credential).map_err(|_| ApiError::Unauthorized)?;
    let now = now_secs(&state);
    let mut tx = state.postgres().pool().begin().await?;
    let challenge = sqlx::query(
        "SELECT account_id::text, state_json FROM passkey_challenges \
         WHERE id = $1::uuid AND purpose = 'signin' AND consumed_at IS NULL \
           AND expires_at > to_timestamp($2::double precision) FOR UPDATE",
    )
    .bind(&request.challenge_id)
    .bind(now as f64)
    .fetch_optional(&mut *tx)
    .await?;
    let Some(challenge) = challenge else {
        return Err(ApiError::Unauthorized);
    };
    let account_id: String = challenge.try_get("account_id")?;
    let state_json: String = challenge.try_get("state_json")?;
    let authentication: PasskeyAuthentication =
        serde_json::from_str(&state_json).map_err(|_| ApiError::Internal)?;
    let result = webauthn()?
        .finish_passkey_authentication(&assertion, &authentication)
        .map_err(|error| {
            tracing::warn!(error = ?error, "passkey sign-in verification failed");
            ApiError::Unauthorized
        })?;
    let credential_id = URL_SAFE_NO_PAD.encode(result.cred_id());
    let row = sqlx::query(
        "SELECT id::text, passkey_json FROM passkey_credentials \
         WHERE account_id = $1::uuid AND credential_id = $2 FOR UPDATE",
    )
    .bind(&account_id)
    .bind(&credential_id)
    .fetch_optional(&mut *tx)
    .await?
    .ok_or(ApiError::Unauthorized)?;
    let passkey_row: String = row.try_get("id")?;
    let text: String = row.try_get("passkey_json")?;
    let mut passkey: Passkey = serde_json::from_str(&text).map_err(|_| ApiError::Internal)?;
    let _ = passkey.update_credential(&result);
    let updated = serde_json::to_string(&passkey).map_err(|_| ApiError::Internal)?;
    sqlx::query(
        "UPDATE passkey_credentials SET passkey_json = $2, \
         last_used_at = to_timestamp($3::double precision) WHERE id = $1::uuid",
    )
    .bind(&passkey_row)
    .bind(&updated)
    .bind(now as f64)
    .execute(&mut *tx)
    .await?;
    sqlx::query(
        "UPDATE passkey_challenges SET consumed_at = to_timestamp($2::double precision) \
         WHERE id = $1::uuid",
    )
    .bind(&request.challenge_id)
    .bind(now as f64)
    .execute(&mut *tx)
    .await?;
    let identifier_hmac: Option<Vec<u8>> = sqlx::query_scalar(
        "SELECT identifier_hmac FROM account_identifiers \
         WHERE account_id = $1::uuid ORDER BY created_at, identifier_hmac LIMIT 1",
    )
    .bind(&account_id)
    .fetch_optional(&mut *tx)
    .await?;
    let Some(identifier_hmac) = identifier_hmac else {
        return Err(ApiError::Unauthorized);
    };
    let token = AuthConfig::new_token("rt")?;
    let token_hash = AuthConfig::hash_token(&token);
    sqlx::query(
        "INSERT INTO registration_tokens \
         (token_hash, identifier_hmac, alert_email, expires_at, created_at) \
         VALUES ($1, $2, NULL, to_timestamp($3::double precision) + make_interval(mins => $4), \
                 to_timestamp($3::double precision))",
    )
    .bind(token_hash.as_slice())
    .bind(identifier_hmac.as_slice())
    .bind(now as f64)
    .bind(REGISTRATION_TOKEN_TTL_MINUTES as i32)
    .execute(&mut *tx)
    .await?;
    tx.commit().await?;
    crate::lifecycle::remember_network_context(&state, &identifier_hmac, ip).await?;
    Ok(Json(VerifyOtpResponse {
        registration_token: SecretString::new(token),
        expires_in: REGISTRATION_TOKEN_TTL_MINUTES * 60,
    }))
}

#[cfg(test)]
mod tests {
    use base64::Engine;
    use base64::engine::general_purpose::URL_SAFE_NO_PAD;
    use ring::rand::SystemRandom;
    use ring::signature::{ECDSA_P256_SHA256_ASN1_SIGNING, EcdsaKeyPair, KeyPair};
    use serde_json::{Value, json};
    use sha2::{Digest, Sha256};
    use webauthn_rs::prelude::{Passkey, PublicKeyCredential, RegisterPublicKeyCredential, Uuid};

    use super::build_webauthn;

    const RP_ID: &str = "sargoshi.app";
    const ORIGIN: &str = "https://sargoshi.app";

    struct SoftAuthenticator {
        credential_id: Vec<u8>,
        key: EcdsaKeyPair,
        rng: SystemRandom,
        counter: u32,
    }

    fn cbor_head(out: &mut Vec<u8>, major: u8, value: usize) {
        if value < 24 {
            out.push((major << 5) | value as u8);
        } else if value <= 0xff {
            out.push((major << 5) | 24);
            out.push(value as u8);
        } else if value <= 0xffff {
            out.push((major << 5) | 25);
            out.extend_from_slice(&(value as u16).to_be_bytes());
        } else {
            out.push((major << 5) | 26);
            out.extend_from_slice(&(value as u32).to_be_bytes());
        }
    }

    fn cbor_text(out: &mut Vec<u8>, text: &str) {
        cbor_head(out, 3, text.len());
        out.extend_from_slice(text.as_bytes());
    }

    fn cbor_bytes(out: &mut Vec<u8>, bytes: &[u8]) {
        cbor_head(out, 2, bytes.len());
        out.extend_from_slice(bytes);
    }

    fn cbor_int(out: &mut Vec<u8>, value: i64) {
        if value >= 0 {
            cbor_head(out, 0, value as usize);
        } else {
            cbor_head(out, 1, (-1 - value) as usize);
        }
    }

    impl SoftAuthenticator {
        fn new() -> Result<Self, String> {
            let rng = SystemRandom::new();
            let pkcs8 = EcdsaKeyPair::generate_pkcs8(&ECDSA_P256_SHA256_ASN1_SIGNING, &rng)
                .map_err(|_| "key generation failed".to_owned())?;
            let key =
                EcdsaKeyPair::from_pkcs8(&ECDSA_P256_SHA256_ASN1_SIGNING, pkcs8.as_ref(), &rng)
                    .map_err(|_| "key parse failed".to_owned())?;
            Ok(Self {
                credential_id: b"sg-test-credential-01".to_vec(),
                key,
                rng,
                counter: 0,
            })
        }

        fn cose_key(&self) -> Result<Vec<u8>, String> {
            let public = self.key.public_key().as_ref();
            if public.len() != 65 {
                return Err("unexpected public key length".to_owned());
            }
            let x = &public[1..33];
            let y = &public[33..65];
            let mut out = Vec::new();
            cbor_head(&mut out, 5, 5);
            cbor_int(&mut out, 1);
            cbor_int(&mut out, 2);
            cbor_int(&mut out, 3);
            cbor_int(&mut out, -7);
            cbor_int(&mut out, -1);
            cbor_int(&mut out, 1);
            cbor_int(&mut out, -2);
            cbor_bytes(&mut out, x);
            cbor_int(&mut out, -3);
            cbor_bytes(&mut out, y);
            Ok(out)
        }

        fn register(&self, challenge: &str) -> Result<Value, String> {
            let mut auth_data = Sha256::digest(RP_ID.as_bytes()).to_vec();
            auth_data.push(0x45);
            auth_data.extend_from_slice(&[0_u8; 4]);
            auth_data.extend_from_slice(&[0_u8; 16]);
            let id_len = u16::try_from(self.credential_id.len())
                .map_err(|_| "credential id too long".to_owned())?;
            auth_data.extend_from_slice(&id_len.to_be_bytes());
            auth_data.extend_from_slice(&self.credential_id);
            auth_data.extend_from_slice(&self.cose_key()?);
            let mut attestation = Vec::new();
            cbor_head(&mut attestation, 5, 3);
            cbor_text(&mut attestation, "fmt");
            cbor_text(&mut attestation, "none");
            cbor_text(&mut attestation, "attStmt");
            cbor_head(&mut attestation, 5, 0);
            cbor_text(&mut attestation, "authData");
            cbor_bytes(&mut attestation, &auth_data);
            let client_data = format!(
                "{{\"type\":\"webauthn.create\",\"challenge\":\"{challenge}\",\"origin\":\"{ORIGIN}\",\"crossOrigin\":false}}"
            );
            Ok(json!({
                "id": URL_SAFE_NO_PAD.encode(&self.credential_id),
                "rawId": URL_SAFE_NO_PAD.encode(&self.credential_id),
                "type": "public-key",
                "response": {
                    "attestationObject": URL_SAFE_NO_PAD.encode(&attestation),
                    "clientDataJSON": URL_SAFE_NO_PAD.encode(client_data.as_bytes()),
                },
            }))
        }

        fn authenticate(&mut self, challenge: &str) -> Result<Value, String> {
            self.counter = self.counter.saturating_add(1);
            let mut auth_data = Sha256::digest(RP_ID.as_bytes()).to_vec();
            auth_data.push(0x05);
            auth_data.extend_from_slice(&self.counter.to_be_bytes());
            let client_data = format!(
                "{{\"type\":\"webauthn.get\",\"challenge\":\"{challenge}\",\"origin\":\"{ORIGIN}\",\"crossOrigin\":false}}"
            );
            let mut signed = auth_data.clone();
            signed.extend_from_slice(&Sha256::digest(client_data.as_bytes()));
            let signature = self
                .key
                .sign(&self.rng, &signed)
                .map_err(|_| "signing failed".to_owned())?;
            Ok(json!({
                "id": URL_SAFE_NO_PAD.encode(&self.credential_id),
                "rawId": URL_SAFE_NO_PAD.encode(&self.credential_id),
                "type": "public-key",
                "response": {
                    "authenticatorData": URL_SAFE_NO_PAD.encode(&auth_data),
                    "clientDataJSON": URL_SAFE_NO_PAD.encode(client_data.as_bytes()),
                    "signature": URL_SAFE_NO_PAD.encode(signature.as_ref()),
                },
            }))
        }
    }

    fn challenge_from_options(value: &Value) -> Result<String, String> {
        value
            .get("publicKey")
            .and_then(|public_key| public_key.get("challenge"))
            .and_then(Value::as_str)
            .map(str::to_owned)
            .ok_or_else(|| format!("missing challenge in {value}"))
    }

    #[test]
    fn passkey_registration_and_assertion_are_verified_with_webauthn() -> Result<(), String> {
        // SG:ACC-07 SG:ACC-20 — real WebAuthn ceremony with a test authenticator.
        let webauthn = build_webauthn(RP_ID, ORIGIN).map_err(|error| error.to_string())?;
        let mut authenticator = SoftAuthenticator::new()?;
        let user_id = Uuid::new_v4();
        let (ccr, registration) = webauthn
            .start_passkey_registration(user_id, "alice", "Alice", None)
            .map_err(|error| format!("{error:?}"))?;
        let ccr_value = serde_json::to_value(&ccr).map_err(|error| error.to_string())?;
        let challenge = challenge_from_options(&ccr_value)?;
        let response = authenticator.register(&challenge)?;
        let parsed: RegisterPublicKeyCredential =
            serde_json::from_value(response).map_err(|error| error.to_string())?;
        let passkey: Passkey = webauthn
            .finish_passkey_registration(&parsed, &registration)
            .map_err(|error| format!("{error:?}"))?;
        let credential_id = URL_SAFE_NO_PAD.encode(passkey.cred_id());
        if credential_id != URL_SAFE_NO_PAD.encode(&authenticator.credential_id) {
            return Err("credential id changed during registration".to_owned());
        }

        let (rcr, authentication) = webauthn
            .start_passkey_authentication(std::slice::from_ref(&passkey))
            .map_err(|error| format!("{error:?}"))?;
        let rcr_value = serde_json::to_value(&rcr).map_err(|error| error.to_string())?;
        let challenge = challenge_from_options(&rcr_value)?;
        let assertion = authenticator.authenticate(&challenge)?;
        let parsed_assertion: PublicKeyCredential =
            serde_json::from_value(assertion.clone()).map_err(|error| error.to_string())?;
        let result = webauthn
            .finish_passkey_authentication(&parsed_assertion, &authentication)
            .map_err(|error| format!("{error:?}"))?;
        if result.cred_id().as_slice() != authenticator.credential_id.as_slice() {
            return Err("assertion credential id mismatch".to_owned());
        }
        let mut stored = passkey;
        let _ = stored.update_credential(&result);
        if result.counter() != 1 {
            return Err("counter did not advance".to_owned());
        }

        // A tampered signature must fail verification.
        let tampered = tamper_signature(assertion)?;
        let bad: PublicKeyCredential =
            serde_json::from_value(tampered).map_err(|error| error.to_string())?;
        let (_, second_auth) = webauthn
            .start_passkey_authentication(std::slice::from_ref(&stored))
            .map_err(|error| format!("{error:?}"))?;
        if webauthn
            .finish_passkey_authentication(&bad, &second_auth)
            .is_ok()
        {
            return Err("tampered assertion was accepted".to_owned());
        }
        Ok(())
    }

    fn tamper_signature(mut assertion: Value) -> Result<Value, String> {
        let signature = assertion
            .pointer("/response/signature")
            .and_then(Value::as_str)
            .ok_or_else(|| "missing signature".to_owned())?;
        let mut bytes = URL_SAFE_NO_PAD
            .decode(signature)
            .map_err(|error| error.to_string())?;
        let first = bytes
            .first_mut()
            .ok_or_else(|| "empty signature".to_owned())?;
        *first ^= 0x01;
        assertion["response"]["signature"] = Value::String(URL_SAFE_NO_PAD.encode(bytes));
        Ok(assertion)
    }
}
