#!/bin/bash
# The June 2025 pilot's WsprDaemon silver: wspr.wsprdaemon_silver and wspr.wsprdaemon_noise_silver in
# silver_pilot, screened by the pilot's balloon list version 0. Not a production build.
#
# Built in a staging database, checked, then published by renaming the four tables (the two tables
# and their rejects) into silver_pilot. A run that fails before the rename publishes nothing and can be
# run again. A rename is not atomic across tables: a run stopped part-way leaves the rest in staging,
# and the next run moves them, checks the four are whole, and only then records the build. Reads wspr read-only; writes silver_pilot and
# silver_pilot_stage, and creates the ionis_geo_ functions from src/56-geometry_functions.sql if they
# are missing (they are dropped with the pilot). One run at a time.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../.." && pwd)
noise="$here/../wspr.wsprdaemon_noise_silver"
exec 9>"${TMPDIR:-/tmp}/silver_pilot_build.lock"
flock -n 9 || { echo "another silver_pilot build is running" >&2; exit 1; }
STAGE=silver_pilot_stage
FROM=2025-06-01 TO=2025-06-30 DAYS=30
TABLES=(wsprdaemon_silver wsprdaemon_silver_rejects wsprdaemon_noise_silver wsprdaemon_noise_silver_rejects)
NOTE="pilot, wspr.wsprdaemon_raw and wspr.wsprdaemon_noise $FROM..$TO, screened by silver_pilot.balloon_list version 0; the RULE-1 load-record test applied ($DAYS of $DAYS files of each source reconcile), its gap-register half not (data_mgmt.gap_register not built); not a production build"
# A query whose answer decides what happens next must succeed and answer a number.
q() { clickhouse-client -q "$1" < /dev/null; }
n() { local v; v=$(q "$1"); [[ $v =~ ^[0-9]+$ ]] || { echo "query gave '$v': $1" >&2; exit 1; }; echo "$v"; }

probe() {
    q "SELECT (SELECT (count(), max(ingested_at)) FROM wspr.wsprdaemon_raw WHERE fetched_day BETWEEN '$FROM' AND '$TO'),
              (SELECT (count(), max(ingested_at)) FROM wspr.wsprdaemon_noise WHERE fetched_day BETWEEN '$FROM' AND '$TO'),
              (SELECT (count(), max(loaded_at)) FROM wspr.wsprdaemon_ingest_log WHERE file_path LIKE '%/2025-06-%') FORMAT TSV"
}
# Files of a source in June that reconcile with their latest load record (RULE-1's test).
reconciled() {
    n "SELECT count() FROM (SELECT file_path, count() AS c, max(ingested_at) AS newest FROM wspr.$1
        WHERE fetched_day BETWEEN '$FROM' AND '$TO' GROUP BY file_path) AS b
       INNER JOIN (SELECT file_path, row_count, rows_read, rejects, loaded_at FROM wspr.wsprdaemon_ingest_log FINAL) AS l
       ON l.file_path = b.file_path
       WHERE b.c = l.row_count AND coalesce(l.rows_read = b.c, false) AND empty(l.rejects) AND b.newest <= l.loaded_at"
}
# The tables in database $1 hold every June bronze row once: silver plus rejects equal bronze.
whole() {
    # Each count is checked: a failed query is "not whole", never two empty answers that agree.
    local spots noise_rows raw noise
    spots=$(n "SELECT (SELECT count() FROM $1.wsprdaemon_silver) + (SELECT count() FROM $1.wsprdaemon_silver_rejects)") || return 1
    noise_rows=$(n "SELECT (SELECT count() FROM $1.wsprdaemon_noise_silver) + (SELECT count() FROM $1.wsprdaemon_noise_silver_rejects)") || return 1
    raw=$(n "SELECT count() FROM wspr.wsprdaemon_raw WHERE fetched_day BETWEEN '$FROM' AND '$TO'") || return 1
    noise=$(n "SELECT count() FROM wspr.wsprdaemon_noise WHERE fetched_day BETWEEN '$FROM' AND '$TO'") || return 1
    [ "$spots" = "$raw" ] && [ "$noise_rows" = "$noise" ]
}

published=0
for t in "${TABLES[@]}"; do e=$(n "EXISTS TABLE silver_pilot.$t") || exit 1; published=$((published + e)); done
if [ "$published" != 0 ] && [ "$published" != 4 ]; then
    for t in "${TABLES[@]}"; do
        if [ "$(n "EXISTS TABLE silver_pilot.$t")" = 0 ] && [ "$(n "EXISTS TABLE $STAGE.$t")" = 1 ]; then
            q "RENAME TABLE $STAGE.$t TO silver_pilot.$t"
            echo "finished a part-way publication: $t" >&2
            published=$((published + 1))
        fi
    done
fi
if [ "$published" != 0 ]; then
    { [ "$published" = 4 ] && whole silver_pilot; } \
        || { echo "silver_pilot holds $published of the 4 tables, or they are not whole: drop silver_pilot.wsprdaemon_* by hand and run again" >&2; exit 1; }
    for t in wspr.wsprdaemon_silver wspr.wsprdaemon_noise_silver; do
        if [ "$(n "SELECT count() FROM silver_pilot.build_records WHERE table_name = '$t' AND version = 0")" = 0 ]; then
            q "INSERT INTO silver_pilot.build_records (table_name, version, note) VALUES ('$t', 0, '$NOTE (record added after publication)')"
            echo "$t was published without its record: record added" >&2
        fi
    done
    q "DROP DATABASE IF EXISTS $STAGE"
    echo "already published and whole: a build is never rebuilt over" >&2; exit 1
fi

before=$(probe)
echo "bronze June 2025 before: $before"
[ "$(n "SELECT count() FROM silver_pilot.balloon_list WHERE list_version = 0")" -gt 0 ] \
    || { echo "the pilot's balloon list version 0 is not built" >&2; exit 1; }
for src in wsprdaemon_raw wsprdaemon_noise; do
    r=$(reconciled $src)
    [ "$r" = "$DAYS" ] || { echo "$src: $r of June's $DAYS files reconcile with their load records" >&2; exit 1; }
done
# CREATE OR REPLACE: applying them again completes a part-way install and changes nothing else.
clickhouse-client --multiquery < "$root/src/56-geometry_functions.sql"

P=(--param_db=$STAGE --param_src=wspr --param_list_db=silver_pilot --param_list_version=0 --param_day_from=$FROM --param_day_to=$TO)
q "DROP DATABASE IF EXISTS $STAGE"
q "CREATE DATABASE $STAGE COMMENT 'staging for silver_pilot builds; dropped after each'"
for f in "$here/ddl.sql" "$noise/ddl.sql" "$here/build.sql" "$noise/build.sql"; do
    clickhouse-client --multiquery "${P[@]}" < "$f"
done

# Checks before publishing: every June bronze row is in silver or the rejects, once; bronze unchanged.
whole $STAGE || { echo "silver + rejects do not equal June's bronze rows" >&2; exit 1; }
dups=$(n "SELECT count() FROM (SELECT time, rx_sign, rx_id, tx_sign, wd_band FROM (SELECT time, rx_sign, rx_id, tx_sign, wd_band FROM $STAGE.wsprdaemon_silver UNION ALL SELECT time, rx_sign, rx_id, tx_sign, wd_band FROM $STAGE.wsprdaemon_silver_rejects) GROUP BY ALL HAVING count() > 1)")
[ "$dups" = 0 ] || { echo "$dups spot keys twice" >&2; exit 1; }
after=$(probe)
echo "bronze June 2025 after:  $after"
[ "$before" = "$after" ] || { echo "bronze changed during the build: not published" >&2; exit 1; }

renames=()
for t in "${TABLES[@]}"; do renames+=("$STAGE.$t TO silver_pilot.$t"); done
q "RENAME TABLE $(IFS=,; echo "${renames[*]}")"
for t in wspr.wsprdaemon_silver wspr.wsprdaemon_noise_silver; do
    q "INSERT INTO silver_pilot.build_records (table_name, version, note) VALUES ('$t', 0, '$NOTE')"
done
q "DROP DATABASE $STAGE"
echo published
