//! @summary Environment-only configuration for sg-auth secrets and OTP adapters with redacted Debug output (SG:ENG-18).
use std::fmt;

use zeroize::Zeroizing;

use crate::error::AuthError;

/// How the SMTP adapter secures its connection.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum SmtpTls {
    /// Plain SMTP for local Mailpit only.
    None,
    /// STARTTLS upgrade on the submission port.
    StartTls,
    /// Implicit TLS on the submission port.
    Tls,
}

/// SMTP settings for the email one-time code adapter.
#[derive(Clone)]
pub struct SmtpConfig {
    host: String,
    port: u16,
    from: String,
    username: Option<String>,
    password: Option<Zeroizing<String>>,
    tls: SmtpTls,
}

impl SmtpConfig {
    /// Creates SMTP settings from explicit values.
    #[must_use]
    pub fn new(
        host: impl Into<String>,
        port: u16,
        from: impl Into<String>,
        username: Option<String>,
        password: Option<Zeroizing<String>>,
        tls: SmtpTls,
    ) -> Self {
        Self {
            host: host.into(),
            port,
            from: from.into(),
            username,
            password,
            tls,
        }
    }

    /// Returns the SMTP host name.
    #[must_use]
    pub fn host(&self) -> &str {
        &self.host
    }

    /// Returns the SMTP port.
    #[must_use]
    pub fn port(&self) -> u16 {
        self.port
    }

    /// Returns the sender address.
    #[must_use]
    pub fn from(&self) -> &str {
        &self.from
    }

    /// Returns the optional SMTP username.
    #[must_use]
    pub fn username(&self) -> Option<&str> {
        self.username.as_deref()
    }

    /// Returns the optional SMTP password.
    #[must_use]
    pub fn password(&self) -> Option<&str> {
        self.password.as_ref().map(|value| value.as_str())
    }

    /// Returns the SMTP transport security mode.
    #[must_use]
    pub fn tls(&self) -> SmtpTls {
        self.tls
    }
}

impl fmt::Debug for SmtpConfig {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter
            .debug_struct("SmtpConfig")
            .field("host", &self.host)
            .field("port", &self.port)
            .field("from", &self.from)
            .field("username", &self.username.as_deref().map(|_| "<redacted>"))
            .field("password", &self.password.as_ref().map(|_| "<redacted>"))
            .field("tls", &self.tls)
            .finish()
    }
}

/// Settings for the generic HTTP SMS adapter.
#[derive(Clone)]
pub struct SmsConfig {
    url: String,
    api_key: Zeroizing<String>,
    from: String,
    allow_http: bool,
}

impl SmsConfig {
    /// Creates SMS settings from explicit values.
    #[must_use]
    pub fn new(
        url: impl Into<String>,
        api_key: impl Into<String>,
        from: impl Into<String>,
        allow_http: bool,
    ) -> Self {
        Self {
            url: url.into(),
            api_key: Zeroizing::new(api_key.into()),
            from: from.into(),
            allow_http,
        }
    }

    /// Returns the provider endpoint URL.
    #[must_use]
    pub fn url(&self) -> &str {
        &self.url
    }

    /// Returns the sender name passed to the provider.
    #[must_use]
    pub fn from(&self) -> &str {
        &self.from
    }

    /// Returns whether plain HTTP endpoints are allowed for local tests.
    #[must_use]
    pub fn allow_http(&self) -> bool {
        self.allow_http
    }

    /// Returns the provider API key.
    pub(crate) fn api_key(&self) -> &str {
        self.api_key.as_str()
    }
}

impl fmt::Debug for SmsConfig {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter
            .debug_struct("SmsConfig")
            .field("url", &self.url)
            .field("api_key", &"<redacted>")
            .field("from", &self.from)
            .field("allow_http", &self.allow_http)
            .finish()
    }
}

/// Complete authentication configuration read once at gateway startup.
#[derive(Clone)]
pub struct AuthConfig {
    hmac_secret: Zeroizing<Vec<u8>>,
    smtp: SmtpConfig,
    sms: SmsConfig,
}

impl AuthConfig {
    /// Creates authentication settings from explicit values.
    ///
    /// # Errors
    /// Returns [`AuthError::InvalidConfig`] when the HMAC secret is shorter
    /// than 32 bytes.
    pub fn new(hmac_secret: &[u8], smtp: SmtpConfig, sms: SmsConfig) -> Result<Self, AuthError> {
        if hmac_secret.len() < 32 {
            return Err(AuthError::InvalidConfig("SG_AUTH_HMAC_SECRET"));
        }
        Ok(Self {
            hmac_secret: Zeroizing::new(hmac_secret.to_vec()),
            smtp,
            sms,
        })
    }

    /// Builds authentication settings from process environment variables.
    ///
    /// Required variables: `SG_AUTH_HMAC_SECRET` (32 bytes or more),
    /// `SG_SMTP_HOST`, `SG_SMTP_PORT`, `SG_SMTP_FROM`, `SG_SMS_URL`,
    /// `SG_SMS_API_KEY` and `SG_SMS_FROM`. Optional: `SG_SMTP_USERNAME` and
    /// `SG_SMTP_PASSWORD` (both or neither), `SG_SMTP_TLS` (`none`,
    /// `starttls` or `tls`, default `starttls`), `SG_SMS_ALLOW_HTTP`
    /// (default false).
    pub fn from_env() -> Result<Self, AuthError> {
        let hmac_secret = required_env("SG_AUTH_HMAC_SECRET")?;
        let smtp_host = required_env("SG_SMTP_HOST")?;
        let smtp_port = required_env("SG_SMTP_PORT")?;
        let smtp_port = smtp_port
            .parse::<u16>()
            .map_err(|_| AuthError::InvalidConfig("SG_SMTP_PORT"))?;
        if smtp_port == 0 {
            return Err(AuthError::InvalidConfig("SG_SMTP_PORT"));
        }
        let smtp_from = required_env("SG_SMTP_FROM")?;
        let username = match std::env::var("SG_SMTP_USERNAME") {
            Ok(value) if !value.trim().is_empty() => Some(value),
            _ => None,
        };
        let password = match std::env::var("SG_SMTP_PASSWORD") {
            Ok(value) if !value.is_empty() => Some(Zeroizing::new(value)),
            _ => None,
        };
        if username.is_some() != password.is_some() {
            return Err(AuthError::InvalidConfig("SG_SMTP_USERNAME"));
        }
        let tls = match std::env::var("SG_SMTP_TLS").ok().as_deref() {
            None => SmtpTls::StartTls,
            Some("none") => SmtpTls::None,
            Some("starttls") => SmtpTls::StartTls,
            Some("tls") => SmtpTls::Tls,
            Some(_) => return Err(AuthError::InvalidConfig("SG_SMTP_TLS")),
        };
        let sms_url = required_env("SG_SMS_URL")?;
        let sms_api_key = required_env("SG_SMS_API_KEY")?;
        let sms_from = required_env("SG_SMS_FROM")?;
        let allow_http = parse_bool_env("SG_SMS_ALLOW_HTTP")?;
        Self::new(
            hmac_secret.as_bytes(),
            SmtpConfig::new(smtp_host, smtp_port, smtp_from, username, password, tls),
            SmsConfig::new(sms_url, sms_api_key, sms_from, allow_http),
        )
    }

    /// Returns the server HMAC secret.
    pub(crate) fn hmac_secret(&self) -> &[u8] {
        self.hmac_secret.as_slice()
    }

    /// Returns the SMTP settings.
    #[must_use]
    pub fn smtp(&self) -> &SmtpConfig {
        &self.smtp
    }

    /// Returns the SMS settings.
    #[must_use]
    pub fn sms(&self) -> &SmsConfig {
        &self.sms
    }
}

impl fmt::Debug for AuthConfig {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter
            .debug_struct("AuthConfig")
            .field("hmac_secret", &"<redacted>")
            .field("smtp", &self.smtp)
            .field("sms", &self.sms)
            .finish()
    }
}

fn required_env(name: &'static str) -> Result<String, AuthError> {
    match std::env::var(name) {
        Ok(value) if !value.trim().is_empty() => Ok(value),
        _ => Err(AuthError::MissingConfig(name)),
    }
}

fn parse_bool_env(name: &'static str) -> Result<bool, AuthError> {
    match std::env::var(name).ok().as_deref() {
        None => Ok(false),
        Some("1" | "true" | "TRUE" | "yes") => Ok(true),
        Some("0" | "false" | "FALSE" | "no") => Ok(false),
        Some(_) => Err(AuthError::InvalidConfig(name)),
    }
}
