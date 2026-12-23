-- wspr.silver's build (docs/spec/wspr.silver.yaml), into database db, for the UTC days from day_from to
-- day_to. Parameters: db; src, the database holding wspr.bronze; list_db and list_version, the frozen
-- balloon list (wspr.balloon_list) RULE-8 names; build_time, the build's time (RULE-5). Needs the
-- ionis_geo_ functions (src/56-geometry_functions.sql). Every cross-row rule (RULE-16, -17, -18, -20)
-- groups rows within one UTC hour or less, so days can be built one at a time.
--
-- One pass classifies every bronze row: RULE-2 and -3's columns, then the first rule, in the spec's
-- order, that rejects it (RULE-5 to -11). The rest are flagged across rows: RULE-15 and -16 (names),
-- RULE-17 (re-uploads), RULE-18 (reporting groups), RULE-20 (crowding), and written with RULE-12 to -14.
-- Not built here: RULE-19's is_singleton (it reads wspr.wsprdaemon_link: NULL until that is built),
-- tx_code and rx_code (D17), decoder_generation (D22), and RULE-1's gap-register half (D16).

-- The scratch tables' flags inherit LowCardinality from the strings they are computed from; they are dropped below.
SET allow_suspicious_low_cardinality_types = 1;

DROP TABLE IF EXISTS {db:Identifier}.silver_classified;
DROP TABLE IF EXISTS {db:Identifier}.silver_names;
DROP TABLE IF EXISTS {db:Identifier}.silver_groups;

CREATE TABLE {db:Identifier}.silver_classified ENGINE = MergeTree ORDER BY tuple() AS
WITH (SELECT max(bronze_through) FROM {list_db:Identifier}.balloon_list WHERE list_version = {list_version:UInt32}) AS list_through
SELECT
    id AS spot_id, source, timestamp, frequency, frequency_precision, snr, power, drift, code, version,
    toStartOfInterval(timestamp, INTERVAL 2 MINUTE) AS cycle,
    toDate(timestamp, 'UTC') AS d,
    toMinute(timestamp) AS m,
    replaceAll(toString(reporter), '\0', '') AS rx_call,
    replaceAll(toString(callsign), '\0', '') AS tx_call,
    upper(replaceAll(toString(reporter_grid), '\0', '')) AS rx_loc,
    upper(replaceAll(toString(grid), '\0', '')) AS tx_loc,
    -- RULE-2: the frequency to the Hz only where bronze measured it; the band from it, or the export's
    if(frequency_precision = 'Hz', frequency, NULL) AS frequency_hz,
    frequency / 1e6 AS f,
    toInt32(if(frequency_precision = 'MHz', band, multiIf(
        f >= 0.1357 AND f <= 0.1378, 100, f >= 0.472 AND f <= 0.479, 101, f >= 1.8 AND f <= 2.0, 102,
        f >= 3.5 AND f <= 4.0, 103, f >= 5.2872 AND f <= 5.405, 104, f >= 7.0 AND f <= 7.3, 105,
        f >= 10.1 AND f <= 10.15, 106, f >= 14.0 AND f <= 14.35, 107, f >= 18.068 AND f <= 18.168, 108,
        f >= 21.0 AND f <= 21.45, 109, f >= 24.89 AND f <= 24.99, 110, f >= 28.0 AND f <= 29.7, 111,
        f >= 50.0 AND f <= 54.0, 200, f >= 70.0 AND f <= 71.0, 201, f >= 144.0 AND f <= 148.0, 202,
        f >= 222.0 AND f <= 225.0, 203, f >= 420.0 AND f <= 450.0, 300, f >= 902.0 AND f <= 928.0, 301,
        f >= 1240.0 AND f <= 1300.0, 302, f >= 2300.0 AND f <= 2450.0, 303, f >= 3300.0 AND f <= 3500.0, 400,
        f >= 5650.0 AND f <= 5925.0, 401, f >= 10000.0 AND f <= 10500.0, 402, f >= 24000.0 AND f <= 24250.0, 403,
        f * 1e6 < 3000, 1, f * 1e6 < 30000, 2, f * 1e6 < 300000, 3, f < 3.0, 4, f < 30.0, 5, f < 300.0, 6,
        f < 3000.0, 7, f < 30000.0, 8, f < 300000.0, 9, f < 3000000.0, 10, 11))) AS iband,
    -- RULE-3
    multiIf(code = 1, 'WSPR-2', code = 2, 'WSPR-15', code = 3, 'FST4W-120', code = 4, 'FST4W-300',
            code = 5, 'FST4W-900', code = 8, 'FST4W-1800', 'unknown') AS silver_mode,   -- not mode: bronze has a mode column
    code = 1 AND d < toDate('2023-01-16') AS mode_ambiguous,
    -- RULE-5's grid: an ambiguous code 1 fits even or :15/:45; an unknown mode any mode's grid
    multiIf(mode_ambiguous, m % 2 = 0 OR m % 15 = 0, silver_mode = 'unknown', m % 2 = 0 OR m % 5 = 0,
            silver_mode IN ('WSPR-2', 'FST4W-120'), m % 2 = 0, silver_mode = 'FST4W-300', m % 5 = 0,
            silver_mode IN ('WSPR-15', 'FST4W-900'), m % 15 = 0, m % 30 = 0) AS on_grid,
    -- RULE-8
    match(tx_call, '^[Q0]') OR (startsWith(tx_call, '1') AND NOT match(tx_call, '^1A[0-9][A-Z0-9]{1,4}$')) AS telemetry_prefix,
    (tx_call, d) IN (SELECT callsign, flag_date FROM {list_db:Identifier}.balloon_list
                     WHERE list_version = {list_version:UInt32} AND flag_reason = 'velocity_day')
      OR (d <= list_through AND tx_call IN (SELECT callsign FROM {list_db:Identifier}.balloon_list
                     WHERE list_version = {list_version:UInt32} AND flag_reason = 'type2_telemetry')) AS balloon,
    match(tx_loc, '^[A-R]{2}[0-9]{2}([A-X]{2})?$') AS tx_loc_ok,
    match(rx_loc, '^[A-R]{2}[0-9]{2}([A-X]{2})?$') AS rx_loc_ok,
    multiIf(toSecond(timestamp) != 0 OR timestamp < toDateTime('2008-03-01 00:00:00', 'UTC')
              OR timestamp > {build_time:DateTime} OR NOT on_grid, 'RULE-5',
            NOT match(rx_call, '^[A-Z0-9/]{3,12}(-[A-Z0-9]{1,8})?$'), 'RULE-6',
            NOT match(tx_call, '^[A-Z0-9/]{3,12}$'), 'RULE-7',
            telemetry_prefix OR balloon, 'RULE-8',
            NOT (tx_loc_ok AND rx_loc_ok), 'RULE-9',
            snr NOT BETWEEN -50 AND 50 OR power NOT BETWEEN 0 AND 60 OR drift NOT BETWEEN -4 AND 4, 'RULE-10',
            iband < 100, 'RULE-11', '') AS rule,
    multiIf(toSecond(timestamp) != 0, 'not_whole_minute', timestamp < toDateTime('2008-03-01 00:00:00', 'UTC'), 'before_archive',
            timestamp > {build_time:DateTime}, 'after_build', NOT on_grid, 'off_grid',
            rule = 'RULE-6', 'rx_not_callsign', rule = 'RULE-7', 'tx_not_callsign',
            telemetry_prefix, 'telemetry_prefix', balloon, 'balloon_list',
            rule = 'RULE-9', arrayStringConcat(arrayFilter((x, bad) -> bad, ['grid', 'reporter_grid'], [NOT tx_loc_ok, NOT rx_loc_ok]), ','),
            rule = 'RULE-10', arrayStringConcat(arrayFilter((x, bad) -> bad, ['snr', 'power', 'drift'],
                [snr NOT BETWEEN -50 AND 50, power NOT BETWEEN 0 AND 60, drift NOT BETWEEN -4 AND 4]), ','),
            rule = 'RULE-11', 'outside_amateur_bands', '') AS defect
FROM {src:Identifier}.bronze
WHERE timestamp >= toDateTime({day_from:Date}, 'UTC') AND timestamp < toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY;

INSERT INTO {db:Identifier}.silver_rejects
SELECT spot_id, timestamp, cycle, rx_call, tx_call, iband, code, silver_mode, mode_ambiguous, rule, defect
FROM {db:Identifier}.silver_classified
WHERE rule != '';

-- RULE-15 and RULE-16: names that are no one station. RULE-17: re-uploads, keyed on bronze's values.
CREATE TABLE {db:Identifier}.silver_names ENGINE = MergeTree ORDER BY tuple() AS
SELECT *,
    -- RULE-17: one spot is the rows equal on (reporter, callsign, timestamp, frequency, snr) and code,
    -- judged among Hz rows: every Hz row but the lowest id is a re-upload. An MHz row's frequency is
    -- whole MHz, so a match involving one is counted apart as uncertain and never flagged. A
    -- placeholder or multi-field name is no one station, so its rows are never re-uploads.
    min(spot_id) OVER (PARTITION BY rx_call, tx_call, timestamp, frequency, snr, code, frequency_precision) AS reupload_of,
    countIf(frequency_precision = 'MHz') OVER (PARTITION BY rx_call, tx_call, timestamp, frequency, snr, code) AS key_mhz,
    count() OVER (PARTITION BY rx_call, tx_call, timestamp, frequency, snr, code) AS key_n,
    NOT not_one_station AND frequency_precision = 'Hz' AND spot_id != reupload_of AS is_reupload,
    NOT not_one_station AND NOT is_reupload AND key_mhz > 0 AND key_n > 1 AS reupload_uncertain
FROM
(
    SELECT *,
        -- RULE-15: the name less any RULE-6 suffix
        replaceRegexpOne(rx_call, '-[A-Z0-9]{1,8}$', '') IN ('N0CALL', 'NOCALL', 'AB1CDE', 'SWL', 'TEST', 'AUTO', 'KIWISDR', 'SDRNXZ', 'SWLNXZ',
                    'NA00SDR', 'NA001SWL', 'NA001SDR', 'NA02SDR') AS placeholder_receiver,
        -- RULE-16: two fields in one UTC hour whose longitude letters differ by more than 1 (R and A
        -- neighbours) or whose latitude letters differ by more than 1
        arrayExists(a -> arrayExists(b ->
              least(abs(ascii(substring(a, 1, 1)) - ascii(substring(b, 1, 1))), 18 - abs(ascii(substring(a, 1, 1)) - ascii(substring(b, 1, 1)))) > 1
              OR abs(ascii(substring(a, 2, 1)) - ascii(substring(b, 2, 1))) > 1, fields), fields) AS receiver_multi_field,
        placeholder_receiver OR receiver_multi_field AS not_one_station
    FROM
    (
        SELECT *, groupUniqArray(substring(rx_loc, 1, 2)) OVER (PARTITION BY rx_call, toStartOfHour(timestamp)) AS fields
        FROM {db:Identifier}.silver_classified
        WHERE rule = ''
    )
);

-- RULE-17's uncertain matches, counted apart.
INSERT INTO {db:Identifier}.silver_reupload_uncertain
SELECT spot_id, timestamp FROM {db:Identifier}.silver_names WHERE reupload_uncertain;

-- RULE-18: reporting groups among the rows RULE-17 keeps; a name that is no one station is a group per row.
CREATE TABLE {db:Identifier}.silver_groups ENGINE = MergeTree ORDER BY spot_id AS
SELECT spot_id, rx_call, iband AS band, cycle, not_one_station,
    min(spot_id) OVER w AS group_id,
    toUInt16(count() OVER w) AS group_n,
    arraySort(groupArray(spot_id) OVER w) AS group_all,
    if(countIf(frequency_hz IS NULL) OVER w > 0, NULL,
       toUInt32(max(assumeNotNull(frequency_hz)) OVER w - min(assumeNotNull(frequency_hz)) OVER w)) AS group_freq_spread_hz,
    min(snr) OVER w AS group_snr_min,
    max(snr) OVER w AS group_snr_max,
    toUInt8(uniqExact(version) OVER w) AS group_versions
FROM {db:Identifier}.silver_names
WHERE NOT is_reupload
WINDOW w AS (PARTITION BY timestamp, rx_call, tx_call, iband, silver_mode, if(not_one_station, spot_id, 0));

INSERT INTO {db:Identifier}.silver
SELECT
    n.spot_id, n.source, n.timestamp, n.cycle, n.code, n.silver_mode, n.mode_ambiguous, n.version, NULL,
    n.tx_call, n.rx_call, NULL, NULL, tx_grid, rx_grid,
    -- RULE-12
    n.source IN ('wspr.live refetch', 'wspr.live daily')
      AND (n.d BETWEEN toDate('2025-10-29') AND toDate('2025-10-31') OR n.d BETWEEN toDate('2026-05-12') AND toDate('2026-05-22'))
      AND length(n.rx_loc) = 6 AND n.rx_loc = n.tx_loc,
    -- RULE-13
    ionis_geo_centre_lat(tx_grid), ionis_geo_centre_lon(tx_grid), ionis_geo_centre_lat(rx_grid), ionis_geo_centre_lon(rx_grid),
    n.iband, n.frequency_hz, n.frequency_precision, n.snr, n.power, n.drift,
    distance_km, ionis_geo_azimuth(tx_grid, rx_grid), ionis_geo_vertex_lat(tx_grid, rx_grid),
    ionis_geo_mid_lat(tx_grid, rx_grid), ionis_geo_mid_lon(tx_grid, rx_grid), mid_solar_hour,
    ionis_geo_sq_elevation(tx_grid, n.timestamp), ionis_geo_sq_elevation(rx_grid, n.timestamp),
    ionis_geo_mid_elevation(tx_grid, rx_grid, n.timestamp), ionis_geo_high_latitude(tx_grid, rx_grid, n.timestamp),
    multiIf(tx_grid = rx_grid, 'same_square',
            distance_km > 4000 AND n.iband IN (104, 105, 106, 108) AND coalesce(abs(mid_solar_hour - 12) <= 3, false), 'long_possible',
            'short'),
    -- RULE-14
    n.m < 10 AND toYYYYMM(n.timestamp) BETWEEN 202310 AND 202505 AND toYYYYMM(n.timestamp) != 202501,
    n.placeholder_receiver, n.receiver_multi_field, n.is_reupload,
    -- RULE-18: a re-upload takes the group of the row it repeats, and is never the kept row
    NOT n.is_reupload AND n.spot_id = g.group_id AS in_view, g.group_id, g.group_n,
    if(in_view, arrayFilter(x -> x != n.spot_id, g.group_all), []),
    g.group_freq_spread_hz, g.group_snr_min, g.group_snr_max, g.group_versions,
    g.group_n >= 3 AND coalesce(g.group_freq_spread_hz > 50, false),
    NULL,
    -- RULE-20: reporting-view rows at this receiver name, band and cycle
    if(n.not_one_station, NULL, toUInt16(c.crowding))
FROM
(
    SELECT *, toFixedString(substring(tx_loc, 1, 4), 4) AS tx_grid, toFixedString(substring(rx_loc, 1, 4), 4) AS rx_grid,
           ionis_geo_distance_km(tx_grid, rx_grid) AS distance_km,
           ionis_geo_mid_solar_hour(tx_grid, rx_grid, timestamp) AS mid_solar_hour,
           if(is_reupload, reupload_of, spot_id) AS group_of
    FROM {db:Identifier}.silver_names
) AS n
ALL INNER JOIN {db:Identifier}.silver_groups AS g ON g.spot_id = n.group_of
ALL LEFT JOIN
(
    SELECT rx_call, band, cycle, count() AS crowding
    FROM {db:Identifier}.silver_groups
    WHERE spot_id = group_id AND NOT not_one_station
    GROUP BY rx_call, band, cycle
) AS c ON c.rx_call = n.rx_call AND c.band = n.iband AND c.cycle = n.cycle
SETTINGS join_use_nulls = 0;

DROP TABLE {db:Identifier}.silver_classified;
DROP TABLE {db:Identifier}.silver_names;
DROP TABLE {db:Identifier}.silver_groups;
