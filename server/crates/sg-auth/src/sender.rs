//! @summary OtpSender trait with SMTP email, generic HTTP SMS and routing adapters (SG:ENG-18).
use std::fmt;
use std::future::Future;
use std::pin::Pin;
use std::sync::Arc;
use std::time::Duration;

use serde::Serialize;
use zeroize::Zeroizing;

use crate::config::{AuthConfig, SmsConfig, SmtpConfig};
use crate::crypto::OtpCode;
use crate::error::AuthError;

/// Delivery target for a one-time code.
#[derive(Clone, PartialEq, Eq)]
pub enum OtpTarget {
    /// An email address delivered through SMTP.
    Email(String),
    /// An E.164 phone number delivered through the generic HTTP SMS adapter.
    Phone(String),
}

impl fmt::Debug for OtpTarget {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Email(_) => formatter.write_str("OtpTarget::Email(<redacted>)"),
            Self::Phone(_) => formatter.write_str("OtpTarget::Phone(<redacted>)"),
        }
    }
}

/// Delivers a plaintext one-time code and must never log it or the identifier.
pub trait OtpSender: Send + Sync {
    /// Sends `code` to `target`, returning a generic error on failure.
    fn send_otp<'a>(
        &'a self,
        target: &'a OtpTarget,
        code: &'a OtpCode,
    ) -> Pin<Box<dyn Future<Output = Result<(), AuthError>> + Send + 'a>>;
}

/// Real SMTP adapter for email one-time codes.
pub struct SmtpOtpSender {
    config: SmtpConfig,
}

impl SmtpOtpSender {
    /// Validates SMTP settings for the submission client.
    ///
    /// # Errors
    /// Returns [`AuthError::InvalidConfig`] when the host or sender is unusable.
    pub fn new(config: &SmtpConfig) -> Result<Self, AuthError> {
        if config.host().is_empty()
            || config.host().bytes().any(|byte| {
                byte.is_ascii_control()
                    || byte.is_ascii_whitespace()
                    || byte == b'<'
                    || byte == b'>'
            })
            || !bare_address_ok(config.from())
        {
            return Err(AuthError::InvalidConfig("SG_SMTP_FROM"));
        }
        Ok(Self {
            config: config.clone(),
        })
    }
}

fn bare_address_ok(address: &str) -> bool {
    let Some((local, domain)) = address.split_once('@') else {
        return false;
    };
    !local.is_empty()
        && !domain.is_empty()
        && !domain.contains('@')
        && address.len() <= 254
        && address.bytes().all(|byte| {
            byte.is_ascii_alphanumeric() || matches!(byte, b'.' | b'_' | b'%' | b'+' | b'-' | b'@')
        })
        && domain.contains('.')
}

impl OtpSender for SmtpOtpSender {
    fn send_otp<'a>(
        &'a self,
        target: &'a OtpTarget,
        code: &'a OtpCode,
    ) -> Pin<Box<dyn Future<Output = Result<(), AuthError>> + Send + 'a>> {
        Box::pin(async move {
            let OtpTarget::Email(address) = target else {
                return Err(AuthError::InvalidIdentifier);
            };
            if !bare_address_ok(address) {
                return Err(AuthError::InvalidIdentifier);
            }
            let body = Zeroizing::new(format!(
                "Your Sargoshi code is {}. It expires in 5 minutes. Never share this code.",
                code.expose()
            ));
            crate::smtp::send_mail(
                &self.config,
                self.config.from(),
                address,
                "Your Sargoshi verification code",
                body.as_str(),
            )
            .await
        })
    }
}

impl fmt::Debug for SmtpOtpSender {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter
            .debug_struct("SmtpOtpSender")
            .field("from", &self.config.from())
            .finish_non_exhaustive()
    }
}

#[derive(Serialize)]
struct SmsPayload<'a> {
    from: &'a str,
    to: &'a str,
    text: &'a str,
}

/// Generic HTTP JSON SMS adapter configured only by environment.
pub struct HttpSmsOtpSender {
    client: reqwest::Client,
    config: SmsConfig,
}

impl HttpSmsOtpSender {
    /// Builds the HTTP client and validates the endpoint scheme.
    ///
    /// # Errors
    /// Returns [`AuthError::InvalidConfig`] when the URL uses an unapproved
    /// scheme or the client cannot be built.
    pub fn new(config: &SmsConfig) -> Result<Self, AuthError> {
        let url = config.url();
        let allowed = if config.allow_http() {
            url.starts_with("https://") || url.starts_with("http://")
        } else {
            url.starts_with("https://")
        };
        if !allowed {
            return Err(AuthError::InvalidConfig("SG_SMS_URL"));
        }
        let client = reqwest::Client::builder()
            .timeout(Duration::from_secs(10))
            .redirect(reqwest::redirect::Policy::none())
            .build()
            .map_err(|_| AuthError::InvalidConfig("SG_SMS_URL"))?;
        Ok(Self {
            client,
            config: config.clone(),
        })
    }
}

impl OtpSender for HttpSmsOtpSender {
    fn send_otp<'a>(
        &'a self,
        target: &'a OtpTarget,
        code: &'a OtpCode,
    ) -> Pin<Box<dyn Future<Output = Result<(), AuthError>> + Send + 'a>> {
        Box::pin(async move {
            let OtpTarget::Phone(phone) = target else {
                return Err(AuthError::InvalidIdentifier);
            };
            let text = Zeroizing::new(format!(
                "Your Sargoshi code is {}. It expires in 5 minutes. Never share this code.",
                code.expose()
            ));
            let payload = SmsPayload {
                from: self.config.from(),
                to: phone,
                text: text.as_str(),
            };
            let response = self
                .client
                .post(self.config.url())
                .bearer_auth(self.config.api_key())
                .json(&payload)
                .send()
                .await
                .map_err(|_| AuthError::DeliveryFailed)?;
            if response.status().is_success() {
                Ok(())
            } else {
                Err(AuthError::DeliveryFailed)
            }
        })
    }
}

impl fmt::Debug for HttpSmsOtpSender {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter
            .debug_struct("HttpSmsOtpSender")
            .field("url", &self.config.url())
            .finish_non_exhaustive()
    }
}

/// Routes email targets to the SMTP adapter and phone targets to the SMS adapter.
pub struct OtpRouter {
    email: Arc<dyn OtpSender>,
    sms: Arc<dyn OtpSender>,
}

impl OtpRouter {
    /// Builds the two real adapters from configuration.
    ///
    /// # Errors
    /// Propagates configuration errors from either adapter.
    pub fn from_config(config: &AuthConfig) -> Result<Self, AuthError> {
        let email = SmtpOtpSender::new(config.smtp())?;
        let sms = HttpSmsOtpSender::new(config.sms())?;
        Ok(Self {
            email: Arc::new(email),
            sms: Arc::new(sms),
        })
    }

    /// Creates a router over explicit adapters, used by tests with test senders.
    #[must_use]
    pub fn new(email: Arc<dyn OtpSender>, sms: Arc<dyn OtpSender>) -> Self {
        Self { email, sms }
    }
}

impl OtpSender for OtpRouter {
    fn send_otp<'a>(
        &'a self,
        target: &'a OtpTarget,
        code: &'a OtpCode,
    ) -> Pin<Box<dyn Future<Output = Result<(), AuthError>> + Send + 'a>> {
        Box::pin(async move {
            match target {
                OtpTarget::Email(_) => self.email.send_otp(target, code).await,
                OtpTarget::Phone(_) => self.sms.send_otp(target, code).await,
            }
        })
    }
}
