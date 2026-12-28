-- wspr.wsprdaemon_silver's build (docs/spec/wspr.wsprdaemon_silver.yaml), into database db, for the
-- days from day_from to day_to. Parameters: db; src, the database holding wspr.wsprdaemon_raw and
-- wspr.wsprdaemon_ingest_log; list_db and list_version, the frozen balloon list (wspr.balloon_list)
-- wspr.silver's RULE-8 names; gap_db and gap_build, the gap register build (data_mgmt.gap_register). Needs the ionis_geo_ functions (src/56-geometry_functions.sql) and ionis_decoder_ (src/57-decoder_generation.sql).
--
-- One pass classifies every bronze row of a built day: the source-specific columns (RULE-2, -3, -4),
-- then the first rule, in the spec's order, that rejects it (RULE-5 to -9). The rows no rule rejects
-- go to the table with RULE-10 to -12 applied; the rest go to the rejects with their trial columns.
--
-- RULE-1: a day is built only when its file reconciles with its latest load record (bronze's count
-- equal to row_count and rows_read, rejects empty, no row ingested after the record), and only when
-- the register build gap_build covers it for wsprdaemon_spots and doesn't mark it partial. A day left out is counted
-- apart by the runner, with its bronze rows.

-- The scratch table's flags inherit LowCardinality from the strings they are computed from; it is dropped below.
SET allow_suspicious_low_cardinality_types = 1;

DROP TABLE IF EXISTS {db:Identifier}.wsprdaemon_classified;

CREATE TABLE {db:Identifier}.wsprdaemon_classified ENGINE = MergeTree ORDER BY tuple() AS
WITH
    -- RULE-1, the register's half: the days build gap_build of the register marks observed for wsprdaemon_spots and
    -- and never partial; a day it doesn't cover was never checked, and one it calls a gap had nothing, so
-- both are left out too
    eligible_days AS
    (
        SELECT d FROM
        (
            SELECT toDate(arrayJoin(range(toUInt32(toDate(start)), toUInt32(toDate(end - 1)) + 1))) AS d, state
            FROM {gap_db:Identifier}.gap_register
            WHERE build_id = {gap_build:UInt32} AND feed = 'wsprdaemon_spots' AND substream = ''
        )
        GROUP BY d HAVING countIf(state = 'partial') = 0 AND countIf(state = 'observed') > 0
    ),
    reconciled AS
    (
        SELECT b.file_path AS file_path
        FROM
        (
            SELECT file_path, any(fetched_day) AS day, count() AS n, max(ingested_at) AS newest
            FROM {src:Identifier}.wsprdaemon_raw
            WHERE fetched_day BETWEEN {day_from:Date} AND {day_to:Date}
            GROUP BY file_path
        ) AS b
        ALL INNER JOIN
        (
            -- the latest record of each file (ReplacingMergeTree on loaded_at), read whole: argMax would skip a NULL rows_read
            SELECT file_path, row_count AS rc, rows_read AS rr, rejects AS rj, loaded_at AS la
            FROM {src:Identifier}.wsprdaemon_ingest_log FINAL
        ) AS l ON l.file_path = b.file_path
        WHERE b.n = l.rc AND coalesce(l.rr = b.n, false) AND empty(l.rj) AND b.newest <= l.la
          AND b.day IN (SELECT d FROM eligible_days)
    ),
    (SELECT max(bronze_through) FROM {list_db:Identifier}.balloon_list WHERE list_version = {list_version:UInt32}) AS list_through
SELECT
    id AS spot_id, time, rx_sign, rx_id, tx_sign, band AS wd_band, code, version, frequency,
    rx_loc, tx_loc, snr, power, drift, dt, c2_noise, rms_noise, sync_quality, decode_cycles, blocksize,
    metric, osd_decode, nhardmin, ipass, jitter, ov_count, proxy_upload,
    toDate(time, 'UTC') AS d,
    toMinute(time) AS m,
    toStartOfInterval(time, INTERVAL 2 MINUTE) AS cycle,
    -- RULE-2: the mode by the numbering of the row's UTC day
    CAST(multiIf(
        d <= toDate('2025-01-08'), multiIf(code IN (0, 1), 'WSPR-2', code = 2, 'WSPR-15', code = 3, 'FST4W-120',
                                           code = 4, 'FST4W-300', code = 5, 'FST4W-900', code = 8, 'FST4W-1800', NULL),
        code = 2, 'WSPR-2',
        code = 1 AND d <= toDate('2026-02-23'), 'WSPR-2',
        code = 0 AND d BETWEEN toDate('2026-04-19') AND toDate('2026-05-14'), 'WSPR-2',
        code = 3, 'FST4W-120',
        code = 4 AND d <= toDate('2025-04-08'), 'FST4W-300',
        code = 5 AND d <= toDate('2025-04-08'), 'FST4W-900',
        code = 8 AND d <= toDate('2025-04-08'), 'FST4W-1800',
        code = 6 AND d >= toDate('2025-01-19'), 'FST4W-300',
        code = 16 AND d >= toDate('2025-01-19'), 'FST4W-900',
        code = 31 AND d >= toDate('2025-01-19'), 'FST4W-1800',
        NULL), 'Nullable(String)') AS mode,
    code = 1 AND d < toDate('2023-01-16') AS amb_code1,
    startsWith(ifNull(mode, ''), 'FST4W') AS fst,
    ifNull(mode, '') IN ('WSPR-2', 'WSPR-15') AS wspr,
    -- SOURCE-21: the decoder's fields have the other decoder's shape; a value RULE-12 makes unknown is no evidence
    (fst AND sync_quality = 0 AND ipass BETWEEN 1 AND 3) OR (wspr AND sync_quality BETWEEN 1 AND 10000 AND ipass = 0) AS decoder_mismatch,
    amb_code1 OR decoder_mismatch AS mode_ambiguous,
    -- RULE-12's placeholder zeros, by the decoder the mode says ran
    (fst AND NOT mode_ambiguous) OR (amb_code1 AND m IN (15, 45)) AS clean_fst4w,
    wspr AND NOT mode_ambiguous AS clean_wspr,
    -- RULE-4
    match(tx_sign, '^<.*>$') AS tx_hashed,
    replaceAll(if(tx_hashed, substring(tx_sign, 2, length(tx_sign) - 2), tx_sign), '\0', '') AS tx_call,
    -- RULE-3: the band function wspr.bronze uses (ionis-apps internal/bands: its WSPR sub-bands, then the
    -- amateur allocations; below 100 the frequency class), never WsprDaemon's band or band_m
    frequency / 1e6 AS f,
    toInt32(multiIf(
        f >= 0.1357 AND f <= 0.1378, 100, f >= 0.472 AND f <= 0.479, 101, f >= 1.8 AND f <= 2.0, 102,
        f >= 3.5 AND f <= 4.0, 103, f >= 5.2872 AND f <= 5.405, 104, f >= 7.0 AND f <= 7.3, 105,
        f >= 10.1 AND f <= 10.15, 106, f >= 14.0 AND f <= 14.35, 107, f >= 18.068 AND f <= 18.168, 108,
        f >= 21.0 AND f <= 21.45, 109, f >= 24.89 AND f <= 24.99, 110, f >= 28.0 AND f <= 29.7, 111,
        f >= 50.0 AND f <= 54.0, 200, f >= 70.0 AND f <= 71.0, 201, f >= 144.0 AND f <= 148.0, 202,
        f >= 222.0 AND f <= 225.0, 203, f >= 420.0 AND f <= 450.0, 300, f >= 902.0 AND f <= 928.0, 301,
        f >= 1240.0 AND f <= 1300.0, 302, f >= 2300.0 AND f <= 2450.0, 303, f >= 3300.0 AND f <= 3500.0, 400,
        f >= 5650.0 AND f <= 5925.0, 401, f >= 10000.0 AND f <= 10500.0, 402, f >= 24000.0 AND f <= 24250.0, 403,
        f * 1e6 < 3000, 1, f * 1e6 < 30000, 2, f * 1e6 < 300000, 3, f < 3.0, 4, f < 30.0, 5, f < 300.0, 6,
        f < 3000.0, 7, f < 30000.0, 8, f < 300000.0, 9, f < 3000000.0, 10, 11)) AS iband,
    multiIf(iband = 103 AND frequency >= 3582000, 'eu', iband = 104 AND frequency >= 5327000, 'eu', 'main') AS segment,
    -- RULE-5's grid
    multiIf(amb_code1, m % 2 = 0 OR m % 15 = 0,
            mode IN ('WSPR-2', 'FST4W-120'), m % 2 = 0, mode = 'FST4W-300', m % 5 = 0,
            mode IN ('WSPR-15', 'FST4W-900'), m % 15 = 0, mode = 'FST4W-1800', m % 30 = 0, false) AS on_grid,
    -- RULE-6, wspr.silver RULE-8: telemetry prefixes and the frozen balloon list
    match(tx_call, '^[Q0]') OR (startsWith(tx_call, '1') AND NOT match(tx_call, '^1A[0-9][A-Z0-9]{1,4}$')) AS telemetry_prefix,
    (tx_call, d) IN (SELECT callsign, flag_date FROM {list_db:Identifier}.balloon_list
                     WHERE list_version = {list_version:UInt32} AND flag_reason = 'velocity_day')
      OR (d <= list_through AND tx_call IN (SELECT callsign FROM {list_db:Identifier}.balloon_list
                     WHERE list_version = {list_version:UInt32} AND flag_reason = 'type2_telemetry')) AS balloon,
    -- RULE-8's time offset: a NaN is outside every range, though NaN NOT BETWEEN a AND b is false
    isFinite(dt) AND dt BETWEEN -10 AND 10 AS dt_ok,
    match(upper(tx_loc), '^[A-R]{2}[0-9]{2}([A-X]{2})?$') AS tx_loc_ok,
    match(upper(rx_loc), '^[A-R]{2}[0-9]{2}([A-X]{2})?$') AS rx_loc_ok,
    -- the first rule that rejects the row, in the spec's order, and its defect
    multiIf(mode IS NULL, 'RULE-5', NOT on_grid, 'RULE-5',
            NOT match(rx_sign, '[A-Za-z]'), 'RULE-6', NOT match(tx_call, '^[A-Z0-9/]{3,12}$'), 'RULE-6',
            telemetry_prefix, 'RULE-6', balloon, 'RULE-6',
            NOT (tx_loc_ok AND rx_loc_ok), 'RULE-7',
            snr NOT BETWEEN -50 AND 50 OR power NOT BETWEEN 0 AND 60 OR drift NOT BETWEEN -4 AND 4 OR NOT dt_ok, 'RULE-8',
            iband < 100, 'RULE-9', '') AS rule,
    multiIf(mode IS NULL, 'no_mode', NOT on_grid, 'off_grid',
            NOT match(rx_sign, '[A-Za-z]'), 'rx_no_letter', NOT match(tx_call, '^[A-Z0-9/]{3,12}$'), 'tx_not_callsign',
            telemetry_prefix, 'telemetry_prefix', balloon, 'balloon_list',
            -- RULE-7: every bad locator, comma-separated, as RULE-8 names its defects
            rule = 'RULE-7', arrayStringConcat(arrayFilter((x, bad) -> bad, ['tx_loc', 'rx_loc'], [NOT tx_loc_ok, NOT rx_loc_ok]), ','),
            rule = 'RULE-8', arrayStringConcat(arrayFilter((x, bad) -> bad, ['snr', 'power', 'drift', 'dt'],
                [snr NOT BETWEEN -50 AND 50, power NOT BETWEEN 0 AND 60, drift NOT BETWEEN -4 AND 4, NOT dt_ok]), ','),
            iband < 100, 'outside_amateur_bands', '') AS defect
FROM {src:Identifier}.wsprdaemon_raw
WHERE fetched_day BETWEEN {day_from:Date} AND {day_to:Date} AND file_path IN (SELECT file_path FROM reconciled);

INSERT INTO {db:Identifier}.wsprdaemon_silver
SELECT
    spot_id, time, cycle, code, assumeNotNull(mode), mode_ambiguous, version,
    -- RULE-16
    ionis_decoder_generation('wd', version, assumeNotNull(mode), mode_ambiguous),
    tx_sign, wd_band, tx_call, tx_hashed,
    rx_sign, rx_id, tx_grid, rx_grid,
    iband, frequency, segment, snr, power,
    -- RULE-12 (drift judged by RULE-8 on the served value first)
    if(clean_fst4w AND drift = 0, NULL, drift),
    dt,
    -- RULE-11
    if(c2_noise BETWEEN -200 AND 0, c2_noise, NULL),
    if(rms_noise BETWEEN -200 AND 0, rms_noise, NULL),
    if(sync_quality > 10000 OR (clean_wspr AND sync_quality = 0), NULL, sync_quality),
    if(decode_cycles >= 100000 OR (clean_fst4w AND decode_cycles = 0), NULL, decode_cycles),
    if(blocksize > 4 OR (clean_fst4w AND blocksize = 0), NULL, blocksize),
    metric,
    if(osd_decode > 1 OR (clean_fst4w AND osd_decode = 0), NULL, osd_decode),
    if(nhardmin > 200, NULL, nhardmin),
    if(ipass > 3 OR (clean_fst4w AND ipass = 0), NULL, ipass),
    if(jitter NOT BETWEEN -100 AND 100 OR (clean_fst4w AND jitter = 0), NULL, jitter),
    if(ov_count >= 1000000000, NULL, ov_count),
    if(proxy_upload > 1, NULL, proxy_upload),
    -- RULE-10: path_class from the squares, as wspr.silver RULE-13; the geometry is wspr.path_geometry's
    multiIf(tx_grid = rx_grid, 'same_square',
            distance_km > 4000 AND iband IN (104, 105, 106, 108) AND coalesce(abs(mid_solar_hour - 12) <= 3, false), 'long_possible',
            'short')
FROM
(
    SELECT *, toFixedString(upper(substring(tx_loc, 1, 4)), 4) AS tx_grid, toFixedString(upper(substring(rx_loc, 1, 4)), 4) AS rx_grid,
           ionis_geo_distance_km(tx_grid, rx_grid) AS distance_km,
           ionis_geo_mid_solar_hour(tx_grid, rx_grid, time) AS mid_solar_hour
    FROM {db:Identifier}.wsprdaemon_classified
    WHERE rule = ''
);

INSERT INTO {db:Identifier}.wsprdaemon_silver_rejects
SELECT time, rx_sign, rx_id, tx_sign, wd_band, rule, defect, cycle, tx_call, iband, segment, code, mode, mode_ambiguous
FROM {db:Identifier}.wsprdaemon_classified
WHERE rule != '';

DROP TABLE {db:Identifier}.wsprdaemon_classified;
