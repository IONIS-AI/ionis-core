-- wspr.path_geometry (docs/spec/wspr.path_geometry.yaml), in database db: one row per (tx_grid, rx_grid)
-- pair, the path's geometry between the two square centres. The spot tables keep the two squares and
-- join here; values that depend on the time as well are computed by the extract.
CREATE TABLE IF NOT EXISTS {db:Identifier}.path_geometry
(
    tx_grid     FixedString(4),
    rx_grid     FixedString(4),
    tx_lat      Float32,
    tx_lon      Float32,
    rx_lat      Float32,
    rx_lon      Float32,
    distance_km UInt32,
    azimuth     Nullable(UInt16),
    vertex_lat  Nullable(Float32),
    mid_lat     Nullable(Float32),
    mid_lon     Nullable(Float32)
)
ENGINE = MergeTree
ORDER BY (tx_grid, rx_grid);
