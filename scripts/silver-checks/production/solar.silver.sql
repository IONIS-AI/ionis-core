-- solar.silver against its inputs (its spec's reconciliation): each version row of each versions
-- table once, and one row per series and minute where an input has a record, by key (count and a sum
-- of the keys' hashes: time, copy_order, julian and carrington); each key once, with
-- exactly one latest version; every series' newest row within 2 days of its input's (freshness).
-- The real-time solar wind (solar.dscovr, a ReplacingMergeTree: a newer report replaces a minute
-- without changing a count) is compared row by row: the build's own query over the winning rows
-- against silver's rtsw rows. Format: see run.sh. The inputs gain rows every hour, so a DIFF in the counts right after a build is
-- an input that changed since: rebuild solar (about 10 s) and run again.
WITH (t, o, j, c) -> cityHash64(toUInt32(toDateTime(t)), toUInt64(ifNull(o, 0)), ifNull(toString(j), ''), ifNull(toString(c), '')) AS kh
SELECT 'solar.silver', 'series whose rows differ from their input, by key (silver of input rows)',
       if(count() = 0, 'none', arrayStringConcat(groupArray(concat(series, ' ', ifNull(toString(got.1), 'none'), ' of ', ifNull(toString(want.1), 'none'))), ', ')), 'none'
FROM (
    SELECT series, got, want FROM (SELECT CAST(series, 'String') AS series, (count(), sum(kh(observed_at, copy_order, julian, carrington))) AS got
                                   FROM solar.silver GROUP BY series) AS g
    FULL JOIN (
        SELECT arrayJoin(['kp', 'ap']) AS series, (SELECT (count(), sum(kh(observed_at, copy_order, NULL, NULL))) FROM solar.kp_versions) AS want
        UNION ALL SELECT 'kp_noaa', (SELECT (count(), sum(kh(observed_at, copy_order, NULL, NULL))) FROM solar.kp_noaa_versions)
        UNION ALL SELECT arrayJoin(['hp30', 'ap30']), (SELECT (count(), sum(kh(observed_at, copy_order, NULL, NULL))) FROM solar.hp30_versions)
        UNION ALL SELECT arrayJoin(['sfi_observed', 'sfi_adjusted']), (SELECT (count(), sum(kh(observed_at, copy_order, julian, carrington))) FROM solar.sfi_versions)
        UNION ALL SELECT 'ssn', (SELECT (count(), sum(kh(observed_on, copy_order, NULL, NULL))) FROM solar.ssn_versions)
        UNION ALL SELECT arrayJoin(['xrs_long', 'xrs_short']),
                         (SELECT (count(), sum(kh(m, NULL, NULL, NULL))) FROM (SELECT DISTINCT observed_at AS m FROM solar.goes_xrs_1m_bronze WHERE observed_at IS NOT NULL))
        UNION ALL SELECT arrayJoin(['bt', 'bx_gsm', 'by_gsm', 'bz_gsm']),
                         (SELECT (count(), sum(kh(m, NULL, NULL, NULL))) FROM (SELECT time AS m FROM solar.dscovr FINAL
                                                                         UNION ALL SELECT DISTINCT observed_at FROM solar.dscovr_m1m_bronze))
        UNION ALL SELECT arrayJoin(['speed', 'density', 'temperature']),
                         (SELECT (count(), sum(kh(m, NULL, NULL, NULL))) FROM (SELECT time AS m FROM solar.dscovr FINAL
                                                                         UNION ALL SELECT DISTINCT observed_at FROM solar.dscovr_f1m_bronze))
    ) AS w USING series WHERE got IS NULL OR want IS NULL OR got != want
) SETTINGS join_use_nulls = 1;
SELECT 'solar.silver', 'keys twice', toString(count()), '0'
FROM (SELECT series, observed_at, source, julian, carrington, copy_order FROM solar.silver GROUP BY ALL HAVING count() > 1);
SELECT 'solar.silver', 'keys without exactly one latest version', toString(count()), '0'
FROM (SELECT series, observed_at, source, julian, carrington FROM solar.silver GROUP BY ALL HAVING countIf(is_latest) != 1);
SELECT 'solar.silver', 'series whose newest row is over 2 days behind its input',
       if(count() = 0, 'none', arrayStringConcat(groupArray(concat(series, ' ', toString(s), ' of ', toString(i))), ', ')), 'none'
FROM (
    SELECT series, s, i FROM (SELECT CAST(series, 'String') AS series, toDateTime(max(observed_at)) AS s FROM solar.silver GROUP BY series) AS g
    ALL INNER JOIN (
        SELECT arrayJoin(['kp', 'ap']) AS series, (SELECT toDateTime(max(observed_at)) FROM solar.kp_versions) AS i
        UNION ALL SELECT 'kp_noaa', (SELECT toDateTime(max(observed_at)) FROM solar.kp_noaa_versions)
        UNION ALL SELECT arrayJoin(['hp30', 'ap30']), (SELECT toDateTime(max(observed_at)) FROM solar.hp30_versions)
        UNION ALL SELECT arrayJoin(['sfi_observed', 'sfi_adjusted']), (SELECT toDateTime(max(observed_at)) FROM solar.sfi_versions)
        UNION ALL SELECT 'ssn', (SELECT toDateTime(max(observed_on)) FROM solar.ssn_versions)
        UNION ALL SELECT arrayJoin(['xrs_long', 'xrs_short']), (SELECT toDateTime(max(observed_at)) FROM solar.goes_xrs_1m_bronze)
        UNION ALL SELECT arrayJoin(['bt', 'bx_gsm', 'by_gsm', 'bz_gsm', 'speed', 'density', 'temperature']), (SELECT toDateTime(max(time)) FROM solar.dscovr FINAL)
    ) AS w USING series WHERE s < i - INTERVAL 2 DAY
);
SELECT 'solar.silver', 'real-time solar wind rows, count and fingerprint: silver = the winning solar.dscovr rows',
       toString((SELECT (count(), sum(cityHash64(formatRow('TSV', series, observed_at, interval_s, source, value, is_latest))))
                 FROM solar.silver WHERE startsWith(source, 'rtsw-'))),
       toString((SELECT (count(), sum(cityHash64(formatRow('TSV', *)))) FROM (
-- include: solar.silver/build.sql dscovr
       )));
