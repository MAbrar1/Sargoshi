-- @summary Username lookup handles, account identifier binding and Argon2id registration lock columns (SG:ENG-19).
-- Forward-only migration: there is no down script. Every statement runs in
-- the sqlx migration transaction; a failure leaves no partial schema.

ALTER TABLE accounts
    ADD COLUMN identifier_hmac bytea,
    ADD COLUMN lookup_handle_hash bytea,
    ADD COLUMN registration_lock_salt bytea,
    ADD COLUMN registration_lock_hash bytea,
    ADD COLUMN registration_lock_updated_at timestamptz,
    ADD CONSTRAINT accounts_identifier_hmac_key UNIQUE (identifier_hmac),
    ADD CONSTRAINT accounts_lookup_handle_hash_key UNIQUE (lookup_handle_hash),
    ADD CONSTRAINT accounts_identifier_hmac_len
        CHECK (identifier_hmac IS NULL OR octet_length(identifier_hmac) = 32),
    ADD CONSTRAINT accounts_lookup_handle_hash_len
        CHECK (lookup_handle_hash IS NULL OR octet_length(lookup_handle_hash) = 32),
    ADD CONSTRAINT accounts_registration_lock_pair
        CHECK (
            (registration_lock_salt IS NULL AND registration_lock_hash IS NULL)
            OR (octet_length(registration_lock_salt) = 16
                AND octet_length(registration_lock_hash) = 32)
        );

CREATE INDEX accounts_registration_lock_idx ON accounts (registration_lock_updated_at)
    WHERE registration_lock_hash IS NOT NULL;
