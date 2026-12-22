-- @summary Forward-only migration for resumable encrypted media uploads, chunk metadata and retention (SG:ENG-22).
ALTER TABLE media_blobs
    ADD COLUMN expected_size bigint NOT NULL DEFAULT 0 CHECK (expected_size >= 0),
    ADD COLUMN chunk_size integer NOT NULL DEFAULT 1048576 CHECK (chunk_size > 0),
    ADD COLUMN chunk_count integer NOT NULL DEFAULT 0 CHECK (chunk_count >= 0 AND chunk_count <= 2048),
    ADD COLUMN completed_at timestamptz;
ALTER TABLE media_blobs
    ADD CONSTRAINT media_blobs_size_cap CHECK (size <= 2147483648) NOT VALID;
ALTER TABLE media_blobs
    ADD CONSTRAINT media_blobs_expected_size_cap CHECK (expected_size <= 2147483648) NOT VALID;

CREATE TABLE media_chunks (
    media_id text NOT NULL REFERENCES media_blobs(id) ON DELETE CASCADE,
    chunk_index integer NOT NULL CHECK (chunk_index >= 0 AND chunk_index < 2048),
    size integer NOT NULL CHECK (size > 0 AND size <= 1048576),
    sha256 bytea NOT NULL CHECK (octet_length(sha256) = 32),
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (media_id, chunk_index)
);

CREATE INDEX media_blobs_last_ref_idx ON media_blobs (last_ref_at);
CREATE INDEX media_blobs_owner_idx ON media_blobs (owner_account);
