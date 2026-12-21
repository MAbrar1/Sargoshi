-- @summary Auth tokens, single-use registration tokens, OTP challenge hardening and rate-limit events (SG:ENG-18).
-- Forward-only migration: there is no down script. Every statement runs in
-- the sqlx migration transaction; a failure leaves no partial schema.

ALTER TABLE otp_challenges
    ADD COLUMN consumed_at timestamptz,
    ADD CONSTRAINT otp_challenges_attempts_max CHECK (attempts <= 5),
    ADD CONSTRAINT otp_challenges_identifier_len CHECK (octet_length(identifier_hmac) = 32),
    ADD CONSTRAINT otp_challenges_code_len CHECK (octet_length(code_hmac) = 32);

CREATE TABLE registration_tokens (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    identifier_hmac bytea NOT NULL CHECK (octet_length(identifier_hmac) = 32),
    device_name text NOT NULL CHECK (char_length(device_name) BETWEEN 1 AND 64),
    token_hash bytea NOT NULL UNIQUE CHECK (octet_length(token_hash) = 32),
    expires_at timestamptz NOT NULL,
    consumed_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX registration_tokens_expires_idx ON registration_tokens (expires_at);

CREATE TABLE access_tokens (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    device_id uuid NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
    token_hash bytea NOT NULL UNIQUE CHECK (octet_length(token_hash) = 32),
    expires_at timestamptz NOT NULL,
    revoked_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX access_tokens_device_idx ON access_tokens (device_id);

CREATE TABLE rate_limit_events (
    id bigserial PRIMARY KEY,
    bucket bytea NOT NULL CHECK (octet_length(bucket) = 32),
    at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX rate_limit_events_bucket_idx ON rate_limit_events (bucket, at);
