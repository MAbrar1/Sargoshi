//! @summary Gateway load test that verifies PERFORMANCE.md p95 budgets for read endpoints, concurrent media range download and online relay delivery against a real gateway process (SG:ENG-21, SG:ENG-22).
use std::collections::{HashMap, VecDeque};
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use futures_util::StreamExt;
use serde_json::{Value, json};
use tokio_tungstenite::tungstenite::Message as WsMessage;

mod common;

use common::{GatewayProcess, Registered, register_account, test_env, wait_health};

const READ_BUDGET_US: u128 = 80_000;
const RELAY_BUDGET_US: u128 = 400_000;
const HEALTH_REQUESTS: usize = 120;
const KEYS_COUNT_REQUESTS: usize = 120;
const MEDIA_RANGE_REQUESTS: usize = 120;
const MEDIA_SIZE: u64 = 128 * 1024;
const READ_CONCURRENCY: usize = 8;
const SENDER_ACCOUNTS: usize = 4;
const MESSAGES_PER_SENDER: usize = 30;
const RELAY_CONCURRENCY: usize = 8;

#[tokio::test]
async fn gateway_load_test_meets_performance_p95_budgets() {
    let Some(env) = test_env().await else {
        eprintln!("gateway load test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = load_case(&env).await;
    assert!(result.is_ok(), "gateway load case failed: {result:?}");
}

async fn load_case(env: &common::TestEnv) -> Result<(), String> {
    let receiver = register_account(env, "loadrecv").await?;
    let media_owner = register_account(env, "loadmedia").await?;
    let mut senders = Vec::with_capacity(SENDER_ACCOUNTS);
    for index in 0..SENDER_ACCOUNTS {
        senders.push(register_account(env, &format!("loadsend{index}")).await?);
    }

    let gateway = GatewayProcess::start(env)?;
    let base_url = gateway.base_url();
    wait_health(&base_url).await?;
    let client = reqwest::Client::builder()
        .timeout(Duration::from_secs(20))
        .build()
        .map_err(|error| error.to_string())?;

    let media_id = prepare_media(&client, &base_url, &media_owner.access_token).await?;
    let messages = senders.len() * MESSAGES_PER_SENDER;
    let relay_p95 = run_relay_load(&client, &gateway, &senders, &receiver, messages).await?;
    let health_timings = run_read_load(
        &client,
        &base_url,
        "/health",
        None,
        None,
        HEALTH_REQUESTS,
        READ_CONCURRENCY,
    )
    .await?;
    let keys_timings = run_read_load(
        &client,
        &base_url,
        "/v1/keys/count",
        senders.first().map(|sender| sender.access_token.as_str()),
        None,
        KEYS_COUNT_REQUESTS,
        READ_CONCURRENCY,
    )
    .await?;
    let media_path = format!("/v1/media/{media_id}");
    let media_timings = run_read_load(
        &client,
        &base_url,
        &media_path,
        Some(&media_owner.access_token),
        Some("bytes=0-65535"),
        MEDIA_RANGE_REQUESTS,
        READ_CONCURRENCY,
    )
    .await?;
    let health_p95 = p95_us(&health_timings);
    let keys_p95 = p95_us(&keys_timings);
    let media_p95 = p95_us(&media_timings);

    println!(
        "gateway_load_read_health requests={HEALTH_REQUESTS} concurrency={READ_CONCURRENCY} p95_us={health_p95} budget_us={READ_BUDGET_US}"
    );
    println!(
        "gateway_load_read_keys_count requests={KEYS_COUNT_REQUESTS} concurrency={READ_CONCURRENCY} p95_us={keys_p95} budget_us={READ_BUDGET_US}"
    );
    println!(
        "gateway_load_read_media_range requests={MEDIA_RANGE_REQUESTS} concurrency={READ_CONCURRENCY} p95_us={media_p95} budget_us={READ_BUDGET_US}"
    );
    println!(
        "gateway_load_relay_delivery messages={messages} concurrency={RELAY_CONCURRENCY} p95_us={relay_p95} budget_us={RELAY_BUDGET_US}"
    );

    assert!(
        health_p95 <= READ_BUDGET_US,
        "GET /health p95 {health_p95} us exceeds {READ_BUDGET_US} us budget"
    );
    assert!(
        keys_p95 <= READ_BUDGET_US,
        "GET /v1/keys/count p95 {keys_p95} us exceeds {READ_BUDGET_US} us budget"
    );
    assert!(
        media_p95 <= READ_BUDGET_US,
        "GET /v1/media/{{id}} range p95 {media_p95} us exceeds {READ_BUDGET_US} us budget"
    );
    assert!(
        relay_p95 <= RELAY_BUDGET_US,
        "relay delivery p95 {relay_p95} us exceeds {RELAY_BUDGET_US} us budget"
    );
    drop(gateway);
    Ok(())
}

async fn prepare_media(
    client: &reqwest::Client,
    base_url: &str,
    token: &str,
) -> Result<String, String> {
    let init = client
        .post(format!("{base_url}/v1/media"))
        .bearer_auth(token)
        .header("idempotency-key", "load-media-init-0001")
        .json(&json!({ "size": MEDIA_SIZE }))
        .send()
        .await
        .map_err(|error| error.to_string())?;
    let status = init.status().as_u16();
    let body: Value = init.json().await.map_err(|error| error.to_string())?;
    if status != 201 {
        return Err(format!("media init returned {status}: {body}"));
    }
    let id = body
        .get("id")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing media id".to_owned())?
        .to_owned();
    let chunk = vec![0x5a_u8; usize::try_from(MEDIA_SIZE).map_err(|error| error.to_string())?];
    let put = client
        .put(format!("{base_url}/v1/media/{id}/chunks/0"))
        .bearer_auth(token)
        .header("content-type", "application/octet-stream")
        .body(chunk)
        .send()
        .await
        .map_err(|error| error.to_string())?;
    let status = put.status().as_u16();
    if status != 200 {
        return Err(format!("media chunk returned {status}"));
    }
    let complete = client
        .post(format!("{base_url}/v1/media/{id}/complete"))
        .bearer_auth(token)
        .send()
        .await
        .map_err(|error| error.to_string())?;
    let status = complete.status().as_u16();
    if status != 200 {
        return Err(format!("media complete returned {status}"));
    }
    Ok(id)
}

async fn run_read_load(
    client: &reqwest::Client,
    base_url: &str,
    path: &str,
    token: Option<&str>,
    range: Option<&str>,
    requests: usize,
    concurrency: usize,
) -> Result<Vec<u128>, String> {
    let url = format!("{base_url}{path}");
    let token = token.map(str::to_owned);
    let range = range.map(str::to_owned);
    let expected_status = if range.is_some() { 206 } else { 200 };
    let per_worker = requests.div_ceil(concurrency);
    let mut set = tokio::task::JoinSet::new();
    for worker in 0..concurrency {
        let start_index = worker.saturating_mul(per_worker);
        if start_index >= requests {
            break;
        }
        let count = per_worker.min(requests - start_index);
        let client = client.clone();
        let url = url.clone();
        let token = token.clone();
        let range = range.clone();
        set.spawn(async move {
            let mut timings = Vec::with_capacity(count);
            for _ in 0..count {
                let started = Instant::now();
                let mut request = client.get(&url);
                if let Some(token) = &token {
                    request = request.bearer_auth(token);
                }
                if let Some(range) = &range {
                    request = request.header("range", range);
                }
                let response = request.send().await.map_err(|error| error.to_string())?;
                let status = response.status().as_u16();
                let bytes = response.bytes().await.map_err(|error| error.to_string())?;
                if status != expected_status {
                    return Err(format!("GET {url} returned {status}"));
                }
                if range.is_some() && bytes.len() != 65_536 {
                    return Err(format!(
                        "range GET returned {} bytes instead of 65536",
                        bytes.len()
                    ));
                }
                timings.push(started.elapsed().as_micros());
            }
            Ok::<Vec<u128>, String>(timings)
        });
    }
    let mut all = Vec::with_capacity(requests);
    while let Some(joined) = set.join_next().await {
        let timings = joined.map_err(|error| error.to_string())??;
        all.extend(timings);
    }
    if all.len() != requests {
        return Err(format!(
            "expected {requests} read timings, got {}",
            all.len()
        ));
    }
    Ok(all)
}

async fn run_relay_load(
    client: &reqwest::Client,
    gateway: &GatewayProcess,
    senders: &[Registered],
    receiver: &Registered,
    total_messages: usize,
) -> Result<u128, String> {
    use tokio_tungstenite::tungstenite::client::IntoClientRequest;
    let mut request = gateway
        .ws_url()
        .into_client_request()
        .map_err(|error| error.to_string())?;
    let value = tokio_tungstenite::tungstenite::http::HeaderValue::from_str(&format!(
        "Bearer {}",
        receiver.access_token
    ))
    .map_err(|error| error.to_string())?;
    request.headers_mut().insert("Authorization", value);
    let (mut socket, _) = tokio_tungstenite::connect_async(request)
        .await
        .map_err(|error| error.to_string())?;

    let started_map: Arc<Mutex<HashMap<String, Instant>>> = Arc::new(Mutex::new(HashMap::new()));
    let receiver_map = Arc::clone(&started_map);
    let receiver_task = tokio::spawn(async move {
        let mut timings = Vec::with_capacity(total_messages);
        while timings.len() < total_messages {
            let next = tokio::time::timeout(Duration::from_secs(20), socket.next())
                .await
                .map_err(|_| "timed out waiting for a relayed frame".to_owned())?;
            let Some(message) = next else {
                return Err("websocket closed before all frames arrived".to_owned());
            };
            let message = message.map_err(|error| error.to_string())?;
            let WsMessage::Text(text) = message else {
                continue;
            };
            let frame: Value =
                serde_json::from_str(text.as_str()).map_err(|error| error.to_string())?;
            let bytes_text = frame
                .get("bytes")
                .and_then(Value::as_str)
                .ok_or_else(|| "missing frame bytes".to_owned())?;
            let bytes = STANDARD
                .decode(bytes_text)
                .map_err(|error| error.to_string())?;
            let marker = String::from_utf8(bytes).map_err(|error| error.to_string())?;
            let started = receiver_map
                .lock()
                .map_err(|_| "relay timestamp lock poisoned".to_owned())?
                .remove(&marker);
            let started = started.ok_or_else(|| format!("received unknown marker {marker}"))?;
            timings.push(started.elapsed().as_micros());
        }
        Ok::<Vec<u128>, String>(timings)
    });

    let nonce = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map_err(|error| error.to_string())?
        .as_nanos();
    let mut jobs: VecDeque<(String, String, String)> = VecDeque::with_capacity(total_messages);
    for (sender_index, sender) in senders.iter().enumerate() {
        for per_sender in 0..MESSAGES_PER_SENDER {
            let index = sender_index.saturating_mul(MESSAGES_PER_SENDER) + per_sender;
            let marker = format!("load-{nonce}-{index:04}");
            let key = format!("load-{nonce}-{index:04}");
            jobs.push_back((sender.access_token.clone(), marker, key));
        }
    }
    let jobs = Arc::new(Mutex::new(jobs));
    let post_url = format!("{}/v1/messages/{}", gateway.base_url(), receiver.username);
    let device_id = receiver.device_id.clone();
    let mut set = tokio::task::JoinSet::new();
    for _ in 0..RELAY_CONCURRENCY {
        let client = client.clone();
        let post_url = post_url.clone();
        let device_id = device_id.clone();
        let jobs = Arc::clone(&jobs);
        let map = Arc::clone(&started_map);
        set.spawn(async move {
            loop {
                let job = {
                    let mut guard = jobs
                        .lock()
                        .map_err(|_| "relay job lock poisoned".to_owned())?;
                    guard.pop_front()
                };
                let Some((token, marker, key)) = job else {
                    break;
                };
                let body = json!({
                    "envelopes": [{
                        "device_id": device_id,
                        "bytes": STANDARD.encode(marker.as_bytes()),
                        "ttl_s": 3600,
                        "class": "message",
                    }],
                });
                let started = Instant::now();
                {
                    let mut guard = map
                        .lock()
                        .map_err(|_| "relay timestamp lock poisoned".to_owned())?;
                    guard.insert(marker.clone(), started);
                }
                let response = client
                    .post(&post_url)
                    .bearer_auth(&token)
                    .header("idempotency-key", &key)
                    .json(&body)
                    .send()
                    .await
                    .map_err(|error| error.to_string())?;
                let status = response.status().as_u16();
                let parsed: Value = response.json().await.map_err(|error| error.to_string())?;
                if status != 200 {
                    return Err(format!("relay POST returned {status}: {parsed}"));
                }
                let accepted = parsed
                    .get("accepted")
                    .and_then(Value::as_array)
                    .map(Vec::len)
                    .unwrap_or(0);
                if accepted != 1 {
                    return Err(format!("relay POST accepted {accepted} envelopes"));
                }
            }
            Ok::<(), String>(())
        });
    }
    while let Some(joined) = set.join_next().await {
        let result = joined.map_err(|error| error.to_string())?;
        result?;
    }
    let joined = tokio::time::timeout(Duration::from_secs(30), receiver_task)
        .await
        .map_err(|_| "timed out waiting for receiver task".to_owned())?;
    let timings = joined.map_err(|error| error.to_string())??;
    if timings.len() != total_messages {
        return Err(format!(
            "expected {total_messages} relay timings, got {}",
            timings.len()
        ));
    }
    Ok(p95_us(&timings))
}

fn p95_us(timings: &[u128]) -> u128 {
    let mut sorted = timings.to_vec();
    sorted.sort_unstable();
    let len = sorted.len();
    if len == 0 {
        return 0;
    }
    let index = (len * 95).div_ceil(100).saturating_sub(1);
    sorted.get(index).copied().unwrap_or(0)
}
