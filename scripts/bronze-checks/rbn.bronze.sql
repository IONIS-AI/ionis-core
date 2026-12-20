-- rbn.bronze: the December 2026 bronze acceptance checks, read-only. Format: see run.sh.

-- 1. Rows per UTC day equal the logged rows of the file holding that day: the file named for it,
--    except 20090224.zip, which holds 20090223.csv (SOURCE-7). 'none' when every day agrees.
SELECT 'rbn.bronze', 'days whose rows differ from the log of the file holding them (whole table)', if(count() = 0, 'none', arrayStringConcat(arraySort(groupArray(toString(d))), ',')), 'none'
FROM (SELECT if(file_path = '2009/20090224.zip', toDate('2009-02-23'), toDate(parseDateTimeBestEffort(substring(splitByChar('/', file_path)[-1], 1, 8)))) d,
             sum(row_count) l
      FROM rbn.ingest_log FINAL GROUP BY d) a
FULL OUTER JOIN (SELECT toDate(timestamp) d, count() t FROM rbn.bronze GROUP BY d) b USING d
WHERE ifNull(l, 0) != ifNull(t, 0);
SELECT 'rbn.bronze', 'spots on 2009-02-24, which no file holds (SOURCE-7)', toString(count()), '0'
FROM rbn.bronze WHERE toDate(timestamp) = '2009-02-24';

-- 2. The table holds exactly the logged rows (an integrity check over the whole table).
SELECT 'rbn.bronze', 'table rows minus logged rows (whole table)', toString((SELECT count() FROM rbn.bronze) - (SELECT sum(row_count) FROM rbn.ingest_log FINAL)), '0';

-- 3. Empty UTC hours from the first file's day to the end of the last loaded day before the horizon
--    (SOURCE-5 and SOURCE-8).
WITH toDateTime('2009-02-21 00:00:00') AS first,
     assumeNotNull(least(toStartOfDay({horizon:DateTime}), (SELECT toStartOfDay(max(timestamp)) + INTERVAL 1 DAY FROM rbn.bronze))) AS last,
     hours AS (SELECT first + toIntervalHour(number) h FROM numbers(toUInt64(greatest(0, dateDiff('hour', first, last)))))
SELECT 'rbn.bronze', 'empty hours', toString(count()), '483'
FROM hours WHERE h NOT IN (SELECT DISTINCT toStartOfHour(timestamp) FROM rbn.bronze WHERE timestamp < last);

-- 4. Spots repeated within the table on (time, skimmer, station, frequency, SNR) (SOURCE-6),
--    counted per month (a repeat shares its time, so its month).
SELECT 'rbn.bronze', 'repeated spots (excess over distinct time, skimmer, station, frequency, SNR)', toString(sum(n - u)), '8676181'
FROM (SELECT toYYYYMM(timestamp) m, count() n, uniqExact(cityHash64(timestamp, de_call, dx_call, frequency, snr)) u
      FROM rbn.bronze WHERE timestamp < toStartOfDay({horizon:DateTime}) GROUP BY m);

-- 5. Source values silver handles (SOURCE-1 to SOURCE-4).
SELECT 'rbn.bronze', 'dx_call not [A-Z0-9/]', toString(countIf(NOT match(dx_call, '^[A-Z0-9/]+$'))), '86683'
FROM rbn.bronze WHERE timestamp < toStartOfDay({horizon:DateTime});
SELECT 'rbn.bronze', 'those with a space; padded (two spaces); without a space; skimmers, all; skimmers, padded',
       format('{} {} {} {} {}', toString(countIf(position(dx_call, ' ') > 0)), toString(countIf(position(dx_call, '  ') > 0)),
              toString(countIf(position(dx_call, ' ') = 0)), toString(uniqExact(de_call)), toString(uniqExactIf(de_call, position(dx_call, '  ') > 0))),
       '85240 85222 1443 44 26'
FROM rbn.bronze WHERE timestamp < toStartOfDay({horizon:DateTime}) AND NOT match(dx_call, '^[A-Z0-9/]+$');
SELECT 'rbn.bronze', 'snr outside -50 to 100', toString(countIf(snr < -50 OR snr > 100)), '38031'
FROM rbn.bronze WHERE timestamp < toStartOfDay({horizon:DateTime});
SELECT 'rbn.bronze', 'speed above 100, below 0', format('{} {}', toString(countIf(speed > 100)), toString(countIf(speed < 0))), '37353 79'
FROM rbn.bronze WHERE timestamp < toStartOfDay({horizon:DateTime});
SELECT 'rbn.bronze', 'off-band (band 3, 4 or 5: outside every amateur band)', toString(countIf(band < 100)), '114280'
FROM rbn.bronze WHERE timestamp < toStartOfDay({horizon:DateTime});
SELECT 'rbn.bronze', 'band codes present', arrayStringConcat(arrayMap(x -> toString(x), arraySort(groupUniqArray(band))), ','), '3,4,5,100,101,102,103,104,105,106,107,108,109,110,111,200,201,202,300,302,303'
FROM rbn.bronze WHERE timestamp < {horizon:DateTime};

-- 6. Frequency precision: RBN sends kHz to a tenth, and on some spots to a hundredth.
SELECT 'rbn.bronze', 'frequency not a multiple of 100 Hz; of 10 Hz', format('{} {}', toString(countIf(frequency % 100 != 0)), toString(countIf(frequency % 10 != 0))), '15732477 0'
FROM rbn.bronze WHERE timestamp < toStartOfDay({horizon:DateTime});

-- 7. Fields that must be present and in their sets.
SELECT 'rbn.bronze', 'rows with an empty call or prefix, or a continent or spot type outside its set',
       toString(countIf(de_call = '' OR dx_call = '' OR de_pfx = '' OR dx_pfx = ''
                        OR de_cont NOT IN ('AF','AN','AS','EU','NA','OC','SA') OR dx_cont NOT IN ('AF','AN','AS','EU','NA','OC','SA')
                        OR spot_type NOT IN ('CQ','BEACON','DX','NCDXF B'))), '0'
FROM rbn.bronze WHERE timestamp < {horizon:DateTime};

-- 8. Freshness: from 17:00 UTC the newest spot is yesterday's; before then yesterday's or the day
--    before's; never today's or later.
SELECT 'rbn.bronze', 'newest spot is on time', toString(toDate(max(timestamp)) BETWEEN if(toHour(now('UTC')) >= 17, yesterday(), yesterday() - 1) AND yesterday()), '1'
FROM rbn.bronze;
