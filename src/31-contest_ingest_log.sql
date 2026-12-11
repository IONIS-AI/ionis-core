-- ============================================================================
-- ionis-core: Contest Ingest Watermark Table
-- ============================================================================
-- Tracks which Cabrillo log files have been loaded into contest.bronze
-- by contest-ingest. Each row represents one .log file.
--
-- Design notes:
--   - ReplacingMergeTree(loaded_at) allows re-loads to update rather than
--     duplicate — only the latest row per file_path survives FINAL
--   - ORDER BY (file_path) gives O(1) lookup for "has this been loaded?"
--   - ~407K rows (one entry per Cabrillo log file)
--   - Contest logs are static (historical archives) — no file_size growth
--   - row_count=0 distinguishes primed entries (bootstrap) from real loads
--   - hostname tracks which host performed the ingest (multi-host safety)
--   - skipped_rows is the per-file count of QSO lines that could not be read. Since
--     2026-09-23 those lines are NOT skipped: they are in contest.bronze with
--     parse_error set (see contest.parse_rejects, a view), and row_count includes
--     them. The column keeps its name so existing readers do not break.
-- ============================================================================

CREATE TABLE IF NOT EXISTS contest.ingest_log (
    file_path    String                  COMMENT 'Relative path: cq-ww/2005cw/k1abc.log',
    file_size    UInt64                  COMMENT 'File size in bytes at load time',
    row_count    UInt64                  COMMENT 'Rows loaded (0 for primed entries)',
    skipped_rows UInt64 DEFAULT 0        COMMENT 'QSO lines the parser could not read; loaded as parse-failed rows, so counted in row_count',
    loaded_at    DateTime DEFAULT now()  COMMENT 'When loaded (UTC)',
    elapsed_ms   UInt32                  COMMENT 'Processing time ms',
    hostname     LowCardinality(String)  COMMENT 'Host that performed the load'
) ENGINE = ReplacingMergeTree(loaded_at)
ORDER BY (file_path)
SETTINGS index_granularity = 256
COMMENT 'Contest incremental ingest watermark — tracks loaded Cabrillo log files';
