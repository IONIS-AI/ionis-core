-- pskr.capture_bronze: the bronze acceptance checks (#78:C14), read-only.
-- Each query returns: table, check, value, expected. expected is what the spec records; an empty
-- expected is a register to read, not a pass/fail. Counts stop at the horizon (run.sh).

-- 1. Every logged file holds exactly its logged rows (primary and standby).
SELECT 'pskr.capture_bronze', 'files whose rows differ from the log', toString(count()), '0'
FROM (SELECT file_path, row_count FROM pskr.capture_ingest_log FINAL) l
LEFT JOIN (SELECT file_path, count() n FROM pskr.capture_bronze GROUP BY file_path) b USING file_path
WHERE l.row_count != b.n;

-- 2. Rows in the table from a file the log doesn't hold.
SELECT 'pskr.capture_bronze', 'rows from an unlogged file', toString(count()), '0'
FROM pskr.capture_bronze WHERE file_path NOT IN (SELECT file_path FROM pskr.capture_ingest_log FINAL);

-- 3. Line numbers run 1..N once in every primary file.
SELECT 'pskr.capture_bronze', 'primary files whose lines are not 1..N once', toString(countIf(n != mx OR n != u OR mn != 1)), '0'
FROM (SELECT file_path, count() n, uniqExact(line_no) u, min(line_no) mn, max(line_no) mx
      FROM pskr.capture_bronze WHERE NOT startsWith(file_path, '../') GROUP BY file_path);

-- 4. Parse errors and raw fallbacks.
SELECT 'pskr.capture_bronze', 'rows with a parse error or raw line', toString(countIf(parse_error != '' OR raw_line != '')), '0'
FROM pskr.capture_bronze;

-- 5. Messages delivered more than once (SOURCE-4): excess over distinct sq.
--    Counted per block of 10 million sq, which is exact (a repeat shares its sq) and fits in memory.
SELECT 'pskr.capture_bronze', 'messages delivered twice (excess over distinct sq)', toString(sum(n - u)), '3708'
FROM (SELECT intDiv(assumeNotNull(sq), 10000000) blk, count() n, uniqExact(sq) u
      FROM pskr.capture_bronze WHERE sq IS NOT NULL AND rx < {horizon:DateTime} GROUP BY blk);

-- 6. Messages missing an identifier, call, mode, frequency or band.
SELECT 'pskr.capture_bronze', 'messages missing sq, sc, rc, md, f, b or band_adif',
       toString(countIf(sq IS NULL OR sc = '' OR rc = '' OR md = '' OR f IS NULL OR b = '' OR band_adif IS NULL)), '0'
FROM pskr.capture_bronze WHERE event = '';

-- 7. A report time sent as 0 (SOURCE-2).
SELECT 'pskr.capture_bronze', 'report time t = 0', toString(countIf(toUnixTimestamp(t) = 0)), '1'
FROM pskr.capture_bronze WHERE event = '' AND rx < {horizon:DateTime};

-- 8. Locators that aren't Maidenhead pairs (SOURCE-1), sender and receiver.
SELECT 'pskr.capture_bronze', 'sender locators not Maidenhead', toString(countIf(sl != '' AND NOT match(sl, '^(?i)[A-R]{2}([0-9]{2}([A-X]{2}([0-9]{2}([A-X]{2})?)?)?)?$'))), '226764'
FROM pskr.capture_bronze WHERE event = '' AND rx < {horizon:DateTime};
SELECT 'pskr.capture_bronze', 'receiver locators not Maidenhead', toString(countIf(rl != '' AND NOT match(rl, '^(?i)[A-R]{2}([0-9]{2}([A-X]{2}([0-9]{2}([A-X]{2})?)?)?)?$'))), '166304'
FROM pskr.capture_bronze WHERE event = '' AND rx < {horizon:DateTime};

-- 9. Event reasons the log contract doesn't name (OURS-6: the legacy bridge_event).
SELECT 'pskr.capture_ingest_log', 'reject reasons outside the contract', arrayStringConcat(arraySort(groupUniqArrayArray(
         arrayFilter(k -> k NOT IN ('in_capture_already', 'standby_event', 'no_sq'), mapKeys(rejects)))), ','), 'bridge_event'
FROM pskr.capture_ingest_log FINAL;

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
      FROM (SELECT toStartOfMinute(rx) m, min(rx) lo, max(rx) hi, min(sq) smin, max(sq) smax
            FROM pskr.capture_bronze WHERE event = '' AND rx < {horizon:DateTime} GROUP BY m)
      WINDOW w AS (ORDER BY m ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW))
WHERE r > 1 AND dateDiff('millisecond', prev_hi, lo) >= 60000;

-- 11b. The same gaps one by one: last and next receipt UTC, sq range (register).
SELECT 'pskr.capture_bronze', 'gaps of 60 s or more (last receipt, next receipt, sq range)',
       arrayStringConcat(groupArray(format('{} {} {}', formatDateTime(prev_hi, '%m-%d %H:%i:%S'), formatDateTime(lo, '%H:%i:%S'), toString(width))), '; '), ''
FROM (SELECT prev_hi, lo, width FROM (
        SELECT m, lo, hi, smin, smax, lagInFrame(hi) OVER w AS prev_hi, lagInFrame(smax) OVER w AS prev_smax,
               toInt64(smin) - toInt64(prev_smax) - 1 AS width, row_number() OVER w AS r
        FROM (SELECT toStartOfMinute(rx) m, min(rx) lo, max(rx) hi, min(sq) smin, max(sq) smax
              FROM pskr.capture_bronze WHERE event = '' AND rx < {horizon:DateTime} GROUP BY m)
        WINDOW w AS (ORDER BY m ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW))
      WHERE r > 1 AND dateDiff('millisecond', prev_hi, lo) >= 60000 ORDER BY prev_hi);

-- 12. Freshness: the newest message is under 2 hours old.
SELECT 'pskr.capture_bronze', 'newest message under 2 hours old', toString(max(rx) > now() - INTERVAL 2 HOUR), '1'
FROM pskr.capture_bronze WHERE event = '';
