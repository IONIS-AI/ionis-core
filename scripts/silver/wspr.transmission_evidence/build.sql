-- wspr.transmission_evidence (docs/spec/wspr.transmission_evidence.yaml) for the UTC days day_from to
-- day_to, into database db, from wspr.silver (silver_db), wspr.wsprdaemon_silver (wd_db) and
-- wspr.wsprdaemon_link (link_db). The days must hold no rows in db's table.
--
-- RULE-1: a decode is a row's transmitter, start time, band, segment and mode. Every
-- wsprdaemon_silver row is one, under its rx_sign. A wspr.silver reporting-view row is one under its
-- rx_call; one linked by wsprdaemon_link (its selected WsprDaemon row) takes that row's key, segment
-- and mode_ambiguous, so a site uploading to WSPRnet counts once, as both. An unlinked one takes its
-- segment from its frequency as wsprdaemon_silver RULE-3 does; an MHz-precision one on 80 m or 60 m,
-- whose segment can't be told, is no evidence. Rejected rows are no evidence.
-- RULE-2: placeholder_receiver and receiver_multi_field names are no receiver; receivers are sorted,
-- each once, with where its decode came from; ambiguous_receivers are those with a decode whose
-- mode_ambiguous is set.
INSERT INTO {db:Identifier}.transmission_evidence
SELECT time, cycle, tx_call, band, segment, mode,
       arrayMap(x -> x.1, arrayFilter(x -> x.3, t)) AS ambiguous_receivers,
       arrayMap(x -> x.1, t) AS receivers,
       arrayMap(x -> CAST(x.2, 'Enum8(\'wspr\' = 1, \'wsprdaemon\' = 2, \'both\' = 3)'), t) AS receiver_sources,
       length(t) AS n_receivers
FROM
(
    SELECT time, cycle, tx_call, band, segment, mode,
           arraySort(groupArray((name, src, amb))) AS t
    FROM
    (
        SELECT time, cycle, tx_call, band, segment, mode, name,
               multiIf(has(groupUniqArray(side), 'wspr') AND has(groupUniqArray(side), 'wsprdaemon'), 'both',
                       any(side)) AS src,
               max(ambiguous) AS amb
        FROM
        (
            SELECT time, cycle, tx_call, band, toString(segment) AS segment, toString(mode) AS mode,
                   rx_sign AS name, 'wsprdaemon' AS side, mode_ambiguous AS ambiguous
            FROM {wd_db:Identifier}.wsprdaemon_silver
            WHERE toDate(time) BETWEEN {day_from:Date} AND {day_to:Date}
            UNION ALL
            SELECT if(l.linked, l.time, s.timestamp), if(l.linked, l.cycle, s.cycle), if(l.linked, l.tx_call, s.tx_call),
                   if(l.linked, l.band, s.band),
                   if(l.linked, l.segment, multiIf(s.band = 103 AND s.frequency_hz >= 3582000, 'eu',
                                                   s.band = 104 AND s.frequency_hz >= 5327000, 'eu', 'main')),
                   if(l.linked, l.mode, toString(s.mode)), s.rx_call, 'wspr', if(l.linked, l.mode_ambiguous, s.mode_ambiguous)
            FROM
            (
                SELECT spot_id, timestamp, cycle, tx_call, band, frequency_hz, frequency_precision, mode, mode_ambiguous, rx_call
                FROM {silver_db:Identifier}.silver
                WHERE toDate(timestamp) BETWEEN {day_from:Date} AND {day_to:Date}
                  AND in_reporting_view AND NOT placeholder_receiver AND NOT receiver_multi_field
            ) AS s
            LEFT JOIN
            (
                SELECT assumeNotNull(k.spot_id) AS spot_id, true AS linked, w.time AS time, w.cycle AS cycle,
                       w.tx_call AS tx_call, w.band AS band, toString(w.segment) AS segment, toString(w.mode) AS mode,
                       w.mode_ambiguous AS mode_ambiguous
                FROM {link_db:Identifier}.wsprdaemon_link AS k
                INNER JOIN {wd_db:Identifier}.wsprdaemon_silver AS w USING (time, rx_sign, rx_id, tx_sign, wd_band)
                WHERE k.link = 'selected' AND toDate(k.time) BETWEEN {day_from:Date} AND {day_to:Date}
                  AND toDate(w.time) BETWEEN {day_from:Date} AND {day_to:Date}
            ) AS l ON s.spot_id = l.spot_id
            WHERE l.linked OR NOT (s.frequency_precision = 'MHz' AND s.band IN (103, 104))
            SETTINGS join_use_nulls = 0
        )
        GROUP BY time, cycle, tx_call, band, segment, mode, name
    )
    GROUP BY time, cycle, tx_call, band, segment, mode
);
