-- ==============================================================================
-- Name..........: @PROGRAM@ - WSPR Raw Schema v2
-- Version.......: @VERSION@
-- Copyright.....: @COPYRIGHT@
-- Description...: wspr.bronze, 19 columns: every WSPR spot from every kept input
-- ==============================================================================
--
-- SCHEMA: IONIS Data Spec 4.3.0 onward (docs/spec/wspr.bronze.yaml is the source;
-- data/expected-schema.tsv is generated from it).
--
-- WRITERS. wspr-reload (ionis-apps) builds the table from its kept inputs into a new
-- table, which replaces this one by EXCHANGE TABLES; wspr-live-ingest adds each day.
-- Both convert through one function and check the target is in this shape before
-- writing. No other program writes it.
--
--   frequency            Hz from every input. frequency_precision says how much of it
--                        is real: 'Hz', or 'MHz' for rows from the 2026-05 export,
--                        which carries whole MHz only.
--   version, code        String and Int8: wspr.live's versions run past 8 characters
--                        and its code has -1.
--   source               the input the row came from.
--
-- This replaces the 17-column v2 layout (whole MHz, FixedString(8) version, UInt8
-- code), which was kept synchronized with ionis-cuda's WSPRSpot C struct. That struct
-- describes the old layout and no longer matches this table.
--
-- ==============================================================================

-- 1. Create database if not exists
CREATE DATABASE IF NOT EXISTS wspr;

-- 2. Drop existing table if schema migration required
-- UNCOMMENT ONLY FOR MIGRATION (will delete all data!)
-- DROP TABLE IF EXISTS wspr.bronze;

-- 3. Create the table. On a host that has it already, this does nothing: the
--    table is rebuilt by wspr-reload, never altered in place. After a rebuilt table
--    is swapped in, run this file and 38-wspr_bronze_uniform.sql again: the views and
--    the check function below are replaced, and they read the new columns.
CREATE TABLE IF NOT EXISTS wspr.bronze (
    id UInt64 COMMENT 'WSPR spot id',
    timestamp DateTime COMMENT 'spot time, UTC',
    reporter FixedString(16) COMMENT 'receiving station',
    reporter_grid FixedString(8) COMMENT 'receiver Maidenhead locator',
    snr Int8 COMMENT 'signal-to-noise ratio, dB',
    frequency UInt64 COMMENT 'Hz',
    frequency_precision LowCardinality(String) COMMENT 'Hz, or MHz for rows from the 2026-05 export',
    callsign FixedString(16) COMMENT 'transmitting station',
    grid FixedString(8) COMMENT 'transmitter Maidenhead locator',
    power Int8 COMMENT 'transmit power, dBm',
    drift Int8 COMMENT 'frequency drift, Hz/min',
    distance UInt32 COMMENT 'great-circle distance, km',
    azimuth UInt16 COMMENT 'bearing from transmitter to receiver, degrees',
    band Int32 COMMENT 'ADIF band id',
    mode FixedString(8) COMMENT 'WSPR',
    version String COMMENT 'reporting software version, as sent',
    code Int8 COMMENT 'source status code; -1 is valid',
    column_count UInt8 COMMENT 'columns in the source line',
    source LowCardinality(String) COMMENT 'the input the row came from'
) ENGINE = MergeTree
PARTITION BY toYYYYMM(timestamp, 'UTC')
ORDER BY (timestamp, band, callsign)
SETTINGS index_granularity = 8192;


-- ==============================================================================
-- 5. Schema Contract View (verifies column order and types)
-- ==============================================================================
CREATE OR REPLACE VIEW wspr.v_schema_contract AS
SELECT
    position,
    name,
    type,
    comment
FROM system.columns
WHERE database = 'wspr' AND table = 'bronze'
ORDER BY position;


-- ==============================================================================
-- 6. Schema Validation Function
-- ==============================================================================
-- Returns 1 if wspr.bronze is in the 19-column layout above, 0 otherwise. The name
-- is kept so callers don't change.
-- NOTE: ClickHouse functions are global, cannot use database prefix
CREATE OR REPLACE FUNCTION fn_wspr_validate_schema_v2 AS () ->
(
    SELECT if(
        count() = 19 AND
        countIf(name = 'id' AND type = 'UInt64') = 1 AND
        countIf(name = 'timestamp' AND type = 'DateTime') = 1 AND
        countIf(name = 'reporter' AND type = 'FixedString(16)') = 1 AND
        countIf(name = 'reporter_grid' AND type = 'FixedString(8)') = 1 AND
        countIf(name = 'snr' AND type = 'Int8') = 1 AND
        countIf(name = 'frequency' AND type = 'UInt64') = 1 AND
        countIf(name = 'frequency_precision' AND type = 'LowCardinality(String)') = 1 AND
        countIf(name = 'callsign' AND type = 'FixedString(16)') = 1 AND
        countIf(name = 'grid' AND type = 'FixedString(8)') = 1 AND
        countIf(name = 'power' AND type = 'Int8') = 1 AND
        countIf(name = 'drift' AND type = 'Int8') = 1 AND
        countIf(name = 'distance' AND type = 'UInt32') = 1 AND
        countIf(name = 'azimuth' AND type = 'UInt16') = 1 AND
        countIf(name = 'band' AND type = 'Int32') = 1 AND
        countIf(name = 'mode' AND type = 'FixedString(8)') = 1 AND
        countIf(name = 'version' AND type = 'String') = 1 AND
        countIf(name = 'code' AND type = 'Int8') = 1 AND
        countIf(name = 'column_count' AND type = 'UInt8') = 1 AND
        countIf(name = 'source' AND type = 'LowCardinality(String)') = 1,
        1, 0
    )
    FROM system.columns
    WHERE database = 'wspr' AND table = 'bronze'
);


-- ==============================================================================
-- 7. C Struct Size Constant (for runtime verification)
-- ==============================================================================
-- sizeof(WSPRSpot) in ionis-cuda's wspr_structs.h, which describes the old 17-column
-- layout (see the header); nothing in the ingest path checks it any more.
-- NOTE: ClickHouse functions are global, cannot use database prefix
CREATE OR REPLACE FUNCTION fn_wspr_expected_struct_size AS () -> 128;


-- ==============================================================================
-- 8. Data Integrity View (for monitoring)
-- ==============================================================================
CREATE OR REPLACE VIEW wspr.v_data_integrity AS
SELECT
    count() AS total_rows,
    -- the source's own 0 (frequency unknown; silver rejects it). A 'MHz' row's 0 is a
    -- 2200 m or 630 m frequency cut to whole MHz, a real spot, so it is not counted.
    countIf(frequency = 0 AND frequency_precision = 'Hz') AS zero_frequency,
    countIf(timestamp = toDateTime(0)) AS zero_timestamp,
    countIf(callsign = '') AS empty_callsign,
    countIf(reporter = '') AS empty_reporter,
    -- every source line has 15 columns; the name is the view's own and is kept
    countIf(column_count != 15) AS non_v2_rows,
    min(timestamp) AS earliest_spot,
    max(timestamp) AS latest_spot
FROM wspr.bronze;


-- ==============================================================================
-- 9. Daily Summary Materialized View (optional)
-- ==============================================================================
-- Uncomment to enable automatic daily aggregation for dashboards
-- CREATE MATERIALIZED VIEW IF NOT EXISTS wspr.mv_spots_daily
-- ENGINE = SummingMergeTree()
-- PARTITION BY toYYYYMM(day)
-- ORDER BY (day, band, mode)
-- AS SELECT
--     toDate(timestamp) AS day,
--     band,
--     mode,
--     count() AS spot_count,
--     uniqExact(callsign) AS unique_tx,
--     uniqExact(reporter) AS unique_rx,
--     avg(snr) AS avg_snr,
--     max(distance) AS max_distance
-- FROM wspr.bronze
-- GROUP BY day, band, mode;
