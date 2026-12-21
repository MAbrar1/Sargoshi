//! @summary Tests for SMS HTTP adapter, SMTP configuration and secret redaction (SG:ENG-18).
use std::error::Error;

use sg_auth::{
    AuthConfig, HttpSmsOtpSender, OtpCode, OtpSender, OtpTarget, SmsConfig, SmtpConfig, SmtpTls,
};
use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio::net::TcpListener;
use tokio::sync::oneshot;

fn code(digits: &str) -> Result<OtpCode, Box<dyn Error>> {
    Ok(OtpCode::from_digits(digits)?)
}

async fn serve_once(
    status: &'static str,
    body: &'static str,
) -> Result<(String, oneshot::Receiver<Vec<u8>>), Box<dyn Error>> {
    let listener = TcpListener::bind("127.0.0.1:0").await?;
    let address = listener.local_addr()?;
    let (sender, receiver) = oneshot::channel();
    let status = status.to_owned();
    let body = body.to_owned();
    tokio::spawn(async move {
        if let Ok((mut stream, _)) = listener.accept().await {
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
            let response = format!(
                "HTTP/1.1 {status}\r\ncontent-type: application/json\r\ncontent-length: {}\r\nconnection: close\r\n\r\n{body}",
                body.len()
            );
            let _ = stream.write_all(response.as_bytes()).await;
            let _ = stream.shutdown().await;
        }
    });
    Ok((format!("http://{address}/send"), receiver))
}

#[tokio::test]
async fn http_sms_adapter_posts_json_with_bearer_key_and_code() {
    let result: Result<(), Box<dyn Error>> = async {
        let (url, receiver) = serve_once("204 No Content", "").await?;
        let config = SmsConfig::new(url, "sms-api-key-secret", "Sargoshi", true);
        let sender = HttpSmsOtpSender::new(&config)?;
        let code = code("123456")?;
        sender
            .send_otp(&OtpTarget::Phone("+923001234567".to_owned()), &code)
            .await?;
        let request = receiver.await?;
        let text = String::from_utf8(request)?;
        assert!(
            text.starts_with("POST /send HTTP/1.1"),
            "wrong request line"
        );
        let lowered = text.to_ascii_lowercase();
        assert!(lowered.contains("authorization: bearer sms-api-key-secret"));
        assert!(lowered.contains("content-type: application/json"));
        assert!(text.contains("\"to\":\"+923001234567\""));
        assert!(text.contains("\"from\":\"Sargoshi\""));
        assert!(text.contains("123456"));
        let debug = format!("{sender:?}");
        assert!(!debug.contains("sms-api-key-secret"));
        Ok(())
    }
    .await;
    assert!(result.is_ok(), "sms adapter case failed: {result:?}");
}

#[tokio::test]
async fn http_sms_adapter_rejects_errors_and_wrong_target() {
    let result: Result<(), Box<dyn Error>> = async {
        let (url, receiver) = serve_once("500 Internal Server Error", "{}").await?;
        let config = SmsConfig::new(url, "sms-api-key-secret", "Sargoshi", true);
        let sender = HttpSmsOtpSender::new(&config)?;
        let code = code("654321")?;
        let failed = sender
            .send_otp(&OtpTarget::Phone("+923001234567".to_owned()), &code)
            .await;
        assert!(matches!(failed, Err(sg_auth::AuthError::DeliveryFailed)));
        let _ = receiver.await?;
        let wrong = sender
            .send_otp(&OtpTarget::Email("a@example.com".to_owned()), &code)
            .await;
        assert!(matches!(wrong, Err(sg_auth::AuthError::InvalidIdentifier)));
        let insecure = SmsConfig::new("http://127.0.0.1:1/send", "key", "Sargoshi", false);
        assert!(HttpSmsOtpSender::new(&insecure).is_err());
        Ok(())
    }
    .await;
    assert!(result.is_ok(), "sms error case failed: {result:?}");
}

#[test]
fn code_validation_and_config_redaction() {
    assert!(OtpCode::from_digits("123456").is_ok());
    assert!(OtpCode::from_digits("12345").is_err());
    assert!(OtpCode::from_digits("12345a").is_err());
    let smtp = SmtpConfig::new(
        "smtp.example.com",
        587,
        "no-reply@sargoshi.example",
        Some("smtp-user".to_owned()),
        Some("smtp-password-secret".to_owned().into()),
        SmtpTls::StartTls,
    );
    let sms = SmsConfig::new(
        "https://sms.example.invalid/send",
        "sms-api-key-secret",
        "Sargoshi",
        false,
    );
    let config = AuthConfig::new(
        b"hmac-secret-that-must-never-appear-in-debug-output",
        smtp.clone(),
        sms.clone(),
    );
    assert!(config.is_ok());
    if let Ok(config) = config {
        let rendered = format!("{config:?}");
        assert!(rendered.contains("redacted"));
        for secret in [
            "hmac-secret-that-must-never-appear",
            "smtp-password-secret",
            "sms-api-key-secret",
            "smtp-user",
        ] {
            assert!(!rendered.contains(secret), "debug output leaked {secret}");
        }
        let smtp_debug = format!("{smtp:?}");
        assert!(!smtp_debug.contains("smtp-password-secret"));
        assert!(!smtp_debug.contains("smtp-user"));
        let sms_debug = format!("{sms:?}");
        assert!(!sms_debug.contains("sms-api-key-secret"));
    }
    assert!(AuthConfig::new(b"short", smtp.clone(), sms.clone()).is_err());
    let invalid_smtp =
        SmtpConfig::new("127.0.0.1", 25, "not-an-address", None, None, SmtpTls::None);
    assert!(sg_auth::SmtpOtpSender::new(&invalid_smtp).is_err());
}
