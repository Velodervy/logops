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

bash init.sh
bash generate.sh
docker compose config --quiet
web_port=$(sed -n 's/^web_port=//p' .env)
address="http://127.0.0.1:${web_port}"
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
echo "Local on this machine: ${address}/"
echo "Cloud: open the platform URL mapped to VM port ${web_port}."
