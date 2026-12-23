-- Generated from scripts/silver/wspr.wsprdaemon_silver/ddl.sql by scripts/silver/gen_src_ddl.py: edit that
-- file, then run the generator. make test checks this copy matches it.
CREATE DATABASE IF NOT EXISTS wspr;

-- wspr.wsprdaemon_silver (docs/spec/wspr.wsprdaemon_silver.yaml) and its reject records, in database
-- db. Each bronze row of a built day is in exactly one: the table, or the rejects with the first
-- rule that rejected it (the spec's reconciliation), both keyed on bronze's key (RULE-13).
CREATE TABLE IF NOT EXISTS wspr.wsprdaemon_silver
(
    spot_id        UInt64,
    time           DateTime('UTC'),
    cycle          DateTime('UTC'),
    code           Int8,
    mode           Enum8('WSPR-2' = 1, 'WSPR-15' = 2, 'FST4W-120' = 3, 'FST4W-300' = 4, 'FST4W-900' = 5, 'FST4W-1800' = 6),
    mode_ambiguous Bool,
    version        LowCardinality(Nullable(String)),
    tx_sign        LowCardinality(String),
    wd_band        Int16,
    tx_call        LowCardinality(String),
    tx_hashed      Bool,
    rx_sign        LowCardinality(String),
    rx_id          LowCardinality(String),
    tx_grid        FixedString(4),
    rx_grid        FixedString(4),
    tx_lat         Float32,
    tx_lon         Float32,
    rx_lat         Float32,
    rx_lon         Float32,
    band           Int32,
    frequency_hz   UInt64,
    segment        Enum8('main' = 1, 'eu' = 2),
    snr            Int8,
    power_dbm      Int8,
    drift          Nullable(Int8),
    dt             Float32,
    c2_noise       Nullable(Float32),
    rms_noise      Nullable(Float32),
    sync_quality   Nullable(UInt16),
    decode_cycles  Nullable(UInt32),
    blocksize      Nullable(UInt16),
    metric         Int32,
    osd_decode     Nullable(UInt8),
    nhardmin       Nullable(UInt16),
    ipass          Nullable(UInt8),
    jitter         Nullable(Int16),
    ov_count       Nullable(UInt32),
    proxy_upload   Nullable(UInt8),
    distance_km    UInt32,
    azimuth        Nullable(UInt16),
    vertex_lat     Nullable(Float32),
    mid_lat        Nullable(Float32),
    mid_lon        Nullable(Float32),
    mid_solar_hour Nullable(Float32),
    high_latitude  Nullable(Bool),
    path_class     Enum8('same_square' = 1, 'short' = 2, 'long_possible' = 3)
)
ENGINE = MergeTree
PARTITION BY toYYYYMM(time)
ORDER BY (time, rx_sign, rx_id, tx_sign, wd_band);

CREATE TABLE IF NOT EXISTS wspr.wsprdaemon_silver_rejects
(
    time           DateTime('UTC'),
    rx_sign        LowCardinality(String),
    rx_id          LowCardinality(String),
    tx_sign        LowCardinality(String),
    wd_band        Int16,
    rule           LowCardinality(String),
    defect         LowCardinality(String),
    cycle          DateTime('UTC'),
    tx_call        LowCardinality(String),
    band           Int32,
    segment        Enum8('main' = 1, 'eu' = 2),
    code           Int8,
    mode           Nullable(Enum8('WSPR-2' = 1, 'WSPR-15' = 2, 'FST4W-120' = 3, 'FST4W-300' = 4, 'FST4W-900' = 5, 'FST4W-1800' = 6)),
    mode_ambiguous Bool
)
ENGINE = MergeTree
PARTITION BY toYYYYMM(time)
ORDER BY (rule, time, rx_sign, rx_id, tx_sign, wd_band);
