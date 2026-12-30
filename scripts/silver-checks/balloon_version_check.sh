#!/bin/bash
# Check which balloon list version build_production.sh's balloon step will freeze, with its own
# functions, against a list and build log in clickhouse-local (no server, no network). A published
# version is done; another published version is not this one; only the next version after the last is
# built, on a published version only; a freeze stopped part-way (rows or daily counts without a
# publication) is refused; and a version after 1 is refused unless the previous version's daily counts
# are all kept, each day once, since its "fewer rows than an earlier version read" check would
# otherwise compare against nothing.
# A version that passes these gates goes on to the build, which here stops at its first step: no
# register (gap_build gives 0).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# shellcheck source=ch-local.sh
. "$here/ch-local.sh"
# shellcheck source=../silver/build_production.sh
. "$here/../silver/build_production.sh"
q() { (cd "$work" && TZ=UTC "${CH_LOCAL[@]}" --path "$work/ch" -q "$1" < /dev/null); }
lock() { :; }
gap_build() { echo 0; }
W=w; DM=dm; FIRST_DAY=2008-03-11
q "CREATE DATABASE w"; q "CREATE DATABASE dm"
q "CREATE TABLE dm.silver_build_log (step LowCardinality(String), year UInt16, status Enum8('published' = 1, 'failed' = 2, 'skipped' = 3),
     rows UInt64, seconds UInt32, note String, gap_build UInt32 DEFAULT 0, at DateTime('UTC')) ENGINE = MergeTree ORDER BY (step, year, at)"
sed 's/{db:Identifier}/w/g' "$here/../silver/wspr.balloon_list/ddl.sql" > "$work/ddl.sql"
(cd "$work" && TZ=UTC "${CH_LOCAL[@]}" --path "$work/ch" --multiquery < "$work/ddl.sql")
# version 1 published through 2008-03-20: its rows and its logged publication
q "INSERT INTO w.balloon_list SELECT 1, '2008-03-20', concat('B', toString(number)), 'velocity_day', '2008-03-15', 9, 99 FROM numbers(100)"
q "INSERT INTO dm.silver_build_log (step, year, status, rows, seconds, note, at)
     VALUES ('balloon', 0, 'published', 100, 1, 'version 1, bronze_through 2008-03-20, gap register build 1', '2026-12-23 20:54:26')"
bad=0
expect() {  # LIST_VERSION, exit status, text the output must hold, what the case is
    local out rc=0
    out=$(LIST_VERSION=$1; ${STEP:-balloon} 2>&1) || rc=$?
    [ "$rc" = "$2" ] && [[ $out == *"$3"* ]] || { echo "$4: ${STEP:-balloon} version $1 gave status $rc, '$out'; expected $2, '$3'"; bad=1; }
}
expect 1 0 "version 1 already published" "the published version is done"
# the build log unreadable: never read as a publication, nor as none
q "RENAME TABLE dm.silver_build_log TO dm.silver_build_log_away"
expect 1 1 "the build log can't be read" "a published version, its log unreadable"
q "RENAME TABLE dm.silver_build_log_away TO dm.silver_build_log"
expect 3 1 "version 3 is not the next after 1" "a version skipped is refused"
expect 2 1 "version 1's daily counts are not all kept" "the next version, with no daily counts for the previous one"
# version 1's counts, all but one day: wspr from FIRST_DAY, WsprDaemon from its first file (2020-03-29,
# after this version's bronze_through, so none), through bronze_through
q "INSERT INTO w.balloon_list_days SELECT 1, 'wspr', toDate('2008-03-11') + number, 5 FROM numbers(9)"
expect 2 1 "version 1's daily counts are not all kept" "the previous version's counts with a day missing"
q "INSERT INTO w.balloon_list_days VALUES (1, 'wspr', '2008-03-15', 5)"
expect 2 1 "version 1's daily counts are not all kept" "a day twice standing in for the day missing"
STEP=balloon_days expect 1 1 "kept incomplete or twice" "balloon-days on counts with a day twice and one missing"
q "ALTER TABLE w.balloon_list_days DELETE WHERE list_version = 1 AND day = '2008-03-15' SETTINGS mutations_sync = 1"
q "INSERT INTO w.balloon_list_days VALUES (1, 'wspr', '2008-03-15', 5)"
q "INSERT INTO w.balloon_list_days VALUES (1, 'wspr', '2008-03-20', 5)"
expect 2 1 "the gap register is not built" "the next version, its previous counts all kept, goes on to the build"
# a freeze stopped between its two inserts: version 2's daily counts and no rows
q "INSERT INTO w.balloon_list_days VALUES (2, 'wspr', '2008-03-11', 5)"
expect 2 1 "version 2 has daily counts and no rows" "a version's daily counts without its rows"
q "ALTER TABLE w.balloon_list_days DELETE WHERE list_version = 2 SETTINGS mutations_sync = 1"
# a version with rows and no logged publication: an interrupted freeze, never taken as done
q "INSERT INTO w.balloon_list SELECT 2, '2008-03-20', concat('B', toString(number)), 'velocity_day', '2008-03-15', 9, 99 FROM numbers(100)"
expect 2 1 "an interrupted freeze" "a version's rows without its publication"
q "INSERT INTO w.balloon_list_days SELECT 2, 'wspr', toDate('2008-03-11') + number, 5 FROM numbers(10)"
expect 3 1 "version 2 has rows and no publication logged" "the next version built on an unpublished one"
STEP=balloon_days expect 2 1 "version 2 has no publication logged" "balloon-days on an unpublished version"
# the silver build reads a published version only: version 2's 100 rows without a publication are refused
LIST_VERSION=2 list_ok && { echo "list_ok: an unpublished version 2 passed"; bad=1; }
LIST_VERSION=1 list_ok || { echo "list_ok: the published version 1 was refused"; bad=1; }
# a version 1 through 2020-04-01 needs WsprDaemon's days too, from its first file
q "TRUNCATE TABLE w.balloon_list"; q "TRUNCATE TABLE w.balloon_list_days"
q "INSERT INTO w.balloon_list SELECT 1, '2020-04-01', concat('B', toString(number)), 'velocity_day', '2019-03-15', 9, 99 FROM numbers(100)"
q "INSERT INTO w.balloon_list_days SELECT 1, 'wspr', toDate('2008-03-11') + number, 5 FROM numbers(dateDiff('day', toDate('2008-03-11'), toDate('2020-04-01')) + 1)"
q "INSERT INTO w.balloon_list_days SELECT 1, 'wsprdaemon_spots', toDate('2020-03-29') + number, 5 FROM numbers(3)"
expect 2 1 "version 1's daily counts are not all kept" "WsprDaemon's last day missing"
q "INSERT INTO w.balloon_list_days VALUES (1, 'wsprdaemon_spots', '2020-04-01', 5)"
expect 2 1 "the gap register is not built" "both feeds' days all kept"
exit $bad
