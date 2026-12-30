#!/usr/bin/env bash
# The silver check suite (D14): each built silver table's reconciliation, re-proved on production,
# read-only, one SQL file per table, in the bronze checks' format (scripts/bronze-checks/run.sh).
#
#   scripts/silver-checks/production/run.sh [table ...]     all of them when none is named
#
# Each check prints PASS, DIFF, or REGISTER (no single figure to compare: read it). A DIFF is a table
# that doesn't hold what its spec's reconciliation says, or one that is stale: an input changed, or a
# step not published, since the table was built (M10: skipped, empty or stale inputs fail). Rebuild
# the stale step (scripts/silver/build_production.sh) and run again before reading a DIFF as a defect.
# Exit status 1 when any check is DIFF, 2 when a check fails to run.
#
# The queries (wspr.opportunity, wspr.receiver_health) and transmission_evidence's whole set are
# checked on sample days, which must hold the inputs they read (a day with none is a DIFF, never a
# pass); the stored tables' counts and keys on every day built. wspr.opportunity runs once for each of
# OPP_DAYS (default: 2022-07-13, gaps in both feeds before 2023-01-16, when code 1 is ambiguous;
# 2023-01-15 and 2023-01-16, either side of that change; 2024-12-02, a spots gap; 2025-06-01, a whole
# day), wspr.transmission_evidence on SAMPLE_DAY and 2022-07-13 (where code 1's ambiguity is), the rest
# on SAMPLE_DAY (default 2025-06-01). All are training-period days. Connection: CH_HOST (localhost), CH_PORT (9000), CH_USER
# (default); a password from clickhouse-client's own configuration. Every query runs with readonly=2
# (no writes; the trials query sets its own join settings). A check run on several days runs its lines
# from "-- per sample day" on for each, the lines before it once.
#
# A line "-- include: <file> [section]" in a check is replaced by that file of scripts/silver/ (its
# lines between "-- <section>: begin" and "-- <section>: end" (indented or not) when a section is named), so a check runs
# the build's own query rather than a copy of it.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
silver=$(cd "$here/../../silver" && pwd)
all=(build_log wspr.silver wspr.wsprdaemon_silver wspr.path_geometry solar.silver wspr.transmission_evidence
     wspr.opportunity wspr.receiver_health rejects station)
tables=("$@")
[ ${#tables[@]} -eq 0 ] && tables=("${all[@]}")
day=${SAMPLE_DAY:-2025-06-01}
isday() { [[ $1 =~ ^20[0-9]{2}-[0-9]{2}-[0-9]{2}$ ]] && [ "$(date -u -d "$1" +%F 2>/dev/null)" = "$1" ]; }   # a calendar day
isday "$day" || { echo "SAMPLE_DAY is not a date: '$day'" >&2; exit 2; }
read -ra opp_days <<< "${OPP_DAYS:-2022-07-13 2023-01-15 2023-01-16 2024-12-02 2025-06-01}"
[ ${#opp_days[@]} -gt 0 ] || { echo "OPP_DAYS names no day" >&2; exit 2; }
for d in "${opp_days[@]}"; do
  isday "$d" || { echo "OPP_DAYS: not a date: '$d'" >&2; exit 2; }
done
ch=(clickhouse-client --host "${CH_HOST:-localhost}" --port "${CH_PORT:-9000}" --user "${CH_USER:-default}")
out=$(mktemp); cnt=$(mktemp); sql=$(mktemp)
trap 'rm -f "$out" "$cnt" "$sql"' EXIT
build=0   # the latest gap register build, for the trials query only
if [[ " ${tables[*]} " == *" wspr.opportunity "* ]]; then
  build=$("${ch[@]}" --readonly 2 -q "SELECT max(build_id) FROM data_mgmt.gap_register" < /dev/null) \
    || { echo "the gap register could not be read" >&2; exit 2; }
  [[ $build =~ ^[0-9]+$ ]] && [ "$build" -gt 0 ] || { echo "the gap register is not built: '$build'" >&2; exit 2; }
fi
render() {  # the check with its includes in place
  awk -v dir="$silver" '
    /^-- include: / {
      f = dir "/" $3; sec = $4; on = (sec == ""); n = 0
      while ((getline line < f) > 0) {
        if (sec != "" && line ~ ("^ *-- " sec ": begin")) { on = 1; continue }
        if (sec != "" && line ~ ("^ *-- " sec ": end")) { on = 0; continue }
        if (on && line !~ /^ *--/) { print line; n++ }
      }
      close(f)
      if (n == 0) { print "include gave nothing: " f " " sec > "/dev/stderr"; exit 1 }
      next
    }
    { print }' "$1"
}
diffs=0
for t in "${tables[@]}"; do
  f="$here/$t.sql"
  [ -f "$f" ] || { echo "no checks for $t" >&2; exit 2; }
  echo "== $t"
  render "$f" > "$sql" || { echo "$t: an include failed" >&2; exit 2; }
  days=("$day"); [ "$t" = wspr.opportunity ] && days=("${opp_days[@]}")
  [ "$t" = wspr.transmission_evidence ] && [ "$day" != 2022-07-13 ] && days=("$day" 2022-07-13)
  : > "$out"
  # the split the trial queries may read (wspr.opportunity RULE-7, wspr.receiver_health RULE-3): the whole
  # history, since a check reconciles a query with silver, never a model's protocol
  for d in "${days[@]}"; do
    # after the first day, only the per-day part (from a line "-- per sample day"), never the whole-table checks again
    [ "$d" = "${days[0]}" ] || { sed -n '/^-- per sample day/,$p' "$sql" > "$sql.day"; mv "$sql.day" "$sql"; }
    "${ch[@]}" --readonly 2 --max_threads 8 --max_bytes_before_external_group_by 2000000000 --max_bytes_before_external_sort 2000000000 --join_use_nulls 0 \
      --multiquery --format TSV --param_sample_day "$d" --param_build_id "$build" \
      --param_day_from "$d" --param_day_to "$d" --param_split_from 2008-01-01 --param_split_to 2099-12-31 --param_wd_db wspr --param_ev_db wspr --param_silver_db wspr \
      --param_link_db wspr --param_station_db station --param_dm_db data_mgmt --param_src solar \
      --queries-file "$sql" >> "$out" \
      || { echo "$t: a check failed to run; nothing above is complete" >&2; exit 2; }
  done
  awk -F'\t' 'NF != 4 { print "malformed result line " NR ": " $0 > "/dev/stderr"; bad = 1 } END { exit bad }' "$out" \
    || { echo "$t: a check returned a malformed line; nothing above is complete" >&2; exit 2; }
  awk -F'\t' -v cnt="$cnt" '{
        v = ($4 == "") ? "REGISTER" : (($3 == $4) ? "PASS" : "DIFF")
        if (v == "DIFF") d++
        printf "%-8s %-28s %s\n         value:    %s\n         expected: %s\n", v, $1, $2, $3, $4
      } END { print d + 0 > cnt }' "$out"
  diffs=$((diffs + $(cat "$cnt")))
done
echo "$diffs DIFF"
[ "$diffs" -eq 0 ]
