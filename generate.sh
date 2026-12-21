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

mkdir -p data/logs
if [[ -e data/logs/access.log ]]; then
    echo 'Keeping existing access.log'
    exit 0
fi

export LC_ALL=C
awk -v day="$(date +%d/%b/%Y)" -v zone="$(date +%z)" '
BEGIN {
    srand(42)
    split("/ /linux /unix /login /exam /notes /lab /grades /help /news /files /submit", pages)
    for (i = 0; i < 100000; i++) {
        hour = int(24 * sqrt(i / 100000))
        address = int(rand() * 4096)
        page = pages[1 + int(12 * rand() ^ 2)]
        code = int(rand() * 100)
        status = code < 90 ? 200 : code < 96 ? 304 : code < 99 ? 404 : page == "/submit" ? 503 : 500
        printf "10.0.%d.%d - - [%s:%02d:%02d:%02d %s] \"GET %s HTTP/1.1\" %d 512\n", int(address / 256), address % 256, day, hour, int(rand()*60), int(rand()*60), zone, page, status
    }
}' > data/logs/access.log
echo 'Generated 100000 requests'
