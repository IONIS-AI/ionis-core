#!/bin/bash
# No script reads the old 3-hourly solar table's columns through solar.silver, which is now one row per
# observation (D9): a file that names solar.silver (not solar.silver_v1) and any of the old columns as a
# bare word fails. A quoted name ('kp') is the new table's series, so it passes. The old table is
# solar.silver_v1. Exit 0 when no file does, 1 when one does, 2 when the matcher can't run.
#
#   old_solar_columns.sh [ROOT]      ROOT defaults to the repository
#   old_solar_columns.sh --self-test a planted old-column reader fails and a series reader passes
#
# Not checked: scripts/silver/, the silver builds and the runner that publishes solar.silver; and, by
# name, src/46-solar_silver.sql (solar.silver_v1's own DDL), scripts/populate_solar_silver.sh (the old
# table's writer, retired: it refuses to run) and this file.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
table='solar\.silver([^_a-zA-Z0-9]|$)'
old="(^|[^'_a-zA-Z0-9])(kp|ap|sfi_observed|sfi_adjusted|ssn|xray_short_max|xray_long_max)([^'_a-zA-Z0-9]|$)"
has() {  # pattern, file: 0 found, 1 not; a matcher error stops the check
    local rc=0; grep -qE "$1" "$2" || rc=$?
    [ "$rc" -le 1 ] || { echo "grep failed on $2" >&2; exit 2; }
    return "$rc"
}
if [ "${1:-}" = --self-test ]; then
    t=$(mktemp -d); trap 'rm -rf "$t"' EXIT; mkdir -p "$t/scripts" "$t/src"
    printf 'LEFT JOIN solar.silver sol ON 1\nSELECT sol.kp, sol.sfi_observed\n' > "$t/scripts/old_reader.sh"
    rc=0; bash "$0" "$t" >/dev/null || rc=$?
    [ "$rc" = 1 ] || { echo "self-test: an old-column reader was not caught (exit $rc)"; exit 1; }
    rm "$t/scripts/old_reader.sh"
    printf "SELECT value FROM solar.silver WHERE series = 'kp'\n" > "$t/scripts/new_reader.sh"
    printf 'SELECT kp, sfi_observed FROM solar.silver_v1\n' > "$t/scripts/v1_reader.sh"
    rc=0; bash "$0" "$t" >/dev/null || rc=$?
    [ "$rc" = 0 ] || { echo "self-test: a series reader was refused (exit $rc)"; exit 1; }
    echo "old solar.silver columns self-test: PASS"; exit 0
fi
root=${1:-$(cd "$here/../.." && pwd)}
bad=0
while IFS= read -r -d '' f; do
    rel=${f#"$root"/}
    case $rel in
        scripts/silver/*|src/46-solar_silver.sql|scripts/populate_solar_silver.sh|scripts/silver-checks/old_solar_columns.sh) continue ;;
    esac
    if has "$table" "$f" && has "$old" "$f"; then
        echo "$rel: reads solar.silver and names an old column (the old table is solar.silver_v1)"; bad=1
    fi
done < <(find "$root/scripts" "$root/src" -type f \( -name '*.sh' -o -name '*.py' -o -name '*.sql' \) -print0)
[ "$bad" = 0 ] && echo "old solar.silver columns: none read" || echo "old solar.silver columns: FAIL"
exit "$bad"
