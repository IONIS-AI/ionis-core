#!/bin/bash
# The pilot's station registry: station.site and station.device, registry_version 1, from the pilot's
# wspr.silver (2025-05-15, 2025-06-01..30, 2025-10-30) and wspr.wsprdaemon_silver (June), then
# wspr.silver's tx_code and rx_code, in silver_pilot (as site and device). Not a production build:
# version 1 of a registry built from empty, which production does once only (RULE-4).
#
# Three builds, in staging databases of their own: version 1; the replay, version 2 built from version
# 1 and the same evidence; and the shuffle, version 1 again from empty with the evidence rows in
# another order. The replay and the shuffle must equal version 1 but for registry_version and
# built_at. Then a copy of silver_pilot.silver gets the codes, and one RENAME publishes the registry
# and replaces silver. Reads silver_pilot and wspr; writes silver_pilot and the three staging
# databases only. One run at a time.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
silver=$(cd "$here/../wspr.silver" && pwd)
exec 9>"${TMPDIR:-/tmp}/silver_pilot_build.lock"
flock -n 9 || { echo "another silver_pilot build is running" >&2; exit 1; }
STAGE=silver_pilot_stage_station
REPLAY=silver_pilot_stage_station_replay
SHUFFLE=silver_pilot_stage_station_shuffle
DAYS=(2025-05-15 $(seq -f '2025-06-%02g' 1 30) 2025-10-30)
NOTE_SITE="pilot, registry_version 1 from empty: silver_pilot.silver (2025-05-15, 2025-06-01..30, 2025-10-30) and silver_pilot.wsprdaemon_silver (June), bronze locators from wspr.bronze and wspr.wsprdaemon_raw; not a production build"
NOTE_SILVER="pilot, wspr.bronze for 2025-05-15, 2025-06-01..30 and 2025-10-30, screened by silver_pilot.balloon_list version 0; is_singleton (RULE-19) filled for 2025-06-01..30 from silver_pilot.wsprdaemon_link (pilot step 5), NULL on 2025-05-15 and 2025-10-30, which have no WsprDaemon silver; tx_code and rx_code from silver_pilot.site registry_version 1 (pilot step 6); decoder_generation NULL (D22); the gap register half of RULE-1 not applied (data_mgmt.gap_register not built); not a production build"
q() { clickhouse-client -q "$1" < /dev/null; }
n() { local v; v=$(q "$1"); [[ $v =~ ^[0-9]+$ ]] || { echo "query gave '$v': $1" >&2; exit 1; }; echo "$v"; }
has() { local v; v=$(n "EXISTS TABLE $1") || exit 1; echo "$v"; }
# count and a hash of every row, columns listed by the caller; never an empty answer.
fp() { local v; v=$(q "SELECT count(), sum(cityHash64(formatRow('TSV', $2))) FROM $1 FORMAT TSV") || exit 1
    [[ $v =~ ^[0-9]+$'\t'[0-9]+$ ]] || { echo "fingerprint of $1 gave '$v'" >&2; exit 1; }; echo "$v"; }
S_COLS="* EXCEPT (tx_code, rx_code)"
REG="* EXCEPT (registry_version, built_at)"
records() {
    local r
    for t in station.site station.device; do
        r=$(n "SELECT count() FROM silver_pilot.build_records WHERE table_name = '$t' AND version = 1") || exit 1
        [ "$r" != 0 ] || q "INSERT INTO silver_pilot.build_records (table_name, version, note) VALUES ('$t', 1, '$NOTE_SITE')"
    done
    q "ALTER TABLE silver_pilot.build_records UPDATE note = '$NOTE_SILVER' WHERE table_name = 'wspr.silver' AND version = 0 SETTINGS mutations_sync = 2"
}

# Finish a RENAME stopped part-way: the old silver moved out, the rest not yet in.
prev=$(has $STAGE.silver_prev)
if [ "$prev" = 1 ]; then
    for t in silver site device; do
        out=$(has silver_pilot.$t); in=$(has $STAGE.$t)
        if [ "$out" = 0 ] && [ "$in" = 1 ]; then q "RENAME TABLE $STAGE.$t TO silver_pilot.$t"; echo "finished a part-way publication: $t" >&2; fi
    done
fi
published=$(has silver_pilot.site)
if [ "$published" = 1 ]; then
    for t in silver device; do e=$(has silver_pilot.$t); [ "$e" = 1 ] || { echo "silver_pilot.site is published but $t is missing: see $STAGE" >&2; exit 1; }; done
    records
    for x in $STAGE $REPLAY $SHUFFLE; do q "DROP DATABASE IF EXISTS $x"; done
    echo "already published: a registry is never rebuilt over" >&2; exit 1
fi

for t in silver wsprdaemon_silver wsprdaemon_link build_records; do
    e=$(has silver_pilot.$t); [ "$e" = 1 ] || { echo "silver_pilot.$t is not built" >&2; exit 1; }
done
coded=$(n "SELECT countIf(tx_code IS NOT NULL OR rx_code IS NOT NULL) FROM silver_pilot.silver") || exit 1
[ "$coded" = 0 ] || { echo "silver_pilot.silver already has codes" >&2; exit 1; }
# bronze's locators, which evidence.sql reads, are fingerprinted with the silver inputs
IN_DAYS="toDate(timestamp, 'UTC') IN ($(printf "'%s'," "${DAYS[@]}" | sed 's/,$//'))"
B_BRONZE="wspr.bronze WHERE $IN_DAYS"; B_RAW="wspr.wsprdaemon_raw WHERE time >= '2025-06-01' AND time < '2025-07-01'"
inputs() {
    local a b c d e
    a=$(fp silver_pilot.silver "$S_COLS") || exit 1; b=$(fp silver_pilot.wsprdaemon_silver "*") || exit 1
    c=$(fp silver_pilot.wsprdaemon_link "*") || exit 1; d=$(fp "$B_BRONZE" "id, grid, reporter_grid") || exit 1
    e=$(fp "$B_RAW" "time, rx_sign, rx_id, tx_sign, band, tx_loc, rx_loc") || exit 1
    echo "$a $b $c $d $e"
}
before_s=$(fp silver_pilot.silver "$S_COLS")
before=$(inputs) || exit 1

built_at=$(q "SELECT toString(now('UTC'))")
for x in $STAGE $REPLAY $SHUFFLE; do
    q "DROP DATABASE IF EXISTS $x"
    q "CREATE DATABASE $x COMMENT 'staging for the silver_pilot registry build; dropped after each'"
    clickhouse-client --multiquery --param_db=$x < "$here/ddl.sql"
done
# The shuffle's evidence is read in the order it is inserted, not sorted by its key.
q "DROP TABLE $SHUFFLE.site_evidence"
q "CREATE TABLE $SHUFFLE.site_evidence ENGINE = MergeTree ORDER BY tuple() EMPTY AS SELECT * FROM $STAGE.site_evidence"
for d in "${DAYS[@]}"; do
    clickhouse-client --multiquery --param_db=$STAGE --param_silver_db=silver_pilot --param_wd_db=silver_pilot \
        --param_link_db=silver_pilot --param_src=wspr --param_day_from="$d" --param_day_to="$d" < "$here/evidence.sql"
done
clickhouse-client --multiquery --param_db=$STAGE --param_version=1 --param_built_at="$built_at" < "$here/build.sql"

# The replay: version 2 from version 1 and the same evidence.
q "INSERT INTO $REPLAY.site SELECT * FROM $STAGE.site"
q "INSERT INTO $REPLAY.device SELECT * FROM $STAGE.device"
q "INSERT INTO $REPLAY.site_evidence SELECT * FROM $STAGE.site_evidence"
clickhouse-client --multiquery --param_db=$REPLAY --param_version=2 --param_built_at="$built_at" < "$here/build.sql"
# The shuffle: version 1 from empty, the evidence inserted in another order.
# Day by day in reverse, each in hashed order: another read order without sorting the whole table at once.
for ((i = ${#DAYS[@]} - 1; i >= 0; i--)); do
    q "INSERT INTO $SHUFFLE.site_evidence SELECT * FROM $STAGE.site_evidence WHERE toDate(time, 'UTC') = '${DAYS[$i]}' ORDER BY cityHash64(ref, role, source)"
done
clickhouse-client --multiquery --param_db=$SHUFFLE --param_version=1 --param_built_at="$built_at" < "$here/build.sql"
for t in site device site_end_code; do
    a=$(fp $STAGE.$t "$REG"); b=$(fp "$REPLAY.$t WHERE registry_version = 2" "$REG"); c=$(fp $SHUFFLE.$t "$REG")
    [ "$a" = "$b" ] || { echo "the replay's $t differs from version 1" >&2; exit 1; }
    [ "$a" = "$c" ] || { echo "the shuffle's $t differs from version 1" >&2; exit 1; }
done
echo "replay and shuffle: identical ($(n "SELECT count() FROM $STAGE.site") sites, $(n "SELECT count() FROM $STAGE.device") devices)"

# The reconciliation: one end code per evidence row; evidence = 2 ends per accepted row of both tables.
ev=$(n "SELECT count() FROM $STAGE.site_evidence") || exit 1
ec=$(n "SELECT count() FROM $STAGE.site_end_code") || exit 1
rows=$(n "SELECT 2 * ((SELECT count() FROM silver_pilot.silver) + (SELECT count() FROM silver_pilot.wsprdaemon_silver))") || exit 1
[ "$ev" = "$rows" ] && [ "$ec" = "$rows" ] || { echo "evidence $ev and end codes $ec, for $rows silver ends" >&2; exit 1; }

# The codes.
clickhouse-client --multiquery --param_db=$STAGE < "$silver/ddl.sql"
q "DROP TABLE $STAGE.silver_rejects"; q "DROP TABLE $STAGE.silver_reupload_uncertain"
for d in "${DAYS[@]}"; do
    clickhouse-client --multiquery --param_db=$STAGE --param_silver_db=silver_pilot --param_reg_db=$STAGE --param_version=1 \
        --param_day_from="$d" --param_day_to="$d" < "$here/codes.sql"
done
after_new=$(fp $STAGE.silver "$S_COLS")
[ "$after_new" = "$before_s" ] || { echo "the coded silver differs from the old beyond tx_code and rx_code" >&2; exit 1; }
bad=$(n "SELECT countIf(rx_code IS NOT NULL AND (placeholder_receiver OR receiver_multi_field OR rx_grid_from_tx)) + countIf(rx_code IS NULL AND NOT (placeholder_receiver OR receiver_multi_field OR rx_grid_from_tx)) FROM $STAGE.silver") || exit 1
[ "$bad" = 0 ] || { echo "$bad rows have rx_code NULL where it should be set, or set where it should be NULL" >&2; exit 1; }
placeholders=$(n "SELECT count() FROM $STAGE.site WHERE replaceRegexpOne(callsign, '[-_].*\$', '') IN ('N0CALL', 'NOCALL', 'AB1CDE', 'SWL', 'TEST', 'AUTO', 'KIWISDR', 'SDRNXZ', 'SWLNXZ', 'NA00SDR', 'NA001SWL', 'NA001SDR', 'NA02SDR')") || exit 1
[ "$placeholders" = 0 ] || { echo "$placeholders sites are placeholder names" >&2; exit 1; }
after=$(inputs) || exit 1
[ "$after" = "$before" ] \
    || { echo "an input changed during the build: not published" >&2; exit 1; }

q "RENAME TABLE silver_pilot.silver TO $STAGE.silver_prev, $STAGE.silver TO silver_pilot.silver, $STAGE.site TO silver_pilot.site, $STAGE.device TO silver_pilot.device"
records
echo "excluded ends:"; q "SELECT source, role, excluded, count() FROM $STAGE.site_end_code WHERE excluded != '' GROUP BY ALL ORDER BY ALL FORMAT TSV"
for x in $STAGE $REPLAY $SHUFFLE; do q "DROP DATABASE $x"; done
echo "published (built_at $built_at)"
