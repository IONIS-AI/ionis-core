#!/usr/bin/env bash
# verify_pskr_capture_ingest.sh -- does pskr.capture_bronze hold every line pskr-capture wrote?
#
# WHAT THIS CAN PROVE, AND WHAT IT CANNOT. PSK Reporter publishes no archive: once a
# message has passed, nothing upstream can be re-read. So:
#
#   1. BALANCE -- proven: every line of every capture file is a row (CAPTURE == BRONZE).
#      Per file, the line count is read with zcat|awk (not the ingester), and the table's
#      count(), sum(line_no) and XOR of line_no must equal those of 1..n -- so a lost line
#      cannot hide behind an extra one, and an equal-count swap is caught. XOR, not a sum
#      of squares: an hour is ~1.3M lines, its sum of squares ~1e18, past what awk's
#      doubles hold exactly; count, sum (~1e12) and XOR all stay exact. Fails on any
#      difference.
#   2. COVERAGE -- measured, reported, not failed: hours with no capture file, crashed
#      hours (.partial), connection events, messages dropped by a full buffer, and the
#      sequence-number (sq) gaps. An sq gap is NOT a measure of our loss: PSK Reporter
#      assigns sq to more than it publishes on MQTT. Measured 2026-09-26 with a second,
#      independent client over the same 90 s: 606 of 43,718 numbers (1.39%) reached
#      neither client, and the capture missed 0 that the other client received. So sq
#      gaps are an UPPER BOUND on capture loss, reported as such.
#   3. COMPLETENESS against the live feed -- NOT provable after the fact, and not claimed.
#
# Files still being written (.partial touched within STALE minutes) are skipped, the
# same rule pskr-capture-ingest uses.
#
# PENDING, NOT FAILED. The capture closes a file every hour and the ingest timer runs
# hourly, so for most of every hour one finished file is waiting for the next run. Before
# this rule the audit failed during that wait, and an audit that usually fails is an audit
# nobody reads. A closed file missing from the table is now PENDING if it closed less than
# PENDING minutes ago (default 70: one timer period plus margin). Older than that it still
# FAILS, so a stuck ingest cannot hide behind the rule.
#
# STANDBY FILES. A standby capture's files (another machine, around planned work on the capture
# host) are loaded with pskr-capture-ingest -standby from a folder beside the capture root, so
# their file_path starts "../". Only the messages the table lacked are loaded from them, so they
# cannot balance line for line. Section 1 leaves them out; section 1b checks each against its
# load-log row instead: rows in the table == row_count, and rows_read == row_count + rejects.
#
# Usage: CH_HOST=<clickhouse-host> SRC=<capture-root> TABLE=pskr.capture_bronze LOG_TABLE=pskr.capture_ingest_log scripts/verify_pskr_capture_ingest.sh
# Exit 0 if section 1 balances and section 1b reconciles, 1 otherwise.
set -uo pipefail
[ -r /usr/bin/ionis-env ] && . /usr/bin/ionis-env
# The site's paths (IONIS_CH_HOST, IONIS_PSKR_DATA_DIR), as the ionis-apps services read them.
[ -r /etc/ionis-apps/paths.conf ] && . /etc/ionis-apps/paths.conf
CH_HOST="${CH_HOST:-${IONIS_CH_HOST:-localhost}}"; CH_HOST="${CH_HOST%%:*}"
if [ -z "${SRC:-}" ]; then
  [ -n "${IONIS_PSKR_DATA_DIR:-}" ] || { echo "set SRC (or IONIS_PSKR_DATA_DIR in paths.conf)"; exit 2; }
  SRC="$IONIS_PSKR_DATA_DIR/capture"
fi
TABLE="${TABLE:-pskr.capture_bronze}"
# A table other than the default must name its own load log: the default one describes the
# production table, and section 1b would compare against it.
if [ "$TABLE" != pskr.capture_bronze ] && [ -z "${LOG_TABLE:-}" ]; then
  echo "TABLE=$TABLE needs LOG_TABLE=<its load log>"; exit 2
fi
LOG_TABLE="${LOG_TABLE:-pskr.capture_ingest_log}"
# Both names are written into SQL, so each must be a plain db.table.
for t in "$TABLE" "$LOG_TABLE"; do
  [[ "$t" =~ ^[a-z_][a-z0-9_]*\.[a-z_][a-z0-9_]*$ ]] || { echo "$t is not db.table (lower-case letters, digits, _)"; exit 2; }
done
STALE="${STALE:-120}"
PENDING="${PENDING:-70}"
ch() { clickhouse-client --host "$CH_HOST" -q "$1" 2>/dev/null; }
[ -d "$SRC" ] || { echo "no capture root at $SRC"; exit 2; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

# Files the ingester would have loaded: completed hours, and .partial untouched for STALE minutes.
{ find "$SRC" -type f -name 'capture-*.jsonl.gz'; find "$SRC" -type f -name 'capture-*.jsonl.gz.partial' -mmin +"$STALE"; } | sort > "$tmp/files"
active=$(find "$SRC" -type f -name 'capture-*.jsonl.gz.partial' -mmin -"$STALE" | wc -l)
# Closed within PENDING minutes: allowed to be absent from the table (see PENDING above).
find "$SRC" -type f -name 'capture-*.jsonl.gz' -mmin -"$PENDING" | sed "s|^$SRC/||" | sort > "$tmp/pending"
while read -r f; do
  n=$(zcat "$f" 2>/dev/null | awk 'END{print NR}')
  printf '%s\t%s\n' "${f#$SRC/}" "$n"
done < "$tmp/files" | sort > "$tmp/file.n"
ch "SELECT file_path, count(), sum(line_no), groupBitXor(line_no) FROM $TABLE WHERE NOT startsWith(file_path, '../') GROUP BY file_path FORMAT TSV" | sort > "$tmp/table.agg"

rc=0
echo "== 1. BALANCE: capture files vs $TABLE (proven)"
gawk -F'\t' 'function x1n(k) { r = k % 4; return r == 0 ? k : r == 1 ? 1 : r == 2 ? k + 1 : 0 }
FILENAME==ARGV[1] {pend[$1]=1; next} FILENAME==ARGV[2] {n[$1]=$2; next} {t[$1]=$2" "$3" "$4} END {
  files=0; lines=0; bad=0; pending=0
  for (f in n) { files++; lines+=n[f]; k=n[f]; want=sprintf("%d %d %d", k, k*(k+1)/2, x1n(k))
    if (!(f in t) && (f in pend)) { pending++; print "  PENDING: " f " (" k " lines; closed under '"$PENDING"' min ago, the next hourly ingest loads it)"; continue }
    if (!(f in t)) { bad++; if (bad<=10) print "  NOT IN TABLE: " f " (" k " lines; closed over '"$PENDING"' min ago)"; continue }
    if (t[f] != want) { bad++; if (bad<=10) print "  MISMATCH: " f "  file 1.." k " wants " want "  table count,sum,xor = " t[f] }
  }
  for (f in t) if (!(f in n)) { bad++; if (bad<=10) print "  IN TABLE, NOT ON DISK: " f }
  printf "  files %d · lines %d · pending %d · files that do not balance %d\n", files, lines, pending, bad
  exit (bad > 0)
}' "$tmp/pending" "$tmp/file.n" "$tmp/table.agg" || rc=1
echo "  still being written (skipped): $active"

echo
echo "== 1b. STANDBY files (file_path ../...): table vs load log"
# Every standby path in the table or the load log; each must have one load-log row whose
# row_count is the table's count for it, and whose rows_read is row_count plus its rejects.
# The loader writes a file's rows, then its record: an audit between the two would see rows with
# no record, for the seconds between. So a failure is checked once more two minutes later, and
# only that answer counts. A wait, not the loader's lock: it works from any machine.
standby_check() {
ch "SELECT p, ifNull(t.n, 0), ifNull(toString(l.rows_read), 'NULL'), l.row_count, ifNull(l.rej, 0), ifNull(l.has, 0) FROM
      (SELECT DISTINCT file_path AS p FROM $TABLE WHERE startsWith(file_path, '../')
       UNION DISTINCT SELECT file_path FROM $LOG_TABLE WHERE startsWith(file_path, '../')) AS a
    LEFT JOIN (SELECT file_path, count() AS n FROM $TABLE WHERE startsWith(file_path, '../') GROUP BY file_path) AS t ON t.file_path = a.p
    LEFT JOIN (SELECT file_path, any(rows_read) AS rows_read, any(row_count) AS row_count,
                      any(arraySum(mapValues(rejects))) AS rej, count() AS has
               FROM $LOG_TABLE FINAL WHERE startsWith(file_path, '../') GROUP BY file_path) AS l ON l.file_path = a.p
    ORDER BY p FORMAT TSV" > "$tmp/standby" || { echo "  could not read $TABLE / $LOG_TABLE"; return 1; }
gawk -F'\t' '{ f++; rows += $2
  if ($6 != 1)              { bad++; print "  NO SINGLE LOAD RECORD: " $1 " (" $6 " records, " $2 " rows in the table)"; next }
  if ($2 != $4)             { bad++; print "  MISMATCH: " $1 "  table " $2 " rows, load log row_count " $4; next }
  if ($3 == "NULL")         { bad++; print "  NOT MEASURED: " $1 "  the load log has no rows_read"; next }
  if ($3 != $4 + $5)        { bad++; print "  DOES NOT BALANCE: " $1 "  rows_read " $3 " != loaded " $4 " + rejected " $5 }
} END { printf "  standby files %d · rows loaded from them %d · files that do not reconcile %d\n", f, rows, bad; exit (bad > 0) }' "$tmp/standby"
}
standby_rc=0
if ! standby_check > "$tmp/standby.out"; then
  sleep "${RECHECK:-120}"
  echo "  (checked again after ${RECHECK:-120} s)"
  standby_check || standby_rc=1
else
  cat "$tmp/standby.out"
fi

echo
echo "== 2. COVERAGE: measured loss (reported, not failed)"
echo "  crashed hours (.partial loaded):"
grep -c '\.partial' "$tmp/file.n" | sed 's/^/    count: /'
grep '\.partial' "$tmp/file.n" | sed 's/^/    /' | head -10
echo "  gaps between capture files (next file starts > 65 min after the previous):"
sed -n 's#.*\([0-9]\{4\}\)/\([0-9]\{2\}\)/\([0-9]\{2\}\)/capture-\([0-9]\{2\}\)\([0-9]\{2\}\)\([0-9]\{2\}\).*#\1-\2-\3 \4:\5:\6#p' "$tmp/files" | sort | \
  while read -r d t; do date -ud "$d $t" +%s; done | awk 'NR>1 && $1-p > 3900 {g++; printf "    %s -> %s (%d min)\n", strftime("%F %T",p,1), strftime("%F %T",$1,1), ($1-p)/60} {p=$1} END {printf "    gaps: %d\n", g+0}'
echo "  events in the capture:"
ch "SELECT event, count(), min(rx), max(rx), sum(ifNull(event_count, 0)) FROM $TABLE WHERE event != '' GROUP BY event ORDER BY event FORMAT TSV" | awk -F'\t' '{printf "    %-18s %6d   first %s   last %s   dropped-count %s\n", $1, $2, $3, $4, $5}'
echo "  sequence numbers (sq) not received by the capture itself -- an UPPER BOUND on its loss, not a measure of it:"
echo "    (standby rows left out: they are what a standby recovered, not what the capture received)"
echo "    (PSK Reporter numbers more than it publishes; a parallel client on 2026-09-26 missed the same numbers)"
ch "SELECT toDate(rx) d, count() got, uniqExact(sq) distinct_sq, max(sq) - min(sq) + 1 span, span - distinct_sq missing, round(100 * distinct_sq / span, 2) pct FROM $TABLE WHERE sq IS NOT NULL AND NOT startsWith(file_path, '../') GROUP BY d ORDER BY d FORMAT TSV" | awk -F'\t' '{printf "    %s  received %d  sq span %d  not received %d  (%.2f%% of the span received)\n", $1, $2, $4, $5, $6}'
echo "  messages recovered from standby captures: $(ch "SELECT count() FROM $TABLE WHERE startsWith(file_path, '../')")"
echo "  unreadable lines kept (parse_error): $(ch "SELECT countIf(parse_error != '') FROM $TABLE")"

echo
echo "== 3. COMPLETENESS against the live feed: NOT PROVABLE after the fact."
echo "  PSK Reporter keeps no archive. Section 1 proves bronze holds every line captured;"
echo "  section 2 measures what is known to be missing. Neither proves nothing else was lost."
echo
[ "$rc" -eq 0 ] && echo "every capture line is a row: capture == bronze (files still pending load are listed above)" || echo "CAPTURE AND BRONZE DIFFER (see section 1)"
[ "$standby_rc" -eq 0 ] || echo "STANDBY FILES DO NOT RECONCILE WITH THE LOAD LOG (see section 1b)"
[ "$rc" -eq 0 ] && [ "$standby_rc" -eq 0 ]
