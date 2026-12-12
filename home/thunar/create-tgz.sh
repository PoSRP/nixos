#!/usr/bin/env bash
set -euo pipefail

files=("$@")
parent=$(dirname "${files[0]}")

if [ ${#files[@]} -eq 1 ]; then
    default=$(basename "${files[0]}")
    default="${default%.*}"
else
    default=$(basename "$parent")
fi

name=$(kdialog --title "Create Archive" --inputbox "Archive name:" "$default") || exit 0
[ -n "$name" ] || exit 0

outfile="$parent/$name.tar.gz"
if [ -f "$outfile" ]; then
    n=1
    while [ -f "$parent/$name-${n}.tar.gz" ]; do
        n=$((n + 1))
    done
    outfile="$parent/$name-${n}.tar.gz"
fi

names=()
for f in "${files[@]}"; do
    names+=("$(basename "$f")")
done

if tar czf "$outfile" -C "$parent" "${names[@]}"; then
    notify-send "Archive created" "$(basename "$outfile")"
else
    notify-send -u critical "Archive creation failed" "$(basename "$outfile")"
    rm -f "$outfile"
fi
