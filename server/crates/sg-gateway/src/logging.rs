//! @summary Structured request logging middleware and secret-redacting log writer for the gateway (SG:ENG-21).
use std::io::{self, Write};
use std::time::Instant;

use axum::extract::Request;
use axum::middleware::Next;
use axum::response::Response;

/// Marker that replaces secret values in logs.
pub const REDACTED: &str = "[redacted]";
/// Marker that replaces email addresses in logs.
pub const REDACTED_EMAIL: &str = "[redacted-email]";

/// Logs one line per request with safe metadata only: method, path, status
/// and duration. Headers, query strings, bodies and tokens are never logged.
pub async fn request_log(request: Request, next: Next) -> Response {
    let method = request.method().as_str().to_owned();
    let path = request.uri().path().to_owned();
    let started = Instant::now();
    let response = next.run(request).await;
    let status = response.status().as_u16();
    let elapsed_ms = u64::try_from(started.elapsed().as_millis()).unwrap_or(u64::MAX);
    tracing::info!(
        method = %method,
        path = %path,
        status,
        elapsed_ms,
        "gateway request"
    );
    response
}

/// Scrubs credentials, tokens, secret fields and email addresses from one log line.
#[must_use]
pub fn scrub_secrets(input: &str) -> String {
    let urls = scrub_url_credentials(input);
    let fields = scrub_sensitive_fields(&urls);
    let bearer = scrub_bearer_tokens(&fields);
    let tokens = scrub_prefixed_tokens(&bearer);
    scrub_emails(&tokens)
}

/// Writer adapter that applies [`scrub_secrets`] to every complete line before
/// passing it to the inner writer. Partial writes are buffered until a newline.
pub struct RedactingWriter<W: Write> {
    inner: W,
    pending: Vec<u8>,
}

const MAX_PENDING_BYTES: usize = 64 * 1024;

impl<W: Write> RedactingWriter<W> {
    /// Wraps a writer with line-based secret redaction.
    pub fn new(inner: W) -> Self {
        Self {
            inner,
            pending: Vec::new(),
        }
    }

    /// Returns the inner writer after dropping any unflushed buffer.
    pub fn into_inner(self) -> W {
        self.inner
    }

    fn write_scrubbed(&mut self, bytes: &[u8]) -> io::Result<()> {
        let text = String::from_utf8_lossy(bytes);
        let scrubbed = scrub_secrets(&text);
        self.inner.write_all(scrubbed.as_bytes())
    }
}

impl<W: Write> Write for RedactingWriter<W> {
    fn write(&mut self, buf: &[u8]) -> io::Result<usize> {
        self.pending.extend_from_slice(buf);
        while let Some(position) = self.pending.iter().position(|&byte| byte == b'\n') {
            let line: Vec<u8> = self.pending.drain(..=position).collect();
            self.write_scrubbed(&line)?;
        }
        if self.pending.len() > MAX_PENDING_BYTES {
            let chunk = std::mem::take(&mut self.pending);
            self.write_scrubbed(&chunk)?;
        }
        Ok(buf.len())
    }

    fn flush(&mut self) -> io::Result<()> {
        if !self.pending.is_empty() {
            let chunk = std::mem::take(&mut self.pending);
            self.write_scrubbed(&chunk)?;
        }
        self.inner.flush()
    }
}

fn scrub_url_credentials(input: &str) -> String {
    let mut output = String::with_capacity(input.len());
    let mut rest = input;
    while let Some(position) = rest.find("://") {
        let (before, after) = rest.split_at(position);
        output.push_str(before);
        let suffix = after.get(3..).unwrap_or_default();
        let authority_end = suffix
            .find(|ch: char| ch.is_whitespace() || matches!(ch, '"' | '\'' | ',' | '}' | ']' | ')'))
            .unwrap_or(suffix.len());
        let authority = suffix.get(..authority_end).unwrap_or_default();
        if let Some(at) = authority.rfind('@')
            && at > 0
            && !authority.get(..at).unwrap_or_default().contains(REDACTED)
        {
            output.push_str("://");
            output.push_str(REDACTED);
            output.push_str(authority.get(at..).unwrap_or_default());
            rest = suffix.get(authority_end..).unwrap_or_default();
        } else {
            output.push_str("://");
            rest = suffix;
        }
    }
    output.push_str(rest);
    output
}

fn scrub_sensitive_fields(input: &str) -> String {
    let bytes = input.as_bytes();
    let mut output = String::with_capacity(input.len());
    let mut index = 0;
    while index < bytes.len() {
        let Some(&byte) = bytes.get(index) else {
            break;
        };
        if (byte.is_ascii_alphanumeric() || byte == b'_' || byte == b'-')
            && (index == 0
                || !matches!(
                    bytes.get(index - 1),
                    Some(b'a'..=b'z' | b'A'..=b'Z' | b'0'..=b'9' | b'_' | b'-')
                ))
        {
            let mut key_end = index;
            while let Some(&ch) = bytes.get(key_end) {
                if ch.is_ascii_alphanumeric() || ch == b'_' || ch == b'-' {
                    key_end += 1;
                } else {
                    break;
                }
            }
            let key = input.get(index..key_end).unwrap_or_default();
            let mut separator = key_end;
            while matches!(bytes.get(separator), Some(b' ' | b'\t')) {
                separator += 1;
            }
            let is_assign = matches!(bytes.get(separator), Some(b'=' | b':'));
            if is_assign && is_sensitive_key(key) {
                let mut value_start = separator + 1;
                while matches!(bytes.get(value_start), Some(b' ' | b'\t')) {
                    value_start += 1;
                }
                let quote = match bytes.get(value_start) {
                    Some(&q @ (b'"' | b'\'' | b'`')) => Some(q),
                    _ => None,
                };
                let raw_start = if quote.is_some() {
                    value_start + 1
                } else {
                    value_start
                };
                let value_end = find_field_value_end(input, raw_start, quote);
                output.push_str(input.get(index..value_start).unwrap_or_default());
                output.push_str(REDACTED);
                if let Some(quote_byte) = quote {
                    output.push(char::from(quote_byte));
                }
                index = if quote.is_some() {
                    value_end.min(bytes.len())
                } else {
                    value_end
                };
                continue;
            }
            output.push_str(input.get(index..key_end).unwrap_or_default());
            index = key_end;
            continue;
        }
        output.push(char::from(byte));
        index += 1;
    }
    output
}

fn find_field_value_end(input: &str, start: usize, quote: Option<u8>) -> usize {
    let bytes = input.as_bytes();
    let mut index = start;
    while let Some(&byte) = bytes.get(index) {
        if let Some(quote_byte) = quote {
            if byte == quote_byte {
                return index + 1;
            }
        } else if byte.is_ascii_whitespace()
            || matches!(byte, b',' | b'}' | b']' | b')' | b'"' | b'\'')
        {
            return index;
        }
        index += 1;
    }
    index
}

fn is_sensitive_key(key: &str) -> bool {
    let lower = key.to_ascii_lowercase();
    lower == "code"
        || lower == "pin"
        || lower.ends_with("_pin")
        || lower.contains("password")
        || lower.contains("secret")
        || lower.contains("token")
        || lower.contains("authorization")
        || lower.contains("pepper")
        || lower.contains("hmac")
        || lower.contains("credential")
        || lower.contains("api_key")
        || lower.contains("apikey")
        || lower == "auth"
}

fn scrub_bearer_tokens(input: &str) -> String {
    let bytes = input.as_bytes();
    let mut output = String::with_capacity(input.len());
    let mut index = 0;
    while index < bytes.len() {
        let Some(rest) = input.get(index..) else {
            break;
        };
        if rest.len() >= 7
            && rest
                .get(..6)
                .is_some_and(|word| word.eq_ignore_ascii_case("bearer"))
            && rest.as_bytes().get(6) == Some(&b' ')
            && (index == 0
                || !matches!(
                    bytes.get(index - 1),
                    Some(b'a'..=b'z' | b'A'..=b'Z' | b'0'..=b'9' | b'_' | b'-')
                ))
        {
            output.push_str(rest.get(..6).unwrap_or_default());
            let mut token_start = index + 6;
            while matches!(bytes.get(token_start), Some(b' ')) {
                output.push(' ');
                token_start += 1;
            }
            let token_end = input
                .get(token_start..)
                .and_then(|tail| {
                    tail.find(|ch: char| {
                        ch.is_whitespace() || matches!(ch, '"' | '\'' | ',' | '}' | ']' | ')')
                    })
                })
                .map_or(bytes.len(), |offset| token_start + offset);
            output.push_str(REDACTED);
            index = token_end;
            continue;
        }
        if let Some(&byte) = bytes.get(index) {
            output.push(char::from(byte));
            index += 1;
        }
    }
    output
}

fn scrub_prefixed_tokens(input: &str) -> String {
    let bytes = input.as_bytes();
    let mut output = String::with_capacity(input.len());
    let mut index = 0;
    while index < bytes.len() {
        let rest = input.get(index..).unwrap_or_default();
        let prefix_match = ["at_", "rf_", "rt_"]
            .iter()
            .any(|prefix| rest.starts_with(prefix));
        let boundary = index == 0
            || !matches!(
                bytes.get(index - 1),
                Some(b'a'..=b'z' | b'A'..=b'Z' | b'0'..=b'9' | b'_' | b'-')
            );
        if prefix_match && boundary {
            let mut end = index;
            while let Some(&ch) = bytes.get(end) {
                if ch.is_ascii_alphanumeric() || ch == b'_' || ch == b'-' {
                    end += 1;
                } else {
                    break;
                }
            }
            if end.saturating_sub(index) >= 16 {
                output.push_str(REDACTED);
                index = end;
                continue;
            }
        }
        if let Some(&byte) = bytes.get(index) {
            output.push(char::from(byte));
            index += 1;
        }
    }
    output
}

fn scrub_emails(input: &str) -> String {
    let mut output = String::with_capacity(input.len());
    for part in input.split_inclusive(|ch: char| {
        ch.is_whitespace() || matches!(ch, '"' | '\'' | ',' | '}' | ']' | ')' | '(')
    }) {
        let (token, trailing) = split_trailing_punctuation(part);
        if looks_like_email(token) {
            output.push_str(REDACTED_EMAIL);
            output.push_str(trailing);
        } else {
            output.push_str(part);
        }
    }
    output
}

fn split_trailing_punctuation(part: &str) -> (&str, &str) {
    let trimmed =
        part.trim_end_matches(|ch: char| ch.is_whitespace() || matches!(ch, '.' | ';' | ':'));
    let trailing = part.get(trimmed.len()..).unwrap_or_default();
    (trimmed, trailing)
}

fn looks_like_email(token: &str) -> bool {
    if token.contains("://")
        || token.contains('/')
        || token.contains('[')
        || token.contains(']')
        || token.contains(':')
        || token.contains('{')
        || token.contains('=')
    {
        return false;
    }
    let Some((local, domain)) = token.split_once('@') else {
        return false;
    };
    if local.is_empty() || domain.len() < 3 || !domain.contains('.') {
        return false;
    }
    let valid_local = local
        .chars()
        .all(|ch| ch.is_ascii_alphanumeric() || matches!(ch, '.' | '_' | '%' | '+' | '-'));
    let valid_domain = domain
        .chars()
        .all(|ch| ch.is_ascii_alphanumeric() || matches!(ch, '.' | '-'));
    valid_local && valid_domain
}
