<?php
declare(strict_types=1);

// Status endpoint. Served at /status (only public file). Config lives outside the web root: <repo>/status/ and <repo>/owntracks/db.php
// Returns, per data source, how many seconds ago the last data point arrived. Needs an API key.
$logFile = dirname(__DIR__, 2) . '/status/logs/status.log';
mysqli_report(MYSQLI_REPORT_OFF);
ini_set('display_errors', '0');

function logLine(string $msg): void {
    global $logFile;
    @error_log(gmdate('c') . ' ' . $msg . "\n", 3, $logFile);
}

function respond(int $code, array $body): never {
    http_response_code($code);
    header('Content-Type: application/json');
    header('Cache-Control: no-store');
    echo json_encode($body);
    exit;
}

set_exception_handler(function (Throwable $e) {
    logLine('ERROR ' . $e->getMessage() . ' @ ' . $e->getFile() . ':' . $e->getLine());
    respond(500, ['error' => 'server error']);
});

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'GET') {
    header('Allow: GET');
    respond(405, ['error' => 'method not allowed']);
}

// --- API key: X-API-Key header or "Authorization: Bearer <key>" (never the query string) ---
$key = $_SERVER['HTTP_X_API_KEY'] ?? '';
if ($key === '') {
    $h = $_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '';
    if (stripos($h, 'Bearer ') === 0) $key = trim(substr($h, 7));
}
if ($key === '' || strlen($key) > 256) {
    header('WWW-Authenticate: Bearer realm="status"');
    respond(401, ['error' => 'unauthorized']);
}

require dirname(__DIR__, 2) . '/status/db_auth.php'; // defines $authDb
if ($authDb->connect_errno) {
    logLine('Auth DB connect error ' . $authDb->connect_errno);
    respond(500, ['error' => 'server error']);
}
$hash = hash('sha256', $key);
$st = $authDb->prepare('SELECT id, key_hash, active FROM api_keys WHERE key_hash = ?');
if (!$st || !$st->bind_param('s', $hash) || !$st->execute()) {
    logLine('Auth query error: ' . $authDb->error);
    respond(500, ['error' => 'server error']);
}
$row = $st->get_result()->fetch_assoc();
if (!$row || !hash_equals($row['key_hash'], $hash)) {
    logLine('AUTH FAIL');
    header('WWW-Authenticate: Bearer realm="status"');
    respond(401, ['error' => 'unauthorized']);
}
if (!(int)$row['active']) {
    logLine('AUTH revoked key id=' . $row['id']);
    respond(403, ['error' => 'forbidden']);
}
$upd = $authDb->prepare('UPDATE api_keys SET last_used_at = ? WHERE id = ?');
if ($upd) { $now = gmdate('Y-m-d H:i:s'); $upd->bind_param('si', $now, $row['id']); $upd->execute(); }

// --- Data sources, independent of each other ---
// Runs a query returning rows of name + seconds_ago; failure of one source never hides the other.
function section(callable $fetch, string $label): array {
    try {
        return $fetch();
    } catch (Throwable $e) {
        logLine("$label: " . $e->getMessage());
        return ['error' => 'unavailable'];
    }
}

function rows(mysqli $db, string $sql): array {
    $res = $db->query($sql);
    if (!$res) throw new RuntimeException($db->error);
    $out = [];
    while ($r = $res->fetch_assoc()) {
        $out[] = [
            'name' => $r['name'],
            'seconds_ago' => $r['seconds_ago'] === null ? null : max(0, (int)$r['seconds_ago']),
        ];
    }
    return $out;
}

$owntracks = section(function () {
    require dirname(__DIR__, 2) . '/owntracks/db.php'; // defines $mysqli
    if ($mysqli->connect_errno) throw new RuntimeException('connect ' . $mysqli->connect_errno);
    return rows($mysqli,
        'SELECT p.username AS name, UNIX_TIMESTAMP() - MAX(g.tst) AS seconds_ago
         FROM participants p LEFT JOIN gps_points g ON g.participant_id = p.id
         GROUP BY p.id, p.username ORDER BY p.username');
}, 'owntracks');

$tagTracker = section(function () {
    require dirname(__DIR__, 2) . '/status/db_tags.php'; // defines $tagsDb
    if ($tagsDb->connect_errno) throw new RuntimeException('connect ' . $tagsDb->connect_errno);
    // location_data.time is stored in UTC (Apple report times), so compare with UTC_TIMESTAMP(), not NOW().
    return rows($tagsDb,
        'SELECT t.name AS name, TIMESTAMPDIFF(SECOND, MAX(l.time), UTC_TIMESTAMP()) AS seconds_ago
         FROM tags t LEFT JOIN location_data l ON l.hashed_key = t.hashed_key
         GROUP BY t.id, t.name ORDER BY t.name');
}, 'tag_tracker');

respond(200, ['owntracks' => $owntracks, 'tag_tracker' => $tagTracker]);
