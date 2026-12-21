-- data_mgmt.source_daily: one row per daily source and UTC day, for spotting a source that shifts.
--
-- WHY. A source can change shape without any load failing: in 2024-05 WsprDaemon's receivers fell
-- by half overnight, and wspr.live has had days with whole hours missing. Freshness and load checks
-- see neither. This table holds each source's daily rows, distinct transmitters and receivers, and
-- one source-specific figure, so the morning health check can compare a day with the 28 before it.
--
-- HOW IT STAYS CURRENT. ClickHouse refreshes it itself: source_daily_refresh recomputes the last
-- 14 days every day at 07:00 UTC and appends. 07:00, because the day's loads finish only the next
-- morning (Kp about 02:24, SFI 02:50, GOES X-ray 05:47) and the health check reads yesterday at
-- 14:00; at 23:00 those three had no row for yesterday every morning, and the capture and DSCOVR
-- were counted an hour short. ReplacingMergeTree keeps
-- the newest computation of each (source, day), so read it with FINAL. 14 days covers WsprDaemon,
-- whose days are fetched when 8 days old. Each source is read through its sort key (time, or the
-- capture's dated file names), so a refresh reads about two weeks of rows, never a whole table.
-- The capture is grouped by the day each message was received, and an hourly file from 23:xx holds
-- messages received after midnight, so it is read from files one day older than the window and
-- trimmed by HAVING. Read from the window's first day only, that day missed them (2026-12-06:
-- 1,446,843 of 42,031,777 messages), and since a day's last computation is the one made when it is
-- the window's oldest, every capture day would have kept the low figure.
-- solar.dscovr is the one ReplacingMergeTree source (one row per minute, re-fetched rows replace
-- older ones on merge), so it is counted with FINAL: before a merge, 2026-12-19 held 1,771 rows for
-- its 1,440 minutes. The other sources are plain MergeTree.
--
-- Distinct counts are uniq(), an estimate within about 1%, which is ample for a shift test.

CREATE TABLE IF NOT EXISTS data_mgmt.source_daily
(
    source        LowCardinality(String) COMMENT 'the source table, wspr.bronze is split by where its rows came from (wspr.bronze:wspr.live, its daily and re-fetched rows together, or the archive)',
    day           Date                   COMMENT 'UTC day of the observation (for pskr.capture_bronze, of its receipt)',
    rows          UInt64                 COMMENT 'observations that day (pskr: messages, not connection events)',
    transmitters  UInt64                 COMMENT 'distinct transmitting callsigns, estimated, 0 where the source has none',
    receivers     UInt64                 COMMENT 'distinct receiving stations, estimated, 0 where the source has none',
    rows_min0_9   UInt64                 COMMENT 'WSPR sources: rows in minutes 0-9 of the hour, 0 elsewhere',
    extra         UInt64                 COMMENT 'wsprdaemon_raw: distinct rx_id, pskr.capture_bronze: connection events, 0 elsewhere',
    computed_at   DateTime               COMMENT 'when this row was computed'
)
ENGINE = ReplacingMergeTree(computed_at)
ORDER BY (source, day)
COMMENT 'Per-source daily summary for shift detection. Refreshed by data_mgmt.source_daily_refresh, read with FINAL.';

CREATE MATERIALIZED VIEW IF NOT EXISTS data_mgmt.source_daily_refresh
REFRESH EVERY 1 DAY OFFSET 7 HOUR
APPEND TO data_mgmt.source_daily
AS
SELECT concat('wspr.bronze:', if(startsWith(toString(source), 'wspr.live'), 'wspr.live', toString(source))) AS source,
       toDate(timestamp) AS day, count() AS rows,
       uniq(callsign) AS transmitters, uniq(reporter) AS receivers,
       countIf(toMinute(timestamp) < 10) AS rows_min0_9, toUInt64(0) AS extra, now() AS computed_at
FROM wspr.bronze
WHERE timestamp >= toDateTime(today() - 14)
GROUP BY source, day
UNION ALL
SELECT 'wspr.wsprdaemon_raw', toDate(time), count(), uniq(tx_sign), uniq(rx_sign),
       countIf(toMinute(time) < 10), uniq(rx_id), now()
FROM wspr.wsprdaemon_raw
WHERE time >= toDateTime(today() - 14)
GROUP BY toDate(time)
UNION ALL
SELECT 'wspr.wsprdaemon_noise', toDate(time), count(), toUInt64(0), uniq(site, receiver),
       countIf(toMinute(time) < 10), toUInt64(0), now()
FROM wspr.wsprdaemon_noise
WHERE time >= toDateTime(today() - 14)
GROUP BY toDate(time)
UNION ALL
SELECT 'pskr.capture_bronze', toDate(assumeNotNull(rx)), countIf(event = ''), uniqIf(sc, event = ''),
       uniqIf(rc, event = ''), toUInt64(0), countIf(event != ''), now()
FROM pskr.capture_bronze
WHERE file_path >= formatDateTime(today() - 15, '%Y/%m/%d') AND file_path < '3' AND rx IS NOT NULL
GROUP BY toDate(assumeNotNull(rx))
HAVING toDate(assumeNotNull(rx)) >= today() - 14
UNION ALL
SELECT 'solar.dscovr', toDate(date), count(), toUInt64(0), toUInt64(0), toUInt64(0), toUInt64(0), now()
FROM solar.dscovr FINAL
WHERE date >= today() - 14
GROUP BY toDate(date)
UNION ALL
SELECT 'solar.goes_xrs_1m_bronze', toDate(assumeNotNull(observed_at)), count(), toUInt64(0), toUInt64(0),
       toUInt64(0), toUInt64(0), now()
FROM solar.goes_xrs_1m_bronze
WHERE observed_at >= toDateTime64(today() - 14, 3, 'UTC')
GROUP BY toDate(assumeNotNull(observed_at))
UNION ALL
SELECT 'solar.kp_bronze', toDate(assumeNotNull(observed_at)), count(), toUInt64(0), toUInt64(0),
       toUInt64(0), toUInt64(0), now()
FROM solar.kp_bronze
WHERE observed_at >= toDateTime64(today() - 14, 0, 'UTC')
GROUP BY toDate(assumeNotNull(observed_at))
UNION ALL
SELECT 'solar.sfi_bronze', toDate(assumeNotNull(observed_at)), count(), toUInt64(0), toUInt64(0),
       toUInt64(0), toUInt64(0), now()
FROM solar.sfi_bronze
WHERE observed_at >= toDateTime(today() - 14)
GROUP BY toDate(assumeNotNull(observed_at));

-- The schedule for a view that already exists: CREATE ... IF NOT EXISTS above leaves an existing
-- view as it is, so this moves one created with the first 23:00 schedule. On a view already at
-- 07:00 it changes nothing.
ALTER TABLE data_mgmt.source_daily_refresh MODIFY REFRESH EVERY 1 DAY OFFSET 7 HOUR APPEND;
