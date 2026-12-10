<?php
// Usage: php create_key.php <name>            create a key (printed once)
//        php create_key.php <name> --revoke   deactivate the keys of <name>
if (PHP_SAPI !== 'cli' || $argc < 2 || $argc > 3 || ($argc === 3 && $argv[2] !== '--revoke')) {
    fwrite(STDERR, "Usage: php create_key.php <name> [--revoke]\n"); exit(1);
}
require dirname(__DIR__) . '/db_auth.php'; // defines $authDb
if ($authDb->connect_errno) { fwrite(STDERR, "DB error: {$authDb->connect_error}\n"); exit(1); }
$name = $argv[1];
if (($argv[2] ?? '') === '--revoke') {
    $st = $authDb->prepare('UPDATE api_keys SET active = 0 WHERE name = ?');
    if (!$st) { fwrite(STDERR, "Prepare failed: {$authDb->error}\n"); exit(1); }
    $st->bind_param('s', $name);
    if (!$st->execute()) { fwrite(STDERR, "Update failed: {$st->error}\n"); exit(1); }
    echo $st->affected_rows ? "Key of '$name' revoked.\n" : "No active key named '$name' changed.\n";
    exit(0);
}
$key = bin2hex(random_bytes(32));
$hash = hash('sha256', $key);
$now = gmdate('Y-m-d H:i:s');
$st = $authDb->prepare('INSERT INTO api_keys (name, key_hash, created_at) VALUES (?,?,?)');
if (!$st) { fwrite(STDERR, "Prepare failed: {$authDb->error}\n"); exit(1); }
$st->bind_param('sss', $name, $hash, $now);
if (!$st->execute()) { fwrite(STDERR, "Insert failed (name already used?): {$st->error}\n"); exit(1); }
echo "Key for '$name' (shown once): $key\n";
