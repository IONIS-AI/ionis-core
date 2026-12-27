-- wspr.wsprdaemon_silver, wspr.wsprdaemon_noise_silver and wspr.wsprdaemon_link against their bronze
-- and each other (their specs' reconciliations), on the days each year's latest build names. Format:
-- see run.sh. Spots are compared by bronze's key (time, rx_sign, rx_id, tx_sign, wd_band), as count
-- and a sum of the keys' hashes per day, both ways; noise by count and (time, site, receiver).

-- 1. Spots: a day built holds every bronze row in silver or its rejects, by key; a day left out (no
--    row in either) is one the latest gap register build doesn't clear (partial, or not observed).
WITH built AS
    (SELECT toDate(extract(n, 'days ([0-9-]+)\\.\\.')) AS f, toDate(extract(n, '\\.\\.([0-9-]+)')) AS t
     FROM (SELECT year, argMax(note, at) AS n FROM data_mgmt.silver_build_log WHERE step = 'year' AND status = 'published' GROUP BY year)),
    (SELECT groupArray((f, t)) FROM built) AS ranges,
    k -> cityHash64(toUInt32(k.1), toString(k.2), toString(k.3), toString(k.4), toInt16(k.5)) AS kh,
    s AS (SELECT d, sum(c) AS c, sum(h) AS h FROM (
            SELECT toDate(time) AS d, count() AS c, sum(kh((time, rx_sign, rx_id, tx_sign, wd_band))) AS h FROM wspr.wsprdaemon_silver GROUP BY d
            UNION ALL SELECT toDate(time), count(), sum(kh((time, rx_sign, rx_id, tx_sign, wd_band))) FROM wspr.wsprdaemon_silver_rejects GROUP BY 1) GROUP BY d),
    b AS (SELECT fetched_day AS d, count() AS c, sum(kh((time, rx_sign, rx_id, tx_sign, band))) AS h FROM wspr.wsprdaemon_raw
          WHERE arrayExists(r -> fetched_day BETWEEN r.1 AND r.2, ranges) GROUP BY d)
SELECT 'wspr.wsprdaemon_silver', 'built days whose silver + rejects differ from bronze, by key (first 20)',
       if(count() = 0, 'none', concat(toString(count()), ': ', arrayStringConcat(arraySlice(arraySort(groupArray(toString(d))), 1, 20), ','))), 'none'
FROM b ALL INNER JOIN s USING d WHERE s.c != b.c OR s.h != b.h;

WITH built AS
    (SELECT toDate(extract(n, 'days ([0-9-]+)\\.\\.')) AS f, toDate(extract(n, '\\.\\.([0-9-]+)')) AS t
     FROM (SELECT year, argMax(note, at) AS n FROM data_mgmt.silver_build_log WHERE step = 'year' AND status = 'published' GROUP BY year)),
    (SELECT groupArray((f, t)) FROM built) AS ranges,
    (SELECT max(build_id) FROM data_mgmt.gap_register) AS gb,
    cleared AS (SELECT d FROM (SELECT toDate(arrayJoin(range(toUInt32(toDate(start)), toUInt32(toDate(end - 1)) + 1))) AS d, state
                FROM data_mgmt.gap_register WHERE build_id = gb AND feed = 'wsprdaemon_spots' AND substream = '')
                GROUP BY d HAVING countIf(state = 'partial') = 0 AND countIf(state = 'observed') > 0),
    left_out AS (SELECT fetched_day AS d, count() AS n FROM wspr.wsprdaemon_raw
                 WHERE arrayExists(r -> fetched_day BETWEEN r.1 AND r.2, ranges)
                   AND fetched_day NOT IN (SELECT DISTINCT toDate(time) FROM wspr.wsprdaemon_silver)
                   AND fetched_day NOT IN (SELECT DISTINCT toDate(time) FROM wspr.wsprdaemon_silver_rejects) GROUP BY d)
SELECT 'wspr.wsprdaemon_silver', 'days left out that the latest register build clears (should be built)',
       if(countIf(d IN (SELECT d FROM cleared)) = 0, 'none', arrayStringConcat(arraySort(groupArrayIf(toString(d), d IN (SELECT d FROM cleared))), ',')), 'none'
FROM left_out;

-- 2. Noise: the same, by (time, site, receiver).
WITH built AS
    (SELECT toDate(extract(n, 'days ([0-9-]+)\\.\\.')) AS f, toDate(extract(n, '\\.\\.([0-9-]+)')) AS t
     FROM (SELECT year, argMax(note, at) AS n FROM data_mgmt.silver_build_log WHERE step = 'year' AND status = 'published' GROUP BY year)),
    (SELECT groupArray((f, t)) FROM built) AS ranges,
    k -> cityHash64(toUInt32(k.1), toString(k.2), toString(k.3)) AS kh,
    s AS (SELECT d, sum(c) AS c, sum(h) AS h FROM (
            SELECT toDate(time) AS d, count() AS c, sum(kh((time, rx_sign, rx_id))) AS h FROM wspr.wsprdaemon_noise_silver GROUP BY d
            UNION ALL SELECT toDate(time), count(), sum(kh((time, site, receiver))) FROM wspr.wsprdaemon_noise_silver_rejects GROUP BY 1) GROUP BY d),
    b AS (SELECT fetched_day AS d, count() AS c, sum(kh((time, site, receiver))) AS h FROM wspr.wsprdaemon_noise
          WHERE arrayExists(r -> fetched_day BETWEEN r.1 AND r.2, ranges) GROUP BY d)
SELECT 'wspr.wsprdaemon_noise_silver', 'built days whose silver + rejects differ from bronze (first 20)',
       if(count() = 0, 'none', concat(toString(count()), ': ', arrayStringConcat(arraySlice(arraySort(groupArray(toString(d))), 1, 20), ','))), 'none'
FROM b ALL INNER JOIN s USING d WHERE s.c != b.c OR s.h != b.h;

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
