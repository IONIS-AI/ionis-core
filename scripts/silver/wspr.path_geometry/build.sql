-- wspr.path_geometry RULE-1 and RULE-2: into db.path_geometry, every (tx_grid, rx_grid) pair of
-- silver_db.silver (wspr.silver) and wd_db.wsprdaemon_silver that it doesn't hold yet, with its geometry
-- from the ionis_geo_ functions (src/56-geometry_functions.sql, docs/spec/GEOMETRY.md). A pair's row
-- never changes, so a run only adds. Parameters: db, silver_db, wd_db.
INSERT INTO {db:Identifier}.path_geometry
SELECT tx_grid, rx_grid,
       ionis_geo_centre_lat(tx_grid), ionis_geo_centre_lon(tx_grid), ionis_geo_centre_lat(rx_grid), ionis_geo_centre_lon(rx_grid),
       ionis_geo_distance_km(tx_grid, rx_grid), ionis_geo_azimuth(tx_grid, rx_grid), ionis_geo_vertex_lat(tx_grid, rx_grid),
       ionis_geo_mid_lat(tx_grid, rx_grid), ionis_geo_mid_lon(tx_grid, rx_grid)
FROM
(
    SELECT DISTINCT tx_grid, rx_grid
    FROM
    (
        SELECT tx_grid, rx_grid FROM {silver_db:Identifier}.silver
        UNION ALL
        SELECT tx_grid, rx_grid FROM {wd_db:Identifier}.wsprdaemon_silver
    )
)
WHERE (tx_grid, rx_grid) NOT IN (SELECT tx_grid, rx_grid FROM {db:Identifier}.path_geometry);
