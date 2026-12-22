-- wspr.wsprdaemon_raw: the December 2026 bronze acceptance checks, read-only. Format: see run.sh.
-- Every count is over whole days fetched before the horizon (run.sh).

-- 1. Each logged file holds exactly its logged rows, none rejected; and the table holds no other.
SELECT 'wspr.wsprdaemon_raw', 'files whose rows differ from the log, or from the file footer (rows_read), or with rejects (whole table)', toString(count()), '0'
FROM (SELECT file_path, row_count, rows_read, rejects FROM wspr.wsprdaemon_ingest_log FINAL WHERE startsWith(file_path, 'spots')) l
LEFT JOIN (SELECT file_path, count() n FROM wspr.wsprdaemon_raw GROUP BY file_path) b USING file_path
WHERE l.row_count != b.n OR l.rows_read IS NULL OR l.rows_read != l.row_count OR length(mapKeys(l.rejects)) > 0;
SELECT 'wspr.wsprdaemon_raw', 'table rows minus logged rows (whole table)', toString((SELECT count() FROM wspr.wsprdaemon_raw)
       - (SELECT sum(row_count) FROM wspr.wsprdaemon_ingest_log FINAL WHERE startsWith(file_path, 'spots'))), '0';

-- 2. Rows on the file's own day, a whole minute.
SELECT 'wspr.wsprdaemon_raw', 'rows off their file day (fetched_day, the file name), or not on a whole minute (whole table)', toString(countIf(toDate(time) != fetched_day
         OR fetched_day != toDate(substring(splitByChar('/', file_path)[-1], 1, 10)) OR toSecond(time) != 0)), '0'
FROM wspr.wsprdaemon_raw;

-- 3. Empty UTC hours from the first day to the last fetched day before the horizon (SOURCE-15).
WITH toDateTime('2020-03-29 00:00:00') AS first,
     assumeNotNull((SELECT toDateTime(max(toDate(substring(splitByChar('/', file_path)[-1], 1, 10)))) + INTERVAL 1 DAY
                    FROM wspr.wsprdaemon_ingest_log FINAL WHERE startsWith(file_path, 'spots')
                      AND toDate(substring(splitByChar('/', file_path)[-1], 1, 10)) < toDate({horizon:DateTime}))) AS last,
     hours AS (SELECT first + toIntervalHour(number) h FROM numbers(toUInt64(greatest(0, dateDiff('hour', first, last)))))
SELECT 'wspr.wsprdaemon_raw', 'empty hours', toString(count()), '388'
FROM hours WHERE h NOT IN (SELECT DISTINCT toStartOfHour(time) FROM wspr.wsprdaemon_raw WHERE time < last);

-- 3b. The days whose file holds no rows (SOURCE-15), from the load log.
SELECT 'wspr.wsprdaemon_raw', 'logged days with no rows', arrayStringConcat(arraySort(groupArray(substring(splitByChar('/', file_path)[-1], 1, 10))), ','),
       '2020-03-30,2020-03-31,2020-05-05,2020-05-06,2020-05-07,2022-03-01,2022-03-02,2022-03-03,2024-12-05'
FROM wspr.wsprdaemon_ingest_log FINAL WHERE startsWith(file_path, 'spots') AND row_count = 0
  AND toDate(substring(splitByChar('/', file_path)[-1], 1, 10)) < toDate({horizon:DateTime});

-- 4. Positions (SOURCE-1, SOURCE-16): the -999 placeholder, and values out of range that are not it.
SELECT 'wspr.wsprdaemon_raw', 'rows with a -999 position placeholder', toString(countIf(
         rx_lat = -999 OR rx_lon = -999 OR tx_lat = -999 OR tx_lon = -999 OR v_lat = -999 OR v_lon = -999
         OR distance = -999 OR azimuth = -999 OR rx_azimuth = -999)), '76935431'
FROM wspr.wsprdaemon_raw WHERE fetched_day < toDate({horizon:DateTime});
SELECT 'wspr.wsprdaemon_raw', 'rows with a position out of range, not the placeholder', toString(countIf(
         (rx_lat != -999 AND abs(rx_lat) > 90) OR (rx_lon != -999 AND abs(rx_lon) > 180)
         OR (tx_lat != -999 AND abs(tx_lat) > 90) OR (tx_lon != -999 AND abs(tx_lon) > 180)
         OR (v_lat != -999 AND abs(v_lat) > 90) OR (v_lon != -999 AND abs(v_lon) > 180)
         OR (distance != -999 AND (distance < 0 OR distance > 20038))
         OR (azimuth != -999 AND (azimuth < 0 OR azimuth > 360)) OR (rx_azimuth != -999 AND (rx_azimuth < 0 OR rx_azimuth > 360)))), '660821'
FROM wspr.wsprdaemon_raw WHERE fetched_day < toDate({horizon:DateTime});

-- 5. Locators (SOURCE-3, SOURCE-16): not a Maidenhead field and square, with an optional subsquare,
--    in any case.
SELECT 'wspr.wsprdaemon_raw', 'transmitter locators not valid; receiver locators not valid', format('{} {}',
         toString(countIf(NOT match(tx_loc, '^(?i)[A-R]{2}[0-9]{2}([A-X]{2})?$'))),
         toString(countIf(NOT match(rx_loc, '^(?i)[A-R]{2}[0-9]{2}([A-X]{2})?$')))), '70398346 8733506'
FROM wspr.wsprdaemon_raw WHERE fetched_day < toDate({horizon:DateTime});

-- 6. Spot noise (SOURCE-2, SOURCE-17): -999, and other values outside -200 to 0.
SELECT 'wspr.wsprdaemon_raw', 'noise -999; other noise outside -200 to 0 (rows, c2, rms)', format('{}; {} {} {}',
         toString(countIf(c2_noise = -999 OR rms_noise = -999)),
         toString(countIf((c2_noise != -999 AND (c2_noise < -200 OR c2_noise > 0)) OR (rms_noise != -999 AND (rms_noise < -200 OR rms_noise > 0)))),
         toString(countIf(c2_noise != -999 AND (c2_noise < -200 OR c2_noise > 0))),
         toString(countIf(rms_noise != -999 AND (rms_noise < -200 OR rms_noise > 0)))), '3031544; 151491 143635 15544'
FROM wspr.wsprdaemon_raw WHERE fetched_day < toDate({horizon:DateTime});

-- 7. Power and SNR (SOURCE-5); metric, dt and drift (SOURCE-13); receiver 0 (SOURCE-14).
SELECT 'wspr.wsprdaemon_raw', 'power or SNR out; metric, dt, drift out; rx_sign with no letter', format('{}; {} {} {}; {}',
         toString(countIf(power < 0 OR power > 60 OR abs(snr) > 50)),
         toString(countIf(metric < -1000 OR metric > 100000)), toString(countIf(abs(dt) > 10)), toString(countIf(abs(drift) > 4)),
         toString(countIf(NOT match(rx_sign, '[A-Za-z]')))), '103137; 28139458 692 1921; 2652'
FROM wspr.wsprdaemon_raw WHERE fetched_day < toDate({horizon:DateTime});

-- 7b. The extremes SOURCE-13 states: dt (s), and metric on version 4.0.
SELECT 'wspr.wsprdaemon_raw', 'dt min, max; metric on version 4.0 min, max', format('{} {}; {} {}',
         toString(min(dt)), toString(max(dt)), toString(minIf(metric, version = '4.0')), toString(maxIf(metric, version = '4.0'))),
       '-29 1599; -378000 810000'
FROM wspr.wsprdaemon_raw WHERE fetched_day < toDate({horizon:DateTime});

-- 8. Other decoder figures outside the ranges the spec gives (SOURCE-18).
SELECT 'wspr.wsprdaemon_raw', 'sync_quality, decode_cycles, blocksize, osd_decode, nhardmin, ipass, ov_count out; rows', format('{} {} {} {} {} {} {}; {}',
         toString(countIf(sync_quality > 10000)), toString(countIf(decode_cycles >= 100000)), toString(countIf(blocksize > 4)),
         toString(countIf(osd_decode > 1)), toString(countIf(nhardmin > 200)), toString(countIf(ipass > 3)), toString(countIf(ov_count >= 1000000000)),
         toString(countIf(sync_quality > 10000 OR decode_cycles >= 100000 OR blocksize > 4 OR osd_decode > 1 OR nhardmin > 200 OR ipass > 3 OR ov_count >= 1000000000))),
       '34202 28 35 555 10 55417 677087; 767254'
FROM wspr.wsprdaemon_raw WHERE fetched_day < toDate({horizon:DateTime});

-- 9. Mode against the transmission grid by each day's numbering (SOURCE-7, SOURCE-11).
SELECT 'wspr.wsprdaemon_raw', 'off the mode grid; code -1', format('{} {}', toString(countIf(
         code != -1 AND NOT (
           multiIf(time < '2025-01-09 00:00:00',
                   multiIf(code IN (0, 1), toMinute(time) % 2 = 0 OR (code = 1 AND time < '2023-01-16 00:00:00' AND toMinute(time) % 15 = 0),
                           code = 2, toMinute(time) % 15 = 0, code = 3, toMinute(time) % 2 = 0, code = 4, toMinute(time) % 5 = 0,
                           code = 5, toMinute(time) % 15 = 0, code = 8, toMinute(time) % 30 = 0, 0),
                   multiIf(code IN (0, 1, 2, 3), toMinute(time) % 2 = 0, code = 6, toMinute(time) % 5 = 0, code = 16, toMinute(time) % 15 = 0,
                           code = 31, toMinute(time) % 30 = 0, code = 4, toMinute(time) % 5 = 0, code = 5, toMinute(time) % 15 = 0,
                           code = 8, toMinute(time) % 30 = 0, 0))))),
         toString(countIf(code = -1))), '102658 39556'
FROM wspr.wsprdaemon_raw WHERE fetched_day < toDate({horizon:DateTime});

-- 10. Bands (SOURCE-4, SOURCE-12).
SELECT 'wspr.wsprdaemon_raw', 'no band WsprDaemon names; band and band_m disagree from 2025-05-04', format('{} {}',
         toString(countIf(if(time < '2025-05-04 00:00:00', band IN (0, 9999), band_m = 9999))),
         toString(countIf(time >= '2025-05-04 00:00:00' AND band != band_m))), '2054418 287830516'
FROM wspr.wsprdaemon_raw WHERE fetched_day < toDate({horizon:DateTime});

-- 10b. band_m 9999 (SOURCE-4) by frequency group (intDiv(frequency, 10000): 1355 is 13.555 MHz,
--      4068 is 40.68 MHz) and side of 2025-05-04: group, side, rows, first minute, rows with band 9999.
SELECT 'wspr.wsprdaemon_raw', 'band_m 9999: group side rows first band-9999', arrayStringConcat(arrayMap(x -> format('{} {} {} {} {}', x.1, x.2, toString(x.3), toString(x.4), toString(x.5)), arraySort(groupArray((g, s, n, f, b9)))), ', '),
       '13.555 before 700989 2022-05-10 18:40:00 700989, 13.555 from 1105863 2025-05-04 13:16:00 0, 40.68 before 512 2023-03-07 15:30:00 512, 40.68 from 241750 2025-05-14 15:48:00 0, other before 3395 2020-07-25 10:48:00 3395, other from 1 2026-02-03 10:38:00 0'
FROM (SELECT multiIf(intDiv(frequency, 10000) = 1355, '13.555', intDiv(frequency, 10000) = 4068, '40.68', 'other') g,
             if(time >= '2025-05-04 00:00:00', 'from', 'before') s, count() n, min(time) f, countIf(band = 9999) b9
      FROM wspr.wsprdaemon_raw WHERE fetched_day < toDate({horizon:DateTime}) AND band_m = 9999 GROUP BY g, s);

-- 11. Columns against their stated contract (SOURCE-19): wd_ingested_at not the epoch; an azimuth
--     with a fraction.
SELECT 'wspr.wsprdaemon_raw', 'wd_ingested_at not 1970-01-01; azimuth with a fraction', format('{} {}',
         toString(countIf(toUnixTimestamp(wd_ingested_at) != 0)),
         toString(countIf(azimuth != floor(azimuth) OR rx_azimuth != floor(rx_azimuth)))), '81645048 362'
FROM wspr.wsprdaemon_raw WHERE fetched_day < toDate({horizon:DateTime});

-- 11b. Late arrivals (SOURCE-8), over its fixed window: spots timed 2026-10-13 00:00 to 2026-12-11
--      23:59, lateness = wd_ingested_at - time in seconds, rows with the 1970 default left out.
--      Rows; default; real; over 86,400 s, 172,800 s, 604,800 s; then the over-604,800 s rows by date.
SELECT 'wspr.wsprdaemon_raw', 'late arrivals 2026-10-13 to 12-11: rows; 1970; real; over 1, 2, 7 days', format('{}; {}; {}; {} {} {}',
         toString(count()), toString(countIf(toYear(wd_ingested_at) = 1970)), toString(countIf(toYear(wd_ingested_at) > 1970)),
         toString(countIf(toYear(wd_ingested_at) > 1970 AND dateDiff('second', time, wd_ingested_at) > 86400)),
         toString(countIf(toYear(wd_ingested_at) > 1970 AND dateDiff('second', time, wd_ingested_at) > 172800)),
         toString(countIf(toYear(wd_ingested_at) > 1970 AND dateDiff('second', time, wd_ingested_at) > 604800))),
       '158390071; 76759657; 81630414; 8182898 5241581 7737'
FROM wspr.wsprdaemon_raw WHERE time >= '2026-10-13 00:00:00' AND time < '2026-12-12 00:00:00' AND fetched_day < toDate({horizon:DateTime});
SELECT 'wspr.wsprdaemon_raw', 'over 7 days late, by date', arrayStringConcat(arrayMap(x -> format('{} {}', toString(x.1), toString(x.2)), arraySort(groupArray((d, n)))), ', '),
       '2026-10-25 19, 2026-11-04 81, 2026-11-08 4544, 2026-11-10 3072, 2026-11-15 21'
FROM (SELECT toDate(time) d, count() n FROM wspr.wsprdaemon_raw
      WHERE time >= '2026-10-13 00:00:00' AND time < '2026-12-12 00:00:00' AND fetched_day < toDate({horizon:DateTime})
        AND toYear(wd_ingested_at) > 1970 AND dateDiff('second', time, wd_ingested_at) > 604800 GROUP BY d);

-- 11c. version as served (the version column): by the part before the first hyphen, WD_ kept
--      distinct, and whether a -<build> follows; rows, first and last minute.
SELECT 'wspr.wsprdaemon_raw', 'version forms: first form rows last', arrayStringConcat(arrayMap(x -> format('{} {} {} {}', toString(x.1), x.2, toString(x.3), toString(x.4)), arraySort(groupArray((first, form, n, last)))), ', '),
       '2025-01-09 05:12:00 3.2.3-<build> 37394096 2025-11-23 22:02:00, 2025-05-04 12:18:00 3.1.7 19764210 2025-11-23 22:02:00, 2025-05-04 12:34:00 3.3.2-<build> 244561854 2025-11-23 22:02:00, 2025-05-04 12:36:00 3.2.3 36733962 2025-11-23 22:02:00, 2025-05-04 12:40:00 3.0.3.4 2819389 2025-11-23 22:02:00, 2025-05-04 12:44:00 3.0.6 4681293 2025-11-23 21:56:00, 2025-05-04 12:48:00 3.3.1-<build> 2518419 2025-11-23 22:02:00, 2025-05-04 12:52:00 3.2.1 12090513 2025-11-23 22:02:00, 2025-05-04 13:06:00 3.1.5 3839647 2025-10-20 00:28:00, 2025-08-07 10:30:00 WD_3.3.2-<build> 206135350 2026-02-23 02:14:00, 2025-10-23 16:24:00 3.1.4 561 2025-10-23 17:20:00, 2026-05-18 23:04:00 4.0 31623764 2026-12-11 23:58:00'
FROM (SELECT concat(splitByChar('-', assumeNotNull(version))[1], if(position(assumeNotNull(version), '-') > 0, '-<build>', '')) form,
             count() n, min(time) first, max(time) last
      FROM wspr.wsprdaemon_raw WHERE fetched_day < toDate({horizon:DateTime}) AND version IS NOT NULL GROUP BY form);
SELECT 'wspr.wsprdaemon_raw', 'version filled before 2025-01-09; 3.2.3-<build> in 2025-05 to 10', format('{}; {}',
         toString(countIf(version IS NOT NULL AND time < '2025-01-09')),
         toString(countIf(version LIKE '3.2.3-%' AND time >= '2025-05-01' AND time < '2025-11-01'))), '0; 28652147'
FROM wspr.wsprdaemon_raw WHERE fetched_day < toDate({horizon:DateTime});

-- 12. Repeats (SOURCE-6): excess over distinct (time, rx_sign, tx_sign, band), then with rx_id,
--     then on WsprDaemon's id. Grouped by the table's sort key (time, rx_sign, tx_sign) in its order
--     (run.sh sets optimize_aggregation_in_order), so it streams in under 2 GB; about 15 minutes.
--     id is checked within each group only: two rows in different groups share an id only by a
--     hash collision, which this does not look for.
SELECT 'wspr.wsprdaemon_raw', 'excess over (time, rx_sign, tx_sign, band); with rx_id; on id within each (time, rx_sign, tx_sign)', format('{} {} {}',
         toString(sum(n - u1)), toString(sum(n - u2)), toString(sum(n - u3))), '1342155116 0 0'
FROM (SELECT count() n, uniqExact(band) u1, uniqExact(band, rx_id) u2, uniqExact(id) u3
      FROM wspr.wsprdaemon_raw WHERE fetched_day < toDate({horizon:DateTime})
      GROUP BY time, rx_sign, tx_sign);

-- 12b. The three default callsigns of wspr.bronze SOURCE-22: none here. Its generic names aren't
--      checked: the one present, TEST (83 rows), is one station at one locator for 18 minutes.
SELECT 'wspr.wsprdaemon_raw', 'rx_sign N0CALL, NOCALL or AB1CDE, any case', toString(count()), '0'
FROM wspr.wsprdaemon_raw WHERE fetched_day < toDate({horizon:DateTime}) AND upper(rx_sign) IN ('N0CALL', 'NOCALL', 'AB1CDE');

-- 13. Freshness: the newest fetched_day is 8 or 9 days ago.
SELECT 'wspr.wsprdaemon_raw', 'newest fetched_day 8 or 9 days ago', toString(dateDiff('day', max(fetched_day), today()) IN (8, 9)), '1'
FROM wspr.wsprdaemon_raw;
