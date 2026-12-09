-- Migration for an existing tag_tracker database: adds support for multiple keys per tracker.
USE tag_tracker;

CREATE TABLE IF NOT EXISTS tag_keys(
    id INTEGER PRIMARY KEY AUTO_INCREMENT,
    tag_id INTEGER NOT NULL,
    hashed_key VARCHAR(50) UNIQUE NOT NULL,

    CONSTRAINT tag_keys_tag_foreign_key
        FOREIGN KEY (tag_id)
        REFERENCES tags(id)
);

-- Existing single keys become the first key of their tracker.
INSERT IGNORE INTO tag_keys (tag_id, hashed_key) SELECT id, hashed_key FROM tags;
