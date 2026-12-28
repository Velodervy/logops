#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "${0}")"

if [[ ${1:-} == --help ]]; then
    echo "Usage: bash rotate.sh"
    exit 0
fi
if (( $# )); then
    echo "Usage: bash rotate.sh" >&2
    exit 2
fi

umask 077
day=$(date +%F)
first=$(date -d '6 days ago' +%F)
mkdir -p data/archive
stage_path=$(mktemp -d data/archive/.daily.XXXXXX)
cp out/{index.html,offline.html,report.md,summary.csv} "${stage_path}/"
web=$(docker compose ps -q web)
docker logs --timestamps --since "$(date -d "${day}" +%s)" "${web}" > "${stage_path}/web.log" 2>&1 || {
    cat "${stage_path}/web.log" >&2
    exit 1
}
stamp=$(date +%Y%m%d_%H%M%S)
for archive_path in data/archive/????-??-??; do
    [[ -d ${archive_path} && ! -L ${archive_path} ]] || continue
    name=${archive_path##*/}
    [[ ${name} =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || continue
    if [[ ${name} < ${first} || ${name} == "${day}" ]]; then
        mkdir -p .send2trash/data/archive
        target_path=".send2trash/${archive_path}.${stamp}"
        if [[ -e ${target_path} || -L ${target_path} ]]; then
            echo "Archive already exists: ${target_path}" >&2
            exit 1
        fi
        mv -n "${archive_path}" "${target_path}"
    fi
done
mv -T "${stage_path}" "data/archive/${day}"
echo "Daily reports and web.log: data/archive/${day} (keep ${first} through ${day})"
