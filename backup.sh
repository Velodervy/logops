#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "${0}")"

if [[ ${1:-} == --help ]]; then
    echo "Usage: bash backup.sh"
    exit 0
fi
if (( $# )); then
    echo "Usage: bash backup.sh" >&2
    exit 2
fi

test -s out/summary.csv || { echo "Generate out/summary.csv first" >&2; exit 1; }
umask 077
mkdir -p data/backups
backup_path=$(mktemp -d "data/backups/$(date +%Y%m%d_%H%M%S).XXXXXX")
compose=(docker compose --profile history)
"${compose[@]}" up -d --wait --wait-timeout 60 db
db=("${compose[@]}" exec -T -u postgres db)
"${db[@]}" psql -X -v ON_ERROR_STOP=1 -d logops -c "SET TIME ZONE INTERVAL '$(date +%:z)' HOUR TO MINUTE" -c '
    CREATE TABLE IF NOT EXISTS history (
        day date NOT NULL DEFAULT CURRENT_DATE,
        metric text NOT NULL, key text NOT NULL, count bigint NOT NULL,
        PRIMARY KEY (day, metric, key)
    );' -c 'BEGIN; DELETE FROM history WHERE day = CURRENT_DATE;' \
    -c 'COPY history(metric,key,count) FROM STDIN WITH CSV HEADER' \
    -c 'COMMIT' < out/summary.csv

"${db[@]}" pg_dump -Fc logops > "${backup_path}/logops.dump"
echo "Full backup: ${backup_path}/logops.dump"
restore_db="verify_$(date +%s)_${$}"
"${db[@]}" createdb "${restore_db}"
trap '"${db[@]}" dropdb "${restore_db}"' EXIT
"${db[@]}" pg_restore --exit-on-error -d "${restore_db}" < "${backup_path}/logops.dump"
for database in logops "${restore_db}"; do
    "${db[@]}" psql -X -v ON_ERROR_STOP=1 -d "${database}" \
        -c 'COPY (SELECT * FROM history ORDER BY day,metric,key) TO STDOUT WITH CSV HEADER' \
        > "${backup_path}/${database}.csv"
done
cmp "${backup_path}/logops.csv" "${backup_path}/${restore_db}.csv"
{
    date -Is
    sha256sum "${backup_path}"/*.csv
    echo "PASS  Restored history matches the original database"
} | tee "${backup_path}/verify.log"
