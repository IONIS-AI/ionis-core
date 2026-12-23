#!/bin/bash
# The pilot's gap register for the WSPR feeds, June 2025, in gap_pilot. Not a production build.
#
# 1. The days wspr.bronze's spec records as short: none in June 2025, so wspr_recorded_days stays empty.
# 2. The kept WsprDaemon files' sizes and Parquet footer counts, read file by file in clickhouse-local.
# 3. day_status.sql, then build.sql twice (build_id 1 and 2), compared (RULE-1).
#
# Reads wspr.bronze, wspr.ingest_log, wspr.wsprdaemon_raw, wspr.wsprdaemon_noise and
# wspr.wsprdaemon_ingest_log; writes gap_pilot only. No network. A run replaces the working tables and
# the register; one run at a time.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
exec 9>"${TMPDIR:-/tmp}/gap_pilot_build.lock"
flock -n 9 || { echo "another gap_pilot build is running" >&2; exit 1; }
DB=gap_pilot; FROM=2025-06-01; TO=2025-06-30
CUTOFF=${CUTOFF:-$(date -u +'%Y-%m-%d %H:00:00')}
WD=/mnt/wspr-data/wsprdaemon
q() { clickhouse-client -q "$1" < /dev/null; }
n() { local v; v=$(q "$1"); [[ $v =~ ^[0-9]+$ ]] || { echo "query gave '$v': $1" >&2; exit 1; }; echo "$v"; }
run() {  # run a build file with the pilot's parameters
    clickhouse-client --param_db=$DB --param_src=wspr --param_cutoff="$CUTOFF" --param_day_from=$FROM \
        --param_day_to=$TO "$@" < /dev/null
}
echo "cutoff $CUTOFF"

# the register and the working tables, made afresh from ddl.sql
q "CREATE DATABASE IF NOT EXISTS $DB"
for t in gap_register wspr_recorded_days wd_kept_files wspr_day_status wd_day_status; do
    q "DROP TABLE IF EXISTS $DB.$t"
done
run --queries-file "$here/ddl.sql"

# RULE-3: each kept WsprDaemon file's size and footer count, file by file, so an empty file is kept too
for f in spots noise; do
    feed=$([ $f = spots ] && echo wsprdaemon_spots || echo wsprdaemon_noise)
    for path in "$WD/$f"/2025-06-??.parquet; do
        [ -f "$path" ] || continue
        name=$(basename "$path"); size=$(stat -c %s "$path")
        rows=$(clickhouse-local --query "SELECT count() FROM file('$path', Parquet)" < /dev/null)
        [[ $rows =~ ^[0-9]+$ ]] || { echo "footer count of $path gave '$rows'" >&2; exit 1; }
        q "INSERT INTO $DB.wd_kept_files VALUES ('$feed', '${name:0:10}', '$f/$name', $size, $rows)"
    done
done

run --queries-file "$here/day_status.sql"
for b in 1 2; do run --param_build_id=$b --queries-file "$here/build.sql"; done

# RULE-1: the two builds agree, build_id aside, row for row; every feed's intervals are contiguous and
# none is empty
fp() { q "SELECT count(), sum(cityHash64(formatRow('TSV', * EXCEPT build_id))) FROM $DB.gap_register WHERE build_id = $1 FORMAT TSV"; }
one=$(fp 1); two=$(fp 2)
[[ $one =~ ^[0-9]+$'\t'[0-9]+$ ]] && [ "$one" = "$two" ] || { echo "build 1 ($one) and build 2 ($two) differ" >&2; exit 1; }
bad=$(n "SELECT count() FROM (SELECT start, end, lagInFrame(end) OVER (PARTITION BY feed, substream ORDER BY start
             ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS prev, row_number() OVER (PARTITION BY feed, substream ORDER BY start) AS k
         FROM $DB.gap_register WHERE build_id = 1) WHERE end <= start OR (k > 1 AND prev != start)")
[ "$bad" = 0 ] || { echo "$bad intervals overlap, leave a hole or are empty" >&2; exit 1; }
q "DELETE FROM $DB.gap_register WHERE build_id = 2"
echo "built: gap_pilot.gap_register build 1"
