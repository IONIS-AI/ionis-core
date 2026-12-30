-- Generated from scripts/silver/data_mgmt.gap_register/ddl.sql by scripts/silver/gen_src_ddl.py: edit that
-- file, then run the generator. make test checks this copy matches it.
CREATE DATABASE IF NOT EXISTS data_mgmt;

-- data_mgmt.gap_register (docs/spec/data_mgmt.gap_register.yaml) in database db: the register, and the
-- build's working tables for the three WSPR feeds (wspr, wsprdaemon_spots, wsprdaemon_noise).
--
-- Inputs, given before the build (build_production.sh, or a case's rows):
--   wspr_recorded_days    RULE-2: the days wspr.bronze's own spec records as defective or short
--   wd_kept_files         RULE-3: each kept WsprDaemon file, its size and its Parquet footer count
--   wspr_kept_files       RULE-2: each kept WSPR file (monthly CSV, daily wspr.live file), its days and size
-- Written by day_status.sql, read by build.sql:
--   wspr_day_status, wd_day_status   each day's state before hours are looked at
CREATE TABLE IF NOT EXISTS data_mgmt.gap_register
(
    build_id   UInt32,
    feed       Enum8('wspr' = 1, 'wsprdaemon_spots' = 2, 'wsprdaemon_noise' = 3, 'rbn' = 4, 'pskr_legacy' = 5,
                     'pskr_capture' = 6, 'dscovr' = 7),
    substream  LowCardinality(String),
    start      DateTime('UTC'),
    end        DateTime('UTC'),
    state      Enum8('observed' = 1, 'gap' = 2, 'partial' = 3),
    precision  Enum8('second' = 1, 'minute' = 2, 'hour' = 3, 'day' = 4),
    time_basis Enum8('spot time' = 1, 'receive time' = 2, 'file day' = 3),
    reason     LowCardinality(String),
    evidence   String
)
ENGINE = MergeTree
ORDER BY (build_id, feed, substream, start);

CREATE TABLE IF NOT EXISTS data_mgmt.wspr_recorded_days
(
    day    Date,
    defect String   -- the wspr.bronze defect that records the day short, e.g. 'wspr.bronze OURS-12'
)
ENGINE = MergeTree
ORDER BY day;

CREATE TABLE IF NOT EXISTS data_mgmt.wd_kept_files
(
    feed        Enum8('wsprdaemon_spots' = 2, 'wsprdaemon_noise' = 3),
    day         Date,
    file_path   String,
    file_size   UInt64,
    footer_rows UInt64
)
ENGINE = MergeTree
ORDER BY (feed, day);

CREATE TABLE IF NOT EXISTS data_mgmt.wspr_day_status
(
    day      Date,
    state    Enum8('observed' = 1, 'partial' = 3),
    reason   LowCardinality(String),
    evidence String
)
ENGINE = ReplacingMergeTree
ORDER BY day;

CREATE TABLE IF NOT EXISTS data_mgmt.wd_day_status
(
    feed     Enum8('wsprdaemon_spots' = 2, 'wsprdaemon_noise' = 3),
    day      Date,
    state    Enum8('observed' = 1, 'gap' = 2, 'partial' = 3),
    reason   LowCardinality(String),
    evidence String
)
ENGINE = ReplacingMergeTree
ORDER BY (feed, day);

-- The build record's per-day evidence (the spec's freshness check), one row per feed and day of each build,
-- kept with the intervals: a later reader compares a day's row in the build it read with a newer build's,
-- or with the inputs as they stand, so a changed input reopens what was built from it. Written by days.sql.
CREATE TABLE IF NOT EXISTS data_mgmt.gap_register_days
(
    build_id UInt32,
    feed     Enum8('wspr' = 1, 'wsprdaemon_spots' = 2, 'wsprdaemon_noise' = 3),
    day      Date,
    rows     UInt64,    -- bronze rows of the day (wspr: spot day; WsprDaemon: file day)
    content  UInt64,    -- the sum of a hash of each of those rows, every column but our own load time
    load     String     -- WsprDaemon: the day's latest load record and its kept file, as RULE-3 reads them
)
ENGINE = MergeTree
ORDER BY (build_id, feed, day);

-- The kept WSPR files (gap_register RULE-2's inventory, as wd_kept_files is WsprDaemon's): every input
-- wspr.bronze's spec names on disk (the monthly wsprspots CSVs, the daily wspr.live files, each refetch
-- folder's files, the bronze export), the days each holds, its size and modification time. Filled by
-- the runner for the build reading it (staging).
CREATE TABLE IF NOT EXISTS data_mgmt.wspr_kept_files
(
    path      String,
    day_from  Date,
    day_to    Date,
    file_size UInt64,
    modified  DateTime('UTC')
)
ENGINE = MergeTree
ORDER BY path;

-- Each register build's load records, per feed and day (the spec's freshness check: "the register's build
-- record keeps, per feed and day, the load records it read"): for wspr, the latest ingest_log record of
-- each file holding the day (its monthly CSV, its daily wspr.live file) and the kept files; for
-- WsprDaemon, the latest load record of the day's file, its loaded_at included, and the kept file. Kept
-- for a reader to compare at extraction against the build it names; the runner never compares it, so
-- nothing built is reopened by it. Written by loads.sql.
CREATE TABLE IF NOT EXISTS data_mgmt.gap_register_loads
(
    build_id     UInt32,
    feed         Enum8('wspr' = 1, 'wsprdaemon_spots' = 2, 'wsprdaemon_noise' = 3),
    day          Date,
    load_records String,
    kept_files   String
)
ENGINE = MergeTree
ORDER BY (build_id, feed, day);
