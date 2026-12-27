-- wspr.opportunity (docs/spec/wspr.opportunity.yaml): the trials of the UTC days day_from to day_to, a
-- stated, deterministic query over its silver inputs, never a stored table. The extract (E2) runs it,
-- with the inputs' databases (wd_db: the WsprDaemon spots and noise; ev_db: wspr.transmission_evidence;
-- silver_db: wspr.silver, for tx_code; station_db: station.device; dm_db: the gap register) and the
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
-- qualified. RULE-5: rx_device by the receiver's names and its square, tx_code, rx_generation.
WITH
    {day_from:Date} AS d0, {day_to:Date} AS d1,
    toDateTime(d0, 'UTC') AS t0, toDateTime(d1, 'UTC') + INTERVAL 1 DAY AS t1,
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
            WHERE time >= t0 - 60 AND time < t1 + 60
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
    (
        SELECT toString(rx_sign) AS rx_sign, toString(rx_id) AS rx_id, band, segment, cycle, count() AS n
        FROM {wd_db:Identifier}.wsprdaemon_silver
        WHERE time >= t0 AND time < t1
        GROUP BY ALL
    ),
    generation AS
    (   -- the target's decoder generation in the hour, per decoder side: one, or 'unknown'
        SELECT toString(rx_sign) AS rx_sign, toString(rx_id) AS rx_id, toStartOfHour(time) AS hour,
               splitByChar('/', g)[2] AS side, if(uniqExact(g) = 1, any(g), 'unknown') AS gen
        FROM (SELECT rx_sign, rx_id, time, assumeNotNull(decoder_generation) AS g FROM {wd_db:Identifier}.wsprdaemon_silver
              WHERE time >= t0 AND time < t1 AND decoder_generation != 'unknown')
        GROUP BY ALL
    ),
    codes AS
    (   -- one station code from the transmission's WSPRnet decodes, NULL where they disagree
        SELECT toString(tx_call) AS tx_call, timestamp AS time, band,
               if(uniqExact(assumeNotNull(tx_code)) = 1, any(tx_code), NULL) AS code
        FROM {silver_db:Identifier}.silver
        WHERE timestamp >= t0 AND timestamp < t1 AND in_reporting_view AND tx_code IS NOT NULL
        GROUP BY ALL
    ),
    devices AS
    (   -- station.device's latest version, by the device's names and its site's square
        SELECT d.rx_sign AS rx_sign, d.rx_id AS rx_id, toString(s.square) AS square,
               if(uniqExact(d.device_id) = 1, any(d.device_id), 0) AS device_id
        FROM {station_db:Identifier}.device AS d
        ALL INNER JOIN {station_db:Identifier}.site AS s ON s.site_id = d.site_id AND s.registry_version = d.registry_version
        WHERE d.registry_version = (SELECT max(registry_version) FROM {station_db:Identifier}.device)
        GROUP BY d.rx_sign, d.rx_id, s.square
    )
SELECT t.cycle AS cycle, CAST(t.rx_sign, 'String') AS rx_sign, CAST(t.rx_id, 'String') AS rx_id, nullIf(d.device_id, 0) AS rx_device, t.band AS band,
       CAST(t.segment, 'Enum8(\'main\' = 1, \'eu\' = 2)') AS segment, CAST(t.tx_call, 'String') AS tx_call, k.code AS tx_code,
       CAST(t.mode, 'Enum8(\'WSPR-2\' = 1, \'FST4W-120\' = 2)') AS mode,
       CAST(multiIf(t.other_ambiguous, 'unknown', s.clean, 'decoded', t.partial OR r.whole OR has(r.timed, (t.time, t.mode)) OR a.any,
                    'unknown', 'not_decoded'), 'Enum8(\'decoded\' = 1, \'not_decoded\' = 2, \'unknown\' = 3)') AS state,
       toLowCardinality(multiIf(t.other_ambiguous, 'ambiguous mode', s.clean, '', t.partial, 'feed partial',
               r.whole OR has(r.timed, (t.time, t.mode)), 'rejected spot', a.any, 'ambiguous mode', '')) AS unknown_reason,
       if(NOT t.other_ambiguous AND s.clean, toNullable(s.best_snr), NULL) AS snr,
       t.evidence_receivers AS evidence_receivers, toUInt16(c.n) AS crowding,
       toLowCardinality(if(g.gen = '', 'unknown', g.gen)) AS rx_generation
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
    ON c.rx_sign = t.rx_sign AND c.rx_id = t.rx_id AND c.band = t.band AND toString(c.segment) = t.segment AND c.cycle = t.cycle
ALL LEFT JOIN generation AS g
    ON g.rx_sign = t.rx_sign AND g.rx_id = t.rx_id AND g.hour = toStartOfHour(t.cycle)
   AND g.side = if(t.mode = 'WSPR-2', 'wspr', 'fst4w')
ALL LEFT JOIN codes AS k ON k.tx_call = t.tx_call AND k.time = t.time AND k.band = t.band
ALL LEFT JOIN devices AS d ON d.rx_sign = t.rx_sign AND d.rx_id = t.rx_id AND d.square = t.square
SETTINGS join_use_nulls = 0, join_algorithm = 'default'
