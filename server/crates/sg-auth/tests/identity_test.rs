//! @summary Integration tests for username policy, blinded key lookup, prekey consumption and registration lock against real PostgreSQL (SG:ENG-19).
use std::error::Error;
use std::future::Future;
use std::net::{IpAddr, Ipv4Addr};
use std::pin::Pin;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Arc, Mutex};
use std::time::{SystemTime, UNIX_EPOCH};

use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use sg_auth::identity::{
    IdentityKeyJson, KeyBundleUpload, OneTimePreKeyJson, PqPreKeyJson, SignedPreKeyJson,
};
use sg_auth::{
    AuthConfig, AuthError, AuthService, OtpCode, OtpSender, OtpTarget, SmsConfig, SmtpConfig,
    USERNAME_LOOKUP_PER_MINUTE, validate_username,
};
use sg_store::PgStore;

static COUNTER: AtomicU64 = AtomicU64::new(0);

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
    format!("id-{}@example.com", next_id())
}

fn unique_username() -> String {
    format!("u{}", next_id())
}

fn unique_ip() -> IpAddr {
    let mut bytes = [0_u8; 3];
    let _ = getrandom::fill(&mut bytes);
    IpAddr::V4(Ipv4Addr::new(
        198,
        51,
        bytes[0],
        bytes[1].wrapping_add(bytes[2]),
    ))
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
    let store = PgStore::connect(&url, 6).await?;
    store.migrate().await?;
    let sender = Arc::new(RecordingSender::default());
    let service = AuthService::new(store.pool().clone(), Arc::new(config()?), sender.clone());
    Ok((service, sender, store))
}

fn b64(bytes: &[u8]) -> String {
    STANDARD.encode(bytes)
}

fn upload_bundle(opk_count: u32) -> KeyBundleUpload {
    KeyBundleUpload {
        identity: IdentityKeyJson {
            signing_pub: b64(&[1_u8; 32]),
            dh_pub: b64(&[2_u8; 32]),
            dh_sig: b64(&[3_u8; 64]),
        },
        signed_prekey: SignedPreKeyJson {
            id: 7,
            public_key: b64(&[4_u8; 32]),
            created_at: 1_700_000_000,
            signature: b64(&[5_u8; 64]),
        },
        pq_prekey: PqPreKeyJson {
            id: 9,
            ek: b64(&[6_u8; 1184]),
            signature: b64(&[7_u8; 64]),
            last_resort: false,
        },
        one_time_prekeys: (1..=opk_count)
            .map(|id| OneTimePreKeyJson {
                id,
                public_key: b64(&[(id % 250) as u8 + 1; 32]),
            })
            .collect(),
    }
}

async fn register_account(
    service: &AuthService,
    sender: &RecordingSender,
    ip: IpAddr,
    username: &str,
) -> Result<(String, sg_auth::AccountSession), Box<dyn Error>> {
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
    Ok((email, session))
}

async fn request_code(
    service: &AuthService,
    sender: &RecordingSender,
    identifier: &str,
    ip: IpAddr,
) -> Result<String, Box<dyn Error>> {
    service.request_otp(identifier, ip).await?;
    let index = sender.count().saturating_sub(1);
    sender
        .code_at(index)
        .ok_or_else(|| "no captured code".into())
}

async fn username_and_keys_case() -> Result<(), Box<dyn Error>> {
    assert_eq!(validate_username("alice_01")?, "alice_01");
    for invalid in ["ab", "Alice", "1alice", "bad-name", "a b", ""] {
        assert!(
            matches!(validate_username(invalid), Err(AuthError::InvalidUsername)),
            "username {invalid:?} must be invalid"
        );
    }
    for reserved in ["admin", "support", "sargoshi", "sargoshi_bot"] {
        assert!(
            matches!(
                validate_username(reserved),
                Err(AuthError::UsernameReserved)
            ),
            "username {reserved:?} must be reserved"
        );
    }
    let (service, sender, store) = setup().await?;
    let ip = unique_ip();
    let (_, target) = register_account(&service, &sender, ip, &unique_username()).await?;
    let target_session = service
        .authenticate_access(&target.tokens.access_token)
        .await?;
    assert_eq!(target.lookup_handle.len(), 64);
    assert!(!target.lookup_handle.contains(&target.account_id));

    let uploaded = service
        .upload_keys(&target_session, &target.device_id, &upload_bundle(2))
        .await?;
    assert_eq!(uploaded.one_time_prekeys, 2);
    assert_eq!(
        service.key_count(&target_session).await?.one_time_prekeys,
        2
    );
    assert!(matches!(
        service
            .upload_keys(
                &target_session,
                "00000000-0000-0000-0000-000000000000",
                &upload_bundle(1)
            )
            .await,
        Err(AuthError::DeviceForbidden)
    ));
    let mut bad = upload_bundle(1);
    bad.pq_prekey.ek = b64(&[6_u8; 10]);
    assert!(matches!(
        service
            .upload_keys(&target_session, &target.device_id, &bad)
            .await,
        Err(AuthError::InvalidKeyBundle)
    ));
    let mut too_many = upload_bundle(101);
    too_many.one_time_prekeys = (1..=101)
        .map(|id| OneTimePreKeyJson {
            id,
            public_key: b64(&[1_u8; 32]),
        })
        .collect();
    assert!(matches!(
        service
            .upload_keys(&target_session, &target.device_id, &too_many)
            .await,
        Err(AuthError::InvalidKeyBundle)
    ));

    let target_username =
        sqlx::query_scalar::<_, String>("SELECT username::text FROM accounts WHERE id = $1::uuid")
            .bind(&target.account_id)
            .fetch_one(store.pool())
            .await?;
    let (_, caller) = register_account(&service, &sender, unique_ip(), &unique_username()).await?;
    let caller_session = service
        .authenticate_access(&caller.tokens.access_token)
        .await?;
    let first = service
        .fetch_bundles_by_username(&caller_session, &target_username)
        .await?;
    assert_eq!(first.len(), 1);
    assert_eq!(first[0].device_id, target.device_id);
    assert_eq!(
        first[0]
            .bundle
            .one_time_prekey
            .as_ref()
            .map(|prekey| prekey.id),
        Some(1)
    );
    assert_eq!(
        service.key_count(&target_session).await?.one_time_prekeys,
        1
    );

    let second = service
        .fetch_bundles_by_handle(&caller_session, &target.lookup_handle)
        .await?;
    assert_eq!(
        second[0]
            .bundle
            .one_time_prekey
            .as_ref()
            .map(|prekey| prekey.id),
        Some(2)
    );
    assert_eq!(
        service.key_count(&target_session).await?.one_time_prekeys,
        0
    );
    let third = service
        .fetch_bundles_by_handle(&caller_session, &target.lookup_handle)
        .await?;
    assert!(third[0].bundle.one_time_prekey.is_none());

    // Uniform not-found errors for unknown, reserved and malformed lookups.
    for username in ["nobody_here_12345", "admin", "NoUpper"] {
        assert!(
            matches!(
                service
                    .fetch_bundles_by_username(&caller_session, username)
                    .await,
                Err(AuthError::KeyNotFound)
            ),
            "lookup {username:?} must hide existence uniformly"
        );
    }
    assert!(matches!(
        service
            .fetch_bundles_by_handle(&caller_session, "not-a-real-handle")
            .await,
        Err(AuthError::KeyNotFound)
    ));

    // Enumeration limit: exactly 30 lookups per account per minute.
    let (_, limited) = register_account(&service, &sender, unique_ip(), &unique_username()).await?;
    let limited_session = service
        .authenticate_access(&limited.tokens.access_token)
        .await?;
    for attempt in 0..USERNAME_LOOKUP_PER_MINUTE {
        assert!(
            matches!(
                service
                    .fetch_bundles_by_username(&limited_session, "missing_user_name")
                    .await,
                Err(AuthError::KeyNotFound)
            ),
            "lookup {attempt} inside the limit must be a uniform not-found"
        );
    }
    assert!(matches!(
        service
            .fetch_bundles_by_username(&limited_session, "missing_user_name")
            .await,
        Err(AuthError::RateLimited)
    ));
    assert!(matches!(
        service
            .fetch_bundles_by_handle(&limited_session, &target.lookup_handle)
            .await,
        Err(AuthError::RateLimited)
    ));
    // The lookup limit is per account, not global.
    assert!(
        service
            .fetch_bundles_by_handle(&caller_session, &target.lookup_handle)
            .await
            .is_ok()
    );

    // Re-upload replaces keys and restores the one-time prekey count.
    let replaced = service
        .upload_keys(&target_session, &target.device_id, &upload_bundle(3))
        .await?;
    assert_eq!(replaced.one_time_prekeys, 3);
    assert_eq!(
        service.key_count(&target_session).await?.one_time_prekeys,
        3
    );
    Ok(())
}

async fn registration_lock_case() -> Result<(), Box<dyn Error>> {
    let (service, sender, store) = setup().await?;
    let ip = unique_ip();
    let (email, account) = register_account(&service, &sender, ip, &unique_username()).await?;
    let session = service
        .authenticate_access(&account.tokens.access_token)
        .await?;
    assert!(matches!(
        service.set_registration_lock(&session, "12345", None).await,
        Err(AuthError::InvalidRegistrationLockPinShape)
    ));
    service
        .set_registration_lock(&session, "123456", None)
        .await?;
    let (salt, hash): (Option<Vec<u8>>, Option<Vec<u8>>) = sqlx::query_as(
        "SELECT registration_lock_salt, registration_lock_hash \
         FROM accounts WHERE id = $1::uuid",
    )
    .bind(&account.account_id)
    .fetch_one(store.pool())
    .await?;
    let (Some(salt), Some(hash)) = (salt, hash) else {
        return Err("registration lock columns must be populated".into());
    };
    assert_eq!(salt.len(), 16);
    assert_eq!(hash.len(), 32);
    assert_ne!(hash.as_slice(), b"123456");

    let code = request_code(&service, &sender, &email, ip).await?;
    assert!(matches!(
        service
            .verify_otp_with_lock(&email, &code, "Second phone", None, ip)
            .await,
        Err(AuthError::RegistrationLockRequired)
    ));
    assert!(matches!(
        service
            .verify_otp_with_lock(&email, &code, "Second phone", Some("654321"), ip)
            .await,
        Err(AuthError::InvalidRegistrationLockPin)
    ));
    let unlocked = service
        .verify_otp_with_lock(&email, &code, "Second phone", Some("123456"), ip)
        .await?;
    assert!(matches!(
        service
            .create_account(
                &unlocked.registration_token,
                &unique_username(),
                "Second",
                ip
            )
            .await,
        Err(AuthError::IdentifierTaken)
    ));

    // Changing and removing the lock requires the current PIN and is rate-limited per account.
    assert!(matches!(
        service
            .set_registration_lock(&session, "222222", Some("000000"))
            .await,
        Err(AuthError::InvalidRegistrationLockPin)
    ));
    service
        .set_registration_lock(&session, "222222", Some("123456"))
        .await?;
    let code = request_code(&service, &sender, &email, ip).await?;
    assert!(matches!(
        service.verify_otp(&email, &code, "Third phone", ip).await,
        Err(AuthError::RegistrationLockRequired)
    ));
    assert!(matches!(
        service
            .verify_otp_with_lock(&email, &code, "Third phone", Some("123456"), ip)
            .await,
        Err(AuthError::InvalidRegistrationLockPin)
    ));
    let verified = service
        .verify_otp_with_lock(&email, &code, "Third phone", Some("222222"), ip)
        .await?;
    assert!(matches!(
        service
            .create_account(
                &verified.registration_token,
                &unique_username(),
                "Third",
                ip
            )
            .await,
        Err(AuthError::IdentifierTaken)
    ));
    assert!(matches!(
        service.remove_registration_lock(&session, "123456").await,
        Err(AuthError::InvalidRegistrationLockPin)
    ));
    service.remove_registration_lock(&session, "222222").await?;
    assert!(matches!(
        service.remove_registration_lock(&session, "222222").await,
        Err(AuthError::RegistrationLockNotSet)
    ));
    let (salt_after, hash_after): (Option<Vec<u8>>, Option<Vec<u8>>) = sqlx::query_as(
        "SELECT registration_lock_salt, registration_lock_hash \
         FROM accounts WHERE id = $1::uuid",
    )
    .bind(&account.account_id)
    .fetch_one(store.pool())
    .await?;
    assert!(salt_after.is_none() && hash_after.is_none());
    Ok(())
}

#[tokio::test]
async fn username_policy_lookup_limits_and_prekey_consumption() {
    if database_url().is_none() {
        eprintln!("identity username integration test skipped: SG_TEST_DATABASE_URL is not set");
        return;
    }
    let result = username_and_keys_case().await;
    assert!(result.is_ok(), "identity username case failed: {result:?}");
}

#[tokio::test]
async fn registration_lock_blocks_reregistration_and_checks_pin() {
    if database_url().is_none() {
        eprintln!("identity lock integration test skipped: SG_TEST_DATABASE_URL is not set");
        return;
    }
    let result = registration_lock_case().await;
    assert!(result.is_ok(), "registration lock case failed: {result:?}");
}
