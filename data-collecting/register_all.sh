#!/bin/bash

# Run from the script's own folder so db.txt and the keys/ folder are found.
cd "$(dirname "$(readlink -f "$0")")" || exit 1

{
    read user
    read password
    read host
    read database
} < db.txt

other_flags=""
[[ -n "$host" ]] && other_flags="$other_flags -host $host"
[[ -n "$database" ]] && other_flags="$other_flags -database $database"

# Registers every tag that has a keys/<name>.keys (and keys/<name>.json) file.
for file in keys/*.keys; do
    [[ -e "$file" ]] || continue
    name="$(basename "$file" .keys)"
    python3 register_tag.py "$user" "$password" "$name" $other_flags -v
done
