-- @summary Server-verified WebAuthn passkey and security-key credentials plus one-time ceremony challenges (SG:ACC-07, SG:ACC-20).
CREATE TABLE passkey_credentials (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    credential_id text NOT NULL UNIQUE,
    passkey_json text NOT NULL,
    name text NOT NULL,
    kind text NOT NULL CHECK (kind IN ('passkey', 'security_key')),
    created_at timestamptz NOT NULL,
    last_used_at timestamptz,
    tested_at timestamptz
);
CREATE INDEX passkey_credentials_account_idx ON passkey_credentials (account_id);

CREATE TABLE passkey_challenges (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    purpose text NOT NULL CHECK (purpose IN ('register', 'test', 'signin')),
    credential_row uuid REFERENCES passkey_credentials(id) ON DELETE CASCADE,
    name text,
    kind text,
    state_json text NOT NULL,
    created_at timestamptz NOT NULL,
    expires_at timestamptz NOT NULL,
    consumed_at timestamptz
);
CREATE INDEX passkey_challenges_account_idx ON passkey_challenges (account_id, purpose);
