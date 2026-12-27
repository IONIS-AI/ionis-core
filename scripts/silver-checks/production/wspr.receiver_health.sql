-- wspr.receiver_health, the health-inputs query (its spec's reconciliation), on the sample day.
-- Format: see run.sh. Every receiver-segment and cycle a noise row overlaps is exactly one row; and on
-- 200 sampled rows, decodes_24h, dt_recent_n and dt_recent_median equal a direct count over the device's
-- spots (rx_sign, rx_id at the row's square).
WITH h AS (
-- include: wspr.receiver_health/receiver_health.sql
    ),
    k AS (SELECT DISTINCT toString(rx_sign) AS rx_sign, toString(rx_id) AS rx_id, band, toString(segment) AS segment, c AS cycle
          FROM wspr.wsprdaemon_noise_silver
          ARRAY JOIN if(toMinute(time) % 2 = 0, [time], [time - 60, time + 60]) AS c
          WHERE time >= toDateTime({sample_day:Date}, 'UTC') - 60 AND time < toDateTime({sample_day:Date}, 'UTC') + INTERVAL 1 DAY + 60
            AND toDate(c) = {sample_day:Date})
SELECT 'wspr.receiver_health', 'sample day: rows; noise keys; keys twice; rows of no noise key', format('{} {} {} {}',
         toString((SELECT count() FROM h)), toString((SELECT count() FROM k)),
         toString((SELECT count() FROM (SELECT rx_sign, rx_id, band, segment, cycle FROM h GROUP BY ALL HAVING count() > 1))),
         toString((SELECT count() FROM h WHERE (rx_sign, rx_id, band, CAST(segment, 'String'), cycle) NOT IN (SELECT * FROM k)))),
       format('{} {} 0 0', toString((SELECT count() FROM k)), toString((SELECT count() FROM k)));
SELECT 'wspr.receiver_health', 'sample day: noise rows; spots', format('{} {}',
         if((SELECT count() FROM wspr.wsprdaemon_noise_silver WHERE toDate(time) = {sample_day:Date}) > 0, 'some', 'none'),
         if((SELECT count() FROM wspr.wsprdaemon_silver WHERE toDate(time) = {sample_day:Date}) > 0, 'some', 'none')), 'some some';

WITH h AS (
-- include: wspr.receiver_health/receiver_health.sql
    ),
    sample AS (SELECT * FROM h WHERE square != '' ORDER BY cityHash64(rx_sign, rx_id, band, segment, cycle) LIMIT 200)
SELECT 'wspr.receiver_health', 'sample day, 200 rows (fewer is a difference): decodes_24h, dt_recent_n, dt_recent_median differing from a direct count',
       format('{} rows; {} {} {}', toString(count()), toString(countIf(decodes_24h IS NULL OR d24 != decodes_24h)), toString(countIf(dt_recent_n IS NULL OR n1h != dt_recent_n)),
              toString(countIf(NOT (dt_recent_median IS NULL AND med IS NULL) AND abs(ifNull(med, 999) - ifNull(dt_recent_median, 999)) > 1e-9))), '200 rows; 0 0 0'
FROM
(
    SELECT s.decodes_24h, s.dt_recent_n, s.dt_recent_median,
           countIf(w.time >= s.cycle - INTERVAL 1 DAY AND w.time < s.cycle + INTERVAL 1 DAY) AS d24,
           countIf(w.time >= s.cycle - INTERVAL 1 HOUR AND w.time < s.cycle) AS n1h,
           if(n1h = 0, NULL, quantileExactInclusiveIf(0.5)(toFloat64(w.dt), w.time >= s.cycle - INTERVAL 1 HOUR AND w.time < s.cycle)) AS med
    FROM sample AS s
    ALL LEFT JOIN (SELECT toString(rx_sign) AS rx_sign, toString(rx_id) AS rx_id, toString(rx_grid) AS square, time, dt
                   FROM wspr.wsprdaemon_silver
                   WHERE time >= toDateTime({sample_day:Date}, 'UTC') - INTERVAL 1 DAY AND time < toDateTime({sample_day:Date}, 'UTC') + INTERVAL 2 DAY) AS w
      ON w.rx_sign = s.rx_sign AND w.rx_id = s.rx_id AND w.square = s.square
    GROUP BY s.cycle, s.rx_sign, s.rx_id, s.band, s.segment, s.decodes_24h, s.dt_recent_n, s.dt_recent_median
);
