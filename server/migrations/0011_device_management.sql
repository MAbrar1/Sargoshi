-- @summary Forward-only migration for linked device management: platform, app version, location class and last IP class columns (SG:ACC-03, SG:ACC-04).
ALTER TABLE devices ADD COLUMN platform text NOT NULL DEFAULT 'android';
ALTER TABLE devices ADD COLUMN app_version text NOT NULL DEFAULT '';
ALTER TABLE devices ADD COLUMN location_class text NOT NULL DEFAULT 'local_network';
ALTER TABLE devices ADD COLUMN last_ip_class text NOT NULL DEFAULT 'local_network';
UPDATE devices SET last_seen_at = created_at WHERE last_seen_at IS NULL;
