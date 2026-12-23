//! @summary Shared real-service integration test harness for auth, keys, relay and WebSocket tests (SG:ENG-18, SG:ENG-19, SG:ENG-20).
#![allow(dead_code, unreachable_pub)]
use std::net::{IpAddr, Ipv4Addr, SocketAddr};
use std::process::{Child, Command, Stdio};
use std::sync::Arc;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

use axum::Router;
use axum::body::Body;
use axum::extract::ConnectInfo;
use axum::http::{Method, Request, StatusCode};
use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use http_body_util::BodyExt;
use serde_json::{Value, json};
use sg_crypto::asymmetric::{Ed25519SigningKey, X25519SecretKey};
use sg_crypto::identity::{IdentityKeys, PqSignedPreKey};
use sg_crypto::prekeys::PreKeyRotation;
use sg_gateway::{AuthConfig, ConfiguredOtpSender, GatewayState, OtpConfig, build_router};
use sg_proto::bundle::bundle_encode;
use sg_store::{S3Config, StoreConfig};
use tower::ServiceExt;

/// Test secrets used only in the integration tests.
pub const TEST_HMAC: [u8; 32] = [0x11; 32];
/// Test OTP pepper used only in the integration tests.
pub const TEST_PEPPER: [u8; 32] = [0x22; 32];

/// Connected gateway state, router and real-service test metadata.
pub struct TestEnv {
    pub state: GatewayState,
    pub router: Router,
    pub mailpit_url: String,
    pub http: reqwest::Client,
    pub store_config: StoreConfig,
    pub smtp_url: String,
}

/// Registered test account with its tokens and uploaded bundle.
pub struct Registered {
    pub username: String,
    pub identifier: String,
    pub account_id: String,
    pub device_id: String,
    pub access_token: String,
    pub refresh_token: String,
    pub upload_bundle: String,
    pub one_time_prekeys: Vec<Value>,
    pub signing_seed: [u8; 32],
}

/// Builds env from `SG_TEST_*`; returns `None` with a printed skip message when
/// the real services are not configured.
pub async fn test_env() -> Option<TestEnv> {
    let database_url = std::env::var("SG_TEST_DATABASE_URL").ok()?;
    let redis_url = std::env::var("SG_TEST_REDIS_URL").ok()?;
    let endpoint = std::env::var("SG_TEST_S3_ENDPOINT").ok()?;
    let access_key = std::env::var("SG_TEST_S3_ACCESS_KEY").ok()?;
    let secret_key = std::env::var("SG_TEST_S3_SECRET_KEY").ok()?;
    let bucket = std::env::var("SG_TEST_S3_BUCKET").ok()?;
    let region = std::env::var("SG_TEST_S3_REGION").unwrap_or_else(|_| "us-east-1".to_owned());
    let smtp_url = std::env::var("SG_TEST_SMTP_URL").ok()?;
    let mailpit_url = std::env::var("SG_TEST_MAILPIT_URL").ok()?;
    let s3 = S3Config::new(endpoint, region, access_key, secret_key, bucket, true);
    let store_config = StoreConfig::new(database_url, redis_url, s3);
    let auth = AuthConfig::new(TEST_HMAC, TEST_PEPPER);
    let otp_config = OtpConfig::new(&smtp_url, "noreply@sargoshi.test", None, None);
    let sender = ConfiguredOtpSender::new(&otp_config).ok()?;
    let state = GatewayState::connect(&store_config, auth, Arc::new(sender))
        .await
        .ok()?;
    let router = build_router(state.clone());
    let http = reqwest::Client::builder()
        .timeout(Duration::from_secs(15))
        .build()
        .ok()?;
    Some(TestEnv {
        state,
        router,
        mailpit_url,
        http,
        store_config,
        smtp_url,
    })
}

/// Makes one JSON request through the test environment router.
pub async fn request(
    env: &TestEnv,
    method: Method,
    uri: &str,
    token: Option<&str>,
    ip: Ipv4Addr,
    body: Option<Value>,
    idempotency_key: Option<&str>,
) -> (StatusCode, Value) {
    request_on(&env.router, method, uri, token, ip, body, idempotency_key).await
}

/// Makes one JSON request through a specific router with a chosen client IP.
pub async fn request_on(
    router: &Router,
    method: Method,
    uri: &str,
    token: Option<&str>,
    ip: Ipv4Addr,
    body: Option<Value>,
    idempotency_key: Option<&str>,
) -> (StatusCode, Value) {
    let mut builder = Request::builder().method(method).uri(uri);
    if let Some(token) = token {
        builder = builder.header("authorization", format!("Bearer {token}"));
    }
    if let Some(key) = idempotency_key {
        builder = builder.header("idempotency-key", key);
    }
    let body = match body {
        Some(value) => {
            builder = builder.header("content-type", "application/json");
            Body::from(value.to_string())
        }
        None => Body::empty(),
    };
    let Ok(request) = builder.body(body) else {
        return (StatusCode::INTERNAL_SERVER_ERROR, Value::Null);
    };
    let mut request = request;
    request
        .extensions_mut()
        .insert(ConnectInfo(SocketAddr::new(IpAddr::V4(ip), 40_000)));
    let response = match router.clone().oneshot(request).await {
        Ok(response) => response,
        Err(never) => match never {},
    };
    let status = response.status();
    let Ok(bytes) = response
        .into_body()
        .collect()
        .await
        .map(|data| data.to_bytes())
    else {
        return (status, Value::Null);
    };
    if bytes.is_empty() {
        return (status, Value::Null);
    }
    let parsed = serde_json::from_slice(&bytes).unwrap_or(Value::Null);
    (status, parsed)
}

/// Makes one raw-body request through a router and returns status, headers
/// and body bytes. Used for binary media and backup endpoints.
pub async fn request_raw_on(
    router: &Router,
    method: Method,
    uri: &str,
    token: Option<&str>,
    ip: Ipv4Addr,
    body: Option<&[u8]>,
) -> (StatusCode, Vec<(String, String)>, Vec<u8>) {
    let mut builder = Request::builder().method(method).uri(uri);
    if let Some(token) = token {
        builder = builder.header("authorization", format!("Bearer {token}"));
    }
    let body = match body {
        Some(bytes) => {
            builder = builder.header("content-type", "application/octet-stream");
            Body::from(bytes.to_vec())
        }
        None => Body::empty(),
    };
    let Ok(request) = builder.body(body) else {
        return (StatusCode::INTERNAL_SERVER_ERROR, Vec::new(), Vec::new());
    };
    let mut request = request;
    request
        .extensions_mut()
        .insert(ConnectInfo(SocketAddr::new(IpAddr::V4(ip), 40_000)));
    let response = match router.clone().oneshot(request).await {
        Ok(response) => response,
        Err(never) => match never {},
    };
    let status = response.status();
    let headers: Vec<(String, String)> = response
        .headers()
        .iter()
        .map(|(name, value)| {
            (
                name.as_str().to_owned(),
                value.to_str().unwrap_or_default().to_owned(),
            )
        })
        .collect();
    let Ok(bytes) = response
        .into_body()
        .collect()
        .await
        .map(|data| data.to_bytes())
    else {
        return (status, headers, Vec::new());
    };
    (status, headers, bytes.to_vec())
}

/// Waits for a Mailpit email to `email` with the exact subject and returns its text.
pub async fn wait_for_email(env: &TestEnv, email: &str, subject: &str) -> Result<String, String> {
    for _ in 0..100 {
        let response = env
            .http
            .get(format!("{}/api/v1/messages", env.mailpit_url))
            .send()
            .await
            .map_err(|error| error.to_string())?;
        if response.status().is_success()
            && let Ok(list) = response.json::<Value>().await
            && let Some(messages) = list.get("messages").and_then(Value::as_array)
        {
            for message in messages {
                let to_matches = message
                    .get("To")
                    .and_then(Value::as_array)
                    .is_some_and(|to| {
                        to.iter()
                            .any(|item| item.get("Address").and_then(Value::as_str) == Some(email))
                    });
                let subject_matches =
                    message.get("Subject").and_then(Value::as_str) == Some(subject);
                if !to_matches || !subject_matches {
                    continue;
                }
                let Some(id) = message.get("ID").and_then(Value::as_str) else {
                    continue;
                };
                let detail = env
                    .http
                    .get(format!("{}/api/v1/message/{id}", env.mailpit_url))
                    .send()
                    .await
                    .map_err(|error| error.to_string())?;
                let detail_json: Value = detail.json().await.map_err(|error| error.to_string())?;
                return Ok(detail_json
                    .get("Text")
                    .and_then(Value::as_str)
                    .unwrap_or_default()
                    .to_owned());
            }
        }
        tokio::time::sleep(Duration::from_millis(50)).await;
    }
    Err(format!(
        "email '{subject}' for {email} did not arrive in Mailpit"
    ))
}

/// Generates a valid signed bundle with one current SPK, PQSPK and extra OPKs.
pub fn make_bundle(
    identity: &IdentityKeys,
    rotation: &PreKeyRotation,
) -> Option<(String, Vec<Value>)> {
    let pq = PqSignedPreKey::generate(identity, 7).ok()?;
    let bundle = rotation.publish_bundle(identity, Some(pq.public_record()));
    let encoded = STANDARD.encode(bundle_encode(&bundle));
    let opks: Vec<Value> = rotation
        .one_time_prekey_public_records()
        .iter()
        .map(|opk| {
            json!({
                "id": opk.id,
                "public_key": STANDARD.encode(opk.public_key),
            })
        })
        .collect();
    Some((encoded, opks))
}

/// Creates a unique client IP in the 10/8 range so each test run has fresh
/// Redis rate limit buckets.
pub fn unique_ip(tag: &str) -> Ipv4Addr {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|duration| duration.as_nanos())
        .unwrap_or(0);
    let mut mixed = (nanos as u64).rotate_left(17);
    for byte in tag.bytes() {
        mixed = mixed
            .wrapping_mul(0x9e37_79b9_7f4a_7c15)
            .wrapping_add(u64::from(byte));
    }
    Ipv4Addr::new(
        10,
        ((mixed >> 16) & 0xff) as u8,
        ((mixed >> 8) & 0xff) as u8,
        (mixed & 0xff) as u8,
    )
}

/// Creates a unique email identifier for one test account.
pub fn unique_email(tag: &str) -> String {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|duration| duration.as_nanos())
        .unwrap_or(0);
    format!("{tag}+{nanos}@example.test")
}

/// Builds a valid lowercase username within 32 characters.
pub fn unique_username(prefix: &str) -> String {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|duration| duration.as_nanos())
        .unwrap_or(0);
    let suffix = nanos.to_string();
    let max_prefix = 31_usize.saturating_sub(suffix.len());
    let clean: String = prefix
        .chars()
        .filter(|ch| ch.is_ascii_lowercase() || ch.is_ascii_digit())
        .take(max_prefix)
        .collect();
    format!("{clean}{suffix}")
}

/// Sends an OTP and reads the latest code for the email from Mailpit.
pub async fn send_otp_and_read_code(env: &TestEnv, email: &str) -> Result<String, String> {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|duration| duration.as_nanos())
        .unwrap_or(0);
    let ip = Ipv4Addr::new(
        10,
        ((nanos >> 16) & 0xff) as u8,
        ((nanos >> 8) & 0xff) as u8,
        (nanos & 0xff) as u8,
    );
    let (status, _) = request(
        env,
        Method::POST,
        "/v1/auth/otp",
        None,
        ip,
        Some(json!({ "identifier": email })),
        None,
    )
    .await;
    if status != StatusCode::ACCEPTED {
        return Err(format!("otp send returned {status}"));
    }
    read_code(env, email).await
}

/// Reads the latest verification code for an email address from Mailpit.
pub async fn read_code(env: &TestEnv, email: &str) -> Result<String, String> {
    for _ in 0..100 {
        let response = env
            .http
            .get(format!("{}/api/v1/messages", env.mailpit_url))
            .send()
            .await
            .map_err(|error| error.to_string())?;
        let list: Value = response.json().await.map_err(|error| error.to_string())?;
        if let Some(messages) = list.get("messages").and_then(Value::as_array) {
            for message in messages {
                let to_matches = message
                    .get("To")
                    .and_then(Value::as_array)
                    .is_some_and(|to| {
                        to.iter()
                            .any(|item| item.get("Address").and_then(Value::as_str) == Some(email))
                    });
                if !to_matches {
                    continue;
                }
                let Some(id) = message.get("ID").and_then(Value::as_str) else {
                    continue;
                };
                let detail = env
                    .http
                    .get(format!("{}/api/v1/message/{id}", env.mailpit_url))
                    .send()
                    .await
                    .map_err(|error| error.to_string())?;
                let detail_json: Value = detail.json().await.map_err(|error| error.to_string())?;
                let text = detail_json
                    .get("Text")
                    .and_then(Value::as_str)
                    .unwrap_or_default();
                if let Some(code) = extract_six_digits(text) {
                    return Ok(code);
                }
            }
        }
        tokio::time::sleep(Duration::from_millis(50)).await;
    }
    Err("verification email did not arrive in Mailpit".to_owned())
}

/// Registers a fresh account through the public routes using real Mailpit,
/// Postgres, Redis and MinIO.
pub async fn register_account(env: &TestEnv, prefix: &str) -> Result<Registered, String> {
    let identifier = unique_email(prefix);
    let username = unique_username(prefix);
    let code = send_otp_and_read_code(env, &identifier).await?;
    let (status, verify_body) = request(
        env,
        Method::POST,
        "/v1/auth/verify",
        None,
        Ipv4Addr::new(127, 0, 0, 2),
        Some(json!({
            "identifier": identifier,
            "code": code,
            "device_name": "Test Phone",
        })),
        None,
    )
    .await;
    if status != StatusCode::OK {
        return Err(format!("verify returned {status}: {verify_body}"));
    }
    let registration_token = verify_body
        .get("registration_token")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing registration_token".to_owned())?
        .to_owned();
    let mut signing_seed = [0_u8; 32];
    let mut dh_seed = [0_u8; 32];
    getrandom::fill(&mut signing_seed).map_err(|error| error.to_string())?;
    getrandom::fill(&mut dh_seed).map_err(|error| error.to_string())?;
    let signing_key = Ed25519SigningKey::from_bytes(signing_seed);
    let dh_key = X25519SecretKey::from_bytes(dh_seed);
    let identity =
        IdentityKeys::from_keys(signing_key, dh_key).map_err(|error| format!("{error:?}"))?;
    let now = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|duration| duration.as_secs())
        .unwrap_or(0);
    let rotation = PreKeyRotation::initialize_with_count(&identity, 5, 1, 10, now)
        .map_err(|error| format!("{error:?}"))?;
    let (upload_bundle, one_time_prekeys) =
        make_bundle(&identity, &rotation).ok_or_else(|| "bundle build failed".to_owned())?;
    let (status, body) = request(
        env,
        Method::POST,
        "/v1/accounts",
        None,
        Ipv4Addr::new(127, 0, 0, 3),
        Some(json!({
            "registration_token": registration_token,
            "username": username,
            "display_name": "Test User",
            "device": {
                "name": "Test Phone",
                "upload_bundle": upload_bundle,
                "one_time_prekeys": one_time_prekeys,
            },
        })),
        None,
    )
    .await;
    if status != StatusCode::CREATED {
        return Err(format!("register returned {status}: {body}"));
    }
    let account_id = body
        .get("account_id")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing account_id".to_owned())?
        .to_owned();
    let device_id = body
        .get("device_id")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing device_id".to_owned())?
        .to_owned();
    let access_token = body
        .get("access_token")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing access_token".to_owned())?
        .to_owned();
    let refresh_token = body
        .get("refresh_token")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing refresh_token".to_owned())?
        .to_owned();
    Ok(Registered {
        username,
        identifier,
        account_id,
        device_id,
        access_token,
        refresh_token,
        upload_bundle,
        one_time_prekeys,
        signing_seed,
    })
}

fn extract_six_digits(text: &str) -> Option<String> {
    let bytes = text.as_bytes();
    let mut start = None;
    for (index, byte) in bytes.iter().enumerate() {
        if byte.is_ascii_digit() {
            if start.is_none() {
                start = Some(index);
            }
        } else if let Some(begin) = start {
            if index - begin == 6 {
                return text.get(begin..index).map(str::to_owned);
            }
            start = None;
        }
    }
    if let Some(begin) = start
        && bytes.len() - begin == 6
    {
        return text.get(begin..).map(str::to_owned);
    }
    None
}

/// Child process guard for the real gateway binary.
pub struct GatewayProcess {
    child: Child,
    pub port: u16,
}

impl GatewayProcess {
    /// Starts the gateway binary on an ephemeral local port.
    pub fn start(env: &TestEnv) -> Result<Self, String> {
        Self::start_with_env(env, &[])
    }

    /// Starts the gateway binary with extra environment overrides.
    pub fn start_with_env(env: &TestEnv, overrides: &[(&str, &str)]) -> Result<Self, String> {
        let listener =
            std::net::TcpListener::bind("127.0.0.1:0").map_err(|error| error.to_string())?;
        let port = listener
            .local_addr()
            .map_err(|error| error.to_string())?
            .port();
        drop(listener);
        let child = spawn_gateway(env, port, overrides)?;
        Ok(Self { child, port })
    }

    /// Kills the process and waits for it to exit.
    pub fn kill(&mut self) {
        let _ = self.child.kill();
        let _ = self.child.wait();
    }

    /// Returns the HTTP base URL.
    pub fn base_url(&self) -> String {
        format!("http://127.0.0.1:{}", self.port)
    }

    /// Returns the WebSocket URL.
    pub fn ws_url(&self) -> String {
        format!("ws://127.0.0.1:{}/ws", self.port)
    }
}

impl Drop for GatewayProcess {
    fn drop(&mut self) {
        self.kill();
    }
}

fn spawn_gateway(env: &TestEnv, port: u16, overrides: &[(&str, &str)]) -> Result<Child, String> {
    let mut command = Command::new(env!("CARGO_BIN_EXE_sg-gateway"));
    command
        .env("DATABASE_URL", env.store_config.database_url())
        .env("REDIS_URL", env.store_config.redis_url())
        .env("S3_ENDPOINT", env.store_config.s3().endpoint())
        .env("S3_REGION", env.store_config.s3().region())
        .env("S3_ACCESS_KEY", env.store_config.s3().access_key())
        .env("S3_SECRET_KEY", env.store_config.s3().secret_key())
        .env("S3_BUCKET", env.store_config.s3().bucket())
        .env("S3_ALLOW_HTTP", "true")
        .env(
            "SG_AUTH_HMAC_SECRET",
            "test-hmac-secret-for-gateway-process-0001",
        )
        .env("SG_OTP_PEPPER", "test-otp-pepper-for-gateway-process-0001")
        .env("SG_SMTP_URL", &env.smtp_url)
        .env("SG_SMTP_FROM", "noreply@sargoshi.test")
        .env("SG_GATEWAY_ADDR", format!("127.0.0.1:{port}"));
    for (key, value) in overrides {
        command.env(key, value);
    }
    command.stdout(Stdio::null()).stderr(Stdio::null());
    command.spawn().map_err(|error| error.to_string())
}

/// Polls the gateway health endpoint until it responds 200.
pub async fn wait_health(base_url: &str) -> Result<(), String> {
    let client = reqwest::Client::new();
    for _ in 0..200 {
        if let Ok(response) = client.get(format!("{base_url}/health")).send().await
            && response.status() == StatusCode::OK
        {
            return Ok(());
        }
        tokio::time::sleep(Duration::from_millis(50)).await;
    }
    Err("gateway did not become healthy".to_owned())
}
