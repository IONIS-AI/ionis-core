-- Generated from scripts/silver/wspr.wsprdaemon_noise_silver/ddl.sql by scripts/silver/gen_src_ddl.py: edit that
-- file, then run the generator. make test checks this copy matches it.
CREATE DATABASE IF NOT EXISTS wspr;

-- wspr.wsprdaemon_noise_silver (docs/spec/wspr.wsprdaemon_noise_silver.yaml) and its reject records,
-- in database db. Each bronze row of a built day is in exactly one of them.
CREATE TABLE IF NOT EXISTS wspr.wsprdaemon_noise_silver
(
    time      DateTime('UTC'),
    cycle     DateTime('UTC'),
    rx_sign   LowCardinality(String),
    rx_id     LowCardinality(String),
    rx_grid   Nullable(FixedString(4)),
    rx_lat    Nullable(Float32),
    rx_lon    Nullable(Float32),
    band      Int32,
    segment   Enum8('main' = 1, 'eu' = 2),
    rms_level Nullable(Float32),
    c2_level  Nullable(Float32),
    ov        Nullable(UInt32),
    off_grid  Bool
)
ENGINE = MergeTree
PARTITION BY toYYYYMM(time)
ORDER BY (time, rx_sign, rx_id, band, segment);

CREATE TABLE IF NOT EXISTS wspr.wsprdaemon_noise_silver_rejects
(
    time     DateTime('UTC'),
    site     LowCardinality(String),
    receiver LowCardinality(String),
    label    LowCardinality(String),
    rule     LowCardinality(String),
    defect   LowCardinality(String)
)
ENGINE = MergeTree
PARTITION BY toYYYYMM(time)
ORDER BY (rule, time, site, receiver, label);
