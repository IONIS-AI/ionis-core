-- pskr.capture_bronze: the December 2026 bronze acceptance checks, read-only.
-- Each query returns: table, check, value, expected. expected is what the spec records; an empty
-- expected is a register to read, not a pass/fail. Counts stop at the horizon (run.sh).

-- Checks 1 to 4 are integrity checks over the whole table: they hold whatever is loaded later.
-- The others count values before the horizon (run.sh).

-- 1. Every logged file holds exactly its logged rows (primary and standby).
SELECT 'pskr.capture_bronze', 'files whose rows differ from the log', toString(count()), '0'
FROM (SELECT file_path, row_count FROM pskr.capture_ingest_log FINAL) l
LEFT JOIN (SELECT file_path, count() n FROM pskr.capture_bronze GROUP BY file_path) b USING file_path
WHERE l.row_count != b.n;

-- 1b. Every file's rows_read is recorded. A capture file loads every line, none rejected; a standby
--     file (../) loads some, and rows_read is row_count plus its rejects.
SELECT 'pskr.capture_ingest_log', 'files whose rows_read is missing, or does not add up, or a capture file with rejects',
       toString(countIf(rows_read IS NULL OR rows_read != row_count + arraySum(mapValues(rejects))
                        OR (NOT startsWith(file_path, '../') AND length(mapKeys(rejects)) > 0))), '0'
FROM pskr.capture_ingest_log FINAL;

-- 2. Rows in the table from a file the log doesn't hold.
SELECT 'pskr.capture_bronze', 'rows from an unlogged file', toString(count()), '0'
FROM pskr.capture_bronze WHERE file_path NOT IN (SELECT file_path FROM pskr.capture_ingest_log FINAL);

-- 3. Line numbers run 1..N once in every primary file.
SELECT 'pskr.capture_bronze', 'primary files whose lines are not 1..N once', toString(countIf(n != mx OR n != u OR mn != 1)), '0'
FROM (SELECT file_path, count() n, uniqExact(line_no) u, min(line_no) mn, max(line_no) mx
      FROM pskr.capture_bronze WHERE NOT startsWith(file_path, '../') GROUP BY file_path);

-- 4. Parse errors and raw fallbacks.
SELECT 'pskr.capture_bronze', 'rows with a parse error or raw line (whole table)', toString(countIf(parse_error != '' OR raw_line != '')), '0'
FROM pskr.capture_bronze;

-- 5. Messages delivered more than once (SOURCE-4): excess over distinct sq.
--    Grouped by sq; run.sh lets a large GROUP BY spill to disk, so it is exact in bounded memory.
SELECT 'pskr.capture_bronze', 'messages delivered twice (excess over distinct sq)', toString(sum(n - 1)), '3708'
FROM (SELECT count() n FROM pskr.capture_bronze WHERE sq IS NOT NULL AND rx < {horizon:DateTime} GROUP BY sq);

-- 6. Messages missing an identifier, call, mode, frequency or band.
SELECT 'pskr.capture_bronze', 'messages missing sq, sc, rc, md, f, b or band_adif',
       toString(countIf(sq IS NULL OR sc = '' OR rc = '' OR md = '' OR f IS NULL OR b = '' OR band_adif IS NULL)), '0'
FROM pskr.capture_bronze WHERE event = '' AND rx < {horizon:DateTime};

-- 7. A report time sent as 0 (SOURCE-2).
SELECT 'pskr.capture_bronze', 'report time t = 0', toString(countIf(toUnixTimestamp(t) = 0)), '1'
FROM pskr.capture_bronze WHERE event = '' AND rx < {horizon:DateTime};

-- 8. Locators that aren't Maidenhead pairs (SOURCE-1), sender and receiver.
SELECT 'pskr.capture_bronze', 'sender locators not Maidenhead', toString(countIf(sl != '' AND NOT match(sl, '^(?i)[A-R]{2}[0-9]{2}([A-X]{2}([0-9]{2}([A-X]{2})?)?)?$'))), '226764'
FROM pskr.capture_bronze WHERE event = '' AND rx < {horizon:DateTime};
SELECT 'pskr.capture_bronze', 'receiver locators not Maidenhead', toString(countIf(rl != '' AND NOT match(rl, '^(?i)[A-R]{2}[0-9]{2}([A-X]{2}([0-9]{2}([A-X]{2})?)?)?$'))), '166304'
FROM pskr.capture_bronze WHERE event = '' AND rx < {horizon:DateTime};

-- 8b. Every message has a receive time (whole table): the checks below select by it.
SELECT 'pskr.capture_bronze', 'messages with no receive time (whole table)', toString(count()), '0'
FROM pskr.capture_bronze WHERE event = '' AND rx IS NULL;

-- 9. Event reasons the log contract doesn't name (OURS-6: the legacy bridge_event, on one load).
SELECT 'pskr.capture_ingest_log', 'reject reasons outside the contract', arrayStringConcat(arraySort(groupUniqArrayArray(
         arrayFilter(k -> k NOT IN ('in_capture_already', 'standby_event', 'no_sq'), mapKeys(rejects)))), ','), 'bridge_event'
FROM pskr.capture_ingest_log FINAL;
SELECT 'pskr.capture_ingest_log', 'loads using bridge_event, and its count', arrayStringConcat(groupArray(format('{} {}', file_path, toString(rejects['bridge_event']))), '; '),
       '../capture-m3-bridge/2026/12/10/capture-112022.jsonl.gz 13'
FROM pskr.capture_ingest_log FINAL WHERE mapContains(rejects, 'bridge_event');

-- 10. UTC hours with no message at all, from the first hour to the horizon.
WITH assumeNotNull((SELECT toDateTime(toStartOfHour(assumeNotNull(min(rx)))) FROM pskr.capture_bronze)) AS first
SELECT 'pskr.capture_bronze', 'empty hours', arrayStringConcat(groupArray(toString(h)), ' '), '2026-10-17 17:00:00 2026-10-17 18:00:00 2026-12-17 17:00:00'
FROM (SELECT first + toIntervalHour(number) h FROM numbers(toUInt64(greatest(0, dateDiff('hour', first, toStartOfHour({horizon:DateTime}))))))
WHERE h NOT IN (SELECT DISTINCT toDateTime(toStartOfHour(assumeNotNull(rx))) FROM pskr.capture_bronze WHERE event = '');

-- 11. Receive gaps of a minute or more, with the sq range across each (register: OURS-4, OURS-5,
--     SOURCE-3 and SOURCE-5 together hold every one).
SELECT 'pskr.capture_bronze', 'gaps of 60 s or more: count, with a positive sq range, sum of ranges',
       format('{} {} {}', toString(count()), toString(countIf(width > 0)), toString(sumIf(width, width > 0))), '105 80 7521808'
FROM (SELECT m, lo, hi, smin, smax, lagInFrame(hi) OVER w AS prev_hi, lagInFrame(smax) OVER w AS prev_smax,
             toInt64(smin) - toInt64(prev_smax) - 1 AS width, row_number() OVER w AS r
      FROM (SELECT toStartOfMinute(rx) m, min(rx) lo, max(rx) hi, argMin(sq, rx) smin, argMax(sq, rx) smax
            FROM pskr.capture_bronze WHERE event = '' AND rx < {horizon:DateTime} GROUP BY m)
      WINDOW w AS (ORDER BY m ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW))
WHERE r > 1 AND lo >= prev_hi + INTERVAL 60 SECOND;

-- 11b. The same gaps one by one: last and next receipt UTC, sq range (register).
SELECT 'pskr.capture_bronze', 'gaps of 60 s or more (last receipt, next receipt, sq range)',
       arrayStringConcat(groupArray(format('{} {} {}', formatDateTime(prev_hi, '%m-%d %H:%i:%S'), formatDateTime(lo, '%H:%i:%S'), toString(width))), '; '), ''
FROM (SELECT prev_hi, lo, width FROM (
        SELECT m, lo, hi, smin, smax, lagInFrame(hi) OVER w AS prev_hi, lagInFrame(smax) OVER w AS prev_smax,
               toInt64(smin) - toInt64(prev_smax) - 1 AS width, row_number() OVER w AS r
        FROM (SELECT toStartOfMinute(rx) m, min(rx) lo, max(rx) hi, argMin(sq, rx) smin, argMax(sq, rx) smax
              FROM pskr.capture_bronze WHERE event = '' AND rx < {horizon:DateTime} GROUP BY m)
        WINDOW w AS (ORDER BY m ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW))
      WHERE r > 1 AND lo >= prev_hi + INTERVAL 60 SECOND ORDER BY prev_hi);

-- 12. Freshness: the newest message is under 2 hours old.
SELECT 'pskr.capture_bronze', 'newest message under 2 hours old, and not in the future', toString(max(rx) > now() - INTERVAL 2 HOUR AND max(rx) <= now()), '1'
FROM pskr.capture_bronze WHERE event = '';

-- 10. Placeholder and generic receiver names (SOURCE-5): messages per name, by name. The list is
--     wspr.bronze SOURCE-22's; names with no message don't appear.
SELECT 'pskr.capture_bronze', 'messages under a placeholder receiver name',
       arrayStringConcat(arrayMap(x -> concat(x.1, ' ', toString(x.2)), arraySort(groupArray((rc, n)))), ', '),
       'AUTO 37945, KIWISDR 853, N0CALL 710648, NOCALL 33329, SWL 150661, TEST 3201'
FROM (SELECT rc, count() n FROM pskr.capture_bronze
      WHERE event = '' AND rx < {horizon:DateTime} AND rc IN ('N0CALL', 'NOCALL', 'AB1CDE', 'SWL', 'TEST', 'KIWISDR', 'AUTO', 'SDRNXZ', 'SWLNXZ', 'NA00SDR', 'NA001SWL', 'NA001SDR', 'NA02SDR') GROUP BY rc);
