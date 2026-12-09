-- This code is for MySQL databases
CREATE DATABASE tag_tracker;
USE tag_tracker;

CREATE TABLE tags(
    id INTEGER PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255),
    hashed_key VARCHAR(50) UNIQUE NOT NULL
);

-- Every (rotating) key of a tracker. tags.hashed_key is the tracker's canonical key
-- and is also present here, so tag_keys holds all n keys of each tracker.
CREATE TABLE tag_keys(
    id INTEGER PRIMARY KEY AUTO_INCREMENT,
    tag_id INTEGER NOT NULL,
    hashed_key VARCHAR(50) UNIQUE NOT NULL,

    CONSTRAINT tag_keys_tag_foreign_key
        FOREIGN KEY (tag_id)
        REFERENCES tags(id)
);

CREATE TABLE location_data (
    id INTEGER PRIMARY KEY AUTO_INCREMENT,
    time DATETIME NOT NULL,
    hashed_key VARCHAR(50),
    latitude DOUBLE NOT NULL,
    longitude DOUBLE NOT NULL,
    accuracy INTEGER,
    battery VARCHAR(50),
    confidence INTEGER,

    CONSTRAINT tag_hash_foreign_key 
        FOREIGN KEY (hashed_key) 
        REFERENCES tags(hashed_key),

    CONSTRAINT unique_tag
        UNIQUE (time,hashed_key)
);