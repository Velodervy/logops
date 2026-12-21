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

for command in bash docker awk sed grep curl ss; do
    if ! command -v "${command}" >/dev/null; then
        echo "Missing dependency: ${command}" >&2
        exit 1
    fi
done
docker compose version
docker info >/dev/null
mkdir -p data/logs out conf

if [[ -f .env ]]; then
    echo '.env 已存在，跳过'
    exit 0
fi

password=$(od -An -N24 -tx1 /dev/urandom | tr -d ' \n')
umask 077
sed "s/^web_password=.*/web_password=${password}/" .env.example > .env
echo 'Created .env'
