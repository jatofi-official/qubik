#!/bin/bash

# Run from the script's own folder so db.txt, the keys folder and the python scripts are found
# no matter where (cron, other directory) this is started from.
cd "$(dirname "$(readlink -f "$0")")" || exit 1

# Override with e.g. DB_FILE=/path/db.txt KEYS_DIR=/path/keys ./fetch_all.sh
DB_FILE="${DB_FILE:-db.txt}"
KEYS_DIR="${KEYS_DIR:-keys}"

# -v: start time, tag names, inserted entries and a summary per tag. -vv: every step.
# Without flags only errors are printed.
verbosity=0
while getopts "v" opt; do
    case "$opt" in
        v) verbosity=$((verbosity + 1)) ;;
        *) echo "Usage: $0 [-v|-vv]" >&2; exit 1 ;;
    esac
done
verbose_flags=()
for ((i = 0; i < verbosity; i++)); do verbose_flags+=("-v"); done
(( verbosity )) && echo "fetch_all started at $(date '+%Y-%m-%d %H:%M:%S')"

# Colors only on a terminal, so log files stay clean.
green="" reset=""
[[ -t 1 ]] && green=$'\e[32m' reset=$'\e[0m'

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
[[ -n "$host" ]] && other_flags="$other_flags -host $host"   #I used AI for these two lines. They work by checking if variable has non-zero length, then it executes the second part after &&
[[ -n "$database" ]] && other_flags="$other_flags -database $database"


# Every tag has a keys/<name>.keys file (OpenHaystack format): blocks of
# "Private key / Advertisement key / Hashed adv key", one block per rotating key.
# The first block is the tracker's canonical key (the one stored in tags and location_data),
# so data fetched with any of its keys is inserted under that one.
# Prints the reports of all keys of one tag, one JSON object per line.
fetch_tag() {
    local file="$1" name="$2" private="" line hashed
    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line%$'\r'}"
        case "$line" in
            "Private key:"*)
                private="${line#Private key:}"
                private="${private# }"
                ;;
            "Hashed adv key:"*)
                hashed="${line#Hashed adv key:}"
                hashed="${hashed# }"
                python3 fetch_tag_locations.py "$hashed" "$private" </dev/null || echo "$name: fetch failed" >&2
                ;;
        esac
    done < "$file"
}

for file in "$KEYS_DIR"/*.keys; do
    [[ -e "$file" ]] || continue
    name="$(basename "$file" .keys)"
    canonical="$(grep -m1 '^Hashed adv key:' "$file" | tr -d '\r')"
    canonical="${canonical#Hashed adv key:}"
    canonical="${canonical# }"
    if [[ -z "$canonical" ]]; then
        echo "$name: no keys in $file" >&2
        continue
    fi
    (( verbosity )) && echo "${green}${name}${reset}"
    fetch_tag "$file" "$name" | python3 insert_tag.py "$user" "$password" "$canonical" $other_flags "${verbose_flags[@]}"
done
