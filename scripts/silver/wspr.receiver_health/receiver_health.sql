-- wspr.receiver_health (docs/spec/wspr.receiver_health.yaml): the DC4 receiver-health inputs of the UTC
-- days day_from to day_to, a stated, deterministic query over its silver inputs, never a stored table.
-- The extract (E2) runs it with the inputs' database (wd_db: wspr.wsprdaemon_noise_silver and
-- wspr.wsprdaemon_silver) and joins it to the trials. Raw inputs only: DC4's limits, the floor, the
-- censoring near it and the flat-floor detector are fitted in the folds (M2); noise is never added
-- to an SNR (G3ZIL's rules).
--
-- RULE-1: one row per receiver-segment and cycle a noise row overlaps (an off-grid row at 12:03
-- overlaps 12:02 and 12:04); the levels are the mean of the rows' non-NULL values, ov the largest.
-- RULE-2: the device's (rx_sign, rx_id at the cycle's square) accepted spots, any band: decodes_24h in [cycle - 24 h,
-- cycle + 24 h), dt_recent_n and dt_recent_median in [cycle - 1 h, cycle).
-- RULE-3: nothing is read outside the split, the UTC days split_from to split_to that hold day_from to
-- day_to: a window reaching past it is NULL, never counted from what it can see.
WITH
    {day_from:Date} AS d0, {day_to:Date} AS d1,
    toDateTime(d0, 'UTC') AS t0, toDateTime(d1, 'UTC') + INTERVAL 1 DAY AS t1,
    toDateTime({split_from:Date}, 'UTC') AS s0, toDateTime({split_to:Date}, 'UTC') + INTERVAL 1 DAY AS s1,
    -- the days must lie inside the split, checked before any row is read
    (SELECT throwIf({day_from:Date} < {split_from:Date} OR {day_to:Date} > {split_to:Date} OR {day_from:Date} > {day_to:Date},
                    'day_from to day_to must lie inside the split')) AS split_ok,
    cycles AS
    (
        SELECT rx_sign, rx_id, band, segment, c AS cycle, toUInt8(count()) AS noise_rows,
               if(uniqExact(sq) = 1, any(sq), '') AS square,   -- the receiver's one square there, else none
               avg(rms) AS rms_level, avg(c2) AS c2_level, max(o) AS ov
        FROM
        (
            SELECT toString(rx_sign) AS rx_sign, toString(rx_id) AS rx_id, band, toString(segment) AS segment,
                   toString(ifNull(rx_grid, '')) AS sq, toNullable(toFloat64(rms_level)) AS rms, toNullable(toFloat64(c2_level)) AS c2, ov AS o,
                   arrayJoin(if(toMinute(time) % 2 = 0, [time], [time - 60, time + 60])) AS c
            FROM {wd_db:Identifier}.wsprdaemon_noise_silver
            WHERE time >= t0 - 60 AND time < t1 + 60 AND time >= s0 AND time < s1
        )
        WHERE c >= t0 AND c < t1
        GROUP BY rx_sign, rx_id, band, segment, c
    ),
    timeline AS
    (   -- the device's cycles and spots on one time line (the device: the receiver at one square, as
        -- station.device); a spot counts 1, a cycle 0 and has no dt
        SELECT rx_sign, rx_id, square, band, segment, cycle, noise_rows, rms_level, c2_level, ov,
               toUInt32(cycle) AS ts, toUInt8(0) AS spot, CAST(NULL, 'Nullable(Float64)') AS dt
        FROM cycles
        UNION ALL
        SELECT toString(rx_sign), toString(rx_id), toString(rx_grid), 0, '', time, 0, NULL, NULL, NULL,
               toUInt32(time), toUInt8(1), toNullable(toFloat64(dt))
        FROM {wd_db:Identifier}.wsprdaemon_silver
        WHERE time >= t0 - INTERVAL 1 DAY AND time < t1 + INTERVAL 1 DAY AND time >= s0 AND time < s1
    )
SELECT cycle, CAST(rx_sign, 'String') AS rx_sign, CAST(rx_id, 'String') AS rx_id, band,
       CAST(segment, 'Enum8(\'main\' = 1, \'eu\' = 2)') AS segment, square, noise_rows, rms_level, c2_level, ov,
       if(square = '' OR cycle - INTERVAL 1 DAY < s0 OR cycle + INTERVAL 1 DAY > s1, NULL, toUInt32(d24)) AS decodes_24h,
       if(square = '' OR cycle - INTERVAL 1 HOUR < s0, NULL, toUInt32(n1h)) AS dt_recent_n,
       if(square = '' OR cycle - INTERVAL 1 HOUR < s0 OR n1h = 0, NULL, med) AS dt_recent_median
FROM
(
    SELECT *,
           sum(spot) OVER (PARTITION BY rx_sign, rx_id, square ORDER BY ts RANGE BETWEEN 86400 PRECEDING AND 86399 FOLLOWING) AS d24,
           sum(spot) OVER (PARTITION BY rx_sign, rx_id, square ORDER BY ts RANGE BETWEEN 3600 PRECEDING AND 1 PRECEDING) AS n1h,
           quantileExactInclusive(0.5)(dt) OVER (PARTITION BY rx_sign, rx_id, square ORDER BY ts RANGE BETWEEN 3600 PRECEDING AND 1 PRECEDING) AS med
    FROM timeline
)
WHERE spot = 0 AND split_ok = 0
