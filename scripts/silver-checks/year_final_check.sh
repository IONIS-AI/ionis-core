#!/bin/bash
# Check when build_production.sh treats a published year as final, with its own functions, against a
# build log in clickhouse-local (no server, no network). A year is final only when published after
# its last day plus the settling window: 2026 is not final on 2027-01-01, whenever it was published;
# when its latest build is that publication (a later failure reopens it); and when the inputs its register
# build measured are still the current register build's, day by day (a changed day of any age reopens it).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# shellcheck source=ch-local.sh
. "$here/ch-local.sh"
# shellcheck source=../silver/build_production.sh
. "$here/../silver/build_production.sh"
q() { (cd "$work" && TZ=UTC "${CH_LOCAL[@]}" --path "$work/ch" -q "$1" < /dev/null); }
DM=dm
q "CREATE DATABASE dm"
q "CREATE TABLE dm.silver_build_log (step LowCardinality(String), year UInt16, status Enum8('published' = 1, 'failed' = 2, 'skipped' = 3),
     rows UInt64, seconds UInt32, note String, gap_build UInt32 DEFAULT 0, at DateTime('UTC')) ENGINE = MergeTree ORDER BY (step, year, at)"
q "INSERT INTO dm.silver_build_log (step, year, status, rows, seconds, note, at) VALUES
     ('year', 2026, 'published', 1, 1, '', '2026-12-24 20:00:00'),
     ('year', 2025, 'published', 1, 1, '', '2025-12-31 23:00:00'),
     ('year', 2024, 'published', 1, 1, '', '2025-12-01 20:00:00'),
     ('year', 2023, 'published', 1, 0, '', '2024-03-31 00:00:00'),
     ('year', 2021, 'published', 1, 1, '', '2022-03-31 23:59:59'),
     ('year', 2020, 'published', 1, 3600, '', '2021-04-01 00:30:00'),
     ('year', 2022, 'failed', 0, 1, '', '2025-12-01 20:00:00'),
     ('year', 2019, 'published', 1, 1, '', '2020-06-01 00:00:00'),
     ('year', 2019, 'failed', 0, 1, '', '2021-06-01 00:00:00'),
     ('year', 2018, 'published', 1, 1, '', '2019-06-01 00:00:00'),
     ('year', 2018, 'skipped', 0, 0, '', '2021-06-01 00:00:00')"
bad=0
expect() {  # year, final (yes or no)
    local got=no ff; ff=$(final_from "$1"); done_already year "$1" "$ff" && got=yes
    [ "$got" = "$2" ] || { echo "$1: final $got, expected $2"; bad=1; }
}
[ "$(final_from 2026)" = 2027-04-01 ] || { echo "final_from 2026 = $(final_from 2026), expected 2027-04-01"; bad=1; }
[ "$(final_from 2023)" = 2024-03-31 ] || { echo "final_from 2023 = $(final_from 2023), expected 2024-03-31"; bad=1; }
expect 2026 no    # published in its own year: still settling, so rebuilt on 2027-01-01
expect 2025 no    # published on its last day
expect 2024 yes   # published after 2025-04-01
expect 2023 yes   # published the moment it became final (2024 is a leap year: 2024-03-31)
expect 2022 no    # only a failure
expect 2021 no    # a second before
expect 2020 no    # finished after its final date, but started before it
expect 2019 no    # final, then a rebuild failed: its latest build is no publication
expect 2018 yes   # final, then a run outside the window skipped it: a skip ran nothing
# an empty date stops the check, never reads as "final from 1970"
( done_already year 2026 "" ) 2>/dev/null && { echo "an empty date was accepted"; bad=1; }
# a structure change after a final publication makes the year unfinished again
q "INSERT INTO dm.silver_build_log (step, year, status, rows, seconds, note, at) VALUES ('migrate', 0, 'published', 0, 0, '', '2026-01-01 00:00:00')"
expect 2024 no
# The register evidence (published after the structure change above): 2017 is final by date, built from register build 1; build 2 measured the same
# days, build 3 one day of it changed, build 4 lacks a day; a publication with no build recorded isn't final
q "CREATE TABLE dm.gap_register_days (build_id UInt32, feed Enum8('wspr' = 1, 'wsprdaemon_spots' = 2, 'wsprdaemon_noise' = 3),
     day Date, rows UInt64, content UInt64, load String) ENGINE = MergeTree ORDER BY (build_id, feed, day)"
q "INSERT INTO dm.gap_register_days SELECT b, f, toDate('2017-01-01') + number, 10, number, '' FROM numbers(365)
     ARRAY JOIN [1, 2, 3, 4] AS b ARRAY JOIN ['wspr', 'wsprdaemon_spots', 'wsprdaemon_noise'] AS f
     WHERE NOT (b = 4 AND number = 100 AND f = 'wspr')"
q "ALTER TABLE dm.gap_register_days UPDATE rows = 11 WHERE build_id = 3 AND day = '2017-07-01' AND feed = 'wsprdaemon_noise'"
q "INSERT INTO dm.silver_build_log (step, year, status, rows, seconds, note, gap_build, at) VALUES
     ('year', 2017, 'published', 1, 1, 'days 2017-01-01..2017-12-31, balloon list 1, gap register build 1', 1, '2026-06-01 00:00:00'),
     ('year', 2016, 'published', 1, 1, 'days 2016-01-01..2016-12-31, balloon list 1', 0, '2026-06-01 00:00:00'),
     ('year', 2015, 'published', 1, 1, 'days 2015-01-01..2015-11-30, balloon list 1, gap register build 1', 1, '2026-06-01 00:00:00')"
fin() {  # year, register build, final (yes or no)
    local got=no; year_final "$1" "$2" > /dev/null && got=yes
    [ "$got" = "$3" ] || { echo "$1 against register build $2: final $got, expected $3"; bad=1; }
}
fin 2017 1 yes; fin 2017 2 yes   # the same evidence
fin 2017 3 no                    # one day's rows changed
fin 2017 4 no                    # a day the newer build lacks
fin 2016 2 no                    # no register build recorded
fin 2015 1 no                    # settled, but built only through 2015-11-30 (bronze stopped short)
[ $bad = 0 ] && echo "year finality: PASS" || { echo "year finality: FAIL"; exit 1; }
