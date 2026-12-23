#!/bin/bash
# The pilot's wspr.wsprdaemon_link for June 2025, then wspr.silver RULE-19 (is_singleton) for those
# days, in silver_pilot. Not a production build. Reads silver_pilot.silver and
# silver_pilot.wsprdaemon_silver, which earlier pilot steps built. 2025-05-15 and 2025-10-30 have no
# WsprDaemon silver, so their rows keep is_singleton NULL.
#
# Built in its own staging database: the link, and a copy of silver_pilot.silver with is_singleton
# set for June. Checked, then published in one RENAME: the new silver replaces the old one, and the
# link moves in. A run stopped part-way through that RENAME is finished by the next. Writes
# silver_pilot and silver_pilot_stage_link only. One run at a time.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
silver=$(cd "$here/../wspr.silver" && pwd)
exec 9>"${TMPDIR:-/tmp}/silver_pilot_build.lock"
flock -n 9 || { echo "another silver_pilot build is running" >&2; exit 1; }
STAGE=silver_pilot_stage_link
DAYS=($(seq -f '2025-06-%02g' 1 30))
JUNE="timestamp >= '2025-06-01 00:00:00' AND timestamp < '2025-07-01 00:00:00'"
NOTE_LINK="pilot, silver_pilot.silver reporting view and silver_pilot.wsprdaemon_silver for 2025-06-01..30; not a production build"
NOTE_SILVER="pilot, wspr.bronze for 2025-05-15, 2025-06-01..30 and 2025-10-30, screened by silver_pilot.balloon_list version 0; is_singleton (RULE-19) filled for 2025-06-01..30 from silver_pilot.wsprdaemon_link (pilot step 5), NULL on 2025-05-15 and 2025-10-30, which have no WsprDaemon silver; tx_code, rx_code and decoder_generation NULL (D17, D22); the gap register half of RULE-1 not applied (data_mgmt.gap_register not built); not a production build"
q() { clickhouse-client -q "$1" < /dev/null; }
n() { local v; v=$(q "$1"); [[ $v =~ ^[0-9]+$ ]] || { echo "query gave '$v': $1" >&2; exit 1; }; echo "$v"; }
# has TABLE: 1 or 0, or the run stops; never an empty answer read as "no table".
has() { local v; v=$(n "EXISTS TABLE $1") || exit 1; echo "$v"; }
# Every column (silver's but is_singleton, so the new silver can be checked to be the old plus RULE-19).
fingerprint() { local v; v=$(q "SELECT count(), sum(cityHash64(formatRow('TSV', ${2:-*}))) FROM $1 FORMAT TSV") || exit 1
    [[ $v =~ ^[0-9]+$'\t'[0-9]+$ ]] || { echo "fingerprint of $1 gave '$v'" >&2; exit 1; }; echo "$v"; }
S_COLS="* EXCEPT is_singleton"
records() {
    # Once the registry has coded silver (step 6), its note is the later and the true one: keep it.
    local registry; registry=$(has silver_pilot.site) || exit 1
    [ "$registry" = 1 ] || q "ALTER TABLE silver_pilot.build_records UPDATE note = '$NOTE_SILVER' WHERE table_name = 'wspr.silver' AND version = 0 SETTINGS mutations_sync = 2"
    local recorded; recorded=$(n "SELECT count() FROM silver_pilot.build_records WHERE table_name = 'wspr.wsprdaemon_link' AND version = 0") || exit 1
    if [ "$recorded" = 0 ]; then
        q "INSERT INTO silver_pilot.build_records (table_name, version, note) VALUES ('wspr.wsprdaemon_link', 0, '$NOTE_LINK')"
    fi
}

# Finish a RENAME stopped part-way: the old silver moved out, the new one or the link not yet in.
prev=$(has $STAGE.silver_prev)
if [ "$prev" = 1 ]; then
    for t in silver wsprdaemon_link; do
        out=$(has silver_pilot.$t); in=$(has $STAGE.$t)
        if [ "$out" = 0 ] && [ "$in" = 1 ]; then
            q "RENAME TABLE $STAGE.$t TO silver_pilot.$t"; echo "finished a part-way publication: $t" >&2
        fi
    done
fi
linked=$(has silver_pilot.wsprdaemon_link); have_silver=$(has silver_pilot.silver)
if [ "$linked" = 1 ]; then
    [ "$have_silver" = 1 ] || { echo "the link is published but silver_pilot.silver is missing: see $STAGE" >&2; exit 1; }
    records
    q "DROP DATABASE IF EXISTS $STAGE"
    echo "already published: a build is never rebuilt over" >&2; exit 1
fi

for t in silver wsprdaemon_silver build_records; do
    e=$(has silver_pilot.$t); [ "$e" = 1 ] || { echo "silver_pilot.$t is not built" >&2; exit 1; }
done
recorded=$(n "SELECT count() FROM silver_pilot.build_records WHERE table_name = 'wspr.silver' AND version = 0") || exit 1
[ "$recorded" = 1 ] || { echo "wspr.silver has $recorded build records, not 1: run its pilot again to finish it" >&2; exit 1; }
[ "$(n "SELECT countIf(is_singleton IS NOT NULL) FROM silver_pilot.silver")" = 0 ] \
    || { echo "silver_pilot.silver already has is_singleton" >&2; exit 1; }
present=$(n "SELECT uniqExact(toDate(time, 'UTC')) FROM silver_pilot.wsprdaemon_silver WHERE time >= '2025-06-01' AND time < '2025-07-01'")
[ "$present" = 30 ] || { echo "silver_pilot.wsprdaemon_silver holds $present of June's 30 days" >&2; exit 1; }
before_s=$(fingerprint silver_pilot.silver "$S_COLS")
before_w=$(fingerprint silver_pilot.wsprdaemon_silver)

q "DROP DATABASE IF EXISTS $STAGE"
q "CREATE DATABASE $STAGE COMMENT 'staging for the silver_pilot link build; dropped after each'"
clickhouse-client --multiquery --param_db=$STAGE < "$here/ddl.sql"
clickhouse-client --multiquery --param_db=$STAGE < "$silver/ddl.sql"
q "DROP TABLE $STAGE.silver_rejects"; q "DROP TABLE $STAGE.silver_reupload_uncertain"
for d in "${DAYS[@]}"; do
    clickhouse-client --multiquery --param_db=$STAGE --param_silver_db=silver_pilot --param_wd_db=silver_pilot \
        --param_day_from="$d" --param_day_to="$d" < "$here/build.sql"
done
for d in "${DAYS[@]}"; do
    clickhouse-client --multiquery --param_db=$STAGE --param_silver_db=silver_pilot --param_wd_db=silver_pilot \
        --param_link_db=$STAGE --param_day_from="$d" --param_day_to="$d" < "$silver/singleton.sql"
done
q "INSERT INTO $STAGE.silver SELECT * FROM silver_pilot.silver WHERE NOT ($JUNE)"

# Checks before publishing. The link: one row per WsprDaemon silver row, by key; no spot_id selected
# twice; every selected spot_id a reporting-view row. The new silver: the old one but for is_singleton.
links=$(n "SELECT count() FROM $STAGE.wsprdaemon_link") || exit 1
wd=$(n "SELECT count() FROM silver_pilot.wsprdaemon_silver WHERE time >= '2025-06-01' AND time < '2025-07-01'") || exit 1
[ "$links" = "$wd" ] \
    || { echo "link rows do not equal WsprDaemon silver rows" >&2; exit 1; }
[ "$(n "SELECT count() FROM (SELECT time, rx_sign, rx_id, tx_sign, wd_band FROM $STAGE.wsprdaemon_link GROUP BY ALL HAVING count() > 1)")" = 0 ] \
    || { echo "a WsprDaemon key has two link rows" >&2; exit 1; }
[ "$(n "SELECT count() FROM (SELECT spot_id FROM $STAGE.wsprdaemon_link WHERE link = 'selected' GROUP BY spot_id HAVING count() > 1)")" = 0 ] \
    || { echo "a spot_id is selected twice" >&2; exit 1; }
[ "$(n "SELECT count() FROM $STAGE.wsprdaemon_link WHERE link = 'selected' AND spot_id NOT IN (SELECT spot_id FROM silver_pilot.silver WHERE in_reporting_view)")" = 0 ] \
    || { echo "a selected spot_id is not in the reporting view" >&2; exit 1; }
after_new=$(fingerprint $STAGE.silver "$S_COLS")
[ "$after_new" = "$before_s" ] || { echo "the new silver differs from the old beyond is_singleton" >&2; exit 1; }
nulls=$(n "SELECT countIf(is_singleton IS NULL) FROM $STAGE.silver WHERE $JUNE") || exit 1
not_one=$(n "SELECT countIf(placeholder_receiver OR receiver_multi_field) FROM silver_pilot.silver WHERE $JUNE") || exit 1
[ "$nulls" = "$not_one" ] \
    || { echo "June's NULL is_singleton rows are not exactly the placeholder and multi-field rows" >&2; exit 1; }
after_s=$(fingerprint silver_pilot.silver "$S_COLS"); after_w=$(fingerprint silver_pilot.wsprdaemon_silver)
[ "$after_s" = "$before_s" ] && [ "$after_w" = "$before_w" ] \
    || { echo "an input changed during the build: not published" >&2; exit 1; }

q "RENAME TABLE silver_pilot.silver TO $STAGE.silver_prev, $STAGE.silver TO silver_pilot.silver, $STAGE.wsprdaemon_link TO silver_pilot.wsprdaemon_link"
records
q "DROP DATABASE $STAGE"
echo "published"
