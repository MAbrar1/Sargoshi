//! @summary Ignored release-mode p95 benchmark for auth write endpoints over real PostgreSQL/Redis and local SMTP/SMS capture servers (SG:ENG-18, SG:ENG-19).
use std::error::Error;
use std::future::Future;
use std::net::{IpAddr, Ipv6Addr, SocketAddr};
use std::pin::Pin;
use std::sync::Arc;
use std::time::{Instant, SystemTime, UNIX_EPOCH};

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

async fn post(
    router: &Router,
    path: &str,
    body: Value,
    ip: IpAddr,
) -> Result<(StatusCode, Value), Box<dyn Error>> {
    let request = Request::builder()
        .method("POST")
        .uri(path)
        .header("content-type", "application/json")
        .body(Body::from(body.to_string()))?;
    let mut request = request;
    request
        .extensions_mut()
        .insert(ConnectInfo(SocketAddr::new(ip, 40000)));
    let response = router.clone().oneshot(request).await?;
    let status = response.status();
    let bytes = response.into_body().collect().await?.to_bytes();
    let value: Value = serde_json::from_slice(&bytes)?;
    Ok((status, value))
}

fn p95(timings: &mut [u64]) -> u64 {
    timings.sort_unstable();
    let index = (timings.len() * 95).div_ceil(100).saturating_sub(1);
    timings.get(index).copied().unwrap_or(0)
}

#[tokio::test]
#[ignore = "run explicitly with SG_TEST_DATABASE_URL and SG_TEST_REDIS_URL set: cargo test --release -p sg-gateway --test auth_bench_test -- --ignored --nocapture"]
async fn auth_write_endpoints_p95_benchmark() {
    let result: Result<(), Box<dyn Error>> = async {
        let Some(database_url) = std::env::var("SG_TEST_DATABASE_URL")
            .ok()
            .filter(|v| !v.trim().is_empty())
        else {
            eprintln!("auth write benchmark skipped: SG_TEST_DATABASE_URL is not set");
            return Ok(());
        };
        let Some(redis_url) = std::env::var("SG_TEST_REDIS_URL")
            .ok()
            .filter(|v| !v.trim().is_empty())
        else {
            eprintln!("auth write benchmark skipped: SG_TEST_REDIS_URL is not set");
            return Ok(());
        };
        let postgres = PgStore::connect(&database_url, 4).await?;
        postgres.migrate().await?;
        let redis = RedisQueues::connect(&redis_url).await?;
        let blobs: Arc<dyn BlobStore> = Arc::new(EmptyBlobStore);
        let (sms_url, mut sms_rx) = start_sms_server().await?;
        let (smtp_port, _smtp_rx) = start_smtp_server().await?;
        let config = AuthConfig::new(
            b"gateway-auth-bench-secret-that-is-32-bytes-or-more",
            SmtpConfig::new(
                "127.0.0.1",
                smtp_port,
                "no-reply@sargoshi.test",
                None,
                None,
                SmtpTls::None,
            ),
            SmsConfig::new(sms_url, "sms-bench-key", "Sargoshi", true),
        )?;
        let sender = Arc::new(OtpRouter::from_config(&config)?);
        let auth = AuthService::new(postgres.pool().clone(), Arc::new(config), sender);
        let state = GatewayState::from_parts(postgres.clone(), redis, blobs, auth);
        let router = build_router(state);
        let seed = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .map(|duration| duration.as_nanos())
            .unwrap_or_default();
        let seed_low = seed % 900_000_000;
        let mut otp_timings = Vec::new();
        let mut verify_timings = Vec::new();
        let mut account_timings = Vec::new();
        let mut refresh_timings = Vec::new();
        let iterations: u128 = 60;
        for index in 0..iterations {
            let value = seed_low + index;
            let phone = format!("+923{:09}", value % 1_000_000_000);
            let ip = IpAddr::V6(Ipv6Addr::new(
                0xfd00,
                u16::try_from(value >> 64).unwrap_or(0),
                u16::try_from((value >> 48) & 0xffff).unwrap_or(0),
                u16::try_from((value >> 32) & 0xffff).unwrap_or(0),
                u16::try_from((value >> 16) & 0xffff).unwrap_or(0),
                u16::try_from(value & 0xffff).unwrap_or(0),
                u16::try_from(index).unwrap_or(0),
                1,
            ));
            let started = Instant::now();
            let (status, _) = post(
                &router,
                "/v1/auth/otp",
                json!({"identifier": phone.as_str()}),
                ip,
            )
            .await?;
            otp_timings.push(started.elapsed().as_micros() as u64);
            assert_eq!(status, StatusCode::ACCEPTED, "OTP request {index} failed");
            let sms = sms_rx.recv().await.ok_or("no SMS request captured")?;
            let code = extract_code(&String::from_utf8(sms)?).ok_or("code missing from SMS")?;
            let started = Instant::now();
            let (status, verify) = post(
                &router,
                "/v1/auth/verify",
                json!({"identifier": phone.as_str(), "code": code, "device_name": "Bench phone"}),
                ip,
            )
            .await?;
            verify_timings.push(started.elapsed().as_micros() as u64);
            assert_eq!(status, StatusCode::OK, "OTP verify {index} failed");
            let registration_token = verify
                .get("registration_token")
                .and_then(Value::as_str)
                .ok_or("registration token missing")?
                .to_owned();
            let username = format!("u{}{}", seed % 1_000_000_000, index);
            let started = Instant::now();
            let (status, account) = post(
                &router,
                "/v1/accounts",
                json!({
                    "registration_token": registration_token,
                    "username": username,
                    "display_name": "Bench User"
                }),
                ip,
            )
            .await?;
            account_timings.push(started.elapsed().as_micros() as u64);
            assert_eq!(status, StatusCode::CREATED, "account create {index} failed");
            let refresh_token = account
                .get("tokens")
                .and_then(|tokens| tokens.get("refresh_token"))
                .and_then(Value::as_str)
                .ok_or("refresh token missing")?
                .to_owned();
            let started = Instant::now();
            let (status, refreshed) = post(
                &router,
                "/v1/auth/refresh",
                json!({"refresh_token": refresh_token}),
                ip,
            )
            .await?;
            refresh_timings.push(started.elapsed().as_micros() as u64);
            assert_eq!(status, StatusCode::OK, "refresh {index} failed");
            assert!(refreshed.get("tokens").is_some());
        }
        let otp_p95 = p95(&mut otp_timings);
        let verify_p95 = p95(&mut verify_timings);
        let account_p95 = p95(&mut account_timings);
        let refresh_p95 = p95(&mut refresh_timings);
        println!("auth_otp_request_p95_us={otp_p95}");
        println!("auth_verify_p95_us={verify_p95}");
        println!("auth_account_create_p95_us={account_p95}");
        println!("auth_refresh_p95_us={refresh_p95}");
        for (name, result) in [
            ("otp_request", otp_p95),
            ("verify", verify_p95),
            ("account_create", account_p95),
            ("refresh", refresh_p95),
        ] {
            assert!(
                result <= 250_000,
                "auth {name} p95 {result} us exceeds the 250 ms write-endpoint budget"
            );
        }
        Ok(())
    }
    .await;
    assert!(result.is_ok(), "auth write benchmark failed: {result:?}");
}
