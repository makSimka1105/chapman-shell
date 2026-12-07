#!/usr/bin/env bash
set -euo pipefail
export CHAPMAN_SANDBOX_ID=simple-fix
cd "$(dirname "$0")/.."
samples=${1:-3}
box=bin/chapman-sandbox
$box start --tree --defaults
ipc=() visible=()
for ((i=1; i<=samples; i++)); do
    closing=$(date +%s%3N)
    until [[ $($box ipc notch state) == rest ]]; do
        (( $(date +%s%3N) - closing < 10000 )) || exit 1
    done
    start=$(date +%s%3N)
    $box ipc editor open
    returned=$(date +%s%3N)
    until [[ $($box ipc notch state) == *home* ]]; do
        (( $(date +%s%3N) - start < 10000 )) || exit 1
    done
    seen=$(date +%s%3N)
    ipc+=("$((returned-start))")
    visible+=("$((seen-start))")
    printf 'sample %d IPC %d visible %d ms\n' "$i" "${ipc[-1]}" "${visible[-1]}"
    $box ipc editor open
    $box ipc island edit false
    sleep 0.5
done
median() { printf '%s\n' "$@" | sort -n | awk '{a[NR]=$1} END {print (a[int((NR+1)/2)]+a[int((NR+2)/2)])/2}'; }
printf 'median IPC %s visible %s ms\n' "$(median "${ipc[@]}")" "$(median "${visible[@]}")"
