//! @summary OTP delivery adapters: direct SMTP client (plain and implicit TLS) and env-configured HTTP SMS sender (SG:ENG-18).
use std::fmt;
use std::pin::Pin;
use std::sync::Arc;
use std::task::{Context, Poll};
use std::time::Duration;

use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use reqwest::Client;
use serde_json::json;
use tokio::io::{AsyncRead, AsyncReadExt, AsyncWrite, AsyncWriteExt, ReadBuf};
use tokio::net::TcpStream;
use tokio_rustls::TlsConnector;
use tokio_rustls::rustls::pki_types::ServerName;
use tokio_rustls::rustls::{ClientConfig, RootCertStore};

use crate::error::ApiError;

const SMTP_TIMEOUT: Duration = Duration::from_secs(15);
const SMTP_MAX_REPLY_BYTES: usize = 8_192;

/// Parsed destination for a one-time code.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Identifier {
    /// Email address normalized to lowercase.
    Email(String),
    /// Phone number in E.164 form (`+` plus 8 to 15 digits).
    Phone(String),
}

impl Identifier {
    /// Parses an email address or an E.164 phone number.
    pub fn parse(raw: &str) -> Result<Self, ApiError> {
        let trimmed = raw.trim();
        if trimmed.is_empty() || trimmed.len() > 254 {
            return Err(ApiError::BadRequest("invalid_identifier"));
        }
        if let Some((local, domain)) = trimmed.split_once('@') {
            if local.is_empty()
                || domain.is_empty()
                || domain.len() > 253
                || !domain.contains('.')
                || domain.starts_with('.')
                || domain.ends_with('.')
                || trimmed
                    .chars()
                    .any(|ch| ch.is_control() || ch.is_whitespace())
                || !local.chars().all(|ch| {
                    ch.is_ascii_alphanumeric() || matches!(ch, '.' | '_' | '%' | '+' | '-')
                })
                || !domain
                    .chars()
                    .all(|ch| ch.is_ascii_alphanumeric() || matches!(ch, '.' | '-'))
            {
                return Err(ApiError::BadRequest("invalid_identifier"));
            }
            return Ok(Self::Email(trimmed.to_ascii_lowercase()));
        }
        if let Some(digits) = trimmed.strip_prefix('+')
            && (8..=15).contains(&digits.len())
            && digits.bytes().all(|b| b.is_ascii_digit())
        {
            return Ok(Self::Phone(trimmed.to_owned()));
        }
        Err(ApiError::BadRequest("invalid_identifier"))
    }

    /// Returns the normalized text used for HMAC storage.
    #[must_use]
    pub fn as_str(&self) -> &str {
        match self {
            Self::Email(value) | Self::Phone(value) => value,
        }
    }
}

/// Error from an OTP delivery adapter. No recipient detail or body is kept.
#[derive(Debug)]
pub enum OtpError {
    /// The configured SMTP or SMS settings are invalid.
    InvalidConfig(&'static str),
    /// SMTP delivery failed.
    Smtp,
    /// HTTP SMS delivery failed.
    Sms,
    /// HTTP voice delivery failed.
    Voice,
}

impl fmt::Display for OtpError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::InvalidConfig(name) => write!(formatter, "invalid otp configuration for {name}"),
            Self::Smtp => write!(formatter, "smtp delivery failed"),
            Self::Sms => write!(formatter, "sms delivery failed"),
            Self::Voice => write!(formatter, "voice delivery failed"),
        }
    }
}

impl std::error::Error for OtpError {}

impl From<OtpError> for ApiError {
    fn from(error: OtpError) -> Self {
        tracing::error!(error = ?error, "otp delivery failed");
        Self::DeliveryFailed
    }
}

/// Delivery interface for one-time codes and content-free security email.
pub trait OtpSender: Send + Sync {
    /// Sends `code` to `identifier`.
    fn send_code<'a>(
        &'a self,
        identifier: &'a Identifier,
        code: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<(), OtpError>> + Send + 'a>>;

    /// Sends a fixed, content-free security email to a verified address.
    fn send_security_email<'a>(
        &'a self,
        address: &'a str,
        subject: &'a str,
        text: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<(), OtpError>> + Send + 'a>>;

    /// Sends `code` by an in-app voice call to a phone identifier. Servers
    /// without a configured voice provider report the missing configuration.
    fn send_voice_code<'a>(
        &'a self,
        _identifier: &'a Identifier,
        _code: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<(), OtpError>> + Send + 'a>> {
        Box::pin(async { Err(OtpError::InvalidConfig("SG_VOICE_OTP_URL")) })
    }
}

/// Environment settings for OTP delivery. Secrets never appear in `Debug`.
pub struct OtpConfig {
    smtp_url: String,
    smtp_from: String,
    smtp_username: Option<String>,
    smtp_password: Option<String>,
    sms_url: Option<String>,
    sms_token: Option<String>,
    sms_app_hash: Option<String>,
    voice_url: Option<String>,
    voice_token: Option<String>,
}

impl OtpConfig {
    /// Builds config from explicit values, used by the binary and tests.
    #[must_use]
    pub fn new(
        smtp_url: impl Into<String>,
        smtp_from: impl Into<String>,
        sms_url: Option<String>,
        sms_token: Option<String>,
    ) -> Self {
        Self {
            smtp_url: smtp_url.into(),
            smtp_from: smtp_from.into(),
            smtp_username: None,
            smtp_password: None,
            sms_url,
            sms_token,
            sms_app_hash: None,
            voice_url: None,
            voice_token: None,
        }
    }

    /// Adds the 11-character Android SMS Retriever app hash appended to SMS codes.
    #[must_use]
    pub fn with_sms_app_hash(mut self, hash: impl Into<String>) -> Self {
        self.sms_app_hash = Some(hash.into());
        self
    }

    /// Adds the generic HTTP voice-call provider endpoint and optional bearer token.
    #[must_use]
    pub fn with_voice_endpoint(mut self, url: impl Into<String>, token: Option<String>) -> Self {
        self.voice_url = Some(url.into());
        self.voice_token = token;
        self
    }

    /// Reads OTP settings from the environment only.
    ///
    /// Required: `SG_SMTP_URL` (`smtp://host:port` for plain SMTP such as the
    /// local Mailpit service, or `smtps://host:port` for implicit TLS) and
    /// `SG_SMTP_FROM`. Optional: `SG_SMTP_USERNAME`, `SG_SMTP_PASSWORD`,
    /// `SG_SMS_URL`, `SG_SMS_TOKEN`, `SG_SMS_APP_HASH`, `SG_VOICE_OTP_URL`
    /// and `SG_VOICE_OTP_TOKEN`.
    pub fn from_env() -> Result<Self, sg_store::StoreError> {
        let smtp_url = required("SG_SMTP_URL")?;
        let smtp_from = required("SG_SMTP_FROM")?;
        let smtp_username = optional("SG_SMTP_USERNAME");
        let smtp_password = optional("SG_SMTP_PASSWORD");
        if smtp_username.is_some() != smtp_password.is_some() {
            return Err(sg_store::StoreError::InvalidConfig("SG_SMTP_USERNAME"));
        }
        let sms_app_hash = optional("SG_SMS_APP_HASH");
        if let Some(hash) = &sms_app_hash
            && !valid_app_hash(hash)
        {
            return Err(sg_store::StoreError::InvalidConfig("SG_SMS_APP_HASH"));
        }
        let voice_url = optional("SG_VOICE_OTP_URL");
        let voice_token = optional("SG_VOICE_OTP_TOKEN");
        if voice_token.is_some() && voice_url.is_none() {
            return Err(sg_store::StoreError::InvalidConfig("SG_VOICE_OTP_URL"));
        }
        Ok(Self {
            smtp_url,
            smtp_from,
            smtp_username,
            smtp_password,
            sms_url: optional("SG_SMS_URL"),
            sms_token: optional("SG_SMS_TOKEN"),
            sms_app_hash,
            voice_url,
            voice_token,
        })
    }

    /// Adds SMTP authentication credentials.
    #[must_use]
    pub fn with_smtp_credentials(
        mut self,
        username: impl Into<String>,
        password: impl Into<String>,
    ) -> Self {
        self.smtp_username = Some(username.into());
        self.smtp_password = Some(password.into());
        self
    }
}

impl fmt::Debug for OtpConfig {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter
            .debug_struct("OtpConfig")
            .field("smtp_url", &"<redacted>")
            .field("smtp_from", &self.smtp_from)
            .field(
                "smtp_username",
                &self.smtp_username.as_ref().map(|_| "<redacted>"),
            )
            .field(
                "smtp_password",
                &self.smtp_password.as_ref().map(|_| "<redacted>"),
            )
            .field("sms_url", &self.sms_url.as_ref().map(|_| "<redacted>"))
            .field("sms_token", &self.sms_token.as_ref().map(|_| "<redacted>"))
            .field(
                "sms_app_hash",
                &self.sms_app_hash.as_ref().map(|_| "<redacted>"),
            )
            .field("voice_url", &self.voice_url.as_ref().map(|_| "<redacted>"))
            .field(
                "voice_token",
                &self.voice_token.as_ref().map(|_| "<redacted>"),
            )
            .finish()
    }
}

struct SmtpEndpoint {
    host: String,
    port: u16,
    implicit_tls: bool,
    username: Option<String>,
    password: Option<String>,
}

/// Real delivery adapter that sends email through SMTP and SMS through a
/// generic HTTP endpoint. Both are configured from environment variables.
pub struct ConfiguredOtpSender {
    smtp: SmtpEndpoint,
    from: String,
    sms_url: Option<String>,
    sms_token: Option<String>,
    sms_app_hash: Option<String>,
    voice_url: Option<String>,
    voice_token: Option<String>,
    http: Client,
}

/// Returns the SMS body for one code. When the Android SMS Retriever app hash
/// is configured, the body starts with `<#>` and ends with the 11-character
/// hash so the Play services API can read the code without SMS permission.
#[must_use]
pub fn sms_code_text(code: &str, app_hash: Option<&str>) -> String {
    match app_hash {
        Some(hash) => format!("<#> Sargoshi code: {code}. Expires in 5 minutes. {hash}"),
        None => format!("Sargoshi code: {code}. Expires in 5 minutes."),
    }
}

fn valid_app_hash(hash: &str) -> bool {
    hash.len() == 11
        && hash
            .bytes()
            .all(|byte| byte.is_ascii_alphanumeric() || matches!(byte, b'-' | b'_' | b'+' | b'/'))
}

impl ConfiguredOtpSender {
    /// Builds the adapter from OTP config.
    pub fn new(config: &OtpConfig) -> Result<Self, OtpError> {
        let (host, port, implicit_tls) =
            parse_smtp_url(&config.smtp_url).map_err(|_| OtpError::InvalidConfig("SG_SMTP_URL"))?;
        validate_mailbox(&config.smtp_from).map_err(|_| OtpError::InvalidConfig("SG_SMTP_FROM"))?;
        if let Some(hash) = &config.sms_app_hash
            && !valid_app_hash(hash)
        {
            return Err(OtpError::InvalidConfig("SG_SMS_APP_HASH"));
        }
        Ok(Self {
            smtp: SmtpEndpoint {
                host,
                port,
                implicit_tls,
                username: config.smtp_username.clone(),
                password: config.smtp_password.clone(),
            },
            from: config.smtp_from.clone(),
            sms_url: config.sms_url.clone(),
            sms_token: config.sms_token.clone(),
            sms_app_hash: config.sms_app_hash.clone(),
            voice_url: config.voice_url.clone(),
            voice_token: config.voice_token.clone(),
            http: Client::builder()
                .timeout(Duration::from_secs(10))
                .build()
                .map_err(|_| OtpError::InvalidConfig("SG_SMS_URL"))?,
        })
    }

    async fn send_email(&self, to: &str, subject: &str, text: &str) -> Result<(), OtpError> {
        validate_mailbox(to).map_err(|_| OtpError::InvalidConfig("identifier"))?;
        if subject.is_empty() || subject.len() > 120 || subject.chars().any(char::is_control) {
            return Err(OtpError::InvalidConfig("subject"));
        }
        let tcp = tokio::time::timeout(
            SMTP_TIMEOUT,
            TcpStream::connect((self.smtp.host.as_str(), self.smtp.port)),
        )
        .await
        .map_err(|_| OtpError::Smtp)?
        .map_err(|_| OtpError::Smtp)?;
        let _ = tcp.set_nodelay(true);
        let mut stream = if self.smtp.implicit_tls {
            let mut roots = RootCertStore::empty();
            roots.extend(webpki_roots::TLS_SERVER_ROOTS.iter().cloned());
            let config = ClientConfig::builder()
                .with_root_certificates(roots)
                .with_no_client_auth();
            let connector = TlsConnector::from(Arc::new(config));
            let server_name = ServerName::try_from(self.smtp.host.clone())
                .map_err(|_| OtpError::InvalidConfig("SG_SMTP_URL"))?;
            let tls = tokio::time::timeout(SMTP_TIMEOUT, connector.connect(server_name, tcp))
                .await
                .map_err(|_| OtpError::Smtp)?
                .map_err(|_| OtpError::Smtp)?;
            SmtpStream::Tls(Box::new(tls))
        } else {
            SmtpStream::Plain(tcp)
        };
        tokio::time::timeout(
            SMTP_TIMEOUT,
            smtp_conversation(
                &mut stream,
                &self.from,
                to,
                subject,
                text,
                self.smtp.username.as_deref(),
                self.smtp.password.as_deref(),
            ),
        )
        .await
        .map_err(|_| OtpError::Smtp)?
    }
}

impl OtpSender for ConfiguredOtpSender {
    fn send_code<'a>(
        &'a self,
        identifier: &'a Identifier,
        code: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<(), OtpError>> + Send + 'a>> {
        Box::pin(async move {
            match identifier {
                Identifier::Email(address) => {
                    let text = format!(
                        "Your Sargoshi code is {code}. It expires in 5 minutes. Do not share it."
                    );
                    self.send_email(address, "Sargoshi verification code", &text)
                        .await
                }
                Identifier::Phone(number) => {
                    let url = self
                        .sms_url
                        .as_deref()
                        .ok_or(OtpError::InvalidConfig("SG_SMS_URL"))?;
                    let mut request = self.http.post(url).json(&json!({
                        "to": number,
                        "text": sms_code_text(code, self.sms_app_hash.as_deref()),
                    }));
                    if let Some(token) = &self.sms_token {
                        request = request.bearer_auth(token);
                    }
                    let response = request.send().await.map_err(|_| OtpError::Sms)?;
                    if !response.status().is_success() {
                        return Err(OtpError::Sms);
                    }
                    Ok(())
                }
            }
        })
    }

    fn send_security_email<'a>(
        &'a self,
        address: &'a str,
        subject: &'a str,
        text: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<(), OtpError>> + Send + 'a>> {
        Box::pin(async move { self.send_email(address, subject, text).await })
    }

    fn send_voice_code<'a>(
        &'a self,
        identifier: &'a Identifier,
        code: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<(), OtpError>> + Send + 'a>> {
        Box::pin(async move {
            let Identifier::Phone(number) = identifier else {
                return Err(OtpError::InvalidConfig("voice_channel"));
            };
            let url = self
                .voice_url
                .as_deref()
                .ok_or(OtpError::InvalidConfig("SG_VOICE_OTP_URL"))?;
            let mut request = self.http.post(url).json(&json!({
                "to": number,
                "code": code,
                "channel": "voice",
            }));
            if let Some(token) = &self.voice_token {
                request = request.bearer_auth(token);
            }
            let response = request.send().await.map_err(|_| OtpError::Voice)?;
            if !response.status().is_success() {
                return Err(OtpError::Voice);
            }
            Ok(())
        })
    }
}

enum SmtpStream {
    Plain(TcpStream),
    Tls(Box<tokio_rustls::client::TlsStream<TcpStream>>),
}

impl AsyncRead for SmtpStream {
    fn poll_read(
        self: Pin<&mut Self>,
        cx: &mut Context<'_>,
        buf: &mut ReadBuf<'_>,
    ) -> Poll<std::io::Result<()>> {
        match self.get_mut() {
            Self::Plain(stream) => Pin::new(stream).poll_read(cx, buf),
            Self::Tls(stream) => Pin::new(stream.as_mut()).poll_read(cx, buf),
        }
    }
}

impl AsyncWrite for SmtpStream {
    fn poll_write(
        self: Pin<&mut Self>,
        cx: &mut Context<'_>,
        buf: &[u8],
    ) -> Poll<std::io::Result<usize>> {
        match self.get_mut() {
            Self::Plain(stream) => Pin::new(stream).poll_write(cx, buf),
            Self::Tls(stream) => Pin::new(stream.as_mut()).poll_write(cx, buf),
        }
    }

    fn poll_flush(self: Pin<&mut Self>, cx: &mut Context<'_>) -> Poll<std::io::Result<()>> {
        match self.get_mut() {
            Self::Plain(stream) => Pin::new(stream).poll_flush(cx),
            Self::Tls(stream) => Pin::new(stream.as_mut()).poll_flush(cx),
        }
    }

    fn poll_shutdown(self: Pin<&mut Self>, cx: &mut Context<'_>) -> Poll<std::io::Result<()>> {
        match self.get_mut() {
            Self::Plain(stream) => Pin::new(stream).poll_shutdown(cx),
            Self::Tls(stream) => Pin::new(stream.as_mut()).poll_shutdown(cx),
        }
    }
}

async fn smtp_conversation<S: AsyncRead + AsyncWrite + Unpin>(
    stream: &mut S,
    from: &str,
    to: &str,
    subject: &str,
    text: &str,
    username: Option<&str>,
    password: Option<&str>,
) -> Result<(), OtpError> {
    expect_reply(stream, &[220]).await?;
    write_line(stream, "EHLO sargoshi.local").await?;
    expect_reply(stream, &[250]).await?;
    if let (Some(username), Some(password)) = (username, password) {
        let token = STANDARD.encode(format!("\0{username}\0{password}"));
        write_line(stream, &format!("AUTH PLAIN {token}")).await?;
        expect_reply(stream, &[235]).await?;
    }
    write_line(stream, &format!("MAIL FROM:<{from}>")).await?;
    expect_reply(stream, &[250]).await?;
    write_line(stream, &format!("RCPT TO:<{to}>")).await?;
    expect_reply(stream, &[250, 251]).await?;
    write_line(stream, "DATA").await?;
    expect_reply(stream, &[354]).await?;
    let raw = format!(
        "From: <{from}>\r\nTo: <{to}>\r\nSubject: {subject}\r\nMIME-Version: 1.0\r\nContent-Type: text/plain; charset=utf-8\r\n\r\n{text}\r\n"
    );
    let mut data = String::new();
    for line in raw.split("\r\n") {
        if line.starts_with('.') {
            data.push('.');
        }
        data.push_str(line);
        data.push_str("\r\n");
    }
    data.push_str(".\r\n");
    stream
        .write_all(data.as_bytes())
        .await
        .map_err(|_| OtpError::Smtp)?;
    stream.flush().await.map_err(|_| OtpError::Smtp)?;
    expect_reply(stream, &[250]).await?;
    write_line(stream, "QUIT").await?;
    let _ = read_reply(stream).await;
    Ok(())
}

async fn write_line<S: AsyncWrite + Unpin>(stream: &mut S, line: &str) -> Result<(), OtpError> {
    if line.contains('\r') || line.contains('\n') {
        return Err(OtpError::Smtp);
    }
    let bytes = format!("{line}\r\n");
    stream
        .write_all(bytes.as_bytes())
        .await
        .map_err(|_| OtpError::Smtp)?;
    stream.flush().await.map_err(|_| OtpError::Smtp)?;
    Ok(())
}

async fn expect_reply<S: AsyncRead + Unpin>(
    stream: &mut S,
    allowed: &[u16],
) -> Result<(), OtpError> {
    let code = read_reply(stream).await?;
    if allowed.contains(&code) {
        Ok(())
    } else {
        Err(OtpError::Smtp)
    }
}

async fn read_reply<S: AsyncRead + Unpin>(stream: &mut S) -> Result<u16, OtpError> {
    let mut total = 0_usize;
    loop {
        let mut line = Vec::new();
        loop {
            let byte = stream.read_u8().await.map_err(|_| OtpError::Smtp)?;
            total += 1;
            if total > SMTP_MAX_REPLY_BYTES || line.len() > 1_024 {
                return Err(OtpError::Smtp);
            }
            if byte == b'\n' {
                break;
            }
            if byte != b'\r' {
                line.push(byte);
            }
        }
        if line.len() < 3 || !line.iter().take(3).all(u8::is_ascii_digit) {
            return Err(OtpError::Smtp);
        }
        let code = u16::from(line[0].saturating_sub(b'0')) * 100
            + u16::from(line[1].saturating_sub(b'0')) * 10
            + u16::from(line[2].saturating_sub(b'0'));
        if line.len() == 3 || line.get(3) == Some(&b' ') {
            return Ok(code);
        }
        if line.get(3) != Some(&b'-') {
            return Err(OtpError::Smtp);
        }
    }
}

fn parse_smtp_url(url: &str) -> Result<(String, u16, bool), ()> {
    let (rest, implicit_tls, default_port) = if let Some(rest) = url.strip_prefix("smtps://") {
        (rest, true, 465)
    } else if let Some(rest) = url.strip_prefix("smtp://") {
        (rest, false, 25)
    } else {
        return Err(());
    };
    if rest.contains('@') || rest.contains('/') || rest.contains('?') || rest.contains('#') {
        return Err(());
    }
    let (host, port) = match rest.rsplit_once(':') {
        Some((host, port)) => {
            let parsed = port.parse::<u16>().map_err(|_| ())?;
            if parsed == 0 {
                return Err(());
            }
            (host, parsed)
        }
        None => (rest, default_port),
    };
    if host.is_empty()
        || host.len() > 253
        || !host
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || b == b'.' || b == b'-')
    {
        return Err(());
    }
    Ok((host.to_owned(), port, implicit_tls))
}

fn validate_mailbox(value: &str) -> Result<(), ()> {
    let trimmed = value.trim();
    if trimmed.is_empty()
        || trimmed.len() > 254
        || trimmed.chars().any(|ch| {
            ch.is_control() || ch.is_whitespace() || matches!(ch, '<' | '>' | '\r' | '\n')
        })
        || !trimmed.contains('@')
    {
        return Err(());
    }
    Ok(())
}

fn required(name: &'static str) -> Result<String, sg_store::StoreError> {
    match std::env::var(name) {
        Ok(value) if !value.trim().is_empty() => Ok(value),
        _ => Err(sg_store::StoreError::MissingConfig(name)),
    }
}

fn optional(name: &'static str) -> Option<String> {
    std::env::var(name)
        .ok()
        .filter(|value| !value.trim().is_empty())
}
