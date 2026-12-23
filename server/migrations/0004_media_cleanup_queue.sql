-- @summary Forward-only migration for durable media cleanup after hard account deletion (SG:ENG-22).
CREATE TABLE media_delete_queue (
    media_id text PRIMARY KEY,
    queued_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX media_delete_queue_queued_idx ON media_delete_queue (queued_at);

CREATE FUNCTION queue_media_cleanup() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO media_delete_queue (media_id) VALUES (OLD.id)
    ON CONFLICT (media_id) DO NOTHING;
    RETURN OLD;
END;
$$;

CREATE TRIGGER media_blobs_queue_cleanup
AFTER DELETE ON media_blobs
FOR EACH ROW EXECUTE FUNCTION queue_media_cleanup();
