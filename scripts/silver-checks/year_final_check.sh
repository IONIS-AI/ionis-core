#!/bin/bash
# Check when build_production.sh treats a published year as final, with its own functions, against a
# build log in clickhouse-local (no server, no network). A year is final only when published after
# its last day plus the settling window: 2026 is not final on 2027-01-01, whenever it was published.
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
     rows UInt64, seconds UInt32, note String, at DateTime('UTC')) ENGINE = MergeTree ORDER BY (step, year, at)"
q "INSERT INTO dm.silver_build_log VALUES
     ('year', 2026, 'published', 1, 1, '', '2026-12-24 20:00:00'),
     ('year', 2025, 'published', 1, 1, '', '2025-12-31 23:00:00'),
     ('year', 2024, 'published', 1, 1, '', '2025-12-01 20:00:00'),
     ('year', 2023, 'published', 1, 0, '', '2024-03-31 00:00:00'),
     ('year', 2021, 'published', 1, 1, '', '2022-03-31 23:59:59'),
     ('year', 2020, 'published', 1, 3600, '', '2021-04-01 00:30:00'),
     ('year', 2022, 'failed', 0, 1, '', '2025-12-01 20:00:00')"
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
# an empty date stops the check, never reads as "final from 1970"
( done_already year 2026 "" ) 2>/dev/null && { echo "an empty date was accepted"; bad=1; }
# a structure change after a final publication makes the year unfinished again
q "INSERT INTO dm.silver_build_log VALUES ('migrate', 0, 'published', 0, 0, '', '2026-01-01 00:00:00')"
expect 2024 no
[ $bad = 0 ] && echo "year finality: PASS" || { echo "year finality: FAIL"; exit 1; }
