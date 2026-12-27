-- @summary Forward-only migration for account lifecycle: deletion undo window, data exports and inactive account reminders (SG:ACC-05, SG:ACC-15, SG:ACC-18).
ALTER TABLE accounts ADD COLUMN deletion_requested_at timestamptz;
ALTER TABLE accounts ADD COLUMN purge_after timestamptz;
ALTER TABLE accounts ADD COLUMN inactivity_months integer
    CHECK (inactivity_months IS NULL OR inactivity_months IN (6, 12, 24));
ALTER TABLE accounts ADD COLUMN inactivity_reminder_stage integer NOT NULL DEFAULT 0
    CHECK (inactivity_reminder_stage >= 0 AND inactivity_reminder_stage <= 3);
ALTER TABLE accounts ADD COLUMN data_export_requested_at timestamptz;
ALTER TABLE accounts ADD COLUMN last_seen_at timestamptz;
UPDATE accounts SET last_seen_at = created_at WHERE last_seen_at IS NULL;
