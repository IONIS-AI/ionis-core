-- solar.silver (docs/spec/solar.silver.yaml), in database db: every solar and geomagnetic observation
-- at its native resolution, one row per series, time and version (RULE-1). Never aggregated.
CREATE TABLE IF NOT EXISTS {db:Identifier}.silver
(
    series       LowCardinality(String),
    observed_at  DateTime64(3, 'UTC'),
    interval_s   UInt32,
    source       LowCardinality(String),
    value        Nullable(Float64),
    julian       Nullable(Float64),
    carrington   Nullable(Float64),
    definitive   Nullable(UInt8),
    first_seen   Nullable(DateTime64(3, 'UTC')),
    copy_order   Nullable(DateTime64(3, 'UTC')),
    asof_known   Nullable(UInt8),
    withdrawn    Bool,
    is_latest    Bool,
    burst        Bool,
    xrs_fallback Bool
)
ENGINE = MergeTree
PARTITION BY (series, toYear(observed_at))
ORDER BY (series, observed_at, source);
