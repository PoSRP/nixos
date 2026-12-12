#!/usr/bin/env bash
set -euo pipefail

archive="$1"
parent=$(dirname "$archive")
name=$(basename "$archive")
name="${name%.tar.gz}"
name="${name%.tar.bz2}"
name="${name%.tar.xz}"
name="${name%.tar.zst}"
name="${name%.tgz}"
name="${name%.tbz2}"
name="${name%.zip}"
name="${name%.7z}"
name="${name%.rar}"

outdir="$parent/$name"
if [ -d "$outdir" ]; then
    n=1
    while [ -d "${outdir}-${n}" ]; do
        n=$((n + 1))
    done
    outdir="${outdir}-${n}"
fi

mkdir -p "$outdir"
if ark --batch --destination "$outdir" "$archive"; then
    notify-send "Extracted" "$(basename "$archive") → $(basename "$outdir")"
else
    notify-send -u critical "Extraction failed" "$(basename "$archive")"
    rmdir "$outdir" 2>/dev/null || true
fi
