-- The silver builds themselves (data_mgmt.silver_build_log): every step published, each after what it
-- reads, and every production table holding rows. Format: see run.sh. M10: a skipped, empty or stale
-- input fails, so a DIFF here is a step to run again before the tables' own checks mean anything.

-- 1. Each step and year's latest build is published (a later failure or skip means not).
SELECT 'build_log', 'step-years whose latest build is not published',
       if(count() = 0, 'none', arrayStringConcat(groupArray(concat(step, ' ', toString(year), ' ', toString(s))), ', ')), 'none'
FROM (SELECT step, year, argMax(status, at) AS s FROM data_mgmt.silver_build_log GROUP BY step, year) WHERE s != 'published';

-- 2. Every year from 2008 to the newest silver year is published, and its codes; transmission
--    evidence for every WsprDaemon year (2020 on); and the steps built once (gap register, balloon
--    list, path_geometry, registry, solar).
WITH (SELECT toYear(max(timestamp)) FROM wspr.silver) AS last,
     (SELECT max(at) FROM data_mgmt.silver_build_log WHERE step = 'migrate') AS migrated,
     -- a year published before the last structure change went into the old tables (done_already)
     (SELECT groupUniqArray((step, year)) FROM data_mgmt.silver_build_log WHERE status = 'published'
      AND (step != 'year' OR at >= migrated)) AS done
SELECT 'build_log', 'steps and years never published',
       if(empty(m), 'none', arrayStringConcat(m, ', ')), 'none'
FROM (SELECT arrayFlatten([
        arrayMap(y -> concat('year ', toString(y)), arrayFilter(y -> NOT has(done, ('year', y)), range(2008, last + 1))),
        arrayMap(y -> concat('codes ', toString(y)), arrayFilter(y -> NOT has(done, ('codes', y)), range(2008, last + 1))),
        arrayMap(y -> concat('txevidence ', toString(y)), arrayFilter(y -> NOT has(done, ('txevidence', y)), range(2020, last + 1))),
        arrayMap(x -> x, arrayFilter(x -> NOT has(done, (x, 0)), ['gap', 'balloon', 'paths', 'registry', 'solar']))]) AS m);

-- 3. A step that reads a year's silver started after that year was last published: codes (a rebuilt
--    year has none until the registry's next version) and transmission evidence; and paths after
--    every year.
WITH y AS (SELECT year, max(at) AS built FROM data_mgmt.silver_build_log WHERE step = 'year' AND status = 'published' GROUP BY year)
SELECT 'build_log', 'codes or txevidence built before the year silver it reads (stale)',
       if(count() = 0, 'none', arrayStringConcat(groupArray(concat(l.step, ' ', toString(l.year))), ', ')), 'none'
FROM (SELECT step, year, max(at - toIntervalSecond(seconds)) AS started FROM data_mgmt.silver_build_log
      WHERE step IN ('codes', 'txevidence') AND status = 'published' GROUP BY step, year) AS l
ALL INNER JOIN y ON y.year = l.year
WHERE l.started < y.built;
SELECT 'build_log', 'path_geometry built before the newest year (stale)',
       if((SELECT max(at - toIntervalSecond(seconds)) FROM data_mgmt.silver_build_log WHERE step = 'paths' AND status = 'published')
          >= (SELECT max(at) FROM data_mgmt.silver_build_log WHERE step = 'year' AND status = 'published'), 'no', 'yes'), 'no';

-- 4. Every production silver table holds rows.
SELECT 'build_log', 'silver tables with no rows',
       if(empty(e), 'none', arrayStringConcat(e, ', ')), 'none'
FROM (SELECT arrayFilter(x -> x != '', [
        if((SELECT count() FROM wspr.silver) = 0, 'wspr.silver', ''),
        if((SELECT count() FROM wspr.silver_rejects) = 0, 'wspr.silver_rejects', ''),
        if((SELECT count() FROM wspr.wsprdaemon_silver) = 0, 'wspr.wsprdaemon_silver', ''),
        if((SELECT count() FROM wspr.wsprdaemon_noise_silver) = 0, 'wspr.wsprdaemon_noise_silver', ''),
        if((SELECT count() FROM wspr.wsprdaemon_link) = 0, 'wspr.wsprdaemon_link', ''),
        if((SELECT count() FROM wspr.path_geometry) = 0, 'wspr.path_geometry', ''),
        if((SELECT count() FROM wspr.balloon_list) = 0, 'wspr.balloon_list', ''),
        if((SELECT count() FROM wspr.transmission_evidence) = 0, 'wspr.transmission_evidence', ''),
        if((SELECT count() FROM station.site) = 0, 'station.site', ''),
        if((SELECT count() FROM station.device) = 0, 'station.device', ''),
        if((SELECT count() FROM data_mgmt.gap_register) = 0, 'data_mgmt.gap_register', ''),
        if((SELECT count() FROM solar.silver) = 0, 'solar.silver', '')]) AS e);

-- 5. Freshness (wspr.silver's spec): silver's newest spot within a day of bronze's. A rebuild of the
--    current year clears its codes until the registry's next version, so inside the sealed period
--    (from 2026-06-01: V28's hold-out runs to 2026-05-31) silver waits for the year's routine rebuild;
--    the DIFF says so, and stays a DIFF (M10).
SELECT 'build_log', 'wspr.silver newest day; wspr.bronze newest day (within a day)',
       format('{} {}', toString(s), if(dateDiff('day', s, b) <= 1, 'within a day',
              concat(toString(b), if(s >= '2026-06-01', ' (the current year, inside the sealed period: a rebuild clears its codes until the next registry version; expected until the routine rebuild)', '')))),
       format('{} within a day', toString(s))
FROM (SELECT (SELECT toDate(max(timestamp)) FROM wspr.silver) AS s, (SELECT toDate(max(timestamp)) FROM wspr.bronze) AS b);

-- 6. Each year was built from the inputs the latest gap register build measured (wspr.silver RULE-1,
--    wsprdaemon_silver RULE-1, the register's freshness check): its publication's register build and the
--    latest hold the same evidence (rows, content, load record) for every feed and day the year built. A
--    year whose evidence differs was built from inputs that have changed since, and a publication that
--    recorded no register build can't be shown current, nor can a past year built only part-way (bronze
--    stopped short of its end): all three are stale, and an extraction refuses them.
WITH (SELECT max(build_id) FROM {dm_db:Identifier}.gap_register) AS latest,
     yrs AS (SELECT year, argMax(gap_build, at) AS pb,
                    toDate(argMax(extract(note, 'days [0-9-]+[.][.]([0-9-]+),'), at)) AS pt
             FROM {dm_db:Identifier}.silver_build_log WHERE step = 'year' AND status = 'published' GROUP BY year),
     -- every feed-day the year built must be in both builds once: evidence missing from either is a difference
     diffs AS (SELECT year, count() AS n FROM (
                 SELECT y.year AS year, toString(d.feed) AS feed, d.day AS day, 'a' AS side, d.rows AS rows, d.content AS content, d.load AS load
                 FROM {dm_db:Identifier}.gap_register_days AS d ALL INNER JOIN yrs AS y ON d.build_id = y.pb AND toYear(d.day) = y.year
                 WHERE d.day <= y.pt AND y.pb != 0
                 UNION ALL
                 SELECT y.year, toString(d.feed), d.day, 'b', d.rows, d.content, d.load
                 FROM (SELECT * FROM {dm_db:Identifier}.gap_register_days WHERE build_id = latest) AS d
                 ALL INNER JOIN yrs AS y ON toYear(d.day) = y.year
                 WHERE d.day <= y.pt AND y.pb != 0
                 UNION ALL
                 SELECT year, arrayJoin(['wspr', 'wsprdaemon_spots', 'wsprdaemon_noise']), day, 'want', 0, 0, ''
                 FROM (SELECT year, arrayJoin(arrayMap(i -> greatest(toDate(concat(toString(year), '-01-01')), toDate('2008-03-11')) + i,
                              range(toUInt32(pt - greatest(toDate(concat(toString(year), '-01-01')), toDate('2008-03-11')) + 1)))) AS day
                       FROM yrs WHERE pb != 0))
               GROUP BY year, feed, day HAVING countIf(side = 'a') != 1 OR countIf(side = 'b') != 1
                      OR uniqExactIf((rows, content, load), side != 'want') != 1)
SELECT 'build_log', 'years whose inputs differ from the latest gap register build, recorded none, or were built part-way (stale)',
       if(empty(m), 'none', arrayStringConcat(m, ', ')), 'none'
FROM (SELECT arrayConcat(
        (SELECT arraySort(groupArray(concat(toString(year), ' (no register build recorded)'))) FROM yrs WHERE pb = 0),
        (SELECT arraySort(groupArray(concat(toString(year), ' (built only through ', toString(pt), ')'))) FROM yrs
         WHERE pb != 0 AND year < toYear(today()) AND pt != toDate(concat(toString(year), '-12-31'))),
        (SELECT arraySort(groupArray(concat(toString(year), ' (', toString(n), ' feed-days changed)'))) FROM (SELECT year, count() AS n FROM diffs GROUP BY year))) AS m);
