-- wspr.wsprdaemon_silver, wspr.wsprdaemon_noise_silver and wspr.wsprdaemon_link against their bronze
-- and each other (their specs' reconciliations), on the days each year's latest build names. Format:
-- see run.sh. Each is compared by bronze's key, as count and a sum of the keys' hashes per day, both ways.

-- 1. Spots: every day a build names, a day either side holds is the same on both, by key, and one the
--    latest gap register build clears (observed, never partial), unless it is a day left out: bronze
--    rows, none in silver or its rejects, and the register doesn't clear it. A silver day with no
--    bronze, or on a day the register no longer clears, is a difference (RULE-1: rebuild the year).
WITH built AS
    (SELECT toDate(extract(n, 'days ([0-9-]+)\\.\\.')) AS f, toDate(extract(n, '\\.\\.([0-9-]+)')) AS t
     FROM (SELECT year, argMax(note, at) AS n FROM data_mgmt.silver_build_log WHERE step = 'year' AND status = 'published' GROUP BY year)),
    (SELECT groupArray((f, t)) FROM built) AS ranges,
    (SELECT max(build_id) FROM data_mgmt.gap_register) AS gb,
    cleared AS (SELECT d FROM (SELECT toDate(arrayJoin(range(toUInt32(toDate(start)), toUInt32(toDate(end - 1)) + 1))) AS d, state
                FROM data_mgmt.gap_register WHERE build_id = gb AND feed = 'wsprdaemon_spots' AND substream = '')
                GROUP BY d HAVING countIf(state = 'partial') = 0 AND countIf(state = 'observed') > 0),
    k -> cityHash64(toUInt32(k.1), toString(k.2), toString(k.3), toString(k.4), toInt16(k.5)) AS kh,
    s AS (SELECT d, sum(c) AS c, sum(h) AS h FROM (
            SELECT toDate(time) AS d, count() AS c, sum(kh((time, rx_sign, rx_id, tx_sign, wd_band))) AS h FROM wspr.wsprdaemon_silver GROUP BY d
            UNION ALL SELECT toDate(time), count(), sum(kh((time, rx_sign, rx_id, tx_sign, wd_band))) FROM wspr.wsprdaemon_silver_rejects GROUP BY 1) GROUP BY d),
    b AS (SELECT fetched_day AS d, count() AS c, sum(kh((time, rx_sign, rx_id, tx_sign, band))) AS h FROM wspr.wsprdaemon_raw GROUP BY d),
    j AS (SELECT d, s.c AS sc, s.h AS sh, b.c AS bc, b.h AS bh FROM b FULL JOIN s USING d
          WHERE arrayExists(r -> d BETWEEN r.1 AND r.2, ranges) SETTINGS join_use_nulls = 1)
SELECT 'wspr.wsprdaemon_silver', 'built days whose silver + rejects differ from bronze by key, or disagree with the register (first 20)',
       if(count() = 0, 'none', concat(toString(count()), ': ', arrayStringConcat(arraySlice(arraySort(groupArray(toString(d))), 1, 20), ','))), 'none'
FROM j WHERE if(sc IS NULL, d IN (SELECT d FROM cleared), bc IS NULL OR sc != bc OR sh != bh OR d NOT IN (SELECT d FROM cleared))
SETTINGS join_use_nulls = 1;

-- 2. Noise: the same, by bronze's key (time, site, receiver, band label); an accepted row's label is
--    its band and segment (wspr.wsprdaemon_noise_silver RULE-2 read back).
WITH built AS
    (SELECT toDate(extract(n, 'days ([0-9-]+)\\.\\.')) AS f, toDate(extract(n, '\\.\\.([0-9-]+)')) AS t
     FROM (SELECT year, argMax(note, at) AS n FROM data_mgmt.silver_build_log WHERE step = 'year' AND status = 'published' GROUP BY year)),
    (SELECT groupArray((f, t)) FROM built) AS ranges,
    (SELECT max(build_id) FROM data_mgmt.gap_register) AS gb,
    cleared AS (SELECT d FROM (SELECT toDate(arrayJoin(range(toUInt32(toDate(start)), toUInt32(toDate(end - 1)) + 1))) AS d, state
                FROM data_mgmt.gap_register WHERE build_id = gb AND feed = 'wsprdaemon_noise' AND substream = '')
                GROUP BY d HAVING countIf(state = 'partial') = 0 AND countIf(state = 'observed') > 0),
    k -> cityHash64(toUInt32(k.1), toString(k.2), toString(k.3), toString(k.4)) AS kh,
    (b, seg) -> concat(multiIf(b = 100, '2200', b = 101, '630', b = 102, '160', b = 103, '80', b = 104, '60', b = 105, '40',
                               b = 106, '30', b = 107, '20', b = 108, '17', b = 109, '15', b = 110, '12', b = 111, '10',
                               b = 200, '6', b = 201, '4', b = 202, '2', b = 300, '1', b = 302, '0', '?'), if(seg = 'eu', 'eu', '')) AS label_of,
    s AS (SELECT d, sum(c) AS c, sum(h) AS h FROM (
            SELECT toDate(time) AS d, count() AS c, sum(kh((time, rx_sign, rx_id, label_of(band, toString(segment))))) AS h FROM wspr.wsprdaemon_noise_silver GROUP BY d
            UNION ALL SELECT toDate(time), count(), sum(kh((time, site, receiver, label))) FROM wspr.wsprdaemon_noise_silver_rejects GROUP BY 1) GROUP BY d),
    b AS (SELECT fetched_day AS d, count() AS c, sum(kh((time, site, receiver, band))) AS h FROM wspr.wsprdaemon_noise GROUP BY d),
    j AS (SELECT d, s.c AS sc, s.h AS sh, b.c AS bc, b.h AS bh FROM b FULL JOIN s USING d
          WHERE arrayExists(r -> d BETWEEN r.1 AND r.2, ranges) SETTINGS join_use_nulls = 1)
SELECT 'wspr.wsprdaemon_noise_silver', 'built days whose silver + rejects differ from bronze by key, or disagree with the register (first 20)',
       if(count() = 0, 'none', concat(toString(count()), ': ', arrayStringConcat(arraySlice(arraySort(groupArray(toString(d))), 1, 20), ','))), 'none'
FROM j WHERE if(sc IS NULL, d IN (SELECT d FROM cleared), bc IS NULL OR sc != bc OR sh != bh OR d NOT IN (SELECT d FROM cleared))
SETTINGS join_use_nulls = 1;

-- 3. The link: one row per WsprDaemon silver row, by its key, per day (selected + other_linked +
--    unlinked = its rows).
WITH k -> cityHash64(toUInt32(k.1), toString(k.2), toString(k.3), toString(k.4), toInt16(k.5)) AS kh,
    s AS (SELECT toDate(time) AS d, count() AS c, sum(kh((time, rx_sign, rx_id, tx_sign, wd_band))) AS h FROM wspr.wsprdaemon_silver GROUP BY d),
    l AS (SELECT toDate(time) AS d, count() AS c, sum(kh((time, rx_sign, rx_id, tx_sign, wd_band))) AS h FROM wspr.wsprdaemon_link GROUP BY d)
SELECT 'wspr.wsprdaemon_link', 'days whose link rows differ from wsprdaemon_silver rows, by key (first 20)',
       if(count() = 0, 'none', concat(toString(count()), ': ', arrayStringConcat(arraySlice(arraySort(groupArray(toString(d))), 1, 20), ','))), 'none'
FROM s FULL JOIN l USING d WHERE s.c IS NULL OR l.c IS NULL OR s.c != l.c OR s.h != l.h
SETTINGS join_use_nulls = 1;

-- 4. The link against wspr.silver, on the sample day's month: no spot_id selected twice, and every
--    selected spot_id a reporting-view row of the same day.
SELECT 'wspr.wsprdaemon_link', 'spot_ids selected twice in the sample month', toString(count()), '0'
FROM (SELECT spot_id FROM wspr.wsprdaemon_link WHERE link = 'selected' AND toYYYYMM(time) = toYYYYMM({sample_day:Date})
      GROUP BY spot_id HAVING count() > 1);
SELECT 'wspr.wsprdaemon_link', 'selected links on the sample day naming no reporting-view row of that day', toString(count()), '0'
FROM wspr.wsprdaemon_link WHERE link = 'selected' AND toDate(time) = {sample_day:Date}
  AND assumeNotNull(spot_id) NOT IN (SELECT spot_id FROM wspr.silver WHERE in_reporting_view AND toDate(timestamp) = {sample_day:Date});

-- 5. RULE-14: the 2024-05-11 receiver step carried as it is. Distinct receivers (rx_sign, rx_id) per
--    day, averaged over the 14 days before and the 14 from 2024-05-11, both by spot time: silver shows
--    the step (after / before under 0.6; measured 2026-12-28, 0.486) and its ratio is within 1% of
--    bronze's (0.489), so silver neither fills nor smooths it.
WITH s AS (SELECT toDate(time) AS d, uniqExact(rx_sign, rx_id) AS n FROM wspr.wsprdaemon_silver
           WHERE time >= '2024-04-27' AND time < '2024-05-25' GROUP BY d),
     b AS (SELECT toDate(time) AS d, uniqExact(rx_sign, rx_id) AS n FROM wspr.wsprdaemon_raw
           WHERE time >= '2024-04-27' AND time < '2024-05-25' GROUP BY d),
     (SELECT avgIf(n, d >= '2024-05-11') / avgIf(n, d < '2024-05-11') FROM s) AS rs,
     (SELECT avgIf(n, d >= '2024-05-11') / avgIf(n, d < '2024-05-11') FROM b) AS rb,
     -- every day of both windows present in both, so a missing day cannot shorten one
     (SELECT countIf(d < '2024-05-11') = 14 AND countIf(d >= '2024-05-11') = 14 FROM s) AND
     (SELECT countIf(d < '2024-05-11') = 14 AND countIf(d >= '2024-05-11') = 14 FROM b) AS whole
SELECT 'wspr.wsprdaemon_silver', 'receivers per day: the 2024-05-11 step shown, its ratio within 1% of bronze (RULE-14)',
       multiIf(NOT whole, 'a day of the 28 missing in silver or bronze',
               rs < 0.6 AND abs(rs / rb - 1) <= 0.01, 'step shown, within 1%',
               format('silver {} against bronze {}', toString(round(rs, 3)), toString(round(rb, 3)))),
       'step shown, within 1%';
