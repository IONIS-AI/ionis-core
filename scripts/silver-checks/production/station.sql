-- station.site and station.device against their specs' reconciliations, at the latest registry
-- version, and the codes wspr.silver holds against the sites' natural keys (D17). Derived from the
-- specs, never from station.site/build.sql or codes.sql: a site is the callsign upper-cased and the
-- 4-character square (station.site RULE-2); a device is the receiver name as served, its rx_id and its
-- site (station.device RULE-1). Format: see run.sh.

-- One version for every check below: the registry's last logged publication and each table's latest
-- version agree. A publication stopped between the two tables leaves them apart, and the device checks
-- would otherwise read an older version than the site checks.
SELECT 'station.site', 'the last published registry version; station.site latest; station.device latest',
       format('{} {} {}', toString(p), toString(s), toString(d)), format('{} {} {}', toString(p), toString(p), toString(p))
FROM (SELECT (SELECT toUInt32OrZero(extract(argMaxIf(note, at, status = 'published'), '^version ([0-9]+),'))
              FROM data_mgmt.silver_build_log WHERE step = 'registry') AS p,
             (SELECT ifNull(max(registry_version), 0) FROM station.site) AS s,
             (SELECT ifNull(max(registry_version), 0) FROM station.device) AS d);

-- The previous version kept in both tables (RULE-4 keeps every version), so the id checks below compare
-- against something: a version after 1 with its predecessor gone from either table would otherwise pass them.
WITH (SELECT max(registry_version) FROM station.site) AS v
SELECT 'station.site', 'latest version after 1 whose previous version is missing from station.site; from station.device',
       format('{} {}', toString(v > 1 AND (SELECT count() FROM station.site WHERE registry_version = v - 1) = 0),
                       toString(v > 1 AND (SELECT count() FROM station.device WHERE registry_version = v - 1) = 0)), '0 0';

-- The keys: no site key or site_id twice in a version, no device key or device_id twice.
WITH (SELECT max(registry_version) FROM station.site) AS v
SELECT 'station.site', 'site keys (callsign, square) twice; site_ids twice (latest version)',
       format('{} {}', toString((SELECT count() FROM (SELECT callsign, square FROM station.site WHERE registry_version = v
                                                       GROUP BY ALL HAVING count() > 1))),
                       toString((SELECT count() FROM (SELECT site_id FROM station.site WHERE registry_version = v
                                                       GROUP BY ALL HAVING count() > 1)))), '0 0';
WITH (SELECT max(registry_version) FROM station.device) AS v
SELECT 'station.device', 'device keys (rx_sign, rx_id, site_id) twice; device_ids twice (latest version)',
       format('{} {}', toString((SELECT count() FROM (SELECT rx_sign, rx_id, site_id FROM station.device WHERE registry_version = v
                                                       GROUP BY ALL HAVING count() > 1))),
                       toString((SELECT count() FROM (SELECT device_id FROM station.device WHERE registry_version = v
                                                       GROUP BY ALL HAVING count() > 1)))), '0 0';

-- RULE-4 (both specs): a key's id never changes. Every id of the previous version is in the latest
-- under the same key, and no previous key has another id.
WITH (SELECT max(registry_version) FROM station.site) AS v
SELECT 'station.site', 'previous-version sites missing or with another key in the latest version',
       toString(count()), '0'
FROM (SELECT site_id, callsign, square FROM station.site WHERE registry_version = v - 1) AS p
ALL LEFT JOIN (SELECT site_id, callsign, square, true AS here FROM station.site WHERE registry_version = v) AS n
    USING (site_id)
WHERE NOT n.here OR n.callsign != p.callsign OR n.square != p.square;
WITH (SELECT max(registry_version) FROM station.device) AS v
SELECT 'station.device', 'previous-version devices missing or with another key in the latest version',
       toString(count()), '0'
FROM (SELECT device_id, rx_sign, rx_id, site_id FROM station.device WHERE registry_version = v - 1) AS p
ALL LEFT JOIN (SELECT device_id, rx_sign, rx_id, site_id, true AS here FROM station.device WHERE registry_version = v) AS n
    USING (device_id)
WHERE NOT n.here OR n.rx_sign != p.rx_sign OR n.rx_id != p.rx_id OR n.site_id != p.site_id;

-- station.device's reconciliation: every device's site is a site of the same version.
WITH (SELECT max(registry_version) FROM station.device) AS v
SELECT 'station.device', 'devices whose site_id is no site of their version',
       toString(count()), '0'
FROM (SELECT site_id FROM station.device WHERE registry_version = v) AS d
WHERE d.site_id NOT IN (SELECT site_id FROM station.site WHERE registry_version = v);

-- D17's codes are the sites' ids: every tx_code and rx_code wspr.silver holds names, in the latest
-- version, the site whose key is that row's callsign upper-cased and square. (Where a code is NULL is
-- wspr.silver.sql's check.)
WITH (SELECT max(registry_version) FROM station.site) AS v
SELECT 'station.site', 'wspr.silver codes naming no site, or a site of another callsign or square (tx; rx)',
       format('{}; {}', toString(countIf(s.tx_code IS NOT NULL AND (NOT t.here OR t.callsign != upper(toString(s.tx_call))
                                                                    OR t.square != s.tx_grid))),
                        toString(countIf(s.rx_code IS NOT NULL AND (NOT r.here OR r.callsign != upper(toString(s.rx_call))
                                                                    OR r.square != s.rx_grid)))), '0; 0'
FROM (SELECT tx_code, rx_code, tx_call, rx_call, tx_grid, rx_grid FROM wspr.silver) AS s
ALL LEFT JOIN (SELECT site_id, callsign, square, true AS here FROM station.site WHERE registry_version = v) AS t
    ON t.site_id = s.tx_code
ALL LEFT JOIN (SELECT site_id, callsign, square, true AS here FROM station.site WHERE registry_version = v) AS r
    ON r.site_id = s.rx_code;

-- station.device's reconciliation: every accepted WsprDaemon receiver end belongs to exactly one
-- device: its name as served and rx_id, at the site of its callsign and square. Not accepted (station.site
-- RULE-1, as wspr.silver RULE-19 judges a name): a placeholder, upper-cased less anything from its
-- first - or _, or a name wspr.silver flags multi-field in that hour.
WITH (SELECT max(registry_version) FROM station.device) AS v,
     multi AS (SELECT DISTINCT toString(rx_call) AS rx_sign, toStartOfHour(timestamp) AS h FROM wspr.silver
               WHERE receiver_multi_field AND timestamp >= '2020-01-01 00:00:00')
SELECT 'station.device', 'accepted WsprDaemon receiver rows in no device, or in a device of another site',
       toString(countIf(NOT dv.here)), '0'
FROM
(
    SELECT toString(rx_sign) AS rx_sign, toString(rx_id) AS rx_id, rx_grid, time FROM wspr.wsprdaemon_silver
    WHERE upper(replaceRegexpOne(rx_sign, '[-_].*$', '')) NOT IN ('N0CALL', 'NOCALL', 'AB1CDE', 'SWL', 'TEST', 'AUTO',
              'KIWISDR', 'SDRNXZ', 'SWLNXZ', 'NA00SDR', 'NA001SWL', 'NA001SDR', 'NA02SDR')
      AND (toString(rx_sign), toStartOfHour(time)) NOT IN (SELECT rx_sign, h FROM multi)
) AS w
ALL LEFT JOIN (SELECT site_id, callsign, square FROM station.site WHERE registry_version = v) AS st
    ON st.callsign = upper(w.rx_sign) AND st.square = w.rx_grid
ALL LEFT JOIN (SELECT rx_sign, rx_id, site_id, true AS here FROM station.device WHERE registry_version = v) AS dv
    ON dv.rx_sign = w.rx_sign AND dv.rx_id = w.rx_id AND dv.site_id = st.site_id;
