<?php
// Copy to db_tags.php (not committed) and fill in. Lives outside the web root.
// Use a SELECT-only user on tag_tracker.

mysqli_report(MYSQLI_REPORT_OFF);

$tagsDb = new mysqli('localhost', 'status_reader', 'CHANGE_ME', 'tag_tracker');
if (!$tagsDb->connect_errno) {
	$tagsDb->set_charset('utf8mb4');
}
