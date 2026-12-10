-- Auth database for the /status endpoint.
CREATE DATABASE status_auth CHARACTER SET utf8mb4;
USE status_auth;

CREATE TABLE api_keys (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(64) NOT NULL UNIQUE,        -- who the key belongs to
  key_hash CHAR(64) NOT NULL UNIQUE,       -- SHA-256 hex of the key (keys are 256-bit random, so no slow hash needed)
  active TINYINT(1) NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL,
  last_used_at DATETIME NULL
) ENGINE=InnoDB;
