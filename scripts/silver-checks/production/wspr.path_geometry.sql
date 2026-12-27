-- wspr.path_geometry against the spot tables (its spec's reconciliation): its pairs equal the distinct
-- (tx_grid, rx_grid) pairs of wspr.silver and wspr.wsprdaemon_silver, each once, both ways. Format: see run.sh.
SELECT 'wspr.path_geometry', 'pairs twice', toString(count()), '0'
FROM (SELECT tx_grid, rx_grid FROM wspr.path_geometry GROUP BY ALL HAVING count() > 1);
WITH p AS (SELECT DISTINCT toString(tx_grid) AS tx, toString(rx_grid) AS rx FROM
           (SELECT tx_grid, rx_grid FROM wspr.silver UNION ALL SELECT tx_grid, rx_grid FROM wspr.wsprdaemon_silver))
SELECT 'wspr.path_geometry', 'spot pairs with no row; rows of no spot pair', format('{} {}',
         toString((SELECT count() FROM p WHERE (tx, rx) NOT IN (SELECT toString(tx_grid), toString(rx_grid) FROM wspr.path_geometry))),
         toString((SELECT count() FROM wspr.path_geometry WHERE (toString(tx_grid), toString(rx_grid)) NOT IN (SELECT tx, rx FROM p)))), '0 0';
