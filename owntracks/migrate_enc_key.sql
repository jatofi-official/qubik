-- Migration for an existing owntracks database: per-participant encryption key.
ALTER TABLE participants ADD COLUMN enc_key VARCHAR(255) NULL AFTER tid;
