#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "${0}")"

usage="Usage: bash deploy.sh [--public HOST|HOST:PORT|URL]"
if [[ ${1:-} == --help ]]; then
    echo "${usage}"
    exit 0
fi
if (( $# )) && [[ $# != 2 || ${1} != --public || -z ${2:-} ]]; then
    echo "${usage}" >&2
    exit 2
fi

bash init.sh
web_port=$(sed -n 's/^web_port=//p' .env)
address="http://127.0.0.1:${web_port}"
public_url=${2:-$(sed -n 's/^public_url=//p' .env)}
case "${public_url}" in
    '') ;;
    http://*|https://*) ;;
    *:*) public_url="http://${public_url}/" ;;
    *) public_url="http://${public_url}:${web_port}/" ;;
esac
if [[ -n ${public_url} && ! ${public_url} =~ ^https?://[a-zA-Z0-9.-]+(:[0-9]+)?(/[^[:space:]]*)?$ ]]; then
    echo "${usage}" >&2
    exit 2
fi

bash generate.sh
docker compose config --quiet
previous=$(docker compose ps -q web)
if [[ -n ${previous} ]]; then
    docker tag logops-web:local logops-web:previous
fi

rollback() {
    echo 'Deployment failed. Rolling back web service.' >&2
    if [[ -n ${previous} ]]; then
        docker tag logops-web:previous logops-web:local
        docker compose up -d --no-build --wait --wait-timeout 30
    else
        docker compose down
    fi
    exit 1
}

docker compose build web
trap rollback ERR
docker compose up -d --no-build --wait --wait-timeout 30
bash analyze.sh --log data/logs/access.log --top 10 --out out
curl --noproxy '*' -fsS --max-time 5 "${address}/" >/dev/null
trap - ERR
if [[ -n ${public_url} ]]; then
    echo "Open in browser: ${public_url}"
else
    echo "Local on this machine: ${address}/"
    echo "Cloud: use --public HOST:PORT or set public_url in .env."
fi
