-- ============================================================================
-- ionis-core: rbn.bronze's next layout, created as rbn.bronze_reload for a reload
-- ============================================================================
-- Not part of the schema apply (src/): fleet-ops rbn-reload.yml creates this table, loads every
-- RBN daily file into it with ionis-apps' rbn-ingest --full, compares it with rbn.bronze day by day
-- and swaps the two with EXCHANGE TABLES. src/10 and the spec's rbn.bronze change to this layout
-- when that swap is made.
--
-- Changes from src/10:
--   frequency  UInt32 whole kHz -> UInt64 Hz. RBN sends kHz with a tenth (7032.9); Hz keeps it.
--   speed      UInt16           -> Int16, so a negative speed is kept as sent, not stored as 0.
-- ============================================================================

CREATE TABLE IF NOT EXISTS rbn.bronze_reload (
    timestamp   DateTime                COMMENT 'Spot timestamp UTC',
    de_call     String                  COMMENT 'RBN skimmer callsign',
    de_pfx      String                  COMMENT 'Skimmer DXCC prefix',
    de_cont     FixedString(2)          COMMENT 'Skimmer continent (NA, EU, AS, AF, SA, OC)',
    frequency   UInt64                  COMMENT 'Frequency in Hz; RBN sends kHz with a tenth, kept exactly',
    band        Int32                   COMMENT 'IONIS band code, from the full-precision frequency',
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
COMMENT 'RBN daily archive spots, every line as RBN sent it; frequency in Hz';
