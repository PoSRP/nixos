#!/usr/bin/env bash
set -euo pipefail

in="$1"
out="$2"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
base=$(basename "$in")
ln -sf "$in" "$tmp/$base"
( cd "$tmp" && exiv2 -ep "$base" ) >/dev/null 2>&1 || exit 1
largest=""
largest_size=0
for pv in "$tmp"/*-preview*.jpg; do
    [ -f "$pv" ] || continue
    s=$(stat -c%s "$pv")
    if [ "$s" -gt "$largest_size" ]; then
        largest_size=$s
        largest=$pv
    fi
done
[ -n "$largest" ] || exit 1
cp "$largest" "$out"
