#!/bin/bash

# Run from the script's own folder so db.txt, keys.txt and the python scripts are found
# no matter where (cron, other directory) this is started from.
cd "$(dirname "$(readlink -f "$0")")" || exit 1

# Override with e.g. DB_FILE=/path/db.txt KEYS_FILE=/path/keys.txt ./fetch_all.sh
# By default db.txt / keys.txt are looked for here, then in the repo root (one folder up).
DB_FILE="${DB_FILE:-$([[ -f db.txt ]] && echo db.txt || echo ../db.txt)}"
KEYS_FILE="${KEYS_FILE:-$([[ -f keys.txt ]] && echo keys.txt || echo ../keys.txt)}"

{
    read user
    read password
    read host
    read database
} < "$DB_FILE"

other_flags=""
[[ -n "$host" ]] && other_flags="$other_flags -host $host"   #I used AI for these two lines. They work by checking if variable has non-zero length, then it executes the second part after &&
[[ -n "$database" ]] && other_flags="$other_flags -database $database"


# Same trick as in register_all.sh: keys.txt may not end with a newline, in which case
# `read` would skip the last tag. Appending an empty line fixes it. Blank lines are skipped.
# A tracker can have several rotating keys: lines in keys.txt sharing the same name.
# The first key listed for a name is the tracker's canonical key (the one stored in tags and
# location_data), so data fetched with any of its keys is inserted under that one.
declare -A canonical
while read -r arg1 arg2 name; do
    [[ -z "$arg1" ]] && continue
    [[ -z "${canonical[$name]}" ]] && canonical[$name]="$arg1"
done < <(cat "$KEYS_FILE"; echo "")

while read -u 9 -r arg1 arg2 name; do
    [[ -z "$arg1" ]] && continue
    python3 fetch_tag_locations.py "$arg1" "$arg2" | python3 insert_tag.py "$user" "$password" "${canonical[$name]}" $other_flags -v
done 9< <(cat "$KEYS_FILE"; echo "")
