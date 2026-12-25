-- @summary Username changes: 30-day cooldown timestamp and reserved old usernames held only for the previous owner for 30 days.
ALTER TABLE accounts ADD COLUMN username_changed_at timestamptz;

CREATE TABLE reserved_usernames (
    username citext PRIMARY KEY,
    account_id uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    reserved_until timestamptz NOT NULL,
    created_at timestamptz NOT NULL
);

CREATE INDEX reserved_usernames_account_idx ON reserved_usernames(account_id);
