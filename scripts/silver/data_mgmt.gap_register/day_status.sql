-- Each day's state for the gap register's WSPR feeds (docs/spec/data_mgmt.gap_register.yaml RULE-2, -3),
-- into db.wspr_day_status and db.wd_day_status, for the days day_from to day_to. Parameters: db, holding
-- the working tables ddl.sql makes; src, holding wspr.bronze, wspr.wsprdaemon_raw, wspr.wsprdaemon_noise
-- and wspr.wsprdaemon_ingest_log; cutoff, the build's cutoff. A day already written is replaced. The
-- heavy part, the snapshot against bronze, reads one day and its neighbours, so a long range runs day by day.

-- RULE-2. A day is partial, 'not reconciled', unless
--   (a) bronze's ids equal the union of its kept inputs' accepted ids (wspr_day_check), and, where a
--       wspr.live file is among the day's inputs,
--   (b) that file, the snapshot, is whole (its pieces tile the day, each holds only rows inside it and its
--       lines equal wspr.live's own count) and every id in it is in bronze, unless bronze's converter rejects
--       the line itself, and every bronze id is in it, unless a source difference wspr.bronze records
--       (a SOURCE- defect, never one of ours) accounts for it (wspr_accounted). An id is looked for on its
--       own day, and on a neighbouring one only where bronze took it from another input.
-- Then it is partial, 'not settled', unless the whole day ends more than 90 days before the cutoff and
-- before the snapshot was taken.
INSERT INTO {db:Identifier}.wspr_day_status
SELECT day, state, reason, evidence FROM (
WITH
    days AS
    (
        SELECT toDate(arrayJoin(range(toUInt32(toDateTime({day_from:Date}, 'UTC')),
                                      toUInt32(toDateTime({day_to:Date}, 'UTC')) + 1, 86400))) AS day
    ),
    pieces AS
    (
        SELECT day, count() AS n, countIf(live_count IS NULL) AS uncounted,
               countIf(live_count IS NOT NULL AND lines != live_count) + countIf(outside > 0) AS short,
               min(taken) AS taken,
               -- the pieces tile the day: sorted, the first starts it, each ends where the next starts, the last ends it
               arraySort(groupArray((piece_from, piece_to))) AS ps,
               ps[1].1 = toDateTime(day, 'UTC') AND ps[-1].2 = toDateTime(day, 'UTC') + 86400
                   AND arrayAll(i -> ps[i].2 = ps[i + 1].1, range(1, length(ps))) AS tiles
        FROM {db:Identifier}.wspr_snapshot_pieces
        WHERE day BETWEEN {day_from:Date} AND {day_to:Date}
        GROUP BY day
    ),
    -- an id is matched in the other table on its own day; on a neighbouring day only where bronze took the
    -- id from another input (the merge rule: the archive's copy, timed across midnight from wspr.live's).
    -- The lookup reads a day either side of the days built, so the answer doesn't depend on the batch
    live_only AS
    (
        SELECT s.day AS day, uniqExact(s.id) AS n
        FROM {db:Identifier}.wspr_snapshot_ids AS s
        ALL LEFT JOIN
        (
            SELECT id, toDate(timestamp, 'UTC') AS bday, NOT startsWith(toString(source), 'wspr.live') AS other, true AS hit
            FROM {src:Identifier}.bronze
            WHERE timestamp >= toDateTime({day_from:Date}, 'UTC') - INTERVAL 1 DAY
              AND timestamp < toDateTime({day_to:Date}, 'UTC') + INTERVAL 2 DAY
        ) AS b ON b.id = s.id
        WHERE s.day BETWEEN {day_from:Date} AND {day_to:Date} AND NOT s.copy_rejected
          AND NOT (b.hit AND (b.bday = s.day OR (b.other AND b.bday BETWEEN s.day - 1 AND s.day + 1)))
        GROUP BY s.day
    ),
    -- every bronze id, whichever input it was taken from, is in the snapshot, unless a source difference
    -- wspr.bronze records accounts for it (wspr_accounted)
    bronze_missing AS
    (
        SELECT day, count() AS n
        FROM
        (
            SELECT b.id AS id, toDate(b.timestamp, 'UTC') AS day,
                   max(s.hit AND (s.day = day OR (NOT startsWith(toString(b.source), 'wspr.live')
                                                  AND s.day BETWEEN day - 1 AND day + 1))) AS found
            FROM {src:Identifier}.bronze AS b
            ALL LEFT JOIN
            (
                SELECT DISTINCT id, day, true AS hit FROM {db:Identifier}.wspr_snapshot_ids
                WHERE day BETWEEN {day_from:Date} - 1 AND {day_to:Date} + 1
            ) AS s ON s.id = b.id
            WHERE b.timestamp >= toDateTime({day_from:Date}, 'UTC') AND b.timestamp < toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY
            GROUP BY b.id, day
        )
        WHERE NOT found AND (day, id) NOT IN (SELECT day, id FROM {db:Identifier}.wspr_accounted
                                              WHERE startsWith(defect, 'wspr.bronze SOURCE-'))
        GROUP BY day
    )
SELECT
    d.day AS day,
    has_check AND c.basis = 'archive and wspr.live' AS with_live,
    if(reason = '', 'observed', 'partial') AS state,
    multiIf(
        NOT has_check OR NOT c.inputs_match, 'not reconciled',
        with_live AND (p.n = 0 OR NOT p.tiles OR p.uncounted > 0 OR p.short > 0 OR lo.n > 0 OR bl.n > 0), 'not reconciled',
        -- settled: the whole day ends more than 90 days before the cutoff, and before the snapshot was taken
        toDateTime(d.day + 1, 'UTC') > {cutoff:DateTime} - INTERVAL 90 DAY
            OR (with_live AND toDateTime(d.day + 1, 'UTC') > p.taken - INTERVAL 90 DAY), 'not settled',
        '') AS reason,
    concat(
        if(has_check, concat('basis ', toString(c.basis), '; input ids bronze lacks ', toString(c.input_only),
                             ', bronze ids no input holds ', toString(c.bronze_only)), 'no reconciliation record'),
        if(with_live,
           concat('; snapshot ', if(p.n = 0, 'missing', concat(toString(p.n), ' piece(s) taken ', toString(p.taken),
                  ', tiling the day ', toString(p.tiles), ', uncounted ', toString(p.uncounted),
                  ', short or holding rows outside ', toString(p.short))),
                  '; wspr.live ids bronze lacks ', toString(lo.n), ', bronze ids it lacks, unaccounted ', toString(bl.n)),
           '')) AS evidence
FROM days AS d
ALL LEFT JOIN (SELECT *, true AS has_check FROM {db:Identifier}.wspr_day_check) AS c ON c.day = d.day
ALL LEFT JOIN pieces AS p ON p.day = d.day
ALL LEFT JOIN live_only AS lo ON lo.day = d.day
ALL LEFT JOIN bronze_missing AS bl ON bl.day = d.day
)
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
