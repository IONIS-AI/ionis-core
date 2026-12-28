-- wspr.opportunity (docs/spec/wspr.opportunity.yaml): the trials of the UTC days day_from to day_to, a
-- stated, deterministic query over its silver inputs, never a stored table. The extract (E2) runs it,
-- with the inputs' databases (wd_db: the WsprDaemon spots and noise; ev_db: wspr.transmission_evidence;
-- silver_db: wspr.silver, for tx_code; link_db: wspr.wsprdaemon_link; station_db: station.device;
-- dm_db: the gap register) and the
-- register build it names (build_id), and materialises what it selects.
--
-- RULE-1: a trial is a receiver-segment with a noise row whose two-minute interval overlaps the
-- transmission window (an off-grid row at 12:03 overlaps 12:02 and 12:04) and a 2-minute-mode
-- transmission starting on its cycle, decoded by another callsign (names upper-cased and cut at the
-- first '/', '-' or '_'), in a cycle the register build covers with both WsprDaemon feeds observed or
-- partial and neither a gap. RULE-2: the state, read in order: another receiver's ambiguous decode;
-- an accepted unambiguous spot of the target (decoded, snr the lowest by frequency_hz, tx_sign,
-- wd_band); a partial feed; a reject of the target that can belong to the trial (by the source's
-- reject contract, each mode on its own grid); an accepted ambiguous spot of the target
-- starting at the trial's time; otherwise not decoded. RULE-3: nothing reads WSPRnet's minutes 0-9.
-- RULE-4: evidence_receivers (other callsigns, each once) and crowding are counted, nothing is
-- qualified; crowding is the device's decodes in the cycle less the target's own of the transmission.
-- RULE-5: rx_device by the receiver's names and its square; rx_generation from the device's other
-- decodes in the hour. RULE-6: tx_code, tx_grid and tx_power_dbm from the transmission's decodes by
-- other receivers on its whole key (tx_call, time, band, segment, mode), one value or NULL, so a
-- decoded and a missed trial resolve them alike. RULE-7: nothing is read outside the split, the UTC
-- days split_from to split_to that hold day_from to day_to.
WITH
    {day_from:Date} AS d0, {day_to:Date} AS d1,
    toDateTime(d0, 'UTC') AS t0, toDateTime(d1, 'UTC') + INTERVAL 1 DAY AS t1,
    toDateTime({split_from:Date}, 'UTC') AS s0, toDateTime({split_to:Date}, 'UTC') + INTERVAL 1 DAY AS s1,
    -- RULE-7: the days must lie inside the split, checked before any row is read
    (SELECT throwIf({day_from:Date} < {split_from:Date} OR {day_to:Date} > {split_to:Date} OR {day_from:Date} > {day_to:Date},
                    'day_from to day_to must lie inside the split')) AS split_ok,
    -- wspr.transmission_evidence RULE-2's names that are no station: a placeholder, or multi-field that hour
    x -> upper(replaceRegexpOne(x, '[-_].*$', '')) IN ('N0CALL', 'NOCALL', 'AB1CDE', 'SWL', 'TEST', 'AUTO',
            'KIWISDR', 'SDRNXZ', 'SWLNXZ', 'NA00SDR', 'NA001SWL', 'NA001SDR', 'NA02SDR') AS placeholder,
    x -> upper(replaceRegexpOne(x, '[/_-].*$', '')) AS base,
    covered AS
    (   -- per cycle, the worst state of each WsprDaemon feed's intervals overlapping it (3 gap, 2 partial, 1 observed)
        SELECT c AS cycle,
               maxIf(sev, feed = 'wsprdaemon_spots') AS spots, maxIf(sev, feed = 'wsprdaemon_noise') AS noise
        FROM
        (
            SELECT feed, multiIf(state = 'gap', 3, state = 'partial', 2, 1) AS sev,
                   arrayJoin(arrayMap(i -> toStartOfInterval(greatest(start, t0), INTERVAL 2 MINUTE) + i * 120,
                       range(toUInt32(intDiv(dateDiff('second', toStartOfInterval(greatest(start, t0), INTERVAL 2 MINUTE),
                                                      least(end, t1)) + 119, 120))))) AS c
            FROM {dm_db:Identifier}.gap_register
            WHERE build_id = {build_id:UInt32} AND feed IN ('wsprdaemon_spots', 'wsprdaemon_noise') AND start < t1 AND end > t0
        )
        WHERE c < t1
        GROUP BY c
    ),
    listening AS
    (   -- the receiver-segments with a noise row overlapping each cycle
        SELECT rx_sign, rx_id, band, segment, c AS cycle,
               if(uniqExact(sq) = 1, any(sq), '') AS square   -- the receiver's one square there, else none
        FROM
        (
            SELECT toString(rx_sign) AS rx_sign, toString(rx_id) AS rx_id, band, segment, toString(ifNull(rx_grid, '')) AS sq,
                   arrayJoin(if(toMinute(time) % 2 = 0, [time], [time - 60, time + 60])) AS c
            FROM {wd_db:Identifier}.wsprdaemon_noise_silver
            WHERE time >= t0 - 60 AND time < t1 + 60 AND time >= s0 AND time < s1
        )
        WHERE c >= t0 AND c < t1
        GROUP BY rx_sign, rx_id, band, segment, c
    ),
    spots AS
    (   -- the target's accepted spots, per transmission
        SELECT toString(rx_sign) AS rx_sign, toString(rx_id) AS rx_id, toString(tx_call) AS tx_call, time, band, segment,
               toString(mode) AS mode,
               countIf(NOT mode_ambiguous) > 0 AS clean,
               argMinIf(snr, (frequency_hz, tx_sign, wd_band), NOT mode_ambiguous) AS best_snr
        FROM {wd_db:Identifier}.wsprdaemon_silver
        WHERE time >= t0 AND time < t1
        GROUP BY ALL
    ),
    ambiguous AS
    (   -- the target's accepted ambiguous spots: every 2-minute mode starting at their time
        SELECT DISTINCT toString(rx_sign) AS rx_sign, toString(rx_id) AS rx_id, toString(tx_call) AS tx_call, time, band,
               toString(segment) AS segment, true AS any
        FROM {wd_db:Identifier}.wsprdaemon_silver
        WHERE time >= t0 AND time < t1 AND mode_ambiguous
    ),
    (m, x) -> multiIf(x IN ('WSPR-2', 'FST4W-120'), m % 2 = 0, x = 'FST4W-300', m % 5 = 0,
                      x IN ('WSPR-15', 'FST4W-900'), m % 15 = 0, m % 30 = 0) AS on_grid,
    rejects AS
    (   -- wspr.wsprdaemon_silver's reject contract: an ambiguous reject is every mode that can start at its
        -- minute; one with no mode, or off its mode's grid, or ambiguous where no mode starts at its minute,
        -- every mode of the cycle holding the minute (whole); otherwise its own mode at its time
        SELECT rx_sign, rx_id, tx_call, band, segment, cycle,
               max(length(at_modes) = 0) AS whole, groupUniqArrayArray(arrayMap(x -> (time, x), at_modes)) AS timed
        FROM
        (
            SELECT toString(rx_sign) AS rx_sign, toString(rx_id) AS rx_id, toString(tx_call) AS tx_call, band,
                   toString(segment) AS segment, cycle, time,
                   multiIf(mode IS NULL, [],
                           mode_ambiguous, arrayFilter(x -> on_grid(toMinute(time), x),
                                                       ['WSPR-2', 'WSPR-15', 'FST4W-120', 'FST4W-300', 'FST4W-900', 'FST4W-1800']),
                           on_grid(toMinute(time), toString(assumeNotNull(mode))), [toString(assumeNotNull(mode))], []) AS at_modes
            FROM {wd_db:Identifier}.wsprdaemon_silver_rejects
            WHERE cycle >= t0 AND cycle < t1
        )
        GROUP BY rx_sign, rx_id, tx_call, band, segment, cycle
    ),
    crowd AS
    (   -- the device's (the receiver at its square) accepted decodes per band, segment and cycle
        SELECT toString(rx_sign) AS rx_sign, toString(rx_id) AS rx_id, toString(rx_grid) AS square, band, toString(segment) AS segment,
               cycle, count() AS n
        FROM {wd_db:Identifier}.wsprdaemon_silver
        WHERE time >= t0 AND time < t1
        GROUP BY ALL
    ),
    generation AS
    (   -- the device's known decoder generations in the hour, per decoder side, with their decode counts
        SELECT toString(rx_sign) AS rx_sign, toString(rx_id) AS rx_id, toString(rx_grid) AS square, toStartOfHour(time) AS hour,
               splitByChar('/', g)[2] AS side, sumMap(map(g, toUInt64(1))) AS gens
        FROM (SELECT rx_sign, rx_id, rx_grid, time, assumeNotNull(decoder_generation) AS g FROM {wd_db:Identifier}.wsprdaemon_silver
              WHERE time >= t0 AND time < t1 AND decoder_generation != 'unknown')
        GROUP BY ALL
    ),
    own AS
    (   -- the target's own decodes of a transmitter in a cycle, which crowding and the generation leave out
        SELECT toString(rx_sign) AS rx_sign, toString(rx_id) AS rx_id, toString(rx_grid) AS square, band, toString(segment) AS segment,
               cycle, toString(tx_call) AS tx_call, count() AS n
        FROM {wd_db:Identifier}.wsprdaemon_silver
        WHERE time >= t0 AND time < t1
        GROUP BY ALL
    ),
    own_gens AS
    (   -- the same, on every band and segment, for the generation: the device's decodes of the transmitter in the cycle
        SELECT toString(rx_sign) AS rx_sign, toString(rx_id) AS rx_id, toString(rx_grid) AS square, cycle, toString(tx_call) AS tx_call,
               sumMap(map(assumeNotNull(decoder_generation), toUInt64(1))) AS gens
        FROM {wd_db:Identifier}.wsprdaemon_silver
        WHERE time >= t0 AND time < t1 AND decoder_generation != 'unknown'
        GROUP BY ALL
    ),
    attrs AS
    (   -- each transmission's decodes by name, by the receivers wspr.transmission_evidence counts (its RULE-1
        -- and -2): WSPRnet's reporting view with its code, grid and power, a row wspr.wsprdaemon_link selects
        -- under that WsprDaemon row's key, another's segment from its frequency (an MHz 80 m or 60 m one none);
        -- WsprDaemon's with grid and power (no code; a hashed transmitter's grid and power are not its own)
        SELECT tx_call, time, band, segment, mode, groupUniqArray((b, code, grid, pwr)) AS by_name
        FROM
        (
            SELECT if(l.linked, l.tx_call, toString(s.tx_call)) AS tx_call, if(l.linked, l.time, s.timestamp) AS time,
                   if(l.linked, l.band, s.band) AS band,
                   if(l.linked, l.segment, multiIf(s.band = 103 AND s.frequency_hz >= 3582000, 'eu',
                                                   s.band = 104 AND s.frequency_hz >= 5327000, 'eu', 'main')) AS segment,
                   if(l.linked, l.mode, toString(s.mode)) AS mode, base(toString(s.rx_call)) AS b, s.tx_code AS code,
                   nullIf(replaceAll(toString(s.tx_grid), '\0', ''), '') AS grid, toNullable(s.power_dbm) AS pwr
            FROM
            (
                SELECT spot_id, timestamp, tx_call, band, frequency_hz, frequency_precision, mode, rx_call, tx_code, tx_grid, power_dbm
                FROM {silver_db:Identifier}.silver
                WHERE timestamp >= t0 AND timestamp < t1 AND in_reporting_view AND NOT placeholder_receiver AND NOT receiver_multi_field
            ) AS s
            ALL LEFT JOIN
            (
                SELECT assumeNotNull(k.spot_id) AS spot_id, true AS linked, w.time AS time, toString(w.tx_call) AS tx_call,
                       w.band AS band, toString(w.segment) AS segment, toString(w.mode) AS mode
                FROM {link_db:Identifier}.wsprdaemon_link AS k
                ALL INNER JOIN {wd_db:Identifier}.wsprdaemon_silver AS w USING (time, rx_sign, rx_id, tx_sign, wd_band)
                WHERE k.link = 'selected' AND k.time >= t0 AND k.time < t1 AND w.time >= t0 AND w.time < t1
            ) AS l ON s.spot_id = l.spot_id
            WHERE (l.linked OR NOT (s.frequency_precision = 'MHz' AND s.band IN (103, 104))) AND mode IN ('WSPR-2', 'FST4W-120')
            UNION ALL
            SELECT toString(tx_call), time, band, toString(segment), toString(mode), base(toString(rx_sign)),
                   CAST(NULL, 'Nullable(UInt32)'), nullIf(replaceAll(toString(tx_grid), '\0', ''), ''), toNullable(power_dbm)
            FROM {wd_db:Identifier}.wsprdaemon_silver
            WHERE time >= t0 AND time < t1 AND NOT tx_hashed AND mode IN ('WSPR-2', 'FST4W-120')
              AND NOT placeholder(toString(rx_sign))
              AND (toString(rx_sign), toStartOfHour(time)) NOT IN
                  (SELECT DISTINCT toString(rx_call), toStartOfHour(timestamp) FROM {silver_db:Identifier}.silver
                   WHERE receiver_multi_field AND timestamp >= t0 AND timestamp < t1)
        )
        GROUP BY ALL
    ),
    -- the one value of a field among the decodes by names other than the target's, else NULL
    (v) -> if(length(v) = 1, v[1], NULL) AS one,
    (by_name, rx) -> arrayFilter(x -> x.1 != base(rx), by_name) AS others,
    (v) -> arrayDistinct(arrayFilter(x -> isNotNull(x), v)) AS known,
    devices AS
    (   -- station.device's latest version, by the device's names and its site's square
        SELECT d.rx_sign AS rx_sign, d.rx_id AS rx_id, toString(s.square) AS square,
               if(uniqExact(d.device_id) = 1, any(d.device_id), 0) AS device_id
        FROM {station_db:Identifier}.device AS d
        ALL INNER JOIN {station_db:Identifier}.site AS s ON s.site_id = d.site_id AND s.registry_version = d.registry_version
        WHERE d.registry_version = (SELECT max(registry_version) FROM {station_db:Identifier}.device WHERE split_ok = 0)
        GROUP BY d.rx_sign, d.rx_id, s.square
    )
SELECT t.cycle AS cycle, CAST(t.rx_sign, 'String') AS rx_sign, CAST(t.rx_id, 'String') AS rx_id, nullIf(d.device_id, 0) AS rx_device,
       CAST(nullIf(t.square, ''), 'Nullable(String)') AS rx_grid, t.band AS band,
       CAST(t.segment, 'Enum8(\'main\' = 1, \'eu\' = 2)') AS segment, CAST(t.tx_call, 'String') AS tx_call,
       CAST(one(known(arrayMap(x -> x.2, others(k.by_name, t.rx_sign)))), 'Nullable(UInt32)') AS tx_code,
       CAST(one(known(arrayMap(x -> x.3, others(k.by_name, t.rx_sign)))), 'Nullable(String)') AS tx_grid,
       CAST(one(known(arrayMap(x -> x.4, others(k.by_name, t.rx_sign)))), 'Nullable(Int8)') AS tx_power_dbm,
       CAST(t.mode, 'Enum8(\'WSPR-2\' = 1, \'FST4W-120\' = 2)') AS mode,
       CAST(multiIf(t.other_ambiguous, 'unknown', s.clean, 'decoded', t.partial OR r.whole OR has(r.timed, (t.time, t.mode)) OR a.any,
                    'unknown', 'not_decoded'), 'Enum8(\'decoded\' = 1, \'not_decoded\' = 2, \'unknown\' = 3)') AS state,
       toLowCardinality(multiIf(t.other_ambiguous, 'ambiguous mode', s.clean, '', t.partial, 'feed partial',
               r.whole OR has(r.timed, (t.time, t.mode)), 'rejected spot', a.any, 'ambiguous mode', '')) AS unknown_reason,
       if(NOT t.other_ambiguous AND s.clean, toNullable(s.best_snr), NULL) AS snr,
       t.evidence_receivers AS evidence_receivers, toUInt16(c.n - o.n) AS crowding,
       toLowCardinality(ifNull(one(arrayFilter(x -> g.gens[x] > og.gens[x], mapKeys(g.gens))), 'unknown')) AS rx_generation
FROM
(
    SELECT l.cycle AS cycle, l.rx_sign AS rx_sign, l.rx_id AS rx_id, l.square AS square, l.band AS band, toString(l.segment) AS segment,
           toString(e.tx_call) AS tx_call, e.time AS time, toString(e.mode) AS mode,
           toUInt16(length(arrayDistinct(arrayFilter(x -> x != base(l.rx_sign), arrayMap(x -> base(x), e.receivers))))) AS evidence_receivers,
           length(arrayFilter(x -> base(x) != base(l.rx_sign), e.ambiguous_receivers)) > 0 AS other_ambiguous,
           v.spots = 2 OR v.noise = 2 AS partial
    FROM listening AS l
    ALL INNER JOIN {ev_db:Identifier}.transmission_evidence AS e
        ON e.cycle = l.cycle AND e.band = l.band AND e.segment = l.segment
    ALL INNER JOIN covered AS v ON v.cycle = l.cycle
    WHERE e.cycle >= t0 AND e.cycle < t1 AND e.mode IN ('WSPR-2', 'FST4W-120') AND e.time = e.cycle
      AND v.spots IN (1, 2) AND v.noise IN (1, 2) AND evidence_receivers > 0
) AS t
ALL LEFT JOIN spots AS s
    ON s.rx_sign = t.rx_sign AND s.rx_id = t.rx_id AND s.tx_call = t.tx_call AND s.time = t.time AND s.band = t.band
   AND toString(s.segment) = t.segment AND s.mode = t.mode
ALL LEFT JOIN ambiguous AS a
    ON a.rx_sign = t.rx_sign AND a.rx_id = t.rx_id AND a.tx_call = t.tx_call AND a.time = t.time AND a.band = t.band
   AND a.segment = t.segment
ALL LEFT JOIN rejects AS r
    ON r.rx_sign = t.rx_sign AND r.rx_id = t.rx_id AND r.tx_call = t.tx_call AND r.band = t.band
   AND r.segment = t.segment AND r.cycle = t.cycle
ALL LEFT JOIN crowd AS c
    ON c.rx_sign = t.rx_sign AND c.rx_id = t.rx_id AND c.square = t.square AND c.band = t.band AND c.segment = t.segment AND c.cycle = t.cycle
ALL LEFT JOIN own AS o
    ON o.rx_sign = t.rx_sign AND o.rx_id = t.rx_id AND o.square = t.square AND o.band = t.band AND o.segment = t.segment
   AND o.cycle = t.cycle AND o.tx_call = t.tx_call
ALL LEFT JOIN own_gens AS og
    ON og.rx_sign = t.rx_sign AND og.rx_id = t.rx_id AND og.square = t.square AND og.cycle = t.cycle AND og.tx_call = t.tx_call
ALL LEFT JOIN generation AS g
    ON g.rx_sign = t.rx_sign AND g.rx_id = t.rx_id AND g.square = t.square AND g.hour = toStartOfHour(t.cycle)
   AND g.side = if(t.mode = 'WSPR-2', 'wspr', 'fst4w')
ALL LEFT JOIN attrs AS k
    ON k.tx_call = t.tx_call AND k.time = t.time AND k.band = t.band AND k.segment = t.segment AND k.mode = t.mode
ALL LEFT JOIN devices AS d ON d.rx_sign = t.rx_sign AND d.rx_id = t.rx_id AND d.square = t.square
WHERE split_ok = 0
SETTINGS join_use_nulls = 0, join_algorithm = 'default'
