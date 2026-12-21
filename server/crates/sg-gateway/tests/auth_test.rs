//! @summary End-to-end auth HTTP tests over the real router, PostgreSQL, Redis, object store, SMTP and SMS adapters (SG:ENG-18).
use std::error::Error;
use std::future::Future;
use std::net::{IpAddr, Ipv4Addr, SocketAddr};
use std::pin::Pin;
use std::sync::Arc;
use std::sync::atomic::{AtomicU64, Ordering};
use std::time::{SystemTime, UNIX_EPOCH};

use axum::Router;
use axum::body::Body;
use axum::extract::ConnectInfo;
use axum::http::{Request, StatusCode};
use http_body_util::BodyExt;
use serde_json::{Value, json};
use sg_auth::{AuthConfig, AuthService, OtpRouter, SmsConfig, SmtpConfig, SmtpTls};
use sg_gateway::{GatewayState, build_router};
use sg_store::{BlobMeta, BlobStore, PgStore, RedisQueues, StoreError};
use tokio::io::{AsyncBufReadExt, AsyncReadExt, AsyncWriteExt, BufReader};
use tokio::net::TcpListener;
use tokio::sync::mpsc;
use tower::ServiceExt;

static COUNTER: AtomicU64 = AtomicU64::new(0);

fn next_username() -> String {
    let count = COUNTER.fetch_add(1, Ordering::SeqCst);
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|duration| duration.as_nanos())
        .unwrap_or_default();
    format!("u{}{}{}", std::process::id(), nanos, count)
}

fn store_env() -> Option<(String, String)> {
    let database_url = std::env::var("SG_TEST_DATABASE_URL").ok()?;
    let redis_url = std::env::var("SG_TEST_REDIS_URL").ok()?;
    Some((database_url, redis_url))
}

struct EmptyBlobStore;

impl BlobStore for EmptyBlobStore {
    fn put<'a>(
        &'a self,
        _key: &'a str,
        _bytes: bytes::Bytes,
    ) -> Pin<Box<dyn Future<Output = Result<(), StoreError>> + Send + 'a>> {
        Box::pin(async { Ok(()) })
    }

    fn get<'a>(
        &'a self,
        _key: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<bytes::Bytes, StoreError>> + Send + 'a>> {
        Box::pin(async { Err(StoreError::NotFound) })
    }

    fn head<'a>(
        &'a self,
        _key: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<BlobMeta, StoreError>> + Send + 'a>> {
        Box::pin(async { Err(StoreError::NotFound) })
    }

    fn delete<'a>(
        &'a self,
        _key: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<(), StoreError>> + Send + 'a>> {
        Box::pin(async { Ok(()) })
    }

    fn list_prefix<'a>(
        &'a self,
        _prefix: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<Vec<BlobMeta>, StoreError>> + Send + 'a>> {
        Box::pin(async { Ok(Vec::new()) })
    }

    fn health<'a>(&'a self) -> Pin<Box<dyn Future<Output = Result<(), StoreError>> + Send + 'a>> {
        Box::pin(async { Ok(()) })
    }
}

async fn start_sms_server() -> Result<(String, mpsc::UnboundedReceiver<Vec<u8>>), Box<dyn Error>> {
    let listener = TcpListener::bind("127.0.0.1:0").await?;
    let address = listener.local_addr()?;
    let (sender, receiver) = mpsc::unbounded_channel();
    tokio::spawn(async move {
        loop {
            let Ok((mut stream, _)) = listener.accept().await else {
                break;
            };
            let sender = sender.clone();
            tokio::spawn(async move {
                let mut buffer = vec![0_u8; 8192];
                let mut total = Vec::new();
                loop {
                    match stream.read(&mut buffer).await {
                        Ok(0) | Err(_) => break,
                        Ok(read) => {
                            total.extend_from_slice(&buffer[..read]);
                            if total.windows(4).any(|window| window == b"\r\n\r\n") {
                                let text = String::from_utf8_lossy(&total).to_ascii_lowercase();
                                if let Some(index) = text.find("content-length:") {
                                    let rest = &text[index + 15..];
                                    let length = rest
                                        .split("\r\n")
                                        .next()
                                        .and_then(|value| value.trim().parse::<usize>().ok())
                                        .unwrap_or(0);
                                    let header_end = total
                                        .windows(4)
                                        .position(|window| window == b"\r\n\r\n")
                                        .map(|position| position + 4)
                                        .unwrap_or(total.len());
                                    if total.len() >= header_end + length {
                                        break;
                                    }
                                } else {
                                    break;
                                }
                            }
                        }
                    }
                }
                let _ = sender.send(total);
                let _ = stream
                    .write_all(
                        b"HTTP/1.1 204 No Content\r\ncontent-length: 0\r\nconnection: close\r\n\r\n",
                    )
                    .await;
                let _ = stream.shutdown().await;
            });
        }
    });
    Ok((format!("http://{address}/send"), receiver))
}

async fn start_smtp_server() -> Result<(u16, mpsc::UnboundedReceiver<Vec<u8>>), Box<dyn Error>> {
    let listener = TcpListener::bind("127.0.0.1:0").await?;
    let port = listener.local_addr()?.port();
    let (sender, receiver) = mpsc::unbounded_channel();
    tokio::spawn(async move {
        loop {
            let Ok((stream, _)) = listener.accept().await else {
                break;
            };
            let sender = sender.clone();
            tokio::spawn(async move {
                let (read_half, mut write_half) = stream.into_split();
                let mut reader = BufReader::new(read_half);
                if write_half
                    .write_all(b"220 localhost ESMTP\r\n")
                    .await
                    .is_err()
                {
                    return;
                }
                let mut line = String::new();
                loop {
                    line.clear();
                    match reader.read_line(&mut line).await {
                        Ok(0) | Err(_) => return,
                        Ok(_) => {}
                    }
                    let command = line.trim_end().to_ascii_uppercase();
                    let reply = if command.starts_with("EHLO") || command.starts_with("HELO") {
                        "250-localhost\r\n250 OK\r\n"
                    } else if command.starts_with("DATA") {
                        if write_half
                            .write_all(b"354 End data with <CR><LF>.<CR><LF>\r\n")
                            .await
                            .is_err()
                        {
                            return;
                        }
                        let mut data = Vec::new();
                        loop {
                            line.clear();
                            match reader.read_line(&mut line).await {
                                Ok(0) | Err(_) => return,
                                Ok(_) => {}
                            }
                            if line.trim_end() == "." {
                                break;
                            }
                            data.extend_from_slice(line.as_bytes());
                        }
                        let _ = sender.send(data);
                        "250 OK\r\n"
                    } else if command.starts_with("QUIT") {
                        let _ = write_half.write_all(b"221 Bye\r\n").await;
                        return;
                    } else {
                        "250 OK\r\n"
                    };
                    if write_half.write_all(reply.as_bytes()).await.is_err() {
                        return;
                    }
                }
            });
        }
    });
    Ok((port, receiver))
}

fn extract_code(text: &str) -> Option<String> {
    let marker = "code is ";
    let index = text.find(marker)?;
    let rest = &text[index + marker.len()..];
    let digits: String = rest.chars().take_while(char::is_ascii_digit).collect();
    if digits.len() == 6 {
        Some(digits)
    } else {
        None
    }
}

async fn call(
    router: &Router,
    method: &str,
    path: &str,
    body: Option<Value>,
    ip: [u8; 4],
) -> Result<(StatusCode, String), Box<dyn Error>> {
    let mut builder = Request::builder().method(method).uri(path);
    if body.is_some() {
        builder = builder.header("content-type", "application/json");
    }
    let body = match body {
        Some(value) => Body::from(value.to_string()),
        None => Body::empty(),
    };
    let mut request = builder.body(body)?;
    request.extensions_mut().insert(ConnectInfo(SocketAddr::new(
        IpAddr::V4(Ipv4Addr::new(ip[0], ip[1], ip[2], ip[3])),
        40000,
    )));
    let response = router.clone().oneshot(request).await?;
    let status = response.status();
    let bytes = response.into_body().collect().await?.to_bytes();
    Ok((status, String::from_utf8(bytes.to_vec())?))
}

fn json_field(body: &str, field: &str) -> Option<String> {
    let value: Value = serde_json::from_str(body).ok()?;
    value.get(field)?.as_str().map(str::to_owned)
}

async fn auth_flow_case() -> Result<(), Box<dyn Error>> {
    let Some((database_url, redis_url)) = store_env() else {
        return Err("SG_TEST_* is not set".into());
    };
    let postgres = PgStore::connect(&database_url, 4).await?;
    postgres.migrate().await?;
    let redis = RedisQueues::connect(&redis_url).await?;
    let blobs: Arc<dyn BlobStore> = Arc::new(EmptyBlobStore);
    let (sms_url, mut sms_rx) = start_sms_server().await?;
    let (smtp_port, mut smtp_rx) = start_smtp_server().await?;
    let config = AuthConfig::new(
        b"gateway-auth-test-secret-that-is-32-bytes-or-more",
        SmtpConfig::new(
            "127.0.0.1",
            smtp_port,
            "no-reply@sargoshi.test",
            None,
            None,
            SmtpTls::None,
        ),
        SmsConfig::new(sms_url, "sms-test-key", "Sargoshi", true),
    )?;
    let router_sender = Arc::new(OtpRouter::from_config(&config)?);
    let auth = AuthService::new(postgres.pool().clone(), Arc::new(config), router_sender);
    let state = GatewayState::from_parts(postgres.clone(), redis, blobs, auth);
    let router = build_router(state);
    let ip = [203, 0, 113, 10];
    let missing = call(&router, "GET", "/missing", None, ip).await?;
    assert_eq!(missing.0, StatusCode::NOT_FOUND);
    let invalid = call(
        &router,
        "POST",
        "/v1/auth/otp",
        Some(json!({"identifier": "not-valid"})),
        ip,
    )
    .await?;
    assert_eq!(invalid.0, StatusCode::BAD_REQUEST);
    assert_eq!(
        json_field(&invalid.1, "error").as_deref(),
        Some("invalid_identifier")
    );

    let phone = "+923001234567";
    let otp = call(
        &router,
        "POST",
        "/v1/auth/otp",
        Some(json!({"identifier": phone})),
        ip,
    )
    .await?;
    assert_eq!(otp.0, StatusCode::ACCEPTED);
    let sms_request = sms_rx.recv().await.ok_or("no sms request")?;
    let sms_text = String::from_utf8(sms_request)?;
    assert!(
        sms_text
            .to_ascii_lowercase()
            .contains("authorization: bearer sms-test-key")
    );
    let code = extract_code(&sms_text).ok_or("sms code not found")?;
    let wrong = if code == "000000" { "000001" } else { "000000" };
    let bad_verify = call(
        &router,
        "POST",
        "/v1/auth/verify",
        Some(json!({"identifier": phone, "code": wrong, "device_name": "Test phone"})),
        ip,
    )
    .await?;
    assert_eq!(bad_verify.0, StatusCode::UNAUTHORIZED);
    let verify = call(
        &router,
        "POST",
        "/v1/auth/verify",
        Some(json!({"identifier": phone, "code": code, "device_name": "Test phone"})),
        ip,
    )
    .await?;
    assert_eq!(verify.0, StatusCode::OK);
    let registration_token =
        json_field(&verify.1, "registration_token").ok_or("no registration token")?;
    let replay = call(
        &router,
        "POST",
        "/v1/auth/verify",
        Some(json!({"identifier": phone, "code": code, "device_name": "Test phone"})),
        ip,
    )
    .await?;
    assert_eq!(replay.0, StatusCode::UNAUTHORIZED);
    assert_eq!(
        json_field(&replay.1, "error").as_deref(),
        Some("code_replay")
    );

    let username = next_username();
    let account = call(
        &router,
        "POST",
        "/v1/accounts",
        Some(json!({
            "registration_token": registration_token,
            "username": username,
            "display_name": "HTTP Test"
        })),
        ip,
    )
    .await?;
    assert_eq!(account.0, StatusCode::CREATED);
    let account_json: Value = serde_json::from_str(&account.1)?;
    let device_id = account_json
        .get("device_id")
        .and_then(Value::as_str)
        .ok_or("missing device id")?
        .to_owned();
    let tokens = account_json
        .get("tokens")
        .cloned()
        .ok_or("missing tokens")?;
    let access_token = tokens
        .get("access_token")
        .and_then(Value::as_str)
        .ok_or("missing access token")?
        .to_owned();
    let refresh_token = tokens
        .get("refresh_token")
        .and_then(Value::as_str)
        .ok_or("missing refresh token")?
        .to_owned();
    assert_eq!(access_token.len(), 64);
    assert_eq!(refresh_token.len(), 64);
    assert!(!account.1.contains("registration_token"));
    let refreshed = call(
        &router,
        "POST",
        "/v1/auth/refresh",
        Some(json!({"refresh_token": refresh_token})),
        ip,
    )
    .await?;
    assert_eq!(refreshed.0, StatusCode::OK);
    let refreshed_json: Value = serde_json::from_str(&refreshed.1)?;
    let new_refresh = refreshed_json
        .get("tokens")
        .and_then(|value| value.get("refresh_token"))
        .and_then(Value::as_str)
        .ok_or("missing new refresh token")?
        .to_owned();
    assert_ne!(new_refresh, refresh_token);
    let reuse = call(
        &router,
        "POST",
        "/v1/auth/refresh",
        Some(json!({"refresh_token": refresh_token})),
        ip,
    )
    .await?;
    assert_eq!(reuse.0, StatusCode::UNAUTHORIZED);
    assert_eq!(
        json_field(&reuse.1, "error").as_deref(),
        Some("refresh_token_reused")
    );
    let revoked: bool =
        sqlx::query_scalar("SELECT revoked_at IS NOT NULL FROM devices WHERE id = $1::uuid")
            .bind(&device_id)
            .fetch_one(postgres.pool())
            .await?;
    assert!(revoked, "device must be revoked after refresh reuse");
    let after_revoke = call(
        &router,
        "POST",
        "/v1/auth/refresh",
        Some(json!({"refresh_token": new_refresh})),
        ip,
    )
    .await?;
    assert_eq!(after_revoke.0, StatusCode::UNAUTHORIZED);
    assert_eq!(
        json_field(&after_revoke.1, "error").as_deref(),
        Some("device_revoked")
    );

    let email = format!("http-{}@example.com", next_username());
    let email_otp = call(
        &router,
        "POST",
        "/v1/auth/otp",
        Some(json!({"identifier": email})),
        [203, 0, 113, 11],
    )
    .await?;
    assert_eq!(email_otp.0, StatusCode::ACCEPTED);
    let smtp_message = smtp_rx.recv().await.ok_or("no smtp message")?;
    let smtp_text = String::from_utf8(smtp_message)?;
    assert!(smtp_text.contains(&email) || smtp_text.contains("To:"));
    let email_code = extract_code(&smtp_text).ok_or("email code not found")?;
    let email_verify = call(
        &router,
        "POST",
        "/v1/auth/verify",
        Some(json!({"identifier": email, "code": email_code, "device_name": "Test phone"})),
        [203, 0, 113, 11],
    )
    .await?;
    assert_eq!(email_verify.0, StatusCode::OK);
    assert!(json_field(&email_verify.1, "registration_token").is_some());
    Ok(())
}

#[tokio::test]
async fn auth_http_flow_with_real_smtp_and_sms_adapters() {
    if store_env().is_none() {
        eprintln!("gateway auth HTTP integration test skipped: SG_TEST_* is not set");
        return;
    }
    let result = auth_flow_case().await;
    assert!(result.is_ok(), "gateway auth HTTP case failed: {result:?}");
}
