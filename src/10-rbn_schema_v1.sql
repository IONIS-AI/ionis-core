-- ============================================================================
-- ionis-core: RBN Raw Spots Schema v1
-- ============================================================================
-- Reverse Beacon Network daily archive: one row per CSV line, CW/RTTY/PSK spots, 2009-present.
-- Daily ZIPs from https://data.reversebeacon.net/rbn_history/
--
-- Design notes:
--   - Separate 'rbn' database — clean separation from wspr/solar
--   - IONIS band code (Int32) computed from the exact frequency in Hz
--   - Frequency in Hz (UInt64). RBN sends kHz with a tenth (7032.9); Hz keeps it.
--     Spec 2.0.0. Before it, whole kHz (UInt32) with the tenth dropped; an existing
--     table moves by fleet-ops rbn-reload.yml (reload from the daily files, then swap)
--   - String for callsigns — RBN calls vary (KM3T-3, W3LPL, BH4RXP)
--   - 'spot_type' = CSV 'mode' column (CQ/BEACON/DX/NCDXF B) — renamed for clarity
--   - 'tx_mode' = actual modulation (CW/RTTY/PSK31) — absent in 2009-2010 files
--   - Int16 for SNR — RBN range -9 to 173 exceeds Int8 max of 127
--   - LowCardinality for spot_type/tx_mode — only ~5 distinct values
--   - Beacons/NCDXF kept — valuable propagation indicators
--   - No id column — RBN has no native ID; timestamp+band+dx_call is natural key
--   - Partitioned by month for efficient time-range queries
-- ============================================================================

-- 1. Create database
CREATE DATABASE IF NOT EXISTS rbn;

-- 2. Create raw spots table
CREATE TABLE IF NOT EXISTS rbn.bronze (
    timestamp   DateTime                COMMENT 'Spot timestamp UTC',
    de_call     String                  COMMENT 'RBN skimmer callsign',
    de_pfx      String                  COMMENT 'Skimmer DXCC prefix',
    de_cont     FixedString(2)          COMMENT 'Skimmer continent (NA, EU, AS, AF, SA, OC)',
    frequency   UInt64                  COMMENT 'Frequency in Hz; RBN sends kHz with a tenth, kept exactly',
    band        Int32                   COMMENT 'ADIF band ID via bands.GetBand()',
    dx_call     String                  COMMENT 'Spotted station callsign',
    dx_pfx      String                  COMMENT 'Spotted station DXCC prefix',
    dx_cont     FixedString(2)          COMMENT 'Spotted station continent',
    spot_type   LowCardinality(String)  COMMENT 'CQ, BEACON, DX, NCDXF B',
    snr         Int16                   COMMENT 'Signal strength dB (real measurement)',
    speed       Int16                   COMMENT 'CW WPM or RTTY baud as sent, negative included; 0 if absent',
    tx_mode     LowCardinality(String)  COMMENT 'CW, RTTY, PSK31 (empty if absent)'
) ENGINE = MergeTree()
PARTITION BY toYYYYMM(timestamp)
ORDER BY (timestamp, band, dx_call)
SETTINGS index_granularity = 8192
COMMENT 'RBN daily archive spots, one row per CSV line, 2009 to yesterday (spec: docs/spec/rbn.bronze.yaml)';
