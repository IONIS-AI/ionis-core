-- wspr.silver's tx_code and rx_code from the registry: db.silver is silver_db.silver's rows for the
-- UTC days from day_from to day_to, each end's code the site_id it is evidence for in
-- reg_db.site_end_code at version, NULL where station.site RULE-1 excluded the end. Codes never change
-- between versions (RULE-4), so the version only names which build wrote them. db.silver must exist
-- and be empty (wspr.silver's ddl.sql).
INSERT INTO {db:Identifier}.silver
SELECT s.* REPLACE (tc.site_id AS tx_code, rc.site_id AS rx_code)
FROM {silver_db:Identifier}.silver AS s
ALL LEFT JOIN
(
    SELECT ref, site_id FROM {reg_db:Identifier}.site_end_code
    WHERE registry_version = {version:UInt32} AND source = 'wspr' AND role = 'tx'
      AND time >= toDateTime({day_from:Date}, 'UTC') AND time < toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY
) AS tc ON tc.ref = s.spot_id
ALL LEFT JOIN
(
    SELECT ref, site_id FROM {reg_db:Identifier}.site_end_code
    WHERE registry_version = {version:UInt32} AND source = 'wspr' AND role = 'rx'
      AND time >= toDateTime({day_from:Date}, 'UTC') AND time < toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY
) AS rc ON rc.ref = s.spot_id
WHERE s.timestamp >= toDateTime({day_from:Date}, 'UTC') AND s.timestamp < toDateTime({day_to:Date}, 'UTC') + INTERVAL 1 DAY
SETTINGS join_use_nulls = 1;
