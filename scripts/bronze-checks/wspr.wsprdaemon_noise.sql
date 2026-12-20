-- wspr.wsprdaemon_noise: the December 2026 bronze acceptance checks, read-only. Format: see run.sh.
-- Every count is over whole days fetched before the horizon (run.sh).

-- 1. Each logged file holds exactly its logged rows, none rejected; and the table holds no other.
SELECT 'wspr.wsprdaemon_noise', 'files whose rows differ from the log, or from the file footer (rows_read), or with rejects (whole table)', toString(count()), '0'
FROM (SELECT file_path, row_count, rows_read, rejects FROM wspr.wsprdaemon_ingest_log FINAL WHERE startsWith(file_path, 'noise')) l
LEFT JOIN (SELECT file_path, count() n FROM wspr.wsprdaemon_noise GROUP BY file_path) b USING file_path
WHERE l.row_count != b.n OR l.rows_read IS NULL OR l.rows_read != l.row_count OR length(mapKeys(l.rejects)) > 0;
SELECT 'wspr.wsprdaemon_noise', 'table rows minus logged rows (whole table)', toString((SELECT count() FROM wspr.wsprdaemon_noise)
       - (SELECT sum(row_count) FROM wspr.wsprdaemon_ingest_log FINAL WHERE startsWith(file_path, 'noise'))), '0';

-- 2. Days with no rows, and empty UTC hours, from 2020-06-01 to the last fetched day (SOURCE-3, SOURCE-7).
SELECT 'wspr.wsprdaemon_noise', 'logged days with no rows', toString(countIf(row_count = 0)), '47'
FROM wspr.wsprdaemon_ingest_log FINAL WHERE startsWith(file_path, 'noise') AND toDate(substring(splitByChar('/', file_path)[-1], 1, 10)) < toDate({horizon:DateTime});
WITH toDateTime('2020-06-01 00:00:00') AS first,
     assumeNotNull((SELECT toDateTime(max(toDate(substring(splitByChar('/', file_path)[-1], 1, 10)))) + INTERVAL 1 DAY
                    FROM wspr.wsprdaemon_ingest_log FINAL WHERE startsWith(file_path, 'noise')
                      AND toDate(substring(splitByChar('/', file_path)[-1], 1, 10)) < toDate({horizon:DateTime}))) AS last,
     hours AS (SELECT first + toIntervalHour(number) h FROM numbers(toUInt64(greatest(0, dateDiff('hour', first, last)))))
SELECT 'wspr.wsprdaemon_noise', 'empty hours', toString(count()), '1242'
FROM hours WHERE h NOT IN (SELECT DISTINCT toStartOfHour(time) FROM wspr.wsprdaemon_noise WHERE time < last);

-- 3. Band labels outside the named forms (SOURCE-8).
SELECT 'wspr.wsprdaemon_noise', 'band labels outside the named forms', arrayStringConcat(arraySort(groupUniqArray(band)), ','), '0,1,2,40680400Hz,8_1,8_2'
FROM wspr.wsprdaemon_noise
WHERE band NOT IN ('2200','630','160','80','80eu','60','60eu','40','30','22','20','17','15','12','10','8','6')
  AND band NOT IN ('WWV_2_5','WWV_5','WWV_10','WWV_15','WWV_20','WWV_25','CHU_3','CHU_7','CHU_14','WWVB') AND fetched_day < toDate({horizon:DateTime});
SELECT 'wspr.wsprdaemon_noise', 'rows with a band label outside the named forms', toString(count()), '78929'
FROM wspr.wsprdaemon_noise
WHERE band NOT IN ('2200','630','160','80','80eu','60','60eu','40','30','22','20','17','15','12','10','8','6')
  AND band NOT IN ('WWV_2_5','WWV_5','WWV_10','WWV_15','WWV_20','WWV_25','CHU_3','CHU_7','CHU_14','WWVB') AND fetched_day < toDate({horizon:DateTime});

-- 4. Locators (SOURCE-6): wrong length; 4 or 6 characters but not Maidenhead (any case).
SELECT 'wspr.wsprdaemon_noise', 'locator not 4 or 6 characters (empty, 5, 1 or 2); 4 or 6 but not Maidenhead', format('{} ({} {} {}); {}',
         toString(countIf(length(rx_loc) NOT IN (4, 6))), toString(countIf(rx_loc = '')), toString(countIf(length(rx_loc) = 5)),
         toString(countIf(length(rx_loc) IN (1, 2))),
         toString(countIf(length(rx_loc) IN (4, 6) AND NOT match(rx_loc, '^(?i)[A-R]{2}[0-9]{2}([A-X]{2})?$')))),
       '1939127 (1554339 363616 21172); 21206'
FROM wspr.wsprdaemon_noise WHERE fetched_day < toDate({horizon:DateTime});

-- 5. Levels (SOURCE-4): -999.9 'not measured' per channel; below -1,000; other values outside -200
--    to 0 per channel; above 2,000; rows with any level outside -200 to 0.
SELECT 'wspr.wsprdaemon_noise', 'at -999.9 (rms c2); below -1000 (rows); other out (rms c2); above 2000 (rows); any out (rows)', format('{} {}; {}; {} {}; {}; {}',
         toString(countIf(abs(rms_level + 999.9) < 0.01)), toString(countIf(abs(c2_level + 999.9) < 0.01)),
         toString(countIf(rms_level < -1000 OR c2_level < -1000)),
         toString(countIf(abs(rms_level + 999.9) >= 0.01 AND (rms_level < -200 OR rms_level > 0))),
         toString(countIf(abs(c2_level + 999.9) >= 0.01 AND (c2_level < -200 OR c2_level > 0))),
         toString(countIf(rms_level > 2000 OR c2_level > 2000)),
         toString(countIf(rms_level < -200 OR rms_level > 0 OR c2_level < -200 OR c2_level > 0))),
       '0 2286114; 4119; 561669 691163; 490048; 2995884'
FROM wspr.wsprdaemon_noise WHERE fetched_day < toDate({horizon:DateTime});

-- 6. Overload counts (SOURCE-9): at least a billion; the signed 32-bit maximum.
SELECT 'wspr.wsprdaemon_noise', 'ov at least 1e9; ov = 2147483647; ov negative', format('{} {} {}',
         toString(countIf(ov >= 1000000000)), toString(countIf(ov = 2147483647)), toString(countIf(ov < 0))), '317280 59 0'
FROM wspr.wsprdaemon_noise WHERE fetched_day < toDate({horizon:DateTime});

-- 7. Rows off their file day, or not on a whole minute (whole table).
SELECT 'wspr.wsprdaemon_noise', 'rows off their file day (fetched_day, the file name), or not on a whole minute (whole table)',
       toString(countIf(toDate(time) != fetched_day OR fetched_day != toDate(substring(splitByChar('/', file_path)[-1], 1, 10)) OR toSecond(time) != 0)), '0'
FROM wspr.wsprdaemon_noise;

-- 7b. Odd start minutes (SOURCE-5); wd_ingested_at not the epoch.
SELECT 'wspr.wsprdaemon_noise', 'odd minutes; wd_ingested_at not 1970-01-01', format('{} {}',
         toString(countIf(toMinute(time) % 2 = 1)), toString(countIf(toUnixTimestamp(wd_ingested_at) != 0))), '3418923 23556555'
FROM wspr.wsprdaemon_noise WHERE fetched_day < toDate({horizon:DateTime});

-- 8. Repeats on (time, site, receiver, band), the sort key, counted in its order.
SELECT 'wspr.wsprdaemon_noise', 'excess over (time, site, receiver, band)', toString(sum(n - 1)), '0'
FROM (SELECT count() n FROM wspr.wsprdaemon_noise WHERE fetched_day < toDate({horizon:DateTime})
      GROUP BY time, site, receiver, band);

-- 9. Freshness: the newest fetched_day is 8 or 9 days ago.
SELECT 'wspr.wsprdaemon_noise', 'newest fetched_day 8 or 9 days ago', toString(dateDiff('day', max(fetched_day), today()) IN (8, 9)), '1'
FROM wspr.wsprdaemon_noise;
