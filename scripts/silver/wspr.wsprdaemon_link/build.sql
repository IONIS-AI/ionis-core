-- wspr.wsprdaemon_link's build (docs/spec/wspr.wsprdaemon_link.yaml), into database db, for the UTC
-- days from day_from to day_to. Parameters: db; silver_db, holding wspr.silver (as silver); wd_db,
-- holding wspr.wsprdaemon_silver. Built after both silver tables and before wspr.silver RULE-19 (RULE-1).

DROP TABLE IF EXISTS {db:Identifier}.link_candidates;

-- RULE-2: each WsprDaemon row and the reporting-view rows that share its key: time, transmitter,
-- receiver name exactly, band (each side's from its own frequency), compatible mode. A placeholder or
-- multi-field name is no one site and is never a candidate. Of two, the one of equal mode, then the
-- lowest spot_id.
CREATE TABLE {db:Identifier}.link_candidates ENGINE = MergeTree ORDER BY tuple() AS
SELECT d.time AS time, d.rx_sign AS rx_sign, d.rx_id AS rx_id, d.tx_sign AS tx_sign, d.wd_band AS wd_band,
       argMin(w.spot_id, (toString(w.mode) != toString(d.mode), w.spot_id)) AS spot_id,
       argMin(w.snr = d.snr AND w.frequency_hz IS NOT NULL AND assumeNotNull(w.frequency_hz) - d.frequency_hz IN (0, 1),
              (toString(w.mode) != toString(d.mode), w.spot_id)) AS exact
FROM {wd_db:Identifier}.wsprdaemon_silver AS d
ALL INNER JOIN
(
    SELECT spot_id, timestamp, tx_call, rx_call, band, mode, code, mode_ambiguous, frequency_hz, snr
    FROM {silver_db:Identifier}.silver
    WHERE in_reporting_view AND NOT placeholder_receiver AND NOT receiver_multi_field
      AND timestamp >= toDateTime({day_from:Date}, 'UTC') AND timestamp < toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY
) AS w ON w.timestamp = d.time AND w.tx_call = d.tx_call AND w.rx_call = d.rx_sign AND w.band = d.band
WHERE d.time >= toDateTime({day_from:Date}, 'UTC') AND d.time < toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY
  -- compatible: equal, or one side's code 1 before 2023-01-16 against WSPR-2, FST4W-120 or FST4W-900. The
  -- date, never mode_ambiguous: WsprDaemon's also marks a decoder mismatch (SOURCE-21), which gives no
  -- exception
  AND (toString(w.mode) = toString(d.mode)
       OR (d.time < toDateTime('2023-01-16 00:00:00', 'UTC')
           AND ((w.code = 1 AND toString(d.mode) IN ('WSPR-2', 'FST4W-120', 'FST4W-900'))
                OR (d.code = 1 AND toString(w.mode) IN ('WSPR-2', 'FST4W-120', 'FST4W-900')))))
GROUP BY time, rx_sign, rx_id, tx_sign, wd_band;

-- RULE-3: per WSPR row, the unique exact match; else the lowest by (rx_id, tx_sign, wd_band) of the
-- exact matches where several match, of them all where none does. Never by strength; input order
-- changes nothing. Every WsprDaemon row with no candidate is unlinked (spot_id NULL, never 0).
INSERT INTO {db:Identifier}.wsprdaemon_link
SELECT d.time, d.rx_sign, d.rx_id, d.tx_sign, d.wd_band,
       multiIf(NOT c.matched, 'unlinked', (c.rx_id, c.tx_sign, c.wd_band) = c.chosen, 'selected', 'other_linked'),
       if(c.matched, c.spot_id, NULL),
       c.matched AND (c.rx_id, c.tx_sign, c.wd_band) = c.chosen AND c.n_exact != 1
FROM {wd_db:Identifier}.wsprdaemon_silver AS d
ALL LEFT JOIN
(
    SELECT *, true AS matched,
           countIf(exact) OVER (PARTITION BY spot_id) AS n_exact,
           min((NOT exact, rx_id, tx_sign, wd_band)) OVER (PARTITION BY spot_id) AS best,
           (best.2, best.3, best.4) AS chosen
    FROM {db:Identifier}.link_candidates
) AS c ON c.time = d.time AND c.rx_sign = d.rx_sign AND c.rx_id = d.rx_id AND c.tx_sign = d.tx_sign AND c.wd_band = d.wd_band
WHERE d.time >= toDateTime({day_from:Date}, 'UTC') AND d.time < toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY
SETTINGS join_use_nulls = 0;

DROP TABLE {db:Identifier}.link_candidates;
