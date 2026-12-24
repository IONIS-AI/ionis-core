-- wspr.wsprdaemon_noise_silver's build (docs/spec/wspr.wsprdaemon_noise_silver.yaml), into database
-- db, for the days from day_from to day_to. Parameters: db; src, the database holding
-- wspr.wsprdaemon_noise and wspr.wsprdaemon_ingest_log; gap_db and gap_build, the gap register build.
--
-- RULE-1 as wspr.wsprdaemon_silver's build applies it: a day is built only when its file reconciles
-- with its latest load record, and only when the register build gap_build covers it for
-- wsprdaemon_noise and doesn't mark it partial. A day left out is counted apart by the runner, with its bronze rows.

-- The scratch table's flags inherit LowCardinality from the strings they are computed from; it is dropped below.
SET allow_suspicious_low_cardinality_types = 1;

DROP TABLE IF EXISTS {db:Identifier}.wsprdaemon_noise_classified;

CREATE TABLE {db:Identifier}.wsprdaemon_noise_classified ENGINE = MergeTree ORDER BY tuple() AS
WITH
-- RULE-1, the register's half: the days build gap_build of the register marks observed for wsprdaemon_noise and
-- and never partial; a day it doesn't cover was never checked, and one it calls a gap had nothing, so
-- both are left out too
eligible_days AS
(
    SELECT d FROM
    (
        SELECT toDate(arrayJoin(range(toUInt32(toDate(start)), toUInt32(toDate(end - 1)) + 1))) AS d, state
        FROM {gap_db:Identifier}.gap_register
        WHERE build_id = {gap_build:UInt32} AND feed = 'wsprdaemon_noise' AND substream = ''
    )
    GROUP BY d HAVING countIf(state = 'partial') = 0 AND countIf(state = 'observed') > 0
),
reconciled AS
(
    SELECT b.file_path AS file_path
    FROM
    (
        SELECT file_path, any(fetched_day) AS day, count() AS n, max(ingested_at) AS newest
        FROM {src:Identifier}.wsprdaemon_noise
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
)
SELECT
    time, site, receiver, rx_loc, toString(band) AS label, rms_level, c2_level, ov,
    -- RULE-2: WsprDaemon's label in metres, 80eu and 60eu a second segment of 80 m and 60 m
    toInt32(multiIf(label = '2200', 100, label = '630', 101, label = '160', 102, label IN ('80', '80eu'), 103,
                    label IN ('60', '60eu'), 104, label = '40', 105, label = '30', 106, label = '20', 107,
                    label = '17', 108, label = '15', 109, label = '12', 110, label = '10', 111, label = '6', 200,
                    label = '4', 201, label = '2', 202, label = '1', 300, label = '0', 302, 0)) AS iband,
    if(label IN ('80eu', '60eu'), 'eu', 'main') AS segment,
    multiIf(iband = 0, 'RULE-3', NOT match(site, '[A-Za-z]'), 'RULE-4', '') AS rule,
    multiIf(iband = 0, label, NOT match(site, '[A-Za-z]'), 'site_no_letter', '') AS defect
FROM {src:Identifier}.wsprdaemon_noise
WHERE fetched_day BETWEEN {day_from:Date} AND {day_to:Date} AND file_path IN (SELECT file_path FROM reconciled);

INSERT INTO {db:Identifier}.wsprdaemon_noise_silver
SELECT
    time, toStartOfInterval(time, INTERVAL 2 MINUTE), site, receiver, rx_grid,
    if(rx_grid IS NULL, NULL, ionis_geo_centre_lat(assumeNotNull(rx_grid))),
    if(rx_grid IS NULL, NULL, ionis_geo_centre_lon(assumeNotNull(rx_grid))),
    iband, segment,
    -- RULE-5
    if(rms_level BETWEEN -200 AND 0, rms_level, NULL),
    if(c2_level BETWEEN -200 AND 0, c2_level, NULL),
    -- RULE-6
    if(ov >= 0 AND ov < 1000000000, toUInt32(ov), NULL),
    -- RULE-7
    toMinute(time) % 2 = 1
FROM
(
    -- RULE-8: a 4- or 6-character locator, or a 5-character one whose first four are a field and square
    SELECT *, if(match(upper(rx_loc), '^[A-R]{2}[0-9]{2}([A-X]{2})?$') OR match(upper(rx_loc), '^[A-R]{2}[0-9]{2}.$'),
                 toFixedString(upper(substring(rx_loc, 1, 4)), 4), NULL) AS rx_grid
    FROM {db:Identifier}.wsprdaemon_noise_classified
    WHERE rule = ''
);

INSERT INTO {db:Identifier}.wsprdaemon_noise_silver_rejects
SELECT time, site, receiver, label, rule, defect
FROM {db:Identifier}.wsprdaemon_noise_classified
WHERE rule != '';

DROP TABLE {db:Identifier}.wsprdaemon_noise_classified;
