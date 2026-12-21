//! @summary Gateway identity routes for key bundle upload/fetch, blinded lookup and registration lock (SG:ENG-19).
use axum::Json;
use axum::extract::{Path, State};
use axum::http::{HeaderMap, StatusCode, header};
use axum::response::{IntoResponse, Response};
use serde::{Deserialize, Serialize};
use sg_auth::{AuthError, DeviceKeyBundle, KeyBundleUpload, KeyCount, KeysUploaded, Session};

use crate::GatewayState;
use crate::auth::error_response;

#[derive(Serialize)]
struct BundlesResponse {
    bundles: Vec<DeviceKeyBundle>,
}

#[derive(Deserialize)]
pub(crate) struct LookupRequest {
    lookup_handle: String,
}

#[derive(Deserialize)]
pub(crate) struct SetRegistrationLockRequest {
    pin: String,
    current_pin: Option<String>,
}

#[derive(Deserialize)]
pub(crate) struct RemoveRegistrationLockRequest {
    pin: String,
}

async fn authenticated_session(
    state: &GatewayState,
    headers: &HeaderMap,
) -> Result<Session, AuthError> {
    let value = headers
        .get(header::AUTHORIZATION)
        .and_then(|value| value.to_str().ok())
        .ok_or(AuthError::InvalidAccessToken)?;
    let (scheme, token) = value.split_once(' ').ok_or(AuthError::InvalidAccessToken)?;
    if !scheme.eq_ignore_ascii_case("bearer") || token.is_empty() || token.contains(' ') {
        return Err(AuthError::InvalidAccessToken);
    }
    state.auth().authenticate_access(token).await
}

/// `PUT /v1/keys/{name}` where `name` is the authenticated device id.
pub(crate) async fn upload(
    State(state): State<GatewayState>,
    Path(device_id): Path<String>,
    headers: HeaderMap,
    Json(body): Json<KeyBundleUpload>,
) -> Response {
    let session = match authenticated_session(&state, &headers).await {
        Ok(session) => session,
        Err(error) => return error_response(&error),
    };
    match state.auth().upload_keys(&session, &device_id, &body).await {
        Ok(KeysUploaded { one_time_prekeys }) => {
            (StatusCode::OK, Json(KeysUploaded { one_time_prekeys })).into_response()
        }
        Err(error) => error_response(&error),
    }
}

/// `GET /v1/keys/count`: remaining one-time prekeys for the calling device.
pub(crate) async fn count(State(state): State<GatewayState>, headers: HeaderMap) -> Response {
    let session = match authenticated_session(&state, &headers).await {
        Ok(session) => session,
        Err(error) => return error_response(&error),
    };
    match state.auth().key_count(&session).await {
        Ok(KeyCount { one_time_prekeys }) => {
            (StatusCode::OK, Json(KeyCount { one_time_prekeys })).into_response()
        }
        Err(error) => error_response(&error),
    }
}

/// `GET /v1/keys/{name}`: exact username key lookup, consuming one OPK per device.
pub(crate) async fn fetch_by_username(
    State(state): State<GatewayState>,
    Path(username): Path<String>,
    headers: HeaderMap,
) -> Response {
    let session = match authenticated_session(&state, &headers).await {
        Ok(session) => session,
        Err(error) => return error_response(&error),
    };
    match state
        .auth()
        .fetch_bundles_by_username(&session, &username)
        .await
    {
        Ok(bundles) => (StatusCode::OK, Json(BundlesResponse { bundles })).into_response(),
        Err(error) => error_response(&error),
    }
}

/// `POST /v1/keys/lookup`: blinded lookup by random handle, same response shape as username fetch.
pub(crate) async fn lookup(
    State(state): State<GatewayState>,
    headers: HeaderMap,
    Json(body): Json<LookupRequest>,
) -> Response {
    let session = match authenticated_session(&state, &headers).await {
        Ok(session) => session,
        Err(error) => return error_response(&error),
    };
    match state
        .auth()
        .fetch_bundles_by_handle(&session, &body.lookup_handle)
        .await
    {
        Ok(bundles) => (StatusCode::OK, Json(BundlesResponse { bundles })).into_response(),
        Err(error) => error_response(&error),
    }
}

/// `PUT /v1/accounts/registration-lock`: set or change the account registration lock PIN.
pub(crate) async fn set_registration_lock(
    State(state): State<GatewayState>,
    headers: HeaderMap,
    Json(body): Json<SetRegistrationLockRequest>,
) -> Response {
    let session = match authenticated_session(&state, &headers).await {
        Ok(session) => session,
        Err(error) => return error_response(&error),
    };
    match state
        .auth()
        .set_registration_lock(&session, &body.pin, body.current_pin.as_deref())
        .await
    {
        Ok(()) => StatusCode::NO_CONTENT.into_response(),
        Err(error) => error_response(&error),
    }
}

/// `DELETE /v1/accounts/registration-lock`: remove the registration lock PIN after verifying it.
pub(crate) async fn remove_registration_lock(
    State(state): State<GatewayState>,
    headers: HeaderMap,
    Json(body): Json<RemoveRegistrationLockRequest>,
) -> Response {
    let session = match authenticated_session(&state, &headers).await {
        Ok(session) => session,
        Err(error) => return error_response(&error),
    };
    match state
        .auth()
        .remove_registration_lock(&session, &body.pin)
        .await
    {
        Ok(()) => StatusCode::NO_CONTENT.into_response(),
        Err(error) => error_response(&error),
    }
}
