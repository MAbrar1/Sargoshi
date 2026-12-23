//! @summary Tests for content-free push: fixed byte-identical payload, FCM HTTP v1 service-account auth, 2-second coalescing, APNs trait and relay wake-ups against real services (SG:ENG-23).
use std::pin::Pin;
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

use axum::Json;
use axum::Router;
use axum::extract::State;
use axum::http::{HeaderMap, Method, StatusCode};
use axum::routing::post;
use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use serde_json::{Value, json};
use sg_gateway::push::{
    ApnsNotConfigured, ApnsSender, FcmSender, FcmServiceAccount, PushError, PushOutcome,
    PushService, WAKE_PAYLOAD,
};
use sg_gateway::{GatewayState, build_router};
use sg_store::RedisQueues;

mod common;

use common::{register_account, request_on, test_env, unique_ip};

const TEST_PRIVATE_KEY_PEM: &str = "-----BEGIN PRIVATE KEY-----
MIIEvgIBADANBgkqhkiG9w0BAQEFAASCBKgwggSkAgEAAoIBAQCf5x8lKwqFz+2L
qhBMbqysLtWFp+Xtm2IJKF0FL1QvBT/grqGGqHXR3zxsBU8SH4IHvZeb+CBxk/Mk
tRlu6vJzqnyihU/To9XOJps54OCpFLbcAuTXES7O40vX8inL2urLVwR+9LStW1Vv
k9W+ho7inalfrbHj5Af5BSqzStkOHtBLv6cnIUXyx2X+l8t1ExGmfqzJkR9+Uo+T
VoqOnpaRSJsVuwlkHgOnb7EPdQOi//Pw67TZGfKWZ8GZ70sH62o8zyUqPPNCzp1V
TtFvyRx/H85kYpzz7xE9sibGx5e4SX4fbeW8v8xBp3V50HqtrhB9+fkpZVAQ2jPX
0bmh34+fAgMBAAECggEADOlwzmOHWf7MQ7bb0hAtyUmO3FgObP1bETo9KKoFtjZK
Ti5LxL/do7DPBDn5hJEewtlAYMvMct9rhs9I2ngGU+i0X7s8Eu7r2NWtOyM5gO23
RlTFfchZa0NXYHyhe2CWDQ1dw5Km9EinwXbCj7v11b69aohwEOLc8fLE2+1zUXxy
yADWmLS6Ei7LE4zSy7MnQN0vk5ZRWlHGywjhQs91PN9uyVkjWqlp5cLwNxI93H3v
tBlZaTxgvcz9lZSdFWX4PmdYtNs8GL4RfOVUy3vsCfCgSsadIvbCiZqpSK62SrMt
MXPR1ZTKUT2t4GedZ32gmLL9rqtp2OwP+7ORrMi6QQKBgQDTsTzGeaxmblfzt+k2
qIvgVJZEZr5gHYRKubxkmdkj2GS1hmgJ7+5H02txAzsbFW9daCgRnnurK0pmwYJL
v33TdFcn9tCAYVcDAVL9dxBK/tDVZEPzvyAqrUL+2Q9xvqgmAbPvm0MyftFF0/DQ
aqVckCf1vP9SNPb7FUS4BNH5yQKBgQDBXu6H+uOdMx+p5ACC+L7HFntyN5TIP5Dg
MOLjy1PcjO7xU1fNJ1R4uUXxxtWhaAkg+0Pa1PHGcTkOGF4pj+APs8i4sTODhdZP
TOGfr+5w2tWKWP0wlGbrMMmS9zN1DFQknWMdV+046bryA6YbsiZN15Z+aKs9T4IK
hmTiou9yJwKBgQCg69tyWO34E6tiRozPEwL5rfNo3d2cPPPixhxzMQyCli3AXALc
gvpUuV+0UittJDc6/0FuW1ZRQSBWyoUcxd2Fj6vtYk8POG+nhisrKIZHLDtd69FI
CiMOrhT+m8yEv9UcxzCcVR+Y1BSLi1hFZrx7h84InPpN6JtTNNC/PlLMGQKBgG13
/ZdTa/m5UGqQHc4HXZE9ZAMj/gFjIvQYGMoWeFI6IqbRpLoKUuLJGBSomJX4XHqk
ZCSFOp45yK/3EY972L9q6u3Luzrw0IMyJeSN53FSIWNhv2v6B02L4AFoGmRf516X
Dt40waHfh6qscCPrtY2Jx7OmM5LQ6PBmZsR6sw0vAoGBALveZj9cfwOsAvLudUqU
fWh+eoAHExGx4gCo0eUXYIFytL433o2J4FV3+9ezzqqv36ZijqJvFllSTYZ8Tcm2
tZWoeOrD0BgWUE0PTDX0zQ2aAIjXdffdN+hNKL/SPbPBlYUhNMvYAHlqETnSpeId
YiipjBVjNdGCXFMGWmgYXTPJ
-----END PRIVATE KEY-----";

#[derive(Default)]
struct MockFcm {
    token_bodies: Mutex<Vec<String>>,
    sends: Mutex<Vec<(Option<String>, String)>>,
}

impl MockFcm {
    fn send_bodies(&self) -> Vec<(Option<String>, String)> {
        self.sends
            .lock()
            .map(|guard| guard.clone())
            .unwrap_or_default()
    }
}

async fn mock_token(State(state): State<Arc<MockFcm>>, body: String) -> Json<Value> {
    if let Ok(mut guard) = state.token_bodies.lock() {
        guard.push(body);
    }
    Json(json!({
        "access_token": "test-access-token-0001",
        "expires_in": 3600,
        "token_type": "Bearer",
    }))
}

async fn mock_fcm_send(
    State(state): State<Arc<MockFcm>>,
    headers: HeaderMap,
    body: String,
) -> Json<Value> {
    let auth = headers
        .get("authorization")
        .and_then(|value| value.to_str().ok())
        .map(str::to_owned);
    if let Ok(mut guard) = state.sends.lock() {
        guard.push((auth, body));
    }
    Json(json!({}))
}

async fn start_mock_fcm() -> Result<(String, Arc<MockFcm>, tokio::task::JoinHandle<()>), String> {
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0")
        .await
        .map_err(|error| error.to_string())?;
    let address = listener.local_addr().map_err(|error| error.to_string())?;
    let state = Arc::new(MockFcm::default());
    let app = Router::new()
        .route("/token", post(mock_token))
        .route(
            "/v1/projects/test-project/messages:send",
            post(mock_fcm_send),
        )
        .with_state(state.clone());
    let handle = tokio::spawn(async move {
        let _ = axum::serve(listener, app).await;
    });
    Ok((format!("http://{address}"), state, handle))
}

fn service_account_json(token_uri: &str) -> String {
    json!({
        "type": "service_account",
        "project_id": "test-project",
        "client_email": "push-test@test-project.iam.gserviceaccount.com",
        "private_key": TEST_PRIVATE_KEY_PEM,
        "token_uri": token_uri,
    })
    .to_string()
}

fn data_payload(body: &str) -> Option<&str> {
    let start = body.find("\"data\":")? + "\"data\":".len();
    let rest = body.get(start..)?;
    let end = rest.find(",\"android\":")?;
    rest.get(..end)
}

#[test]
fn wake_payload_is_byte_identical_for_every_message() {
    assert_eq!(WAKE_PAYLOAD, r#"{"v":"1","t":"wake"}"#);
    assert_eq!(FcmSender::wake_payload(), WAKE_PAYLOAD.as_bytes());
    let long_token = "t".repeat(512);
    let tokens = ["fcm-token-one", "another-token", long_token.as_str()];
    let mut payloads = Vec::new();
    for token in tokens {
        let body = FcmSender::wake_body(token).unwrap_or_default();
        assert!(
            body.contains(r#""data":{"v":"1","t":"wake"}"#),
            "body must contain the fixed payload: {body}"
        );
        let payload = data_payload(&body).unwrap_or_default().to_owned();
        assert_eq!(payload, WAKE_PAYLOAD);
        payloads.push(payload);
    }
    assert!(
        payloads
            .iter()
            .all(|payload| payload.as_bytes() == FcmSender::wake_payload()),
        "every message must carry the same payload bytes"
    );
    assert_eq!(
        FcmSender::wake_body("same-token").ok(),
        FcmSender::wake_body("same-token").ok()
    );
    assert!(FcmSender::wake_body("").is_ok());
}

#[test]
fn service_account_parsing_validates_and_redacts_the_private_key() {
    let text = service_account_json("https://oauth2.googleapis.com/token");
    let parsed = FcmServiceAccount::from_json(&text);
    assert!(parsed.is_ok(), "service account should parse: {parsed:?}");
    let Some(account) = parsed.ok() else {
        return;
    };
    assert_eq!(account.project_id(), "test-project");
    assert_eq!(
        account.client_email(),
        "push-test@test-project.iam.gserviceaccount.com"
    );
    assert_eq!(account.token_uri(), "https://oauth2.googleapis.com/token");
    let rendered = format!("{account:?}");
    assert!(rendered.contains("test-project"));
    assert!(!rendered.contains("MIIE"));
    assert!(!rendered.contains("PRIVATE KEY"));
    assert!(FcmServiceAccount::from_json("{}").is_err());
    assert!(FcmServiceAccount::from_json("not json").is_err());
    let missing_key = json!({
        "type": "service_account",
        "project_id": "p",
        "client_email": "e@example.test",
    })
    .to_string();
    assert!(FcmServiceAccount::from_json(&missing_key).is_err());
    let wrong_token_uri = service_account_json("http://example.test/token");
    assert!(FcmServiceAccount::from_json(&wrong_token_uri).is_err());
}

#[derive(Default)]
struct RecordingApns {
    tokens: Mutex<Vec<String>>,
}

impl ApnsSender for RecordingApns {
    fn is_configured(&self) -> bool {
        true
    }

    fn send_wake<'a>(
        &'a self,
        device_token: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<(), PushError>> + Send + 'a>> {
        Box::pin(async move {
            let mut guard = self.tokens.lock().map_err(|_| PushError::Delivery)?;
            guard.push(device_token.to_owned());
            Ok(())
        })
    }
}

fn unique_device_id(tag: &str) -> String {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|duration| duration.as_nanos())
        .unwrap_or(0);
    format!("{tag}{nanos}")
}

#[tokio::test]
async fn fcm_sender_authenticates_sends_identical_payloads_and_coalesces_per_device() {
    let Ok(redis_url) = std::env::var("SG_TEST_REDIS_URL") else {
        eprintln!("push redis test skipped: SG_TEST_REDIS_URL is not set");
        return;
    };
    let result = push_redis_case(&redis_url).await;
    assert!(result.is_ok(), "push redis case failed: {result:?}");
}

async fn push_redis_case(redis_url: &str) -> Result<(), String> {
    let (base, mock, mock_handle) = start_mock_fcm().await?;
    let account = FcmServiceAccount::from_json(&service_account_json(&format!("{base}/token")))
        .map_err(|error| format!("{error:?}"))?;
    let sender = FcmSender::with_endpoints(account, format!("{base}/token"), base.clone())
        .map_err(|error| format!("{error:?}"))?;
    let redis = RedisQueues::connect(redis_url)
        .await
        .map_err(|error| format!("{error:?}"))?;
    let service = PushService::new(redis.clone(), Some(sender), Arc::new(ApnsNotConfigured));
    assert!(service.is_enabled());

    let device = unique_device_id("pushdev");
    assert_eq!(
        service
            .send_wake(&device, "android", "fcm-token-one")
            .await
            .map_err(|error| format!("{error:?}"))?,
        PushOutcome::Sent
    );
    assert_eq!(
        service
            .send_wake(&device, "android", "fcm-token-two")
            .await
            .map_err(|error| format!("{error:?}"))?,
        PushOutcome::Coalesced
    );
    let sends = mock.send_bodies();
    assert_eq!(
        sends.len(),
        1,
        "second wake in the window must be coalesced"
    );
    let auth = sends
        .first()
        .and_then(|(auth, _)| auth.clone())
        .unwrap_or_default();
    assert_eq!(auth, "Bearer test-access-token-0001");
    let first_body = FcmSender::wake_body("fcm-token-one").map_err(|error| format!("{error:?}"))?;
    assert_eq!(
        sends.first().map(|(_, body)| body.as_str()),
        Some(first_body.as_str())
    );
    assert_eq!(data_payload(&first_body), Some(WAKE_PAYLOAD));
    assert_eq!(
        mock.token_bodies
            .lock()
            .map(|guard| guard.len())
            .unwrap_or(0),
        1,
        "oauth access token must be cached"
    );
    let token_body = mock
        .token_bodies
        .lock()
        .ok()
        .and_then(|guard| guard.first().cloned())
        .unwrap_or_default();
    assert!(token_body.contains("grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer"));
    assert!(token_body.contains("assertion="));

    tokio::time::sleep(Duration::from_millis(2_100)).await;
    assert_eq!(
        service
            .send_wake(&device, "android", "fcm-token-two")
            .await
            .map_err(|error| format!("{error:?}"))?,
        PushOutcome::Sent
    );
    let other_device = unique_device_id("pushother");
    assert_eq!(
        service
            .send_wake(&other_device, "android", "fcm-token-three")
            .await
            .map_err(|error| format!("{error:?}"))?,
        PushOutcome::Sent
    );
    let sends = mock.send_bodies();
    assert_eq!(sends.len(), 3, "window expiry and new devices send again");
    let second_body =
        FcmSender::wake_body("fcm-token-two").map_err(|error| format!("{error:?}"))?;
    let third_body =
        FcmSender::wake_body("fcm-token-three").map_err(|error| format!("{error:?}"))?;
    assert_eq!(
        sends.get(1).map(|(_, body)| body.as_str()),
        Some(second_body.as_str())
    );
    assert_eq!(
        sends.get(2).map(|(_, body)| body.as_str()),
        Some(third_body.as_str())
    );
    let payloads: Vec<&str> = sends
        .iter()
        .filter_map(|(_, body)| data_payload(body))
        .collect();
    assert_eq!(payloads, vec![WAKE_PAYLOAD, WAKE_PAYLOAD, WAKE_PAYLOAD]);
    assert_eq!(
        mock.token_bodies
            .lock()
            .map(|guard| guard.len())
            .unwrap_or(0),
        1,
        "oauth access token stays cached"
    );

    // APNs is behind a trait and uses the same coalescing window.
    let apns = Arc::new(RecordingApns::default());
    let apns_sender: Arc<dyn ApnsSender> = apns.clone();
    let ios_service = PushService::new(redis.clone(), None, apns_sender);
    let ios_device = unique_device_id("pushios");
    assert_eq!(
        ios_service
            .send_wake(&ios_device, "ios", "apns-token-0001")
            .await
            .map_err(|error| format!("{error:?}"))?,
        PushOutcome::Sent
    );
    assert_eq!(
        ios_service
            .send_wake(&ios_device, "ios", "apns-token-0001")
            .await
            .map_err(|error| format!("{error:?}"))?,
        PushOutcome::Coalesced
    );
    assert_eq!(
        apns.tokens
            .lock()
            .map(|guard| guard.clone())
            .unwrap_or_default(),
        vec!["apns-token-0001".to_owned()]
    );
    let default_ios = PushService::new(redis.clone(), None, Arc::new(ApnsNotConfigured));
    assert!(matches!(
        default_ios
            .send_wake("another-ios-device", "ios", "apns-token-0002")
            .await,
        Err(PushError::ApnsNotConfigured)
    ));
    mock_handle.abort();
    Ok(())
}

#[tokio::test]
async fn offline_relay_sends_one_coalesced_wake_and_live_websocket_suppresses_it() {
    let Some(env) = test_env().await else {
        eprintln!("push relay integration test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = relay_push_case(&env).await;
    assert!(result.is_ok(), "relay push case failed: {result:?}");
}

async fn relay_push_case(env: &common::TestEnv) -> Result<(), String> {
    let sender = register_account(env, "pushsend").await?;
    let receiver = register_account(env, "pushrecv").await?;
    let (base, mock, mock_handle) = start_mock_fcm().await?;
    let account = FcmServiceAccount::from_json(&service_account_json(&format!("{base}/token")))
        .map_err(|error| format!("{error:?}"))?;
    let sender_fcm = FcmSender::with_endpoints(account, format!("{base}/token"), base.clone())
        .map_err(|error| format!("{error:?}"))?;
    let push = Arc::new(PushService::new(
        env.state.redis().clone(),
        Some(sender_fcm),
        Arc::new(ApnsNotConfigured),
    ));
    let state: GatewayState = env.state.clone().with_push(push);
    let router = build_router(state);
    let ip = unique_ip("push-relay");
    let token_uri = "/v1/push/token";

    let (status, body) = request_on(
        &router,
        Method::POST,
        token_uri,
        Some(&receiver.access_token),
        ip,
        Some(json!({ "platform": "android", "token": "relay-fcm-token-0001" })),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT, "push token body: {body}");
    let (status, body) = request_on(
        &router,
        Method::POST,
        token_uri,
        Some(&receiver.access_token),
        ip,
        Some(json!({ "platform": "desktop", "token": "relay-fcm-token-0001" })),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "bad platform body: {body}");
    let (status, body) = request_on(
        &router,
        Method::POST,
        token_uri,
        Some(&receiver.access_token),
        ip,
        Some(json!({ "platform": "android", "token": "short" })),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "bad token body: {body}");
    let (status, _) = request_on(
        &router,
        Method::POST,
        token_uri,
        None,
        ip,
        Some(json!({ "platform": "android", "token": "relay-fcm-token-0001" })),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::UNAUTHORIZED);
    // Re-registering the same token is an idempotent upsert.
    let (status, _) = request_on(
        &router,
        Method::POST,
        token_uri,
        Some(&receiver.access_token),
        ip,
        Some(json!({ "platform": "android", "token": "relay-fcm-token-0001" })),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT);

    let send_uri = format!("/v1/messages/{}", receiver.username);
    let send_body = |marker: &str| {
        json!({
            "envelopes": [{
                "device_id": receiver.device_id,
                "bytes": STANDARD.encode(marker.as_bytes()),
                "ttl_s": 3600,
                "class": "message",
            }],
        })
    };
    let (status, body) = request_on(
        &router,
        Method::POST,
        &send_uri,
        Some(&sender.access_token),
        ip,
        Some(send_body("push-marker-0001")),
        Some("push-message-0001"),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "send body: {body}");
    wait_for_sends(&mock, 1).await?;
    let sends = mock.send_bodies();
    let first_body = sends
        .first()
        .and_then(|(_, body)| data_payload(body))
        .unwrap_or_default();
    assert_eq!(first_body, WAKE_PAYLOAD);
    let sent = sends
        .first()
        .map(|(_, body)| body.clone())
        .unwrap_or_default();
    assert!(sent.contains("relay-fcm-token-0001"));
    assert_eq!(
        sent,
        FcmSender::wake_body("relay-fcm-token-0001").map_err(|error| format!("{error:?}"))?
    );

    // A second message inside 2 s is coalesced into one wake-up.
    let (status, body) = request_on(
        &router,
        Method::POST,
        &send_uri,
        Some(&sender.access_token),
        ip,
        Some(send_body("push-marker-0002")),
        Some("push-message-0002"),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "second send body: {body}");
    tokio::time::sleep(Duration::from_millis(300)).await;
    assert_eq!(mock.send_bodies().len(), 1, "wake must be coalesced");

    // A live WebSocket presence marker suppresses wake-ups.
    let presence_key = format!("ws:live:{}", receiver.device_id);
    env.state
        .redis()
        .set_with_expiry(&presence_key, 45, "1")
        .await
        .map_err(|error| format!("{error:?}"))?;
    tokio::time::sleep(Duration::from_millis(2_100)).await;
    let (status, body) = request_on(
        &router,
        Method::POST,
        &send_uri,
        Some(&sender.access_token),
        ip,
        Some(send_body("push-marker-0003")),
        Some("push-message-0003"),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "live send body: {body}");
    tokio::time::sleep(Duration::from_millis(300)).await;
    assert_eq!(
        mock.send_bodies().len(),
        1,
        "live WebSocket must suppress the wake-up"
    );

    // Clearing presence allows the next wake after the window.
    env.state
        .redis()
        .delete_key(&presence_key)
        .await
        .map_err(|error| format!("{error:?}"))?;
    let (status, body) = request_on(
        &router,
        Method::POST,
        &send_uri,
        Some(&sender.access_token),
        ip,
        Some(send_body("push-marker-0004")),
        Some("push-message-0004"),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "offline send body: {body}");
    wait_for_sends(&mock, 2).await?;
    let sends = mock.send_bodies();
    let second_body = sends
        .get(1)
        .and_then(|(_, body)| data_payload(body))
        .unwrap_or_default();
    assert_eq!(second_body, WAKE_PAYLOAD, "payload stays byte-identical");
    mock_handle.abort();
    Ok(())
}

/// Live staging check against real FCM HTTP v1. Run with a real service-account
/// file and a real staging Android device registration token:
/// `SG_FCM_SERVICE_ACCOUNT_PATH=/secure/firebase-sa.json SG_FCM_STAGING_DEVICE_TOKEN=<token> \
///  cargo test -p sg-gateway --test push_test fcm_live_staging_wake -- --ignored --nocapture`
#[tokio::test]
#[ignore = "live staging check: needs SG_FCM_SERVICE_ACCOUNT_PATH and SG_FCM_STAGING_DEVICE_TOKEN"]
async fn fcm_live_staging_wake() -> Result<(), String> {
    // SG:ENG-23 live staging check uses the production FCM sender.
    let path = std::env::var("SG_FCM_SERVICE_ACCOUNT_PATH").map_err(|_| {
        "SG_FCM_SERVICE_ACCOUNT_PATH must point to the Firebase service-account JSON file"
            .to_owned()
    })?;
    let token = std::env::var("SG_FCM_STAGING_DEVICE_TOKEN").map_err(|_| {
        "SG_FCM_STAGING_DEVICE_TOKEN must be a staging Android FCM registration token".to_owned()
    })?;
    let token = token.trim();
    if token.is_empty() {
        return Err("SG_FCM_STAGING_DEVICE_TOKEN is empty".to_owned());
    }
    let account = FcmServiceAccount::from_file(&path)
        .map_err(|error| format!("service account rejected: {error}"))?;
    let project = account.project_id().to_owned();
    let sender =
        FcmSender::new(account).map_err(|error| format!("fcm sender setup failed: {error}"))?;
    sender
        .send_wake(token)
        .await
        .map_err(|error| format!("FCM wake delivery failed: {error}"))?;
    println!("fcm_staging_wake project={project} payload={WAKE_PAYLOAD} status=accepted");
    Ok(())
}

async fn wait_for_sends(mock: &MockFcm, expected: usize) -> Result<(), String> {
    let deadline = Instant::now() + Duration::from_secs(5);
    loop {
        if mock.send_bodies().len() >= expected {
            return Ok(());
        }
        if Instant::now() > deadline {
            return Err(format!(
                "expected {expected} push sends, saw {}",
                mock.send_bodies().len()
            ));
        }
        tokio::time::sleep(Duration::from_millis(50)).await;
    }
}
