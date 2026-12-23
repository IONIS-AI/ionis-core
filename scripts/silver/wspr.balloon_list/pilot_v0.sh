#!/bin/bash
# The June 2025 pilot's balloon list: version 0 in silver_pilot. Not a production version.
#
# Copies the active wspr.balloon_callsigns_v2 (built 2026-02-13, so bronze_through 2026-02-12, the
# last whole day it read), less its velocity days in June 2025, then runs RULE-2 (velocity.sql) on
# June 2025 alone into the same version. RULE-1's freeze checks and RULE-3's full-history scan are
# not run: the production build runs them once, after data_mgmt.gap_register (D16).
#
# Built in a staging database and published to silver_pilot.balloon_list only after every check
# passes, so a failed run leaves no version 0 and can be run again. Reads wspr read-only; writes only
# silver_pilot and silver_pilot_stage. Refuses to run if version 0 already exists (frozen); if it
# exists without its build record (a run stopped between the two), it adds the record and stops.
# One run at a time: a lock is held from the first check to publication.
set -euo pipefail
exec 9>"${TMPDIR:-/tmp}/silver_pilot_build.lock"
flock -n 9 || { echo "another silver_pilot build is running" >&2; exit 1; }
here=$(cd "$(dirname "$0")" && pwd)
STAGE=silver_pilot_stage
CH=(clickhouse-client --multiquery --param_src=wspr --param_list_version=0
    --param_bronze_through=2026-02-12 --param_velocity_from=2025-06-01 --param_velocity_to=2025-06-30)
q() { clickhouse-client -q "$1" < /dev/null; }
NOTE='pilot, copied from wspr.balloon_callsigns_v2 (bronze_through 2026-02-12) less its June 2025 velocity days, plus RULE-2 (45 squares, busiest square under 0.9) run on 2025-06-01..30; not a production version; RULE-1 freeze checks and RULE-3 full-history scan not run'

probe() { q "SELECT count(), max(id) FROM wspr.bronze WHERE timestamp >= '2025-06-01' AND timestamp < '2025-07-01' FORMAT TSV"; }
before=$(probe)
echo "bronze June 2025 before: $before"

# The copied list must be the snapshot the pilot was agreed on (944 type2_telemetry, 551
# velocity_day rows), never an empty or half-repopulated one, which would freeze a list without its
# telemetry entries.
legacy=$(q "SELECT countIf(flag_reason = 'type2_telemetry'), countIf(flag_reason = 'velocity_day'), count() FROM wspr.balloon_callsigns_v2 FORMAT TSV")
[ "$legacy" = "$(printf '944\t551\t1495')" ] || { echo "wspr.balloon_callsigns_v2 is not the agreed snapshot (type2, velocity, all: $legacy)" >&2; exit 1; }
# June 2025 must be in bronze, every day of it, before its old velocity entries are replaced.
june_days=$(q "SELECT uniqExact(toDate(timestamp, 'UTC')) FROM wspr.bronze WHERE timestamp >= '2025-06-01' AND timestamp < '2025-07-01'")
[ "$june_days" = 30 ] || { echo "wspr.bronze holds $june_days of June 2025's 30 days" >&2; exit 1; }

q "CREATE DATABASE IF NOT EXISTS silver_pilot COMMENT 'June 2025 silver pilot: scratch, dropped when the pilot ends'"
q "CREATE TABLE IF NOT EXISTS silver_pilot.build_records (table_name String, version UInt32, built_at DateTime DEFAULT now(), note String) ENGINE = MergeTree ORDER BY (table_name, version, built_at)"
"${CH[@]}" --param_db=silver_pilot < "$here/ddl.sql"
if [ "$(q "SELECT count() FROM silver_pilot.balloon_list WHERE list_version = 0")" != 0 ]; then
    if [ "$(q "SELECT count() FROM silver_pilot.build_records WHERE table_name = 'wspr.balloon_list' AND version = 0")" = 0 ]; then
        q "INSERT INTO silver_pilot.build_records (table_name, version, note) VALUES ('wspr.balloon_list', 0, '$NOTE (record added after publication)')"
        echo "version 0 was published without its record: record added" >&2
    fi
    echo "version 0 exists: a version is never rebuilt" >&2; exit 1
fi

q "DROP DATABASE IF EXISTS $STAGE"
q "CREATE DATABASE $STAGE COMMENT 'staging for silver_pilot builds; dropped after each'"
"${CH[@]}" --param_db=$STAGE < "$here/ddl.sql"
q "INSERT INTO $STAGE.balloon_list
   SELECT 0, toDate('2026-02-12'), callsign, flag_reason, flag_date, daily_grids, total_spots
   FROM wspr.balloon_callsigns_v2
   WHERE NOT (flag_reason = 'velocity_day' AND flag_date BETWEEN '2025-06-01' AND '2025-06-30')"
"${CH[@]}" --param_db=$STAGE < "$here/velocity.sql"

# Checks before publishing: the copy is whole, June's entries are only RULE-2's, no key twice, and
# bronze did not change during the build.
copied=$(q "SELECT count() FROM wspr.balloon_callsigns_v2 WHERE NOT (flag_reason = 'velocity_day' AND flag_date BETWEEN '2025-06-01' AND '2025-06-30')")
staged_copy=$(q "SELECT count() FROM $STAGE.balloon_list WHERE NOT (flag_reason = 'velocity_day' AND flag_date BETWEEN '2025-06-01' AND '2025-06-30')")
[ "$copied" = "$staged_copy" ] || { echo "copy incomplete: $staged_copy of $copied rows" >&2; exit 1; }
dups=$(q "SELECT count() FROM (SELECT callsign, flag_reason, flag_date FROM $STAGE.balloon_list GROUP BY ALL HAVING count() > 1)")
[ "$dups" = 0 ] || { echo "$dups keys appear twice" >&2; exit 1; }
after=$(probe)
echo "bronze June 2025 after:  $after"
[ "$before" = "$after" ] || { echo "bronze changed during the build: not published" >&2; exit 1; }

q "INSERT INTO silver_pilot.balloon_list SELECT * FROM $STAGE.balloon_list"
q "INSERT INTO silver_pilot.build_records (table_name, version, note) VALUES ('wspr.balloon_list', 0, '$NOTE')"
q "DROP DATABASE $STAGE"
q "SELECT flag_reason, uniqExact(callsign) AS callsigns, count() AS rows, countIf(flag_date BETWEEN '2025-06-01' AND '2025-06-30') AS june FROM silver_pilot.balloon_list WHERE list_version = 0 GROUP BY flag_reason ORDER BY flag_reason FORMAT PrettyCompactMonoBlock"
