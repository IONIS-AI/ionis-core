-- wspr.balloon_list RULE-3: a transmitter never heard with a valid locator, as transmitter or
-- reporter in wspr.bronze or as tx_sign or rx_sign in wspr.wsprdaemon_raw, through bronze_through,
-- is a type2_telemetry entry. Reads the whole history: run once per production version.
-- Parameters: db, src, list_version, bronze_through (as velocity.sql).
INSERT INTO {db:Identifier}.balloon_list
SELECT {list_version:UInt32}, {bronze_through:Date}, c, 'type2_telemetry', toDate('1970-01-01'), 0, spots
FROM
(
    SELECT replaceAll(toString(callsign), '\0', '') AS c, count() AS spots
    FROM {src:Identifier}.bronze
    WHERE timestamp < toDateTime({bronze_through:Date}, 'UTC') + INTERVAL 1 DAY
    GROUP BY c
    HAVING match(c, '^[A-Z0-9/]{3,12}$')
)
WHERE c NOT IN
(
    SELECT replaceAll(toString(callsign), '\0', '') FROM {src:Identifier}.bronze
    WHERE timestamp < toDateTime({bronze_through:Date}, 'UTC') + INTERVAL 1 DAY
      AND match(upper(replaceAll(toString(grid), '\0', '')), '^[A-R]{2}[0-9]{2}([A-X]{2})?$')
    UNION DISTINCT
    SELECT replaceAll(toString(reporter), '\0', '') FROM {src:Identifier}.bronze
    WHERE timestamp < toDateTime({bronze_through:Date}, 'UTC') + INTERVAL 1 DAY
      AND match(upper(replaceAll(toString(reporter_grid), '\0', '')), '^[A-R]{2}[0-9]{2}([A-X]{2})?$')
    UNION DISTINCT
    SELECT if(startsWith(tx_sign, '<') AND endsWith(tx_sign, '>'), substring(tx_sign, 2, length(tx_sign) - 2), tx_sign)
    FROM {src:Identifier}.wsprdaemon_raw
    WHERE time < toDateTime({bronze_through:Date}, 'UTC') + INTERVAL 1 DAY
      AND match(upper(tx_loc), '^[A-R]{2}[0-9]{2}([A-X]{2})?$')
    UNION DISTINCT
    SELECT rx_sign FROM {src:Identifier}.wsprdaemon_raw
    WHERE time < toDateTime({bronze_through:Date}, 'UTC') + INTERVAL 1 DAY
      AND match(upper(rx_loc), '^[A-R]{2}[0-9]{2}([A-X]{2})?$')
);
