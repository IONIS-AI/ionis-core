#!/usr/bin/env bash
# The December 2026 bronze acceptance checks, read-only, one SQL file per table.
#
#   scripts/bronze-checks/run.sh [table ...]        all tables when none is named
#
# Each check prints: table, check, value, expected, and PASS, DIFF, or REGISTER when the spec
# records no single figure to compare. A DIFF means the table holds something the spec doesn't
# account for: record it, add a rule, or fix the loader. Exit status 1 when any check is DIFF,
# 2 when a check fails to run.
#
# Connection: CH_HOST (default localhost), CH_PORT (9000), CH_USER (default). A password comes
# from clickhouse-client's own configuration, never from this script. Every query runs with
# readonly=1.
#
# Each table's value counts stop at its horizon, the exclusive end of the data the spec's figures
# were measured on (2026-12-19), so later loads don't change them. Integrity checks marked (whole
# table), such as each file against its load log, look at everything: they hold whatever is loaded. HORIZON overrides every table's, to
# look at newer data: a count that grows with the table then shows DIFF, read against the spec's
# figure by hand. The freshness checks always look at now.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
declare -A horizon=(
  [pskr.capture_bronze]='2026-12-19 00:00:00'    # the audit's day
  [rbn.bronze]='2026-12-18 00:00:00'             # last loaded day 2026-12-17
  [solar.dscovr]='2026-12-18 00:00:00'           # NOAA revises the feed's last day
  [wspr.wsprdaemon_raw]='2026-12-12 00:00:00'    # last fetched day 2026-12-11
  [wspr.wsprdaemon_noise]='2026-12-12 00:00:00'
  [wspr.bronze]='2026-12-18 00:00:00'            # placeholder receivers measured 2026-12-21
)
tables=("$@")
[ ${#tables[@]} -eq 0 ] && tables=(pskr.capture_bronze rbn.bronze solar.dscovr wspr.wsprdaemon_raw wspr.wsprdaemon_noise wspr.bronze)
out=$(mktemp); cnt=$(mktemp)
trap 'rm -f "$out" "$cnt"' EXIT
diffs=0
for t in "${tables[@]}"; do
  f="$here/$t.sql"
  [ -f "$f" ] && [ -n "${horizon[$t]:-}" ] || { echo "no checks for $t" >&2; exit 2; }
  h=${HORIZON:-${horizon[$t]}}
  echo "== $t, counts before $h"
  clickhouse-client --host "${CH_HOST:-localhost}" --port "${CH_PORT:-9000}" --user "${CH_USER:-default}" \
    --readonly 1 --optimize_aggregation_in_order 1 --max_bytes_before_external_group_by 4000000000 --join_use_nulls 0 \
    --multiquery --format TSV \
    --param_horizon "$h" --queries-file "$f" > "$out" \
    || { echo "$t: a check failed to run; nothing above is complete" >&2; exit 2; }
  # awk, not read: read collapses empty tab-separated fields, which would hide an empty value. TSV
  # escapes tabs and newlines inside values, so every check is one line of exactly four fields.
  awk -F'\t' 'NF != 4 { print "malformed result line " NR ": " $0 > "/dev/stderr"; bad = 1 } END { exit bad }' "$out" \
    || { echo "$t: a check returned a malformed line; nothing above is complete" >&2; exit 2; }
  awk -F'\t' -v cnt="$cnt" '{
        v = ($4 == "") ? "REGISTER" : (($3 == $4) ? "PASS" : "DIFF")
        if (v == "DIFF") d++
        printf "%-8s %-24s %s\n         value:    %s\n         expected: %s\n", v, $1, $2, $3, $4
      } END { print d + 0 > cnt }' "$out"
  diffs=$((diffs + $(cat "$cnt")))
done
echo "$diffs DIFF"
[ "$diffs" -eq 0 ]
