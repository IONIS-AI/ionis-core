#!/bin/bash
# No script reads the old 3-hourly solar table's columns through solar.silver, which is now one row per
# observation (D9): a file that names solar.silver (not solar.silver_v1) and any of the old columns
# fails. The old table is solar.silver_v1. Exit 0 when no file does.
#
#   old_solar_columns.sh [ROOT]    ROOT defaults to the repository (a planted tree, to test the check)
#
# Not checked: scripts/silver/, the silver builds and the runner that publishes solar.silver; and, by
# name, src/46-solar_silver.sql (solar.silver_v1's own DDL) and scripts/populate_solar_silver.sh (the old
# table's writer, retired: it refuses to run), and this file.
set -euo pipefail
root=${1:-$(cd "$(dirname "$0")/../.." && pwd)}
old='\b(kp|ap|sfi_observed|sfi_adjusted|ssn|xray_short_max|xray_long_max)\b'
bad=0
while IFS= read -r -d '' f; do
    rel=${f#"$root"/}
    case $rel in
        scripts/silver/*|src/46-solar_silver.sql|scripts/populate_solar_silver.sh|scripts/silver-checks/old_solar_columns.sh) continue ;;
    esac
    if grep -qP 'solar\.silver(?![_a-z0-9])' "$f" && grep -qP "$old" "$f"; then
        echo "$rel: reads solar.silver and names an old column (the old table is solar.silver_v1)"; bad=1
    fi
done < <(find "$root/scripts" "$root/src" -type f \( -name '*.sh' -o -name '*.py' -o -name '*.sql' \) -print0)
[ "$bad" = 0 ] && echo "old solar.silver columns: none read" || echo "old solar.silver columns: FAIL"
exit "$bad"
