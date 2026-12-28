-- The register's per-day evidence (docs/spec/data_mgmt.gap_register.yaml, freshness), into
-- db.gap_register_days under build_id, for every day day_from to day_to of the three WSPR feeds. Parameters:
-- db, holding the tables ddl.sql makes (wd_kept_files filled); src, holding wspr.bronze,
-- wspr.wsprdaemon_raw, wspr.wsprdaemon_noise and wspr.wsprdaemon_ingest_log; build_id; day_from; day_to.
-- A day with no rows is a row too (rows 0), so a day that gains its first rows differs. The hash is of the
-- whole row but our own ingested_at, as one tuple (a NULL in it is hashed as NULL, never a NULL hash: cityHash64 of a
-- NULL argument is NULL, which sum skips), so a reload of the same file changes nothing, and any changed
-- value, added row or removed row changes the day. The order rows are read in changes nothing (a sum).
-- RULE-3's time test (no row of the file newer than its load record) is part of the load evidence, so a
-- reload that stopped part-way, or the record that later completes it, changes the day.
INSERT INTO {db:Identifier}.gap_register_days
WITH days AS
(
    SELECT toDate(arrayJoin(range(toUInt32(toDateTime({day_from:Date}, 'UTC')),
                                  toUInt32(toDateTime({day_to:Date}, 'UTC')) + 1, 86400))) AS day
)
SELECT {build_id:UInt32}, f.feed, d.day, ifNull(h.n, 0), ifNull(h.c, 0),
       if(f.feed = 'wspr', '', concat(
           if(l.has, concat('load record: ', toString(l.file_size), ' bytes, ', ifNull(toString(l.rows_read), 'NULL'),
                            ' read, ', toString(l.row_count), ' rows, rejects ', toString(l.rejects),
                            if(ifNull(h.n, 0) = 0 OR h.newest <= l.loaded_at, '', ', a row newer than the record')), 'no load record'),
           '; ', if(k.has, concat('kept file: ', toString(k.file_size), ' bytes, ', toString(k.footer_rows), ' rows'),
                    'no kept file')))
FROM days AS d
CROSS JOIN (SELECT arrayJoin(['wspr', 'wsprdaemon_spots', 'wsprdaemon_noise']) AS feed) AS f
ALL LEFT JOIN
(
    SELECT 'wspr' AS feed, toDate(timestamp) AS day, count() AS n, sum(cityHash64(tuple(*))) AS c,
           toDateTime(0, 'UTC') AS newest
    FROM {src:Identifier}.bronze
    WHERE timestamp >= toDateTime({day_from:Date}, 'UTC') AND timestamp < toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY
    GROUP BY day
    UNION ALL
    SELECT 'wsprdaemon_spots', fetched_day, count(), sum(cityHash64(tuple(* EXCEPT (ingested_at)))), max(ingested_at)
    FROM {src:Identifier}.wsprdaemon_raw WHERE fetched_day BETWEEN {day_from:Date} AND {day_to:Date} GROUP BY fetched_day
    UNION ALL
    SELECT 'wsprdaemon_noise', fetched_day, count(), sum(cityHash64(tuple(* EXCEPT (ingested_at)))), max(ingested_at)
    FROM {src:Identifier}.wsprdaemon_noise WHERE fetched_day BETWEEN {day_from:Date} AND {day_to:Date} GROUP BY fetched_day
) AS h ON h.feed = f.feed AND h.day = d.day
ALL LEFT JOIN
(
    -- the latest record of each file, as day_status.sql reads it
    SELECT if(startsWith(file_path, 'spots/'), 'wsprdaemon_spots', 'wsprdaemon_noise') AS feed,
           toDate(substring(file_path, position(file_path, '/') + 1, 10)) AS day,
           file_size, rows_read, row_count, rejects, loaded_at, true AS has
    FROM {src:Identifier}.wsprdaemon_ingest_log FINAL
    WHERE match(file_path, '^(spots|noise)/\\d{4}-\\d{2}-\\d{2}\\.parquet$')
) AS l ON l.feed = f.feed AND l.day = d.day
ALL LEFT JOIN (SELECT toString(feed) AS feed, day, file_size, footer_rows, true AS has FROM {db:Identifier}.wd_kept_files) AS k
    ON k.feed = f.feed AND k.day = d.day
SETTINGS join_use_nulls = 1;
