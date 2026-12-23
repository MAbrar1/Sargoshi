-- @summary Forward-only migration for scheduled sealed envelopes, check-in timers and signed update rollback state (SG:ENG-26).
CREATE TABLE scheduled_envelopes (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    recipient_account uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    release_at timestamptz NOT NULL,
    next_release_at timestamptz NOT NULL,
    repeat_every_s bigint CHECK (repeat_every_s IS NULL OR (repeat_every_s >= 60 AND repeat_every_s <= 31536000)),
    repeat_until timestamptz,
    payload_ref text NOT NULL UNIQUE,
    payload_bytes integer NOT NULL CHECK (payload_bytes > 0 AND payload_bytes <= 16777216),
    release_count bigint NOT NULL DEFAULT 0 CHECK (release_count >= 0),
    created_at timestamptz NOT NULL DEFAULT now(),
    released_at timestamptz,
    completed_at timestamptz,
    canceled_at timestamptz,
    CHECK (repeat_until IS NULL OR repeat_until > release_at)
);
CREATE INDEX scheduled_envelopes_due_idx ON scheduled_envelopes (next_release_at)
    WHERE canceled_at IS NULL AND completed_at IS NULL;
CREATE INDEX scheduled_envelopes_account_idx ON scheduled_envelopes (account_id);

CREATE TABLE checkins (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    deadline timestamptz NOT NULL,
    interval_secs bigint NOT NULL CHECK (interval_secs > 0 AND interval_secs <= 31536000),
    heartbeat_at timestamptz,
    payload_ref text NOT NULL UNIQUE,
    payload_bytes integer NOT NULL CHECK (payload_bytes > 0 AND payload_bytes <= 16777216),
    created_at timestamptz NOT NULL DEFAULT now(),
    released_at timestamptz,
    canceled_at timestamptz,
    CHECK (heartbeat_at IS NULL OR heartbeat_at >= created_at)
);
CREATE INDEX checkins_due_idx ON checkins (deadline) WHERE canceled_at IS NULL AND released_at IS NULL;
CREATE INDEX checkins_account_idx ON checkins (account_id);

CREATE TABLE update_manifest_state (
    id smallint PRIMARY KEY CHECK (id = 1),
    max_version bigint NOT NULL CHECK (max_version > 0),
    updated_at timestamptz NOT NULL DEFAULT now()
);
