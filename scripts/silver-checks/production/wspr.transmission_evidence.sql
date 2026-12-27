-- wspr.transmission_evidence against wspr.silver and wspr.wsprdaemon_silver (its spec's
-- reconciliation, the build's own). The whole table: no key twice, receivers well formed, every day
-- from 2020 with input rows built. The sample day: the build's decodes query over the current silver, and the
-- evidence's (key, receiver, source, ambiguity) set exactly the decodes' (count and hash), and the decodes every
-- input row that is evidence. Format: see run.sh.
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

-- The sample day.
SELECT 'wspr.transmission_evidence', concat({sample_day:String}, ': evidence rows; WsprDaemon silver rows; WSPR silver rows'), format('{} {} {}',
         if((SELECT count() FROM wspr.transmission_evidence WHERE toDate(time) = {sample_day:Date}) > 0, 'some', 'none'),
         if((SELECT count() FROM wspr.wsprdaemon_silver WHERE toDate(time) = {sample_day:Date}) > 0, 'some', 'none'),
         if((SELECT count() FROM wspr.silver WHERE toDate(timestamp) = {sample_day:Date}) > 0, 'some', 'none')), 'some some some';
WITH dec AS (
-- include: wspr.transmission_evidence/build.sql decodes
    ),
    (SELECT groupUniqArray((toString(rx_call), toStartOfHour(timestamp))) FROM wspr.silver
     WHERE receiver_multi_field AND toDate(timestamp) = {sample_day:Date}) AS multi
SELECT 'wspr.transmission_evidence', concat({sample_day:String}, ': WsprDaemon decodes of input rows; WSPR decodes of input rows'), format('{} of {}; {} of {}',
         toString((SELECT countIf(side = 'wsprdaemon') FROM dec WHERE toDate(time) = {sample_day:Date})),
         toString(wd_in), toString((SELECT countIf(side = 'wspr') FROM dec WHERE toDate(time) = {sample_day:Date})), toString(ws_in)),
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

WITH dec AS (
-- include: wspr.transmission_evidence/build.sql decodes
    )
SELECT 'wspr.transmission_evidence', concat({sample_day:String}, ': (key, receiver, source, ambiguous) pairs, count and hash, evidence = decodes'),
       toString((SELECT (count(), sum(cityHash64(time, cycle, tx_call, band, toString(segment), toString(mode), p.1, toString(p.2), has(amb, p.1)))) FROM
                 (SELECT time, cycle, tx_call, band, segment, mode, ambiguous_receivers AS amb, arrayJoin(arrayZip(receivers, receiver_sources)) AS p
                  FROM wspr.transmission_evidence WHERE toDate(time) = {sample_day:Date}))),
       toString((SELECT (count(), sum(cityHash64(time, cycle, tx_call, band, segment, mode, name, src, amb))) FROM
                 (SELECT time, cycle, tx_call, band, segment, mode, name, if(uniqExact(side) = 2, 'both', any(side)) AS src,
                         max(ambiguous) = 1 AS amb
                  FROM dec WHERE toDate(time) = {sample_day:Date} GROUP BY time, cycle, tx_call, band, segment, mode, name)));
