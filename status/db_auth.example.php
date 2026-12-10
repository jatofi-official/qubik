<?php
// Copy to db_auth.php (not committed) and fill in. Lives outside the web root.
// Needs SELECT + UPDATE (last_used_at) on status_auth.api_keys; the CLI tool needs INSERT/UPDATE too.

mysqli_report(MYSQLI_REPORT_OFF);

$authDb = new mysqli('localhost', 'status_auth', 'CHANGE_ME', 'status_auth');
if (!$authDb->connect_errno) {
	$authDb->set_charset('utf8mb4');
}
