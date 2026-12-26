-- ==============================================================================
-- Name..........: @PROGRAM@ - Silver decoder generation
-- Version.......: @VERSION@
-- Copyright.....: @COPYRIGHT@
-- Description...: The decoder-generation mapping of wspr.silver RULE-21 and wspr.wsprdaemon_silver RULE-16
-- ==============================================================================
--
-- SQL functions (server-wide, prefix ionis_decoder_), the one implementation of the mapping table in
-- docs/spec/wspr.silver.yaml RULE-21, which the silver builds and the runner's in-place fill call.
-- A generation is the reporting software's family and major.minor version, then '/' and the decoder
-- side the mode gives: wspr (WSPR-2, WSPR-15), fst4w (FST4W-*), mixed (mode_ambiguous), unknown (mode
-- unknown: WSPRnet's code 0 on every row before 2020). 'unknown' alone where the version is empty, NULL or
-- matches no row of the table; never NULL.
-- It is a column value only: no row is rejected or dropped for it.

-- family: src 'wspr' reads wspr.silver's version forms, 'wd' WsprDaemon's own (wspr.wsprdaemon_silver);
-- '' when no row of the table matches. The first row that matches wins.
CREATE OR REPLACE FUNCTION ionis_decoder_family AS (src, v) -> multiIf(
    v IS NULL OR v = '', '',
    src = 'wd', if(match(v, '^(WD_)?[0-9]+\\.[0-9]+'), concat('wd-', extract(v, '^(?:WD_)?([0-9]+\\.[0-9]+)')), ''),
    match(v, '^WD_[0-9]+\\.[0-9]+'), concat('wd-', extract(v, '^WD_([0-9]+\\.[0-9]+)')),
    match(v, '^[0-9]+\\.[0-9]+.* Kiwi$'), concat('kiwi-', extract(v, '^([0-9]+\\.[0-9]+)')),
    match(v, '^[0-9]+\\.[0-9]+_r[0-9]+'), concat('wspr-', extract(v, '^([0-9]+\\.[0-9]+)')),
    match(v, '^[1-3]\\.[0-9]+\\.[0-9]+'), concat('wsjtx-', extract(v, '^([1-3]\\.[0-9]+)')),
    startsWith(v, 'SparkSDR'), 'sparksdr',
    startsWith(v, 'web-888'), 'web-888',
    startsWith(v, 'UberSDR'), 'ubersdr',
    startsWith(v, 'CWSL_DIGI'), 'cwsl_digi',
    match(v, '^DS_[0-9]+\\.[0-9]+'), concat('digiskimmer-', extract(v, '^DS_([0-9]+\\.[0-9]+)')),
    match(v, '^RP[0-9]'), 'redpitaya',
    '');

-- generation: the family and the decoder side, or 'unknown'
CREATE OR REPLACE FUNCTION ionis_decoder_generation AS (src, v, mode, ambiguous) ->
    if(ionis_decoder_family(src, v) = '', 'unknown',
       concat(ionis_decoder_family(src, v), '/',
              multiIf(toString(mode) = 'unknown', 'unknown', ambiguous, 'mixed',
                      startsWith(toString(mode), 'FST4W'), 'fst4w', 'wspr')));
