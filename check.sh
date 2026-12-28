#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "${0}")"

if [[ ${1:-} == --help ]]; then
    echo "Usage: ${0}"
    exit 0
fi
if (( $# )); then
    echo "Usage: ${0}" >&2
    exit 2
fi

alert() {
    local message=${1}
    printf '%s %s\n' "$(date -Is)" "${message}" | tee -a alert.log >&2
    result=1
}

result=0
web_port=$(sed -n 's/^web_port=//p' .env)
disk=$(df -P / | awk 'NR == 2 { sub(/%/, "", $5); print $5 }')
memory=$(free -b | awk '/^Mem:/ { print int(10000 * $3 / $2) }')
printf 'Disk %s%%, memory %d.%02d%%\n' "${disk}" "$((memory / 100))" "$((memory % 100))"
(( disk <= 80 )) || alert 'Disk usage above 80%'
(( memory <= 9000 )) || alert 'Memory usage above 90%'

if ! docker compose ps --status running --services | grep -x web >/dev/null; then
    alert 'Web container is not running'
elif ! ss -ltnH "sport = :${web_port}" | grep . >/dev/null; then
    alert "Port ${web_port} is not listening"
elif ! curl --noproxy '*' -fsS --max-time 3 "http://127.0.0.1:${web_port}/health" >/dev/null; then
    alert 'HTTP health check failed'
fi
exit "${result}"
