# Status endpoint

Public file: `webpage-live/status/index.php` -> `/status`. Config, schema, CLI tools and logs live in `status/`, outside the web root.
Returns, for OwnTracks participants and for tag_tracker tags separately, how many seconds ago the last data point arrived.

```json
{"owntracks":[{"name":"alice","seconds_ago":312}],"tag_tracker":[{"name":"FIRSTTAG","seconds_ago":5400}]}
```
`seconds_ago` is `null` when there is no data yet. If one database is down, its section is `{"error":"unavailable"}` and the other still works.

## Setup
1. Auth database: `mysql -u root -p < schema.sql`, then
   `CREATE USER 'status_auth'@'localhost' IDENTIFIED BY '...'; GRANT SELECT,INSERT,UPDATE ON status_auth.* TO 'status_auth'@'localhost';`
2. Read-only user for tags: `CREATE USER 'status_reader'@'localhost' IDENTIFIED BY '...'; GRANT SELECT ON tag_tracker.* TO 'status_reader'@'localhost';`
   OwnTracks data is read through the existing `owntracks/db.php` (SELECT is already granted).
3. `cp db_auth.example.php db_auth.php; cp db_tags.example.php db_tags.php`, edit both. `mkdir logs && chmod 770 logs` (writable by the PHP-FPM user).
4. Create a key: `php bin/create_key.php grafana` (printed once). Revoke: `php bin/create_key.php grafana --revoke`.
5. Apache: `webpage-live/status/.htaccess` passes the Authorization header (same requirements as `/endpoint`). The `X-API-Key` header needs nothing.

## Usage
```bash
curl -s -H 'X-API-Key: KEY' https://qubik.mustangy.sk/status
curl -s -H 'Authorization: Bearer KEY' https://qubik.mustangy.sk/status
```
Missing/unknown key -> 401, revoked key -> 403, non-GET -> 405.
