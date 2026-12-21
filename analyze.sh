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
}' < "${log_path}" | sort -t $'\t' -k1,1 -k3,3nr -k2,2 | (
cd "${stage_path}"
awk -F '\t' -v top="${top}" '
BEGIN {
    print "metric,key,count" > "summary.csv"
    print "# Access report\n\n| Metric | Key | Count |\n|---|---|---:|" > "report.md"
}
$1 == "url" && ++rank > top { next }
{
    if ($1 == "hour") { hours[$2] = $3; if ($3 > peak) peak = $3; next }
    if ($1 == "requests") total = $3
    if ($1 == "ips") unique = $3
    if ($1 == "5xx") failures += $3
    if ($1 == "url") {
        page = $2
        gsub(/&/, "\\&amp;", page)
        gsub(/</, "\\&lt;", page)
        pages = pages "<tr><td>" page "</td><td>" $3 "</td></tr>"
    }
    key = $2
    gsub(/"/, "\"\"", key)
    printf "%s,\"%s\",%s\n", $1, key, $3 > "summary.csv"
    gsub(/[|]/, "%7C", $2)
    printf "| %s | %s | %s |\n", $1, $2, $3 > "report.md"
    if ($1 == "5xx") errors++
}
END {
    print "<!doctype html><meta charset=utf-8><meta name=viewport content=\"width=device-width,initial-scale=1\"><title>LogOps</title>"
    print "<style>body{max-width:760px;margin:6vh auto;padding:0 5%;font:16px/1.6 system-ui;color:#142941}a{color:#086955}section,header{display:flex;justify-content:space-between}b{display:block;font-size:clamp(20px,5vw,36px)}figure{display:flex;align-items:end;gap:1%;margin:0}i{background:#138572;flex:1;border-radius:3px 3px 0 0}table{width:100%;border-collapse:collapse}td{border-bottom:1px solid #dae4eb;padding:6px;overflow-wrap:anywhere}td+td{text-align:right}</style>"
    print "<header><strong>LogOps</strong><nav><a href=report.md>Report</a> / <a href=summary.csv download>CSV</a></nav></header><h1>Course traffic</h1>"
    print "<section><div>Requests<b>" total "</b></div><div>Unique IPs<b>" unique "</b></div><div>5xx errors<b>" failures+0 "</b></div></section>"
    print "<h2>Requests by hour</h2><figure>"
    for (i = 0; i < 24; i++) {
        key = sprintf("%02d:00", i)
        printf "<i title=\"%s: %d\" style=\"height:%.2fpx\"></i>", key, hours[key], 140 * hours[key] / (peak ? peak : 1)
        print "hour," key "," hours[key] > "summary.csv"
        print "| hour | " key " | " hours[key] " |" > "report.md"
    }
    print "</figure><section><span>00</span><span>06</span><span>12</span><span>18</span><span>23</span></section><h2>Top pages</h2><table>" pages "</table>"
    if (!errors) {
        print "5xx,none,0" > "summary.csv"
        print "| 5xx | none | 0 |" > "report.md"
    }
}' > index.html
)

mv "${stage_path}/index.html" "${stage_path}/report.md" "${stage_path}/summary.csv" "${out_path}/"
rmdir "${stage_path}"
echo "Reports saved to ${out_path}"
