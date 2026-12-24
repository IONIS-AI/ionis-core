-- Generated from scripts/silver/station.site/ddl.sql by scripts/silver/gen_src_ddl.py: edit that
-- file, then run the generator. make test checks this copy matches it.
CREATE DATABASE IF NOT EXISTS station;

-- The station registry (docs/spec/station.site.yaml, station.device.yaml) in database db: site and
-- device, versioned by registry_version, and the build's inputs and outputs per silver end:
-- site_evidence (one row per end of an accepted silver row, with bronze's locator) and site_end_code
-- (the site and device each end is evidence for, or why it was excluded).
CREATE TABLE IF NOT EXISTS station.site
(
    registry_version UInt32,
    built_at         DateTime('UTC'),
    site_id          UInt32,
    callsign         String,
    square           FixedString(4),
    locator          String,
    locators         Array(String),
    status           Enum8('verified' = 1, 'provisional' = 2, 'portable' = 3, 'ambiguous' = 4, 'withdrawn' = 5),
    first_seen       Nullable(DateTime('UTC')),
    last_seen        Nullable(DateTime('UTC')),
    n_days           UInt32,
    n_rows           UInt64,
    sources          Array(Enum8('wspr_tx' = 1, 'wspr_rx' = 2, 'wd_tx' = 3, 'wd_rx' = 4))
)
ENGINE = MergeTree
ORDER BY (registry_version, site_id);

CREATE TABLE IF NOT EXISTS station.device
(
    registry_version UInt32,
    device_id        UInt32,
    site_id          UInt32,
    rx_sign          String,
    rx_id            String,
    status           Enum8('active' = 1, 'withdrawn' = 2),
    first_seen       Nullable(DateTime('UTC')),
    last_seen        Nullable(DateTime('UTC')),
    n_days           UInt32,
    n_rows           UInt64
)
ENGINE = MergeTree
ORDER BY (registry_version, device_id);

-- One row per end of an accepted silver row. ref is wspr.silver's spot_id for a WSPR row, a hash of
-- bronze's key for a WsprDaemon row; locator is bronze's, as reported.
CREATE TABLE IF NOT EXISTS station.site_evidence
(
    source               Enum8('wspr' = 1, 'wd' = 2),
    role                 Enum8('tx' = 1, 'rx' = 2),
    ref                  UInt64,
    time                 DateTime('UTC'),
    callsign             String,
    locator              String,
    rx_id                String,
    in_silver            Bool,
    placeholder_receiver Bool,
    receiver_multi_field Bool,
    rx_grid_from_tx      Bool,
    tx_hashed            Bool,
    linked_to_hashed     Bool
)
ENGINE = MergeTree
ORDER BY (source, role, ref);

CREATE TABLE IF NOT EXISTS station.site_end_code
(
    registry_version UInt32,
    source           Enum8('wspr' = 1, 'wd' = 2),
    role             Enum8('tx' = 1, 'rx' = 2),
    ref              UInt64,
    time             DateTime('UTC'),
    site_id          Nullable(UInt32),
    device_id        Nullable(UInt32),
    excluded         LowCardinality(String)
)
ENGINE = MergeTree
PARTITION BY toYYYYMM(time)   -- codes.sql reads one day at a time
ORDER BY (registry_version, source, role, ref);
