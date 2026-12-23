#!/bin/bash
# Check src/56-geometry_functions.sql in clickhouse-local (no server, no network) against
# docs/spec/tests/geometry.cases.yaml and docs/spec/geometry.py. Exit 0 when every answer agrees.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# shellcheck source=ch-local.sh
. "$here/ch-local.sh"
python3 "$here/geometry_check.py" sql "$work/check.sql"
(cd "$work" && TZ=UTC "${CH_LOCAL[@]}" --path "$work/ch" --output_format_json_quote_64bit_integers=0 --output_format_json_quote_denormals=1 --queries-file check.sql < /dev/null) > "$work/answers.json"
python3 "$here/geometry_check.py" compare "$work/answers.json"
