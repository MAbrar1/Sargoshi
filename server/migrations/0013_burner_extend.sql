-- @summary Forward-only migration for one-time burner username extension: records when a burner was extended (SG:PER-02).
ALTER TABLE burner_usernames ADD COLUMN extended_at timestamptz;
