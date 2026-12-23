-- wspr.balloon_list RULE-2: a transmitter heard from 45 or more valid 4-character squares in one
-- UTC day is a velocity_day entry for that day. Parameters: db (the list's database), src (the
-- database holding wspr.bronze), list_version, bronze_through, and velocity_from and velocity_to,
-- the first and last days screened: the whole history through bronze_through in production; June
-- 2025 for the pilot, whose version keeps the copied list's bronze_through.
INSERT INTO {db:Identifier}.balloon_list
SELECT {list_version:UInt32}, {bronze_through:Date}, c, 'velocity_day', d, toUInt16(squares), spots
FROM
(
    SELECT c, toDate(timestamp, 'UTC') AS d,
           uniqExactIf(upper(substring(g, 1, 4)), match(upper(g), '^[A-R]{2}[0-9]{2}([A-X]{2})?$')) AS squares,
           count() AS spots
    FROM
    (
        SELECT replaceAll(toString(callsign), '\0', '') AS c, timestamp, replaceAll(toString(grid), '\0', '') AS g
        FROM {src:Identifier}.bronze
        WHERE timestamp >= toDateTime({velocity_from:Date}, 'UTC')
          AND timestamp < toDateTime(least({velocity_to:Date}, {bronze_through:Date}), 'UTC') + INTERVAL 1 DAY
    )
    WHERE match(c, '^[A-Z0-9/]{3,12}$')
    GROUP BY c, d
    HAVING squares >= 45
);
