//! @summary Authentication service for one-time codes, accounts, device tokens, usernames, key bundles and registration lock (SG:ENG-18, SG:ENG-19).
#![forbid(unsafe_code)]

pub mod config;
pub mod crypto;
pub mod error;
pub mod identity;
pub mod sender;
pub mod service;
mod smtp;

pub use config::{AuthConfig, SmsConfig, SmtpConfig, SmtpTls};
pub use crypto::OtpCode;
pub use error::AuthError;
pub use identity::{
    DeviceKeyBundle, IdentityKeyJson, KeyBundleFetch, KeyBundleUpload, KeyCount, KeysUploaded,
    MAX_ONE_TIME_PREKEYS, OneTimePreKeyJson, PqPreKeyJson, REGISTRATION_LOCK_CHECKS_PER_HOUR,
    REGISTRATION_LOCK_HASH_LEN, REGISTRATION_LOCK_PIN_MAX_LEN, REGISTRATION_LOCK_PIN_MIN_LEN,
    REGISTRATION_LOCK_SALT_LEN, RESERVED_USERNAMES, SignedPreKeyJson, USERNAME_LOOKUP_PER_MINUTE,
    username_lookup_shape_ok, validate_registration_lock_pin, validate_username,
};
pub use sender::{HttpSmsOtpSender, OtpRouter, OtpSender, OtpTarget, SmtpOtpSender};
pub use service::{
    ACCESS_TOKEN_TTL_SECONDS, ACCOUNT_IP_HOURLY_LIMIT, AccountSession, AuthService,
    OTP_IDENTIFIER_HOURLY_LIMIT, OTP_IP_HOURLY_LIMIT, OTP_MAX_ATTEMPTS, OTP_TTL_SECONDS,
    OtpChallengePolicy, REFRESH_IP_HOURLY_LIMIT, REFRESH_TOKEN_TTL_SECONDS,
    REGISTRATION_TOKEN_TTL_SECONDS, Session, TokenBundle, VerifiedRegistration,
};
