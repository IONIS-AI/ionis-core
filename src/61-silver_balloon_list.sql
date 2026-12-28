-- Generated from scripts/silver/wspr.balloon_list/ddl.sql by scripts/silver/gen_src_ddl.py: edit that
-- file, then run the generator. make test checks this copy matches it.
CREATE DATABASE IF NOT EXISTS wspr;

-- wspr.balloon_list (docs/spec/wspr.balloon_list.yaml): the table. Parameter: db, the database it
-- is created in (wspr in production, a case database in the tests).
CREATE TABLE IF NOT EXISTS wspr.balloon_list
(
    list_version   UInt32                 COMMENT 'the list version, never changed once written (RULE-1)',
    bronze_through Date                   COMMENT 'the last UTC day of bronze this version read',
    callsign       String                 COMMENT 'wspr.bronze callsign, null bytes stripped (RULE-2)',
    flag_reason    LowCardinality(String) COMMENT 'velocity_day or type2_telemetry',
    flag_date      Date                   COMMENT 'the UTC day it moved; 1970-01-01 for type2_telemetry',
    daily_squares  UInt16                 COMMENT 'distinct valid 4-character squares that day; 0 for type2_telemetry',
    total_spots    UInt64                 COMMENT 'its spots behind the entry'
)
ENGINE = MergeTree
ORDER BY (list_version, callsign, flag_date);

-- Each version's build record of bronze's rows per day (the reconciliation's completeness check): a later
-- version is frozen only when every day through its bronze_through holds at least the rows the earlier
-- versions' records give.
CREATE TABLE IF NOT EXISTS wspr.balloon_list_days
(
    list_version UInt32,
    feed         Enum8('wspr' = 1, 'wsprdaemon_spots' = 2),
    day          Date,
    rows         UInt64
)
ENGINE = MergeTree
ORDER BY (list_version, feed, day);
