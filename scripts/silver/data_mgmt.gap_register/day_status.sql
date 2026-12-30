-- Each day's state for the gap register's WSPR feeds (docs/spec/data_mgmt.gap_register.yaml RULE-2, -3),
-- into db.wspr_day_status and db.wd_day_status, for the days day_from to day_to. Parameters: db, holding
-- the working tables ddl.sql makes; src, holding wspr.wsprdaemon_raw, wspr.wsprdaemon_noise and
-- wspr.wsprdaemon_ingest_log; cutoff, the build's cutoff. A day already written is replaced.

-- RULE-2. Silver doesn't re-prove bronze: a day is partial only where wspr.bronze's own spec records it
-- defective or short (wspr_recorded_days, reason 'recorded short', the defect as evidence), or while it
-- settles: unless the whole day ends more than 90 days before the cutoff, reason 'not settled'.
INSERT INTO {db:Identifier}.wspr_day_status
SELECT d.day,
       if(r.defect != '' OR settling, 'partial', 'observed'),
       multiIf(r.defect != '', 'recorded short', settling, 'not settled', ''),
       multiIf(r.defect != '', r.defect, settling, 'RULE-2: inside the 90-day settle window', '')
FROM
(
    SELECT toDate(arrayJoin(range(toUInt32(toDateTime({day_from:Date}, 'UTC')),
                                  toUInt32(toDateTime({day_to:Date}, 'UTC')) + 1, 86400))) AS day,
           -- settling: the day ends less than 90 days before the cutoff; exactly 90 is settled (RULE-2)
           toDateTime(day + 1, 'UTC') > {cutoff:DateTime} - INTERVAL 90 DAY AS settling
) AS d
ALL LEFT JOIN
(
    SELECT day, arrayStringConcat(arraySort(groupUniqArray(defect)), ', ') AS defect
    FROM {db:Identifier}.wspr_recorded_days GROUP BY day
) AS r ON r.day = d.day
SETTINGS join_use_nulls = 0;

-- RULE-3. Per feed and file day, the kept file reconciles when its latest load record exists, the kept file's
-- size and Parquet footer count equal the record's file_size and rows_read, bronze's rows of that file equal
-- row_count and rows_read, rejects is empty and no bronze row of it is newer than the record. A day that
-- doesn't is partial, 'not reconciled'; a reconciled file of no rows is a gap, 'empty file'.
INSERT INTO {db:Identifier}.wd_day_status
SELECT feed, day, state, reason, evidence FROM (
WITH
    days AS
    (
        SELECT f.1 AS feed, f.2 AS folder,
               toDate(arrayJoin(range(toUInt32(toDateTime({day_from:Date}, 'UTC')),
                                      toUInt32(toDateTime({day_to:Date}, 'UTC')) + 1, 86400))) AS day
        FROM (SELECT arrayJoin([('wsprdaemon_spots', 'spots'), ('wsprdaemon_noise', 'noise')]) AS f)
    ),
    held AS
    (
        SELECT 'wsprdaemon_spots' AS feed, toString(file_path) AS file_path, count() AS n, max(ingested_at) AS newest
        FROM {src:Identifier}.wsprdaemon_raw
        WHERE fetched_day BETWEEN {day_from:Date} AND {day_to:Date}
        GROUP BY file_path
        UNION ALL
        SELECT 'wsprdaemon_noise', toString(file_path), count(), max(ingested_at)
        FROM {src:Identifier}.wsprdaemon_noise
        WHERE fetched_day BETWEEN {day_from:Date} AND {day_to:Date}
        GROUP BY file_path
    )
SELECT
    d.feed AS feed, d.day AS day,
    has_log AND has_kept AND k.file_size = l.sz AND coalesce(k.footer_rows = l.rr, false)
        AND ifNull(h.n, 0) = l.rc AND coalesce(l.rr = ifNull(h.n, 0), false) AND empty(l.rj)
        AND (ifNull(h.n, 0) = 0 OR h.newest <= l.la) AS ok,
    multiIf(NOT ok, 'partial', ifNull(h.n, 0) = 0, 'gap', 'observed') AS state,
    multiIf(NOT ok, 'not reconciled', ifNull(h.n, 0) = 0, 'empty file', '') AS reason,
    concat(if(has_log, concat('load record: ', toString(l.rc), ' rows of ', ifNull(toString(l.rr), 'an unknown count'), ' read, ',
                              toString(l.sz), ' bytes'), 'no load record'),
           '; ', if(has_kept, concat('kept file: ', toString(k.file_size), ' bytes, ', toString(k.footer_rows), ' rows'),
                    'no kept file'),
           '; bronze: ', toString(ifNull(h.n, 0)), ' rows') AS evidence
FROM
(
    SELECT d.*, concat(d.folder, '/', toString(d.day), '.parquet') AS file_path FROM days AS d
) AS d
ALL LEFT JOIN
(
    -- the latest record of each file (ReplacingMergeTree on loaded_at), read whole
    SELECT file_path, row_count AS rc, rows_read AS rr, rejects AS rj, loaded_at AS la, file_size AS sz, true AS has_log
    FROM {src:Identifier}.wsprdaemon_ingest_log FINAL
) AS l ON l.file_path = d.file_path
ALL LEFT JOIN (SELECT *, true AS has_kept FROM {db:Identifier}.wd_kept_files) AS k
    ON toString(k.feed) = d.feed AND k.day = d.day
ALL LEFT JOIN held AS h ON h.feed = d.feed AND h.file_path = d.file_path
)
SETTINGS join_use_nulls = 0;
