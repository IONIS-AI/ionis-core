-- station.site RULE-1's evidence for the UTC days from day_from to day_to, into db.site_evidence: both
-- ends of every accepted row of wspr.silver (silver_db.silver) and wspr.wsprdaemon_silver
-- (wd_db.wsprdaemon_silver), with bronze's locators as reported: wspr.bronze's grid and reporter_grid
-- by spot_id (src.bronze), wspr.wsprdaemon_raw's tx_loc and rx_loc by bronze's key
-- (src.wsprdaemon_raw), never its id. link_db.wsprdaemon_link pairs WSPR rows with hashed WsprDaemon
-- transmitters. Rows silver rejected are not read, so in_silver is true. The exclusions themselves
-- are judged by build.sql, from these flags.

DROP TABLE IF EXISTS {db:Identifier}.evidence_hashed;

-- The WSPR rows wspr.wsprdaemon_link pairs with a WsprDaemon row whose transmitter is hashed.
CREATE TABLE {db:Identifier}.evidence_hashed ENGINE = MergeTree ORDER BY spot_id AS
SELECT DISTINCT assumeNotNull(l.spot_id) AS spot_id
FROM {link_db:Identifier}.wsprdaemon_link AS l
ALL INNER JOIN {wd_db:Identifier}.wsprdaemon_silver AS d
  ON d.time = l.time AND d.rx_sign = l.rx_sign AND d.rx_id = l.rx_id AND d.tx_sign = l.tx_sign AND d.wd_band = l.wd_band
WHERE d.tx_hashed AND l.spot_id IS NOT NULL
  AND l.time >= toDateTime({day_from:Date}, 'UTC') AND l.time < toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY;

INSERT INTO {db:Identifier}.site_evidence
SELECT 'wspr', e.1, s.spot_id, s.timestamp, e.2, e.3, '', true,
       e.1 = 'rx' AND s.placeholder_receiver, e.1 = 'rx' AND s.receiver_multi_field, e.1 = 'rx' AND s.rx_grid_from_tx,
       false, e.1 = 'tx' AND s.spot_id IN (SELECT spot_id FROM {db:Identifier}.evidence_hashed)
FROM
(
    SELECT spot_id, timestamp, toString(tx_call) AS tx_call, toString(rx_call) AS rx_call,
           toString(tx_grid) AS tx_grid, toString(rx_grid) AS rx_grid, placeholder_receiver, receiver_multi_field, rx_grid_from_tx
    FROM {silver_db:Identifier}.silver
    WHERE timestamp >= toDateTime({day_from:Date}, 'UTC') AND timestamp < toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY
) AS s
ALL INNER JOIN
(
    SELECT id, upper(replaceAll(toString(grid), '\0', '')) AS tx_loc, upper(replaceAll(toString(reporter_grid), '\0', '')) AS rx_loc
    FROM {src:Identifier}.bronze
    WHERE timestamp >= toDateTime({day_from:Date}, 'UTC') AND timestamp < toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY
) AS b ON b.id = s.spot_id
ARRAY JOIN [('tx', s.tx_call, b.tx_loc, s.tx_grid), ('rx', s.rx_call, b.rx_loc, s.rx_grid)] AS e
-- bronze's locator must give the square silver holds: a bronze reloaded since silver was built stops the build
WHERE throwIf(substring(e.3, 1, 4) != e.4, 'a bronze locator disagrees with its silver square: rebuild silver first') = 0;

INSERT INTO {db:Identifier}.site_evidence
SELECT 'wd', e.1, cityHash64(d.time, d.rx_sign, d.rx_id, d.tx_sign, d.wd_band), d.time, e.2, e.3,
       if(e.1 = 'rx', toString(d.rx_id), ''), true,
       -- a WsprDaemon receiver name is judged as wspr.silver RULE-19 judges it: a placeholder upper-cased and
       -- less anything from its first - or _, or a name wspr.silver flags multi-field in that hour
       e.1 = 'rx' AND upper(replaceRegexpOne(d.rx_sign, '[-_].*$', '')) IN ('N0CALL', 'NOCALL', 'AB1CDE', 'SWL', 'TEST',
           'AUTO', 'KIWISDR', 'SDRNXZ', 'SWLNXZ', 'NA00SDR', 'NA001SWL', 'NA001SDR', 'NA02SDR'),
       e.1 = 'rx' AND (d.rx_sign, toStartOfHour(d.time)) IN
           (SELECT DISTINCT toString(rx_call), toStartOfHour(timestamp) FROM {silver_db:Identifier}.silver
            WHERE receiver_multi_field
              AND timestamp >= toDateTime({day_from:Date}, 'UTC') AND timestamp < toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY),
       false, e.1 = 'tx' AND d.tx_hashed, false
FROM
(
    SELECT time, toString(rx_sign) AS rx_sign, toString(rx_id) AS rx_id, toString(tx_sign) AS tx_sign, wd_band,
           toString(tx_call) AS tx_call, tx_hashed, toString(tx_grid) AS tx_grid, toString(rx_grid) AS rx_grid
    FROM {wd_db:Identifier}.wsprdaemon_silver
    WHERE time >= toDateTime({day_from:Date}, 'UTC') AND time < toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY
) AS d
ALL INNER JOIN
(
    -- bronze's key is wsprdaemon_silver's; min() makes a key loaded twice give one answer
    SELECT time, toString(rx_sign) AS rx_sign, toString(rx_id) AS rx_id, toString(tx_sign) AS tx_sign, band AS wd_band,
           min(upper(replaceAll(toString(tx_loc), '\0', ''))) AS tx_loc, min(upper(replaceAll(toString(rx_loc), '\0', ''))) AS rx_loc
    FROM {src:Identifier}.wsprdaemon_raw
    WHERE time >= toDateTime({day_from:Date}, 'UTC') AND time < toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY
    GROUP BY time, rx_sign, rx_id, tx_sign, wd_band
) AS r ON r.time = d.time AND r.rx_sign = d.rx_sign AND r.rx_id = d.rx_id AND r.tx_sign = d.tx_sign AND r.wd_band = d.wd_band
ARRAY JOIN [('tx', d.tx_call, r.tx_loc, d.tx_grid), ('rx', d.rx_sign, r.rx_loc, d.rx_grid)] AS e
WHERE throwIf(substring(e.3, 1, 4) != e.4, 'a bronze locator disagrees with its silver square: rebuild silver first') = 0;

DROP TABLE {db:Identifier}.evidence_hashed;
