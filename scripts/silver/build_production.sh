#!/bin/bash
# The production build of the WSPR silver tables, from the build SQL in scripts/silver/<table>/.
#
#   build_production.sh gap              data_mgmt.gap_register, the whole history, built again on every
#                                        run (a new build_id), since bronze days settle after a build
#   build_production.sh balloon          wspr.balloon_list version LIST_VERSION (1 unless set), frozen once it
#                                        reconciles (needs gap); only the next version after the last published
#   build_production.sh balloon-check    the published version reconciled again with bronze (read-only)
#   build_production.sh balloon-days     the published version's daily counts, recorded once, after it reconciles
#                                        again (a version frozen before wspr.balloon_list_days was kept)
#   build_production.sh years [N]        every year, N at a time (default 4), each in its own staging
#                                        database: wspr.wsprdaemon_silver and _noise_silver (2020 on),
#                                        wspr.silver, wspr.wsprdaemon_link and is_singleton (needs balloon)
#   build_production.sh year YYYY        one year (what `years` runs)
#   build_production.sh paths            wspr.path_geometry: every pair of squares the spot tables hold
#                                        (years and rebuild run it at their end)
#   build_production.sh rebuild Y [Y..]  those years again, though published (all: every year), 4 at a
#                                        time: after a rule changes. A year is rebuilt whole, since the
#                                        link and is_singleton read its silver. When a table's structure
#                                        changed, only `rebuild all`: the old table is kept as _prev
#                                        until it is dropped by hand, after the check
#   build_production.sh registry         station.site and station.device: the next version, from every
#                                        year and the last version (needs years), when a year was published
#                                        since the last; the evidence and end codes stay in staging
#   build_production.sh codes [N]        wspr.silver's tx_code and rx_code, every year, N at a time
#                                        (needs registry); then the registry's staging is dropped
#   build_production.sh decoder          decoder_generation (D22) set in place in wspr.silver and
#                                        wspr.wsprdaemon_silver, a partition at a time, for silver built
#                                        before the mapping: nothing else changes (tx_code and rx_code
#                                        stay)
#   build_production.sh txevidence [Y..] wspr.transmission_evidence (D5), each year from 2020 (the
#                                        WsprDaemon years: only the opportunity trials read it) whose
#                                        silver was published after its last build, or the years given;
#                                        a month at a time in a staging database, then its months
#                                        replace (about 2 h for every year)
#   build_production.sh solar            solar.silver (D9), in full from the nine solar versions and
#                                        bronze tables, in a staging database, exchanged into place once it
#                                        reconciles (about 10 s); the first run renames the old 3-hourly
#                                        table to solar.silver_v1, kept, retired
#   build_production.sh status           what each step and year is
#
# The registry's working tables hold a row per end of every silver row (about 35B rows, 7.6 bytes a row
# on disk, so some 0.6 TB with the end codes): check the disk first. Rebuilding the current year (years)
# clears its codes until the registry's next version.
#
# A year is published only when it reconciles: every bronze row of the year is in silver or its rejects,
# once, for each table, and every WsprDaemon silver row has its one link row. A year is final only
# when it was published after its last day plus the longest settling window (SETTLE_DAYS: wspr.live's
# 90 days, docs/spec/README.md, "Settling windows"); until then each run rebuilds it, past years
# included, never final because the calendar turned. Then each of the year's
# months replaces its partition in the production table, so a rerun replaces, never adds. A year that
# fails publishes nothing and is logged with the reason: an infrastructure failure (the server, memory)
# is a rerun of that year; a data failure stops that table until its defect is in the spec with a rule
# and a case. A step or year already published is skipped. Every result is a row of
# data_mgmt.silver_build_log.
#
# No new year starts between 06:00 and 16:00 UTC (the 07:00 and 14:00 jobs), unless ANYTIME=1.
# The current year reads wspr.bronze as wspr-live-ingest writes it (its 20:33 run can last an hour): start
# `years` after that run ends, or the year fails with "bronze changed during the build" and is rerun.
# Reads wspr's and solar's bronze and versions tables; writes wspr's, data_mgmt's and solar's silver tables,
# data_mgmt.silver_build_log and silver_build_* staging databases (SILVER_WSPR_DB, SILVER_DM_DB,
# SILVER_STATION_DB and SILVER_SOLAR_DB name other targets, to test the runner). No network.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
# The production databases; another pair (W, DM) builds a scratch copy, for testing the runner
W=${SILVER_WSPR_DB:-wspr}; DM=${SILVER_DM_DB:-data_mgmt}; ST=${SILVER_STATION_DB:-station}
SO=${SILVER_SOLAR_DB:-solar}   # solar.silver's target; its inputs are always the production solar tables
# a scratch build names its own station database too, so it never writes the production registry
if [ "$W" != wspr ] && [ "$ST" = station ]; then echo "SILVER_WSPR_DB is a scratch target: set SILVER_STATION_DB too" >&2; exit 1; fi
LIST_VERSION=${LIST_VERSION:-1}   # the balloon list version a build reads, and the one balloon freezes
[[ $LIST_VERSION =~ ^[1-9][0-9]*$ ]] || { echo "LIST_VERSION is not a version: '$LIST_VERSION'" >&2; exit 1; }
WD_FIRST_YEAR=2020
FIRST_DAY=2008-03-11
SETTLE_DAYS=90   # the longest settling window of the year's sources (wspr.live; WsprDaemon is 8)
q() { clickhouse-client -q "$1" < /dev/null; }
n() { local v; v=$(q "$1"); [[ $v =~ ^[0-9]+$ ]] || { echo "query gave '$v': $1" >&2; return 1; }; echo "$v"; }
sqlf() { local f=$1; shift; clickhouse-client --multiquery "$@" < "$f"; }
# a staging database past 50 GB is refused a DROP unless the size limit is lifted for that query
dropdb() { q "DROP DATABASE IF EXISTS $1 SETTINGS max_table_size_to_drop = 0"; }
log() {  # step, year, status, rows, seconds, note[, gap register build read]
    q "INSERT INTO $DM.silver_build_log (step, year, status, rows, seconds, note, gap_build)
       VALUES ('$1', $2, '$3', $4, $5, '$(printf '%s' "$6" | tr -d "'\\\\" | cut -c1-500)', ${7:-0})"
}
# the gap register build a step read, so a later reader can compare that build's day evidence with a newer
# one: added to a log made before it (setup, and codes, which runs without setup)
log_columns() { q "ALTER TABLE $DM.silver_build_log ADD COLUMN IF NOT EXISTS gap_build UInt32 DEFAULT 0 AFTER note"; }
done_already() {  # step, year[, since]: a failed query stops the run, never read as "published"
    # the latest build of the step and year that ran (a skip, outside the window, ran nothing) must be a
    # publication: a later failure means not done, whatever was published before it. A publication before
    # the last structure change (migrate) went into the old tables, so doesn't count; since: only a
    # publication whose build started (at, less its seconds) at or after it counts
    [ $# -lt 3 ] || [[ $3 =~ ^20[0-9]{2}-[0-9]{2}-[0-9]{2}$ ]] || { echo "done_already: no date in '${3}'" >&2; exit 255; }
    local c; c=$(n "SELECT count() FROM (SELECT argMax((status, at, seconds), at) AS l FROM $DM.silver_build_log
                    WHERE step = '$1' AND year = $2 AND status != 'skipped')
                    WHERE l.1 = 'published'
                    AND ('$1' != 'year' OR l.2 >= (SELECT max(at) FROM $DM.silver_build_log WHERE step = 'migrate'))
                    AND l.2 - toIntervalSecond(l.3) >= toDateTime('${3:-1970-01-02}', 'UTC')") || exit 255
    [ "$c" != 0 ]
}
# Each register build keeps its per-day evidence (gap_register_days, its freshness check). fp_diff DB_A BUILD_A
# DB_B BUILD_B FROM TO [FEEDS]: the feed-days FROM to TO whose rows, content or load record differ between the
# two (a day one side lacks differs), as "N[: the first five]"; FEEDS a quoted, comma-separated list.
fp_diff() {  # every feed-day FROM..TO must be on each side exactly once: missing evidence is a difference
    local f=${7:-"'wspr', 'wsprdaemon_spots', 'wsprdaemon_noise'"}
    q "SELECT concat(toString(count()), if(count() = 0, '', concat(': ', arrayStringConcat(arraySlice(arraySort(groupArray(k)), 1, 5), ', '))))
       FROM (SELECT concat(toString(feed), ' ', toString(day)) AS k FROM (
             SELECT toString(feed) AS feed, day, 'a' AS side, rows, content, load FROM $1.gap_register_days WHERE build_id = $2
                    AND day BETWEEN '$5' AND '$6' AND feed IN ($f)
             UNION ALL
             SELECT toString(feed), day, 'b', rows, content, load FROM $3.gap_register_days WHERE build_id = $4
                    AND day BETWEEN '$5' AND '$6' AND feed IN ($f)
             UNION ALL
             SELECT arrayJoin([$f]), toDate('$5') + number, 'want', 0, 0, '' FROM numbers(toUInt64(toDate('$6') - toDate('$5') + 1)))
             GROUP BY feed, day HAVING countIf(side = 'a') != 1 OR countIf(side = 'b') != 1
                    OR uniqExactIf((rows, content, load), side != 'want') != 1)"
}
# the kept WsprDaemon files (RULE-3) whose names match GLOB (a year: 2024-*), their size and Parquet footer
# count, 16 at a time, into DB.wd_kept_files
kept_files() {
    find /mnt/wspr-data/wsprdaemon/spots /mnt/wspr-data/wsprdaemon/noise -maxdepth 1 -name "${2:-????-??-??}.parquet" |
        xargs -r -P 16 -I{} bash -c 'f={}; d=$(mktemp -d); r=$(clickhouse-local --path "$d" --query "SELECT count() FROM file('\''$f'\'', Parquet)" < /dev/null); rm -rf "$d"
            [[ $r =~ ^[0-9]+$ ]] || { echo "footer count of $f failed" >&2; exit 255; }
            k=$(basename "$(dirname "$f")"); printf "%s\t%s\t%s/%s\t%s\t%s\n" "$([ $k = spots ] && echo wsprdaemon_spots || echo wsprdaemon_noise)" "$(basename "$f" .parquet)" "$k" "$(basename "$f")" "$(stat -c %s "$f")" "$r"' \
        | clickhouse-client -q "INSERT INTO $1.wd_kept_files FORMAT TSV"
}
# the kept WSPR files (gap_register RULE-2's inventory, for its load records only): every input
# wspr.bronze's spec names, each with the days it holds, its size and its modification time (a
# refetch file's fetch date), into DB.wspr_kept_files: the monthly wsprspots CSVs (a month), the daily
# wspr.live files and each refetch folder's (a day), and the bronze export (a month)
wspr_kept() {
    local r=/mnt/wspr-data
    { find $r -maxdepth 1 -name 'wsprspots-[0-9][0-9][0-9][0-9]-[0-9][0-9].csv.gz' -printf '%f\t%s\t%T@\n' |
          awk -F'\t' '{ print $1 "\t" substr($1, 11, 7) "-01\tmonth\t" $2 "\t" int($3) }'
      find $r/live $r/wspr-live-refetch-* -mindepth 3 -maxdepth 3 -path '*/[0-9][0-9][0-9][0-9]/[0-9][0-9]/[0-9][0-9].jsonl.gz' \
           -printf '%H\t%P\t%s\t%T@\n' 2>/dev/null |
          awk -F'\t' '{ n = split($1, a, "/"); d = substr($2, 1, 10); gsub("/", "-", d); print a[n] "/" $2 "\t" d "\tday\t" $3 "\t" int($4) }'
      find $r/wspr-bronze-export-* -maxdepth 1 -name 'wspr-bronze-[0-9][0-9][0-9][0-9]-[0-9][0-9].parquet' -printf '%H\t%f\t%s\t%T@\n' 2>/dev/null |
          awk -F'\t' '{ n = split($1, a, "/"); print a[n] "/" $2 "\t" substr($2, 13, 7) "-01\tmonth\t" $3 "\t" int($4) }'
    } | clickhouse-client -q "INSERT INTO $1.wspr_kept_files SELECT path, day_from,
              if(span = 'month', toLastDayOfMonth(day_from), day_from), file_size, toDateTime(mtime, 'UTC')
          FROM input('path String, day_from Date, span String, file_size UInt64, mtime UInt64') FORMAT TSV"
}
# the day from which a publication of year y is final: every source day of it is past its settling window
# (by ClickHouse, not date -d, which macOS's date lacks)
final_from() {
    local d; d=$(q "SELECT toString(toDate('$(( $1 + 1 ))-01-01') + $SETTLE_DAYS)") || return 1
    [[ $d =~ ^20[0-9]{2}-[0-9]{2}-[0-9]{2}$ ]] || { echo "no final date for $1: '$d'" >&2; return 1; }
    echo "$d"
}
lock() {  # one build of a step or year at a time, per target
    exec 9> "/tmp/silver_build_${W}_$1.lock"
    flock -n 9 || { echo "$1: another build of it is running" >&2; exit 255; }
}
list_ok() {  # the spec's freshness check: a production version under 100 entries is refused, and one
             # whose publication isn't logged (an interrupted freeze) is never read
    local c; c=$(n "SELECT count() FROM $W.balloon_list WHERE list_version = $LIST_VERSION") || return 1
    [ "$c" -ge 100 ] && balloon_published "$LIST_VERSION"
}
window() {
    [ "${ANYTIME:-0}" = 1 ] && return 0
    local h; h=$(date -u +%-H); [ "$h" -ge 16 ] || [ "$h" -lt 6 ]
}
last_day() { q "SELECT toString(toDate(max(timestamp)) - 1) FROM wspr.bronze"; }   # the last whole day loaded

setup() {
    q "CREATE DATABASE IF NOT EXISTS $DM"; q "CREATE DATABASE IF NOT EXISTS $W"; q "CREATE DATABASE IF NOT EXISTS $ST"
    q "CREATE TABLE IF NOT EXISTS $DM.silver_build_log (
         step LowCardinality(String), year UInt16, status Enum8('published' = 1, 'failed' = 2, 'skipped' = 3),
         rows UInt64, seconds UInt32, note String, at DateTime('UTC') DEFAULT now())
       ENGINE = MergeTree ORDER BY (step, year, at)"
    log_columns
    # the tables, from the same ddl.sql src/'s copies are made from (make test checks they agree)
    sqlf "$here/data_mgmt.gap_register/ddl.sql" --param_db=$DM
    for f in wspr.balloon_list wspr.wsprdaemon_silver wspr.wsprdaemon_noise_silver wspr.silver wspr.wsprdaemon_link wspr.path_geometry wspr.transmission_evidence; do
        sqlf "$here/$f/ddl.sql" --param_db=$W
    done
    sqlf "$here/station.site/ddl.sql" --param_db=$ST
    # CREATE OR REPLACE: the ionis_geo_ and ionis_decoder_ functions the silver builds call
    sqlf "$root/src/56-geometry_functions.sql"
    sqlf "$root/src/57-decoder_generation.sql"
    # decoder_generation came to wsprdaemon_silver after the table (D22): added where ddl.sql has it, so
    # a year's months still replace into it; decoder sets its values
    q "ALTER TABLE $W.wsprdaemon_silver ADD COLUMN IF NOT EXISTS decoder_generation LowCardinality(Nullable(String)) AFTER version"
}

# ── gap register ──────────────────────────────────────────────────────────────────────────────────────
gap() {
    lock gap
    local t0=$SECONDS S=silver_build_${W}_gap cutoff to bid
    cutoff=$(date -u +'%Y-%m-%d %H:00:00'); to=$(date -u -d "$cutoff" +%F)
    dropdb $S; q "CREATE DATABASE $S"
    sqlf "$here/data_mgmt.gap_register/ddl.sql" --param_db=$S
    # wspr_recorded_days: none (every day OURS-6, -11 and -12 name is whole in bronze, measured 2026-12-23)
    # the kept WsprDaemon files, and WSPR's (its load records only)
    kept_files $S; wspr_kept $S
    local P=(--param_db=$S --param_src=wspr --param_cutoff="$cutoff" --param_day_from=$FIRST_DAY --param_day_to=$to)
    # above both tables: evidence left by a build stopped before its intervals is never reused
    bid=$(( $(n "SELECT greatest((SELECT max(build_id) FROM $DM.gap_register), (SELECT max(build_id) FROM $DM.gap_register_days))") + 1 ))
    # the day evidence before and after the intervals: inputs that changed in between (a load running)
    # would leave intervals no fingerprint describes, so they are refused
    sqlf "$here/data_mgmt.gap_register/days.sql" "${P[@]}" --param_build_id=$bid
    # the load records the build read, kept for a reader to compare at extraction (never by this runner)
    sqlf "$here/data_mgmt.gap_register/loads.sql" "${P[@]}" --param_build_id=$bid
    sqlf "$here/data_mgmt.gap_register/day_status.sql" "${P[@]}"
    sqlf "$here/data_mgmt.gap_register/build.sql" "${P[@]}" --param_build_id=$bid
    # the kept files listed again, so a file replaced during the build shows
    q "TRUNCATE TABLE $S.wd_kept_files"; kept_files $S
    sqlf "$here/data_mgmt.gap_register/days.sql" "${P[@]}" --param_build_id=0
    local moved; moved=$(fp_diff $S $bid $S 0 $FIRST_DAY "$to")
    [ "${moved%%:*}" = 0 ] || { log gap 0 failed 0 $((SECONDS - t0)) "inputs changed during the build ($moved): rerun"; return 1; }
    local bad; bad=$(n "SELECT count() FROM (SELECT start, end, lagInFrame(end) OVER (PARTITION BY feed, substream ORDER BY start
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS prev, row_number() OVER (PARTITION BY feed, substream ORDER BY start) AS k
            FROM $S.gap_register) WHERE end <= start OR (k > 1 AND prev != start)")
    [ "$bad" = 0 ] || { log gap 0 failed 0 $((SECONDS - t0)) "$bad intervals overlap or leave holes"; return 1; }
    # the evidence first: a build_id with intervals and no evidence would read as every day changed
    q "INSERT INTO $DM.gap_register_days SELECT * FROM $S.gap_register_days WHERE build_id = $bid"
    q "INSERT INTO $DM.gap_register_loads SELECT * FROM $S.gap_register_loads WHERE build_id = $bid"
    q "INSERT INTO $DM.gap_register SELECT * FROM $S.gap_register"
    local rows; rows=$(n "SELECT count() FROM $DM.gap_register WHERE build_id = $bid")
    log gap 0 published "$rows" $((SECONDS - t0)) "build_id $bid, cutoff $cutoff" $bid
    dropdb $S
    echo "gap register: published build $bid ($rows intervals)"
}
gap_build() { n "SELECT max(build_id) FROM $DM.gap_register"; }

# ── balloon list ──────────────────────────────────────────────────────────────────────────────────────
# Each count is taken by n, which fails on a query error or an empty answer, and the caller stops on that
# failure: a count never compared after a failed query reads as a pass.
# balloon_published V: 0 when version V's publication is logged, 1 when not, 2 when the log can't be read
balloon_published() {
    local c; c=$(n "SELECT count() FROM $DM.silver_build_log WHERE step = 'balloon' AND status = 'published'
                    AND startsWith(note, 'version $1,')") || return 2
    [ "$c" != 0 ]
}
# balloon_days_kept V: 0 when version V's daily counts hold every expected (feed, day) exactly once, wspr
# from FIRST_DAY and WsprDaemon from its first file (2020-03-29), through V's bronze_through (a day twice
# never stands in for a day missing); 1 when not; 2 when a query fails
balloon_days_kept() {
    local pt got want
    pt=$(q "SELECT toString(any(bronze_through)) FROM $W.balloon_list WHERE list_version = $1") || return 2
    [[ $pt =~ ^20[0-9]{2}-[0-9]{2}-[0-9]{2}$ ]] || { echo "version $1 has no bronze_through: '$pt'" >&2; return 2; }
    got=$(n "SELECT countIf(n = 1) * (countIf(n != 1) = 0) FROM (SELECT feed, day, count() AS n FROM $W.balloon_list_days
             WHERE list_version = $1 GROUP BY feed, day
             HAVING ((feed = 'wspr' AND day >= '$FIRST_DAY') OR (feed = 'wsprdaemon_spots' AND day >= '2020-03-29')) AND day <= '$pt')") || return 2
    want=$(n "SELECT dateDiff('day', toDate('$FIRST_DAY'), toDate('$pt')) + 1 + greatest(0, dateDiff('day', toDate('2020-03-29'), toDate('$pt')) + 1)") || return 2
    [ "$got" = "$want" ]
}
balloon() {
    lock balloon
    # by version: this version published (its rows, and its publication logged) is done; another
    # version published is not this one. Only the next version after the last published is built.
    local last rows days rc
    last=$(n "SELECT max(list_version) FROM $W.balloon_list") || return 1
    rows=$(n "SELECT count() FROM $W.balloon_list WHERE list_version = $LIST_VERSION") || return 1
    if [ "$rows" != 0 ]; then
        rc=0; balloon_published "$LIST_VERSION" || rc=$?
        [ $rc = 2 ] && { echo "balloon list: the build log can't be read" >&2; return 1; }
        [ $rc = 0 ] || { echo "balloon list: version $LIST_VERSION has rows and no publication logged (an interrupted freeze): delete its rows by hand" >&2; return 1; }
        echo "balloon list: version $LIST_VERSION already published"; return 0
    fi
    [ "$LIST_VERSION" = $((last + 1)) ] || { echo "balloon list: version $LIST_VERSION is not the next after $last" >&2; return 1; }
    # the last stored version must be a publication, never an interrupted freeze, to be built on
    if [ "$last" != 0 ]; then
        rc=0; balloon_published "$last" || rc=$?
        [ $rc = 2 ] && { echo "balloon list: the build log can't be read" >&2; return 1; }
        [ $rc = 0 ] || { echo "balloon list: version $last has rows and no publication logged (an interrupted freeze): delete its rows by hand" >&2; return 1; }
    fi
    # daily counts already stored for this unpublished version: a freeze stopped between its two inserts
    days=$(n "SELECT count() FROM $W.balloon_list_days WHERE list_version = $LIST_VERSION") || return 1
    [ "$days" = 0 ] || { echo "balloon list: version $LIST_VERSION has daily counts and no rows (an interrupted freeze): delete them by hand" >&2; return 1; }
    # the previous version's daily counts must be kept, or "fewer rows than an earlier version read"
    # below would compare against nothing and pass (balloon-days records a version's counts once)
    if [ "$LIST_VERSION" -gt 1 ]; then
        rc=0; balloon_days_kept $((LIST_VERSION - 1)) || rc=$?
        [ $rc = 2 ] && { echo "balloon list: version $((LIST_VERSION - 1))'s daily counts can't be read" >&2; return 1; }
        [ $rc = 0 ] || { echo "balloon list: version $((LIST_VERSION - 1))'s daily counts are not all kept: run balloon-days with LIST_VERSION=$((LIST_VERSION - 1)) first" >&2; return 1; }
    fi
    local t0=$SECONDS S=silver_build_${W}_balloon bid through
    bid=$(gap_build); [ "$bid" -gt 0 ] || { echo "the gap register is not built" >&2; return 1; }
    # bronze_through: the last day before the register's first partial wspr or wsprdaemon_spots day,
    # so the freeze (RULE-1) holds by construction, and at least 93 days back, as RULE-1 requires;
    # later spots are not yet balloon-screened (RULE-2)
    through=$(q "SELECT toString(least(today() - 93, toDate(min(start)) - 1)) FROM $DM.gap_register
                 WHERE build_id = $bid AND substream = '' AND feed IN ('wspr', 'wsprdaemon_spots') AND state = 'partial'")
    [[ $through =~ ^20[0-9]{2}-[0-9]{2}-[0-9]{2}$ ]] || { echo "no bronze_through from the register: '$through'" >&2; return 1; }
    dropdb $S; q "CREATE DATABASE $S"
    sqlf "$here/wspr.balloon_list/ddl.sql" --param_db=$S
    local P=(--param_db=$S --param_src=wspr --param_list_version=$LIST_VERSION --param_bronze_through=$through)
    sqlf "$here/wspr.balloon_list/type2.sql" "${P[@]}"
    local y; for y in $(seq 2008 "${through:0:4}"); do
        sqlf "$here/wspr.balloon_list/velocity.sql" "${P[@]}" \
            --param_velocity_from="$( [ "$y" = 2008 ] && echo $FIRST_DAY || echo "$y-01-01")" \
            --param_velocity_to="$( [ "$y" = "${through:0:4}" ] && echo "$through" || echo "$y-12-31")"
    done
    bfail() { log balloon 0 failed 0 $((SECONDS - t0)) "$1" "$bid"; echo "balloon list: FAILED: $1" >&2; return 1; }
    local dups; dups=$(n "SELECT count() FROM (SELECT callsign, flag_reason, flag_date FROM $S.balloon_list GROUP BY ALL HAVING count() > 1)")
    [ "$dups" = 0 ] || { bfail "$dups keys twice"; return 1; }
    [ "$(n "SELECT count() FROM $S.balloon_list")" -ge 100 ] || { bfail "under 100 entries"; return 1; }
    [ "$(n "SELECT count() FROM $W.balloon_list WHERE list_version = $LIST_VERSION")" = 0 ] \
        || { bfail "version $LIST_VERSION exists: a version is never rebuilt"; return 1; }
    # The reconciliation before the freeze (the spec's). Completeness: every day from the first through
    # bronze_through is covered by the register build in wspr and, from WsprDaemon's first file,
    # wsprdaemon_spots, and none is partial (a WsprDaemon day with no logged file, or one that doesn't
    # reconcile, is partial, RULE-3)
    local hole; hole=$(n "SELECT count() FROM (
            SELECT f.1 AS feed, toDate(arrayJoin(range(toUInt32(toDateTime(f.2, 'UTC')), toUInt32(toDateTime(toDate('$through'), 'UTC')) + 1, 86400))) AS d
            FROM (SELECT arrayJoin([('wspr', toDate('$FIRST_DAY')), ('wsprdaemon_spots', toDate('2020-03-29'))]) AS f)) AS w
        LEFT JOIN (SELECT toString(feed) AS feed, toDate(arrayJoin(range(toUInt32(toDate(start)), toUInt32(toDate(end - 1)) + 1))) AS d,
                          countIf(state = 'partial') AS p, count() AS k
                   FROM $DM.gap_register WHERE build_id = $bid AND substream = '' AND feed IN ('wspr', 'wsprdaemon_spots')
                   GROUP BY feed, d) AS r ON r.feed = w.feed AND r.d = w.d
        WHERE r.k = 0 OR r.p > 0 SETTINGS join_use_nulls = 0")
    [ "$hole" = 0 ] || { bfail "$hole days through $through partial or not covered in register build $bid"; return 1; }
    # the inputs as they stand are the register build's, day by day (a kept spots file replaced since, or
    # bronze changed, stops the freeze)
    sqlf "$here/data_mgmt.gap_register/ddl.sql" --param_db=$S; kept_files $S || { bfail "the kept WsprDaemon files"; return 1; }
    sqlf "$here/data_mgmt.gap_register/days.sql" --param_db=$S --param_src=wspr --param_build_id=0 --param_day_from=$FIRST_DAY --param_day_to=$through
    local moved; moved=$(fp_diff $S 0 $DM $bid $FIRST_DAY "$through" "'wspr', 'wsprdaemon_spots'")
    [ "${moved%%:*}" = 0 ] || { bfail "inputs differ from register build $bid's evidence ($moved)"; return 1; }
    # each day holds at least the rows an earlier version's record gives
    local fell; fell=$(n "SELECT count() FROM (SELECT feed, day, max(rows) AS was FROM $W.balloon_list_days WHERE list_version < $LIST_VERSION
                              AND day <= '$through' GROUP BY feed, day) AS p
                          ALL INNER JOIN (SELECT toString(feed) AS feed, day, rows FROM $S.gap_register_days WHERE build_id = 0) AS c
                          ON c.feed = toString(p.feed) AND c.day = p.day WHERE c.rows < p.was")
    [ "$fell" = 0 ] || { bfail "$fell days hold fewer rows than an earlier version read"; return 1; }
    # RULE-2 and RULE-3 recomputed apart from the builders give exactly the version's keys and values
    balloon_reconcile $S "$through" || { bfail "the recomputation from bronze differs (the lines above)"; return 1; }
    # and the inputs once more, after that whole-history scan, just before the freeze
    q "TRUNCATE TABLE $S.wd_kept_files"; kept_files $S || { bfail "the kept WsprDaemon files"; return 1; }
    sqlf "$here/data_mgmt.gap_register/days.sql" --param_db=$S --param_src=wspr --param_build_id=1 --param_day_from=$FIRST_DAY --param_day_to=$through
    moved=$(fp_diff $S 1 $S 0 $FIRST_DAY "$through" "'wspr', 'wsprdaemon_spots'")
    [ "${moved%%:*}" = 0 ] || { bfail "inputs changed during the reconciliation ($moved): rerun"; return 1; }
    q "INSERT INTO $W.balloon_list_days SELECT $LIST_VERSION, feed, day, rows FROM $S.gap_register_days
       WHERE build_id = 0 AND feed IN ('wspr', 'wsprdaemon_spots') AND day <= '$through'"
    q "INSERT INTO $W.balloon_list SELECT * FROM $S.balloon_list"
    local rows; rows=$(n "SELECT count() FROM $W.balloon_list WHERE list_version = $LIST_VERSION")
    log balloon 0 published "$rows" $((SECONDS - t0)) "version $LIST_VERSION, bronze_through $through, gap register build $bid ($(q "SELECT extract(argMax(note, at), 'cutoff .*') FROM $DM.silver_build_log WHERE step = 'gap' AND status = 'published' AND startsWith(note, 'build_id $bid,')")), reconciled" "$bid"
    dropdb $S
    echo "balloon list: published version $LIST_VERSION ($rows entries, bronze_through $through, gap register build $bid)"
}
# The spec's reconciliation of a list version (DB.balloon_list, LIST_VERSION) against bronze through
# THROUGH: velocity entries a year at a time, then telemetry over the whole history. Read-only. Prints
# each part's line; fails when any part has a key on one side only or a value that differs.
balloon_reconcile() {
    local db=$1 through=$2 y r bad=0
    for y in $(seq 2008 "${through:0:4}") telemetry; do
        if [ $y = telemetry ]; then
            r=$(clickhouse-client --readonly 2 --max_bytes_before_external_group_by 2000000000 --multiquery --param_list_db=$db \
                --param_list_version=$LIST_VERSION --param_src=wspr --param_bronze_through=$through \
                --param_day_from=1970-01-02 --param_day_to=1970-01-01 --param_telemetry=1 < "$here/wspr.balloon_list/reconcile.sql") || return 1
        else
            r=$(clickhouse-client --readonly 2 --multiquery --param_list_db=$db --param_list_version=$LIST_VERSION --param_src=wspr \
                --param_bronze_through=$through --param_day_from=$y-01-01 --param_day_to=$y-12-31 --param_telemetry=0 \
                < "$here/wspr.balloon_list/reconcile.sql") || return 1
        fi
        echo "  balloon reconciliation $y: only recomputed, only listed, values differ, listed twice: $(cut -f2- <<< "$r" | tr '\t' ' ')"
        [ "$(cut -f2- <<< "$r")" = $'0\t0\t0\t0' ] || bad=1
    done
    return $bad
}
balloon_check() {  # the published version, reconciled again (read-only)
    local through; through=$(q "SELECT toString(any(bronze_through)) FROM $W.balloon_list WHERE list_version = $LIST_VERSION")
    [[ $through =~ ^20[0-9]{2}-[0-9]{2}-[0-9]{2}$ ]] || { echo "version $LIST_VERSION is not built" >&2; exit 1; }
    balloon_reconcile $W "$through" && echo "balloon list version $LIST_VERSION: reconciles with bronze through $through"
}
balloon_days() {  # the published version's daily counts, once: only while it still reconciles with bronze
    lock balloon
    local S=silver_build_${W}_balloon_days through c moved
    through=$(q "SELECT toString(any(bronze_through)) FROM $W.balloon_list WHERE list_version = $LIST_VERSION")
    [[ $through =~ ^20[0-9]{2}-[0-9]{2}-[0-9]{2}$ ]] || { echo "version $LIST_VERSION is not built" >&2; return 1; }
    local rc=0; balloon_published "$LIST_VERSION" || rc=$?
    [ $rc = 2 ] && { echo "balloon list: the build log can't be read" >&2; return 1; }
    [ $rc = 0 ] || { echo "balloon list: version $LIST_VERSION has no publication logged: its counts are not recorded" >&2; return 1; }
    c=$(n "SELECT count() FROM $W.balloon_list_days WHERE list_version = $LIST_VERSION") || return 1
    if [ "$c" != 0 ]; then
        rc=0; balloon_days_kept "$LIST_VERSION" || rc=$?
        [ $rc = 2 ] && { echo "balloon list: version $LIST_VERSION's daily counts can't be read" >&2; return 1; }
        [ $rc = 0 ] || { echo "balloon list: version $LIST_VERSION's daily counts are kept incomplete or twice ($c rows): delete them by hand (DELETE FROM $W.balloon_list_days WHERE list_version = $LIST_VERSION), then run balloon-days again" >&2; return 1; }
        echo "balloon list: version $LIST_VERSION's daily counts are already kept ($c days)"; return 0
    fi
    dropdb $S; q "CREATE DATABASE $S"
    sqlf "$here/data_mgmt.gap_register/ddl.sql" --param_db=$S; kept_files $S || { echo "the kept WsprDaemon files" >&2; return 1; }
    sqlf "$here/data_mgmt.gap_register/days.sql" --param_db=$S --param_src=wspr --param_build_id=0 --param_day_from=$FIRST_DAY --param_day_to=$through
    balloon_reconcile $W "$through" || { echo "balloon list: version $LIST_VERSION no longer reconciles with bronze through $through: nothing recorded" >&2; return 1; }
    q "TRUNCATE TABLE $S.wd_kept_files"; kept_files $S || { echo "the kept WsprDaemon files" >&2; return 1; }
    sqlf "$here/data_mgmt.gap_register/days.sql" --param_db=$S --param_src=wspr --param_build_id=1 --param_day_from=$FIRST_DAY --param_day_to=$through
    moved=$(fp_diff $S 1 $S 0 $FIRST_DAY "$through" "'wspr', 'wsprdaemon_spots'")
    [ "${moved%%:*}" = 0 ] || { echo "balloon list: inputs changed during the reconciliation ($moved): rerun" >&2; return 1; }
    q "INSERT INTO $W.balloon_list_days SELECT $LIST_VERSION, feed, day, rows FROM $S.gap_register_days
       WHERE build_id = 0 AND feed IN ('wspr', 'wsprdaemon_spots') AND day <= '$through'"
    dropdb $S
    rc=0; balloon_days_kept "$LIST_VERSION" || rc=$?
    [ $rc = 0 ] || { echo "balloon list: version $LIST_VERSION's daily counts, just recorded, are not complete: look before freezing the next" >&2; return 1; }
    c=$(n "SELECT count() FROM $W.balloon_list_days WHERE list_version = $LIST_VERSION") || return 1
    echo "balloon list: version $LIST_VERSION's daily counts recorded ($c days through $through)"
}

# ── one year ──────────────────────────────────────────────────────────────────────────────────────────
# year_final YEAR BUILD: the year's latest build is a publication made after its settling windows, and its
# register build's evidence equals register build BUILD's for every day it built; else says why it isn't
year_final() {
    local y=$1 gb=$2 ff pb pt pd
    ff=$(final_from "$y") || exit 255
    done_already year "$y" "$ff" || return 1
    pb=$(q "SELECT argMax((gap_build, extract(note, 'days [0-9-]+[.][.]([0-9-]+),')), at) FROM $DM.silver_build_log
            WHERE step = 'year' AND year = $y AND status = 'published' FORMAT TSV") || exit 255
    pb=${pb//[()\']/}; pt=${pb#*,}; pb=${pb%%,*}
    if [ "$pb" = 0 ] || ! [[ $pt =~ ^20[0-9]{2}-[0-9]{2}-[0-9]{2}$ ]]; then
        echo "$y: its publication recorded no register build: rebuilt"; return 1
    fi
    # a publication made while bronze stopped short of the year's end built part of it
    [ "$pt" = "$y-12-31" ] || { echo "$y: built only through $pt: rebuilt"; return 1; }
    pd=$(fp_diff $DM "$pb" $DM "$gb" "$([ "$y" = 2008 ] && echo $FIRST_DAY || echo "$y-01-01")" "$pt") || exit 255
    [ "${pd%%:*}" = 0 ] && return 0
    echo "$y: inputs changed since its build (register build $pb against $gb: $pd): rebuilt"; return 1
}
# publish TABLE FROM_DB YEAR: each month of the year replaces its partition in $W.TABLE
publish() {
    local t=$1 from=$2 y=$3 m p c
    for m in $(seq -w 1 12); do
        p="$y$m"
        c=$(n "SELECT count() FROM system.parts WHERE active AND database = '$from' AND table = '$t' AND partition = '$p'") || return 1
        if [ "$c" != 0 ]; then
            q "ALTER TABLE $W.$t REPLACE PARTITION $p FROM $from.$t" || return 1
        else
            q "ALTER TABLE $W.$t DROP PARTITION $p" || return 1
        fi
    done
}
year() {
    local y=$1 t0=$SECONDS S=silver_build_${W}_$1 X=silver_build_${W}_$1_s
    lock "$y"
    # the register build years and rebuild made for this run (GAP_BUILD), else the latest
    local gb; gb=${GAP_BUILD:-$(gap_build)} || exit 255
    [[ $gb =~ ^[0-9]+$ ]] && [ "$gb" -gt 0 ] || { echo "$y: the gap register is not built" >&2; exit 255; }
    # A year is final when its latest build is a publication made after its settling windows, from inputs
    # that are still the ones this run's register build measured: its register build's evidence for the
    # days it built equals this one's, day by day (rows, content and load records). A changed day of any
    # age reopens the year (wspr.silver RULE-1, wsprdaemon_silver RULE-1); a publication with no register
    # build recorded (before the evidence was kept) is not final. Any other year is rebuilt (its months
    # replace), and so are its dependents: txevidence and codes follow the year's latest publication.
    # a new list version reaches silver only through rebuild all (refuse.sql: wspr.silver RULE-1): checked
    # against every year's latest publication, before a final year is skipped, so no incremental run, of
    # any year, mixes versions
    local built refused
    built=$(q "SELECT ifNull(argMin(v, v = $LIST_VERSION), 0) FROM (SELECT year, toUInt32OrZero(extract(argMax(note, at), 'balloon list ([0-9]+)')) AS v
               FROM $DM.silver_build_log WHERE step = 'year' AND status = 'published' GROUP BY year)") || exit 255
    refused=$(sqlf "$here/wspr.balloon_list/refuse.sql" --param_built="$built" --param_list_version=$LIST_VERSION \
              --param_run="$([ "${REBUILD_ALL:-0}" = 1 ] && echo full || echo incremental)") || exit 255
    [ "$refused" = 0 ] || { log year "$y" failed 0 0 "silver was built from balloon list version $built, and this run reads $LIST_VERSION: a new version reaches silver only through rebuild all" "$gb"
                            echo "$y: FAILED: a new balloon list version reaches silver only through rebuild all" >&2; exit 255; }
    [ "${REBUILD:-0}" != 1 ] && year_final "$y" "$gb" && { echo "$y: final"; return 0; }
    window || { log year "$y" skipped 0 0 "outside the build window"; echo "$y: outside 16:00-06:00 UTC, not started"; return 0; }
    # exit 255 stops `years` starting more years: a failure is looked at before the rest are built
    fail() { log year "$y" failed 0 $((SECONDS - t0)) "$1" "$gb" || true; echo "$y: FAILED: $1" >&2; exit 255; }
    list_ok || fail "balloon list version $LIST_VERSION is not built and published, or under 100 entries"
    local from=$y-01-01 to=$y-12-31 last d wd=0
    [ "$y" = 2008 ] && from=$FIRST_DAY
    last=$(last_day); [[ "$to" > "$last" ]] && to=$last
    [[ "$from" > "$to" ]] && fail "no bronze day in $y"
    [ "$y" -ge $WD_FIRST_YEAR ] && wd=1
    local BR="timestamp >= toDateTime('$from', 'UTC') AND timestamp < toDateTime('$to', 'UTC') + INTERVAL 1 DAY"
    local WR="fetched_day BETWEEN '$from' AND '$to'"
    dropdb $S; dropdb $X; q "CREATE DATABASE $S"; q "CREATE DATABASE $X"
    for f in wspr.silver wspr.wsprdaemon_silver wspr.wsprdaemon_noise_silver wspr.wsprdaemon_link; do sqlf "$here/$f/ddl.sql" --param_db=$S; done
    sqlf "$here/wspr.silver/ddl.sql" --param_db=$X
    # The inputs as they stand, measured as the register measures them (build 0: before; 1: after), must
    # be the register build's for every day of the year, before anything is built from them and again
    # after: a build never reads a day whose evidence differs from the register's (its freshness check)
    sqlf "$here/data_mgmt.gap_register/ddl.sql" --param_db=$S
    [ $wd = 0 ] || kept_files $S "$y-??-??" || fail "the kept WsprDaemon files"
    evidence() { sqlf "$here/data_mgmt.gap_register/days.sql" --param_db=$S --param_src=wspr --param_build_id=$1 \
                     --param_day_from=$from --param_day_to=$to || fail "the inputs' day evidence"; }
    local moved; evidence 0; moved=$(fp_diff $S 0 $DM "$gb" "$from" "$to") || fail "the inputs' day evidence"
    [ "${moved%%:*}" = 0 ] || fail "inputs differ from gap register build $gb's evidence ($moved): build the register again (gap), then the year"

    # WsprDaemon spots and noise, a month at a time, against the gap register build (RULE-1)
    local el_spots el_noise
    if [ $wd = 1 ]; then
        # the days the builders may build (RULE-1): covered by the register build and never partial; the
        # rest are left out by the builders and counted apart below
        elig() { echo "fetched_day IN (SELECT d FROM (SELECT toDate(arrayJoin(range(toUInt32(toDate(start)), toUInt32(toDate(end - 1)) + 1))) AS d, state
                       FROM $DM.gap_register WHERE build_id = $gb AND feed = '$1' AND substream = '') GROUP BY d HAVING countIf(state = 'partial') = 0 AND countIf(state = 'observed') > 0)"; }
        el_spots=$(elig wsprdaemon_spots); el_noise=$(elig wsprdaemon_noise)
    fi
    if [ $wd = 1 ]; then
        local m mf mt
        for m in $(seq -w 1 12); do
            mf=$y-$m-01; mt=$(date -u -d "$mf +1 month -1 day" +%F)
            [[ "$mf" > "$to" ]] && break; [[ "$mt" > "$to" ]] && mt=$to
            sqlf "$here/wspr.wsprdaemon_silver/build.sql" --param_db=$S --param_src=wspr --param_list_db=$W \
                --param_list_version=$LIST_VERSION --param_day_from=$mf --param_day_to=$mt \
                --param_gap_db=$DM --param_gap_build=$gb || fail "wsprdaemon_silver $mf"
            sqlf "$here/wspr.wsprdaemon_noise_silver/build.sql" --param_db=$S --param_src=wspr --param_day_from=$mf --param_day_to=$mt \
                --param_gap_db=$DM --param_gap_build=$gb || fail "wsprdaemon_noise_silver $mf"
        done
    fi
    # wspr.silver, a day at a time
    local bt; bt=$(q "SELECT toString(now('UTC'))")
    for d in $(seq 0 $(( ($(date -u -d "$to" +%s) - $(date -u -d "$from" +%s)) / 86400 ))); do
        d=$(date -u -d "$from +$d day" +%F)
        sqlf "$here/wspr.silver/build.sql" --param_db=$S --param_src=wspr --param_list_db=$W --param_list_version=$LIST_VERSION \
            --param_day_from=$d --param_day_to=$d --param_build_time="$bt" || fail "wspr.silver $d"
    done
    # the link (WsprDaemon years) and is_singleton (every year; before 2020 the WsprDaemon tables are
    # empty, so only WSPR receivers count), a day at a time
    for d in $(seq 0 $(( ($(date -u -d "$to" +%s) - $(date -u -d "$from" +%s)) / 86400 ))); do
        d=$(date -u -d "$from +$d day" +%F)
        if [ $wd = 1 ]; then
            sqlf "$here/wspr.wsprdaemon_link/build.sql" --param_db=$S --param_silver_db=$S --param_wd_db=$S \
                --param_day_from=$d --param_day_to=$d || fail "link $d"
        fi
        sqlf "$here/wspr.silver/singleton.sql" --param_db=$X --param_silver_db=$S --param_wd_db=$S --param_link_db=$S \
            --param_day_from=$d --param_day_to=$d || fail "singleton $d"
    done

    # Reconciliation: every bronze row in silver or its rejects, once; the link one row per WsprDaemon row;
    # is_singleton changed nothing else; bronze unchanged
    local got want
    got=$(n "SELECT (SELECT count() FROM $S.silver) + (SELECT count() FROM $S.silver_rejects)") || fail "count"
    want=$(n "SELECT count() FROM wspr.bronze WHERE $BR") || fail "count"
    [ "$got" = "$want" ] || fail "wspr.silver: silver + rejects $got, bronze $want"
    # an id is unique in bronze and keeps its timestamp, so a duplicate is inside one month
    local m dup
    for m in $(seq -w 1 12); do
        dup=$(n "SELECT count() FROM (SELECT spot_id FROM (SELECT spot_id FROM $S.silver WHERE toYYYYMM(timestamp) = $y$m
                 UNION ALL SELECT spot_id FROM $S.silver_rejects WHERE toYYYYMM(timestamp) = $y$m) GROUP BY spot_id HAVING count() > 1)") || fail "count"
        [ "$dup" = 0 ] || fail "wspr.silver: $dup spot_ids twice in $y-$m"
    done
    local fs fx
    fs=$(q "SELECT count(), sum(cityHash64(formatRow('TSV', * EXCEPT is_singleton))) FROM $S.silver FORMAT TSV")
    fx=$(q "SELECT count(), sum(cityHash64(formatRow('TSV', * EXCEPT is_singleton))) FROM $X.silver FORMAT TSV")
    [ -n "$fs" ] && [ "$fs" = "$fx" ] || fail "is_singleton changed more than is_singleton"
    if [ $wd = 1 ]; then
        got=$(n "SELECT (SELECT count() FROM $S.wsprdaemon_silver) + (SELECT count() FROM $S.wsprdaemon_silver_rejects)")
        want=$(n "SELECT count() FROM wspr.wsprdaemon_raw WHERE $WR AND $el_spots")
        apart_spots=$(n "SELECT count() FROM wspr.wsprdaemon_raw WHERE $WR AND NOT $el_spots")
        [ "$got" = "$want" ] || fail "wsprdaemon_silver: silver + rejects $got, bronze $want (days the register doesn't clear apart)"
        for m in $(seq -w 1 12); do
            dup=$(n "SELECT count() FROM (SELECT time, rx_sign, rx_id, tx_sign, wd_band FROM (
                       SELECT time, rx_sign, rx_id, tx_sign, wd_band FROM $S.wsprdaemon_silver WHERE toYYYYMM(time) = $y$m
                       UNION ALL SELECT time, rx_sign, rx_id, tx_sign, wd_band FROM $S.wsprdaemon_silver_rejects WHERE toYYYYMM(time) = $y$m)
                     GROUP BY ALL HAVING count() > 1)") || fail "count"
            [ "$dup" = 0 ] || fail "wsprdaemon_silver: $dup keys twice in $y-$m"
        done
        got=$(n "SELECT (SELECT count() FROM $S.wsprdaemon_noise_silver) + (SELECT count() FROM $S.wsprdaemon_noise_silver_rejects)")
        want=$(n "SELECT count() FROM wspr.wsprdaemon_noise WHERE $WR AND $el_noise")
        apart_noise=$(n "SELECT count() FROM wspr.wsprdaemon_noise WHERE $WR AND NOT $el_noise")
        [ "$got" = "$want" ] || fail "wsprdaemon_noise_silver: silver + rejects $got, bronze $want"
        got=$(n "SELECT count() FROM $S.wsprdaemon_link"); want=$(n "SELECT count() FROM $S.wsprdaemon_silver")
        [ "$got" = "$want" ] || fail "wsprdaemon_link: $got rows for $want WsprDaemon silver rows"
        for m in $(seq -w 1 12); do
            dup=$(n "SELECT count() FROM (SELECT spot_id FROM $S.wsprdaemon_link WHERE link = 'selected' AND toYYYYMM(time) = $y$m
                     GROUP BY spot_id HAVING count() > 1)") || fail "count"
            [ "$dup" = 0 ] || fail "wsprdaemon_link: $dup spot_ids selected twice in $y-$m"
        done
    fi
    q "TRUNCATE TABLE $S.wd_kept_files"; [ $wd = 0 ] || kept_files $S "$y-??-??" || fail "the kept WsprDaemon files"
    evidence 1; moved=$(fp_diff $S 1 $S 0 "$from" "$to") || fail "the inputs' day evidence"
    [ "${moved%%:*}" = 0 ] || fail "bronze changed during the build ($moved; infrastructure: rerun the year)"
    # RULE-21 and wsprdaemon_silver RULE-16: every row has a generation; a year all unknown is a broken
    # mapping (WsprDaemon served no version before 2025, so only wspr.silver's year is held to it)
    local dg; dg=$(q "SELECT count(), countIf(decoder_generation IS NULL), countIf(decoder_generation = 'unknown') FROM $X.silver FORMAT TSV") || fail "count"
    read -r dg_n dg_null dg_unk <<< "$dg"
    [ "$dg_null" = 0 ] || fail "wspr.silver: $dg_null rows with no decoder_generation"
    [ "$dg_n" = 0 ] || [ "$dg_unk" != "$dg_n" ] || fail "wspr.silver: every decoder_generation of the year is unknown"
    [ $wd = 0 ] || [ "$(n "SELECT countIf(decoder_generation IS NULL) FROM $S.wsprdaemon_silver")" = 0 ] \
        || fail "wsprdaemon_silver: rows with no decoder_generation"

    # Publish, month by month. A failure part-way leaves a mix of months: it is logged, and a rerun of
    # the year replaces every month again
    q "DROP TABLE $X.silver_rejects"; q "DROP TABLE $X.silver_reupload_uncertain"
    local part="publication stopped part-way: rerun the year"
    publish silver $X "$y" || fail "$part"
    publish silver_rejects $S "$y" || fail "$part"; publish silver_reupload_uncertain $S "$y" || fail "$part"
    if [ $wd = 1 ]; then
        for t in wsprdaemon_silver wsprdaemon_silver_rejects wsprdaemon_noise_silver wsprdaemon_noise_silver_rejects wsprdaemon_link; do
            publish $t $S "$y" || fail "$part"
        done
    fi
    local rows; rows=$(n "SELECT count() FROM $X.silver")
    log year "$y" published "$rows" $((SECONDS - t0)) "days $from..$to, balloon list $LIST_VERSION, decoder_generation unknown $dg_unk, gap register build $gb, $([ $wd = 1 ] && echo "with WsprDaemon (days left out: $apart_spots spot rows, $apart_noise noise rows)" || echo 'WSPR only')" "$gb"
    dropdb $S; dropdb $X
    echo "$y: published ($rows silver rows, $((SECONDS - t0)) s)"
}

years() {
    local p=${1:-4} last
    last=$(last_day)
    local rc=0
    gap; GAP_BUILD=$(gap_build)   # the register at this run's cutoff, the one build every worker reads
    seq "${last:0:4}" -1 2008 | GAP_BUILD=$GAP_BUILD WORKER=1 xargs -P "$p" -I{} "$0" year {} || rc=$?
    paths   # also after a failed year: the years that did publish need their pairs
    return $rc
}

# ── a changed table structure ─────────────────────────────────────────────────────────────────────
# The year tables whose ddl.sql no longer matches the live table are moved aside to <table>_prev and
# created again, so the rebuilt months can replace into them; that is allowed only when every year is
# rebuilt. The _prev tables are never dropped here: once the rebuild is checked, drop them by hand.
YEAR_TABLES="wspr.silver:silver wspr.silver:silver_rejects wspr.silver:silver_reupload_uncertain
 wspr.wsprdaemon_silver:wsprdaemon_silver wspr.wsprdaemon_silver:wsprdaemon_silver_rejects
 wspr.wsprdaemon_noise_silver:wsprdaemon_noise_silver wspr.wsprdaemon_noise_silver:wsprdaemon_noise_silver_rejects
 wspr.wsprdaemon_link:wsprdaemon_link"
cols() { q "SELECT groupArray((name, type)) FROM (SELECT name, type FROM system.columns WHERE database = '$1' AND table = '$2' ORDER BY position)"; }
migrate() {  # every: 1 when every year is being rebuilt
    local every=$1 D=silver_build_${W}_ddl e f t changed=()
    dropdb $D; q "CREATE DATABASE $D"
    local a b
    for e in $YEAR_TABLES; do f=${e%%:*}; t=${e##*:}
        sqlf "$here/$f/ddl.sql" --param_db=$D || exit 255
        a=$(cols "$W" "$t") && b=$(cols "$D" "$t") && [ -n "$a" ] && [ "$b" != "[]" ] \
            || { echo "could not read the structure of $t" >&2; exit 255; }
        [ "$a" = "$b" ] || changed+=("$t")
    done
    dropdb $D
    [ ${#changed[@]} = 0 ] && return 0
    [ "$every" = 1 ] || { echo "the structure of ${changed[*]} changed: rebuild all" >&2; exit 1; }
    for t in "${changed[@]}"; do   # every backup name is free before anything is renamed
        e=$(n "EXISTS TABLE $W.${t}_prev") || exit 255
        [ "$e" = 0 ] || { echo "$W.${t}_prev exists: a structure change is part-way; look first" >&2; exit 1; }
    done
    log migrate 0 published 0 0 "renamed to _prev: ${changed[*]}"
    for t in "${changed[@]}"; do
        q "RENAME TABLE $W.$t TO $W.${t}_prev"
        echo "$W.$t: structure changed; the old table is $W.${t}_prev; drop it once the rebuild is checked"
    done
    setup
}

# ── path geometry ─────────────────────────────────────────────────────────────────────────────────────
# Adds every pair of the published spot tables it doesn't hold (RULE-1: a pair's row never changes),
# then checks the table holds each pair once and every pair the spot tables name.
paths() {
    local t0=$SECONDS before rows dup missing
    exec 8> "/tmp/silver_build_${W}_paths.lock"
    flock 8   # waits: two runs adding the same pair would hold it twice
    before=$(n "SELECT count() FROM $W.path_geometry") || exit 255
    sqlf "$here/wspr.path_geometry/build.sql" --param_db=$W --param_silver_db=$W --param_wd_db=$W || exit 255
    rows=$(n "SELECT count() FROM $W.path_geometry")
    dup=$(n "SELECT count() FROM (SELECT tx_grid, rx_grid FROM $W.path_geometry GROUP BY ALL HAVING count() > 1)")
    missing=$(n "SELECT count() FROM (SELECT DISTINCT tx_grid, rx_grid FROM (SELECT tx_grid, rx_grid FROM $W.silver
                 UNION ALL SELECT tx_grid, rx_grid FROM $W.wsprdaemon_silver))
                 WHERE (tx_grid, rx_grid) NOT IN (SELECT tx_grid, rx_grid FROM $W.path_geometry)")
    if [ "$dup" != 0 ] || [ "$missing" != 0 ]; then
        log paths 0 failed "$rows" $((SECONDS - t0)) "$dup pairs twice, $missing pairs missing"; echo "paths: FAILED" >&2; exit 255
    fi
    log paths 0 published "$rows" $((SECONDS - t0)) "$((rows - before)) pairs added"
    echo "paths: $rows pairs ($((rows - before)) added)"
}

# ── registry ──────────────────────────────────────────────────────────────────────────────────────────
REG=silver_build_${W}_registry
# the latest log row of a step and year says published: a later failed rebuild means not
latest_ok() { local c; c=$(n "SELECT count() FROM (SELECT argMax(status, at) AS s FROM $DM.silver_build_log
                              WHERE step = '$1' AND year = $2 GROUP BY year) WHERE s = 'published'") || exit 255; [ "$c" != 0 ]; }
published_at() { q "SELECT toString(max(at)) FROM $DM.silver_build_log WHERE step = '$1' AND year = $2 AND status = 'published'"; }
silver_last() { q "SELECT toString(max(toDate(timestamp))) FROM $W.silver"; }
days() { local d=$1; while [[ ! "$d" > "$2" ]]; do echo "$d"; d=$(date -u -d "$d +1 day" +%F); done; }
evidence_year() {  # the registry's evidence for one year, a day at a time
    local y=$1 from=$1-01-01 to=$1-12-31 last d
    [ "$y" = 2008 ] && from=$FIRST_DAY
    last=$(silver_last); [[ "$to" > "$last" ]] && to=$last
    for d in $(days "$from" "$to"); do
        sqlf "$here/station.site/evidence.sql" --param_db=$REG --param_src=wspr --param_silver_db=$W --param_wd_db=$W \
            --param_link_db=$W --param_day_from=$d --param_day_to=$d || { echo "evidence $d failed" >&2; exit 255; }
    done
}
# the registry's latest published version (0: none yet): the version its latest successful publication
# logged, held by both tables; a version the tables hold past it is an interrupted publication, which
# stops every registry step until its rows are deleted by hand (seeding from it would lose ids)
reg_version() {
    local v t; v=$(n "SELECT toUInt32OrZero(extract(argMaxIf(note, at, status = 'published'), '^version ([0-9]+),'))
                      FROM $DM.silver_build_log WHERE step = 'registry'") || exit 255
    t=$(n "SELECT greatest(ifNull((SELECT max(registry_version) FROM $ST.site), 0), ifNull((SELECT max(registry_version) FROM $ST.device), 0))") || exit 255
    [ "$t" = "$v" ] || { echo "registry: $ST.site or $ST.device holds version $t, the last published is $v: an interrupted publication; delete its rows by hand" >&2; exit 1; }
    if [ "$v" != 0 ]; then
        [ "$(n "SELECT count() FROM $ST.site WHERE registry_version = $v")" != 0 ] && [ "$(n "SELECT count() FROM $ST.device WHERE registry_version = $v")" != 0 ] \
            || { echo "registry: version $v is not in both $ST.site and $ST.device" >&2; exit 1; }
    fi
    echo "$v"
}
# RULE-4: a build is a new version, seeded from the last one, so a key keeps its id and no id is reused;
# the version is appended to station.site and station.device, never replacing one. A new version is
# built when a year was published after the last version (a rebuilt year's codes are cleared and wait
# for it), or when there is none; codes then codes the years rebuilt since their last codes (coded).
registry() {
    lock registry
    local t0=$SECONDS y last ev ec rows built_at V
    fail() { log registry 0 failed 0 $((SECONDS - t0)) "$1" || true; echo "registry: FAILED: $1" >&2; exit 255; }
    V=$(reg_version) || exit 255; V=$((V + 1))
    if [ $V -gt 1 ]; then
        local after; after=$(n "SELECT count() FROM $DM.silver_build_log WHERE step = 'year' AND status = 'published'
                                AND at > (SELECT max(at) FROM $DM.silver_build_log WHERE step = 'registry' AND status = 'published')") || exit 255
        done_already registry 0 && [ "$after" = 0 ] && { echo "registry: version $((V - 1)) is current (no year published since)"; return 0; }
        # the published version's staging holds its end codes until codes is done with them; staging of a
        # build that failed (any other version, or a failure logged last) is dropped below
        if [ "$(n "SELECT count() FROM system.databases WHERE name = '$REG'")" != 0 ] && done_already registry 0 \
           && [ "$(n "SELECT ifNull(max(registry_version), 0) FROM $REG.site_end_code")" = $((V - 1)) ]; then
            echo "registry: version $((V - 1))'s staging is still there, its codes not all published: run codes first" >&2; exit 1
        fi
    fi
    window || { echo "outside 16:00-06:00 UTC: not started" >&2; exit 1; }
    # every year through the last whole bronze day is published, and silver reaches it
    local want; want=$(last_day); last=$(silver_last)
    [[ $want =~ ^20[0-9]{2}- ]] || fail "no bronze"
    for y in $(seq 2008 "${want:0:4}"); do
        done_already year "$y" && latest_ok year "$y" || fail "year $y is not published since the migration, or its last build failed"
    done
    # no year may be republished while the registry reads them
    local years_at; years_at=$(q "SELECT toString(max(at)) FROM $DM.silver_build_log WHERE step = 'year' AND status = 'published'") || fail "log"
    [[ ! "$last" < "$want" ]] || fail "silver ends $last, bronze $want"
    # unpublished staging from a failed run goes before the disk is measured
    dropdb $REG
    local free; free=$(n "SELECT free_space FROM system.disks WHERE name = 'default'") || fail "disk"
    [ "$free" -ge $((1000 * 1024 ** 3)) ] || fail "under 1,000 GiB free: the working tables need some 0.9 TB"
    q "CREATE DATABASE $REG"
    sqlf "$here/station.site/ddl.sql" --param_db=$REG
    # the previous version, which build.sql carries every key and id over from
    if [ $V -gt 1 ]; then
        q "INSERT INTO $REG.site SELECT * FROM $ST.site WHERE registry_version = $((V - 1))" || fail "seeding from version $((V - 1))"
        q "INSERT INTO $REG.device SELECT * FROM $ST.device WHERE registry_version = $((V - 1))" || fail "seeding from version $((V - 1))"
        [ "$(n "SELECT count() FROM $REG.site") $(n "SELECT count() FROM $REG.device")" \
          = "$(n "SELECT count() FROM $ST.site WHERE registry_version = $((V - 1))") $(n "SELECT count() FROM $ST.device WHERE registry_version = $((V - 1))")" ] \
            || fail "seeding from version $((V - 1)): rows differ"
    fi
    # one year at a time: evidence.sql's working table is per database, not per worker
    for y in $(seq 2008 "${last:0:4}"); do "$0" _evidence "$y" || fail "evidence $y"; done
    # one evidence row per end of every accepted row, then one end code per evidence row
    ev=$(n "SELECT count() FROM $REG.site_evidence") || fail "count"
    rows=$(n "SELECT 2 * ((SELECT count() FROM $W.silver) + (SELECT count() FROM $W.wsprdaemon_silver WHERE toDate(time) <= '$last'))") || fail "count"
    [ "$ev" = "$rows" ] || fail "evidence $ev rows for $rows silver ends"
    built_at=$(q "SELECT toString(now('UTC'))")
    # the end codes span every month, and the working tables pass 50 GB
    sqlf "$here/station.site/build.sql" --param_db=$REG --param_version=$V --param_built_at="$built_at" \
        --max_partitions_per_insert_block=0 --max_table_size_to_drop=0 || fail "build.sql"
    ec=$(n "SELECT count() FROM $REG.site_end_code") || fail "count"
    [ "$ec" = "$ev" ] || fail "end codes $ec for $ev evidence rows"
    # every insert block spans the months, so the end codes land in some 2.5M parts, too many for codes to
    # read: each month is merged to one part, one month at a time (some 9 GiB and 4 minutes each; eight
    # at once passed the server's memory)
    local months parts m
    months=$(q "SELECT DISTINCT partition FROM system.parts WHERE active AND database = '$REG' AND table = 'site_end_code' ORDER BY partition") || fail "the end codes' months"
    for m in $months; do
        clickhouse-client --receive_timeout=86400 -q "OPTIMIZE TABLE $REG.site_end_code PARTITION $m FINAL" < /dev/null || fail "merging the end codes of $m"
    done
    # an OPTIMIZE that merged nothing still succeeds: the count is what codes checks
    parts=$(n "SELECT count() FROM system.parts WHERE active AND database = '$REG' AND table = 'site_end_code'") || fail "count"
    [ "$parts" -le 10000 ] || fail "the end codes are still in $parts parts after merging"
    # the codes read only the end codes: the evidence and the build's working tables go now, for disk
    for t in site_evidence site_ends site_new device_new; do q "DROP TABLE IF EXISTS $REG.$t SETTINGS max_table_size_to_drop = 0"; done
    [ "$(q "SELECT toString(max(at)) FROM $DM.silver_build_log WHERE step = 'year' AND status = 'published'")" = "$years_at" ] \
        || fail "a year was republished during the build"
    # a publication that stops part-way is taken back out (this version only), so the next run starts clean
    unpublish() { q "ALTER TABLE $ST.site DELETE WHERE registry_version = $V SETTINGS mutations_sync = 2"
                  q "ALTER TABLE $ST.device DELETE WHERE registry_version = $V SETTINGS mutations_sync = 2"; fail "$1"; }
    [ "$(n "SELECT count() FROM $ST.site WHERE registry_version = $V") $(n "SELECT count() FROM $ST.device WHERE registry_version = $V")" = "0 0" ] \
        || fail "version $V is already in $ST.site or $ST.device (an interrupted publication): delete its rows by hand"
    q "INSERT INTO $ST.site SELECT * FROM $REG.site WHERE registry_version = $V" || unpublish "publication"
    q "INSERT INTO $ST.device SELECT * FROM $REG.device WHERE registry_version = $V" || unpublish "publication"
    local ns nd; ns=$(n "SELECT count() FROM $ST.site WHERE registry_version = $V"); nd=$(n "SELECT count() FROM $ST.device WHERE registry_version = $V")
    log registry 0 published "$ns" $((SECONDS - t0)) \
        "version $V, built_at $built_at, $nd devices, $ev evidence rows, through $last" \
        || unpublish "the publication log"
    echo "registry: published version $V ($ns sites)"
}

# ── tx_code and rx_code ───────────────────────────────────────────────────────────────────────────────
# A year is coded when its latest codes build is a publication started after the year's own latest
# publication: a rebuilt year lost its codes, so codes from before it no longer stand. Codes from an earlier
# version still stand for a year not rebuilt since: a key keeps its id in every version (RULE-4), so a new
# version codes only the rebuilt years.
coded() {  # year
    local c; c=$(n "SELECT count() FROM (SELECT argMax((status, at - toIntervalSecond(seconds)), at) AS l FROM $DM.silver_build_log
             WHERE step = 'codes' AND year = $1 AND status != 'skipped')
             WHERE l.1 = 'published'
             AND l.2 >= (SELECT max(at) FROM $DM.silver_build_log WHERE step = 'year' AND year = $1 AND status = 'published')") || exit 255
    [ "$c" != 0 ]
}
codes_year() {
    local y=$1 t0=$SECONDS X=silver_build_${W}_codes_$1 from=$1-01-01 to=$1-12-31 last d
    lock "$y"   # the year's own lock: both replace its silver partitions
    coded "$y" && { echo "$y codes: current"; return 0; }
    # the version the staging's end codes are: the registry's latest
    local V; V=$(n "SELECT max(registry_version) FROM $REG.site_end_code") || exit 255
    fail() { log codes "$y" failed 0 $((SECONDS - t0)) "$1" || true; echo "$y codes: FAILED: $1" >&2; exit 255; }
    # the end codes are for silver as the registry read it: a year rebuilt since waits for the next version
    window || { echo "$y codes: outside 16:00-06:00 UTC, left for the next run"; exit 0; }
    latest_ok year "$y" || fail "the year's last build failed"
    local ya ra; ya=$(published_at year "$y") || fail "log"; ra=$(published_at registry 0) || fail "log"
    [[ $ya =~ ^20[0-9]{2}- && $ra =~ ^20[0-9]{2}- ]] || fail "log times '$ya' '$ra'"
    # a year rebuilt since waits for the next version; the other years go on
    [[ "$ya" < "$ra" ]] || { echo "$y codes: rebuilt after the registry, waits for its next version"; exit 0; }
    [ "$y" = 2008 ] && from=$FIRST_DAY
    last=$(silver_last); [[ "$to" > "$last" ]] && to=$last
    dropdb $X; q "CREATE DATABASE $X"
    sqlf "$here/wspr.silver/ddl.sql" --param_db=$X
    q "DROP TABLE $X.silver_rejects"; q "DROP TABLE $X.silver_reupload_uncertain"
    for d in $(days "$from" "$to"); do
        sqlf "$here/station.site/codes.sql" --param_db=$X --param_silver_db=$W --param_reg_db=$REG --param_version=$V \
            --param_day_from=$d --param_day_to=$d || fail "codes $d"
    done
    # the coded rows are the old ones but for tx_code and rx_code; rx_code NULL exactly where the
    # receiver is no one station
    local Y="toYear(timestamp) = $y" a b bad
    a=$(q "SELECT count(), sum(cityHash64(formatRow('TSV', * EXCEPT (tx_code, rx_code)))) FROM $X.silver FORMAT TSV")
    b=$(q "SELECT count(), sum(cityHash64(formatRow('TSV', * EXCEPT (tx_code, rx_code)))) FROM $W.silver WHERE $Y FORMAT TSV")
    [ -n "$a" ] && [ "$a" = "$b" ] || fail "the coded silver differs from silver beyond tx_code and rx_code"
    bad=$(n "SELECT countIf((rx_code IS NULL) != (placeholder_receiver OR receiver_multi_field OR rx_grid_from_tx)) FROM $X.silver") || fail "count"
    [ "$bad" = 0 ] || fail "$bad rows have rx_code NULL where it should be set, or set where it should be NULL"
    publish silver $X "$y" || fail "publication stopped part-way: rerun the year"
    log codes "$y" published "$(n "SELECT count() FROM $X.silver")" $((SECONDS - t0)) "registry version $V"
    dropdb $X
    echo "$y codes: published"
}
codes() {
    local p=${1:-4} last y
    lock registry   # never while a registry version is built: its staging is the one codes reads and drops
    log_columns
    done_already registry 0 || { echo "the registry is not published" >&2; exit 1; }
    window || { echo "outside 16:00-06:00 UTC: not started" >&2; exit 1; }
    # the staging goes only once every year is coded
    [ "$(n "SELECT count() FROM system.databases WHERE name = '$REG'")" = 1 ] || { echo "codes: already done, the registry's staging dropped"; return 0; }
    # codes reads every part of a day's month: unmerged end codes ran the server out of open files
    local parts; parts=$(n "SELECT count() FROM system.parts WHERE active AND database = '$REG' AND table = 'site_end_code'") || exit 255
    [ "$parts" -le 10000 ] || { echo "the end codes are in $parts parts, over 10,000: merge them first (OPTIMIZE ... PARTITION FINAL, one month at a time)" >&2; exit 1; }
    # every year the registry covers, from its own end codes, not from silver now
    last=$(q "SELECT toString(max(toDate(time))) FROM $REG.site_end_code") || exit 255
    [[ $last =~ ^20[0-9]{2}- ]] || { echo "the registry's end codes are empty: '$last'" >&2; exit 1; }
    local pv; pv=$(reg_version) || exit 1
    [ "$(n "SELECT max(registry_version) FROM $REG.site_end_code")" = "$pv" ] \
        || { echo "the registry's staging is not version $pv, the published one: rerun registry" >&2; exit 1; }
    seq "${last:0:4}" -1 2008 | xargs -P "$p" -I{} "$0" _codes {} || true
    # every year is coded, or was republished after the registry and so waits for its next version: the
    # staging can code nothing more
    local ra; ra=$(published_at registry 0) || exit 255
    for y in $(seq 2008 "${last:0:4}"); do
        coded "$y" || [[ ! "$(published_at year "$y")" < "$ra" ]] || { echo "$y codes not current: the registry's staging is kept" >&2; exit 1; }
    done
    dropdb $REG
    echo "codes: every year published; the registry's staging dropped"
}

# ── decoder_generation in place ─────────────────────────────────────────────────────────────────────
# Silver built before the mapping (D22) holds decoder_generation NULL. It is a function of the row's own
# version and mode, so it is set where it stands, not rebuilt (a rebuild clears tx_code and rx_code):
# ALTER UPDATE of that one column, a partition at a time, under the year's lock (year and codes replace
# its partitions). Each partition's rows and NULL code counts are the same after; no NULL is left; the
# unknown share is logged per year. A year already done is skipped; rerunning one recomputes the same.
decoder() {
    window || { echo "outside 16:00-06:00 UTC: not started" >&2; exit 1; }
    local y ys
    ys=$(q "SELECT DISTINCT substring(partition, 1, 4) FROM system.parts WHERE active AND database = '$W'
            AND table IN ('silver', 'wsprdaemon_silver') ORDER BY 1") || exit 255
    for y in $ys; do "$0" _decoder "$y" || exit 255; done
    # a year the window closed on exits 0 unstarted: every year must be published
    for y in $ys; do done_already decoder "$y" || { echo "$y decoder not published: rerun decoder" >&2; exit 1; }; done
    echo "decoder: every year published"
}
decoder_year() {
    local y=$1 t0=$SECONDS t src tc keep ps p a b r n nul unk rows=0 note=""
    lock "$y"
    done_already decoder "$y" && { echo "$y decoder: already published"; return 0; }
    fail() { log decoder "$y" failed 0 $((SECONDS - t0)) "$1" || true; echo "$y decoder: FAILED: $1" >&2; exit 255; }
    window || { echo "$y decoder: outside 16:00-06:00 UTC, not started"; exit 0; }
    for t in silver wsprdaemon_silver; do
        src=wspr; tc=timestamp; keep="countIf(tx_code IS NULL), countIf(rx_code IS NULL)"
        [ $t = silver ] || { src=wd; tc=time; keep="0, 0"; }
        ps=$(q "SELECT DISTINCT partition FROM system.parts WHERE active AND database = '$W' AND table = '$t' AND startsWith(partition, '$y') ORDER BY partition") || fail "partitions"
        for p in $ps; do
            # nothing else may be updating the column: then, if the update fails, the one pending is this one
            [ "$(n "SELECT count() FROM system.mutations WHERE database = '$W' AND table = '$t' AND NOT is_done
                     AND position(command, 'UPDATE decoder_generation =') > 0")" = 0 ] \
                || fail "$t: a decoder_generation update is already pending (system.mutations): look first"
            b=$(q "SELECT count(), $keep FROM $W.$t WHERE toYYYYMM($tc) = $p FORMAT TSV") || fail "count"
            if ! clickhouse-client --receive_timeout=86400 --mutations_sync=2 -q "ALTER TABLE $W.$t UPDATE
                    decoder_generation = ionis_decoder_generation('$src', version, mode, mode_ambiguous) IN PARTITION $p WHERE true" < /dev/null; then
                # a failed mutation stays queued and retries: this one, and only this one, is taken back out
                q "KILL MUTATION WHERE database = '$W' AND table = '$t' AND NOT is_done
                     AND position(command, 'UPDATE decoder_generation =') > 0 AND position(command, 'IN PARTITION $p ') > 0" || true
                fail "$t $p: the update failed"
            fi
            a=$(q "SELECT count(), $keep FROM $W.$t WHERE toYYYYMM($tc) = $p FORMAT TSV") || fail "count"
            [ "$a" = "$b" ] || fail "$t $p: rows or NULL codes changed (before $b, after $a)"
        done
        r=$(q "SELECT count(), countIf(decoder_generation IS NULL), countIf(decoder_generation = 'unknown') FROM $W.$t WHERE toYear($tc) = $y FORMAT TSV") || fail "count"
        read -r n nul unk <<< "$r"
        [ "$nul" = 0 ] || fail "$t: $nul rows with no decoder_generation"
        [ $t != silver ] || [ "$n" = 0 ] || [ "$unk" != "$n" ] || fail "silver: every decoder_generation of the year is unknown"
        [ $t = silver ] && rows=$n
        note+="$t unknown $unk of $n; "
    done
    log decoder "$y" published "$rows" $((SECONDS - t0)) "${note%; }"
    echo "$y decoder: published (${note%; })"
}

# ── transmission evidence ─────────────────────────────────────────────────────────────────────────────
# A year's evidence is current when it was built after the year's latest silver publication, and the year's
# silver must be published since the last migration with its last build good; it takes the year's lock, so
# it never reads a year's silver while that year is being rebuilt, and starts only in the build window. Each
# month reconciles before anything is published (the spec's reconciliation): the decodes (build.sql's
# transmission_decodes, staging only) are every WsprDaemon row less the names that are no station, and every
# reporting-view WSPR row less placeholder, multi-field and unlinked MHz-precision 80 m and 60 m rows; the
# evidence rows' (key, receiver, source) set is exactly the decodes' (count and hash); no key is twice;
# receivers are sorted, each once, with a source each. The rows left out are counted in the log.
txevidence_year() {
    local y=$1; local t0=$SECONDS S=silver_build_${W}_txevidence_$1 m from to last rows=0 c bad apart a a1 a2 a3 p1 p2 p3
    lock "$y"
    fail() { log txevidence "$y" failed 0 $((SECONDS - t0)) "$1" || true; echo "$y txevidence: FAILED: $1" >&2; exit 255; }
    done_already year "$y" && latest_ok year "$y" || fail "the year's silver is not published since the migration, or its last build failed"
    if [ "${REBUILD:-0}" != 1 ]; then
        c=$(n "SELECT count() FROM $DM.silver_build_log WHERE step = 'txevidence' AND year = $y AND status = 'published'
               AND at - toIntervalSecond(seconds) >= (SELECT max(at) FROM $DM.silver_build_log
                                                      WHERE step = 'year' AND year = $y AND status = 'published')") || exit 255
        [ "$c" = 0 ] || ! latest_ok txevidence "$y" || { echo "$y txevidence: current"; return 0; }
    fi
    window || { log txevidence "$y" skipped 0 0 "outside the build window"; echo "$y txevidence: outside 16:00-06:00 UTC, not started"; return 0; }
    last=$(q "SELECT toString(greatest((SELECT max(toDate(timestamp)) FROM $W.silver), (SELECT max(toDate(time)) FROM $W.wsprdaemon_silver)))")
    [[ $last =~ ^20[0-9]{2}-[0-9]{2}-[0-9]{2}$ ]] || fail "no last silver day: '$last'"
    dropdb "$S"; q "CREATE DATABASE $S"
    sqlf "$here/wspr.transmission_evidence/ddl.sql" --param_db=$S || fail "staging table"
    apart="0 0 0"
    for m in $(seq -w 1 12); do
        from=$y-$m-01; [[ "$from" > "$last" ]] && break
        to=$(q "SELECT toString(toLastDayOfMonth(toDate('$from')))") || fail "month end"; [[ "$to" > "$last" ]] && to=$last
        sqlf "$here/wspr.transmission_evidence/build.sql" --param_db=$S --param_silver_db=$W --param_wd_db=$W \
            --param_link_db=$W --param_day_from="$from" --param_day_to="$to" || fail "build $y-$m"
        bad=$(q "WITH (SELECT groupUniqArray((toString(rx_call), toStartOfHour(timestamp))) FROM $W.silver
                       WHERE receiver_multi_field AND toDate(timestamp) BETWEEN '$from' AND '$to') AS multi
            SELECT arrayStringConcat(arrayFilter(x -> x != '', [
              if(wd_in != wd_dec, concat('WsprDaemon decodes ', toString(wd_dec), ' of ', toString(wd_in)), ''),
              if(ws_in != ws_dec, concat('WSPR decodes ', toString(ws_dec), ' of ', toString(ws_in)), ''),
              if(pairs_dec != pairs_out, concat('receivers ', toString(pairs_out.1), ' of ', toString(pairs_dec.1),
                                                ' (or a receiver on the wrong row, its source or its ambiguity wrong)'), ''),
              if(dup != 0, concat(toString(dup), ' keys twice'), ''),
              if(shape != 0, concat(toString(shape), ' rows with receivers malformed'), '')]), '; ') FROM (SELECT
            (SELECT count() FROM $W.wsprdaemon_silver WHERE toDate(time) BETWEEN '$from' AND '$to'
             AND upper(replaceRegexpOne(rx_sign, '[-_].*\$', '')) NOT IN ('N0CALL', 'NOCALL', 'AB1CDE', 'SWL', 'TEST', 'AUTO',
                 'KIWISDR', 'SDRNXZ', 'SWLNXZ', 'NA00SDR', 'NA001SWL', 'NA001SDR', 'NA02SDR')
             AND NOT has(multi, (toString(rx_sign), toStartOfHour(time)))) AS wd_in,
            (SELECT countIf(side = 'wsprdaemon') FROM $S.transmission_decodes WHERE toDate(time) BETWEEN '$from' AND '$to') AS wd_dec,
            (SELECT count() FROM $W.silver WHERE toDate(timestamp) BETWEEN '$from' AND '$to'
             AND in_reporting_view AND NOT placeholder_receiver AND NOT receiver_multi_field
             AND NOT (frequency_precision = 'MHz' AND band IN (103, 104) AND spot_id NOT IN
                 (SELECT spot_id FROM $W.wsprdaemon_link WHERE link = 'selected' AND toDate(time) BETWEEN '$from' AND '$to'))) AS ws_in,
            (SELECT countIf(side = 'wspr') FROM $S.transmission_decodes WHERE toDate(time) BETWEEN '$from' AND '$to') AS ws_dec,
            (SELECT (count(), sum(cityHash64(time, cycle, tx_call, band, segment, mode, name, src, amb))) FROM
             (SELECT time, cycle, tx_call, band, segment, mode, name, if(uniqExact(side) = 2, 'both', any(side)) AS src,
                     max(ambiguous) = 1 AS amb
              FROM $S.transmission_decodes WHERE toDate(time) BETWEEN '$from' AND '$to'
              GROUP BY time, cycle, tx_call, band, segment, mode, name)) AS pairs_dec,
            (SELECT (count(), sum(cityHash64(time, cycle, tx_call, band, toString(segment), toString(mode), p.1, toString(p.2),
                                             has(amb, p.1)))) FROM
             (SELECT time, cycle, tx_call, band, segment, mode, ambiguous_receivers AS amb,
                     arrayJoin(arrayZip(receivers, receiver_sources)) AS p
              FROM $S.transmission_evidence WHERE toDate(time) BETWEEN '$from' AND '$to')) AS pairs_out,
            (SELECT count() FROM (SELECT time, cycle, tx_call, band, segment, mode FROM $S.transmission_evidence
             WHERE toDate(time) BETWEEN '$from' AND '$to' GROUP BY ALL HAVING count() > 1)) AS dup,
            (SELECT countIf(n_receivers != length(receivers) OR length(receiver_sources) != n_receivers OR n_receivers = 0
             OR receivers != arraySort(arrayDistinct(receivers))
             OR NOT hasAll(receivers, ambiguous_receivers) OR ambiguous_receivers != arraySort(arrayDistinct(ambiguous_receivers)))
             FROM $S.transmission_evidence
             WHERE toDate(time) BETWEEN '$from' AND '$to') AS shape)") \
            || fail "check query $y-$m"
        [ -z "$bad" ] || fail "$y-$m: $bad"
        a=$(q "SELECT concat(toString((SELECT count() FROM $W.wsprdaemon_silver WHERE toDate(time) BETWEEN '$from' AND '$to')
                                      - (SELECT countIf(side = 'wsprdaemon') FROM $S.transmission_decodes WHERE toDate(time) BETWEEN '$from' AND '$to')),
                        ' ', toString((SELECT count() FROM $W.silver WHERE toDate(timestamp) BETWEEN '$from' AND '$to' AND in_reporting_view)
                                      - (SELECT countIf(side = 'wspr') FROM $S.transmission_decodes WHERE toDate(time) BETWEEN '$from' AND '$to')),
                        ' ', toString((SELECT count() FROM $W.silver WHERE toDate(timestamp) BETWEEN '$from' AND '$to' AND in_reporting_view
                                       AND NOT placeholder_receiver AND NOT receiver_multi_field
                                       AND frequency_precision = 'MHz' AND band IN (103, 104) AND spot_id NOT IN
                                       (SELECT spot_id FROM $W.wsprdaemon_link WHERE link = 'selected' AND toDate(time) BETWEEN '$from' AND '$to'))))") \
            || fail "apart count $y-$m"
        read -r a1 a2 a3 <<< "$a"; read -r p1 p2 p3 <<< "$apart"; apart="$((p1 + a1)) $((p2 + a2)) $((p3 + a3))"
    done
    rows=$(n "SELECT count() FROM $S.transmission_evidence") || fail "row count"
    publish transmission_evidence "$S" "$y" || fail "publish"
    dropdb "$S"
    log txevidence "$y" published "$rows" $((SECONDS - t0)) "through $last; rows that are no evidence: WsprDaemon $(cut -d' ' -f1 <<< "$apart"), WSPR reporting view $(cut -d' ' -f2 <<< "$apart") (of them unlinked MHz-precision 80 m and 60 m: $(cut -d' ' -f3 <<< "$apart"))"
    echo "$y txevidence: published ($rows rows, $((SECONDS - t0)) s)"
}
txevidence() {  # the years given, or every year from the first WsprDaemon year
    local rc=0 y last; last=$(q "SELECT toString(greatest((SELECT max(toDate(timestamp)) FROM $W.silver), (SELECT max(toDate(time)) FROM $W.wsprdaemon_silver)))")
    [[ $last =~ ^20[0-9]{2}- ]] || { echo "no last silver day: '$last'" >&2; exit 255; }
    [ $# -gt 0 ] || set -- $(seq "$WD_FIRST_YEAR" "${last:0:4}")
    for y in "$@"; do [[ $y =~ ^20[0-9]{2}$ ]] && [ "$y" -ge "$WD_FIRST_YEAR" ] || { echo "not a WsprDaemon year: $y" >&2; exit 1; }; done
    for y in "$@"; do "$0" _txevidence "$y" || rc=1; done
    return $rc
}

# ── solar ─────────────────────────────────────────────────────────────────────────────────────────────
# Each check is a reconciliation of the spec's: silver holds each version row once, and one row per series
# and minute where an input has one. An input changed during the build (the hourly solar-versions and
# solar-live-update jobs write them) fails it: rerun. The others only gain rows; solar.dscovr can also
# replace a minute (ReplacingMergeTree), so its winning rows are fingerprinted, not only counted.
solar_inputs() { q "SELECT (SELECT count() FROM solar.kp_versions), (SELECT count() FROM solar.kp_noaa_versions),
    (SELECT count() FROM solar.hp30_versions), (SELECT count() FROM solar.sfi_versions), (SELECT count() FROM solar.ssn_versions),
    (SELECT count() FROM solar.goes_xrs_1m_bronze),
    (SELECT (count(), sum(cityHash64(time, source_file, updated_at))) FROM solar.dscovr FINAL),
    (SELECT count() FROM solar.dscovr_m1m_bronze), (SELECT count() FROM solar.dscovr_f1m_bronze)"; }
solar() {
    # locked by the solar target, which the staging database is named from
    exec 9> "/tmp/silver_build_${SO}_solar.lock"
    flock -n 9 || { echo "solar: another build of it is running" >&2; exit 255; }
    local t0=$SECONDS S=silver_build_${SO}_solar before after bad rows c old
    fail() { log solar 0 failed 0 $((SECONDS - t0)) "$1" || true; echo "solar: FAILED: $1" >&2; exit 255; }
    if [ "$W" != wspr ] && [ "$SO" = solar ]; then echo "SILVER_WSPR_DB is a scratch target: set SILVER_SOLAR_DB too" >&2; exit 1; fi
    for x in "$W" "$DM" "$ST"; do
        [ "$SO" != "$x" ] || { echo "SILVER_SOLAR_DB names $x, another silver target: nothing built" >&2; exit 1; }
    done
    q "CREATE DATABASE IF NOT EXISTS $SO"
    # a staging table holding the old table (a publication stopped between its exchange and rename) is
    # the only copy of data that can't be rebuilt: never dropped
    c=$(n "SELECT count() FROM system.columns WHERE database = '$S' AND table = 'silver' AND name = 'kp'") || exit 255
    [ "$c" = 0 ] || fail "$S.silver holds the old table (a stopped publication): rename it to $SO.silver_v1, then rerun"
    dropdb "$S"; q "CREATE DATABASE $S"
    sqlf "$here/solar.silver/ddl.sql" --param_db=$S || fail "staging table"
    before=$(solar_inputs) || fail "input counts"
    sqlf "$here/solar.silver/build.sql" --param_db=$S --param_src=solar || fail "build"
    after=$(solar_inputs) || fail "input counts"
    [ "$before" = "$after" ] || fail "an input changed during the build: rerun"
    # one series of an input: (series list, the input's rows or keys, what silver must hold per series)
    # a series on one side only is a difference too (join_use_nulls: its other side is NULL, never 0,
    # and named, since concat of a NULL is NULL and groupArray would drop it)
    bad=$(q "SELECT arrayStringConcat(groupArray(concat(series, ' ', ifNull(toString(got), 'none'), ' of ', ifNull(toString(want), 'none'))), ', ') FROM (
        SELECT series, got, want FROM (SELECT series, count() AS got FROM $S.silver GROUP BY series) AS g
        FULL JOIN (
            SELECT arrayJoin(['kp', 'ap']) AS series, (SELECT count() FROM solar.kp_versions) AS want
            UNION ALL SELECT 'kp_noaa', (SELECT count() FROM solar.kp_noaa_versions)
            UNION ALL SELECT arrayJoin(['hp30', 'ap30']), (SELECT count() FROM solar.hp30_versions)
            UNION ALL SELECT arrayJoin(['sfi_observed', 'sfi_adjusted']), (SELECT count() FROM solar.sfi_versions)
            UNION ALL SELECT 'ssn', (SELECT count() FROM solar.ssn_versions)
            UNION ALL SELECT arrayJoin(['xrs_long', 'xrs_short']),
                             (SELECT uniqExact(observed_at) FROM solar.goes_xrs_1m_bronze WHERE observed_at IS NOT NULL)
            UNION ALL SELECT arrayJoin(['bt', 'bx_gsm', 'by_gsm', 'bz_gsm']),
                             (SELECT count() FROM solar.dscovr FINAL) + (SELECT uniqExact(observed_at) FROM solar.dscovr_m1m_bronze)
            UNION ALL SELECT arrayJoin(['speed', 'density', 'temperature']),
                             (SELECT count() FROM solar.dscovr FINAL) + (SELECT uniqExact(observed_at) FROM solar.dscovr_f1m_bronze)
        ) AS w USING series WHERE got IS NULL OR want IS NULL OR got != want SETTINGS join_use_nulls = 1)") || fail "reconciliation query"
    [ -z "$bad" ] || fail "rows by series: $bad"
    # each key once, and each versioned key with exactly one latest version
    c=$(n "SELECT count() FROM (SELECT series, observed_at, source, julian, carrington, copy_order FROM $S.silver
           GROUP BY ALL HAVING count() > 1)") || fail "key query"
    [ "$c" = 0 ] || fail "$c keys twice"
    c=$(n "SELECT count() FROM (SELECT series, observed_at, source, julian, carrington FROM $S.silver
           GROUP BY ALL HAVING countIf(is_latest) != 1)") || fail "latest query"
    [ "$c" = 0 ] || fail "$c keys without exactly one latest version"
    rows=$(n "SELECT count() FROM $S.silver") || fail "row count"
    # the old 3-hourly table (it has a kp column) is kept, retired, as solar.silver_v1. ionis-db-init
    # makes an empty silver_v1 from src/46 first: that placeholder is dropped; one holding rows stops this
    old=$(n "SELECT count() FROM system.columns WHERE database = '$SO' AND table = 'silver' AND name = 'kp'") || fail "old table query"
    if [ "$old" != 0 ]; then
        c=$(n "SELECT count() FROM system.tables WHERE database = '$SO' AND name = 'silver_v1'") || fail "old table query"
        if [ "$c" != 0 ]; then
            c=$(n "SELECT count() FROM $SO.silver_v1") || fail "silver_v1 count"
            [ "$c" = 0 ] || fail "$SO.silver is the old table and $SO.silver_v1 holds $c rows: nothing published"
            q "DROP TABLE $SO.silver_v1" || fail "drop the empty silver_v1"
        fi
    fi
    # an existing solar.silver is the old table or the new one, never something else to exchange away
    if [ "$old" = 0 ]; then
        c=$(n "SELECT count() FROM system.tables WHERE database = '$SO' AND name = 'silver'") || fail "target query"
        if [ "$c" != 0 ]; then
            c=$(n "SELECT count() FROM system.columns WHERE database = '$SO' AND table = 'silver'
                   AND name IN ('series', 'observed_at', 'source', 'value', 'copy_order', 'is_latest')") || fail "target query"
            [ "$c" = 6 ] || fail "$SO.silver is neither the old nor the new solar table: nothing published"
        fi
    fi
    sqlf "$here/solar.silver/ddl.sql" --param_db=$SO || fail "production table"   # a fresh install's
    # one exchange, so a reader sees the old table or the new one, never none or an empty one
    q "EXCHANGE TABLES $S.silver AND $SO.silver" || fail "exchange"
    if [ "$old" != 0 ]; then
        q "RENAME TABLE $S.silver TO $SO.silver_v1" || fail "the old table is in $S.silver: rename it to $SO.silver_v1"
    fi
    dropdb "$S"
    log solar 0 published "$rows" $((SECONDS - t0)) "bursts $(q "SELECT countIf(burst AND series = 'sfi_observed') FROM $SO.silver"), xrs_fallback $(q "SELECT countIf(xrs_fallback) FROM $SO.silver")"
    echo "solar: published, $rows rows"
}

status() {
    q "SELECT step, year, argMax(status, at) AS status, argMax(rows, at) AS rows, argMax(seconds, at) AS seconds,
              argMax(note, at) AS note FROM $DM.silver_build_log GROUP BY step, year ORDER BY step, year FORMAT PrettyCompactMonoBlock"
}

[ "${BASH_SOURCE[0]}" = "$0" ] || return 0   # sourced (scripts/silver-checks/year_final_check.sh): the functions only
case "${1:-}" in
    gap) setup; gap ;;
    balloon) setup; balloon ;;
    balloon-check) balloon_check ;;
    balloon-days) setup; balloon_days ;;
    years) setup; years "${2:-4}" ;;
    year) [[ ${2:-} =~ ^20[0-9]{2}$ ]] || { echo "year YYYY" >&2; exit 1; }
        # alone, not as a worker of years or rebuild: the register at this run's cutoff, then the year
        [ "${WORKER:-0}" = 1 ] || { setup; gap; GAP_BUILD=$(gap_build); }
        year "$2"
        [ "${WORKER:-0}" = 1 ] || paths ;;   # years and rebuild run paths once, after all their years
    rebuild) shift; [ $# -gt 0 ] || { echo "rebuild YYYY [YYYY ...] | all" >&2; exit 1; }
        setup
        every=0; if [ "$1" = all ]; then every=1; l=$(last_day); set -- $(seq "${l:0:4}" -1 2008); fi
        for y in "$@"; do [[ $y =~ ^20[0-9]{2}$ ]] || { echo "not a year: $y" >&2; exit 1; }; done
        window || { echo "outside 16:00-06:00 UTC: not started" >&2; exit 1; }
        # the register first: a failure here leaves the live tables as they are
        gap; GAP_BUILD=$(gap_build)   # the register at this run's cutoff, the one build every worker reads
        migrate $every
        t=$(q "SELECT toString(now('UTC'))")
        # a year that fails stops the rest (exit 255); its log row says why
        rc=0; printf '%s\n' "$@" | GAP_BUILD=$GAP_BUILD REBUILD=1 REBUILD_ALL=$every WORKER=1 xargs -P 4 -I{} "$0" year {} || rc=1
        paths   # also after a failed year: the years that did publish need their pairs
        # every year must have been published by this run (the window can close part-way)
        for y in "$@"; do
            c=$(n "SELECT count() FROM $DM.silver_build_log WHERE step = 'year' AND year = $y AND status = 'published' AND at >= '$t'") || exit 255
            [ "$c" != 0 ] || { echo "$y was not rebuilt: rerun rebuild for it ($0 status)" >&2; rc=1; }
        done
        exit $rc ;;
    paths) setup; paths ;;
    registry) setup; registry ;;
    codes) codes "${2:-4}" ;;
    decoder) setup; decoder ;;
    solar) setup; solar ;;
    txevidence) shift; setup; txevidence "$@" ;;
    _txevidence) txevidence_year "$2" ;;
    _decoder) decoder_year "$2" ;;
    _evidence) evidence_year "$2" ;;
    _codes) codes_year "$2" ;;
    status) status ;;
    *) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
