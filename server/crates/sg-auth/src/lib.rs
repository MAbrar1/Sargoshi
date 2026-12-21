//! @summary Authentication service for one-time codes, accounts and device-bound rotating tokens (SG:ENG-18).
#![forbid(unsafe_code)]

pub mod config;
pub mod crypto;
pub mod error;
pub mod sender;
pub mod service;
mod smtp;

pub use config::{AuthConfig, SmsConfig, SmtpConfig, SmtpTls};
pub use crypto::OtpCode;
pub use error::AuthError;
pub use sender::{HttpSmsOtpSender, OtpRouter, OtpSender, OtpTarget, SmtpOtpSender};
pub use service::{
    ACCESS_TOKEN_TTL_SECONDS, ACCOUNT_IP_HOURLY_LIMIT, AccountSession, AuthService,
    OTP_IDENTIFIER_HOURLY_LIMIT, OTP_IP_HOURLY_LIMIT, OTP_MAX_ATTEMPTS, OTP_TTL_SECONDS,
    OtpChallengePolicy, REFRESH_IP_HOURLY_LIMIT, REFRESH_TOKEN_TTL_SECONDS,
    REGISTRATION_TOKEN_TTL_SECONDS, Session, TokenBundle, VerifiedRegistration,
};
