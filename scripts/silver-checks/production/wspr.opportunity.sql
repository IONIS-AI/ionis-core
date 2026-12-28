-- wspr.opportunity, the trials query, on one sample day (run.sh runs it for each of OPP_DAYS) against
-- the latest gap register build. Format: see run.sh.
--
-- The trials are enumerated a second time, here, from the spec's rules (docs/spec/wspr.opportunity.yaml
-- RULE-1, RULE-2, RULE-4) and not from the query: the candidates (each noise row's overlapped cycles,
-- each transmission another callsign decoded, each cycle the register covers with neither feed a gap),
-- then each candidate's state and reason in the spec's order, its snr and evidence_receivers. The two
-- sets are compared by count and by a hash of every trial's key, state, reason, snr and
-- evidence_receivers, so a trial missing from either side, or one with another state, is a DIFF; the
-- per-state counts show where. The day must have noise, spots and evidence rows and a register that
-- covers it (checked first); which states and reasons it holds is shown.

-- per sample day
-- Preflight: the inputs are there, and the register build's intervals tile the whole day for each feed
-- (start at its start, end at its end, each beginning where the one before ends: no hole, no overlap).
WITH toDateTime({sample_day:Date}, 'UTC') AS d0, d0 + INTERVAL 1 DAY AS d1,
     r AS (SELECT toString(feed) AS feed, greatest(start, d0) AS a, least(end, d1) AS b FROM data_mgmt.gap_register
           WHERE build_id = {build_id:UInt32} AND feed IN ('wsprdaemon_spots', 'wsprdaemon_noise') AND substream = ''
             AND start < d1 AND end > d0),
     f -> (SELECT if(length(x) > 0 AND x[1].1 = d0 AND x[-1].2 = d1
                     AND arrayAll((p, q) -> p.2 = q.1, arrayPopBack(x), arrayPopFront(x)), 'tiled', 'not tiled')
           FROM (SELECT arraySort(groupArray((a, b))) AS x FROM r WHERE feed = f)) AS tiled
SELECT 'wspr.opportunity', concat({sample_day:String}, ': register over the day (spots, noise); noise rows; spots; evidence rows'),
       format('{} {}; {} {} {}',
         tiled('wsprdaemon_spots'), tiled('wsprdaemon_noise'),
         if((SELECT count() FROM wspr.wsprdaemon_noise_silver WHERE toDate(time) = {sample_day:Date}) > 0, 'some', 'none'),
         if((SELECT count() FROM wspr.wsprdaemon_silver WHERE toDate(time) = {sample_day:Date}) > 0, 'some', 'none'),
         if((SELECT count() FROM wspr.transmission_evidence WHERE toDate(cycle) = {sample_day:Date}) > 0, 'some', 'none')),
       'tiled tiled; some some some';

-- What the register holds on the day: cycles with no trial (a gap, or not covered), cycles partial.
WITH toDateTime({sample_day:Date}, 'UTC') AS d0, d0 + INTERVAL 1 DAY AS d1
SELECT 'wspr.opportunity', concat({sample_day:String}, ': cycles the register makes no trial in (a gap or uncovered); cycles partial'),
       format('{}; {}', toString(countIf(NOT ok)), toString(countIf(ok AND part))), ''
FROM
(
    SELECT c.c AS c,
           countIf(r.feed = 'wsprdaemon_spots') > 0 AND countIf(r.feed = 'wsprdaemon_noise') > 0 AND countIf(r.state = 'gap') = 0 AS ok,
           countIf(r.state = 'partial') > 0 AS part
    FROM (SELECT arrayJoin(arrayMap(i -> d0 + i * 120, range(720))) AS c) AS c
    LEFT JOIN (SELECT toString(feed) AS feed, toString(state) AS state, start, end FROM data_mgmt.gap_register
               WHERE build_id = {build_id:UInt32} AND feed IN ('wsprdaemon_spots', 'wsprdaemon_noise') AND substream = ''
                 AND start < d1 AND end > d0) AS r
        ON r.start < c.c + 120 AND r.end > c.c
    GROUP BY c.c
);

-- The two enumerations.
WITH t AS (
-- include: wspr.opportunity/opportunity.sql
    ),
    toDateTime({sample_day:Date}, 'UTC') AS d0, d0 + INTERVAL 1 DAY AS d1,
    x -> upper(replaceRegexpOne(x, '[/_-].*$', '')) AS base,
    -- a mode's grid: the minutes it can start on (wspr.wsprdaemon_silver's mode contract)
    (m, x) -> (x IN ('WSPR-2', 'FST4W-120') AND m % 2 = 0) OR (x = 'FST4W-300' AND m % 5 = 0)
              OR (x IN ('WSPR-15', 'FST4W-900') AND m % 15 = 0) OR (x = 'FST4W-1800' AND m % 30 = 0) AS starts_at,
    -- RULE-1: a cycle with a trial is one each feed's register covers, neither a gap; partial if either is
    reg AS
    (
        SELECT c.c AS cycle, countIf(r.state = 'partial') > 0 AS partial
        FROM (SELECT arrayJoin(arrayMap(i -> d0 + i * 120, range(720))) AS c) AS c
        INNER JOIN (SELECT toString(feed) AS feed, toString(state) AS state, start, end FROM data_mgmt.gap_register
                    WHERE build_id = {build_id:UInt32} AND feed IN ('wsprdaemon_spots', 'wsprdaemon_noise') AND substream = ''
                      AND start < d1 AND end > d0) AS r
            ON r.start < c.c + 120 AND r.end > c.c
        GROUP BY c.c
        HAVING countIf(r.feed = 'wsprdaemon_spots') > 0 AND countIf(r.feed = 'wsprdaemon_noise') > 0 AND countIf(r.state = 'gap') = 0
    ),
    -- RULE-1: a noise row's two minutes overlap the cycles starting less than two minutes either side of it
    heard AS
    (
        SELECT DISTINCT toString(rx_sign) AS rx_sign, toString(rx_id) AS rx_id, band, toString(segment) AS segment, c AS cycle
        FROM
        (
            SELECT rx_sign, rx_id, band, segment, time,
                   arrayJoin(arrayFilter(c -> c > time - 120 AND c < time + 120,
                       [toStartOfInterval(time, INTERVAL 2 MINUTE) - 120, toStartOfInterval(time, INTERVAL 2 MINUTE),
                        toStartOfInterval(time, INTERVAL 2 MINUTE) + 120])) AS c
            FROM wspr.wsprdaemon_noise_silver
            WHERE time >= d0 - 120 AND time < d1 + 120
        )
        WHERE c >= d0 AND c < d1
    ),
    cand AS
    (
        SELECT h.rx_sign AS rx_sign, h.rx_id AS rx_id, h.band AS band, h.segment AS segment, h.cycle AS cycle,
               toString(e.tx_call) AS tx_call, toString(e.mode) AS mode, e.time AS time,
               toUInt16(length(arrayDistinct(arrayMap(x -> base(x), arrayFilter(x -> base(x) != base(h.rx_sign), e.receivers))))) AS ev,
               arrayExists(x -> base(x) != base(h.rx_sign), e.ambiguous_receivers) AS other_ambiguous, g.partial AS partial
        FROM heard AS h
        INNER JOIN (SELECT * FROM wspr.transmission_evidence WHERE cycle >= d0 AND cycle < d1
                    AND toString(mode) IN ('WSPR-2', 'FST4W-120') AND time = cycle) AS e
            ON e.cycle = h.cycle AND e.band = h.band AND toString(e.segment) = h.segment
        INNER JOIN reg AS g ON g.cycle = h.cycle
        WHERE ev > 0
    ),
    -- RULE-2's readings of the target's own rows
    clean AS
    (
        SELECT toString(rx_sign) AS rx_sign, toString(rx_id) AS rx_id, toString(tx_call) AS tx_call, time, band,
               toString(segment) AS segment, toString(mode) AS mode, argMin(snr, (frequency_hz, tx_sign, wd_band)) AS snr
        FROM wspr.wsprdaemon_silver
        WHERE time >= d0 AND time < d1 AND NOT mode_ambiguous
        GROUP BY ALL
    ),
    own_ambiguous AS
    (
        SELECT DISTINCT toString(rx_sign) AS rx_sign, toString(rx_id) AS rx_id, toString(tx_call) AS tx_call, time, band,
               toString(segment) AS segment
        FROM wspr.wsprdaemon_silver
        WHERE time >= d0 AND time < d1 AND mode_ambiguous
    ),
    rej AS
    (
        SELECT toString(rx_sign) AS rx_sign, toString(rx_id) AS rx_id, toString(tx_call) AS tx_call, band,
               toString(segment) AS segment, cycle, time, toString(ifNull(mode, '')) AS mode, mode IS NULL AS nomode,
               mode_ambiguous AS amb
        FROM wspr.wsprdaemon_silver_rejects
        WHERE cycle >= d0 AND cycle < d1
    ),
    any_mode AS (SELECT ['WSPR-2', 'WSPR-15', 'FST4W-120', 'FST4W-300', 'FST4W-900', 'FST4W-1800'] AS all_modes),
    hit AS
    (   -- the candidates a reject of the target can belong to: one with no mode, off its grid, or ambiguous
        -- where no mode starts at its minute holds its whole cycle; otherwise its time, its own mode or (ambiguous)
        -- every mode starting then
        SELECT DISTINCT k.rx_sign AS rx_sign, k.rx_id AS rx_id, k.band AS band, k.segment AS segment, k.cycle AS cycle,
               k.tx_call AS tx_call, k.mode AS mode
        FROM cand AS k
        INNER JOIN rej AS j ON j.rx_sign = k.rx_sign AND j.rx_id = k.rx_id AND j.tx_call = k.tx_call AND j.band = k.band
                           AND j.segment = k.segment AND j.cycle = k.cycle
        WHERE j.nomode
           OR (NOT j.amb AND NOT starts_at(toMinute(j.time), j.mode))
           OR (j.amb AND NOT arrayExists(x -> starts_at(toMinute(j.time), x), (SELECT all_modes FROM any_mode)))
           OR (j.time = k.time AND (j.amb OR j.mode = k.mode))
    ),
    want AS
    (
        SELECT k.cycle AS cycle, k.rx_sign AS rx_sign, k.rx_id AS rx_id, k.band AS band, k.segment AS segment, k.tx_call AS tx_call,
               k.mode AS mode, k.ev AS ev,
               multiIf(k.other_ambiguous, 'unknown', s.tx_call != '', 'decoded', k.partial, 'unknown', h.tx_call != '', 'unknown',
                       a.tx_call != '', 'unknown', 'not_decoded') AS state,
               multiIf(k.other_ambiguous, 'ambiguous mode', s.tx_call != '', '', k.partial, 'feed partial', h.tx_call != '', 'rejected spot',
                       a.tx_call != '', 'ambiguous mode', '') AS reason,
               if(state = 'decoded', toNullable(s.snr), NULL) AS snr
        FROM cand AS k
        LEFT JOIN clean AS s ON s.rx_sign = k.rx_sign AND s.rx_id = k.rx_id AND s.tx_call = k.tx_call AND s.time = k.time
                            AND s.band = k.band AND s.segment = k.segment AND s.mode = k.mode
        LEFT JOIN hit AS h ON h.rx_sign = k.rx_sign AND h.rx_id = k.rx_id AND h.tx_call = k.tx_call AND h.band = k.band
                          AND h.segment = k.segment AND h.cycle = k.cycle AND h.mode = k.mode
        LEFT JOIN own_ambiguous AS a ON a.rx_sign = k.rx_sign AND a.rx_id = k.rx_id AND a.tx_call = k.tx_call AND a.time = k.time
                                    AND a.band = k.band AND a.segment = k.segment
    ),
    -- one pass over each side: count and hash of (key, state, reason, snr, evidence_receivers), keys twice,
    -- and the count of each state and reason (a scalar subquery's columns come back as one flat tuple; a NULL snr is hashed as -1000, since
    -- cityHash64 of a NULL is NULL and sum would skip the trial)
    (SELECT (count(), sum(cityHash64(cycle, rx_sign, rx_id, band, CAST(segment, 'String'), tx_call, CAST(mode, 'String'),
                                     CAST(state, 'String'), CAST(unknown_reason, 'String'), ifNull(toInt16(snr), -1000),
                                     toUInt32(evidence_receivers))),
             count() - uniqExact(cycle, rx_sign, rx_id, band, segment, tx_call, mode),
             format('decoded {}, not_decoded {}, unknown/feed partial {}, unknown/rejected spot {}, unknown/ambiguous mode {}, other {}',
                    toString(countIf(state = 'decoded')), toString(countIf(state = 'not_decoded')),
                    toString(countIf(unknown_reason = 'feed partial')), toString(countIf(unknown_reason = 'rejected spot')),
                    toString(countIf(unknown_reason = 'ambiguous mode')),
                    toString(countIf(state = 'unknown' AND unknown_reason NOT IN ('feed partial', 'rejected spot', 'ambiguous mode')))))
     FROM t) AS q,
    (SELECT (count(), sum(cityHash64(cycle, rx_sign, rx_id, band, segment, tx_call, mode, state, reason, ifNull(toInt16(snr), -1000),
                                     toUInt32(ev))),
             format('decoded {}, not_decoded {}, unknown/feed partial {}, unknown/rejected spot {}, unknown/ambiguous mode {}, other {}',
                    toString(countIf(state = 'decoded')), toString(countIf(state = 'not_decoded')),
                    toString(countIf(reason = 'feed partial')), toString(countIf(reason = 'rejected spot')),
                    toString(countIf(reason = 'ambiguous mode')), '0'))
     FROM want) AS w
SELECT 'wspr.opportunity', x.1, x.2, x.3
FROM (SELECT arrayJoin([
        (concat({sample_day:String}, ': trials, count and hash of (key, state, reason, snr, evidence_receivers): query = enumeration'),
         ifNull(toString((q.1, q.2)), 'none'), ifNull(toString((w.1, w.2)), 'none')),
        (concat({sample_day:String}, ': trials by state and reason: query = enumeration'), ifNull(toString(q.4), 'none'), ifNull(toString(w.3), 'none')),
        (concat({sample_day:String}, ': trial keys twice in the query'), ifNull(toString(q.3), 'none'), '0')]) AS x)
SETTINGS join_use_nulls = 0, join_algorithm = 'default';
