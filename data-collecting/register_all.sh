#!/bin/bash

# Run from the script's own folder so db.txt and the keys/ folder are found.
cd "$(dirname "$(readlink -f "$0")")" || exit 1

# Override with e.g. DB_FILE=/path/db.txt KEYS_DIR=/path/keys ./register_all.sh
DB_FILE="${DB_FILE:-db.txt}"
KEYS_DIR="${KEYS_DIR:-keys}"

if [[ ! -r "$DB_FILE" ]]; then
    echo "Cannot read $DB_FILE (expected in $(pwd))" >&2
    exit 1
fi

# "|| [[ -n ... ]]" keeps the last line even when db.txt has no trailing newline.
{
    IFS= read -r user || [[ -n "$user" ]]
    IFS= read -r password || [[ -n "$password" ]]
    IFS= read -r host || [[ -n "$host" ]]
    IFS= read -r database || [[ -n "$database" ]]
} < "$DB_FILE"
user="${user%$'\r'}"; password="${password%$'\r'}"; host="${host%$'\r'}"; database="${database%$'\r'}"


other_flags=""
[[ -n "$host" ]] && other_flags="$other_flags -host $host"
[[ -n "$database" ]] && other_flags="$other_flags -database $database"

# Registers every tag that has a keys/<name>.keys (and keys/<name>.json) file.
for file in "$KEYS_DIR"/*.keys; do
    [[ -e "$file" ]] || continue
    name="$(basename "$file" .keys)"
    python3 register_tag.py "$user" "$password" "$name" $other_flags -keys_dir "$KEYS_DIR" -v
done
