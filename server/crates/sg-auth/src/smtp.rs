//! @summary Minimal SMTP submission client with plain, STARTTLS and implicit TLS for OTP email delivery (SG:ENG-18).
use std::sync::Arc;
use std::time::Duration;

use base64::Engine as _;
use tokio::io::{AsyncRead, AsyncReadExt, AsyncWriteExt, BufReader};
use tokio::net::TcpStream;
use tokio_rustls::TlsConnector;
use tokio_rustls::rustls::pki_types::ServerName;
use tokio_rustls::rustls::{ClientConfig, RootCertStore};
use zeroize::Zeroizing;

use crate::config::{SmtpConfig, SmtpTls};
use crate::error::AuthError;

const IO_TIMEOUT: Duration = Duration::from_secs(10);
const MAX_LINE_BYTES: usize = 2048;

enum Stream {
    Plain(BufReader<TcpStream>),
    Tls(Box<BufReader<tokio_rustls::client::TlsStream<TcpStream>>>),
}

impl Stream {
    async fn write_all(&mut self, bytes: &[u8]) -> Result<(), AuthError> {
        match self {
            Self::Plain(stream) => stream
                .get_mut()
                .write_all(bytes)
                .await
                .map_err(|_| AuthError::DeliveryFailed),
            Self::Tls(stream) => stream
                .get_mut()
                .write_all(bytes)
                .await
                .map_err(|_| AuthError::DeliveryFailed),
        }
    }

    async fn read_line(&mut self) -> Result<String, AuthError> {
        match self {
            Self::Plain(stream) => read_line(stream).await,
            Self::Tls(stream) => read_line(stream).await,
        }
    }
}

async fn read_line<R: AsyncRead + Unpin>(reader: &mut R) -> Result<String, AuthError> {
    let mut line = Vec::new();
    loop {
        let byte = reader
            .read_u8()
            .await
            .map_err(|_| AuthError::DeliveryFailed)?;
        line.push(byte);
        if byte == b'\n' {
            break;
        }
        if line.len() > MAX_LINE_BYTES {
            return Err(AuthError::DeliveryFailed);
        }
    }
    String::from_utf8(line).map_err(|_| AuthError::DeliveryFailed)
}

async fn read_reply(stream: &mut Stream) -> Result<(u16, Vec<String>), AuthError> {
    let mut lines = Vec::new();
    loop {
        let line = stream.read_line().await?;
        if line.len() < 4 {
            return Err(AuthError::DeliveryFailed);
        }
        let code = line
            .get(..3)
            .and_then(|value| value.parse::<u16>().ok())
            .ok_or(AuthError::DeliveryFailed)?;
        let separator = line.as_bytes().get(3).copied().unwrap_or(b' ');
        let text = line.get(4..).unwrap_or("").trim_end().to_owned();
        lines.push(text);
        if separator != b'-' {
            return Ok((code, lines));
        }
        if lines.len() > 32 {
            return Err(AuthError::DeliveryFailed);
        }
    }
}

async fn expect(stream: &mut Stream, expected: &[u16]) -> Result<Vec<String>, AuthError> {
    let (code, lines) = read_reply(stream).await?;
    if expected.contains(&code) {
        Ok(lines)
    } else {
        Err(AuthError::DeliveryFailed)
    }
}

fn tls_config() -> Result<Arc<ClientConfig>, AuthError> {
    let mut roots = RootCertStore::empty();
    roots.extend(webpki_roots::TLS_SERVER_ROOTS.iter().cloned());
    let config = ClientConfig::builder()
        .with_root_certificates(roots)
        .with_no_client_auth();
    Ok(Arc::new(config))
}

async fn upgrade_tls(stream: TcpStream, host: &str) -> Result<Stream, AuthError> {
    let server_name = ServerName::try_from(host.to_owned())
        .map_err(|_| AuthError::InvalidConfig("SG_SMTP_HOST"))?;
    let connector = TlsConnector::from(tls_config()?);
    let tls = connector
        .connect(server_name, stream)
        .await
        .map_err(|_| AuthError::DeliveryFailed)?;
    Ok(Stream::Tls(Box::new(BufReader::new(tls))))
}

async fn ehlo(stream: &mut Stream) -> Result<Vec<String>, AuthError> {
    stream.write_all(b"EHLO sargoshi.local\r\n").await?;
    expect(stream, &[250]).await
}

async fn authenticate(stream: &mut Stream, config: &SmtpConfig) -> Result<(), AuthError> {
    let (Some(username), Some(password)) = (config.username(), config.password()) else {
        return Ok(());
    };
    stream.write_all(b"AUTH LOGIN\r\n").await?;
    expect(stream, &[334]).await?;
    let encoded_user = Zeroizing::new(base64::engine::general_purpose::STANDARD.encode(username));
    stream.write_all(encoded_user.as_bytes()).await?;
    stream.write_all(b"\r\n").await?;
    expect(stream, &[334]).await?;
    let encoded_password =
        Zeroizing::new(base64::engine::general_purpose::STANDARD.encode(password));
    stream.write_all(encoded_password.as_bytes()).await?;
    stream.write_all(b"\r\n").await?;
    expect(stream, &[235]).await?;
    Ok(())
}

/// Sends one plain-text email through a configured SMTP submission server.
///
/// The addresses are validated by the caller before this function is reached,
/// every command is fixed except the validated envelope addresses, and all
/// replies are read with bounded line lengths. Credentials are sent only after
/// a required TLS upgrade when `SG_SMTP_TLS` is `starttls` or `tls`.
pub(crate) async fn send_mail(
    config: &SmtpConfig,
    from: &str,
    to: &str,
    subject: &str,
    body: &str,
) -> Result<(), AuthError> {
    let host = config.host();
    let address = format!("{host}:{}", config.port());
    let connect = tokio::time::timeout(IO_TIMEOUT, TcpStream::connect(address))
        .await
        .map_err(|_| AuthError::DeliveryFailed)?
        .map_err(|_| AuthError::DeliveryFailed)?;
    let _ = connect.set_nodelay(true);
    let mut stream = match config.tls() {
        SmtpTls::Tls => upgrade_tls(connect, host).await?,
        SmtpTls::None | SmtpTls::StartTls => Stream::Plain(BufReader::new(connect)),
    };
    let banner = async { expect(&mut stream, &[220]).await };
    tokio::time::timeout(IO_TIMEOUT, banner)
        .await
        .map_err(|_| AuthError::DeliveryFailed)??;
    let capabilities = tokio::time::timeout(IO_TIMEOUT, ehlo(&mut stream))
        .await
        .map_err(|_| AuthError::DeliveryFailed)??;
    if config.tls() == SmtpTls::StartTls {
        let offers_starttls = capabilities.iter().any(|line| {
            line.to_ascii_uppercase()
                .split_whitespace()
                .any(|word| word == "STARTTLS")
        });
        if !offers_starttls {
            return Err(AuthError::DeliveryFailed);
        }
        stream.write_all(b"STARTTLS\r\n").await?;
        tokio::time::timeout(IO_TIMEOUT, expect(&mut stream, &[220]))
            .await
            .map_err(|_| AuthError::DeliveryFailed)??;
        let Stream::Plain(reader) = stream else {
            return Err(AuthError::DeliveryFailed);
        };
        let tcp = reader.into_inner();
        stream = upgrade_tls(tcp, host).await?;
        tokio::time::timeout(IO_TIMEOUT, ehlo(&mut stream))
            .await
            .map_err(|_| AuthError::DeliveryFailed)??;
    }
    tokio::time::timeout(IO_TIMEOUT, authenticate(&mut stream, config))
        .await
        .map_err(|_| AuthError::DeliveryFailed)??;
    stream
        .write_all(format!("MAIL FROM:<{from}>\r\n").as_bytes())
        .await?;
    tokio::time::timeout(IO_TIMEOUT, expect(&mut stream, &[250]))
        .await
        .map_err(|_| AuthError::DeliveryFailed)??;
    stream
        .write_all(format!("RCPT TO:<{to}>\r\n").as_bytes())
        .await?;
    tokio::time::timeout(IO_TIMEOUT, expect(&mut stream, &[250, 251]))
        .await
        .map_err(|_| AuthError::DeliveryFailed)??;
    stream.write_all(b"DATA\r\n").await?;
    tokio::time::timeout(IO_TIMEOUT, expect(&mut stream, &[354]))
        .await
        .map_err(|_| AuthError::DeliveryFailed)??;
    let escaped = dot_stuff(body);
    let message = format!(
        "From: <{from}>\r\nTo: <{to}>\r\nSubject: {subject}\r\nMIME-Version: 1.0\r\nContent-Type: text/plain; charset=utf-8\r\nContent-Transfer-Encoding: 7bit\r\n\r\n{escaped}\r\n.\r\n"
    );
    stream.write_all(message.as_bytes()).await?;
    tokio::time::timeout(IO_TIMEOUT, expect(&mut stream, &[250]))
        .await
        .map_err(|_| AuthError::DeliveryFailed)??;
    stream.write_all(b"QUIT\r\n").await?;
    let _ = tokio::time::timeout(IO_TIMEOUT, expect(&mut stream, &[221])).await;
    Ok(())
}

fn dot_stuff(body: &str) -> String {
    let normalized = body.replace("\r\n", "\n").replace(['\r', '\n'], "\r\n");
    normalized
        .split("\r\n")
        .map(|line| {
            if line.starts_with('.') {
                format!(".{line}")
            } else {
                line.to_owned()
            }
        })
        .collect::<Vec<_>>()
        .join("\r\n")
}
