-- wspr.bronze: bronze checks, read-only.
-- Each query returns: table, check, value, expected. expected is what the spec records; an empty
-- expected is a register to read, not a pass/fail. Counts stop at the horizon (run.sh).
-- wspr.live's days settle for 90 days (the spec's freshness.settle): a count over them can still grow
-- when a late upload is re-fetched, so exact checks cover settled days only.

-- 1. Placeholder and generic receiver names (SOURCE-22), exact; each name with its rows, by name.
--    Days more than 90 days before the horizon are settled and must match exactly; the 90 days
--    before it can still grow with late uploads, so they are a register, not a pass/fail. Their sum
--    is the spec's figure.
SELECT 'wspr.bronze', 'placeholder receivers, settled days (over 90 days before the horizon)',
       arrayStringConcat(arrayMap(x -> concat(x.1, ' ', toString(x.2)), arraySort(groupArray((r, n)))), ', '),
       'AB1CDE 30, AUTO 228938, KIWISDR 787, N0CALL 2127668, NA001SDR 1749, NA001SWL 12317, NA00SDR 15225, NA02SDR 1508, NOCALL 71003, SDRNXZ 86328, SWL 572920, SWLNXZ 997861, TEST 13219'
FROM (SELECT toString(reporter) r, count() n FROM wspr.bronze
      WHERE timestamp < {horizon:DateTime} - INTERVAL 90 DAY AND toString(reporter) IN ('N0CALL', 'NOCALL', 'AB1CDE', 'SWL', 'TEST', 'KIWISDR', 'AUTO', 'SDRNXZ', 'SWLNXZ', 'NA00SDR', 'NA001SWL', 'NA001SDR', 'NA02SDR') GROUP BY r);
SELECT 'wspr.bronze', 'placeholder receivers, the 90 days before the horizon (settling)',
       arrayStringConcat(arrayMap(x -> concat(x.1, ' ', toString(x.2)), arraySort(groupArray((r, n)))), ', '), ''
FROM (SELECT toString(reporter) r, count() n FROM wspr.bronze
      WHERE timestamp >= {horizon:DateTime} - INTERVAL 90 DAY AND timestamp < {horizon:DateTime}
        AND toString(reporter) IN ('N0CALL', 'NOCALL', 'AB1CDE', 'SWL', 'TEST', 'KIWISDR', 'AUTO', 'SDRNXZ', 'SWLNXZ', 'NA00SDR', 'NA001SWL', 'NA001SDR', 'NA02SDR') GROUP BY r);

-- 2. Several reports of one transmission at one site (SOURCE-23): rows beyond the first under
--    (timestamp, reporter, callsign, band, code), then how many of those repeat another row of their
--    group in frequency and SNR (SOURCE-14's five-field key, counted within the group). Settled days exact; the 90 days before
--    the horizon a register, as in check 1. Grouped by the sort key in its order (run.sh sets
--    optimize_aggregation_in_order), so it streams in bounded memory; the settled count takes about
--    45 minutes.
SELECT 'wspr.bronze', 'several reports of one transmission (extra rows under the key; of them also five-field), settled days',
       format('{} {}', toString(sum(n - 1)), toString(sum(n - u))), '100985575 5379486'
FROM (SELECT count() n, uniqExact(frequency, snr) u FROM wspr.bronze
      WHERE timestamp < {horizon:DateTime} - INTERVAL 90 DAY GROUP BY timestamp, band, callsign, reporter, code);
SELECT 'wspr.bronze', 'several reports of one transmission (extra rows under the key; of them also five-field), the 90 days before the horizon (settling)',
       format('{} {}', toString(sum(n - 1)), toString(sum(n - u))), ''
FROM (SELECT count() n, uniqExact(frequency, snr) u FROM wspr.bronze
      WHERE timestamp >= {horizon:DateTime} - INTERVAL 90 DAY AND timestamp < {horizon:DateTime}
      GROUP BY timestamp, band, callsign, reporter, code);
