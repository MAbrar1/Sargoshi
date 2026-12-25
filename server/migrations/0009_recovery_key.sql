-- @summary Recovery-key sign-in commitment stored per account (SG:ACC-13).
ALTER TABLE accounts ADD COLUMN recovery_key_hash text;
