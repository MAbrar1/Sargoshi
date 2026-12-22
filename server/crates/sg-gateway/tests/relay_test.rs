//! @summary Integration tests for message relay idempotency, limits and WebSocket replay with gateway kill/restart (SG:ENG-20, SG:ENG-21).
use std::collections::BTreeSet;
use std::net::Ipv4Addr;
use std::time::{Duration, Instant};

use axum::http::{Method, StatusCode};
use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use futures_util::{SinkExt, StreamExt};
use serde_json::{Value, json};
use tokio_tungstenite::tungstenite::Message as WsMessage;

mod common;

use common::{GatewayProcess, register_account, request, test_env, wait_health};

#[tokio::test]
async fn message_idempotency_validation_stale_device_and_rate_limit() {
    let Some(env) = test_env().await else {
        eprintln!("relay integration test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = relay_limits_case(&env).await;
    assert!(result.is_ok(), "relay limits case failed: {result:?}");
}

async fn relay_limits_case(env: &common::TestEnv) -> Result<(), String> {
    let sender = register_account(env, "sender").await?;
    let receiver = register_account(env, "receiver").await?;
    let uri = format!("/v1/messages/{}", receiver.username);
    let body = json!({
        "envelopes": [{
            "device_id": receiver.device_id,
            "bytes": STANDARD.encode(b"opaque-ciphertext-0001"),
            "ttl_s": 3600,
            "class": "message",
        }],
    });
    let idem_key = "test-idem-00000001";
    let (status, first) = request(
        env,
        Method::POST,
        &uri,
        Some(&sender.access_token),
        Ipv4Addr::new(203, 0, 113, 40),
        Some(body.clone()),
        Some(idem_key),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "send body: {first}");
    assert_eq!(
        first
            .get("accepted")
            .and_then(Value::as_array)
            .map(Vec::len),
        Some(1)
    );
    let (retry_status, retry) = request(
        env,
        Method::POST,
        &uri,
        Some(&sender.access_token),
        Ipv4Addr::new(203, 0, 113, 40),
        Some(body.clone()),
        Some(idem_key),
    )
    .await;
    assert_eq!(retry_status, StatusCode::OK);
    assert_eq!(retry, first, "idempotent retry must return the same result");
    let pending = env
        .state
        .redis()
        .pending(&receiver.device_id)
        .await
        .map_err(|error| format!("redis pending failed: {error:?}"))?;
    assert_eq!(pending.len(), 1, "retry must not enqueue a duplicate");

    let mut changed = body.clone();
    if let Some(envelopes) = changed.get_mut("envelopes").and_then(Value::as_array_mut)
        && let Some(envelope) = envelopes.first_mut()
    {
        *envelope = json!({
            "device_id": receiver.device_id,
            "bytes": STANDARD.encode(b"different-ciphertext"),
            "ttl_s": 3600,
            "class": "message",
        });
    }
    let (conflict_status, _) = request(
        env,
        Method::POST,
        &uri,
        Some(&sender.access_token),
        Ipv4Addr::new(203, 0, 113, 40),
        Some(changed),
        Some(idem_key),
    )
    .await;
    assert_eq!(conflict_status, StatusCode::CONFLICT);

    // Unknown device ids are reported as missing.
    let (missing_status, missing_body) = request(
        env,
        Method::POST,
        &uri,
        Some(&sender.access_token),
        Ipv4Addr::new(203, 0, 113, 40),
        Some(json!({
            "envelopes": [{
                "device_id": "00000000-0000-4000-8000-000000000000",
                "bytes": STANDARD.encode(b"opaque-ciphertext-missing"),
                "ttl_s": 3600,
                "class": "message",
            }],
        })),
        None,
    )
    .await;
    assert_eq!(
        missing_status,
        StatusCode::OK,
        "missing body: {missing_body}"
    );
    assert_eq!(
        missing_body
            .get("missing_devices")
            .and_then(Value::as_array)
            .map(Vec::len),
        Some(1)
    );

    // A revoked device of the target account is reported as stale.
    let revoked_id = insert_revoked_device(env, &receiver.account_id).await?;
    let (stale_status, stale_body) = request(
        env,
        Method::POST,
        &uri,
        Some(&sender.access_token),
        Ipv4Addr::new(203, 0, 113, 40),
        Some(json!({
            "envelopes": [{
                "device_id": revoked_id,
                "bytes": STANDARD.encode(b"opaque-ciphertext-stale"),
                "ttl_s": 3600,
                "class": "message",
            }],
        })),
        None,
    )
    .await;
    assert_eq!(stale_status, StatusCode::OK, "stale body: {stale_body}");
    assert_eq!(
        stale_body
            .get("stale_devices")
            .and_then(Value::as_array)
            .map(Vec::len),
        Some(1)
    );

    let (unauth_status, _) = request(
        env,
        Method::POST,
        &uri,
        None,
        Ipv4Addr::new(203, 0, 113, 40),
        Some(body),
        None,
    )
    .await;
    assert_eq!(unauth_status, StatusCode::UNAUTHORIZED);
    let (bad_class, _) = request(
        env,
        Method::POST,
        &uri,
        Some(&sender.access_token),
        Ipv4Addr::new(203, 0, 113, 40),
        Some(json!({
            "envelopes": [{
                "device_id": receiver.device_id,
                "bytes": STANDARD.encode(b"x"),
                "ttl_s": 3600,
                "class": "other",
            }],
        })),
        None,
    )
    .await;
    assert_eq!(bad_class, StatusCode::BAD_REQUEST);
    let (bad_ttl, _) = request(
        env,
        Method::POST,
        &uri,
        Some(&sender.access_token),
        Ipv4Addr::new(203, 0, 113, 40),
        Some(json!({
            "envelopes": [{
                "device_id": receiver.device_id,
                "bytes": STANDARD.encode(b"x"),
                "ttl_s": 0,
                "class": "message",
            }],
        })),
        None,
    )
    .await;
    assert_eq!(bad_ttl, StatusCode::BAD_REQUEST);

    // Rate limit: 120 requests per minute per account, then 429.
    let empty_uri = format!("/v1/messages/{}", sender.username);
    for _ in 0..113 {
        let (status, _) = request(
            env,
            Method::POST,
            &empty_uri,
            Some(&sender.access_token),
            Ipv4Addr::new(203, 0, 113, 40),
            Some(json!({ "envelopes": [] })),
            None,
        )
        .await;
        assert_eq!(status, StatusCode::BAD_REQUEST);
    }
    let (limited, _) = request(
        env,
        Method::POST,
        &empty_uri,
        Some(&sender.access_token),
        Ipv4Addr::new(203, 0, 113, 40),
        Some(json!({ "envelopes": [] })),
        None,
    )
    .await;
    assert_eq!(limited, StatusCode::TOO_MANY_REQUESTS);
    Ok(())
}

async fn insert_revoked_device(env: &common::TestEnv, account_id: &str) -> Result<String, String> {
    let id: String = sqlx::query_scalar(
        "INSERT INTO devices (account_id, name, revoked_at) VALUES ($1::uuid, 'Revoked', now()) RETURNING id::text",
    )
    .bind(account_id)
    .fetch_one(env.state.postgres().pool())
    .await
    .map_err(|error| error.to_string())?;
    Ok(id)
}

fn batch_body(device_id: &str, start: usize, count: usize) -> Value {
    let envelopes: Vec<Value> = (start..start + count)
        .map(|index| {
            json!({
                "device_id": device_id,
                "bytes": STANDARD.encode(format!("ciphertext-{index:04}").as_bytes()),
                "ttl_s": 3600,
                "class": "message",
            })
        })
        .collect();
    json!({ "envelopes": envelopes })
}

type TestSocket =
    tokio_tungstenite::WebSocketStream<tokio_tungstenite::MaybeTlsStream<tokio::net::TcpStream>>;

async fn post_batch(
    client: &reqwest::Client,
    base_url: &str,
    token: &str,
    username: &str,
    body: &Value,
    key: &str,
) -> Result<(u16, Value), String> {
    let response = client
        .post(format!("{base_url}/v1/messages/{username}"))
        .bearer_auth(token)
        .header("idempotency-key", key)
        .json(body)
        .send()
        .await
        .map_err(|error| error.to_string())?;
    let status = response.status().as_u16();
    let json: Value = response.json().await.map_err(|error| error.to_string())?;
    Ok((status, json))
}

async fn connect_ws(url: &str, token: &str) -> Result<TestSocket, String> {
    use tokio_tungstenite::tungstenite::client::IntoClientRequest;
    let mut request = url
        .into_client_request()
        .map_err(|error| error.to_string())?;
    let value =
        tokio_tungstenite::tungstenite::http::HeaderValue::from_str(&format!("Bearer {token}"))
            .map_err(|error| error.to_string())?;
    request.headers_mut().insert("Authorization", value);
    let (socket, _) = tokio_tungstenite::connect_async(request)
        .await
        .map_err(|error| error.to_string())?;
    Ok(socket)
}

async fn read_frame(socket: &mut TestSocket) -> Result<Value, String> {
    let next = tokio::time::timeout(Duration::from_secs(15), socket.next())
        .await
        .map_err(|_| "websocket frame timeout".to_owned())?;
    match next {
        Some(Ok(WsMessage::Text(text))) => {
            serde_json::from_str(text.as_str()).map_err(|error| error.to_string())
        }
        Some(Ok(other)) => Err(format!("unexpected websocket message: {other:?}")),
        Some(Err(error)) => Err(format!("websocket error: {error}")),
        None => Err("websocket closed".to_owned()),
    }
}

async fn send_ack(socket: &mut TestSocket, id: &str) -> Result<(), String> {
    let text = json!({ "ack": id }).to_string();
    socket
        .send(WsMessage::Text(text.into()))
        .await
        .map_err(|error| error.to_string())
}

fn marker_from_frame(frame: &Value, device_id: &str) -> Result<(String, String), String> {
    let id = frame
        .get("id")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing frame id".to_owned())?
        .to_owned();
    let frame_device = frame
        .get("device_id")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing device id".to_owned())?;
    if frame_device != device_id {
        return Err("frame sent to wrong device".to_owned());
    }
    if frame.get("ts").and_then(Value::as_u64).is_none() {
        return Err("missing frame timestamp".to_owned());
    }
    let bytes_text = frame
        .get("bytes")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing bytes".to_owned())?;
    let bytes = STANDARD
        .decode(bytes_text)
        .map_err(|error| error.to_string())?;
    let marker = String::from_utf8(bytes).map_err(|error| error.to_string())?;
    Ok((id, marker))
}

async fn wait_pending_len(
    env: &common::TestEnv,
    device_id: &str,
    expected: usize,
) -> Result<(), String> {
    let deadline = Instant::now() + Duration::from_secs(15);
    loop {
        let pending = env
            .state
            .redis()
            .pending(device_id)
            .await
            .map_err(|error| format!("redis pending failed: {error:?}"))?;
        if pending.len() == expected {
            return Ok(());
        }
        if Instant::now() > deadline {
            return Err(format!(
                "pending queue length {} never reached {expected}",
                pending.len()
            ));
        }
        tokio::time::sleep(Duration::from_millis(25)).await;
    }
}

#[tokio::test]
async fn thousand_messages_survive_gateway_kill_and_restart_without_loss_or_duplicates() {
    let Some(env) = test_env().await else {
        eprintln!("relay integration test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = relay_restart_case(&env).await;
    assert!(result.is_ok(), "relay restart case failed: {result:?}");
}

async fn relay_restart_case(env: &common::TestEnv) -> Result<(), String> {
    let sender = register_account(env, "relaysender").await?;
    let receiver = register_account(env, "relayreceiver").await?;
    let client = reqwest::Client::builder()
        .timeout(Duration::from_secs(15))
        .build()
        .map_err(|error| error.to_string())?;

    let mut first_process = GatewayProcess::start(env)?;
    let first_base = first_process.base_url();
    wait_health(&first_base).await?;

    // 500 messages queued while the receiver is offline.
    for batch in 0..20 {
        let body = batch_body(&receiver.device_id, batch * 25, 25);
        let key = format!("batch-{batch:04}");
        let (status, response) = post_batch(
            &client,
            &first_base,
            &sender.access_token,
            &receiver.username,
            &body,
            &key,
        )
        .await?;
        assert_eq!(status, 200, "batch {batch} failed: {response}");
        assert_eq!(
            response
                .get("accepted")
                .and_then(Value::as_array)
                .map(Vec::len),
            Some(25),
            "batch {batch}"
        );
    }

    // First connection reads and acks 250 entries, then the gateway is killed.
    let mut first_socket = connect_ws(&first_process.ws_url(), &receiver.access_token).await?;
    let mut all_ids = BTreeSet::new();
    let mut all_markers = BTreeSet::new();
    for _ in 0..250 {
        let frame = read_frame(&mut first_socket).await?;
        let (id, marker) = marker_from_frame(&frame, &receiver.device_id)?;
        assert!(all_ids.insert(id.clone()), "duplicate entry id {id}");
        assert!(
            all_markers.insert(marker),
            "duplicate marker before restart"
        );
        send_ack(&mut first_socket, &id).await?;
    }
    wait_pending_len(env, &receiver.device_id, 250).await?;
    drop(first_socket);
    first_process.kill();

    // Restart the gateway and queue 500 more messages (1000 total).
    let mut second_process = GatewayProcess::start(env)?;
    let second_base = second_process.base_url();
    wait_health(&second_base).await?;
    for batch in 20..40 {
        let body = batch_body(&receiver.device_id, batch * 25, 25);
        let key = format!("batch-{batch:04}");
        let (status, response) = post_batch(
            &client,
            &second_base,
            &sender.access_token,
            &receiver.username,
            &body,
            &key,
        )
        .await?;
        assert_eq!(status, 200, "batch {batch} failed: {response}");
        assert_eq!(
            response
                .get("accepted")
                .and_then(Value::as_array)
                .map(Vec::len),
            Some(25),
            "batch {batch}"
        );
    }

    // Reconnect: replay sends the 250 unacked old entries plus the 500 new ones.
    let mut second_socket = connect_ws(&second_process.ws_url(), &receiver.access_token).await?;
    let mut replayed = Vec::new();
    for _ in 0..750 {
        let frame = read_frame(&mut second_socket).await?;
        let (id, marker) = marker_from_frame(&frame, &receiver.device_id)?;
        assert!(
            all_ids.insert(id.clone()),
            "duplicate entry id {id} across restart"
        );
        assert!(
            all_markers.insert(marker.clone()),
            "duplicate marker {marker} across restart"
        );
        replayed.push(id);
    }
    for id in &replayed {
        send_ack(&mut second_socket, id).await?;
    }
    wait_pending_len(env, &receiver.device_id, 0).await?;

    let expected: BTreeSet<String> = (0..1000)
        .map(|index| format!("ciphertext-{index:04}"))
        .collect();
    assert_eq!(all_markers.len(), 1000, "exactly 1000 unique messages");
    assert_eq!(all_markers, expected, "no message lost and none duplicated");
    assert_eq!(all_ids.len(), 1000, "unique stream entry ids");

    // Idempotent retry after restart returns the stored result without enqueueing.
    let retry_body = batch_body(&receiver.device_id, 0, 25);
    let original = batch_body(&receiver.device_id, 0, 25);
    assert_eq!(retry_body, original);
    let (status, response) = post_batch(
        &client,
        &second_base,
        &sender.access_token,
        &receiver.username,
        &retry_body,
        "batch-0000",
    )
    .await?;
    assert_eq!(status, 200, "idempotent retry failed: {response}");
    assert_eq!(
        response
            .get("accepted")
            .and_then(Value::as_array)
            .map(Vec::len),
        Some(25)
    );
    wait_pending_len(env, &receiver.device_id, 0).await?;
    second_process.kill();
    Ok(())
}
