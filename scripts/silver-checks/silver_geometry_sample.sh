#!/bin/bash
# Check 10,000 rows of a built wspr.silver against docs/spec/geometry.py: read-only, from the ClickHouse
# server. Usage: silver_geometry_sample.sh [DATABASE] [FIRST_DAY] [LAST_DAY] (silver_pilot, June 2025).
# The sample is fixed by a hash of spot_id, so a rerun checks the same rows.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
db=${1:-silver_pilot} from=${2:-2025-06-01} to=${3:-2025-06-30}
[[ $db =~ ^[A-Za-z_][A-Za-z0-9_]*$ && $from =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ && $to =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] \
    || { echo "usage: $0 [DATABASE] [FIRST_DAY] [LAST_DAY]" >&2; exit 2; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
clickhouse-client --output_format_json_quote_64bit_integers=0 --output_format_json_quote_denormals=1 \
    --param_db="$db" --param_from="$from" --param_to="$to" -q "
    SELECT spot_id, toString(tx_grid) AS tx_grid, toString(rx_grid) AS rx_grid, toString(timestamp) AS timestamp, band,
           tx_lat, tx_lon, rx_lat, rx_lon, distance_km, azimuth, vertex_lat, mid_lat, mid_lon, mid_solar_hour,
           tx_solar_elevation, rx_solar_elevation, mid_solar_elevation, high_latitude, path_class
    FROM {db:Identifier}.silver
    WHERE toDate(timestamp, 'UTC') BETWEEN {from:Date} AND {to:Date}
    ORDER BY cityHash64(spot_id) LIMIT 10000
    FORMAT JSONEachRow" < /dev/null > "$work/sample.json"
python3 "$here/silver_geometry_sample.py" "$work/sample.json"
