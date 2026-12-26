//! @summary Integration tests for server-verified WebAuthn passkey registration, listing, testing, sign-in and removal (SG:ACC-07, SG:ACC-20).
use std::net::Ipv4Addr;

use axum::http::{Method, StatusCode};
use base64::Engine;
use base64::engine::general_purpose::URL_SAFE_NO_PAD;
use ring::rand::SystemRandom;
use ring::signature::{ECDSA_P256_SHA256_ASN1_SIGNING, EcdsaKeyPair, KeyPair};
use serde_json::{Value, json};
use sha2::{Digest, Sha256};

mod common;

use common::{register_account, request, test_env};

const RP_ID: &str = "sargoshi.app";
const ORIGIN: &str = "https://sargoshi.app";

struct SoftAuthenticator {
    credential_id: Vec<u8>,
    key: EcdsaKeyPair,
    rng: SystemRandom,
    counter: u32,
}

fn cbor_head(out: &mut Vec<u8>, major: u8, value: usize) {
    if value < 24 {
        out.push((major << 5) | value as u8);
    } else if value <= 0xff {
        out.push((major << 5) | 24);
        out.push(value as u8);
    } else if value <= 0xffff {
        out.push((major << 5) | 25);
        out.extend_from_slice(&(value as u16).to_be_bytes());
    } else {
        out.push((major << 5) | 26);
        out.extend_from_slice(&(value as u32).to_be_bytes());
    }
}

fn cbor_text(out: &mut Vec<u8>, text: &str) {
    cbor_head(out, 3, text.len());
    out.extend_from_slice(text.as_bytes());
}

fn cbor_bytes(out: &mut Vec<u8>, bytes: &[u8]) {
    cbor_head(out, 2, bytes.len());
    out.extend_from_slice(bytes);
}

fn cbor_int(out: &mut Vec<u8>, value: i64) {
    if value >= 0 {
        cbor_head(out, 0, value as usize);
    } else {
        cbor_head(out, 1, (-1 - value) as usize);
    }
}

impl SoftAuthenticator {
    fn new(tag: &str) -> Result<Self, String> {
        let rng = SystemRandom::new();
        let pkcs8 = EcdsaKeyPair::generate_pkcs8(&ECDSA_P256_SHA256_ASN1_SIGNING, &rng)
            .map_err(|_| "key generation failed".to_owned())?;
        let key = EcdsaKeyPair::from_pkcs8(&ECDSA_P256_SHA256_ASN1_SIGNING, pkcs8.as_ref(), &rng)
            .map_err(|_| "key parse failed".to_owned())?;
        let mut credential_id = b"sg-passkey-".to_vec();
        credential_id.extend_from_slice(tag.as_bytes());
        Ok(Self {
            credential_id,
            key,
            rng,
            counter: 0,
        })
    }

    fn cose_key(&self) -> Result<Vec<u8>, String> {
        let public = self.key.public_key().as_ref();
        if public.len() != 65 {
            return Err("unexpected public key length".to_owned());
        }
        let mut out = Vec::new();
        cbor_head(&mut out, 5, 5);
        cbor_int(&mut out, 1);
        cbor_int(&mut out, 2);
        cbor_int(&mut out, 3);
        cbor_int(&mut out, -7);
        cbor_int(&mut out, -1);
        cbor_int(&mut out, 1);
        cbor_int(&mut out, -2);
        cbor_bytes(&mut out, &public[1..33]);
        cbor_int(&mut out, -3);
        cbor_bytes(&mut out, &public[33..65]);
        Ok(out)
    }

    fn registration_response(&self, options: &Value) -> Result<Value, String> {
        let challenge = options
            .get("challenge")
            .and_then(Value::as_str)
            .ok_or_else(|| "missing challenge".to_owned())?;
        let mut auth_data = Sha256::digest(RP_ID.as_bytes()).to_vec();
        auth_data.push(0x45);
        auth_data.extend_from_slice(&[0_u8; 4]);
        auth_data.extend_from_slice(&[0_u8; 16]);
        let id_len = u16::try_from(self.credential_id.len())
            .map_err(|_| "credential id too long".to_owned())?;
        auth_data.extend_from_slice(&id_len.to_be_bytes());
        auth_data.extend_from_slice(&self.credential_id);
        auth_data.extend_from_slice(&self.cose_key()?);
        let mut attestation = Vec::new();
        cbor_head(&mut attestation, 5, 3);
        cbor_text(&mut attestation, "fmt");
        cbor_text(&mut attestation, "none");
        cbor_text(&mut attestation, "attStmt");
        cbor_head(&mut attestation, 5, 0);
        cbor_text(&mut attestation, "authData");
        cbor_bytes(&mut attestation, &auth_data);
        let client_data = format!(
            "{{\"type\":\"webauthn.create\",\"challenge\":\"{challenge}\",\"origin\":\"{ORIGIN}\",\"crossOrigin\":false}}"
        );
        Ok(json!({
            "id": URL_SAFE_NO_PAD.encode(&self.credential_id),
            "rawId": URL_SAFE_NO_PAD.encode(&self.credential_id),
            "type": "public-key",
            "response": {
                "attestationObject": URL_SAFE_NO_PAD.encode(&attestation),
                "clientDataJSON": URL_SAFE_NO_PAD.encode(client_data.as_bytes()),
            },
        }))
    }

    fn assertion_response(&mut self, options: &Value) -> Result<Value, String> {
        let challenge = options
            .get("challenge")
            .and_then(Value::as_str)
            .ok_or_else(|| "missing challenge".to_owned())?;
        self.counter = self.counter.saturating_add(1);
        let mut auth_data = Sha256::digest(RP_ID.as_bytes()).to_vec();
        auth_data.push(0x05);
        auth_data.extend_from_slice(&self.counter.to_be_bytes());
        let client_data = format!(
            "{{\"type\":\"webauthn.get\",\"challenge\":\"{challenge}\",\"origin\":\"{ORIGIN}\",\"crossOrigin\":false}}"
        );
        let mut signed = auth_data.clone();
        signed.extend_from_slice(&Sha256::digest(client_data.as_bytes()));
        let signature = self
            .key
            .sign(&self.rng, &signed)
            .map_err(|_| "signing failed".to_owned())?;
        Ok(json!({
            "id": URL_SAFE_NO_PAD.encode(&self.credential_id),
            "rawId": URL_SAFE_NO_PAD.encode(&self.credential_id),
            "type": "public-key",
            "response": {
                "authenticatorData": URL_SAFE_NO_PAD.encode(&auth_data),
                "clientDataJSON": URL_SAFE_NO_PAD.encode(client_data.as_bytes()),
                "signature": URL_SAFE_NO_PAD.encode(signature.as_ref()),
            },
        }))
    }
}

#[tokio::test]
async fn passkey_registration_test_signin_and_removal() {
    let Some(env) = test_env().await else {
        eprintln!("passkey integration test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = passkey_case(&env).await;
    assert!(result.is_ok(), "passkey case failed: {result:?}");
}

async fn passkey_case(env: &common::TestEnv) -> Result<(), String> {
    // SG:ACC-07 SG:ACC-20 — server verifies registration and assertion.
    let account = register_account(env, "passkey").await?;
    let ip = Ipv4Addr::new(198, 51, 100, 41);

    let (list_status, list_body) = request(
        env,
        Method::GET,
        "/v1/accounts/passkeys",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(list_status, StatusCode::OK, "list body: {list_body}");
    assert_eq!(
        list_body
            .get("passkeys")
            .and_then(Value::as_array)
            .map(Vec::len),
        Some(0)
    );

    let (unauth_options, _) = request(
        env,
        Method::POST,
        "/v1/accounts/passkeys/options",
        None,
        ip,
        Some(json!({ "name": "Phone", "kind": "passkey" })),
        None,
    )
    .await;
    assert_eq!(unauth_options, StatusCode::UNAUTHORIZED);

    let (bad_kind, _) = request(
        env,
        Method::POST,
        "/v1/accounts/passkeys/options",
        Some(&account.access_token),
        ip,
        Some(json!({ "name": "Phone", "kind": "unknown" })),
        None,
    )
    .await;
    assert_eq!(bad_kind, StatusCode::BAD_REQUEST);

    let authenticator = SoftAuthenticator::new("phone")?;
    let (options_status, options_body) = request(
        env,
        Method::POST,
        "/v1/accounts/passkeys/options",
        Some(&account.access_token),
        ip,
        Some(json!({ "name": "Phone", "kind": "passkey" })),
        None,
    )
    .await;
    assert_eq!(
        options_status,
        StatusCode::OK,
        "options body: {options_body}"
    );
    let challenge_id = options_body
        .get("challenge_id")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing challenge_id".to_owned())?
        .to_owned();
    let options = options_body
        .get("options")
        .ok_or_else(|| "missing options".to_owned())?;
    assert!(options.get("challenge").and_then(Value::as_str).is_some());
    assert!(options.pointer("/rp/id").and_then(Value::as_str).is_some());
    let registration = authenticator.registration_response(options)?;

    let (bad_verify, bad_body) = request(
        env,
        Method::POST,
        "/v1/accounts/passkeys",
        Some(&account.access_token),
        ip,
        Some(json!({
            "challenge_id": challenge_id,
            "credential": { "id": "forged", "rawId": "forged", "type": "public-key" },
        })),
        None,
    )
    .await;
    assert!(bad_verify.is_client_error(), "bad verify body: {bad_body}");

    let (register_status, register_body) = request(
        env,
        Method::POST,
        "/v1/accounts/passkeys",
        Some(&account.access_token),
        ip,
        Some(json!({
            "challenge_id": challenge_id,
            "credential": registration,
        })),
        None,
    )
    .await;
    assert_eq!(
        register_status,
        StatusCode::CREATED,
        "register body: {register_body}"
    );
    let passkey_id = register_body
        .get("id")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing passkey id".to_owned())?
        .to_owned();
    assert_eq!(
        register_body.get("kind").and_then(Value::as_str),
        Some("passkey")
    );
    assert_eq!(
        register_body.get("name").and_then(Value::as_str),
        Some("Phone")
    );
    assert!(
        register_body
            .get("created_at_ms")
            .and_then(Value::as_i64)
            .is_some()
    );

    // Replaying a consumed challenge must fail.
    let (replay_status, _) = request(
        env,
        Method::POST,
        "/v1/accounts/passkeys",
        Some(&account.access_token),
        ip,
        Some(json!({
            "challenge_id": challenge_id,
            "credential": registration,
        })),
        None,
    )
    .await;
    assert!(replay_status.is_client_error(), "replay body must fail");

    let (test_options_status, test_options_body) = request(
        env,
        Method::POST,
        &format!("/v1/accounts/passkeys/{passkey_id}/test/options"),
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(
        test_options_status,
        StatusCode::OK,
        "test options body: {test_options_body}"
    );
    let mut authenticator = authenticator;
    let assertion = authenticator.assertion_response(
        test_options_body
            .get("options")
            .ok_or_else(|| "missing test options".to_owned())?,
    )?;
    let test_challenge = test_options_body
        .get("challenge_id")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing test challenge".to_owned())?;
    let (test_status, test_body) = request(
        env,
        Method::POST,
        &format!("/v1/accounts/passkeys/{passkey_id}/test"),
        Some(&account.access_token),
        ip,
        Some(json!({
            "challenge_id": test_challenge,
            "credential": assertion,
        })),
        None,
    )
    .await;
    assert_eq!(test_status, StatusCode::OK, "test body: {test_body}");
    assert!(
        test_body
            .get("tested_at_ms")
            .and_then(Value::as_i64)
            .is_some()
    );
    assert!(
        test_body
            .get("last_used_at_ms")
            .and_then(Value::as_i64)
            .is_some()
    );

    // Sign-in by identifier verifies the assertion and returns a registration token.
    let (unknown_status, _) = request(
        env,
        Method::POST,
        "/v1/auth/passkey/options",
        None,
        ip,
        Some(json!({ "identifier": "missing@example.com" })),
        None,
    )
    .await;
    assert_eq!(unknown_status, StatusCode::UNAUTHORIZED);

    let (signin_options_status, signin_options_body) = request(
        env,
        Method::POST,
        "/v1/auth/passkey/options",
        None,
        ip,
        Some(json!({ "identifier": account.identifier })),
        None,
    )
    .await;
    assert_eq!(
        signin_options_status,
        StatusCode::OK,
        "signin options body: {signin_options_body}"
    );
    let signin_options = signin_options_body
        .get("options")
        .ok_or_else(|| "missing signin options".to_owned())?;
    let allow_ids: Vec<&str> = signin_options
        .get("allowCredentials")
        .and_then(Value::as_array)
        .map(|items| {
            items
                .iter()
                .filter_map(|item| item.get("id").and_then(Value::as_str))
                .collect()
        })
        .unwrap_or_default();
    assert_eq!(allow_ids.len(), 1, "allowCredentials: {signin_options}");
    let signin_assertion = authenticator.assertion_response(signin_options)?;

    let signin_challenge = signin_options_body
        .get("challenge_id")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing signin challenge".to_owned())?;

    let mut tampered = signin_assertion.clone();
    let signature = tampered
        .pointer("/response/signature")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing signature".to_owned())?;
    let mut bytes = URL_SAFE_NO_PAD
        .decode(signature)
        .map_err(|error| error.to_string())?;
    if let Some(first) = bytes.first_mut() {
        *first ^= 0x01;
    }
    tampered["response"]["signature"] = Value::String(URL_SAFE_NO_PAD.encode(bytes));
    let (tampered_status, _) = request(
        env,
        Method::POST,
        "/v1/auth/passkey/verify",
        None,
        ip,
        Some(json!({
            "challenge_id": signin_challenge,
            "credential": tampered,
        })),
        None,
    )
    .await;
    assert_eq!(tampered_status, StatusCode::UNAUTHORIZED);

    // The tampered attempt consumed the challenge, so request fresh options.
    let (_, signin_options_body) = request(
        env,
        Method::POST,
        "/v1/auth/passkey/options",
        None,
        ip,
        Some(json!({ "username": account.username })),
        None,
    )
    .await;
    let signin_options = signin_options_body
        .get("options")
        .ok_or_else(|| "missing signin options".to_owned())?;
    let signin_assertion = authenticator.assertion_response(signin_options)?;
    let signin_challenge = signin_options_body
        .get("challenge_id")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing signin challenge".to_owned())?;
    let (verify_status, verify_body) = request(
        env,
        Method::POST,
        "/v1/auth/passkey/verify",
        None,
        ip,
        Some(json!({
            "challenge_id": signin_challenge,
            "credential": signin_assertion,
        })),
        None,
    )
    .await;
    assert_eq!(verify_status, StatusCode::OK, "verify body: {verify_body}");
    assert!(
        verify_body
            .get("registration_token")
            .and_then(Value::as_str)
            .is_some_and(|token| token.starts_with("rt_"))
    );

    let (after_test_list, after_list_body) = request(
        env,
        Method::GET,
        "/v1/accounts/passkeys",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(after_test_list, StatusCode::OK);
    assert!(
        after_list_body
            .pointer("/passkeys/0/last_used_at_ms")
            .and_then(Value::as_i64)
            .is_some()
    );

    let (delete_status, _) = request(
        env,
        Method::DELETE,
        &format!("/v1/accounts/passkeys/{passkey_id}"),
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(delete_status, StatusCode::NO_CONTENT);
    let (delete_again, _) = request(
        env,
        Method::DELETE,
        &format!("/v1/accounts/passkeys/{passkey_id}"),
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(delete_again, StatusCode::NOT_FOUND);
    Ok(())
}
