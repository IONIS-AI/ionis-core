-- The register build's load records (docs/spec/data_mgmt.gap_register.yaml, freshness), into
-- db.gap_register_loads under build_id, for every day day_from to day_to of the three WSPR feeds.
-- Parameters: db, holding the tables ddl.sql makes (wd_kept_files and wspr_kept_files filled); src,
-- holding wspr.ingest_log and wspr.wsprdaemon_ingest_log; build_id; day_from; day_to. Each file's latest
-- record (the logs keep one row per file, the latest winning). A day with none says so. Kept for a reader
-- to compare at extraction; nothing in the runner reads it.
INSERT INTO {db:Identifier}.gap_register_loads
WITH days AS
(
    SELECT toDate(arrayJoin(range(toUInt32(toDateTime({day_from:Date}, 'UTC')),
                                  toUInt32(toDateTime({day_to:Date}, 'UTC')) + 1, 86400))) AS day
),
rec AS
(
    -- wspr: a monthly wsprspots CSV holds every day of its month, a daily wspr.live file its day
    SELECT 'wspr' AS feed, d AS day, file_path, file_size, rows_read, row_count, rejects, loaded_at, elapsed_ms, hostname
    FROM
    (
        SELECT file_path, file_size, rows_read, row_count, rejects, loaded_at, elapsed_ms, toString(hostname) AS hostname,
               extract(file_path, 'wsprspots-(\\d{4}-\\d{2})\\.csv\\.gz$') AS month,
               extract(file_path, '^(?:live/)?(\\d{4}/\\d{2}/\\d{2})\\.jsonl\\.gz$') AS daily
        FROM {src:Identifier}.ingest_log FINAL
    )
    ARRAY JOIN if(month != '',
                  arrayMap(i -> toDate(concat(month, '-01')) + i,
                           range(toUInt32(toLastDayOfMonth(toDate(concat(month, '-01'))) - toDate(concat(month, '-01')) + 1))),
                  if(daily != '', [toDate(replaceAll(daily, '/', '-'))], [])) AS d
    UNION ALL
    -- WsprDaemon: the day's file, as days.sql and day_status.sql read it
    SELECT if(startsWith(file_path, 'spots/'), 'wsprdaemon_spots', 'wsprdaemon_noise'),
           toDate(substring(file_path, position(file_path, '/') + 1, 10)),
           file_path, file_size, rows_read, row_count, rejects, loaded_at, elapsed_ms, toString(hostname)
    FROM {src:Identifier}.wsprdaemon_ingest_log FINAL
    WHERE match(file_path, '^(spots|noise)/\\d{4}-\\d{2}-\\d{2}\\.parquet$')
),
kept AS
(
    SELECT 'wspr' AS feed, arrayJoin(range(toUInt32(day_from), toUInt32(day_to) + 1)) AS d,
           concat(path, ': ', toString(file_size), ' bytes, modified ', toString(modified)) AS what
    FROM {db:Identifier}.wspr_kept_files
    UNION ALL
    SELECT toString(feed), toUInt32(day), concat(file_path, ': ', toString(file_size), ' bytes, ', toString(footer_rows), ' rows')
    FROM {db:Identifier}.wd_kept_files
)
SELECT {build_id:UInt32}, f.feed, d.day,
       if(empty(r.l), 'no load record', arrayStringConcat(r.l, '; ')),
       if(empty(k.l), 'no kept file', arrayStringConcat(k.l, '; '))
FROM days AS d
CROSS JOIN (SELECT arrayJoin(['wspr', 'wsprdaemon_spots', 'wsprdaemon_noise']) AS feed) AS f
ALL LEFT JOIN
(
    SELECT feed, day, arraySort(groupArray(concat(file_path, ': ', toString(file_size), ' bytes, ',
               ifNull(toString(rows_read), 'NULL'), ' read, ', toString(row_count), ' rows, rejects ', toString(rejects),
               ', loaded ', toString(loaded_at), ' in ', toString(elapsed_ms), ' ms on ', hostname))) AS l
    FROM rec GROUP BY feed, day
) AS r ON r.feed = f.feed AND r.day = d.day
ALL LEFT JOIN
(
    SELECT feed, toDate(d) AS day, arraySort(groupArray(what)) AS l
    FROM kept GROUP BY feed, day
) AS k ON k.feed = f.feed AND k.day = d.day
SETTINGS join_use_nulls = 0;
