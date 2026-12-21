-- @summary Initial gateway schema for accounts, devices, keys, OTP, refresh tokens, push, media, reports and appeals (SG:ENG-17).
-- Forward-only migration: sqlx applies it once and never runs a down script.
CREATE EXTENSION IF NOT EXISTS citext;

CREATE TABLE accounts (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    username citext NOT NULL UNIQUE,
    display_name text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    deleted_at timestamptz
);

CREATE TABLE devices (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    name text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    last_seen_at timestamptz,
    revoked_at timestamptz
);
CREATE INDEX devices_account_id_idx ON devices (account_id);

CREATE TABLE identity_keys (
    device_id uuid PRIMARY KEY REFERENCES devices(id) ON DELETE CASCADE,
    signing_pub bytea NOT NULL CHECK (octet_length(signing_pub) = 32),
    dh_pub bytea NOT NULL CHECK (octet_length(dh_pub) = 32),
    dh_sig bytea NOT NULL CHECK (octet_length(dh_sig) = 64)
);

CREATE TABLE signed_prekeys (
    device_id uuid NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
    id integer NOT NULL,
    pub bytea NOT NULL CHECK (octet_length(pub) = 32),
    sig bytea NOT NULL CHECK (octet_length(sig) = 64),
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (device_id, id)
);

CREATE TABLE pq_prekeys (
    device_id uuid NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
    id integer NOT NULL,
    ek bytea NOT NULL CHECK (octet_length(ek) = 1184),
    sig bytea NOT NULL CHECK (octet_length(sig) = 64),
    last_resort boolean NOT NULL DEFAULT false,
    PRIMARY KEY (device_id, id)
);

CREATE TABLE one_time_prekeys (
    device_id uuid NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
    id integer NOT NULL,
    pub bytea NOT NULL CHECK (octet_length(pub) = 32),
    consumed_at timestamptz,
    PRIMARY KEY (device_id, id)
);

CREATE TABLE otp_challenges (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    identifier_hmac bytea NOT NULL,
    code_hmac bytea NOT NULL,
    attempts integer NOT NULL DEFAULT 0 CHECK (attempts >= 0),
    expires_at timestamptz NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX otp_challenges_identifier_idx ON otp_challenges (identifier_hmac, expires_at);

CREATE TABLE refresh_tokens (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    device_id uuid NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
    hash bytea NOT NULL UNIQUE,
    rotated_at timestamptz,
    revoked_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT now(),
    expires_at timestamptz NOT NULL
);
CREATE INDEX refresh_tokens_device_idx ON refresh_tokens (device_id);

CREATE TABLE push_tokens (
    device_id uuid NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
    platform text NOT NULL CHECK (platform IN ('android', 'ios')),
    token text NOT NULL,
    PRIMARY KEY (device_id, platform)
);

CREATE TABLE media_blobs (
    id text PRIMARY KEY,
    owner_account uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    size bigint NOT NULL CHECK (size >= 0),
    sha256 bytea NOT NULL CHECK (octet_length(sha256) = 32),
    created_at timestamptz NOT NULL DEFAULT now(),
    last_ref_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE reports (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    reporter uuid REFERENCES accounts(id) ON DELETE SET NULL,
    reported uuid REFERENCES accounts(id) ON DELETE SET NULL,
    reason text NOT NULL,
    payload bytea,
    status text NOT NULL DEFAULT 'unverified',
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE appeals (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    report_id uuid NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
    "text" text NOT NULL,
    status text NOT NULL DEFAULT 'open',
    decided_by uuid REFERENCES accounts(id) ON DELETE SET NULL,
    decided_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT now()
);
