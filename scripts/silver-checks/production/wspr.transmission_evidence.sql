-- wspr.transmission_evidence against wspr.silver and wspr.wsprdaemon_silver (its spec's
-- reconciliation). The whole table: no key twice, receivers well formed, every day
-- from 2020 with input rows built. The sample day: the decodes derived here from the spec's RULE-1 and RULE-2,
-- independently of the build's query, over the current silver; the evidence's (key, receiver, source,
-- ambiguity) set exactly theirs (count and hash), and they hold every input row that is evidence. Format: see run.sh.
SELECT 'wspr.transmission_evidence', 'keys twice', toString(count()), '0'
FROM (SELECT time, cycle, tx_call, band, segment, mode FROM wspr.transmission_evidence GROUP BY ALL HAVING count() > 1);
SELECT 'wspr.transmission_evidence', 'rows with receivers malformed (counts, order, a source each; ambiguous_receivers a sorted subset)',
       toString(countIf(n_receivers != length(receivers) OR length(receiver_sources) != n_receivers OR n_receivers = 0
                        OR receivers != arraySort(arrayDistinct(receivers))
                        OR NOT hasAll(receivers, ambiguous_receivers) OR ambiguous_receivers != arraySort(arrayDistinct(ambiguous_receivers)))), '0'
FROM wspr.transmission_evidence;
WITH (SELECT groupUniqArray(toDate(time)) FROM wspr.transmission_evidence) AS have
SELECT 'wspr.transmission_evidence', 'days from 2020 with input rows (WsprDaemon, or WSPR in the reporting view) and no evidence (first 20)',
       if(count() = 0, 'none', concat(toString(count()), ': ', arrayStringConcat(arraySlice(arraySort(groupArray(toString(d))), 1, 20), ','))), 'none'
FROM (SELECT DISTINCT toDate(time) AS d FROM wspr.wsprdaemon_silver
      UNION DISTINCT SELECT DISTINCT toDate(timestamp) FROM wspr.silver WHERE timestamp >= '2020-01-01 00:00:00' AND in_reporting_view)
WHERE NOT has(have, d);

-- per sample day
SELECT 'wspr.transmission_evidence', concat({sample_day:String}, ': evidence rows; WsprDaemon silver rows; WSPR silver rows'), format('{} {} {}',
         if((SELECT count() FROM wspr.transmission_evidence WHERE toDate(time) = {sample_day:Date}) > 0, 'some', 'none'),
         if((SELECT count() FROM wspr.wsprdaemon_silver WHERE toDate(time) = {sample_day:Date}) > 0, 'some', 'none'),
         if((SELECT count() FROM wspr.silver WHERE toDate(timestamp) = {sample_day:Date}) > 0, 'some', 'none')), 'some some some';
WITH (SELECT groupUniqArray((toString(rx_call), toStartOfHour(timestamp))) FROM wspr.silver
          WHERE receiver_multi_field AND toDate(timestamp) = {sample_day:Date}) AS multi,
    sel AS (SELECT spot_id, time, rx_sign, rx_id, tx_sign, wd_band FROM wspr.wsprdaemon_link
            WHERE link = 'selected' AND toDate(time) = {sample_day:Date}),
    ws AS (SELECT spot_id, timestamp, cycle, tx_call, band, frequency_hz, frequency_precision, mode, mode_ambiguous, rx_call
           FROM wspr.silver WHERE toDate(timestamp) = {sample_day:Date}
             AND in_reporting_view AND NOT placeholder_receiver AND NOT receiver_multi_field),
    -- RULE-1 and RULE-2 read from the spec, not the build's query: every WsprDaemon row whose receiver is
    -- one station; a linked WSPR row under its selected WsprDaemon row's key; an unlinked one under its own,
    -- its segment from its frequency, and none at MHz precision on 80 m or 60 m.
    ind AS (
        SELECT time, cycle, toString(tx_call) AS tx_call, band, toString(segment) AS segment, toString(mode) AS mode,
               toString(rx_sign) AS name, 'wsprdaemon' AS side, mode_ambiguous AS amb
        FROM wspr.wsprdaemon_silver
        WHERE toDate(time) = {sample_day:Date}
          AND upper(replaceRegexpOne(rx_sign, '[-_].*$', '')) NOT IN ('N0CALL', 'NOCALL', 'AB1CDE', 'SWL', 'TEST', 'AUTO',
              'KIWISDR', 'SDRNXZ', 'SWLNXZ', 'NA00SDR', 'NA001SWL', 'NA001SDR', 'NA02SDR')
          AND NOT has(multi, (toString(rx_sign), toStartOfHour(time)))
        UNION ALL
        SELECT w.time, w.cycle, toString(w.tx_call), w.band, toString(w.segment), toString(w.mode), toString(s.rx_call), 'wspr',
               s.mode_ambiguous
        FROM ws AS s
        ALL INNER JOIN sel AS k ON k.spot_id = s.spot_id
        ALL INNER JOIN (SELECT time, cycle, tx_call, band, segment, mode, rx_sign, rx_id, tx_sign, wd_band
                        FROM wspr.wsprdaemon_silver WHERE toDate(time) = {sample_day:Date}) AS w
          ON w.time = k.time AND w.rx_sign = k.rx_sign AND w.rx_id = k.rx_id AND w.tx_sign = k.tx_sign AND w.wd_band = k.wd_band
        UNION ALL
        SELECT timestamp, cycle, toString(tx_call), band,
               if((band = 103 AND frequency_hz >= 3582000) OR (band = 104 AND frequency_hz >= 5327000), 'eu', 'main'),
               toString(mode), toString(rx_call), 'wspr', mode_ambiguous
        FROM ws
        WHERE spot_id NOT IN (SELECT spot_id FROM sel) AND NOT (frequency_precision = 'MHz' AND band IN (103, 104)))
SELECT 'wspr.transmission_evidence', concat({sample_day:String}, ': WsprDaemon decodes of input rows; WSPR decodes of input rows'), format('{} of {}; {} of {}',
         toString((SELECT countIf(side = 'wsprdaemon') FROM ind)),
         toString(wd_in), toString((SELECT countIf(side = 'wspr') FROM ind)), toString(ws_in)),
       format('{} of {}; {} of {}', toString(wd_in), toString(wd_in), toString(ws_in), toString(ws_in))
FROM (SELECT
    (SELECT count() FROM wspr.wsprdaemon_silver WHERE toDate(time) = {sample_day:Date}
     AND upper(replaceRegexpOne(rx_sign, '[-_].*$', '')) NOT IN ('N0CALL', 'NOCALL', 'AB1CDE', 'SWL', 'TEST', 'AUTO',
         'KIWISDR', 'SDRNXZ', 'SWLNXZ', 'NA00SDR', 'NA001SWL', 'NA001SDR', 'NA02SDR')
     AND NOT has(multi, (toString(rx_sign), toStartOfHour(time)))) AS wd_in,
    (SELECT count() FROM wspr.silver WHERE toDate(timestamp) = {sample_day:Date}
     AND in_reporting_view AND NOT placeholder_receiver AND NOT receiver_multi_field
     AND NOT (frequency_precision = 'MHz' AND band IN (103, 104) AND spot_id NOT IN
         (SELECT spot_id FROM wspr.wsprdaemon_link WHERE link = 'selected' AND toDate(time) = {sample_day:Date}))) AS ws_in);

WITH (SELECT groupUniqArray((toString(rx_call), toStartOfHour(timestamp))) FROM wspr.silver
          WHERE receiver_multi_field AND toDate(timestamp) = {sample_day:Date}) AS multi,
    sel AS (SELECT spot_id, time, rx_sign, rx_id, tx_sign, wd_band FROM wspr.wsprdaemon_link
            WHERE link = 'selected' AND toDate(time) = {sample_day:Date}),
    ws AS (SELECT spot_id, timestamp, cycle, tx_call, band, frequency_hz, frequency_precision, mode, mode_ambiguous, rx_call
           FROM wspr.silver WHERE toDate(timestamp) = {sample_day:Date}
             AND in_reporting_view AND NOT placeholder_receiver AND NOT receiver_multi_field),
    -- RULE-1 and RULE-2 read from the spec, not the build's query: every WsprDaemon row whose receiver is
    -- one station; a linked WSPR row under its selected WsprDaemon row's key; an unlinked one under its own,
    -- its segment from its frequency, and none at MHz precision on 80 m or 60 m.
    ind AS (
        SELECT time, cycle, toString(tx_call) AS tx_call, band, toString(segment) AS segment, toString(mode) AS mode,
               toString(rx_sign) AS name, 'wsprdaemon' AS side, mode_ambiguous AS amb
        FROM wspr.wsprdaemon_silver
        WHERE toDate(time) = {sample_day:Date}
          AND upper(replaceRegexpOne(rx_sign, '[-_].*$', '')) NOT IN ('N0CALL', 'NOCALL', 'AB1CDE', 'SWL', 'TEST', 'AUTO',
              'KIWISDR', 'SDRNXZ', 'SWLNXZ', 'NA00SDR', 'NA001SWL', 'NA001SDR', 'NA02SDR')
          AND NOT has(multi, (toString(rx_sign), toStartOfHour(time)))
        UNION ALL
        SELECT w.time, w.cycle, toString(w.tx_call), w.band, toString(w.segment), toString(w.mode), toString(s.rx_call), 'wspr',
               s.mode_ambiguous
        FROM ws AS s
        ALL INNER JOIN sel AS k ON k.spot_id = s.spot_id
        ALL INNER JOIN (SELECT time, cycle, tx_call, band, segment, mode, rx_sign, rx_id, tx_sign, wd_band
                        FROM wspr.wsprdaemon_silver WHERE toDate(time) = {sample_day:Date}) AS w
          ON w.time = k.time AND w.rx_sign = k.rx_sign AND w.rx_id = k.rx_id AND w.tx_sign = k.tx_sign AND w.wd_band = k.wd_band
        UNION ALL
        SELECT timestamp, cycle, toString(tx_call), band,
               if((band = 103 AND frequency_hz >= 3582000) OR (band = 104 AND frequency_hz >= 5327000), 'eu', 'main'),
               toString(mode), toString(rx_call), 'wspr', mode_ambiguous
        FROM ws
        WHERE spot_id NOT IN (SELECT spot_id FROM sel) AND NOT (frequency_precision = 'MHz' AND band IN (103, 104)))
SELECT 'wspr.transmission_evidence', concat({sample_day:String}, ': (key, receiver, source, ambiguous) pairs, count and hash, evidence = decodes'),
       toString((SELECT (count(), sum(cityHash64(time, cycle, tx_call, band, toString(segment), toString(mode), p.1, toString(p.2), has(amb, p.1)))) FROM
                 (SELECT time, cycle, tx_call, band, segment, mode, ambiguous_receivers AS amb, arrayJoin(arrayZip(receivers, receiver_sources)) AS p
                  FROM wspr.transmission_evidence WHERE toDate(time) = {sample_day:Date}))),
       toString((SELECT (count(), sum(cityHash64(time, cycle, tx_call, band, segment, mode, name, src, amb))) FROM
                 (SELECT time, cycle, tx_call, band, segment, mode, name, if(uniqExact(side) = 2, 'both', any(side)) AS src,
                         max(amb) = 1 AS amb
                  FROM ind GROUP BY time, cycle, tx_call, band, segment, mode, name)));
