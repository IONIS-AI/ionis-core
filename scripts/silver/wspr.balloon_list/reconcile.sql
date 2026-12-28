-- wspr.balloon_list's reconciliation against wspr.bronze (docs/spec/wspr.balloon_list.yaml): RULE-2 and
-- RULE-3 recomputed from bronze through bronze_through, written apart from velocity.sql and type2.sql (a
-- locator checked character by character, squares counted by a map, telemetry by a join, not NOT IN), and
-- compared with list_db.balloon_list's list_version both ways: one TSV line, the keys (callsign,
-- flag_reason, flag_date) only the recomputation has, the keys only the list has, the keys whose
-- daily_squares or total_spots differ, and the keys the list holds more than once. Read-only. Parameters: list_db, list_version, src (wspr.bronze and
-- wspr.wsprdaemon_raw), bronze_through, and day_from and day_to, the days whose velocity entries are
-- compared (a year at a time, for memory); telemetry, 1 to compare the type2_telemetry entries too (the
-- whole history, once).
WITH
    -- a valid locator (wspr.silver RULE-9): 4 or 6 characters, field A-R, square 0-9, subsquare A-X
    (g -> (length(g) IN (4, 6)
           AND substring(g, 1, 1) BETWEEN 'A' AND 'R' AND substring(g, 2, 1) BETWEEN 'A' AND 'R'
           AND substring(g, 3, 1) BETWEEN '0' AND '9' AND substring(g, 4, 1) BETWEEN '0' AND '9'
           AND (length(g) = 4 OR (substring(g, 5, 1) BETWEEN 'A' AND 'X' AND substring(g, 6, 1) BETWEEN 'A' AND 'X')))) AS valid,
    -- a callsign RULE-7 passes: 3 to 12 of A-Z, 0-9 and /
    (c -> length(c) BETWEEN 3 AND 12 AND length(replaceRegexpAll(c, '[A-Z0-9/]', '')) = 0) AS callsign_ok,
    toDateTime({bronze_through:Date}, 'UTC') + INTERVAL 1 DAY AS stop
SELECT 'balloon_list', toString(countIf(only = 'want')), toString(countIf(only = 'have')), toString(countIf(only = 'both' AND NOT same)),
       toString(countIf(copies > 1))
FROM
(
    SELECT multiIf(w.has AND h.has, 'both', w.has, 'want', 'have') AS only,
           w.daily_squares = h.daily_squares AND w.total_spots = h.total_spots AS same, h.copies AS copies
    FROM
    (
        SELECT callsign, 'velocity_day' AS flag_reason, day AS flag_date, toUInt16(length(mapKeys(sq))) AS daily_squares,
               spots AS total_spots, true AS has
        FROM
        (
            SELECT callsign, day, sumMapIf(map(square, toUInt64(1)), square != '') AS sq, count() AS spots
            FROM
            (
                SELECT replaceAll(toString(callsign), '\0', '') AS callsign, toDate(timestamp, 'UTC') AS day,
                       upper(replaceAll(toString(grid), '\0', '')) AS g, if(valid(g), substring(g, 1, 4), '') AS square
                FROM {src:Identifier}.bronze
                WHERE timestamp >= toDateTime({day_from:Date}, 'UTC') AND timestamp < toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY
                  AND timestamp < stop
            )
            WHERE callsign_ok(callsign)
            GROUP BY callsign, day
        )
        WHERE length(mapKeys(sq)) >= 45 AND arrayMax(mapValues(sq)) * 10 < arraySum(mapValues(sq)) * 9
        UNION ALL
        SELECT t.callsign, 'type2_telemetry', toDate('1970-01-01'), toUInt16(0), t.spots, true
        FROM
        (
            SELECT replaceAll(toString(callsign), '\0', '') AS callsign, count() AS spots,
                   countIf(valid(upper(replaceAll(toString(grid), '\0', '')))) AS located
            FROM {src:Identifier}.bronze WHERE {telemetry:UInt8} = 1 AND timestamp < stop
            GROUP BY callsign
        ) AS t
        LEFT ANTI JOIN
        (
            SELECT DISTINCT replaceAll(toString(reporter), '\0', '') AS callsign FROM {src:Identifier}.bronze
            WHERE {telemetry:UInt8} = 1 AND timestamp < stop AND valid(upper(replaceAll(toString(reporter_grid), '\0', '')))
            UNION ALL
            SELECT DISTINCT replaceRegexpOne(tx_sign, '^<(.*)>$', '\\1') FROM {src:Identifier}.wsprdaemon_raw
            WHERE {telemetry:UInt8} = 1 AND time < stop AND valid(upper(tx_loc))
            UNION ALL
            SELECT DISTINCT rx_sign FROM {src:Identifier}.wsprdaemon_raw
            WHERE {telemetry:UInt8} = 1 AND time < stop AND valid(upper(rx_loc))
        ) AS o ON o.callsign = t.callsign
        WHERE callsign_ok(t.callsign) AND t.located = 0
    ) AS w
    FULL JOIN
    (
        SELECT callsign, flag_reason, flag_date, any(daily_squares) AS daily_squares, any(total_spots) AS total_spots,
               count() AS copies, true AS has
        FROM {list_db:Identifier}.balloon_list
        WHERE list_version = {list_version:UInt32}
          AND ((flag_reason = 'velocity_day' AND flag_date BETWEEN {day_from:Date} AND {day_to:Date})
               OR (flag_reason = 'type2_telemetry' AND {telemetry:UInt8} = 1))
        GROUP BY callsign, flag_reason, flag_date
    ) AS h ON h.callsign = w.callsign AND h.flag_reason = w.flag_reason AND h.flag_date = w.flag_date
)
SETTINGS join_use_nulls = 1
FORMAT TSV;
