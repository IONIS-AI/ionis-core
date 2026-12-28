#!/bin/bash
# Run the silver tables' known-answer cases against their build SQL in clickhouse-local, with its
# storage in a temporary directory removed on exit. Exit 0 when every case agrees.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# shellcheck source=ch-local.sh
. "$here/ch-local.sh"
python3 "$here/run_cases.py" sql "$work/cases.sql"
(cd "$work" && TZ=UTC "${CH_LOCAL[@]}" --path "$work/ch" --output_format_json_quote_64bit_integers=0 --queries-file cases.sql < /dev/null) > "$work/answers.json"
python3 "$here/run_cases.py" compare "$work/answers.json" "$@"
