#!/bin/bash

# Run from the script's own folder so db.txt, the keys folder and the python scripts are found
# no matter where (cron, other directory) this is started from.
cd "$(dirname "$(readlink -f "$0")")" || exit 1

# Override with e.g. DB_FILE=/path/db.txt KEYS_DIR=/path/keys ./fetch_all.sh
DB_FILE="${DB_FILE:-db.txt}"
KEYS_DIR="${KEYS_DIR:-keys}"

# -v: print the start time and run insert_tag.py verbosely.
verbose_flag=""
while getopts "v" opt; do
    case "$opt" in
        v) verbose_flag="-v" ;;
        *) echo "Usage: $0 [-v]" >&2; exit 1 ;;
    esac
done
[[ -n "$verbose_flag" ]] && echo "fetch_all started at $(date '+%Y-%m-%d %H:%M:%S')"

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
for file in "$KEYS_DIR"/*.keys; do
    [[ -e "$file" ]] || continue
    canonical=""
    private=""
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
                [[ -z "$canonical" ]] && canonical="$hashed"
                python3 fetch_tag_locations.py "$hashed" "$private" </dev/null | python3 insert_tag.py "$user" "$password" "$canonical" $other_flags $verbose_flag
                ;;
        esac
    done < "$file"
done
