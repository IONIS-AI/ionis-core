-- wspr.bronze: bronze checks, read-only.
-- Each query returns: table, check, value, expected. expected is what the spec records; an empty
-- expected is a register to read, not a pass/fail. Counts stop at the horizon (run.sh).
-- wspr.live's days settle for 90 days (the spec's freshness.settle): a count over them can still grow
-- when a late upload is re-fetched, so exact checks cover settled days only.

-- 1. Placeholder receiver callsigns (SOURCE-22): N0CALL, NOCALL, AB1CDE, exact. Days more than 90
--    days before the horizon are settled and must match exactly; the 90 days before it can still
--    grow with late uploads, so they are a register, not a pass/fail. Their sum is the spec's figure.
SELECT 'wspr.bronze', 'reporter N0CALL, NOCALL, AB1CDE, settled days (over 90 days before the horizon)', format('{} {} {}',
         toString(countIf(r = 'N0CALL')), toString(countIf(r = 'NOCALL')), toString(countIf(r = 'AB1CDE'))), '2127668 71003 30'
FROM (SELECT toString(reporter) r FROM wspr.bronze
      WHERE timestamp < {horizon:DateTime} - INTERVAL 90 DAY AND toString(reporter) IN ('N0CALL', 'NOCALL', 'AB1CDE'));
SELECT 'wspr.bronze', 'reporter N0CALL, NOCALL, AB1CDE, the 90 days before the horizon (settling)', format('{} {} {}',
         toString(countIf(r = 'N0CALL')), toString(countIf(r = 'NOCALL')), toString(countIf(r = 'AB1CDE'))), ''
FROM (SELECT toString(reporter) r FROM wspr.bronze
      WHERE timestamp >= {horizon:DateTime} - INTERVAL 90 DAY AND timestamp < {horizon:DateTime}
        AND toString(reporter) IN ('N0CALL', 'NOCALL', 'AB1CDE'));
