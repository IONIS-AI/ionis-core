-- ============================================================================
-- ionis-core: load reconciliation in the bronze load logs
-- ============================================================================
-- Every row a loader reads from a raw file is either loaded or rejected for a
-- counted reason, so for each file:   rows_read = row_count + sum(rejects)
-- and for each source:               raw rows  = bronze rows + rejects.
-- The loader refuses to record a file whose numbers do not add up.
--
--   rows_read  NULL: loaded before this was recorded (no reconciliation for that file)
--   rejects    reason -> rows, e.g. {'frequency negative': 3}; empty when nothing was rejected
--
-- A reload builds its own log beside the live one (CREATE TABLE ... AS <db>.ingest_log)
-- and swaps it in with the table, so it inherits these columns.
-- ============================================================================

ALTER TABLE wspr.ingest_log
    ADD COLUMN IF NOT EXISTS rows_read Nullable(UInt64) COMMENT 'Rows read from the file; = row_count + sum(rejects). NULL: before reconciliation was recorded' AFTER file_size,
    ADD COLUMN IF NOT EXISTS rejects Map(String, UInt64) COMMENT 'Rows rejected, by reason' AFTER row_count;

ALTER TABLE rbn.ingest_log
    ADD COLUMN IF NOT EXISTS rows_read Nullable(UInt64) COMMENT 'Rows read from the file; = row_count + sum(rejects). NULL: before reconciliation was recorded' AFTER file_size,
    ADD COLUMN IF NOT EXISTS rejects Map(String, UInt64) COMMENT 'Rows rejected, by reason' AFTER row_count;

ALTER TABLE contest.ingest_log
    ADD COLUMN IF NOT EXISTS rows_read Nullable(UInt64) COMMENT 'Rows read from the file; = row_count + sum(rejects). NULL: before reconciliation was recorded' AFTER file_size,
    ADD COLUMN IF NOT EXISTS rejects Map(String, UInt64) COMMENT 'Rows rejected, by reason' AFTER row_count,
    ADD COLUMN IF NOT EXISTS skipped_rows UInt64 DEFAULT 0 COMMENT 'QSO lines the parser could not read; loaded as parse-failed rows, so counted in row_count' AFTER rejects;

ALTER TABLE pskr.capture_ingest_log
    ADD COLUMN IF NOT EXISTS rows_read Nullable(UInt64) COMMENT 'Rows read from the file; = row_count + sum(rejects). NULL: before reconciliation was recorded' AFTER file_size,
    ADD COLUMN IF NOT EXISTS rejects Map(String, UInt64) COMMENT 'Rows rejected, by reason' AFTER row_count;
