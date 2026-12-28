#!/bin/bash
# station.site's evidence.sql, build.sql and codes.sql run together as build_production.sh runs them, on a
# few silver rows in clickhouse-local (no server, no network): version 1 from the evidence, then version 2
# in a fresh staging seeded from the published version 1 with a day added, each coded a day at a time.
# Every coded row's tx_code and rx_code must be the site of its end's natural key (callsign upper-cased,
# square) in that version, or NULL exactly where RULE-1 excludes the end; the coded rows must equal
# silver beyond the two codes; and version 2 must keep every id version 1 gave (RULE-4).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
sql=${SILVER_SQL:-$here/../silver}   # SILVER_SQL: another copy of the build SQL, to plant an error in
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# shellcheck source=ch-local.sh
. "$here/ch-local.sh"
q() { (cd "$work" && TZ=UTC "${CH_LOCAL[@]}" --path "$work/ch" -q "$1" < /dev/null); }
# a build file with its parameters, as the runner's sqlf passes them
f() {  # file, then name=value...
    local file=$1 p; shift
    : > "$work/run.sql"
    for p in "$@"; do printf "SET param_%s = '%s';\n" "${p%%=*}" "${p#*=}" >> "$work/run.sql"; done
    cat "$file" >> "$work/run.sql"
    (cd "$work" && TZ=UTC "${CH_LOCAL[@]}" --path "$work/ch" --queries-file "$work/run.sql" < /dev/null)
}
bad=0
check() {  # label, query that returns 0 when it holds
    local got; got=$(q "$2")
    [ "$got" = 0 ] || { echo "$1: $got"; bad=1; }
}

# The inputs: src (bronze, as reported), w (wspr.silver, wsprdaemon_silver and wsprdaemon_link), st (published)
for d in src w st reg1 reg2 x; do q "CREATE DATABASE $d"; done
q "CREATE TABLE src.bronze (id UInt64, timestamp DateTime('UTC'), grid FixedString(6), reporter_grid FixedString(6)) ENGINE = MergeTree ORDER BY id"
q "CREATE TABLE src.wsprdaemon_raw (time DateTime('UTC'), rx_sign String, rx_id String, tx_sign String, band Int16,
     tx_loc String, rx_loc String) ENGINE = MergeTree ORDER BY time"
f "$sql/wspr.silver/ddl.sql" db=w
f "$sql/wspr.wsprdaemon_silver/ddl.sql" db=w
f "$sql/wspr.wsprdaemon_link/ddl.sql" db=w
f "$sql/station.site/ddl.sql" db=st

# 1: K1ABC to W7XYZ, both coded. 2: a placeholder receiver (rx NULL). 3: linked to a hashed WsprDaemon
# transmitter (tx NULL). 4: the receiver's grid taken from the transmitter (rx NULL). 5 (day 3, version 2
# only): a new transmitter, VE3NEW, to the same receiver, with its callsign served in lower case.
ins_silver() {  # spot_id, time, tx_call, tx_grid, rx_call, rx_grid, placeholder, rx_grid_from_tx
    q "INSERT INTO w.silver (spot_id, timestamp, cycle, tx_call, rx_call, tx_grid, rx_grid, placeholder_receiver, rx_grid_from_tx, band, snr)
       VALUES ($1, '$2', '$2', '$3', '$5', '$4', '$6', $7, $8, 14, -$1)"
}
ins_silver 1 '2025-06-01 00:00:00' K1ABC  FN42 W7XYZ DN13 false false
ins_silver 2 '2025-06-01 00:02:00' K1ABC  FN42 N0CALL DN13 true false
ins_silver 3 '2025-06-01 00:04:00' G4XYZ  IO91 W7XYZ DN13 false false
ins_silver 4 '2025-06-02 00:00:00' K1ABC  FN42 W7XYZ FN42 false true
q "INSERT INTO src.bronze VALUES (1, '2025-06-01 00:00:00', 'FN42ab', 'DN13sk'), (2, '2025-06-01 00:02:00', 'FN42ab', 'DN13sk'),
     (3, '2025-06-01 00:04:00', 'IO91wm', 'DN13sk'), (4, '2025-06-02 00:00:00', 'FN42ab', 'FN42'),
     (5, '2025-06-03 00:00:00', 'fn03aa', 'DN13sk')"
# WsprDaemon: a hashed transmitter heard by W7XYZ's KIWI1, linked to spot 3; and an ordinary one
q "INSERT INTO w.wsprdaemon_silver (time, cycle, tx_sign, wd_band, tx_call, tx_hashed, rx_sign, rx_id, tx_grid, rx_grid, band) VALUES
     ('2025-06-01 00:04:00', '2025-06-01 00:04:00', '<...>', 20, 'G4XYZ', true, 'W7XYZ', 'KIWI1', 'IO91', 'DN13', 14),
     ('2025-06-02 00:00:00', '2025-06-02 00:00:00', 'K1ABC', 20, 'K1ABC', false, 'W7XYZ', 'KIWI1', 'FN42', 'DN13', 14)"
q "INSERT INTO src.wsprdaemon_raw VALUES ('2025-06-01 00:04:00', 'W7XYZ', 'KIWI1', '<...>', 20, 'IO91wm', 'DN13sk'),
     ('2025-06-02 00:00:00', 'W7XYZ', 'KIWI1', 'K1ABC', 20, 'FN42ab', 'DN13sk')"
q "INSERT INTO w.wsprdaemon_link VALUES ('2025-06-01 00:04:00', 'W7XYZ', 'KIWI1', '<...>', 20, 'selected', 3, true)"

# a version: evidence a day at a time, the build, the codes a day at a time; then published to st
version() {  # staging db, version, last day
    local reg=$1 v=$2 last=$3 d
    f "$sql/station.site/ddl.sql" db=$reg
    if [ "$v" -gt 1 ]; then   # the runner's seeding: the previous published version
        q "INSERT INTO $reg.site SELECT * FROM st.site WHERE registry_version = $((v - 1))"
        q "INSERT INTO $reg.device SELECT * FROM st.device WHERE registry_version = $((v - 1))"
    fi
    for d in $(seq 0 $(( ($(date -u -d "$last" +%s) - $(date -u -d 2025-06-01 +%s)) / 86400 ))); do
        d=$(date -u -d "2025-06-01 +$d day" +%F)
        f "$sql/station.site/evidence.sql" db=$reg src=src silver_db=w wd_db=w link_db=w day_from=$d day_to=$d
    done
    f "$sql/station.site/build.sql" db=$reg version=$v built_at='2026-12-28 00:00:00'
    q "INSERT INTO st.site SELECT * FROM $reg.site WHERE registry_version = $v"
    q "INSERT INTO st.device SELECT * FROM $reg.device WHERE registry_version = $v"
    q "DROP TABLE IF EXISTS x.silver"; f "$sql/wspr.silver/ddl.sql" db=x
    for d in $(seq 0 $(( ($(date -u -d "$last" +%s) - $(date -u -d 2025-06-01 +%s)) / 86400 ))); do
        d=$(date -u -d "2025-06-01 +$d day" +%F)
        f "$sql/station.site/codes.sql" db=x silver_db=w reg_db=$reg version=$v day_from=$d day_to=$d
    done
    q "CREATE TABLE IF NOT EXISTS st.coded (registry_version UInt32, spot_id UInt64, tx_code Nullable(UInt32), rx_code Nullable(UInt32))
       ENGINE = MergeTree ORDER BY (registry_version, spot_id)"
    q "INSERT INTO st.coded SELECT $v, spot_id, tx_code, rx_code FROM x.silver"
}
# what a version's codes must be, from the natural keys and the exclusions alone, never from site_end_code
verify() {  # version
    local v=$1 V="registry_version = $1"
    check "version $v: evidence rows not two per silver end" \
        "SELECT (SELECT count() FROM reg$v.site_evidence) - 2 * ((SELECT count() FROM w.silver) + (SELECT count() FROM w.wsprdaemon_silver))"
    check "version $v: coded rows not silver's beyond the codes" \
        "SELECT (SELECT (count(), sum(cityHash64(formatRow('TSV', * EXCEPT (tx_code, rx_code))))) FROM x.silver)
             != (SELECT (count(), sum(cityHash64(formatRow('TSV', * EXCEPT (tx_code, rx_code))))) FROM w.silver)"
    check "version $v: rows whose tx_code is not their transmitter's site (or set where excluded)" \
        "SELECT count() FROM x.silver AS c
         LEFT JOIN (SELECT callsign, square, site_id FROM st.site WHERE $V) AS s ON s.callsign = upper(toString(c.tx_call)) AND s.square = c.tx_grid
         WHERE NOT (if(c.spot_id = 3, c.tx_code IS NULL, c.tx_code IS NOT NULL AND c.tx_code = s.site_id))
         SETTINGS join_use_nulls = 1"
    check "version $v: rows whose rx_code is not their receiver's site (or set where excluded)" \
        "SELECT count() FROM x.silver AS c
         LEFT JOIN (SELECT callsign, square, site_id FROM st.site WHERE $V) AS s ON s.callsign = upper(toString(c.rx_call)) AND s.square = c.rx_grid
         WHERE NOT (if(c.spot_id IN (2, 4), c.rx_code IS NULL, c.rx_code IS NOT NULL AND c.rx_code = s.site_id))
         SETTINGS join_use_nulls = 1"
    check "version $v: a transmitter and its receiver share a code" \
        "SELECT count() FROM x.silver WHERE tx_code = rx_code"
    check "version $v: W7XYZ's KIWI1 not one active device" \
        "SELECT count() != 1 FROM st.device WHERE $V AND rx_sign = 'W7XYZ' AND rx_id = 'KIWI1' AND status = 'active'"
}

version reg1 1 2025-06-02
verify 1
check "version 1: not 2 sites (K1ABC FN42, W7XYZ DN13; every other end excluded)" "SELECT count() != 2 FROM st.site WHERE registry_version = 1"

# version 2: a day added to silver, built in a fresh staging seeded from version 1
ins_silver 5 '2025-06-03 00:00:00' ve3new FN03 W7XYZ DN13 false false
version reg2 2 2025-06-03
verify 2
check "version 2: an id version 1 gave changed or went" \
    "SELECT count() FROM (SELECT callsign, square, site_id FROM st.site WHERE registry_version = 1) AS a
     LEFT JOIN (SELECT callsign, square, site_id FROM st.site WHERE registry_version = 2) AS b USING (callsign, square)
     WHERE b.site_id != a.site_id SETTINGS join_use_nulls = 0"
check "version 2: a row version 1 coded is coded differently" \
    "SELECT count() FROM (SELECT * FROM st.coded WHERE registry_version = 1) AS a
     JOIN (SELECT * FROM st.coded WHERE registry_version = 2) AS b USING (spot_id)
     WHERE NOT (a.tx_code <=> b.tx_code AND a.rx_code <=> b.rx_code)"
check "version 2: VE3NEW FN03 not the next id" \
    "SELECT (SELECT site_id FROM st.site WHERE registry_version = 2 AND callsign = 'VE3NEW' AND square = 'FN03')
         != (SELECT max(site_id) + 1 FROM st.site WHERE registry_version = 1)"
exit $bad
