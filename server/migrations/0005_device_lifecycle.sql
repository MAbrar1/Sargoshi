-- @summary Forward-only migration for device linking approvals, contact links, burner usernames and remote wipe flags (SG:ENG-24).
ALTER TABLE devices ADD COLUMN approved_at timestamptz;
UPDATE devices SET approved_at = created_at WHERE approved_at IS NULL;
ALTER TABLE devices ALTER COLUMN approved_at SET DEFAULT now();
ALTER TABLE devices ADD COLUMN approval_state text NOT NULL DEFAULT 'approved'
    CHECK (approval_state IN ('pending', 'approved', 'denied'));
ALTER TABLE devices ADD COLUMN denied_at timestamptz;

CREATE TABLE device_link_requests (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    identifier_hmac bytea NOT NULL,
    device_id uuid NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
    poll_token_hash bytea NOT NULL UNIQUE,
    match_code text NOT NULL,
    status text NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending', 'approved', 'denied')),
    signals text[] NOT NULL DEFAULT '{}',
    created_at timestamptz NOT NULL,
    expires_at timestamptz NOT NULL,
    decided_at timestamptz,
    decided_by_device uuid REFERENCES devices(id) ON DELETE SET NULL,
    decision_source text CHECK (decision_source IN ('existing_device', 'fallback')),
    fallback_alerted_at timestamptz,
    tokens_issued_at timestamptz,
    completed_at timestamptz
);
CREATE INDEX device_link_requests_account_idx ON device_link_requests (account_id, status);
CREATE UNIQUE INDEX device_link_requests_device_pending_idx
    ON device_link_requests (device_id) WHERE status = 'pending';

CREATE TABLE contact_links (
    account_id uuid PRIMARY KEY REFERENCES accounts(id) ON DELETE CASCADE,
    token_hash bytea NOT NULL UNIQUE,
    generation bigint NOT NULL CHECK (generation > 0),
    schedule text NOT NULL CHECK (schedule IN ('weekly', 'monthly', 'manual')),
    rotated_at timestamptz NOT NULL,
    expires_at timestamptz,
    revoked_at timestamptz
);

CREATE TABLE burner_usernames (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    username citext NOT NULL UNIQUE,
    created_at timestamptz NOT NULL,
    expires_at timestamptz NOT NULL,
    revoked_at timestamptz
);
CREATE INDEX burner_usernames_account_idx ON burner_usernames (account_id);

CREATE TABLE device_wipes (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    device_id uuid NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
    account_id uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    requested_by uuid NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
    requested_at timestamptz NOT NULL,
    undo_until timestamptz NOT NULL,
    cancelled_at timestamptz,
    acknowledged_at timestamptz,
    receipt text CHECK (receipt IS NULL OR octet_length(receipt) <= 512)
);
CREATE UNIQUE INDEX device_wipes_one_active_idx
    ON device_wipes (device_id) WHERE cancelled_at IS NULL AND acknowledged_at IS NULL;
CREATE INDEX device_wipes_account_idx ON device_wipes (account_id);
