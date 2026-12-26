-- wspr.transmission_evidence (docs/spec/wspr.transmission_evidence.yaml), in database db: which
-- receivers decoded each transmission, one row per transmitter, start time, band, segment and mode.
CREATE TABLE IF NOT EXISTS {db:Identifier}.transmission_evidence
(
    time                DateTime('UTC'),
    cycle               DateTime('UTC'),
    tx_call             LowCardinality(String),
    band                Int32,
    segment             Enum8('main' = 1, 'eu' = 2),
    mode                Enum8('WSPR-2' = 1, 'WSPR-15' = 2, 'FST4W-120' = 3, 'FST4W-300' = 4, 'FST4W-900' = 5, 'FST4W-1800' = 6, 'unknown' = 7),
    ambiguous_receivers Array(String),
    receivers           Array(String),
    receiver_sources    Array(Enum8('wspr' = 1, 'wsprdaemon' = 2, 'both' = 3)),
    n_receivers         UInt16
)
ENGINE = MergeTree
PARTITION BY toYYYYMM(cycle)
ORDER BY (cycle, band, tx_call, time, segment, mode);
