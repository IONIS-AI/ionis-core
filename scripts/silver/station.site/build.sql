-- station.site and station.device, registry_version version, into database db, from db.site_evidence
-- and the previous version (version - 1) of db.site and db.device. Parameters: db; version; built_at.
-- Writes every site and device under version, and db.site_end_code: each evidence row's site and
-- device, or the reason RULE-1 excluded it. Rebuilding from the same evidence and the same previous
-- version gives the same rows whatever the input order: every choice below is by sorted keys.

-- RULE-4: a build writes the version after the latest, never one skipped or one written already. The
-- latest is the greatest any table holds: a build whose every end was excluded writes end codes only.
SELECT throwIf(greatest(ifNull((SELECT max(registry_version) FROM {db:Identifier}.site), 0),
                        ifNull((SELECT max(registry_version) FROM {db:Identifier}.device), 0),
                        ifNull((SELECT max(registry_version) FROM {db:Identifier}.site_end_code), 0)) + 1 != {version:UInt32},
               'registry_version must be one more than the latest built')
FORMAT Null;

DROP TABLE IF EXISTS {db:Identifier}.site_ends;
DROP TABLE IF EXISTS {db:Identifier}.site_new;
DROP TABLE IF EXISTS {db:Identifier}.device_new;

-- RULE-1: an end is excluded when it is no station; RULE-2: the key is the callsign upper-cased, every
-- suffix kept, and the locator's first four characters.
CREATE TABLE {db:Identifier}.site_ends ENGINE = MergeTree ORDER BY (callsign, square) AS
SELECT source, role, ref, time, upper(callsign) AS callsign, upper(locator) AS locator,
       toFixedString(substring(upper(locator), 1, 4), 4) AS square, rx_id, served,
       multiIf(NOT in_silver, 'not_in_silver',
               role = 'rx' AND placeholder_receiver, 'placeholder_receiver',
               role = 'rx' AND receiver_multi_field, 'receiver_multi_field',
               role = 'rx' AND rx_grid_from_tx, 'rx_grid_from_tx',
               role = 'tx' AND upper(callsign) IN ('N0CALL', 'NOCALL', 'AB1CDE', 'SWL', 'TEST', 'AUTO', 'KIWISDR',
                   'SDRNXZ', 'SWLNXZ', 'NA00SDR', 'NA001SWL', 'NA001SDR', 'NA02SDR'), 'placeholder_transmitter',
               role = 'tx' AND tx_hashed, 'tx_hashed',
               role = 'tx' AND linked_to_hashed, 'linked_to_hashed', '') AS excluded
FROM (SELECT *, callsign AS served FROM {db:Identifier}.site_evidence);   -- served: the name as served, case kept

-- RULE-2 to -4: every key with evidence or in the previous version. A key the previous version holds
-- keeps its id; new keys take the next ids after the greatest ever issued (the previous version's
-- greatest, as no id is ever freed), in order of first_seen, callsign, square.
CREATE TABLE {db:Identifier}.site_new ENGINE = MergeTree ORDER BY (callsign, square) AS
WITH toUInt32(ifNull((SELECT max(site_id) FROM {db:Identifier}.site WHERE registry_version = {version:UInt32} - 1), 0)) AS max_id
SELECT callsign, square, ev.has_evidence AS has_evidence, ev.locators AS locators, ev.first_seen AS first_seen,
       ev.last_seen AS last_seen, ev.n_days AS n_days, ev.n_rows AS n_rows, ev.sources AS sources,
       ev.conflict AS conflict, ev.longest AS longest, p.site_id AS prev_id, p.site_id > 0 AS in_prev,
       if(in_prev, prev_id, toUInt32(max_id + row_number() OVER (PARTITION BY in_prev ORDER BY ev.first_seen, callsign, square))) AS site_id
FROM
(
    SELECT callsign, square, true AS has_evidence,
           arraySort(groupUniqArray(locator)) AS locators,
           arrayCount(x -> length(x) = 6, locators) > 1 AS conflict,
           arrayReduce('max', arrayMap(x -> (length(x), x), locators)).2 AS longest,
           min(time) AS first_seen, max(time) AS last_seen, uniqExact(toDate(time, 'UTC')) AS n_days, count() AS n_rows,
           arraySort(groupUniqArray(concat(toString(source), '_', toString(role)))) AS sources
    FROM {db:Identifier}.site_ends
    WHERE excluded = ''
    GROUP BY callsign, square
) AS ev
ALL FULL OUTER JOIN
(
    SELECT callsign, square, site_id FROM {db:Identifier}.site WHERE registry_version = {version:UInt32} - 1
) AS p USING (callsign, square)
SETTINGS join_use_nulls = 0;

INSERT INTO {db:Identifier}.site
SELECT {version:UInt32}, {built_at:DateTime}, site_id, callsign, square,
       if(has_evidence AND NOT conflict, longest, toString(square)),
       if(has_evidence, locators, []),
       -- RULE-3: the first that applies
       multiIf(NOT has_evidence, 'withdrawn', conflict, 'ambiguous', match(callsign, '/(P|M|MM|AM)$'), 'portable',
               n_days >= 7, 'verified', 'provisional'),
       if(has_evidence, first_seen, NULL), if(has_evidence, last_seen, NULL),
       if(has_evidence, n_days, 0), if(has_evidence, n_rows, 0), if(has_evidence, sources, [])
FROM {db:Identifier}.site_new;

-- station.device RULE-1: a WsprDaemon receiver end's rx_sign and rx_id as served, at its site; ids as
-- sites take theirs, from a sequence of their own.
CREATE TABLE {db:Identifier}.device_new ENGINE = MergeTree ORDER BY (rx_sign, rx_id, site_id) AS
WITH toUInt32(ifNull((SELECT max(device_id) FROM {db:Identifier}.device WHERE registry_version = {version:UInt32} - 1), 0)) AS max_id
SELECT rx_sign, rx_id, site_id, ev.has_evidence AS has_evidence, ev.first_seen AS first_seen, ev.last_seen AS last_seen,
       ev.n_days AS n_days, ev.n_rows AS n_rows, p.device_id AS prev_id, p.device_id > 0 AS in_prev,
       if(in_prev, prev_id, toUInt32(max_id + row_number() OVER (PARTITION BY in_prev ORDER BY ev.first_seen, rx_sign, rx_id, site_id))) AS device_id
FROM
(
    SELECT e.served AS rx_sign, e.rx_id AS rx_id, s.site_id AS site_id, true AS has_evidence,
           min(e.time) AS first_seen, max(e.time) AS last_seen, uniqExact(toDate(e.time, 'UTC')) AS n_days, count() AS n_rows
    FROM {db:Identifier}.site_ends AS e
    ALL INNER JOIN {db:Identifier}.site_new AS s ON s.callsign = e.callsign AND s.square = e.square
    WHERE e.excluded = '' AND e.source = 'wd' AND e.role = 'rx'
    GROUP BY rx_sign, rx_id, site_id
) AS ev
ALL FULL OUTER JOIN
(
    SELECT rx_sign, rx_id, site_id, device_id FROM {db:Identifier}.device WHERE registry_version = {version:UInt32} - 1
) AS p USING (rx_sign, rx_id, site_id)
SETTINGS join_use_nulls = 0;

INSERT INTO {db:Identifier}.device
SELECT {version:UInt32}, device_id, site_id, rx_sign, rx_id, if(has_evidence, 'active', 'withdrawn'),
       if(has_evidence, first_seen, NULL), if(has_evidence, last_seen, NULL), if(has_evidence, n_days, 0), if(has_evidence, n_rows, 0)
FROM {db:Identifier}.device_new;

INSERT INTO {db:Identifier}.site_end_code
SELECT {version:UInt32}, e.source, e.role, e.ref, e.time,
       if(e.excluded = '', s.site_id, NULL),
       if(e.excluded = '' AND e.source = 'wd' AND e.role = 'rx', d.device_id, NULL),
       e.excluded
FROM {db:Identifier}.site_ends AS e
ALL LEFT JOIN {db:Identifier}.site_new AS s ON s.callsign = e.callsign AND s.square = e.square
ALL LEFT JOIN {db:Identifier}.device_new AS d ON d.rx_sign = e.served AND d.rx_id = e.rx_id AND d.site_id = s.site_id
SETTINGS join_use_nulls = 0;

DROP TABLE {db:Identifier}.site_ends;
DROP TABLE {db:Identifier}.site_new;
DROP TABLE {db:Identifier}.device_new;
