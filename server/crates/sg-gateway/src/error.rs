//! @summary Gateway API errors mapped to JSON responses without leaking secrets or backend details (SG:ENG-18, SG:ENG-19, SG:ENG-20).
use axum::Json;
use axum::http::{HeaderValue, StatusCode, header};
use axum::response::{IntoResponse, Response};
use serde_json::json;
use sg_proto::SgError;
use sg_store::StoreError;

/// Error returned by gateway handlers.
#[derive(Debug)]
pub enum ApiError {
    /// The request body or path failed validation.
    BadRequest(&'static str),
    /// Authentication failed or a token is not valid.
    Unauthorized,
    /// The caller is authenticated but not allowed to do this action.
    Forbidden,
    /// The target resource does not exist.
    NotFound,
    /// The request conflicts with existing data or a reused key.
    Conflict(&'static str),
    /// The caller exceeded a rate limit.
    RateLimited(u64),
    /// The account changed its username less than 30 days ago.
    UsernameCooldown(u64),
    /// The requested byte range is not satisfiable for an object of this size.
    RangeNotSatisfiable(u64),
    /// The account backup quota would be exceeded.
    QuotaExceeded,
    /// The optional feature is not configured on this server.
    NotConfigured,
    /// A dependency failed; details stay in logs and never in the response.
    Internal,
    /// An OTP delivery adapter failed.
    DeliveryFailed,
}

impl ApiError {
    /// Returns the HTTP status and stable error code for this error.
    fn parts(&self) -> (StatusCode, &'static str, Option<u64>) {
        match self {
            Self::BadRequest(code) => (StatusCode::BAD_REQUEST, code, None),
            Self::Unauthorized => (StatusCode::UNAUTHORIZED, "unauthorized", None),
            Self::Forbidden => (StatusCode::FORBIDDEN, "forbidden", None),
            Self::NotFound => (StatusCode::NOT_FOUND, "not_found", None),
            Self::Conflict(code) => (StatusCode::CONFLICT, code, None),
            Self::RateLimited(retry) => {
                (StatusCode::TOO_MANY_REQUESTS, "rate_limited", Some(*retry))
            }
            Self::UsernameCooldown(retry) => (
                StatusCode::TOO_MANY_REQUESTS,
                "username_cooldown",
                Some(*retry),
            ),
            Self::RangeNotSatisfiable(_) => (
                StatusCode::RANGE_NOT_SATISFIABLE,
                "range_not_satisfiable",
                None,
            ),
            Self::QuotaExceeded => (StatusCode::PAYLOAD_TOO_LARGE, "quota_exceeded", None),
            Self::NotConfigured => (StatusCode::SERVICE_UNAVAILABLE, "not_configured", None),
            Self::Internal => (StatusCode::INTERNAL_SERVER_ERROR, "internal_error", None),
            Self::DeliveryFailed => (StatusCode::BAD_GATEWAY, "delivery_failed", None),
        }
    }
}

impl IntoResponse for ApiError {
    fn into_response(self) -> Response {
        let (status, code, retry_after) = self.parts();
        if let Some(seconds) = retry_after {
            let mut response = (status, Json(json!({ "error": code }))).into_response();
            if let Ok(value) = HeaderValue::from_str(&seconds.to_string()) {
                response.headers_mut().insert(header::RETRY_AFTER, value);
            }
            return response;
        }
        let mut response = (status, Json(json!({ "error": code }))).into_response();
        if let Self::RangeNotSatisfiable(total) = self
            && let Ok(value) = HeaderValue::from_str(&format!("bytes */{total}"))
        {
            response.headers_mut().insert(header::CONTENT_RANGE, value);
        }
        response
    }
}

impl From<StoreError> for ApiError {
    fn from(error: StoreError) -> Self {
        tracing::error!(error = ?error, "gateway store operation failed");
        Self::Internal
    }
}

impl From<sqlx::Error> for ApiError {
    fn from(error: sqlx::Error) -> Self {
        tracing::error!(error = ?error, "gateway database operation failed");
        Self::Internal
    }
}

impl From<SgError> for ApiError {
    fn from(error: SgError) -> Self {
        match error {
            SgError::InvalidSignature => Self::BadRequest("invalid_signature"),
            SgError::MalformedBundle => Self::BadRequest("malformed_bundle"),
            SgError::InvalidPublicKey => Self::BadRequest("invalid_public_key"),
            SgError::InvalidParameters => Self::BadRequest("invalid_parameters"),
            other => {
                tracing::warn!(error = ?other, "bundle crypto validation failed");
                Self::BadRequest("invalid_bundle")
            }
        }
    }
}
