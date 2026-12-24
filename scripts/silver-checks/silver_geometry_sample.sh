#!/bin/bash
# Check 10,000 rows of a built wspr.silver, joined to the wspr.path_geometry in the same database, against
# docs/spec/geometry.py: read-only, from the ClickHouse server.
# Usage: silver_geometry_sample.sh [DATABASE] [FIRST_DAY] [LAST_DAY] (silver_pilot, June 2025).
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
           path_class, p.tx_lat AS tx_lat, p.tx_lon AS tx_lon, p.rx_lat AS rx_lat, p.rx_lon AS rx_lon,
           p.distance_km AS distance_km, p.azimuth AS azimuth, p.vertex_lat AS vertex_lat, p.mid_lat AS mid_lat, p.mid_lon AS mid_lon
    FROM
    (
        SELECT * FROM {db:Identifier}.silver
        WHERE toDate(timestamp, 'UTC') BETWEEN {from:Date} AND {to:Date}
        ORDER BY cityHash64(spot_id) LIMIT 10000
    ) AS s
    LEFT JOIN {db:Identifier}.path_geometry AS p USING (tx_grid, rx_grid)
    SETTINGS join_use_nulls = 1
    FORMAT JSONEachRow" < /dev/null > "$work/sample.json"
python3 "$here/silver_geometry_sample.py" "$work/sample.json"
