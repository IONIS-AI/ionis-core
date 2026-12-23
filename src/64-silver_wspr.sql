-- Generated from scripts/silver/wspr.silver/ddl.sql by scripts/silver/gen_src_ddl.py: edit that
-- file, then run the generator. make test checks this copy matches it.
CREATE DATABASE IF NOT EXISTS wspr;

-- wspr.silver (docs/spec/wspr.silver.yaml) and its reject records, in database db. Each bronze row of a
-- built day is in exactly one: the table, or the rejects with the first rule that rejected it.
-- silver_reupload_uncertain names the rows RULE-17 counts apart: a match involving an MHz row.
CREATE TABLE IF NOT EXISTS wspr.silver
(
    spot_id              UInt64,
    source               Enum8('archive' = 1, 'wspr.live refetch' = 2, 'wspr.live daily' = 3, 'bronze 2026-05 export' = 4),
    timestamp            DateTime('UTC'),
    cycle                DateTime('UTC'),
    code                 Int8,
    mode                 Enum8('WSPR-2' = 1, 'WSPR-15' = 2, 'FST4W-120' = 3, 'FST4W-300' = 4, 'FST4W-900' = 5, 'FST4W-1800' = 6, 'unknown' = 7),
    mode_ambiguous       Bool,
    version              LowCardinality(String),
    decoder_generation   LowCardinality(Nullable(String)),
    tx_call              LowCardinality(String),
    rx_call              LowCardinality(String),
    tx_code              Nullable(UInt32),
    rx_code              Nullable(UInt32),
    tx_grid              FixedString(4),
    rx_grid              FixedString(4),
    rx_grid_from_tx      Bool,
    tx_lat               Float32,
    tx_lon               Float32,
    rx_lat               Float32,
    rx_lon               Float32,
    band                 Int32,
    frequency_hz         Nullable(UInt64),
    frequency_precision  Enum8('Hz' = 1, 'MHz' = 2),
    snr                  Int8,
    power_dbm            Int8,
    drift                Int8,
    distance_km          UInt32,
    azimuth              Nullable(UInt16),
    vertex_lat           Nullable(Float32),
    mid_lat              Nullable(Float32),
    mid_lon              Nullable(Float32),
    mid_solar_hour       Nullable(Float32),
    tx_solar_elevation   Float32,
    rx_solar_elevation   Float32,
    mid_solar_elevation  Nullable(Float32),
    high_latitude        Nullable(Bool),
    path_class           Enum8('same_square' = 1, 'short' = 2, 'long_possible' = 3),
    coverage_unknown     Bool,
    placeholder_receiver Bool,
    receiver_multi_field Bool,
    is_reupload          Bool,
    in_reporting_view    Bool,
    group_id             UInt64,
    group_n              UInt16,
    group_members        Array(UInt64),
    group_freq_spread_hz Nullable(UInt32),
    group_snr_min        Int8,
    group_snr_max        Int8,
    group_versions       UInt8,
    alias_suspect        Bool,
    is_singleton         Nullable(Bool),
    crowding             Nullable(UInt16)
)
ENGINE = MergeTree
PARTITION BY toYYYYMM(timestamp)
ORDER BY (timestamp, rx_call, tx_call, spot_id);

CREATE TABLE IF NOT EXISTS wspr.silver_rejects
(
    spot_id        UInt64,
    timestamp      DateTime('UTC'),
    cycle          DateTime('UTC'),
    rx_call        LowCardinality(String),
    tx_call        LowCardinality(String),
    band           Int32,
    code           Int8,
    mode           Enum8('WSPR-2' = 1, 'WSPR-15' = 2, 'FST4W-120' = 3, 'FST4W-300' = 4, 'FST4W-900' = 5, 'FST4W-1800' = 6, 'unknown' = 7),
    mode_ambiguous Bool,
    rule           LowCardinality(String),
    defect         LowCardinality(String)
)
ENGINE = MergeTree
PARTITION BY toYYYYMM(timestamp)
ORDER BY (rule, timestamp, spot_id);

CREATE TABLE IF NOT EXISTS wspr.silver_reupload_uncertain
(
    spot_id   UInt64,
    timestamp DateTime('UTC')
)
ENGINE = MergeTree
PARTITION BY toYYYYMM(timestamp)
ORDER BY (timestamp, spot_id);
