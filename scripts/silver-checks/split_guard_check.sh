#!/bin/bash
# wspr.opportunity RULE-7 and wspr.receiver_health RULE-3: each query refuses day_from to day_to outside
# its split, before any row is read (so with no input rows at all), and runs when they lie inside. In
# clickhouse-local, on empty tables from the build SQL's DDL (no server, no network).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
sql=$here/../silver
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# shellcheck source=ch-local.sh
. "$here/ch-local.sh"
bad=0
run() {  # query file, day_from, day_to, split_from, split_to: prints the run's output
    {
        echo "CREATE DATABASE IF NOT EXISTS t; SET param_db = 't';"
        for f in wspr.wsprdaemon_noise_silver wspr.wsprdaemon_silver wspr.silver wspr.transmission_evidence \
                 data_mgmt.gap_register station.site wspr.wsprdaemon_link; do cat "$sql/$f/ddl.sql"; done
        # a populated registry, and a read limit two rows can pass: a refusal must come before any table is read
        echo "INSERT INTO t.device (registry_version, device_id, site_id, rx_sign, rx_id, status) SELECT 1, number, number, 'K1ABC', toString(number), 'active' FROM numbers(1000);"
        echo "SET optimize_use_projections = 0; SET max_rows_to_read = 2;"
        for p in wd_db ev_db silver_db link_db station_db dm_db; do echo "SET param_$p = 't';"; done
        echo "SET param_build_id = '1'; SET param_day_from = '$2'; SET param_day_to = '$3';"
        echo "SET param_split_from = '$4'; SET param_split_to = '$5';"
        cat "$1"
    } > "$work/q.sql"
    rm -rf "$work/ch"
    (cd "$work" && TZ=UTC "${CH_LOCAL[@]}" --path "$work/ch" --queries-file "$work/q.sql" < /dev/null 2>&1) || true
}
for q in wspr.opportunity/opportunity.sql wspr.receiver_health/receiver_health.sql; do
    for r in "2025-06-01 2025-06-01 2025-07-01 2025-07-31 before the split" "2025-06-01 2025-06-02 2025-05-01 2025-06-01 past the split" \
             "2025-06-02 2025-06-01 2025-05-01 2025-06-30 in reverse"; do
        set -- $r
        run "$sql/$q" "$1" "$2" "$3" "$4" | grep -q 'must lie inside the split' || { echo "$q: days ${*:5} were not refused"; bad=1; }
    done
    # days inside: the read limit is what stops it, so the guard passed and reading began
    out=$(run "$sql/$q" 2025-06-01 2025-06-01 2025-05-01 2025-06-30)
    if [ "$q" = wspr.opportunity/opportunity.sql ]; then
        grep -q TOO_MANY_ROWS <<< "$out" || { echo "$q: days inside the split did not reach the registry: $out"; bad=1; }
    else
        [ -z "$out" ] || { echo "$q: days inside the split failed: $out"; bad=1; }
    fi
done
exit $bad
