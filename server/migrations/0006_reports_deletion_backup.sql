-- @summary Forward-only migration for wipe command signatures, fallback alert email, age band and backup blob metadata (SG:ENG-24, SG:ENG-25).
ALTER TABLE device_wipes ADD COLUMN command_signature text;
ALTER TABLE registration_tokens ADD COLUMN alert_email text;
ALTER TABLE accounts ADD COLUMN alert_email text
    CHECK (alert_email IS NULL OR octet_length(alert_email) <= 254);
ALTER TABLE accounts ADD COLUMN age_band text
    CHECK (age_band IS NULL OR age_band IN ('under_13', '13_15', '16_over'));
ALTER TABLE accounts ADD COLUMN age_band_set_at timestamptz;
ALTER TABLE accounts ADD COLUMN backup_tier text NOT NULL DEFAULT 'free'
    CHECK (backup_tier IN ('free', 'paid'));

CREATE TABLE backup_blobs (
    id text NOT NULL CHECK (id ~ '^[A-Za-z0-9_-]{8,128}$'),
    account_id uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    size bigint NOT NULL CHECK (size > 0),
    created_at timestamptz NOT NULL DEFAULT now(),
    last_ref_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (account_id, id)
);
CREATE INDEX backup_blobs_account_idx ON backup_blobs (account_id, id);
CREATE INDEX reports_reported_idx ON reports (reported);
CREATE INDEX appeals_report_idx ON appeals (report_id);
