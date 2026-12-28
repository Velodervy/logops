#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "${0}")"

if [[ ${1:-} == --help ]]; then
    echo "Usage: bash verify.sh"
    exit 0
fi
if (( $# )); then
    echo "Usage: bash verify.sh" >&2
    exit 2
fi

export LC_ALL=C
web_port=$(sed -n 's/^web_port=//p' .env)
if ! curl --noproxy '*' -fsS --max-time 5 "http://127.0.0.1:${web_port}/summary.csv" | cmp - out/summary.csv; then
    echo "FAIL  Cannot verify HTTP report against out/summary.csv" >&2
    exit 1
fi
echo "PASS  HTTP report matches out/summary.csv on this VM"

log_path=data/logs/access.log
requests=$(awk 'END { print NR }' "${log_path}")
ips=$(awk '{ print $1 }' "${log_path}" | sort -u | wc -l)
errors=$(awk '$9 ~ /^5[0-9][0-9]$/ { count++ } END { print count+0 }' "${log_path}")

awk -F, -v requests="${requests}" -v ips="${ips}" -v errors="${errors}" '
function compare(name, raw, report, valid) {
    match_ok = valid && raw == report
    printf "%-14s %10d %10d   %s\n", name, raw, report, match_ok ? "PASS" : "FAIL"
    if (!match_ok) failed = 1
}
$1 == "requests" { total = $3; totals++ }
$1 == "ips" { unique = $3; counts++ }
$1 == "5xx" { failures += $NF; rows++ }
END {
    printf "%-14s %10s %10s   %s\n", "Metric", "Raw log", "Report", "Result"
    compare("Requests", requests, total, totals == 1)
    compare("Unique IPs", ips, unique, counts == 1)
    compare("5xx errors", errors, failures+0, rows > 0)
    exit failed+0
}' out/summary.csv
