-- =============================================================================
-- File.........: 54-solar_asof_versions.sql
-- Description..: Solar values as of when we first saw them (row versions), and GFZ Hp30
-- Engine.......: MergeTree, append-only (versions); MergeTree via staging + EXCHANGE (hp30_bronze)
-- Population...: solar-kp-ingest, solar-sfi-ingest, solar-ssn-ingest, solar-hp30-ingest,
--                solar-kp-noaa-versions (ionis-apps), and their backfill from the kept copies
--
-- WHY (KI7MT/ki7mt-ai-lab-devel#78:B6). A daily index published for a day is not what a
-- forecaster had on that day: GFZ's Kp is provisional and later definitive, SIDC revises
-- its sunspot numbers, Penticton corrects flux, and NOAA's planetary Kp is an estimate
-- that settles over the following hours. The *_bronze tables hold only the latest copy of
-- each file (each load replaces the table whole), so the value a model could have known at
-- time t is gone. HamSCI's review of the V28 plan named the effect: daily SFI/Kp joined by
-- date leak future space weather into the training rows (hindcast, not nowcast).
--
-- WHAT A VERSION IS. One row per key (the interval or day) per distinct set of values, in
-- the order they were first seen. A load inserts a row for a key only when its values
-- differ from that key's latest version, so an unchanged file adds nothing, a revision adds
-- one row, and a value that goes A -> B -> A adds three. Nothing is ever updated or deleted.
--
-- first_seen is the FETCH time of the kept raw copy the version was first seen in: the
-- fetched_at in that copy's .meta.json, or for a copy without one, the HHMMSS in its name
-- under the dated directory. Not the load time: a backfill loads late but dates correctly.
-- The value as of time t is the latest version with first_seen <= t.
--
-- BEFORE THE RAW LAYER. Dated raw copies exist from 2026-12-11/12. A version present in the
-- first kept copy of a file was published at some unknown time before that fetch, so it is
-- stored with asof_known = 0 and first_seen = that first fetch time, an upper bound
-- (SOURCE-1 in each table's spec). It is a valid as-of value from first_seen on; for an
-- observation before first_seen there is no as-of value and silver flags the row hindcast.
--
-- PROGRESS. Every kept copy a loader processes gets a row in solar.ingest_log (file_path =
-- the kept copy), even when it adds no version, so freshness is measured on copies
-- processed, not on values changed, and a replay skips copies already done.
--
-- *_bronze stays the current snapshot; nothing that reads it changes.
-- =============================================================================

CREATE DATABASE IF NOT EXISTS solar;

-- GFZ Kp and ap (solar.kp_bronze), every 3-hour interval since 1932.
CREATE TABLE IF NOT EXISTS solar.kp_versions
(
    observed_at    DateTime64(0, 'UTC')      COMMENT 'Start of the 3-hour interval, UTC (kp_bronze.observed_at)',
    kp             Nullable(Float32)         COMMENT 'Kp, real-valued; NULL where GFZ publishes -1',
    ap             Nullable(UInt16)          COMMENT 'ap; NULL where GFZ publishes -1',
    definitive     Nullable(UInt8)           COMMENT 'D: 1 definitive, 0 provisional',
    first_seen     DateTime('UTC')           COMMENT 'Fetch time of the kept copy this version first appeared in (for asof_known = 0, the first kept copy: an upper bound)',
    asof_known     UInt8                     COMMENT '1: first appeared between the previous kept copy and first_seen; 0: already in the first kept copy, published at an unknown earlier time (SOURCE-1)',
    source_file    String                    COMMENT 'The kept raw copy, relative to the raw directory (history/YYYY/MM/DD/HHMMSS-<file>.gz)',
    source_sha256  String                    COMMENT 'SHA-256 of that copy, as its .meta.json holds it, or computed when it has none',
    ingested_at    DateTime DEFAULT now()
)
ENGINE = MergeTree
ORDER BY (observed_at, ingested_at)
SETTINGS index_granularity = 8192;

-- Penticton 10.7 cm flux (solar.sfi_bronze), up to three measurements a day since 2004.
CREATE TABLE IF NOT EXISTS solar.sfi_versions
(
    observed_at    DateTime                  COMMENT 'fluxdate + fluxtime, UTC (sfi_bronze.observed_at)',
    julian         Float64                   COMMENT 'fluxjulian: the exact time. With observed_at, the key: Penticton has published two readings in the same rounded hour (49 such hours)',
    observed_flux  Nullable(Float32)         COMMENT 'fluxobsflux, sfu',
    adjusted_flux  Nullable(Float32)         COMMENT 'fluxadjflux (to 1 AU), sfu',
    ursi_flux      Nullable(Float32)         COMMENT 'fluxursi, sfu',
    first_seen     DateTime('UTC')           COMMENT 'Fetch time of the kept copy this version first appeared in (for asof_known = 0, the first kept copy: an upper bound)',
    asof_known     UInt8                     COMMENT '1: first appeared between the previous kept copy and first_seen; 0: already in the first kept copy, published at an unknown earlier time (SOURCE-1)',
    source_file    String                    COMMENT 'The kept raw copy, relative to the raw directory',
    source_sha256  String                    COMMENT 'SHA-256 of that copy',
    ingested_at    DateTime DEFAULT now()
)
ENGINE = MergeTree
ORDER BY (observed_at, julian, ingested_at)
SETTINGS index_granularity = 8192;

-- SIDC daily sunspot number (solar.ssn_bronze), every day since 1818.
CREATE TABLE IF NOT EXISTS solar.ssn_versions
(
    observed_on    Date32                    COMMENT 'The day (ssn_bronze.observed_on); Date32 holds 1818 on, as ssn_bronze does (76,305 distinct days)',
    ssn            Nullable(Int16)           COMMENT 'Daily total sunspot number; NULL where SIDC publishes -1',
    ssn_stddev     Nullable(Float32)         COMMENT 'Its standard deviation',
    observations   Nullable(UInt16)          COMMENT 'Number of observations',
    definitive     Nullable(UInt8)           COMMENT '1 definitive, 0 provisional',
    first_seen     DateTime('UTC')           COMMENT 'Fetch time of the kept copy this version first appeared in (for asof_known = 0, the first kept copy: an upper bound)',
    asof_known     UInt8                     COMMENT '1: first appeared between the previous kept copy and first_seen; 0: already in the first kept copy, published at an unknown earlier time (SOURCE-1)',
    source_file    String                    COMMENT 'The kept raw copy, relative to the raw directory',
    source_sha256  String                    COMMENT 'SHA-256 of that copy',
    ingested_at    DateTime DEFAULT now()
)
ENGINE = MergeTree
ORDER BY (observed_on, ingested_at)
SETTINGS index_granularity = 8192;

-- NOAA SWPC planetary Kp estimate (products/noaa-planetary-k-index.json, a 7-day window).
-- The nowcast: what a forecaster actually had within hours of the interval. It has no
-- bronze table; GFZ is the source of record (42-solar_kp_bronze.sql). station_count rises
-- as late magnetometer data arrive, which is the estimate settling.
CREATE TABLE IF NOT EXISTS solar.kp_noaa_versions
(
    observed_at    DateTime64(0, 'UTC')      COMMENT 'time_tag: start of the 3-hour interval, UTC',
    kp             Nullable(Float32)         COMMENT 'Kp, as sent',
    a_running      Nullable(UInt16)          COMMENT 'a_running, as sent',
    station_count  Nullable(UInt8)           COMMENT 'station_count: magnetometers in the estimate',
    first_seen     DateTime('UTC')           COMMENT 'Fetch time of the kept copy this version first appeared in (for asof_known = 0, the first kept copy: an upper bound)',
    asof_known     UInt8                     COMMENT '1: first appeared between the previous kept copy and first_seen; 0: already in the first kept copy, published at an unknown earlier time (SOURCE-1)',
    source_file    String                    COMMENT 'The kept raw copy, relative to the raw directory',
    source_sha256  String                    COMMENT 'SHA-256 of that copy',
    ingested_at    DateTime DEFAULT now()
)
ENGINE = MergeTree
ORDER BY (observed_at, ingested_at)
SETTINGS index_granularity = 8192;

-- GFZ Hp30 and ap30: the half-hourly member of the Hpo family, since 1985.
-- Source: https://kp.gfz.de/app/files/Hp30_ap30_complete_series.txt, CC BY 4.0.
-- Produced by Geomagnetic Observatory Niemegk, GFZ Helmholtz Centre for Geosciences.
-- Cite: Yamazaki et al. (2024), ESS Open Archive, doi:10.22541/essoar.171838396.68563140/v1,
-- and Matzka et al. (2024), Geomagnetic Hpo index V. 3.0, GFZ Data Services, doi:10.5880/Hpo.0003.
-- Same format and same pattern as kp_bronze: every line a row, re-fetched whole, staged,
-- count checked, EXCHANGE TABLES. Missing data is -1.000 (Hp30) and -1 (ap30): NULL here.
-- D is "currently always 0, reserved", so revisions are visible only in hp30_versions.
CREATE TABLE IF NOT EXISTS solar.hp30_bronze
(
    observed_at  Nullable(DateTime64(0, 'UTC')) COMMENT 'YYYY MM DD hh.h: start of the 30-minute interval, UTC',
    hour_mid     Nullable(Float32)  COMMENT 'hh._m: hour of the interval midpoint',
    days         Nullable(Float64)  COMMENT 'days: days since 1932-01-01 00:00 UT, interval start',
    days_mid     Nullable(Float64)  COMMENT 'days_m: same, interval midpoint',
    hp30         Nullable(Float32)  COMMENT 'Hp30; NULL where GFZ publishes -1.000',
    ap30         Nullable(UInt16)   COMMENT 'ap30; NULL where GFZ publishes -1',
    definitive   Nullable(UInt8)    COMMENT 'D: reserved by GFZ, currently always 0',
    line_no      UInt32             COMMENT 'Line number in the source file, 1-based, comments counted',
    raw_line     String             COMMENT 'The line exactly as the file holds it',
    parse_error  String             COMMENT 'Why the line could not be read; empty when it was',
    source_file  LowCardinality(String),
    ingested_at  DateTime DEFAULT now()
)
ENGINE = MergeTree
ORDER BY (source_file, line_no)
SETTINGS index_granularity = 8192;

CREATE TABLE IF NOT EXISTS solar.hp30_versions
(
    observed_at    DateTime64(0, 'UTC')      COMMENT 'Start of the 30-minute interval, UTC (hp30_bronze.observed_at)',
    hp30           Nullable(Float32)         COMMENT 'Hp30; NULL where GFZ publishes -1.000',
    ap30           Nullable(UInt16)          COMMENT 'ap30; NULL where GFZ publishes -1',
    definitive     Nullable(UInt8)           COMMENT 'D, as sent (reserved, currently 0)',
    first_seen     DateTime('UTC')           COMMENT 'Fetch time of the kept copy this version first appeared in (for asof_known = 0, the first kept copy: an upper bound)',
    asof_known     UInt8                     COMMENT '1: first appeared between the previous kept copy and first_seen; 0: already in the first kept copy, published at an unknown earlier time (SOURCE-1)',
    source_file    String                    COMMENT 'The kept raw copy, relative to the raw directory',
    source_sha256  String                    COMMENT 'SHA-256 of that copy',
    ingested_at    DateTime DEFAULT now()
)
ENGINE = MergeTree
ORDER BY (observed_at, ingested_at)
SETTINGS index_granularity = 8192;
