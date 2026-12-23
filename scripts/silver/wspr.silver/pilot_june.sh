#!/bin/bash
# The pilot's wspr.silver: June 2025, and 2025-05-15 (D8: minutes 0-9 in a depleted month) and
# 2025-10-30 (D7: the wspr.live receiver locator), in silver_pilot, screened by the pilot's balloon list
# version 0. Not a production build. is_singleton (RULE-19) is NULL: it reads wspr.wsprdaemon_link,
# built in the next pilot step.
#
# Built a day at a time in its own staging database, checked, then published by renaming the three tables
# (the table, its rejects and RULE-17's uncertain matches) into silver_pilot. A run that fails before the rename publishes nothing; a
# rename stopped part-way is finished by the next run, which checks both are whole before recording
# the build. Reads wspr read-only; writes silver_pilot and silver_pilot_stage_wspr, and (re)applies the
# ionis_geo_ functions from src/56-geometry_functions.sql (dropped with the pilot). One run at a time.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../.." && pwd)
exec 9>"${TMPDIR:-/tmp}/silver_pilot_build.lock"
flock -n 9 || { echo "another silver_pilot build is running" >&2; exit 1; }
STAGE=silver_pilot_stage_wspr
DAYS=(2025-05-15 $(seq -f '2025-06-%02g' 1 30) 2025-10-30)
TABLES=(silver silver_rejects silver_reupload_uncertain)
IN_DAYS="toDate(timestamp, 'UTC') IN ($(printf "'%s'," "${DAYS[@]}" | sed 's/,$//'))"
NOTE="pilot, wspr.bronze for 2025-05-15, 2025-06-01..30 and 2025-10-30, screened by silver_pilot.balloon_list version 0; is_singleton (RULE-19) not filled: NULL until wspr.wsprdaemon_link is built (pilot step 5); tx_code, rx_code and decoder_generation NULL (D17, D22); the gap register half of RULE-1 not applied (data_mgmt.gap_register not built); not a production build"
q() { clickhouse-client -q "$1" < /dev/null; }
n() { local v; v=$(q "$1"); [[ $v =~ ^[0-9]+$ ]] || { echo "query gave '$v': $1" >&2; exit 1; }; echo "$v"; }
# A fingerprint of every bronze row of the days: a reload that changes a value, not only the count, shows.
probe() { q "SELECT count(), max(id), sum(cityHash64(*)) FROM wspr.bronze WHERE $IN_DAYS FORMAT TSV"; }
whole() {
    # Each count is checked: a failed query is "not whole", never two empty answers that agree.
    local built bronze
    built=$(n "SELECT (SELECT count() FROM $1.silver) + (SELECT count() FROM $1.silver_rejects)") || return 1
    bronze=$(n "SELECT count() FROM wspr.bronze WHERE $IN_DAYS") || return 1
    [ "$built" = "$bronze" ]
}

published=0
for t in "${TABLES[@]}"; do e=$(n "EXISTS TABLE silver_pilot.$t") || exit 1; published=$((published + e)); done
if [ "$published" != 0 ] && [ "$published" != "${#TABLES[@]}" ]; then
    for t in "${TABLES[@]}"; do
        if [ "$(n "EXISTS TABLE silver_pilot.$t")" = 0 ] && [ "$(n "EXISTS TABLE $STAGE.$t")" = 1 ]; then
            q "RENAME TABLE $STAGE.$t TO silver_pilot.$t"; echo "finished a part-way publication: $t" >&2
            published=$((published + 1))
        fi
    done
fi
if [ "$published" != 0 ]; then
    { [ "$published" = "${#TABLES[@]}" ] && whole silver_pilot; } \
        || { echo "silver_pilot holds $published of the ${#TABLES[@]} tables, or they are not whole: drop silver_pilot.silver, silver_rejects and silver_reupload_uncertain by hand and run again" >&2; exit 1; }
    if [ "$(n "SELECT count() FROM silver_pilot.build_records WHERE table_name = 'wspr.silver' AND version = 0")" = 0 ]; then
        q "INSERT INTO silver_pilot.build_records (table_name, version, note) VALUES ('wspr.silver', 0, '$NOTE (record added after publication)')"
        echo "wspr.silver was published without its record: record added" >&2
    fi
    q "DROP DATABASE IF EXISTS $STAGE"
    echo "already published and whole: a build is never rebuilt over" >&2; exit 1
fi

before=$(probe)
echo "bronze before: $before"
[ "$(n "SELECT count() FROM silver_pilot.balloon_list WHERE list_version = 0")" -gt 0 ] \
    || { echo "the pilot's balloon list version 0 is not built" >&2; exit 1; }
present=$(n "SELECT uniqExact(toDate(timestamp, 'UTC')) FROM wspr.bronze WHERE $IN_DAYS")
[ "$present" = "${#DAYS[@]}" ] || { echo "wspr.bronze holds $present of the ${#DAYS[@]} days" >&2; exit 1; }
# CREATE OR REPLACE: applying them again completes a part-way install and changes nothing else.
clickhouse-client --multiquery < "$root/src/56-geometry_functions.sql"

build_time=$(q "SELECT toString(now('UTC'))")
q "DROP DATABASE IF EXISTS $STAGE"
q "CREATE DATABASE $STAGE COMMENT 'staging for silver_pilot builds; dropped after each'"
clickhouse-client --multiquery --param_db=$STAGE < "$here/ddl.sql"
for d in "${DAYS[@]}"; do
    clickhouse-client --multiquery --param_db=$STAGE --param_src=wspr --param_list_db=silver_pilot --param_list_version=0 \
        --param_day_from="$d" --param_day_to="$d" --param_build_time="$build_time" < "$here/build.sql"
done

# Checks before publishing: every bronze row of the days is in silver or the rejects, once; bronze unchanged.
whole $STAGE || { echo "silver + rejects do not equal bronze's rows for the days" >&2; exit 1; }
dups=$(n "SELECT count() FROM (SELECT spot_id FROM (SELECT spot_id FROM $STAGE.silver UNION ALL SELECT spot_id FROM $STAGE.silver_rejects) GROUP BY spot_id HAVING count() > 1)")
[ "$dups" = 0 ] || { echo "$dups spot_ids twice" >&2; exit 1; }
after=$(probe)
echo "bronze after:  $after"
[ "$before" = "$after" ] || { echo "bronze changed during the build: not published" >&2; exit 1; }
echo "RULE-17 uncertain matches: $(n "SELECT count() FROM $STAGE.silver_reupload_uncertain")"

q "RENAME TABLE $(for t in "${TABLES[@]}"; do printf '%s.%s TO silver_pilot.%s, ' "$STAGE" "$t" "$t"; done | sed 's/, $//')"
q "INSERT INTO silver_pilot.build_records (table_name, version, note) VALUES ('wspr.silver', 0, '$NOTE')"
q "DROP DATABASE $STAGE"
echo "published (build_time $build_time)"
