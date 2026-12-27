-- wspr.opportunity, the trials query (its spec's reconciliation), on the sample day against the latest
-- gap register build. Format: see run.sh. The eligible-spot count is the spec's sentence read
-- directly: it reads no gap, so the day must be observed whole by both feeds and hold rows (checked first).
WITH toDateTime({sample_day:Date}, 'UTC') AS d0, d0 + INTERVAL 1 DAY AS d1,
     r AS (SELECT feed, state, greatest(start, d0) AS a, least(end, d1) AS b FROM data_mgmt.gap_register
           WHERE build_id = {build_id:UInt32} AND feed IN ('wsprdaemon_spots', 'wsprdaemon_noise') AND substream = ''
             AND start < d1 AND end > d0)
SELECT 'wspr.opportunity', 'sample day: register seconds observed (spots, noise); intervals not observed; noise rows; spots; evidence rows',
       format('{} {}; {}; {} {} {}',
         toString((SELECT sumIf(dateDiff('second', a, b), feed = 'wsprdaemon_spots' AND state = 'observed') FROM r)),
         toString((SELECT sumIf(dateDiff('second', a, b), feed = 'wsprdaemon_noise' AND state = 'observed') FROM r)),
         toString((SELECT countIf(state != 'observed') FROM r)),
         if((SELECT count() FROM wspr.wsprdaemon_noise_silver WHERE toDate(time) = {sample_day:Date}) > 0, 'some', 'none'),
         if((SELECT count() FROM wspr.wsprdaemon_silver WHERE toDate(time) = {sample_day:Date}) > 0, 'some', 'none'),
         if((SELECT count() FROM wspr.transmission_evidence WHERE toDate(cycle) = {sample_day:Date}) > 0, 'some', 'none')),
       '86400 86400; 0; some some some';

WITH t AS (
-- include: wspr.opportunity/opportunity.sql
    ),
    x -> upper(replaceRegexpOne(x, '[/_-].*$', '')) AS base
SELECT 'wspr.opportunity', 'sample day: decoded trials; eligible accepted spots (unambiguous 2-minute mode, even minute, decoded by another callsign, heard by a noise row)',
       toString((SELECT countIf(state = 'decoded') FROM t)),
       toString((SELECT uniqExact(s.rx_sign, s.rx_id, s.tx_call, s.time, s.band, s.segment, s.mode)
                 FROM wspr.wsprdaemon_silver AS s
                 ALL INNER JOIN wspr.transmission_evidence AS e ON e.tx_call = s.tx_call AND e.time = s.time AND e.band = s.band
                   AND e.segment = s.segment AND toString(e.mode) = toString(s.mode)
                 WHERE toDate(s.time) = {sample_day:Date} AND toDate(e.cycle) = {sample_day:Date} AND NOT s.mode_ambiguous
                   AND s.mode IN ('WSPR-2', 'FST4W-120') AND toMinute(s.time) % 2 = 0
                   AND length(arrayFilter(r -> base(r) != base(toString(s.rx_sign)), e.receivers)) > 0
                   AND length(arrayFilter(r -> base(r) != base(toString(s.rx_sign)), e.ambiguous_receivers)) = 0
                   AND (toString(s.rx_sign), toString(s.rx_id), s.band, toString(s.segment), s.time) IN
                       (SELECT toString(rx_sign), toString(rx_id), band, toString(segment), arrayJoin(if(toMinute(time) % 2 = 0, [time], [time - 60, time + 60]))
                        FROM wspr.wsprdaemon_noise_silver
                        WHERE time >= toDateTime({sample_day:Date}, 'UTC') - 60 AND time < toDateTime({sample_day:Date}, 'UTC') + INTERVAL 1 DAY + 60)));

WITH t AS (
-- include: wspr.opportunity/opportunity.sql
    )
SELECT 'wspr.opportunity', 'sample day: trial keys twice; trials with no noise row overlapping; trials with no state', format('{} {} {}',
         toString((SELECT count() FROM (SELECT cycle, rx_sign, rx_id, band, segment, tx_call, mode FROM t GROUP BY ALL HAVING count() > 1))),
         toString((SELECT count() FROM t WHERE (rx_sign, rx_id, band, CAST(segment, 'String'), cycle) NOT IN
                     (SELECT toString(rx_sign), toString(rx_id), band, toString(segment), arrayJoin(if(toMinute(time) % 2 = 0, [time], [time - 60, time + 60]))
                      FROM wspr.wsprdaemon_noise_silver
                      WHERE time >= toDateTime({sample_day:Date}, 'UTC') - 60 AND time < toDateTime({sample_day:Date}, 'UTC') + INTERVAL 1 DAY + 60))),
         toString((SELECT countIf(state IS NULL) FROM t))), '0 0 0';
