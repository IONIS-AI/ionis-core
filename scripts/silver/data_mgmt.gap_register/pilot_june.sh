#!/bin/bash
# The pilot's gap register for the WSPR feeds, June 2025, in gap_pilot. Not a production build.
#
# 1. wspr.bronze's kept inputs for June, staged by bronze's own reload with the one shared converter:
#      wspr-reload -step stage -months 2025-06 -archive-dir /mnt/wspr-data \
#        -refetch-dir /mnt/wspr-data/wspr-live-refetch-2026-12-13,/mnt/wspr-data/wspr-live-refetch-2026-12-12 \
#        -daily-dir /mnt/wspr-data/live -db gap_pilot -table wspr_202506
#    (run first; this script checks every planned input finished). Its staged rows are every accepted
#    line, tagged with its input, so RULE-2 (a) compares bronze with them exactly.
# 2. The snapshot: the kept wspr.live file each day was taken from (the stage's own pick, newest folder
#    first), read line by line in clickhouse-local; its date is the file's modification time (a folder
#    holds files written on more than one day). A line whose id the stage didn't keep from that file
#    was rejected by the converter. The files hold no count of wspr.live's own: they were fetched before
#    the downloader counted pieces, so live_count is NULL and every such day is 'not reconciled'.
# 3. The kept WsprDaemon files' sizes and Parquet footer counts, read in clickhouse-local.
# 4. day_status.sql, then build.sql twice (build_id 1 and 2), compared (RULE-1).
#
# Reads wspr.bronze, wspr.wsprdaemon_raw, wspr.wsprdaemon_noise and wspr.wsprdaemon_ingest_log; writes
# gap_pilot only. No network. A run replaces the working tables and the register; one run at a time.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
exec 9>"${TMPDIR:-/tmp}/gap_pilot_build.lock"
flock -n 9 || { echo "another gap_pilot build is running" >&2; exit 1; }
DB=gap_pilot; STAGE=wspr_202506; FROM=2025-06-01; TO=2025-06-30
CUTOFF=${CUTOFF:-$(date -u +'%Y-%m-%d %H:00:00')}
WD=/mnt/wspr-data/wsprdaemon
q() { clickhouse-client -q "$1" < /dev/null; }
n() { local v; v=$(q "$1"); [[ $v =~ ^[0-9]+$ ]] || { echo "query gave '$v': $1" >&2; exit 1; }; echo "$v"; }
run() {  # run a build file with the pilot's parameters
    clickhouse-client --param_db=$DB --param_src=wspr --param_cutoff="$CUTOFF" --param_day_from=$FROM \
        --param_day_to=$TO "$@" < /dev/null
}

# 1. every planned input of the stage finished
planned=$(n "SELECT uniqExact(input) FROM $DB.${STAGE}_plan")
done_=$(n "SELECT uniqExact(input) FROM $DB.${STAGE}_inputs WHERE input IN (SELECT input FROM $DB.${STAGE}_plan)")
[ "$planned" -gt 0 ] && [ "$planned" = "$done_" ] || { echo "stage: $done_ of $planned inputs finished" >&2; exit 1; }
# ... and the plan is bronze's own selection for June: the archive, and one wspr.live file for each day
plan=$(q "SELECT countIf(source = 'archive' AND path LIKE '%/wsprspots-2025-06.csv.gz'),
                 uniqExactIf(day, source LIKE 'wspr.live%' AND day BETWEEN '$FROM' AND '$TO'), countIf(source LIKE 'wspr.live%')
          FROM $DB.${STAGE}_plan FORMAT TSV")
[ "$plan" = $'1\t30\t30' ] || { echo "stage plan is not June's archive and 30 wspr.live days: $plan" >&2; exit 1; }
echo "cutoff $CUTOFF; stage: $planned inputs"

# the register and the working tables, made afresh from ddl.sql
for t in gap_register wspr_day_check wspr_snapshot_ids wspr_snapshot_pieces wspr_accounted wd_kept_files wspr_day_status wd_day_status; do
    q "DROP TABLE IF EXISTS $DB.$t"
done
run --queries-file "$here/ddl.sql"

# RULE-2 (a): bronze's ids against the staged ids, by day, each way. Every bronze row is a staged copy, so
# a bronze id must be staged on its own day; a staged id may be in bronze on a neighbouring day, where the
# merge kept another input's copy of it. The lookup reads a day either side, so the batch doesn't matter. The basis comes from the stage's plan: a day whose
# planned inputs include a wspr.live file needs its snapshot, whatever the converter accepted from it.
WIN="timestamp >= toDate('$FROM') - 1 AND timestamp < toDate('$TO') + 2"
q "INSERT INTO $DB.wspr_day_check
SELECT d.day, if(has(live_days, d.day), 'archive and wspr.live', 'archive only'), a.n = 0 AND b.n = 0, a.n, b.n
FROM
(
    SELECT toDate(arrayJoin(range(toUInt32(toDateTime('$FROM', 'UTC')), toUInt32(toDateTime('$TO', 'UTC')) + 1, 86400))) AS day,
           (SELECT groupUniqArray(toDate(day)) FROM $DB.${STAGE}_plan WHERE source LIKE 'wspr.live%') AS live_days
) AS d
ALL LEFT JOIN
(
    SELECT day, count() AS n FROM
    (
        SELECT s.id AS id, toDate(s.timestamp, 'UTC') AS day, max(b.hit AND b.bday BETWEEN day - 1 AND day + 1) AS found
        FROM (SELECT DISTINCT id, timestamp FROM $DB.${STAGE}_stage WHERE timestamp >= '$FROM' AND timestamp < toDate('$TO') + 1) AS s
        ALL LEFT JOIN (SELECT id, toDate(timestamp, 'UTC') AS bday, true AS hit FROM wspr.bronze WHERE $WIN) AS b ON b.id = s.id
        GROUP BY id, day
    ) WHERE NOT found GROUP BY day
) AS a ON a.day = d.day
ALL LEFT JOIN
(
    SELECT day, count() AS n FROM
    (
        SELECT b.id AS id, toDate(b.timestamp, 'UTC') AS day, max(s.hit AND s.sday = day) AS found
        FROM (SELECT id, timestamp FROM wspr.bronze WHERE timestamp >= '$FROM' AND timestamp < toDate('$TO') + 1) AS b
        ALL LEFT JOIN (SELECT DISTINCT id, toDate(timestamp, 'UTC') AS sday, true AS hit FROM $DB.${STAGE}_stage WHERE $WIN) AS s ON s.id = b.id
        GROUP BY id, day
    ) WHERE NOT found GROUP BY day
) AS b ON b.day = d.day
SETTINGS join_use_nulls = 0"

# RULE-2 (b): each wspr.live input's lines, read from the kept file
q "DROP TABLE IF EXISTS $DB.snapshot_lines"
q "CREATE TABLE $DB.snapshot_lines (day Date, input UInt64, id UInt64, t String, taken DateTime('UTC')) ENGINE = MergeTree ORDER BY (day, id)"
live=$(q "SELECT input, day, path FROM $DB.${STAGE}_inputs WHERE source LIKE 'wspr.live%' ORDER BY day FORMAT TSV")
[ "$(grep -c . <<< "$live")" = 30 ] || { echo "expected 30 wspr.live inputs" >&2; exit 1; }
while IFS=$'\t' read -r input day path; do
    [[ $path =~ ^/mnt/wspr-data/[A-Za-z0-9/._-]+\.jsonl\.gz$ ]] || { echo "unexpected input path '$path'" >&2; exit 1; }
    clickhouse-local --query "SELECT toDate('$day') AS day, toUInt64($input) AS input,
            JSONExtractUInt(line, 'id') AS id, JSONExtractString(line, 't') AS t, toDateTime(_time, 'UTC') AS taken
        FROM file('$path', LineAsString, 'line String') FORMAT Native" < /dev/null \
      | clickhouse-client -q "INSERT INTO $DB.snapshot_lines FORMAT Native"
done <<< "$live"
q "INSERT INTO $DB.wspr_snapshot_ids
SELECT s.day, s.id, 'day', (s.input, s.id) NOT IN (SELECT input, id FROM $DB.${STAGE}_stage
    WHERE input IN (SELECT input FROM $DB.${STAGE}_inputs WHERE source LIKE 'wspr.live%'))
FROM $DB.snapshot_lines AS s WHERE s.id != 0"
q "INSERT INTO $DB.wspr_snapshot_pieces
SELECT s.day, 'day', any(i.path), toDateTime(s.day, 'UTC'), toDateTime(s.day, 'UTC') + 86400, count(),
       countIf(NOT (toDateTime64OrNull(t, 0, 'UTC') >= toDateTime(s.day, 'UTC')
                    AND toDateTime64OrNull(t, 0, 'UTC') < toDateTime(s.day, 'UTC') + 86400)),
       NULL, any(s.taken)
FROM $DB.snapshot_lines AS s ALL INNER JOIN $DB.${STAGE}_inputs AS i ON i.input = s.input
GROUP BY s.day"
taken=$(n "SELECT countIf(taken = toDateTime(0, 'UTC')) FROM $DB.wspr_snapshot_pieces")
[ "$taken" = 0 ] || { echo "$taken pieces without a fetch date" >&2; exit 1; }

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
# Bronze ids wspr.live lacks that a recorded source difference accounts for: none in June 2025 (every
# bronze id is in the snapshot), so wspr_accounted stays empty.

run --queries-file "$here/day_status.sql"
for b in 1 2; do run --param_build_id=$b --queries-file "$here/build.sql"; done

# RULE-1: the two builds agree, build_id aside, each way and row for row; every feed's intervals are
# contiguous and none is empty
fp() { q "SELECT count(), sum(cityHash64(formatRow('TSV', * EXCEPT build_id))) FROM $DB.gap_register WHERE build_id = $1 FORMAT TSV"; }
one=$(fp 1); two=$(fp 2)
[[ $one =~ ^[0-9]+$'\t'[0-9]+$ ]] && [ "$one" = "$two" ] || { echo "build 1 ($one) and build 2 ($two) differ" >&2; exit 1; }
for x in "1 2" "2 1"; do
    set -- $x
    d=$(n "SELECT count() FROM (SELECT * EXCEPT build_id FROM $DB.gap_register WHERE build_id = $1
                                EXCEPT SELECT * EXCEPT build_id FROM $DB.gap_register WHERE build_id = $2)")
    [ "$d" = 0 ] || { echo "build $1 holds $d intervals build $2 lacks" >&2; exit 1; }
done
for b in 1 2; do
    bad=$(n "SELECT count() FROM (SELECT start, end, lagInFrame(end) OVER (PARTITION BY feed, substream ORDER BY start
                 ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS prev, row_number() OVER (PARTITION BY feed, substream ORDER BY start) AS k
             FROM $DB.gap_register WHERE build_id = $b) WHERE end <= start OR (k > 1 AND prev != start)")
    [ "$bad" = 0 ] || { echo "build $b: $bad intervals overlap, leave a hole or are empty" >&2; exit 1; }
done
q "DELETE FROM $DB.gap_register WHERE build_id = 2"
q "DROP TABLE $DB.snapshot_lines"
echo "built: gap_pilot.gap_register build 1"
