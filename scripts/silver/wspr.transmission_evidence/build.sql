-- wspr.transmission_evidence (docs/spec/wspr.transmission_evidence.yaml) for the UTC days day_from to
-- day_to, into database db, from wspr.silver (silver_db), wspr.wsprdaemon_silver (wd_db) and
-- wspr.wsprdaemon_link (link_db). The days must hold no rows in db's tables. Each decode is written
-- first to db.transmission_decodes, which the runner's reconciliation reads (staging only).
--
-- RULE-1: a decode is a row's transmitter, start time, band, segment and mode. A
-- wsprdaemon_silver row is one under its rx_sign. A wspr.silver reporting-view row is one under its
-- rx_call; one linked by wsprdaemon_link (its selected WsprDaemon row) takes that row's key and
-- segment, so a site uploading to WSPRnet counts once, as both. An unlinked one takes its segment from
-- its frequency as wsprdaemon_silver RULE-3 does; an unlinked MHz-precision one on 80 m or 60 m, whose
-- segment can't be told, is no evidence. Rejected rows are no evidence.
-- RULE-2: a name that is no one station is no receiver: wspr.silver's placeholder_receiver and
-- receiver_multi_field rows, and a WsprDaemon rx_sign on the placeholder list (wspr.silver RULE-15's,
-- as singleton.sql judges it: upper-cased, less anything from its first - or _) or that silver flags
-- multi-field in that hour. ambiguous_receivers are the names with a decode whose own silver table
-- sets mode_ambiguous (a linked WSPR decode keeps its own flag).
CREATE TABLE IF NOT EXISTS {db:Identifier}.transmission_decodes
(
    time DateTime('UTC'), cycle DateTime('UTC'), tx_call String, band Int32, segment String, mode String,
    name String, side String, ambiguous Bool
)
ENGINE = MergeTree ORDER BY (cycle, tx_call, band);

INSERT INTO {db:Identifier}.transmission_decodes
SELECT toDateTime(time, 'UTC'), toDateTime(cycle, 'UTC'), tx_call, band, segment, mode, name, side, ambiguous
FROM
(
    -- decodes: begin (the check suite runs this query: scripts/silver-checks/production/)
    SELECT d.time AS time, d.cycle AS cycle, toString(d.tx_call) AS tx_call, d.band AS band, toString(d.segment) AS segment,
           toString(d.mode) AS mode, toString(d.rx_sign) AS name, 'wsprdaemon' AS side, d.mode_ambiguous AS ambiguous
    FROM {wd_db:Identifier}.wsprdaemon_silver AS d
    WHERE toDate(d.time) BETWEEN {day_from:Date} AND {day_to:Date}
      AND upper(replaceRegexpOne(d.rx_sign, '[-_].*$', '')) NOT IN ('N0CALL', 'NOCALL', 'AB1CDE', 'SWL', 'TEST', 'AUTO',
            'KIWISDR', 'SDRNXZ', 'SWLNXZ', 'NA00SDR', 'NA001SWL', 'NA001SDR', 'NA02SDR')
      AND (toString(d.rx_sign), toStartOfHour(d.time)) NOT IN
          (SELECT DISTINCT toString(rx_call), toStartOfHour(timestamp) FROM {silver_db:Identifier}.silver
           WHERE receiver_multi_field AND toDate(timestamp) BETWEEN {day_from:Date} AND {day_to:Date})
    UNION ALL
    SELECT if(l.linked, l.time, s.timestamp), if(l.linked, l.cycle, s.cycle), if(l.linked, l.tx_call, toString(s.tx_call)),
           if(l.linked, l.band, s.band),
           if(l.linked, l.segment, multiIf(s.band = 103 AND s.frequency_hz >= 3582000, 'eu',
                                           s.band = 104 AND s.frequency_hz >= 5327000, 'eu', 'main')),
           if(l.linked, l.mode, toString(s.mode)), toString(s.rx_call), 'wspr', s.mode_ambiguous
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
               toString(w.tx_call) AS tx_call, w.band AS band, toString(w.segment) AS segment, toString(w.mode) AS mode
        FROM {link_db:Identifier}.wsprdaemon_link AS k
        INNER JOIN {wd_db:Identifier}.wsprdaemon_silver AS w USING (time, rx_sign, rx_id, tx_sign, wd_band)
        WHERE k.link = 'selected' AND toDate(k.time) BETWEEN {day_from:Date} AND {day_to:Date}
          AND toDate(w.time) BETWEEN {day_from:Date} AND {day_to:Date}
    ) AS l ON s.spot_id = l.spot_id
    WHERE l.linked OR NOT (s.frequency_precision = 'MHz' AND s.band IN (103, 104))
    SETTINGS join_use_nulls = 0
    -- decodes: end
);

INSERT INTO {db:Identifier}.transmission_evidence
SELECT time, cycle, tx_call, band, segment, mode,
       arrayMap(x -> x.1, arrayFilter(x -> x.3, t)) AS ambiguous_receivers,
       arrayMap(x -> x.1, t) AS receivers,
       arrayMap(x -> CAST(x.2, 'Enum8(\'wspr\' = 1, \'wsprdaemon\' = 2, \'both\' = 3)'), t) AS receiver_sources,
       length(t) AS n_receivers
FROM
(
    SELECT time, cycle, tx_call, band, segment, mode, arraySort(groupArray((name, src, amb))) AS t
    FROM
    (
        SELECT time, cycle, tx_call, band, segment, mode, name,
               if(uniqExact(side) = 2, 'both', any(side)) AS src, max(ambiguous) AS amb
        FROM {db:Identifier}.transmission_decodes
        WHERE toDate(time) BETWEEN {day_from:Date} AND {day_to:Date}
        GROUP BY time, cycle, tx_call, band, segment, mode, name
    )
    GROUP BY time, cycle, tx_call, band, segment, mode
);
