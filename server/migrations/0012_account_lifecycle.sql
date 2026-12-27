-- @summary Forward-only migration for account deletion undo, inactive account manager and account security alerts (SG:ACC-05, SG:ACC-15, SG:ACC-18, SG:ALR-01, SG:ALR-03, SG:ALR-07).
ALTER TABLE accounts ADD COLUMN deletion_requested_at timestamptz;
ALTER TABLE accounts ADD COLUMN deletion_purge_at timestamptz;
ALTER TABLE accounts ADD COLUMN inactive_after_months integer NOT NULL DEFAULT 12
    CHECK (inactive_after_months IN (0, 6, 12, 24));
ALTER TABLE accounts ADD COLUMN last_active_at timestamptz NOT NULL DEFAULT now();
ALTER TABLE accounts ADD COLUMN inactivity_reminder_stage integer NOT NULL DEFAULT 0
    CHECK (inactivity_reminder_stage IN (0, 1, 7, 30));

CREATE TABLE account_alerts (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    alert_id text NOT NULL CHECK (alert_id IN ('ALR-01', 'ALR-03', 'ALR-07', 'inactivity_reminder')),
    payload jsonb NOT NULL DEFAULT '{}'::jsonb,
    created_at timestamptz NOT NULL DEFAULT now(),
    acknowledged_at timestamptz
);
CREATE INDEX account_alerts_account_idx ON account_alerts (account_id, created_at DESC);
