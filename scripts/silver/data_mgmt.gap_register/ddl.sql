-- data_mgmt.gap_register (docs/spec/data_mgmt.gap_register.yaml) in database db: the register, and the
-- build's working tables for the three WSPR feeds (wspr, wsprdaemon_spots, wsprdaemon_noise).
--
-- Inputs measured from kept files before the build (the pilot's measure step, or a case's rows):
--   wspr_day_check        RULE-2 (a): per day, bronze's ids against the union of its kept inputs' accepted
--                         ids, and whether a wspr.live file is among that day's inputs (its basis)
--   wspr_snapshot_ids     RULE-2 (b): the ids of the kept wspr.live file bronze took the day from
--   wspr_snapshot_pieces  RULE-2 (b): that file's pieces, each with the span it asked for, its line count, the
--                         lines outside the span, wspr.live's own count when one was recorded, and the date
--                         it was fetched (the snapshot's date)
--   wspr_accounted        RULE-2 (b): bronze ids wspr.live lacks that a recorded source difference accounts for
--   wd_kept_files         RULE-3: each kept WsprDaemon file, its size and its Parquet footer count
-- Written by day_status.sql, read by build.sql:
--   wspr_day_status, wd_day_status   each day's state before hours are looked at
CREATE TABLE IF NOT EXISTS {db:Identifier}.gap_register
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

CREATE TABLE IF NOT EXISTS {db:Identifier}.wspr_day_check
(
    day          Date,
    basis        Enum8('archive and wspr.live' = 1, 'archive only' = 2),
    inputs_match Bool,
    input_only   UInt64,   -- accepted input ids bronze lacks
    bronze_only  UInt64    -- bronze ids no input holds
)
ENGINE = MergeTree
ORDER BY day;

CREATE TABLE IF NOT EXISTS {db:Identifier}.wspr_snapshot_ids
(
    day           Date,
    id            UInt64,
    piece         LowCardinality(String),
    copy_rejected Bool     -- bronze's converter rejects this line
)
ENGINE = MergeTree
ORDER BY (day, id);

CREATE TABLE IF NOT EXISTS {db:Identifier}.wspr_snapshot_pieces
(
    day        Date,
    piece      LowCardinality(String),
    file       String,
    piece_from DateTime('UTC'),
    piece_to   DateTime('UTC'),
    lines      UInt64,
    outside    UInt64,             -- lines whose spot time lies outside [piece_from, piece_to)
    live_count Nullable(UInt64),   -- wspr.live's own count for the piece, as recorded when it was fetched
    taken      DateTime('UTC')     -- when the file was fetched (its modification time): the snapshot's date
)
ENGINE = MergeTree
ORDER BY (day, piece);

CREATE TABLE IF NOT EXISTS {db:Identifier}.wspr_accounted
(
    day    Date,
    id     UInt64,
    defect String   -- the wspr.bronze defect that records the source difference, e.g. 'wspr.bronze SOURCE-17'
)
ENGINE = MergeTree
ORDER BY (day, id);

CREATE TABLE IF NOT EXISTS {db:Identifier}.wd_kept_files
(
    feed        Enum8('wsprdaemon_spots' = 2, 'wsprdaemon_noise' = 3),
    day         Date,
    file_path   String,
    file_size   UInt64,
    footer_rows UInt64
)
ENGINE = MergeTree
ORDER BY (feed, day);

CREATE TABLE IF NOT EXISTS {db:Identifier}.wspr_day_status
(
    day      Date,
    state    Enum8('observed' = 1, 'partial' = 3),
    reason   LowCardinality(String),
    evidence String
)
ENGINE = ReplacingMergeTree
ORDER BY day;

CREATE TABLE IF NOT EXISTS {db:Identifier}.wd_day_status
(
    feed     Enum8('wsprdaemon_spots' = 2, 'wsprdaemon_noise' = 3),
    day      Date,
    state    Enum8('observed' = 1, 'gap' = 2, 'partial' = 3),
    reason   LowCardinality(String),
    evidence String
)
ENGINE = ReplacingMergeTree
ORDER BY (feed, day);
