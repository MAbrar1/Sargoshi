//! @summary Gateway auth HTTP routes for one-time codes, accounts and token refresh (SG:ENG-18).
use std::net::SocketAddr;

use axum::Json;
use axum::extract::{ConnectInfo, State};
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use serde::{Deserialize, Serialize};
use sg_auth::AuthError;

use crate::GatewayState;

#[derive(Deserialize)]
pub(crate) struct OtpRequest {
    identifier: String,
}

#[derive(Serialize)]
struct OtpAccepted {
    status: &'static str,
    expires_in: i64,
}

#[derive(Deserialize)]
pub(crate) struct VerifyRequest {
    identifier: String,
    code: String,
    device_name: String,
    registration_lock_pin: Option<String>,
}

#[derive(Deserialize)]
pub(crate) struct AccountRequest {
    registration_token: String,
    username: String,
    display_name: String,
}

#[derive(Deserialize)]
pub(crate) struct RefreshRequest {
    refresh_token: String,
}

#[derive(Serialize)]
struct ErrorBody {
    error: &'static str,
}

/// `POST /v1/auth/otp`: requests a one-time code by email or SMS.
pub(crate) async fn request_otp(
    State(state): State<GatewayState>,
    ConnectInfo(peer): ConnectInfo<SocketAddr>,
    Json(body): Json<OtpRequest>,
) -> Response {
    match state.auth().request_otp(&body.identifier, peer.ip()).await {
        Ok(()) => (
            StatusCode::ACCEPTED,
            Json(OtpAccepted {
                status: "sent",
                expires_in: state.auth().otp_policy().ttl_seconds,
            }),
        )
            .into_response(),
        Err(error) => error_response(&error),
    }
}

/// `POST /v1/auth/verify`: verifies a code and returns a registration token.
pub(crate) async fn verify_otp(
    State(state): State<GatewayState>,
    ConnectInfo(peer): ConnectInfo<SocketAddr>,
    Json(body): Json<VerifyRequest>,
) -> Response {
    match state
        .auth()
        .verify_otp_with_lock(
            &body.identifier,
            &body.code,
            &body.device_name,
            body.registration_lock_pin.as_deref(),
            peer.ip(),
        )
        .await
    {
        Ok(result) => (StatusCode::OK, Json(result)).into_response(),
        Err(error) => error_response(&error),
    }
}

/// `POST /v1/accounts`: creates an account and device from a registration token.
pub(crate) async fn create_account(
    State(state): State<GatewayState>,
    ConnectInfo(peer): ConnectInfo<SocketAddr>,
    Json(body): Json<AccountRequest>,
) -> Response {
    match state
        .auth()
        .create_account(
            &body.registration_token,
            &body.username,
            &body.display_name,
            peer.ip(),
        )
        .await
    {
        Ok(session) => (StatusCode::CREATED, Json(session)).into_response(),
        Err(error) => error_response(&error),
    }
}

/// `POST /v1/auth/refresh`: rotates a refresh token and returns new tokens.
pub(crate) async fn refresh_tokens(
    State(state): State<GatewayState>,
    ConnectInfo(peer): ConnectInfo<SocketAddr>,
    Json(body): Json<RefreshRequest>,
) -> Response {
    match state
        .auth()
        .refresh_tokens(&body.refresh_token, peer.ip())
        .await
    {
        Ok(session) => (StatusCode::OK, Json(session)).into_response(),
        Err(error) => error_response(&error),
    }
}

pub(crate) fn error_response(error: &AuthError) -> Response {
    let (status, code) = match error {
        AuthError::InvalidIdentifier => (StatusCode::BAD_REQUEST, "invalid_identifier"),
        AuthError::InvalidDeviceName => (StatusCode::BAD_REQUEST, "invalid_device_name"),
        AuthError::InvalidUsername => (StatusCode::BAD_REQUEST, "invalid_username"),
        AuthError::UsernameReserved => (StatusCode::BAD_REQUEST, "username_reserved"),
        AuthError::InvalidDisplayName => (StatusCode::BAD_REQUEST, "invalid_display_name"),
        AuthError::IdentifierTaken => (StatusCode::CONFLICT, "identifier_taken"),
        AuthError::InvalidAccessToken => (StatusCode::UNAUTHORIZED, "invalid_access_token"),
        AuthError::KeyNotFound => (StatusCode::NOT_FOUND, "not_found"),
        AuthError::InvalidKeyBundle => (StatusCode::BAD_REQUEST, "invalid_key_bundle"),
        AuthError::DeviceForbidden => (StatusCode::FORBIDDEN, "device_forbidden"),
        AuthError::RegistrationLockRequired => {
            (StatusCode::FORBIDDEN, "registration_lock_required")
        }
        AuthError::InvalidRegistrationLockPin => {
            (StatusCode::UNAUTHORIZED, "invalid_registration_lock_pin")
        }
        AuthError::InvalidRegistrationLockPinShape => {
            (StatusCode::BAD_REQUEST, "invalid_registration_lock_pin")
        }
        AuthError::RegistrationLockNotSet => (StatusCode::BAD_REQUEST, "registration_lock_not_set"),
        AuthError::InvalidCode => (StatusCode::UNAUTHORIZED, "invalid_code"),
        AuthError::CodeExpired => (StatusCode::UNAUTHORIZED, "code_expired"),
        AuthError::CodeReplay => (StatusCode::UNAUTHORIZED, "code_replay"),
        AuthError::TooManyAttempts => (StatusCode::TOO_MANY_REQUESTS, "too_many_attempts"),
        AuthError::RateLimited => (StatusCode::TOO_MANY_REQUESTS, "rate_limited"),
        AuthError::InvalidRegistrationToken => {
            (StatusCode::UNAUTHORIZED, "invalid_registration_token")
        }
        AuthError::UsernameTaken => (StatusCode::CONFLICT, "username_taken"),
        AuthError::InvalidRefreshToken => (StatusCode::UNAUTHORIZED, "invalid_refresh_token"),
        AuthError::RefreshTokenReused => (StatusCode::UNAUTHORIZED, "refresh_token_reused"),
        AuthError::DeviceRevoked => (StatusCode::UNAUTHORIZED, "device_revoked"),
        AuthError::DeliveryFailed => (StatusCode::BAD_GATEWAY, "delivery_failed"),
        AuthError::MissingConfig(_)
        | AuthError::InvalidConfig(_)
        | AuthError::RandomnessUnavailable
        | AuthError::Database(_) => (StatusCode::INTERNAL_SERVER_ERROR, "server_error"),
        _ => (StatusCode::INTERNAL_SERVER_ERROR, "server_error"),
    };
    (status, Json(ErrorBody { error: code })).into_response()
}
