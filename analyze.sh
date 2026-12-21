#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "${0}")"

usage="Usage: ${0} --log FILE --top N --out DIR"
if [[ ${1:-} == --help ]]; then
    echo "${usage}"
    exit 0
fi
log_path=''
out_path=''
top=''
while (( $# >= 2 )); do
    case ${1} in
        --log) log_path=${2} ;;
        --top) top=${2} ;;
        --out) out_path=${2} ;;
        *) break ;;
    esac
    shift 2
done
if [[ $# != 0 || -z ${log_path} || -z ${out_path} || ! ${top} =~ ^[1-9][0-9]*$ ]]; then
    echo "${usage}" >&2
    exit 2
fi

export LC_ALL=C
mkdir -p "${out_path}"
stage_path=$(mktemp -d "${out_path}/.report.XXXXXXXX")

awk '
$9 !~ /^[1-5][0-9][0-9]$/ || $4 !~ /:([01][0-9]|2[0-3]):/ {
    print "Invalid request at line " NR > "/dev/stderr"
    exit 1
}
{
    split($4, time, ":")
    if (!seen[$1]++) ips++
    urls[$7]++
    codes[$9]++
    hours[time[2]+0]++
    if ($9 >= 500) errors[$9 " " $7]++
}
END {
    print "requests\tall\t" NR
    print "ips\tunique\t" ips+0
    for (url in urls) print "url\t" url "\t" urls[url]
    for (code in codes) print "status\t" code "\t" codes[code]
    for (error in errors) print "5xx\t" error "\t" errors[error]
    for (i = 0; i < 24; i++) printf "hour\t%02d:00\t%d\n", i, hours[i]
}' < "${log_path}" | sort -t  -F '\t' -v top="${top}" '
BEGIN {
    print "metric,key,count" > "summary.csv"
    print "# Access report\n\n| Metric | Key | Count |\n|---|---|---:|" > "report.md"
}
$1 == "url" && ++rank > top { next }
{
    if ($1 == "hour") { hours[$2] = $3; next }
    key = $2
    gsub(/"/, "\"\"", key)
    printf "%s,\"%s\",%s\n", $1, key, $3 > "summary.csv"
    gsub(/[|]/, "%7C", $2)
    printf "| %s | %s | %s |\n", $1, $2, $3 > "report.md"
    if ($1 == "5xx") errors++
}
END {
    for (i = 0; i < 24; i++) {
        key = sprintf("%02d:00", i)
        print "hour," key "," hours[key] > "summary.csv"
        print "| hour | " key " | " hours[key] " |" > "report.md"
    }
    if (!errors) {
        print "5xx,none,0" > "summary.csv"
        print "| 5xx | none | 0 |" > "report.md"
    }
}'
)

mv "${stage_path}/report.md" "${stage_path}/summary.csv" "${out_path}/"
rmdir "${stage_path}"
echo "Reports saved to ${out_path}"
\t' -k1,1 -k3,3nr -k2,2 | (
cd "${stage_path}"
awk -F '\t' -v top="${top}" '
BEGIN {
    print "metric,key,count" > "summary.csv"
    print "# Access report\n\n| Metric | Key | Count |\n|---|---|---:|" > "report.md"
}
$1 == "url" && ++rank > top { next }
{
    key = $2
    gsub(/"/, "\"\"", key)
    printf "%s,\"%s\",%s\n", $1, key, $3 > "summary.csv"
    gsub(/[|]/, "%7C", $2)
    printf "| %s | %s | %s |\n", $1, $2, $3 > "report.md"
    if ($1 == "5xx") errors++
}
END {
    if (!errors) {
        print "5xx,none,0" > "summary.csv"
        print "| 5xx | none | 0 |" > "report.md"
    }
}' rows

mv report.md summary.csv ..
rm rows
cd ..
rmdir "${stage_path}"
echo "Reports saved to ${out_path}"
