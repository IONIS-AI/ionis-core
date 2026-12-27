-- solar.silver (docs/spec/solar.silver.yaml) built in full into database db from the versions and
-- bronze tables in database src. The table must be empty: the runner builds it in a staging database
-- and exchanges it with the production table only after its checks pass.
-- A value is the published decimal: a Float32 is read through its text, so 3.333 stays 3.333 rather
-- than 3.3329999446868896.

-- RULE-1: the versioned series, one row per version. is_latest is the version with the greatest
-- copy_order of its key: the hindcast value. A withdrawal is a version with NULL values.
INSERT INTO {db:Identifier}.silver
    (series, observed_at, interval_s, source, value, definitive, first_seen, copy_order, asof_known, withdrawn, is_latest)
SELECT s.1, toDateTime64(observed_at, 3, 'UTC'), 10800, 'gfz', s.2, definitive, first_seen, copy_order, asof_known,
       withdrawn, copy_order = max(copy_order) OVER (PARTITION BY observed_at)
FROM {src:Identifier}.kp_versions
ARRAY JOIN [('kp', toFloat64OrNull(toString(kp))), ('ap', toFloat64OrNull(toString(ap)))] AS s
SETTINGS max_partitions_per_insert_block = 0;

INSERT INTO {db:Identifier}.silver
    (series, observed_at, interval_s, source, value, first_seen, copy_order, asof_known, withdrawn, is_latest)
SELECT 'kp_noaa', toDateTime64(observed_at, 3, 'UTC'), 10800, 'noaa', toFloat64OrNull(toString(kp)), first_seen,
       copy_order, asof_known, withdrawn, copy_order = max(copy_order) OVER (PARTITION BY observed_at)
FROM {src:Identifier}.kp_noaa_versions
SETTINGS max_partitions_per_insert_block = 0;

INSERT INTO {db:Identifier}.silver
    (series, observed_at, interval_s, source, value, definitive, first_seen, copy_order, asof_known, withdrawn, is_latest)
SELECT s.1, toDateTime64(observed_at, 3, 'UTC'), 1800, 'gfz', s.2, definitive, first_seen, copy_order, asof_known,
       withdrawn, copy_order = max(copy_order) OVER (PARTITION BY observed_at)
FROM {src:Identifier}.hp30_versions
ARRAY JOIN [('hp30', toFloat64OrNull(toString(hp30))), ('ap30', toFloat64OrNull(toString(ap30)))] AS s
SETTINGS max_partitions_per_insert_block = 0;

INSERT INTO {db:Identifier}.silver
    (series, observed_at, interval_s, source, value, definitive, first_seen, copy_order, asof_known, withdrawn, is_latest)
SELECT 'ssn', toDateTime64(observed_on, 3, 'UTC'), 86400, 'sidc', toFloat64OrNull(toString(ssn)), definitive,
       first_seen, copy_order, asof_known, withdrawn, copy_order = max(copy_order) OVER (PARTITION BY observed_on)
FROM {src:Identifier}.ssn_versions
SETTINGS max_partitions_per_insert_block = 0;

-- RULE-2: each DRAO reading its own row, keyed by time, julian date and Carrington time. burst is the
-- hindcast's: on the latest version of a reading whose observed flux exceeds 1.5 times the median of
-- its UTC day's latest, not withdrawn, readings; the adjusted flux of that reading carries it too. Compared
-- in decimal, so a reading at exactly 1.5 times the median isn't flagged by a binary rounding; the
-- median (of two readings, their mean) is rounded to 4 places first, past DRAO's one decimal.
INSERT INTO {db:Identifier}.silver
    (series, observed_at, interval_s, source, value, julian, carrington, first_seen, copy_order, asof_known,
     withdrawn, is_latest, burst)
SELECT s.1, toDateTime64(observed_at, 3, 'UTC'), 0, 'drao', s.2, julian, carrington, first_seen, copy_order,
       asof_known, withdrawn, latest,
       latest AND coalesce(toDecimal128(toString(flux), 6) * 2 > toDecimal128(toString(round(day_median, 4)), 6) * 3, false)
FROM
(
    SELECT *, latest AND NOT withdrawn AND flux IS NOT NULL AS quiet_candidate,
           quantileExactInclusiveIf(0.5)(flux, quiet_candidate) OVER (PARTITION BY toDate(observed_at)) AS day_median
    FROM
    (
        SELECT *, toFloat64OrNull(toString(observed_flux)) AS flux,
               copy_order = max(copy_order) OVER (PARTITION BY observed_at, julian, carrington) AS latest
        FROM {src:Identifier}.sfi_versions
    )
)
ARRAY JOIN [('sfi_observed', flux), ('sfi_adjusted', toFloat64OrNull(toString(adjusted_flux)))] AS s
SETTINGS max_partitions_per_insert_block = 0;

-- RULE-3: GOES X-ray, one row per series and minute: the latest processing version of each satellite's
-- day, from the date's primary satellite (g16 to 2025-04-07, g18 from 2025-04-08); where the primary
-- has no record or a NULL flux, the first of g19, g18, g17, g16 (the primary left out) with a flux,
-- flagged xrs_fallback, source the satellite used. Each series chooses alone. With no flux anywhere,
-- the primary's record (else the first in that order) with its NULL.
INSERT INTO {db:Identifier}.silver (series, observed_at, interval_s, source, value, is_latest, xrs_fallback)
SELECT series, minute, 60, pick.1, pick.2, true, pick.3 > 0
FROM
(
    SELECT s.1 AS series, assumeNotNull(observed_at) AS minute,
           argMin((satellite, s.2, sat_rank), (s.2 IS NULL, sat_rank)) AS pick
    FROM
    (
        SELECT satellite, observed_at, toFloat64OrNull(toString(xrsb_flux)) AS xrsb,
               toFloat64OrNull(toString(xrsa_flux)) AS xrsa,
               if(satellite = if(toDate(observed_at) <= '2025-04-07', 'g16', 'g18'), 0,
                  indexOf(['g19', 'g18', 'g17', 'g16'], satellite)) AS sat_rank,
               arrayMap(x -> toUInt32(x), splitByChar('-', extract(file_path, '_v([0-9]+(?:-[0-9]+)*)\\.nc$'))) AS ver,
               extract(file_path, '_d([0-9]{8})_') AS file_day
        FROM {src:Identifier}.goes_xrs_1m_bronze
        WHERE observed_at IS NOT NULL
        QUALIFY ver = max(ver) OVER (PARTITION BY satellite, file_day)
    )
    ARRAY JOIN [('xrs_long', xrsb), ('xrs_short', xrsa)] AS s
    GROUP BY series, minute
)
SETTINGS max_partitions_per_insert_block = 0;

-- RULE-4: the real-time solar wind read with FINAL, every field as sent (a NULL stays NULL, Bt never
-- computed), its source the feed and spacecraft.
INSERT INTO {db:Identifier}.silver (series, observed_at, interval_s, source, value, is_latest)
-- dscovr: begin (the check suite runs this query: scripts/silver-checks/production/)
SELECT s.1, toDateTime64(time, 3, 'UTC'), 60,
       if(source_file = 'dscovr-7day', 'rtsw-7day', concat('rtsw-', extract(source_file, '^rtsw-1m/(.+)$'))), s.2, true
FROM {src:Identifier}.dscovr FINAL
ARRAY JOIN [('bt', toFloat64OrNull(toString(bt))), ('bx_gsm', toFloat64OrNull(toString(bx_gsm))),
            ('by_gsm', toFloat64OrNull(toString(by_gsm))), ('bz_gsm', toFloat64OrNull(toString(bz_gsm))),
            ('speed', toFloat64OrNull(toString(speed))), ('density', toFloat64OrNull(toString(density))),
            ('temperature', toFloat64OrNull(toString(temperature)))] AS s
-- dscovr: end
SETTINGS max_partitions_per_insert_block = 0;

-- RULE-5: the NCEI archive, the latest file of each day by its production date; a minute whose
-- overall_quality isn't 0 has NULL values.
INSERT INTO {db:Identifier}.silver (series, observed_at, interval_s, source, value, is_latest)
SELECT s.1, observed_at, 60, 'ncei-dscovr', if(overall_quality = 0, s.2, NULL), true
FROM {src:Identifier}.dscovr_m1m_bronze
ARRAY JOIN [('bt', toFloat64OrNull(toString(bt))), ('bx_gsm', toFloat64OrNull(toString(bx_gsm))),
            ('by_gsm', toFloat64OrNull(toString(by_gsm))), ('bz_gsm', toFloat64OrNull(toString(bz_gsm)))] AS s
QUALIFY extract(file_path, '_p([0-9]{14})_') = max(extract(file_path, '_p([0-9]{14})_'))
        OVER (PARTITION BY extract(file_path, '_s([0-9]{8})'))
SETTINGS max_partitions_per_insert_block = 0;

INSERT INTO {db:Identifier}.silver (series, observed_at, interval_s, source, value, is_latest)
SELECT s.1, observed_at, 60, 'ncei-dscovr', if(overall_quality = 0, s.2, NULL), true
FROM {src:Identifier}.dscovr_f1m_bronze
ARRAY JOIN [('speed', toFloat64OrNull(toString(proton_speed))), ('density', toFloat64OrNull(toString(proton_density))),
            ('temperature', toFloat64OrNull(toString(proton_temperature)))] AS s
QUALIFY extract(file_path, '_p([0-9]{14})_') = max(extract(file_path, '_p([0-9]{14})_'))
        OVER (PARTITION BY extract(file_path, '_s([0-9]{8})'))
SETTINGS max_partitions_per_insert_block = 0;
