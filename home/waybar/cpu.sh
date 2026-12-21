#!/usr/bin/env bash

set -uo pipefail

STATE="/tmp/waybar-cpu"

mapfile -t stat_lines < <(grep '^cpu' /proc/stat)

declare -A prev_total prev_idle
if [[ -f "$STATE" ]]; then
    while read -r name pt pi; do
        prev_total[$name]=$pt
        prev_idle[$name]=$pi
    done < "$STATE"
fi

declare -A curr_total curr_idle pct

for line in "${stat_lines[@]}"; do
    read -r name user nice system idle iowait irq softirq steal _rest <<< "$line"
    total=$(( user + nice + system + idle + iowait + irq + softirq + steal ))
    idle_now=$(( idle + iowait ))
    curr_total[$name]=$total
    curr_idle[$name]=$idle_now

    if [[ -n "${prev_total[$name]:-}" ]]; then
        dt=$(( total - prev_total[$name] ))
        di=$(( idle_now - prev_idle[$name] ))
        (( dt > 0 )) && pct[$name]=$(( 100 * (dt - di) / dt )) || pct[$name]=0
    else
        pct[$name]=0
    fi
done

{
    for name in "${!curr_total[@]}"; do
        printf '%s %s %s\n' "$name" "${curr_total[$name]}" "${curr_idle[$name]}"
    done
} > "$STATE"

read -r load1 load5 load15 _rest < /proc/loadavg

overall=${pct[cpu]:-0}
tooltip=$(printf "%-10s %4d%%\n%-10s %5.2f\n%-10s %5.2f\n%-10s %5.2f" \
    "Average:" "$overall" \
    "Avg (1m):" "$load1" \
    "Avg (5m):" "$load5" \
    "Avg (15m):" "$load15")
for line in "${stat_lines[@]}"; do
    name="${line%% *}"
    [[ "$name" == "cpu" ]] && continue
    core_i="${name#cpu}"
    printf -v label "Core %2d:" "$core_i"
    tooltip+=$'\n'$(printf "%-10s %4d%%" "$label" "${pct[$name]:-0}")
done

jq -nc --arg text "${overall}%" --arg tooltip "$tooltip" '{text:$text, tooltip:$tooltip}'
