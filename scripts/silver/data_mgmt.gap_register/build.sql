-- The gap register for the WSPR feeds (docs/spec/data_mgmt.gap_register.yaml RULE-1 to -3, -9), build
-- build_id, into db.gap_register. Parameters: db, holding the working tables (ddl.sql) with day_status.sql
-- run over the same days; src, holding wspr.bronze, wspr.ingest_log, wspr.wsprdaemon_raw,
-- wspr.wsprdaemon_noise and wspr.wsprdaemon_ingest_log; build_id; cutoff, the build's cutoff (its hour is the last whole hour it
-- saw); day_from and day_to, the days built (a production build gives each feed's whole lifetime).
--
-- Each feed's lifetime, cut to the days built, is tiled in units: an hour of the feed, or, where the day's
-- state settles it, the day (partial; WsprDaemon's empty file). Contiguous units of one state, reason,
-- precision, time basis and evidence merge into one interval, so the intervals tile the lifetime with no
-- overlap by construction. A feed ends at the cutoff or at the end of the days built, whichever is
-- earlier, and before that at the end of its last day, the latest of the last day it holds rows for, the
-- last its load log records and the last measured from a kept file (wspr: wspr.ingest_log and
-- wspr_day_check; WsprDaemon: wspr.wsprdaemon_ingest_log and wd_kept_files), so a file fetched and never
-- loaded is inside the lifetime and partial (the spec's lifetimes). A day day_status.sql didn't measure is partial, never
-- observed. rbn, pskr_legacy, pskr_capture and dscovr (RULE-4 to -7), and RULE-8's recorded windows, none
-- of them a WSPR feed's, are not built here.
DROP TABLE IF EXISTS {db:Identifier}.gap_units;

CREATE TABLE {db:Identifier}.gap_units
(
    feed       Enum8('wspr' = 1, 'wsprdaemon_spots' = 2, 'wsprdaemon_noise' = 3),
    substream  String,
    start      DateTime('UTC'),
    end        DateTime('UTC'),
    state      Enum8('observed' = 1, 'gap' = 2, 'partial' = 3),
    precision  Enum8('second' = 1, 'minute' = 2, 'hour' = 3, 'day' = 4),
    time_basis Enum8('spot time' = 1, 'receive time' = 2, 'file day' = 3),
    reason     String,
    evidence   String
)
ENGINE = MergeTree
ORDER BY (feed, substream, start);

-- ── wspr (RULE-2): the feed by hour, the per-day record, and minutes 0-9 ─────────────────────────
INSERT INTO {db:Identifier}.gap_units
WITH
    toStartOfHour({cutoff:DateTime}) AS cut,
    greatest(toDateTime('2008-03-11 22:00:00', 'UTC'), toDateTime({day_from:Date}, 'UTC')) AS life_start,
    least(cut, toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY,
          toDateTime(greatest(
              toDate((SELECT max(timestamp) FROM {src:Identifier}.bronze WHERE timestamp < cut), 'UTC'),
              (SELECT max(toDate(replaceAll(substring(file_path, 1, 10), '/', '-'))) FROM {src:Identifier}.ingest_log
               WHERE match(file_path, '^[0-9]{4}/[0-9]{2}/[0-9]{2}\\.jsonl\\.gz$')),
              (SELECT max(day) FROM {db:Identifier}.wspr_day_check)), 'UTC') + INTERVAL 1 DAY) AS life_end
SELECT 'wspr', '', h, h + 3600,
       multiIf(partial, 'partial', n > 0, 'observed', 'gap'),
       if(partial, 'day', 'hour'), 'spot time',
       multiIf(partial, rs, n > 0, '', 'no spots'),
       multiIf(partial, ev, n > 0, '', 'RULE-2: no wspr.bronze row in the hour')
FROM
(
    SELECT h.h AS h, ifNull(n.n, 0) AS n,
           ds.st != 'observed' AS partial,
           if(ds.st = '', 'not reconciled', ds.rs) AS rs,
           if(ds.st = '', 'no day status', ds.ev) AS ev
    FROM
    (
        SELECT toDateTime(arrayJoin(range(toUInt32(life_start), toUInt32(greatest(life_end, life_start)), 3600)), 'UTC') AS h
    ) AS h
    ALL LEFT JOIN
    (
        SELECT day, toString(state) AS st, toString(reason) AS rs, evidence AS ev FROM {db:Identifier}.wspr_day_status FINAL
    ) AS ds ON ds.day = toDate(h.h, 'UTC')
    ALL LEFT JOIN
    (
        SELECT toStartOfHour(timestamp) AS h, count() AS n
        FROM {src:Identifier}.bronze
        WHERE timestamp >= life_start AND timestamp < life_end
        GROUP BY h
    ) AS n ON n.h = h.h
)
SETTINGS join_use_nulls = 0;

-- 'reconciliation': one interval per whole UTC day from 2008-03-11 to the feed's end, observed or partial
INSERT INTO {db:Identifier}.gap_units
WITH
    toStartOfHour({cutoff:DateTime}) AS cut,
    greatest(toDateTime('2008-03-11 00:00:00', 'UTC'), toDateTime({day_from:Date}, 'UTC')) AS life_start,
    toStartOfDay(least(cut, toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY,
          toDateTime(greatest(
              toDate((SELECT max(timestamp) FROM {src:Identifier}.bronze WHERE timestamp < cut), 'UTC'),
              (SELECT max(toDate(replaceAll(substring(file_path, 1, 10), '/', '-'))) FROM {src:Identifier}.ingest_log
               WHERE match(file_path, '^[0-9]{4}/[0-9]{2}/[0-9]{2}\\.jsonl\\.gz$')),
              (SELECT max(day) FROM {db:Identifier}.wspr_day_check)), 'UTC') + INTERVAL 1 DAY)) AS life_end
SELECT 'wspr', 'reconciliation', d, d + 86400,
       if(ds.st = 'observed', 'observed', 'partial'), 'day', 'spot time',
       multiIf(ds.st = 'observed', '', ds.st = '', 'not reconciled', ds.rs),
       if(ds.st = '', 'no day status', ds.ev)
FROM
(
    SELECT toDateTime(arrayJoin(range(toUInt32(life_start), toUInt32(greatest(life_end, life_start)), 86400)), 'UTC') AS d
) AS d
ALL LEFT JOIN
(
    SELECT day, toString(state) AS st, toString(reason) AS rs, evidence AS ev FROM {db:Identifier}.wspr_day_status FINAL
) AS ds ON ds.day = toDate(d.d, 'UTC')
SETTINGS join_use_nulls = 0;

-- 'minutes 0-9' (D8): minutes 0 to 9 of each hour of the months WSPRnet depleted, 2023-10 to 2025-05 but
-- 2025-01 (wspr.bronze SOURCE-1), are partial, for wspr.silver's readers; every other minute is observed
INSERT INTO {db:Identifier}.gap_units
WITH
    toStartOfHour({cutoff:DateTime}) AS cut,
    greatest(toDateTime('2008-03-11 22:00:00', 'UTC'), toDateTime({day_from:Date}, 'UTC')) AS life_start,
    least(cut, toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY,
          toDateTime(greatest(
              toDate((SELECT max(timestamp) FROM {src:Identifier}.bronze WHERE timestamp < cut), 'UTC'),
              (SELECT max(toDate(replaceAll(substring(file_path, 1, 10), '/', '-'))) FROM {src:Identifier}.ingest_log
               WHERE match(file_path, '^[0-9]{4}/[0-9]{2}/[0-9]{2}\\.jsonl\\.gz$')),
              (SELECT max(day) FROM {db:Identifier}.wspr_day_check)), 'UTC') + INTERVAL 1 DAY) AS life_end
SELECT 'wspr', 'minutes 0-9', u.1, u.2, u.3, 'minute', 'spot time', u.4, u.5
FROM
(
    SELECT toDateTime(arrayJoin(range(toUInt32(life_start), toUInt32(greatest(life_end, life_start)), 3600)), 'UTC') AS h,
           toYYYYMM(h) BETWEEN 202310 AND 202505 AND toYYYYMM(h) != 202501 AS depleted,
           arrayJoin(if(depleted,
               [(h, h + 600, 'partial', 'WSPRnet minutes 0-9 depleted', 'wspr.bronze SOURCE-1'),
                (h + 600, h + 3600, 'observed', '', '')],
               [(h, h + 3600, 'observed', '', '')])) AS u
);

-- ── wsprdaemon_spots and wsprdaemon_noise (RULE-3, RULE-9): by file day, then by hour ──────────────
INSERT INTO {db:Identifier}.gap_units
WITH toStartOfHour({cutoff:DateTime}) AS cut
SELECT feed, '', h, h + 3600,
       multiIf(byday, st, n > 0, 'observed', 'gap'),
       if(byday, 'day', 'hour'), if(byday, 'file day', 'spot time'),
       multiIf(byday, rs, n > 0, '', 'no rows'),
       multiIf(byday, ev, n > 0, '', concat('RULE-3: no ', tbl, ' row in the hour'))
FROM
(
    SELECT f.feed AS feed, f.tbl AS tbl, f.h AS h, ifNull(n.n, 0) AS n,
           -- a partial day or an empty file settles the whole day; a day not measured is partial
           ds.st != 'observed' AS byday,
           if(ds.st = '', 'partial', ds.st) AS st,
           if(ds.st = '', 'not reconciled', ds.rs) AS rs,
           if(ds.st = '', 'no day status', ds.ev) AS ev
    FROM
    (
        SELECT feed, tbl,
               toDateTime(arrayJoin(range(toUInt32(life_start), toUInt32(greatest(life_end, life_start)), 3600)), 'UTC') AS h
        FROM
        (
            SELECT l.feed AS feed, l.tbl AS tbl,
                   greatest(l.first, toDateTime({day_from:Date}, 'UTC')) AS life_start,
                   least(cut, toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY,
                         toDateTime(greatest(ifNull(e.held, toDate(0)), ifNull(e.logged, toDate(0)), ifNull(e.kept, toDate(0))), 'UTC')
                             + INTERVAL 1 DAY) AS life_end
            FROM
            (
                SELECT arrayJoin([('wsprdaemon_spots', 'wspr.wsprdaemon_raw', toDateTime('2020-03-29 00:00:00', 'UTC')),
                                  ('wsprdaemon_noise', 'wspr.wsprdaemon_noise', toDateTime('2020-06-01 00:00:00', 'UTC'))]) AS x,
                       x.1 AS feed, x.2 AS tbl, x.3 AS first
            ) AS l
            ALL LEFT JOIN
            (
                -- the last day each feed holds rows for, has a load record for, and keeps a file for
                SELECT feed, max(held) AS held, max(logged) AS logged, max(kept) AS kept
                FROM
                (
                    SELECT 'wsprdaemon_spots' AS feed, max(fetched_day) AS held, CAST(NULL, 'Nullable(Date)') AS logged, CAST(NULL, 'Nullable(Date)') AS kept
                    FROM {src:Identifier}.wsprdaemon_raw WHERE fetched_day <= toDate(cut)
                    UNION ALL
                    SELECT 'wsprdaemon_noise', max(fetched_day), NULL, NULL
                    FROM {src:Identifier}.wsprdaemon_noise WHERE fetched_day <= toDate(cut)
                    UNION ALL
                    SELECT if(startsWith(file_path, 'spots/'), 'wsprdaemon_spots', 'wsprdaemon_noise'), NULL,
                           max(toDate(substring(file_path, position(file_path, '/') + 1, 10))), NULL
                    FROM {src:Identifier}.wsprdaemon_ingest_log
                    WHERE match(file_path, '^(spots|noise)/[0-9]{4}-[0-9]{2}-[0-9]{2}\\.parquet$')
                    GROUP BY 1
                    UNION ALL
                    SELECT toString(feed), NULL, NULL, max(day) FROM {db:Identifier}.wd_kept_files GROUP BY feed
                )
                GROUP BY feed
            ) AS e ON e.feed = l.feed
        )
    ) AS f
    ALL LEFT JOIN
    (
        SELECT toString(feed) AS feed, day, toString(state) AS st, toString(reason) AS rs, evidence AS ev
        FROM {db:Identifier}.wd_day_status FINAL
    ) AS ds ON ds.feed = f.feed AND ds.day = toDate(f.h, 'UTC')
    ALL LEFT JOIN
    (
        SELECT 'wsprdaemon_spots' AS feed, toStartOfHour(time) AS h, count() AS n
        FROM {src:Identifier}.wsprdaemon_raw
        WHERE fetched_day BETWEEN {day_from:Date} AND {day_to:Date}
        GROUP BY h
        UNION ALL
        SELECT 'wsprdaemon_noise', toStartOfHour(time), count()
        FROM {src:Identifier}.wsprdaemon_noise
        WHERE fetched_day BETWEEN {day_from:Date} AND {day_to:Date}
        GROUP BY 2
    ) AS n ON n.feed = f.feed AND n.h = f.h
)
SETTINGS join_use_nulls = 0;

-- ── merge contiguous units into intervals, but the per-day record ─────────────────────────────────────
INSERT INTO {db:Identifier}.gap_register
SELECT {build_id:UInt32}, feed, substream, s, e, state,
       -- day precision only between UTC midnights; an interval the lifetime or the cutoff clips is by hour
       if(precision = 'day' AND (s != toStartOfDay(s) OR e != toStartOfDay(e)), 'hour', precision),
       time_basis, reason, evidence
FROM
(
SELECT feed, substream, min(start) AS s, max(end) AS e, state, precision, time_basis, reason, evidence
FROM
(
    SELECT *, sum(new) OVER (PARTITION BY feed, substream ORDER BY start ROWS UNBOUNDED PRECEDING) AS run
    FROM
    (
        SELECT *,
               (lagInFrame(end) OVER w != start OR lagInFrame(state) OVER w != state
                OR lagInFrame(reason) OVER w != reason OR lagInFrame(precision) OVER w != precision
                OR lagInFrame(time_basis) OVER w != time_basis OR lagInFrame(evidence) OVER w != evidence
                OR row_number() OVER w = 1
                -- 'reconciliation' is one interval per day (RULE-2): its days never merge
                OR substream = 'reconciliation') AS new
        FROM {db:Identifier}.gap_units
        WINDOW w AS (PARTITION BY feed, substream ORDER BY start ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
    )
)
GROUP BY feed, substream, run, state, precision, time_basis, reason, evidence
);

DROP TABLE {db:Identifier}.gap_units;
