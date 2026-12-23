-- wspr.silver RULE-19, after wspr.wsprdaemon_link (its RULE-1): db.silver is silver_db.silver's rows for
-- the UTC days from day_from to day_to, with is_singleton set. Parameters: db; silver_db, holding
-- wspr.silver as silver; wd_db, holding wspr.wsprdaemon_silver; link_db, holding wspr.wsprdaemon_link. db.silver must exist and be empty
-- (ddl.sql).
--
-- A transmission is its transmitter, start time (timestamp, not the cycle), band and mode, compatible
-- as wspr.wsprdaemon_link RULE-2 defines it. Its receivers are counted by name, and only those that are
-- one station: the reporting view's names that are neither placeholder nor multi-field, and
-- WsprDaemon's unlinked rows whose names are not a placeholder (RULE-15's list, judged on the name
-- upper-cased and less anything from its first - or _) and that silver does not flag multi-field in that
-- hour. A linked WsprDaemon row is its WSPR row's receiver, already counted under that row's mode, so
-- it never counts again against another mode's transmission. A row whose own name is no one
-- station has is_singleton NULL.

DROP TABLE IF EXISTS {db:Identifier}.singleton_receivers;

CREATE TABLE {db:Identifier}.singleton_receivers ENGINE = MergeTree ORDER BY (tx_call, timestamp, band) AS
SELECT tx_call, timestamp, band,
       groupUniqArray((mode, amb1, name)) AS receivers
FROM
(
    SELECT toString(tx_call) AS tx_call, timestamp, band, toString(mode) AS mode,
           code = 1 AND timestamp < toDateTime('2023-01-16 00:00:00', 'UTC') AS amb1, toString(rx_call) AS name
    FROM {silver_db:Identifier}.silver
    WHERE in_reporting_view AND NOT placeholder_receiver AND NOT receiver_multi_field
      AND timestamp >= toDateTime({day_from:Date}, 'UTC') AND timestamp < toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY
    UNION ALL
    SELECT toString(d.tx_call), d.time, d.band, toString(d.mode), d.code = 1 AND d.time < toDateTime('2023-01-16 00:00:00', 'UTC'),
           toString(d.rx_sign)
    FROM {wd_db:Identifier}.wsprdaemon_silver AS d
    ALL INNER JOIN {link_db:Identifier}.wsprdaemon_link AS l
      ON l.time = d.time AND l.rx_sign = d.rx_sign AND l.rx_id = d.rx_id AND l.tx_sign = d.tx_sign AND l.wd_band = d.wd_band
    WHERE l.link = 'unlinked'
      AND d.time >= toDateTime({day_from:Date}, 'UTC') AND d.time < toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY
      AND upper(replaceRegexpOne(d.rx_sign, '[-_].*$', '')) NOT IN ('N0CALL', 'NOCALL', 'AB1CDE', 'SWL', 'TEST', 'AUTO',
            'KIWISDR', 'SDRNXZ', 'SWLNXZ', 'NA00SDR', 'NA001SWL', 'NA001SDR', 'NA02SDR')
      AND (toString(d.rx_sign), toStartOfHour(d.time)) NOT IN
          (SELECT DISTINCT toString(rx_call), toStartOfHour(timestamp) FROM {silver_db:Identifier}.silver
           WHERE receiver_multi_field
             AND timestamp >= toDateTime({day_from:Date}, 'UTC') AND timestamp < toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY)
)
GROUP BY tx_call, timestamp, band;

INSERT INTO {db:Identifier}.silver
SELECT s.* REPLACE (
    if(s.placeholder_receiver OR s.receiver_multi_field, NULL,
       length(arrayDistinct(arrayMap(r -> r.3, arrayFilter(r ->
           r.1 = toString(s.mode)
           OR (s.code = 1 AND s.timestamp < toDateTime('2023-01-16 00:00:00', 'UTC') AND r.1 IN ('WSPR-2', 'FST4W-120', 'FST4W-900'))
           OR (r.2 AND toString(s.mode) IN ('WSPR-2', 'FST4W-120', 'FST4W-900')), r.receivers)))) = 1) AS is_singleton)
FROM {silver_db:Identifier}.silver AS s
ALL LEFT JOIN {db:Identifier}.singleton_receivers AS r
  ON r.tx_call = toString(s.tx_call) AND r.timestamp = s.timestamp AND r.band = s.band
WHERE s.timestamp >= toDateTime({day_from:Date}, 'UTC') AND s.timestamp < toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY
SETTINGS join_use_nulls = 0;

DROP TABLE {db:Identifier}.singleton_receivers;
