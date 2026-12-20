-- solar.dscovr: the December 2026 bronze acceptance checks, read-only, on FINAL. Format: see run.sh.
-- NOAA revises the feed's last 24 hours and each poll replaces them, so the horizon (run.sh) is a
-- day before the audit.

-- 1. Whole UTC hours with no minute, between the first row and the horizon (OURS-2, SOURCE-2).
WITH toDateTime('2026-02-14 23:00:00') AS first,
     hours AS (SELECT first + toIntervalHour(number) h FROM numbers(toUInt64(greatest(0, dateDiff('hour', first, toStartOfHour({horizon:DateTime}))))))
SELECT 'solar.dscovr', 'empty hours', toString(count()), '1632'
FROM hours WHERE h NOT IN (SELECT DISTINCT toStartOfHour(time) FROM solar.dscovr FINAL WHERE time < {horizon:DateTime});

-- 2. Hours with some minutes but not all 60, inside the series (SOURCE-2).
SELECT 'solar.dscovr', 'partial hours, minutes missing in them', format('{} {}', toString(count()), toString(sum(60 - n))), '966 5680'
FROM (SELECT toStartOfHour(time) h, count() n FROM solar.dscovr FINAL
      WHERE time >= '2026-02-14 23:00:00' AND time < toStartOfHour({horizon:DateTime}) GROUP BY h)
WHERE n < 60;

-- 3. Keys: date is time's date, time a whole minute.
SELECT 'solar.dscovr', 'rows whose date or minute is wrong', toString(countIf(date != toDate(time) OR toSecond(time) != 0)), '0'
FROM solar.dscovr FINAL WHERE time < {horizon:DateTime};

-- 4. Values outside the stated ranges.
SELECT 'solar.dscovr', 'values not finite, or outside the stated ranges',
       toString(countIf(NOT isFinite(ifNull(bz_gsm, 0)) OR NOT isFinite(ifNull(bx_gsm, 0)) OR NOT isFinite(ifNull(by_gsm, 0))
                        OR NOT isFinite(ifNull(bt, 0)) OR NOT isFinite(ifNull(speed, 0)) OR NOT isFinite(ifNull(density, 0))
                        OR NOT isFinite(ifNull(temperature, 0))
                        OR abs(bz_gsm) > 200 OR abs(bx_gsm) > 200 OR abs(by_gsm) > 200 OR bt < 0 OR bt > 200
                        OR speed < 200 OR speed > 2000 OR density < 0 OR density > 200 OR temperature < 1e3 OR temperature > 1e8)), '0'
FROM solar.dscovr FINAL WHERE time < {horizon:DateTime};

-- 5. A 0 where the feed sent null (OURS-1's pattern) must be gone.
SELECT 'solar.dscovr', 'false zeros (plasma 0, or Bt and its components all 0)',
       toString(countIf(speed = 0 OR density = 0 OR temperature = 0 OR (bt = 0 AND bx_gsm = 0 AND by_gsm = 0 AND bz_gsm = 0))), '0'
FROM solar.dscovr FINAL WHERE time < {horizon:DateTime};

-- 6. Missing measurements (SOURCE-3): field NULLs, and rows with nothing at all.
SELECT 'solar.dscovr', 'NULL: magnetic field, speed, density, temperature; rows with no measurement',
       format('{} {} {} {}; {}', toString(countIf(bt IS NULL)), toString(countIf(speed IS NULL)), toString(countIf(density IS NULL)),
              toString(countIf(temperature IS NULL)),
              toString(countIf(bt IS NULL AND bx_gsm IS NULL AND by_gsm IS NULL AND bz_gsm IS NULL AND speed IS NULL AND density IS NULL AND temperature IS NULL))),
       '6930 15611 14995 16196; 68'
FROM solar.dscovr FINAL WHERE time < {horizon:DateTime};

-- 7. The magnetic field is all present or all absent.
SELECT 'solar.dscovr', 'rows with some field components NULL and others not',
       toString(countIf((bt IS NULL) + (bx_gsm IS NULL) + (by_gsm IS NULL) + (bz_gsm IS NULL) NOT IN (0, 4))), '0'
FROM solar.dscovr FINAL WHERE time < {horizon:DateTime};

-- 8. The components' norm above Bt (SOURCE-4): by more than 0.02 nT, more than 0.1 nT.
SELECT 'solar.dscovr', 'norm of the components above Bt by > 0.02 nT; > 0.1 nT',
       format('{} {}', toString(countIf(sqrt(bx_gsm*bx_gsm + by_gsm*by_gsm + bz_gsm*bz_gsm) - bt > 0.02)),
                       toString(countIf(sqrt(bx_gsm*bx_gsm + by_gsm*by_gsm + bz_gsm*bz_gsm) - bt > 0.1))), '1124 31'
FROM solar.dscovr FINAL WHERE time < {horizon:DateTime};

-- 9. Freshness: the newest minute is under 25 minutes old.
SELECT 'solar.dscovr', 'newest minute under 25 minutes old, and not in the future', toString(max(time) > now() - INTERVAL 25 MINUTE AND max(time) <= now()), '1'
FROM solar.dscovr FINAL;
