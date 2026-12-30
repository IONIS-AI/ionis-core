-- wspr.silver against wspr.bronze (its spec's reconciliation), on the days each year's latest build
-- names in its log ("days FROM..TO"): every bronze id in silver or in exactly one rule's rejects, by id
-- (count and a sum of the ids' hashes per day, both ways). Format: see run.sh. A day that differs is
-- one bronze changed on after the build (the settling window: rebuild the year) or a defect.
WITH built AS
    (SELECT year, toDate(extract(n, 'days ([0-9-]+)\\.\\.')) AS f, toDate(extract(n, '\\.\\.([0-9-]+)')) AS t, toDate(a) AS at
     FROM (SELECT year, argMax(note, at) AS n, max(at) AS a FROM data_mgmt.silver_build_log WHERE step = 'year' AND status = 'published' GROUP BY year)),
    (SELECT groupArray((f, t, at)) FROM built) AS ranges,
    d -> arrayExists(r -> d BETWEEN r.1 AND r.2, ranges) AS in_built,
    -- a day inside wspr.live's settling window (93 days, its re-count) when its year was built
    d -> arrayExists(r -> d BETWEEN r.1 AND r.2 AND d >= r.3 - 93, ranges) AS settling,
    s AS (SELECT d, sum(c) AS c, sum(h) AS h FROM (
            SELECT toDate(timestamp) AS d, count() AS c, sum(cityHash64(spot_id)) AS h FROM wspr.silver GROUP BY d
            UNION ALL SELECT toDate(timestamp), count(), sum(cityHash64(spot_id)) FROM wspr.silver_rejects GROUP BY 1) GROUP BY d),
    b AS (SELECT toDate(timestamp) AS d, count() AS c, sum(cityHash64(id)) AS h FROM wspr.bronze GROUP BY d),
    x AS (SELECT arraySort(groupArrayIf(d, in_built(d) AND (s.c IS NULL OR b.c IS NULL OR s.c != b.c OR s.h != b.h))) AS days
          FROM b FULL JOIN s USING d SETTINGS join_use_nulls = 1)
-- The DIFF names its reason when every day is one bronze settled on after the build, inside the
-- sealed period (from 2026-06-01; V28's development hold-out runs to 2026-05-31): a rebuild of the
-- year clears its codes until the registry's next version, so it waits for the year's routine
-- rebuild once it settles. It stays a DIFF (M10).
SELECT 'wspr.silver', 'built days whose silver + rejects differ from bronze, by id (first 20)',
       if(empty(days), 'none',
          concat(toString(length(days)), ': ', arrayStringConcat(arrayMap(d -> toString(d), arraySlice(days, 1, 20)), ','),
                 if(arrayAll(d -> d >= '2026-06-01' AND settling(d), days),
                    ' (bronze settled after the build; inside the sealed period: expected until the routine rebuild of the year)', ''))), 'none'
FROM x;

-- Silver rows on a day no build names (a stray partition).
WITH built AS
    (SELECT toDate(extract(n, 'days ([0-9-]+)\\.\\.')) AS f, toDate(extract(n, '\\.\\.([0-9-]+)')) AS t
     FROM (SELECT year, argMax(note, at) AS n FROM data_mgmt.silver_build_log WHERE step = 'year' AND status = 'published' GROUP BY year)),
    (SELECT groupArray((f, t)) FROM built) AS ranges
SELECT 'wspr.silver', 'silver or rejects rows on a day no year build names', toString(
         (SELECT count() FROM wspr.silver WHERE NOT arrayExists(r -> toDate(timestamp) BETWEEN r.1 AND r.2, ranges))
       + (SELECT count() FROM wspr.silver_rejects WHERE NOT arrayExists(r -> toDate(timestamp) BETWEEN r.1 AND r.2, ranges))), '0';

-- RULE-21 (D22): every row has a decoder generation, and no year is all unknown.
SELECT 'wspr.silver', 'rows with no decoder_generation (wspr.silver, wspr.wsprdaemon_silver)', format('{} {}',
         toString((SELECT countIf(decoder_generation IS NULL) FROM wspr.silver)),
         toString((SELECT countIf(decoder_generation IS NULL) FROM wspr.wsprdaemon_silver))), '0 0';
SELECT 'wspr.silver', 'years whose every decoder_generation is unknown',
       if(count() = 0, 'none', arrayStringConcat(groupArray(toString(y)), ',')), 'none'
FROM (SELECT toYear(timestamp) AS y FROM wspr.silver GROUP BY y HAVING countIf(decoder_generation != 'unknown') = 0);

-- D17's codes: rx_code NULL exactly where the receiver is no one station (the codes step's own test).
SELECT 'wspr.silver', 'rows whose rx_code is NULL where it should be set, or set where it should be NULL',
       toString(countIf((rx_code IS NULL) != (placeholder_receiver OR receiver_multi_field OR rx_grid_from_tx))), '0'
FROM wspr.silver;
-- Its transmitter twin: tx_code NULL exactly where station.site RULE-1 excludes the transmitter, a
-- placeholder name (station.site/build.sql's list) or a spot wspr.wsprdaemon_link pairs with a hashed
-- WsprDaemon transmitter (station.site/evidence.sql's evidence_hashed). No other exclusion applies to
-- a silver transmitter. The placeholder list is build.sql's, copied: the two change together.
SELECT 'wspr.silver', 'rows whose tx_code is NULL where it should be set, or set where it should be NULL',
       toString(countIf((tx_code IS NULL) != (
           upper(toString(tx_call)) IN ('N0CALL', 'NOCALL', 'AB1CDE', 'SWL', 'TEST', 'AUTO', 'KIWISDR',
                                        'SDRNXZ', 'SWLNXZ', 'NA00SDR', 'NA001SWL', 'NA001SDR', 'NA02SDR')
           OR spot_id IN (SELECT assumeNotNull(l.spot_id) FROM wspr.wsprdaemon_link AS l
                          ALL INNER JOIN wspr.wsprdaemon_silver AS d
                            ON d.time = l.time AND d.rx_sign = l.rx_sign AND d.rx_id = l.rx_id
                           AND d.tx_sign = l.tx_sign AND d.wd_band = l.wd_band
                          WHERE d.tx_hashed AND l.spot_id IS NOT NULL)))), '0'
FROM wspr.silver;
