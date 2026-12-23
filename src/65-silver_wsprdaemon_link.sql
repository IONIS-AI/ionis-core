-- Generated from scripts/silver/wspr.wsprdaemon_link/ddl.sql by scripts/silver/gen_src_ddl.py: edit that
-- file, then run the generator. make test checks this copy matches it.
CREATE DATABASE IF NOT EXISTS wspr;

-- wspr.wsprdaemon_link (docs/spec/wspr.wsprdaemon_link.yaml), in database db: one row per
-- wspr.wsprdaemon_silver row, keyed as that table.
CREATE TABLE IF NOT EXISTS wspr.wsprdaemon_link
(
    time         DateTime('UTC'),
    rx_sign      LowCardinality(String),
    rx_id        LowCardinality(String),
    tx_sign      LowCardinality(String),
    wd_band      Int16,
    link         Enum8('selected' = 1, 'other_linked' = 2, 'unlinked' = 3),
    spot_id      Nullable(UInt64),
    link_by_rule Bool
)
ENGINE = MergeTree
PARTITION BY toYYYYMM(time)
ORDER BY (time, rx_sign, rx_id, tx_sign, wd_band);
