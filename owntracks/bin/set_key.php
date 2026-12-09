<?php
// Usage: php set_key.php <username> [key|--clear]
// Sets/rotates the OwnTracks encryption key of a participant. Without a key a random one is generated and printed once.
// Type the same key into the OwnTracks app (Settings > Encryption Key).
if (PHP_SAPI !== 'cli' || $argc < 2 || $argc > 3) { fwrite(STDERR, "Usage: php set_key.php <username> [key|--clear]\n"); exit(1); }
require dirname(__DIR__) . '/db.php';
if ($mysqli->connect_errno) { fwrite(STDERR, "DB error: {$mysqli->connect_error}\n"); exit(1); }
$clear = ($argv[2] ?? '') === '--clear';
$key = $clear ? null : ($argv[2] ?? null);
if (!$clear && $key === null) {
    $alphabet = 'abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    $key = '';
    for ($i = 0; $i < 32; $i++) $key .= $alphabet[random_int(0, strlen($alphabet) - 1)];
    $generated = true;
}
if ($key !== null && strlen($key) > 32) { fwrite(STDERR, "Key longer than 32 bytes would be truncated by OwnTracks; use at most 32.\n"); exit(1); }
$st = $mysqli->prepare('UPDATE participants SET enc_key = ? WHERE username = ?');
$st->bind_param('ss', $key, $argv[1]);
if (!$st->execute()) { fwrite(STDERR, "Update failed: {$st->error}\n"); exit(1); }
if ($st->affected_rows === 0) {
    $c = $mysqli->prepare('SELECT 1 FROM participants WHERE username = ?'); $c->bind_param('s', $argv[1]); $c->execute();
    if (!$c->get_result()->fetch_row()) { fwrite(STDERR, "No such participant.\n"); exit(1); }
}
echo $clear ? "Key cleared for '{$argv[1]}'.\n" : "Key set for '{$argv[1]}'." . (isset($generated) ? " Key (shown once): $key" : '') . "\n";
