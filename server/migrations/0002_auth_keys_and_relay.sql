-- @summary Forward-only migration for OTP consumption, registration and access tokens, registration lock, idempotency records and bundle metadata (SG:ENG-18, SG:ENG-19, SG:ENG-20).
ALTER TABLE otp_challenges ADD COLUMN consumed_at timestamptz;
ALTER TABLE accounts ADD COLUMN registration_lock_hash text;

CREATE TABLE account_identifiers (
    account_id uuid PRIMARY KEY REFERENCES accounts(id) ON DELETE CASCADE,
    identifier_hmac bytea NOT NULL UNIQUE
);

CREATE TABLE registration_tokens (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    token_hash bytea NOT NULL UNIQUE,
    identifier_hmac bytea NOT NULL,
    expires_at timestamptz NOT NULL,
    consumed_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX registration_tokens_expires_idx ON registration_tokens (expires_at);

CREATE TABLE access_tokens (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    device_id uuid NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
    hash bytea NOT NULL UNIQUE,
    expires_at timestamptz NOT NULL,
    revoked_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX access_tokens_device_idx ON access_tokens (device_id);

CREATE TABLE idempotency_keys (
    account_id uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    scope text NOT NULL,
    key_hash bytea NOT NULL,
    request_hash bytea NOT NULL,
    response_status integer NOT NULL,
    response_body text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (account_id, scope, key_hash)
);
CREATE INDEX idempotency_keys_created_idx ON idempotency_keys (created_at);

ALTER TABLE one_time_prekeys ADD COLUMN created_at timestamptz NOT NULL DEFAULT now();
