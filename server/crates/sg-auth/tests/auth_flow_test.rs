//! @summary Integration tests for OTP codes, accounts, token rotation and limits against real PostgreSQL (SG:ENG-18).
use std::error::Error;
use std::future::Future;
use std::net::{IpAddr, Ipv4Addr};
use std::pin::Pin;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Arc, Mutex};
use std::time::{SystemTime, UNIX_EPOCH};

use sg_auth::{
    ACCESS_TOKEN_TTL_SECONDS, AuthConfig, AuthError, AuthService, OTP_IDENTIFIER_HOURLY_LIMIT,
    OTP_IP_HOURLY_LIMIT, OTP_MAX_ATTEMPTS, OtpCode, OtpSender, OtpTarget,
    REFRESH_TOKEN_TTL_SECONDS, REGISTRATION_TOKEN_TTL_SECONDS, SmsConfig, SmtpConfig,
};
use sg_store::PgStore;

static COUNTER: AtomicU64 = AtomicU64::new(0);
static DB_LOCK: tokio::sync::Mutex<()> = tokio::sync::Mutex::const_new(());

#[derive(Default)]
struct RecordingSender {
    sent: Mutex<Vec<(OtpTarget, String)>>,
}

impl RecordingSender {
    fn count(&self) -> usize {
        self.sent
            .lock()
            .map(|items| items.len())
            .unwrap_or_default()
    }

    fn code_at(&self, index: usize) -> Option<String> {
        self.sent
            .lock()
            .ok()
            .and_then(|items| items.get(index).map(|(_, code)| code.clone()))
    }
}

impl OtpSender for RecordingSender {
    fn send_otp<'a>(
        &'a self,
        target: &'a OtpTarget,
        code: &'a OtpCode,
    ) -> Pin<Box<dyn Future<Output = Result<(), AuthError>> + Send + 'a>> {
        Box::pin(async move {
            self.sent
                .lock()
                .map_err(|_| AuthError::DeliveryFailed)?
                .push((target.clone(), code.expose().to_owned()));
            Ok(())
        })
    }
}

fn database_url() -> Option<String> {
    std::env::var("SG_TEST_DATABASE_URL")
        .ok()
        .filter(|value| !value.trim().is_empty())
}

fn next_id() -> String {
    let count = COUNTER.fetch_add(1, Ordering::SeqCst);
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|duration| duration.as_nanos())
        .unwrap_or_default();
    format!("{}{}{}", std::process::id(), nanos, count)
}

fn unique_email() -> String {
    format!("auth-{}@example.com", next_id())
}

fn unique_username() -> String {
    format!("u{}", next_id())
}

fn unique_ip() -> IpAddr {
    let mut bytes = [0_u8; 3];
    let _ = getrandom::fill(&mut bytes);
    IpAddr::V4(Ipv4Addr::new(
        198,
        18,
        bytes[0],
        bytes[1].wrapping_add(bytes[2]),
    ))
}

fn wrong_code(code: &str) -> String {
    if code == "000000" {
        "000001".to_owned()
    } else {
        "000000".to_owned()
    }
}

fn config() -> Result<AuthConfig, AuthError> {
    AuthConfig::new(
        b"test-auth-hmac-secret-that-is-at-least-32-bytes",
        SmtpConfig::new(
            "127.0.0.1",
            1025,
            "no-reply@sargoshi.test",
            None,
            None,
            sg_auth::SmtpTls::None,
        ),
        SmsConfig::new(
            "https://sms.example.invalid/send",
            "sms-key",
            "Sargoshi",
            false,
        ),
    )
}

async fn setup() -> Result<(AuthService, Arc<RecordingSender>, PgStore), Box<dyn Error>> {
    let Some(url) = database_url() else {
        return Err("SG_TEST_DATABASE_URL is not set".into());
    };
    let store = PgStore::connect(&url, 4).await?;
    store.migrate().await?;
    let sender = Arc::new(RecordingSender::default());
    let service = AuthService::new(store.pool().clone(), Arc::new(config()?), sender.clone());
    Ok((service, sender, store))
}

async fn register_account(
    service: &AuthService,
    sender: &RecordingSender,
    ip: IpAddr,
    username: &str,
) -> Result<sg_auth::AccountSession, Box<dyn Error>> {
    let email = unique_email();
    service.request_otp(&email, ip).await?;
    let index = sender.count().saturating_sub(1);
    let Some(code) = sender.code_at(index) else {
        return Err("no captured code".into());
    };
    let verified = service.verify_otp(&email, &code, "Test phone", ip).await?;
    let session = service
        .create_account(&verified.registration_token, username, "Test User", ip)
        .await?;
    Ok(session)
}

async fn full_flow_case() -> Result<(), Box<dyn Error>> {
    let (service, sender, _store) = setup().await?;
    let ip = unique_ip();
    let email = unique_email();
    service.request_otp(&email, ip).await?;
    assert_eq!(sender.count(), 1, "one code must be delivered");
    let Some(code) = sender.code_at(0) else {
        return Err("missing code".into());
    };
    assert_eq!(code.len(), 6);
    assert!(code.bytes().all(|byte| byte.is_ascii_digit()));
    assert!(matches!(
        service
            .verify_otp(&email, &wrong_code(&code), "Test phone", ip)
            .await,
        Err(AuthError::InvalidCode)
    ));
    let verified = service.verify_otp(&email, &code, "Test phone", ip).await?;
    assert_eq!(verified.registration_token.len(), 64);
    assert!(!verified.registration_token.contains(&code));
    let now = SystemTime::now().duration_since(UNIX_EPOCH)?.as_secs() as i64;
    let delta = verified.expires_at - now;
    assert!(
        delta > REGISTRATION_TOKEN_TTL_SECONDS - 10 && delta <= REGISTRATION_TOKEN_TTL_SECONDS + 2,
        "registration token TTL must be about {REGISTRATION_TOKEN_TTL_SECONDS}s, got {delta}"
    );
    assert!(matches!(
        service.verify_otp(&email, &code, "Test phone", ip).await,
        Err(AuthError::CodeReplay)
    ));

    let username = unique_username();
    let account = service
        .create_account(&verified.registration_token, &username, "Test User", ip)
        .await?;
    assert!(!account.account_id.is_empty());
    assert!(!account.device_id.is_empty());
    assert_eq!(account.tokens.access_token.len(), 64);
    assert_eq!(account.tokens.refresh_token.len(), 64);
    let access_ttl = account.tokens.access_expires_at - now;
    assert!(
        access_ttl > ACCESS_TOKEN_TTL_SECONDS - 10 && access_ttl <= ACCESS_TOKEN_TTL_SECONDS + 2,
        "access token TTL must be about {ACCESS_TOKEN_TTL_SECONDS}s"
    );
    let refresh_ttl = account.tokens.refresh_expires_at - now;
    assert!(
        refresh_ttl > REFRESH_TOKEN_TTL_SECONDS - 10
            && refresh_ttl <= REFRESH_TOKEN_TTL_SECONDS + 2,
        "refresh token TTL must be about {REFRESH_TOKEN_TTL_SECONDS}s"
    );
    let session = service
        .authenticate_access(&account.tokens.access_token)
        .await?;
    assert_eq!(session.account_id, account.account_id);
    assert_eq!(session.device_id, account.device_id);
    assert!(matches!(
        service
            .create_account(
                &verified.registration_token,
                &unique_username(),
                "Again",
                ip
            )
            .await,
        Err(AuthError::InvalidRegistrationToken)
    ));

    let refreshed = service
        .refresh_tokens(&account.tokens.refresh_token, ip)
        .await?;
    assert_ne!(refreshed.tokens.access_token, account.tokens.access_token);
    assert_ne!(refreshed.tokens.refresh_token, account.tokens.refresh_token);
    assert_eq!(
        service
            .authenticate_access(&refreshed.tokens.access_token)
            .await?
            .device_id,
        account.device_id
    );
    assert!(matches!(
        service
            .refresh_tokens(&account.tokens.refresh_token, ip)
            .await,
        Err(AuthError::RefreshTokenReused)
    ));
    assert!(matches!(
        service
            .authenticate_access(&refreshed.tokens.access_token)
            .await,
        Err(AuthError::DeviceRevoked)
    ));
    assert!(matches!(
        service
            .refresh_tokens(&refreshed.tokens.refresh_token, ip)
            .await,
        Err(AuthError::DeviceRevoked)
    ));
    Ok(())
}

async fn limits_case() -> Result<(), Box<dyn Error>> {
    let (service, sender, _store) = setup().await?;
    let ip = unique_ip();
    let email = unique_email();
    for _ in 0..OTP_IDENTIFIER_HOURLY_LIMIT {
        service.request_otp(&email, ip).await?;
    }
    assert!(matches!(
        service.request_otp(&email, ip).await,
        Err(AuthError::RateLimited)
    ));
    assert_eq!(
        sender.count(),
        usize::try_from(OTP_IDENTIFIER_HOURLY_LIMIT)?,
        "the sixth identifier request must not deliver a code"
    );

    let other_ip = unique_ip();
    for _ in 0..OTP_IP_HOURLY_LIMIT {
        service.request_otp(&unique_email(), other_ip).await?;
    }
    assert!(matches!(
        service.request_otp(&unique_email(), other_ip).await,
        Err(AuthError::RateLimited)
    ));
    Ok(())
}

async fn attempts_and_expiry_case() -> Result<(), Box<dyn Error>> {
    let (service, sender, store) = setup().await?;
    let ip = unique_ip();
    let email = unique_email();
    service.request_otp(&email, ip).await?;
    let Some(code) = sender.code_at(0) else {
        return Err("missing code".into());
    };
    for attempt in 1..=OTP_MAX_ATTEMPTS {
        let expected_last = attempt == OTP_MAX_ATTEMPTS;
        let result = service
            .verify_otp(&email, &wrong_code(&code), "Test phone", ip)
            .await;
        if expected_last {
            assert!(matches!(result, Err(AuthError::TooManyAttempts)));
        } else {
            assert!(matches!(result, Err(AuthError::InvalidCode)));
        }
    }
    assert!(matches!(
        service.verify_otp(&email, &code, "Test phone", ip).await,
        Err(AuthError::TooManyAttempts)
    ));

    let expiring_email = unique_email();
    service.request_otp(&expiring_email, unique_ip()).await?;
    let Some(expiring_code) = sender.code_at(1) else {
        return Err("missing expiry code".into());
    };
    let challenge_id: String =
        sqlx::query_scalar("SELECT id::text FROM otp_challenges ORDER BY created_at DESC LIMIT 1")
            .fetch_one(store.pool())
            .await?;
    sqlx::query(
        "UPDATE otp_challenges SET expires_at = now() - interval '1 second' WHERE id = $1::uuid",
    )
    .bind(&challenge_id)
    .execute(store.pool())
    .await?;
    assert!(matches!(
        service
            .verify_otp(&expiring_email, &expiring_code, "Test phone", unique_ip())
            .await,
        Err(AuthError::CodeExpired)
    ));
    Ok(())
}

async fn validation_and_duplicate_case() -> Result<(), Box<dyn Error>> {
    let (service, sender, _store) = setup().await?;
    let ip = unique_ip();
    for invalid in [
        "",
        "plain",
        "a@b",
        "@example.com",
        "a b@example.com",
        "+123",
        "123456789",
    ] {
        assert!(
            matches!(
                service.request_otp(invalid, ip).await,
                Err(AuthError::InvalidIdentifier)
            ),
            "identifier {invalid:?} must be rejected"
        );
    }
    let email = unique_email();
    assert!(matches!(
        service.verify_otp(&email, "12345", "Test phone", ip).await,
        Err(AuthError::InvalidCode)
    ));
    assert!(matches!(
        service.verify_otp(&email, "abcdef", "Test phone", ip).await,
        Err(AuthError::InvalidCode)
    ));
    assert!(matches!(
        service
            .create_account("not-a-token", "validname", "Test User", ip)
            .await,
        Err(AuthError::InvalidRegistrationToken)
    ));

    let first = register_account(&service, &sender, ip, &unique_username()).await?;
    assert!(!first.tokens.access_token.is_empty());
    let username = unique_username();
    let _created = register_account(&service, &sender, unique_ip(), &username).await?;
    let email = unique_email();
    service.request_otp(&email, unique_ip()).await?;
    let index = sender.count().saturating_sub(1);
    let Some(code) = sender.code_at(index) else {
        return Err("missing code".into());
    };
    let verified = service
        .verify_otp(&email, &code, "Test phone", unique_ip())
        .await?;
    assert!(matches!(
        service
            .create_account(
                &verified.registration_token,
                &username,
                "Second",
                unique_ip()
            )
            .await,
        Err(AuthError::UsernameTaken)
    ));
    assert!(matches!(
        service
            .create_account(&verified.registration_token, "Upper", "Third", unique_ip())
            .await,
        Err(AuthError::InvalidUsername)
    ));
    assert!(matches!(
        service
            .create_account(&verified.registration_token, "ab", "Third", unique_ip())
            .await,
        Err(AuthError::InvalidUsername)
    ));
    let email = unique_email();
    service.request_otp(&email, unique_ip()).await?;
    assert!(matches!(
        service.verify_otp(&email, "123456", " ", unique_ip()).await,
        Err(AuthError::InvalidDeviceName)
    ));
    Ok(())
}

#[tokio::test]
async fn codes_accounts_tokens_replay_and_refresh_reuse() {
    let _guard = DB_LOCK.lock().await;
    if database_url().is_none() {
        eprintln!("auth flow integration test skipped: SG_TEST_DATABASE_URL is not set");
        return;
    }
    let result = full_flow_case().await;
    assert!(result.is_ok(), "auth flow case failed: {result:?}");
}

#[tokio::test]
async fn otp_rate_limits_are_enforced() {
    let _guard = DB_LOCK.lock().await;
    if database_url().is_none() {
        eprintln!("auth limits integration test skipped: SG_TEST_DATABASE_URL is not set");
        return;
    }
    let result = limits_case().await;
    assert!(result.is_ok(), "auth limits case failed: {result:?}");
}

#[tokio::test]
async fn otp_attempts_and_expiry_are_enforced() {
    let _guard = DB_LOCK.lock().await;
    if database_url().is_none() {
        eprintln!("auth attempts integration test skipped: SG_TEST_DATABASE_URL is not set");
        return;
    }
    let result = attempts_and_expiry_case().await;
    assert!(result.is_ok(), "auth attempts case failed: {result:?}");
}

#[tokio::test]
async fn auth_input_validation_and_username_uniqueness() {
    let _guard = DB_LOCK.lock().await;
    if database_url().is_none() {
        eprintln!("auth validation integration test skipped: SG_TEST_DATABASE_URL is not set");
        return;
    }
    let result = validation_and_duplicate_case().await;
    assert!(result.is_ok(), "auth validation case failed: {result:?}");
}
