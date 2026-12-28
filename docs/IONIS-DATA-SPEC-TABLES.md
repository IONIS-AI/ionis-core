# IONIS data spec: tables

**IONIS Data Spec 6.0.0.** Changes are listed in [docs/spec/CHANGELOG.md](spec/CHANGELOG.md).

Generated from `docs/spec/*.yaml` by `docs/spec/specgen.py`. Don't edit this page; edit the YAML.
The design behind it is in [IONIS-DATA-SPEC.md](IONIS-DATA-SPEC.md).

Bronze keeps what the source sent; curation (silver) rejects or corrects it; gold is what the model and the
public figures read. Defects are of two kinds: **ours** (damage the pipeline did, to be fixed) and **source**
(garbage that arrived, which bronze keeps and curation must handle). **Meta** tables record loads and checks;
they hold no observations.

| Table | Layer | Status |
|---|---|---|
| [`contest.bronze`](#contestbronze) | bronze | active |
| [`contest.log_metadata`](#contestlog_metadata) | bronze | active |
| [`contest.silver`](#contestsilver) | silver | planned |
| [`contest.signatures`](#contestsignatures) | gold | active |
| [`contest.ingest_log`](#contestingest_log) | meta | active |
| [`contest.parse_rejects`](#contestparse_rejects) | meta | active |
| [`contest.v_parse_rejects_by_reason`](#contestv_parse_rejects_by_reason) | meta | active |
| [`data_mgmt.gap_register`](#data_mgmtgap_register) | silver | planned |
| [`data_mgmt.source_daily`](#data_mgmtsource_daily) | meta | active |
| [`data_mgmt.source_daily_refresh`](#data_mgmtsource_daily_refresh) | meta | active |
| [`dxpedition.catalog`](#dxpeditioncatalog) | bronze | active |
| [`dxpedition.catalog_backup_20260926T154821Z`](#dxpeditioncatalog_backup_20260926T154821Z) | bronze | retired |
| [`pskr.bronze`](#pskrbronze) | bronze | active |
| [`pskr.capture_bronze`](#pskrcapture_bronze) | bronze | active |
| [`pskr.silver`](#pskrsilver) | silver | planned |
| [`pskr.signatures`](#pskrsignatures) | gold | active |
| [`pskr.capture_ingest_log`](#pskrcapture_ingest_log) | meta | active |
| [`pskr.ingest_log`](#pskringest_log) | meta | active |
| [`rbn.bronze`](#rbnbronze) | bronze | active |
| [`rbn.dxpedition_paths`](#rbndxpedition_paths) | silver | active |
| [`rbn.silver`](#rbnsilver) | silver | planned |
| [`rbn.dxpedition_signatures`](#rbndxpedition_signatures) | gold | active |
| [`rbn.signatures`](#rbnsignatures) | gold | active |
| [`rbn.ingest_log`](#rbningest_log) | meta | active |
| [`solar.dscovr`](#solardscovr) | bronze | active |
| [`solar.dscovr_f1m_bronze`](#solardscovr_f1m_bronze) | bronze | active |
| [`solar.dscovr_m1m_bronze`](#solardscovr_m1m_bronze) | bronze | active |
| [`solar.goes_xrs_1m_bronze`](#solargoes_xrs_1m_bronze) | bronze | active |
| [`solar.hp30_bronze`](#solarhp30_bronze) | bronze | active |
| [`solar.hp30_versions`](#solarhp30_versions) | bronze | active |
| [`solar.kp_bronze`](#solarkp_bronze) | bronze | active |
| [`solar.kp_noaa_versions`](#solarkp_noaa_versions) | bronze | active |
| [`solar.kp_versions`](#solarkp_versions) | bronze | active |
| [`solar.sfi_bronze`](#solarsfi_bronze) | bronze | active |
| [`solar.sfi_versions`](#solarsfi_versions) | bronze | active |
| [`solar.ssn_bronze`](#solarssn_bronze) | bronze | active |
| [`solar.ssn_versions`](#solarssn_versions) | bronze | active |
| [`solar.silver`](#solarsilver) | silver | planned |
| [`solar.silver_v1`](#solarsilver_v1) | silver | retired |
| [`solar.iri_lookup`](#solariri_lookup) | gold | active |
| [`solar.ingest_log`](#solaringest_log) | meta | active |
| [`station.device`](#stationdevice) | silver | planned |
| [`station.site`](#stationsite) | silver | planned |
| [`training.epochs`](#trainingepochs) | meta | retired |
| [`training.runs`](#trainingruns) | meta | retired |
| [`validation.dxpedition_contest_paths`](#validationdxpedition_contest_paths) | gold | active |
| [`validation.model_results`](#validationmodel_results) | gold | active |
| [`validation.quality_test_paths`](#validationquality_test_paths) | gold | active |
| [`validation.quality_test_voacap`](#validationquality_test_voacap) | gold | active |
| [`validation.step_i_paths`](#validationstep_i_paths) | gold | active |
| [`validation.step_i_voacap`](#validationstep_i_voacap) | gold | active |
| [`validation.mode_thresholds`](#validationmode_thresholds) | meta | active |
| [`validation.sfi_audit_runs`](#validationsfi_audit_runs) | meta | active |
| [`validation.tst900_results`](#validationtst900_results) | meta | active |
| [`wspr.bronze`](#wsprbronze) | bronze | active |
| [`wspr.bronze_uniform`](#wsprbronze_uniform) | bronze | active |
| [`wspr.wsprdaemon_noise`](#wsprwsprdaemon_noise) | bronze | active |
| [`wspr.wsprdaemon_raw`](#wsprwsprdaemon_raw) | bronze | active |
| [`wspr.balloon_callsigns_v2`](#wsprballoon_callsigns_v2) | silver | active |
| [`wspr.balloon_list`](#wsprballoon_list) | silver | planned |
| [`wspr.callsign_grid`](#wsprcallsign_grid) | silver | active |
| [`wspr.callsign_square`](#wsprcallsign_square) | silver | planned |
| [`wspr.opportunity`](#wspropportunity) | silver | planned |
| [`wspr.path_geometry`](#wsprpath_geometry) | silver | planned |
| [`wspr.receiver_health`](#wsprreceiver_health) | silver | planned |
| [`wspr.silver`](#wsprsilver) | silver | planned |
| [`wspr.transmission_evidence`](#wsprtransmission_evidence) | silver | planned |
| [`wspr.wsprdaemon_link`](#wsprwsprdaemon_link) | silver | planned |
| [`wspr.wsprdaemon_noise_silver`](#wsprwsprdaemon_noise_silver) | silver | planned |
| [`wspr.wsprdaemon_silver`](#wsprwsprdaemon_silver) | silver | planned |
| [`wspr.gold_continuous`](#wsprgold_continuous) | gold | retired |
| [`wspr.gold_stratified`](#wsprgold_stratified) | gold | retired |
| [`wspr.gold_v6`](#wsprgold_v6) | gold | retired |
| [`wspr.live_conditions`](#wsprlive_conditions) | gold | active |
| [`wspr.signatures_v1`](#wsprsignatures_v1) | gold | retired |
| [`wspr.signatures_v2_terrestrial`](#wsprsignatures_v2_terrestrial) | gold | active |
| [`wspr.ingest_log`](#wspringest_log) | meta | active |
| [`wspr.v_data_integrity`](#wsprv_data_integrity) | meta | active |
| [`wspr.v_schema_contract`](#wsprv_schema_contract) | meta | active |
| [`wspr.wsprdaemon_ingest_log`](#wsprwsprdaemon_ingest_log) | meta | active |

## `contest.bronze`

**Layer:** bronze · **Status:** active · **Changed in:** 3.0.0

Every QSO line of every Cabrillo log in the contest archive: 824,860 public logs from 18 major HF contests, 2005 to 2026, with each line's file, line number and raw text beside the parsed fields. About 388 million rows. Each row is a two-way contact both stations logged: proof that a path was open, with no measured signal strength.

### Derived from

- **contest sponsors' public log archives:** one Cabrillo file per submitted log, by contest and year. Kept: every file unaltered, in the archive's current copy.

**Reproducible:** yes, from the archive; every QSO line of every log is held with the right line number and text (audit, 2026-12-10)

### Writer

ionis-apps contest-ingest, run when the archive is reloaded

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `contest-ingest` | IONIS-AI/ionis-apps | the Cabrillo archive | no |

### Consumers

| Consumer | Use |
|---|---|
| ham-stats.com | contest QSO counts and activity figures |
| contest signature build | its input (contest.signatures) |
| contest.silver | its input |
| service-intelligence and the daily health check | monitoring |

### Storage

MergeTree, partitioned by `declared_year`, ordered by `(source, file_path, line_no)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `timestamp` | Nullable(DateTime) | UTC | QSO time as logged | in the contest's year | NULL: unreadable or out of range, with the reason in patches |  |
| `frequency` | Nullable(UInt32) | kHz | frequency as logged, whole kHz; a fraction is dropped and tagged frequency-fraction-dropped (raw_line keeps it); a band designator (e.g. 2.3G) maps to the band's lower edge | 1800 to 30000 for HF | NULL: the line couldn't be read, or the value doesn't fit (negative, over 2^32): parse-failed |  |
| `band` | Nullable(Int32) |  | IONIS band code from frequency | a contest band: 160, 80, 40, 20, 15 or 10 m |  |  |
| `mode` | LowCardinality(String) |  | Cabrillo mode | CW, PH, RY, DG or FM | unreadable |  |
| `call_1` | String |  | the logging station | a callsign |  |  |
| `call_2` | String |  | the station worked | a callsign |  |  |
| `rst_sent` | String |  | report sent | as logged |  |  |
| `exch_sent` | String |  | exchange sent | as logged |  |  |
| `rst_rcvd` | String |  | report received | as logged |  |  |
| `exch_rcvd` | String |  | exchange received | as logged |  |  |
| `contest` | LowCardinality(String) |  | canonical contest label, from the archive's directory (CQ-WW-CW...) | one of 18 |  |  |
| `source` | LowCardinality(String) |  | the archive directory, e.g. cq-ww/2005cw | the file's directory |  |  |
| `file_path` | String |  | the log file in the archive | contest/year/file.log |  |  |
| `line_no` | UInt32 |  | the line in the file | positive |  |  |
| `declared_year` | UInt16 |  | the year the directory names | 2005 to now | 0: the directory names none |  |
| `raw_line` | String |  | the line as the file holds it, without a CRLF terminator | a QSO line |  |  |
| `patches` | Array(LowCardinality(String)) |  | every change made to read the line, and facts found | changes: glued-qso-tag, glued-mode, band-designator, call-upcased, mode-upcased, nbsp-replaced, call-from-header, their-call-positional, time-z-dropped, time-seconds-dropped, time-digits-cut, time-zero-padded, date-us-format, frequency-fraction-dropped; facts: off-declared-year, timestamp-unrepresentable, parse-failed | no change named: the typed columns are as written, except that whitespace between fields is not kept (an exchange of several fields is rejoined with single spaces); raw_line is the line verbatim |  |
| `parse_error` | String |  | why the line couldn't be read | empty on a read line |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | the parser changes values without tagging them | 225,169 | An empty patches didn't mean the line was read as-is: calls and modes upper-cased, calls with bytes that aren't valid text replaced by U+FFFD (173 rows, the SOURCE-5 callsigns), times zero-padded or cut, US-style dates converted, a trailing Z dropped, and five-digit times cut to four (18105 to 1810), which is a guess that changes meaning. | Every change is tagged (2.1.0): call-upcased, mode-upcased, nbsp-replaced, call-from-header, their-call-positional, time-z-dropped, time-seconds-dropped, time-digits-cut (the guess), time-zero-padded, date-us-format, frequency-fraction-dropped. Upper-casing touches ASCII letters only, so other bytes are kept as sent. Silver: no rule (fixed-in-bronze): every change is tagged in patches, which contest.silver carries (its RULE-1) |
| OURS-2 | two files skipped without a record |  | an empty log (ww-digi/2019/w6rig.log) and one with no QSO line (cq-ww/2005ph/pu2mxu.log) | every file is recorded in the load log, these as 0 read and 0 loaded (2.1.0) Silver: no rule (fixed-in-bronze): the load log records both files; they hold no QSO line |
| OURS-3 | ham-stats.com publishes its contest totals from this bronze table |  | published figures come only from gold tables, without station identifiers (the spec's privacy rule) | the totals come from a gold table (#67), counting each contact once Silver: no rule (gold-only): published figures are gold's |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | logger clocks outside the contest's year | timestamp | 538,004 | tagged off-declared-year; rejected unless inside the contest window (contest.silver RULE-2) |
| SOURCE-2 | off-band or WARC frequencies | band, frequency | 3,683 | reject from silver |
| SOURCE-3 | non-Cabrillo modes (PK | mode | 1,044 | SSB read as PH, any other rejected (contest.silver RULE-4) |
| SOURCE-4 | lines that can't be read kept with the reason (see contest.parse_rejects) |  | 785 | reject from silver |
| SOURCE-5 | callsigns holding bytes that aren't valid text | call_2 | 171 | reject from silver |
| SOURCE-6 | QSO lines identical to another (excess over distinct lines on source, timestamp, frequency, mode, both calls, both reports and both exchanges, read lines only, 2026-12-22) 57,295 of them are in another file of the same source (one log's content in two files, such as R4HQ's 3,272 in IARU-HF 2025), the rest the same line twice in one log. A repeat contact at a different time is not one of these: hams work a station again on purpose, and that is data |  | 201,806 | counted once in silver (contest.silver RULE-6) |
| SOURCE-7 | a contact both stations logged is two rows (cq-ww/2020cw, 2026-12-22: 87.5% of its 5,375,760 read lines have a reversed line in another log within 3 minutes) Each submitted log holds its own side of a contact, so a count of rows counts a contact once when one station submitted a log and twice when both did |  |  | paired in silver (contest.silver RULE-7), so a reader counts each contact once |

### Freshness

- **Expected lag:** none; the archive is reloaded by hand when sponsors publish a year
- **Check:** files loaded equal files in the archive

### Reconciliation

- Against **the Cabrillo archive:** every QSO line of every log is held with the right line number and text
- Against **contest.ingest_log:** rows per file equal the logged count; every file in the archive has a row, one without QSO lines as 0

### Published

Not published under the spec's rule. Today ham-stats.com counts this table for its contest totals (OURS-3).

## `contest.log_metadata`

**Layer:** bronze · **Status:** active · **Changed in:** 3.0.0

The header of every Cabrillo log: contest, year, logging program, operator categories, location, claimed score and QSO count, one row per log; a file holding several logs gives one row each. The logging station's callsign, club and name are never stored, by design, so a row can't be traced to its log. Category, contest and location values are upper-cased (ASCII letters only), as readers group on them.

### Derived from

- **the contest log archive:** each log's header lines. Kept: the archive itself.

**Reproducible:** yes, from the archive

### Writer

contest-ingest, reading headers in the same pass as the QSO lines (one writer)

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `contest-ingest` | IONIS-AI/ionis-apps | the Cabrillo archive | no |

### Consumers

| Consumer | Use |
|---|---|
| ham-stats.com | logging-program and category figures |

### Storage

MergeTree, partitioned by `none`, ordered by `(contest, year, logger, mode)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `contest` | LowCardinality(String) |  | the CONTEST header upper-cased ('CQ-WW-SSB 2005'), not the canonical label bronze uses | free text | the log has no CONTEST header (SOURCE-1) |  |
| `year` | UInt16 |  | year of the log | 2005 to now |  |  |
| `mode` | LowCardinality(String) |  | CATEGORY-MODE upper-cased, or when absent the archive directory's (CW, SSB, RTTY, DIGI) | free text |  |  |
| `created_by_raw` | String |  | the CREATED-BY header as written | free text |  |  |
| `logger` | LowCardinality(String) |  | the logging program, normalised | present |  |  |
| `category_operator` | LowCardinality(String) |  | CATEGORY-OPERATOR upper-cased | free text |  |  |
| `category_assisted` | LowCardinality(String) |  | CATEGORY-ASSISTED upper-cased | free text |  |  |
| `category_power` | LowCardinality(String) |  | CATEGORY-POWER upper-cased | free text |  |  |
| `category_band` | LowCardinality(String) |  | CATEGORY-BAND upper-cased | free text |  |  |
| `category_transmitter` | LowCardinality(String) |  | CATEGORY-TRANSMITTER upper-cased | free text |  |  |
| `category_station` | LowCardinality(String) |  | CATEGORY-STATION upper-cased | free text |  |  |
| `category_overlay` | LowCardinality(String) |  | CATEGORY-OVERLAY upper-cased | free text |  |  |
| `location` | LowCardinality(String) |  | the LOCATION header upper-cased | free text |  |  |
| `claimed_score` | Nullable(Int64) |  | the CLAIMED-SCORE header, signed, thousands separators removed | as claimed; a few logs claim a negative score | NULL: absent or unreadable |  |
| `qso_count` | UInt32 |  | the log's QSO: lines, unreadable ones included | at most 30000 |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | a negative claimed score wraps (-1 to 4294967295) | 3 |  | Nullable(Int64), kept as claimed (2.1.0) Silver: no rule (fixed-in-bronze): the 3 negative scores are held negative (checked 2026-12-22) |
| OURS-2 | logs missing, and QSO counts short |  | The script stopped at a file's first END-OF-LOG, so only the first log of a file holding several was counted, and the 889 files of 2020 whose END-OF-LOG comes before the QSOs counted 0; it also dropped logs without a CALLSIGN header. 824,859 rows and 386,855,581 QSOs against the archive's 824,977 logs and 387,893,061 QSO lines. | contest-ingest writes one row per log in the same pass as bronze (2.1.0); sum(qso_count) equals bronze's rows Silver: no rule (fixed-in-bronze): sum(qso_count) equals bronze's 397,626,230 rows (checked 2026-12-22) |
| OURS-3 | a one-off script outside the loader |  | written once by hand; a reload doesn't refresh it | contest-ingest writes it (2.1.0) Silver: no rule (fixed-in-bronze): contest-ingest writes it with bronze |
| OURS-4 | no column comments |  |  | add them Silver: no rule (fixed-in-bronze): every column of the live table has a comment (checked 2026-12-22) |
| OURS-5 | ham-stats.com publishes logging-program and category figures from this bronze table |  | published figures come only from gold tables, without station identifiers (the spec's privacy rule) | a gold aggregate with at least 3 logs per figure (#67) Silver: no rule (gold-only): published figures are gold's |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | logs with no CONTEST header | contest | 5 | take the contest from the archive directory Silver: no rule (no-silver-consequence): contest.silver takes the contest from the archive directory, as bronze does |

### Freshness

- **Expected lag:** as contest.bronze
- **Check:** sum(qso_count) equals contest.bronze's rows

### Reconciliation

- Against **contest.bronze:** sum(qso_count) equals the table's rows: every QSO line belongs to a log

### Published

Not published under the spec's rule. Today ham-stats.com publishes logging-program and category counts from it (OURS-5).

## `contest.silver`

**Layer:** silver · **Status:** planned · **Changed in:** 6.0.0

Every contest QSO line that's a real contact, one row per line, cleaned and flagged but never aggregated, with its file and line in bronze. A contest QSO proves a path was open at that time on that band and says nothing about signal strength: there is no SNR here. The two logs of one contact are linked (qso_pair_id), so a reader counts contacts once. Not built yet: the installed contest.silver is the old 12-column table, empty since 2026-09-22 (OURS-1), which this spec replaces when its build and DDL ship together.

### Planned (not built yet)

The fix package builds to this:

- one row per QSO line; aggregation happens only in gold
- rejects in rule order: a row two rules reject belongs to the first; bronze rows = silver rows + rejected rows, per rule
- station identity kept on every row, for internal use only; never published, plain or hashed

### Derived from

- Tables: `contest.bronze`, `wspr.callsign_square`

**Reproducible:** yes; rebuilt from bronze and the callsign_square build it names

### Writer

one curation program, built to these rules, after every contest reload

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `populate_contest_silver.sh` | IONIS-AI/ionis-core | contest.bronze | no |

### Consumers

| Consumer | Use |
|---|---|
| contest signature build | its input (contest.signatures) |
| IONIS model training (V28) | paths open, by band and time, with the squares where known |

### Storage

MergeTree, partitioned by `toYear(timestamp)`, ordered by `(timestamp, band, call_1, call_2)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `file_path` | String |  | the log file, as in contest.bronze | contest/year/file.log |  |  |
| `line_no` | UInt32 |  | the line in the file; with file_path, the row's bronze row | positive |  |  |
| `source` | LowCardinality(String) |  | the archive directory, one contest in one year (cq-ww/2020cw) | present |  |  |
| `contest` | LowCardinality(String) |  | canonical label | one of 18 |  |  |
| `timestamp` | DateTime | UTC | QSO time as logged | inside the contest's window (RULE-2) |  |  |
| `frequency` | UInt32 | kHz | frequency as logged | 1800 to 30000 |  |  |
| `band` | Int32 |  | IONIS band code | 102, 103, 105, 107, 109, 111 (the contest bands) |  |  |
| `mode` | LowCardinality(String) |  | Cabrillo mode (RULE-4) | CW, PH, RY, DG or FM |  |  |
| `call_1` | String |  | the logging station | a callsign |  |  |
| `call_2` | String |  | the station worked | a callsign |  |  |
| `rst_sent` | String |  | report sent | as logged |  |  |
| `exch_sent` | String |  | exchange sent | as logged |  |  |
| `rst_rcvd` | String |  | report received | as logged |  |  |
| `exch_rcvd` | String |  | exchange received | as logged |  |  |
| `patches` | Array(LowCardinality(String)) |  | bronze's tags, carried: every change the parser made and the facts it found | as contest.bronze | the line was read as written |  |
| `qso_pair_id` | Nullable(UInt64) |  | the same value on the two logs' rows of one contact (RULE-7) | a hash of the two rows' file_path and line_no | no matching line in the other station's log |  |
| `is_confirmed` | Bool |  | the other station's log holds the same contact (RULE-7) | true or false |  |  |
| `call_1_grid` | Nullable(FixedString(4)) |  | call_1's square (RULE-8) | Maidenhead square | not known |  |
| `call_1_grid_source` | Nullable(Enum8('exchange' = 1, 'wspr' = 2)) |  | where call_1_grid comes from (RULE-8) | one of the two | call_1_grid is NULL |  |
| `call_1_grid_share` | Nullable(Float32) |  | wspr.callsign_square top_share for call_1_grid (RULE-8) | above 0 to 1 | call_1_grid is NULL or from the exchange |  |
| `call_2_grid` | Nullable(FixedString(4)) |  | call_2's square (RULE-8) | Maidenhead square | not known |  |
| `call_2_grid_source` | Nullable(Enum8('exchange' = 1, 'wspr' = 2)) |  | where call_2_grid comes from (RULE-8) | one of the two | call_2_grid is NULL |  |
| `call_2_grid_share` | Nullable(Float32) |  | wspr.callsign_square top_share for call_2_grid (RULE-8) | above 0 to 1 | call_2_grid is NULL or from the exchange |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | empty since 2026-09-22 |  | the installed table: the reload emptied it and the rebuild never ran | replaced by this spec's build |
| OURS-2 | removes exact duplicates only, and loses the trace to bronze |  | the installed table: no file or line number, so a silver row can't be traced; no rejection of the source classes | file_path and line_no on every row (RULE-1); the source classes rejected (RULE-1 to RULE-6); contacts counted once by pair (RULE-7) |

### Silver rules

| Id | Rule | Covers | Output | Test | Credit | Status |
|---|---|---|---|---|---|---|
| RULE-1 | **unreadable lines rejected; every row traced to bronze.** A line bronze couldn't read (parse_error set) or that has no timestamp or frequency is rejected and counted: 860 rows. Every kept row carries its bronze file_path and line_no, so it traces to the line in the archive, and bronze's patches, so a value the parser changed stays visible | contest.bronze SOURCE-4 | reject | fixtures: a line with a parse_error is rejected; a line with a NULL timestamp and no parse_error is rejected; a read line is kept with its file_path, line_no and patches |  | settled |
| RULE-2 | **the contest weekend.** A contest's window is the 72 hours from 00:00 UTC of the day before its busiest day, per source (one contest in one year): it holds every contest's 24 to 48 hours whichever day of the weekend is busiest; where two days tie, the earlier is the busiest. A QSO outside it is a logger clock, not a contact in the contest, and is rejected: 558,076 rows, 538,004 of them tagged off-declared-year (SOURCE-1). The tag is carried in patches; no off-year row falls inside a window, so none is kept, and no date is corrected. The busiest day is counted on lines RULE-1 keeps | contest.bronze SOURCE-1 | reject | fixtures: with the busiest day 2020-11-28, a QSO at 11-27 00:00 and one at 11-29 23:59 are kept; one at 11-30 00:00 is rejected; one dated 2019-11-28 is rejected |  | settled |
| RULE-3 | **contest bands only.** A QSO whose band isn't one of the six contest bands (160, 80, 40, 20, 15 and 10 m: codes 102, 103, 105, 107, 109, 111) is rejected: a WARC band, VHF, or a frequency in no band. 3,669 rows | contest.bronze SOURCE-2 | reject | fixtures: 14025 kHz is kept; 10120 kHz (30 m) is rejected; 50100 kHz is rejected |  | settled |
| RULE-4 | **Cabrillo modes; SSB read as PH.** mode is kept where it is a Cabrillo mode (CW, PH, RY, DG, FM). SSB is phone, and is PH; every other mode (PK, LS, 100, US, FO and the rest, 845 rows) has no clear meaning and is rejected. A mode that disagrees with its contest (a PH QSO in a CW contest) is kept as logged | contest.bronze SOURCE-3 | reject | fixtures: CW is kept; SSB is kept as PH; PK is rejected |  | settled |
| RULE-5 | **callsigns.** A QSO is rejected when call_1 or call_2 isn't a callsign: a character outside A-Z, 0-9 and '/' (including the replacement character of SOURCE-5), fewer than 3 characters, or no digit, as rbn.silver RULE-2 tests. 16,601 rows | contest.bronze SOURCE-5 | reject | fixtures: K1ABC and DL1ABC/P are kept; a call holding the replacement character is rejected; a call 'QRZ' is rejected |  | settled |
| RULE-6 | **a QSO line identical to another counted once.** Rows of one source identical on timestamp, frequency, mode as logged (before RULE-4 reads SSB as PH), both calls, both reports and both exchanges are one QSO line: the lowest file_path and line_no is kept, the others rejected, reason 'duplicate' (201,806 rows; 57,295 of them one log's content in two files). A repeat contact at a different time differs in timestamp and is kept: a station worked again is data | contest.bronze SOURCE-6 | reject | fixtures: two identical lines in two files keep the lower file_path; the same contact 5 minutes later is kept; the same line logged SSB and PH is two lines |  | settled |
| RULE-7 | **the two logs of one contact paired.** Two kept rows can be one contact when they are in the same source, on the same band and mode, with the calls reversed (one's call_1 is the other's call_2) and times within 3 minutes. Within each such group the rows are taken in time order (then file_path, line_no), and an unpaired row pairs with the earliest unpaired row of the other station within 3 minutes of it, so repeat contacts pair one to one and as many pair as can. Both rows of a pair get the same qso_pair_id and is_confirmed; a row without a pair keeps NULL and false and stays in silver. A pair is what lets a reader count each contact once (contest.bronze SOURCE-7). Measured on cq-ww/2020cw: 87.5% of rows have a reversed row within 3 minutes, 86.8% within 1 and 87.7% within 10, so 3 minutes takes the logging-clock spread and little more | contest.bronze SOURCE-7 | flag | fixtures: K1ABC's 12:00 and DL1ABC's 12:02 lines, calls reversed, are one pair; the same at 12:04 are not; K1ABC at 12:00 and 12:03 with DL1ABC at 12:02 and 12:05 make two pairs; of two candidates the earlier pairs and the other stays unconfirmed; a different band does not pair |  | settled |
| RULE-8 | **squares from the digi exchange or WSPR; none invented.** In WW-DIGI and ARRL-DIGI the exchange is the station's 4-character square, which bronze holds where the line puts it: rst_sent if it is a square, else exch_sent, gives call_1's; rst_rcvd, else exch_rcvd, gives call_2's (98% are in the rst fields), upper-cased, source 'exchange'. Otherwise a station's square is wspr.callsign_square's grid_4 for the same callsign, source 'wspr', with its top_share, by which a reader judges a station that moved; else NULL. Never a log header's, a DXCC entity's or a square wspr.callsign_grid took from these same logs (its OURS-1). Where both squares are present, the path's geometry is wspr.path_geometry's, by the two squares (this table's pairs are added to it when it is built), never a column here (README.md, "Silver stores observations") | wspr.callsign_grid OURS-1 | column | fixtures: an ARRL-DIGI line 'IO91 ... FM19' gives IO91 and FM19 from the exchange; a digi line with the grid in exch_rcvd gives it; a CW line takes K1ABC's WSPR square; a station WSPR never measured has NULL |  | settled |

### Freshness

- **Expected lag:** none; rebuilt after each reload
- **Check:** silver rows plus rejected rows equal bronze rows

### Reconciliation

- Against **contest.bronze:** silver rows plus rejected rows, per rule, equal bronze rows; every silver row's file_path and line_no is one bronze row

### Published

Not published; contest figures come from gold, as aggregates.

## `contest.signatures`

**Layer:** gold · **Status:** active · **Changed in:** 1.1.0

Contest path signatures: every station square, worked square, HF band, UTC hour and month with at least 3 SSB or RTTY contest QSOs from 2005 to 2025. A contest QSO proves the path was open but carries no measured SNR, so median_snr is an anchor, not a measurement: +10 dB for SSB, 0 for RTTY. The V22 model's contest input; published as the contest signatures dataset (v1.0). The table is empty: the published v1.0 file (5,737,139 rows) is the only surviving copy.

**Open:** The table was emptied during the contest reload (2026-09-22/23) and its build script can't run (it asks solar.silver for columns it doesn't have). v2 rebuilds it to the planned shape; v1.0 is kept as published.

### Planned (not built yet)

The fix package builds to this:

- built from contest.silver, never from bronze
- no invented SNR: the anchor is dropped, and the signature carries QSO counts and an 'open' indicator instead; a model that wants an anchor applies it at training time and states it in the run config
- CW included as its own mode (186.6 million of 388 million QSOs, the largest share); its omission from v1.0 is history, not repeated
- counts are unique contacts: one per qso_pair_id, direction kept, so a QSO both stations logged can't inflate a path
- per signature: distinct stations each side, the top station's share, a coverage count, confirmed and unconfirmed counts
- no station identifier of any kind in anything published, plain or hashed (the GDPR statement: a pseudonym is still personal data). Station ids stay in silver and internal, unpublished training extracts
- at least 3 distinct transmitting stations per published cell; cells below that are dropped or merged, and counted
- positions from the station's own log header or a measured WSPR or RBN position, with grid_source; never from wspr.callsign_grid's contest-log rows
- avg_sfi and avg_kp NULL, not 0, when no solar row matches; built on solar.silver

### Derived from

- Tables: `contest.bronze`, `wspr.callsign_grid`, `solar.bronze (retired)`

**Reproducible:** no; the table is empty, its solar input is retired and the build script is broken

### Writer

ionis-core scripts/populate_contest_signatures.sh, run by hand

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `populate_contest_signatures.sh` | IONIS-AI/ionis-core | contest.bronze, wspr.callsign_grid, solar | no |

### Consumers

| Consumer | Use |
|---|---|
| IONIS model training | the contest input of V22 (from the table before it was emptied) |
| contest signatures dataset | published as contest-signatures (v1.0) |
| ham-stats.com | signature counts by band (now 0) |

### Storage

MergeTree, partitioned by `none`, ordered by `(band, hour, tx_grid_4, rx_grid_4)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `tx_grid_4` | FixedString(4) |  | the logging station's square, from wspr.callsign_grid | field A-R, square 0-9 |  |  |
| `rx_grid_4` | FixedString(4) |  | the worked station's square, from wspr.callsign_grid | field A-R, square 0-9 |  |  |
| `band` | Int32 |  | IONIS band code | 102, 103, 105, 107, 109, 111 |  |  |
| `hour` | UInt8 | UTC | hour of day | 0-23 |  |  |
| `month` | UInt8 |  | month | 1-12 |  |  |
| `median_snr` | Float32 | dB | an anchor, not a measurement: +10 for SSB, 0 for RTTY | 10 or 0 |  |  |
| `spot_count` | UInt32 |  | QSOs in the bucket | 3 or more |  |  |
| `snr_std` | Float32 | dB | always 0 (anchored values) | 0 |  |  |
| `reliability` | Float32 |  | always 1: a logged QSO is a proven path | 1 |  |  |
| `avg_sfi` | Float32 | solar flux units | mean flux from the former solar.bronze | 50 to 400 | 0: the join missed |  |
| `avg_kp` | Float32 |  | mean Kp | 0 to 9 |  |  |
| `avg_distance` | UInt32 | km | distance between the square centres | 1 to 20038 |  |  |
| `avg_azimuth` | UInt16 | degrees | bearing between the square centres | 0 to 359 |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | emptied and not rebuilt |  | TRUNCATE at 2026-09-22 23:59 UTC and twice more on 09-23 during the contest reload; the build had broken about two hours earlier. Only the published v1.0 file survives | rebuild to the planned shape; keep v1.0 as published |
| OURS-2 | median_snr is invented |  | +10 for SSB and 0 for RTTY are anchors; a model reading them as measured SNR learns the anchor | drop the anchor (planned) |
| OURS-3 | CW left out |  | the build takes PH and RY only; CW is about half the contest QSOs | include CW, split by mode |
| OURS-4 | positions from wspr.callsign_grid |  | whose contest-log rows were written from these same logs (wspr.callsign_grid OURS-1) | the station's own log header or a measured WSPR/RBN position, with grid_source |
| OURS-5 | the build script can't run |  | it asks solar.silver for date and observed_flux | rewrite against solar.silver |

### Freshness

- **Expected lag:** none; rebuilt for each release
- **Check:** the table holds rows

### Reconciliation

- Against **contest.silver:** spot_count summed per band equals the silver QSOs that pass the build's filters

### Published

| Figure | Where | Conforms to | Meaning | Query |
|---|---|---|---|---|
| contest-signatures (v1.0) | Hugging Face, SourceForge | none: v1.0 predates the spec | the table as built before it was emptied, 5,737,139 rows, anchored SNR | `the published file; the table no longer holds it` |

**Privacy of contest-signatures (v1.0):** anonymised in part: no station identifier. The 3-station rule applies from v2; v1.0 cells need 3 spots, not stations

## `contest.ingest_log`

**Layer:** meta · **Status:** active · **Changed in:** 3.0.0

The load log for contest.bronze, one row per Cabrillo log loaded.

### Derived from


**Reproducible:** no; it records loads as they happen

### Writer

contest-ingest

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `contest-ingest` | IONIS-AI/ionis-apps | the Cabrillo archive | no |

### Consumers

| Consumer | Use |
|---|---|
| contest-ingest | skips logs already loaded, and refuses a log whose rows are in bronze without a row here |
| service-intelligence | monitoring |

### Storage

ReplacingMergeTree, partitioned by `none`, ordered by `(file_path)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `file_path` | String |  | the log file in the archive | contest/year/file.log |  |  |
| `file_size` | UInt64 | bytes | its size when loaded | 0 or more; 0 for an empty file (ww-digi/2019/w6rig.log) |  |  |
| `rows_read` | Nullable(UInt64) |  | rows read from the file: row_count + the sum of rejects | at least row_count | NULL: not measured (a loader that does not record reconciliation yet, or a load before spec 1.2.0) |  |
| `row_count` | UInt64 |  | QSO lines loaded; every line is a row, unreadable ones as parse-failed | 0 or more; 0 for a file with no QSO line |  |  |
| `rejects` | Map(String, UInt64) |  | rows not loaded, by reason (e.g. 'frequency negative') | reason to a positive count | empty: nothing rejected |  |
| `skipped_rows` | UInt64 |  | QSO lines the parser couldn't read, loaded as parse-failed rows (so counted in row_count, not in rejects) | at most row_count |  |  |
| `loaded_at` | DateTime | UTC | when it was loaded | not in the future |  |  |
| `elapsed_ms` | UInt32 | ms | how long the load took | under 10 minutes |  |  |
| `hostname` | LowCardinality(String) |  | the loading machine | present |  |  |

### Freshness

- **Expected lag:** as contest.bronze
- **Check:** none

### Reconciliation

- Against **the file itself:** rows_read = row_count + the sum of rejects, for every file with rows_read; the loader refuses to record a file whose numbers do not add up
- Against **contest.bronze:** row counts sum to the table's rows

### Published

Not published.

## `contest.parse_rejects`

**Layer:** meta · **Status:** active · **Changed in:** 1.0.0

The QSO lines the parser couldn't read, with the reason: a view over contest.bronze. 785 lines.

### Derived from

- Tables: `contest.bronze`

**Reproducible:** yes; it's a view

### Writer

ionis-core src/47-contest_parse_rejects.sql

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `47-contest_parse_rejects.sql` | IONIS-AI/ionis-core | contest.bronze | no |

### Consumers

| Consumer | Use |
|---|---|
| parser maintenance | what the parser can't read yet |

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `file_path` | String |  | the log file | present |  |  |
| `line_no` | UInt32 |  | line in the file | positive |  |  |
| `reason` | String |  | the reason category | present |  |  |
| `detail` | String |  | the parser's full error | present |  |  |
| `raw_line` | String |  | the line | a QSO line |  |  |
| `contest` | LowCardinality(String) |  | canonical label | present |  |  |
| `source` | LowCardinality(String) |  | archive directory | present |  |  |
| `declared_year` | UInt16 |  | year the directory names | 2005 to now |  |  |

### Freshness

- **Expected lag:** none; computed when read
- **Check:** none

### Reconciliation

- Against **contest.bronze:** every bronze row with a parse_error, and no other

### Published

Not published.

## `contest.v_parse_rejects_by_reason`

**Layer:** meta · **Status:** active · **Changed in:** 1.0.0

contest.parse_rejects counted by reason and contest, with an example of each. A view.

### Derived from

- Tables: `contest.parse_rejects`

**Reproducible:** yes; it's a view

### Writer

ionis-core src/47-contest_parse_rejects.sql

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `47-contest_parse_rejects.sql` | IONIS-AI/ionis-core | contest.parse_rejects | no |

### Consumers

| Consumer | Use |
|---|---|
| parser maintenance | which failures to fix first |

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `reason` | String |  | the reason category | present |  |  |
| `contest` | LowCardinality(String) |  | canonical label | present |  |  |
| `lines` | UInt64 |  | lines with this reason | positive |  |  |
| `files` | UInt64 |  | files with this reason | 1 to lines |  |  |
| `sample_line` | String |  | an example line | present |  |  |
| `sample_detail` | String |  | an example error | present |  |  |

### Freshness

- **Expected lag:** none; computed when read
- **Check:** none

### Reconciliation

- Against **contest.parse_rejects:** lines summed equal its rows

### Published

Not published.

## `data_mgmt.gap_register`

**Layer:** silver · **Status:** planned · **Changed in:** 6.0.0

When each feed was observed, and when it wasn't: one row per interval [start, end) per feed and substream, each observed, gap or partial, with the reason and the evidence. A gap is no observation, never a quiet band or a closed path: the opportunity table makes no "not decoded" trial in one, and training and the scorecard leave it out. Built from bronze and the load logs, before anything that reads it. Not built yet.

### Planned (not built yet)

The fix package builds to this:

- for every feed and substream, the intervals tile its own lifetime, from its first day to its end or the build's cutoff, contiguous, never overlapping, exactly one state at any moment. Lifetimes, [first, end): wspr from its first hour (2008-03-11 22:00); wsprdaemon_spots and wsprdaemon_noise from their first files (2020-03-29, 2020-06-01); rbn from 2009-02-21; pskr_legacy [2026-02-10, 2026-09-26 15:24:48), to its last spot; pskr_capture from its first message (2026-09-26 14:11) to the second after its last receipt (RULE-5), so the two overlap, each feed standing alone; dscovr from solar.dscovr's first minute to the minute after its newest (RULE-7), and 'f1m' and 'm1m' from their first NCEI file to 2026-06-30, where the archive ends. A feed loaded by file ends at the cutoff or the end of the latest of the last day its load log records loaded, the last day holding its rows and the last day whose file was fetched and kept (a load that failed, with or without rows, is a partial day, RULE-3 and RULE-4), whichever is earlier, so a file not yet fetched is no gap: wspr (wspr.ingest_log), wsprdaemon_spots and wsprdaemon_noise (wspr.wsprdaemon_ingest_log), rbn (rbn.ingest_log). 'f1m' and 'm1m' end at the end of the last day NCEI's listing, bronze or the load log holds (2026-06-29), so a listed day that failed to load, or a loaded day the listing lacks, is partial, never outside the lifetime. Outside its lifetime a feed has no interval, which is not a gap
- where rules meet, one state wins: a recorded outage (RULE-8) over everything inside its window; then partial over gap (a day that isn't reconciled or settled is partial as a whole, since an empty hour in it may be a short load, not silence); then gap over observed. Between two partial reasons for one day, 'recorded short' (a day wspr.bronze's spec records short) wins over 'not settled'; for the capture, 'not reconciled' wins over 'unparsed lines', which wins over 'buffer dropped'
- a gap or partial interval in one feed never makes or removes another feed's trials: each reader reads its own feed's intervals (M3). A trial built from WsprDaemon needs both of its feeds covered: wsprdaemon_spots and wsprdaemon_noise each observed, or partial, which makes the trial unknown (wspr.opportunity RULE-1 and RULE-2)
- one receiver going idle is not an entry: that is the absence of its noise rows (wspr.wsprdaemon_noise_silver)
- other feeds (contest logs, solar indices) join when a silver table that reads their gaps is specified
- certified for the three WSPR feeds, wspr, wsprdaemon_spots and wsprdaemon_noise (RULE-1 to -3, RULE-9): the production build (scripts/silver/data_mgmt.gap_register) writes those, the only feeds wspr.silver, wspr.wsprdaemon_silver, wspr.balloon_list and wspr.opportunity read. rbn, pskr_legacy, pskr_capture and dscovr (RULE-4 to -8) are specified, have no build and no intervals, and no table or extract reads them; a reader of one of those feeds needs their rules built, and their cases run, before it reads the register
- the build record's per-day evidence is data_mgmt.gap_register_days, one row per build, feed and day of the three WSPR feeds: bronze's rows of the day and a sum of a hash of each (every column but our own ingested_at), and for WsprDaemon the day's latest load record and its kept file's size and footer count; wspr's monthly load records are not kept per day, as bronze's rows are what they loaded. Kept with the intervals, never dropped, so a silver year names the build it read (silver_build_log gap_build) and is compared day by day with a newer build

### Derived from

- Tables: `wspr.bronze`, `the days wspr.bronze's defects record as short (RULE-2)`, `wspr.ingest_log`, `wspr.wsprdaemon_raw`, `wspr.wsprdaemon_noise`, `wspr.wsprdaemon_ingest_log`, `rbn.bronze`, `rbn.ingest_log`, `RBN's daily zips as kept`, `WsprDaemon's spots and noise files as kept`, `pskr.bronze`, `pskr.capture_bronze`, `pskr.capture_ingest_log`, `the capture and standby file trees as listed at the build`, `solar.ingest_log`, `NCEI's archive listing as the download fetched it`, `solar.dscovr`, `solar.dscovr_f1m_bronze`, `solar.dscovr_m1m_bronze`

**Reproducible:** yes, while its inputs are unchanged: rebuilt in full from those tables, the days wspr.bronze records as short (RULE-2) and the gap windows the specs record (RULE-8), up to the build's cutoff. An input that changes (a refetched file, a newer NCEI version) makes a new register; each build is kept with its build record, so the register a silver build or a frozen list read stays readable after its inputs move on

### Writer

one program, built to these rules, from bronze, the load logs and the specs' recorded windows only; it runs first, before wspr.balloon_list and the silver builds

### Consumers

| Consumer | Use |
|---|---|
| wspr.silver and wspr.wsprdaemon_silver | a day that is partial is left out or marked (their RULE-1) |
| wspr.opportunity | no trial in a gap; unknown in a partial interval of the receiver's feed |
| wspr.balloon_list | its freeze needs no partial wspr or wsprdaemon_spots day through bronze_through |
| E2 and the scorecard (F2) | leave gap and partial intervals out |

### Storage

MergeTree, partitioned by `none`, ordered by `(build_id, feed, substream, start)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `build_id` | UInt32 |  | the register build the row belongs to; builds are numbered, never changed, and kept, and every consumer names the build it read | 1 upward |  |  |
| `feed` | Enum: wspr, wsprdaemon_spots, wsprdaemon_noise, rbn, pskr_legacy, pskr_capture, dscovr |  | the source, one feed per bronze input (RULE-2 to RULE-7) | one of the seven |  |  |
| `substream` | LowCardinality(String) |  | a part of the feed with its own coverage: 'minutes 0-9' (wspr, D8), 'f1m' and 'm1m' (dscovr's NCEI files), '' for the whole feed | as listed |  |  |
| `start` | DateTime | UTC | the interval's start, included | on its precision's boundary |  |  |
| `end` | DateTime | UTC | the interval's end, excluded | after start; on its precision's boundary |  |  |
| `state` | Enum: observed, gap, partial |  | observed: the feed delivered; gap: it delivered nothing; partial: it delivered some of what it should, or can't be shown complete | one of the three |  |  |
| `precision` | Enum: second, minute, hour, day |  | how finely the boundaries are known | one of the four |  |  |
| `time_basis` | Enum: spot time, receive time, file day |  | the clock the interval is measured on: a spot's own time, our receive time (pskr_capture), or the file's UTC day | one of the three |  |  |
| `reason` | LowCardinality(String) |  | why the interval isn't observed, from the rule that made it | a reason the rules name | observed |  |
| `evidence` | String |  | what shows it: the defect that records it (table and id), or the rule and the measure (rows, sq range) | present on gap and partial |  |  |

### Silver rules

| Id | Rule | Covers | Output | Test | Credit | Status |
|---|---|---|---|---|---|---|
| RULE-1 | **built first, from bronze and the load logs, in full.** The register reads bronze tables, their load logs and the gap windows and short days the specs record (RULE-2, RULE-8), never a silver table, so it can come first: the register, then wspr.balloon_list, then the silver builds and the opportunity view. Each build rebuilds it in full up to a cutoff, the last whole hour the build saw; it is never patched in place | wspr.bronze SOURCE-24 | order | check: from a database holding the bronze inputs only, two builds with the same cutoff and inputs agree by key and value, build_id aside; every feed's intervals tile its lifetime, cut at its end, with no overlap |  | settled |
| RULE-2 | **WSPR, by hour, by day and by minutes 0-9.** feed wspr, spot time. Silver doesn't re-prove bronze: wspr.bronze's acceptance reconciled it against its inputs. An hour with no wspr.bronze row is a gap, reason 'no spots' (SOURCE-24: 42 hours in 10 runs). A UTC day is partial only where wspr.bronze's own spec records it defective or short, reason 'recorded short', the defect's id as evidence, or while it settles: a day that doesn't end more than 90 days before the cutoff (wspr.bronze's freshness) is partial, reason 'not settled'. Inside a partial day no hour is a gap. Substream 'minutes 0-9', minute precision: minutes 0 to 9 of every hour in the months SOURCE-1 depletes (2023-10 through 2025-05, except 2025-01) are partial, reason 'WSPRnet minutes 0-9 depleted' (D8), for wspr.silver readers only | wspr.bronze SOURCE-24 | column | fixtures: an hour with no row is a gap; an hour with one row is observed; a day bronze records as short is partial; a day inside the settle window is partial; minute 5 of an hour in 2024-03 is partial in 'minutes 0-9' and minute 15 is not; minute 5 in 2025-01 is not |  | settled |
| RULE-3 | **WsprDaemon spots and noise, by file and by hour.** feeds wsprdaemon_spots and wsprdaemon_noise, each from its own table, file day and spot time. A day whose current kept file isn't the one its load record describes (the file's size against the record's file_size, its Parquet footer count against rows_read: what the load log keeps) with bronze holding that many rows, or whose file doesn't reconcile by wspr.wsprdaemon_silver RULE-1's test, or that has no logged file, is partial, reason 'not reconciled' (a logged file of zero rows reconciles and is a gap, reason 'empty file'). Inside a reconciled day, an hour with no row is a gap, reason 'no rows' (spots SOURCE-15: 388 hours; noise SOURCE-7: 1,242, all of 2024-10 among them, SOURCE-3) | wspr.wsprdaemon_raw SOURCE-15, wspr.wsprdaemon_noise SOURCE-3, wspr.wsprdaemon_noise SOURCE-7 | column | fixtures: a day with a logged empty file is a gap 'empty file'; a day with no logged file is partial; an hour with no noise row in a reconciled day is a gap; an hour with one row is observed |  | settled |
| RULE-4 | **RBN, by day and by hour.** feed rbn, spot time. A day is partial, reason 'not reconciled', unless bronze's rows from its file equal the file's own count, measured from the kept zip by the loader's own member and reject rules (20090226.zip's earlier member is not the day's, rbn.bronze OURS-6), and its load record agrees: a real load's row_count equal to that count, or a primed record (row_count 0 for a file that isn't empty, rbn.ingest_log's own defect), whose count is not compared. 2009-02-24's file is counted as 2009-02-23's (SOURCE-7). No hour in a partial day is computed as a gap. A day RBN never published is a gap, reason 'not published' (SOURCE-5: 11 dates); any other hour with no rbn.bronze row is a gap, reason 'no spots' (SOURCE-8: 483 hours in 44 runs, those days' 264 among them) | rbn.bronze SOURCE-5, rbn.bronze SOURCE-8 | column | fixtures: 2009-10-21 12:00 is a gap 'not published'; an hour with no row on a published, reconciled day is a gap 'no spots'; a day whose load record is missing or doesn't match is partial; an hour with a row is observed |  | settled |
| RULE-5 | **PSK Reporter's live capture, by receive time and sequence.** feed pskr_capture, receive time (rx), second precision, ordered by rx, then file and line. Within reconciled files, 60 seconds or more between consecutive message receipts, or a receipt and an unreconciled span's edge, is a gap, reason 'no messages received', from the second after the earlier receipt to the later receipt's second, its evidence the missing sequence range (the next sq less the high-water mark, less 1; unknown where sq doesn't pass it). A capture file that fails pskr.capture_bronze's reconciliation, or that the file tree lists with no load record, is partial, reason 'not reconciled', from the time its name gives to the next file in its stream, at most an hour; no gap is measured across it. The span between the usable receipts either side of an unparsed line, in file and line order, widened to whole seconds, is partial, reason 'unparsed lines', and a minute holding a dropped event, reason 'buffer dropped'. The feed ends one second after its last receipt. Spot time is never used. pskr.silver must keep the receive time of the delivery it keeps | pskr.capture_bronze SOURCE-3, pskr.capture_bronze OURS-4, pskr.capture_bronze OURS-5 | column | fixtures: two messages 93 s apart give a gap 'no messages received' with missing range 3,825,121; 59 s apart give none; the receipts at 12:00:00.4 and 12:01:33.3 lie outside a gap of [12:00:01, 12:01:33); nothing after the last message has an interval; a minute with a dropped event is partial |  | settled |
| RULE-6 | **the legacy PSK Reporter collector, by hour and by its recorded stalls.** feed pskr_legacy, spot time only (the collector kept no receive time). An hour with no pskr.bronze row is a gap, reason 'no spots'. The collector's recorded stalls enter as RULE-8 gives them (OURS-3 2026-02-25, OURS-6 2026-05-07/08): reporters with fast or slow clocks (SOURCE-1) leave a few spots inside them, so a stall is never read from spot times alone | pskr.bronze OURS-3, pskr.bronze OURS-6 | column | fixtures: OURS-3's window is a gap even with one spot timed inside it; an hour with no row is a gap; an hour with rows outside any recorded window is observed |  | settled |
| RULE-7 | **DSCOVR solar wind, by minute and by NCEI file.** feed dscovr, spot time, minute precision: a minute with no solar.dscovr row, or whose row holds no measurement (SOURCE-3), is a gap, reason 'no minute' (SOURCE-2, OURS-2's 66 days among them). The feed ends one minute after its newest row: a minute not yet received is no interval. Substreams 'f1m' and 'm1m', file day: a day NCEI's archive listing has no file for, and bronze no rows for, is a gap, reason 'no file' (51 each). A day is partial, reason 'not reconciled', when the listing and bronze or the load log disagree, or its latest listed version fails the NCEI bronze tables' reconciliation (a reader takes the latest of SOURCE-1's twice-published days). A gap is no observation, never a quiet solar wind | solar.dscovr SOURCE-2, solar.dscovr SOURCE-3, solar.dscovr OURS-2, solar.dscovr_f1m_bronze SOURCE-2, solar.dscovr_m1m_bronze SOURCE-2 | column | fixtures: a minute with no row is a gap; 2026-08-01 is a gap (OURS-2); a day with no f1m file is a gap in 'f1m' only |  | settled |
| RULE-8 | **recorded outages nothing can fill are entered as recorded.** An outage a defect records with an exact window, that no refetch can fill, enters as recorded: a gap that wins inside its window, its defect id as evidence. The legacy collector's stalls (pskr.bronze OURS-3, [2026-02-25 13:53:46, 21:06:45); OURS-6, [2026-05-07 18:28:47, 2026-05-08 01:33:22)) have reason 'collector stalled'; the days RBN never published (rbn.bronze SOURCE-5, and 2009-02-24 by SOURCE-7) have reason 'not published'. An open window becomes the whole seconds strictly between its bounds. Every other recorded gap is recomputed from the current inputs, so a refetch that fills an hour ends it; a computed gap no defect records is still a gap | pskr.bronze OURS-3, pskr.bronze OURS-6, rbn.bronze SOURCE-5, rbn.bronze SOURCE-7 | keep | check: every outage this rule lists is a gap interval covering exactly its window, cut to its feed's lifetime and end; every other recorded gap is a gap in a build over the snapshot its defect measured; no moment has two states |  | settled |
| RULE-9 | **an idle receiver is not a gap.** The register is per feed. One WsprDaemon receiver with no noise rows while others report is not an entry: the opportunity view reads that receiver's own noise rows, and a receiver-segment with none in a cycle has no trial (D5, David Lengacher KR4QIB's rule) | wspr.wsprdaemon_noise SOURCE-7 | keep | fixture: one receiver silent for an hour while another reports leaves the hour observed for wsprdaemon_noise | idle receiver = unknown: David Lengacher KR4QIB | settled |

### Freshness

- **Expected lag:** rebuilt at each silver build, to that build's cutoff
- **Check:** a build reads only the register build (build_id) made for its own cutoff, never an earlier or a later one; the register's build record keeps, per feed and day, the load records it read and a content fingerprint of the rows coverage depends on (their keys and measured fields, taken from the last receipt or edge before the day to the first after it, since a span can cross midnight, and for pskr_capture the sequence high-water mark carried into the day; for 'f1m' and 'm1m', the NCEI listing it read, by file path and processing version; for rbn, each file's measured line count; for every file-loaded feed, the list of files kept, each with its size and, for WsprDaemon, its Parquet footer count; for pskr_capture, the capture and standby file trees it read, by stream, file name and the line count measured from each file), so a replay reads the same evidence and a build reading a day whose fingerprint or load records differ refuses the register

### Reconciliation

- Against **the specs:** every outage RULE-8 enters appears with exactly its window, cut to the feed's lifetime and end (nothing where that leaves nothing); every other gap a defect lists appears in a build over the snapshot it measured (D16's check)
- Against **itself:** per feed and substream, the intervals tile its lifetime cut at its end, with no overlap, no hole and nothing outside it

### Published

Not published itself; a public figure that counts days or hours states the gaps it left out.

## `data_mgmt.source_daily`

**Layer:** meta · **Status:** active · **Changed in:** 6.0.0

One row per daily source and UTC day: rows, distinct transmitters and receivers, and one source-specific figure, so a source that shifts (a receiver network halving overnight, an hour missing) is seen even when every load succeeds. The morning health check compares each source's latest settled day with the 28 days before it.

### Derived from

- Tables: `wspr.bronze`, `wspr.wsprdaemon_raw`, `wspr.wsprdaemon_noise`, `pskr.capture_bronze`, `solar.dscovr`, `solar.goes_xrs_1m_bronze`, `solar.kp_bronze`, `solar.sfi_bronze`

**Reproducible:** yes, from those tables, for as far back as they reach

### Writer

data_mgmt.source_daily_refresh (ionis-core src/55-source_daily.sql)

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `data_mgmt.source_daily_refresh` | IONIS-AI/ionis-core | the source tables | yes |

### Consumers

| Consumer | Use |
|---|---|
| lab health check | daily shift alert: a source's rows or receivers against the median of its previous 28 days |

### Storage

ReplacingMergeTree(computed_at), partitioned by `none`, ordered by `(source, day)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `source` | LowCardinality(String) |  | the source table; wspr.bronze is split by where its rows came from | wspr.bronze:wspr.live (its daily and re-fetched rows together), wspr.bronze:archive, wspr.bronze:bronze 2026-05 export, wspr.wsprdaemon_raw, wspr.wsprdaemon_noise, pskr.capture_bronze, solar.dscovr, solar.goes_xrs_1m_bronze, solar.kp_bronze, solar.sfi_bronze |  |  |
| `day` | Date | UTC | the observation's day; for pskr.capture_bronze, the day it was received | not in the future |  |  |
| `rows` | UInt64 |  | observations that day; for pskr.capture_bronze messages only, not connection events | 0 or more |  |  |
| `transmitters` | UInt64 |  | distinct transmitting callsigns, estimated with uniq() (within about 1%) | 0 where the source has no transmitter (wspr.wsprdaemon_noise, solar) |  |  |
| `receivers` | UInt64 |  | distinct receiving stations, estimated with uniq(): reporter, rx_sign, site and receiver, or rc | 0 where the source has none (solar) |  |  |
| `rows_min0_9` | UInt64 |  | WSPR sources: rows in minutes 0-9 of the hour, where WSPRnet's archive is depleted | 0 for sources other than WSPR and WsprDaemon |  |  |
| `extra` | UInt64 |  | wspr.wsprdaemon_raw: distinct rx_id; pskr.capture_bronze: connection events | 0 for other sources |  |  |
| `computed_at` | DateTime | UTC | when the row was computed; the newest wins | not in the future |  |  |

### Freshness

- **Expected lag:** under 25 hours: refreshed every day at 07:00 UTC, after the solar loads of the day before
- **Settle:** Each refresh recomputes the last 14 days and appends; read with FINAL for the newest computation of each day. A day's figures change while its source settles (see docs/spec/README.md, Settling windows), so the shift alert reads a settled day: WSPR 4 days back, WsprDaemon its newest day, the others yesterday.
- **Check:** the newest computed_at is under 25 hours old

### Reconciliation

- Against **the source tables:** for any day, rows equals a count of that source's rows for the day (pskr: messages with no event)
- Against **solar.dscovr:** counted with FINAL, one row per minute: the table is ReplacingMergeTree, and before a merge it holds re-fetched minutes twice (2026-12-19: 1,771 rows, 1,440 with FINAL), so a direct count must use FINAL too
- Against **pskr.capture_bronze:** the day is the day a message was received, read from capture files one day older than the window, because an hourly file from 23:xx holds messages received after midnight. Only the dated capture files (YYYY/MM/DD/...) are read; standby and bridge files (../...) are left out, so a direct count differs on a day that has one: on 2026-12-10, ../capture-m3-bridge/2026/12/10/capture-112022.jsonl.gz, 53,661 rows

### Published

Not published.

## `data_mgmt.source_daily_refresh`

**Layer:** meta · **Status:** active · **Changed in:** 6.0.0

The refreshable materialised view that writes data_mgmt.source_daily: every day at 07:00 UTC it recomputes the last 14 days of each daily source and appends them.

### Derived from

- Tables: `wspr.bronze`, `wspr.wsprdaemon_raw`, `wspr.wsprdaemon_noise`, `pskr.capture_bronze`, `solar.dscovr`, `solar.goes_xrs_1m_bronze`, `solar.kp_bronze`, `solar.sfi_bronze`

**Reproducible:** yes; it's a view

### Writer

ionis-core src/55-source_daily.sql

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `55-source_daily.sql` | IONIS-AI/ionis-core | the source tables | no |

### Consumers

| Consumer | Use |
|---|---|
| data_mgmt.source_daily | its rows are appended there |

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `source` | String |  | as data_mgmt.source_daily | as data_mgmt.source_daily |  |  |
| `day` | Date |  | as data_mgmt.source_daily | as data_mgmt.source_daily |  |  |
| `rows` | UInt64 |  | as data_mgmt.source_daily | as data_mgmt.source_daily |  |  |
| `transmitters` | UInt64 |  | as data_mgmt.source_daily | as data_mgmt.source_daily |  |  |
| `receivers` | UInt64 |  | as data_mgmt.source_daily | as data_mgmt.source_daily |  |  |
| `rows_min0_9` | UInt64 |  | as data_mgmt.source_daily | as data_mgmt.source_daily |  |  |
| `extra` | UInt64 |  | as data_mgmt.source_daily | as data_mgmt.source_daily |  |  |
| `computed_at` | DateTime |  | as data_mgmt.source_daily | as data_mgmt.source_daily |  |  |

### Freshness

- **Expected lag:** refreshes daily at 07:00 UTC; system.view_refreshes shows the last run
- **Check:** system.view_refreshes: last_success_time under 25 hours old, no exception

### Reconciliation


### Published

Not published.

## `dxpedition.catalog`

**Layer:** bronze · **Status:** active · **Changed in:** 6.0.0

The DXpedition catalogue: 346 operations to rare DXCC entities, one row per callsign (398 rows), with entity, grid and operating window, compiled from the GDXF (German DX Foundation) list. It tells the RBN and contest builds which spots are DXpeditions and where they operated.

### Derived from

- **GDXF DXpedition list:** operations by callsign, entity and dates. Kept: the compiled catalogue.

**Reproducible:** from the GDXF list, by the catalogue scripts

### Writer

ionis-core scripts/populate_dxpedition_catalog.sh, with derive_dxpedition_windows.py

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `populate_dxpedition_catalog.sh` | IONIS-AI/ionis-core | GDXF list | no |

### Consumers

| Consumer | Use |
|---|---|
| rbn.dxpedition_paths build | which RBN spots are DXpeditions, and when, until that build reads rbn.silver |
| rbn.silver | is_dxpedition, which RBN spots are DXpeditions, and when (its RULE-8); never its grid as a position (RULE-7) |
| validation.dxpedition_contest_paths build | the same, for contest logs |
| service-intelligence | monitoring |

### Storage

MergeTree, partitioned by `none`, ordered by `(callsign, start_ts)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `callsign` | String |  | a DXpedition callsign; an operation GDXF lists under several calls has a row for each, with the same entity, window and QSO total. An operation is (entity, start_ts) | a single callsign, A-Z, 0-9 and / |  |  |
| `entity` | String |  | DXCC entity | present |  |  |
| `grid` | String |  | entity-level grid square | a real grid square |  |  |
| `year` | UInt16 |  | year of operation | 2005 to now |  |  |
| `qsos` | UInt32 |  | QSOs GDXF reports for the whole operation, repeated on each of its calls' rows; count one row per (entity, start_ts) | positive |  |  |
| `start_ts` | DateTime |  | operation start | 2005 to now |  |  |
| `end_ts` | DateTime |  | operation end | after start, within 200 days (VK9NK 2020 ran 174) |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | 49 entries aren't a single callsign | 49 | annotations or lists ('1A0C (2012)', '3D22, 3D2V', '5R8..'); the builds split on ', ' but annotated entries never matched a spot, and the contest build, which doesn't split, matched no listed entry. Found again by the bronze audit (C14-01, 2026-12-19) | done 2026-12-19: one callsign per row, 398 rows. A year in brackets is dropped (the year column has it); a list becomes a row per call. Where GDXF's list names no whole call or uses shorthand, the calls are those its operation page lists: 5R8.. (2022) is 5R8CG, 5R8MM, 5R8PA, 5R8WG and 5R8WP; MD/DL-TEAM (2016) the seven MD/ calls; VP2V/SP... (2014) five VP2V/SP calls and VP2VAK, used in the CQ WW WPX contest; CB0ZA, ZEW, ZW (2024) is CB0ZA, CB0ZEW and CB0ZW. The previous file is in git history Silver: no rule (fixed-in-bronze): done 2026-12-19: one callsign per row |
| OURS-2 | E51M's window two years late | 1 | year 2012, window 2014-03-28 to 04-10. GDXF's own page carries both: 2012 in its header and list, 2014 in its dates. Our RBN spots settle it: 5,075 from 2012-03-28 04:10 to 04-10 09:43, none in 2014. (The bronze audit, C14-01, read it the other way, the year wrong) | done 2026-12-19, the window 2012-03-28 04:11 to 2012-04-10 10:00 (GDXF's times), year 2012 Silver: no rule (fixed-in-bronze): done 2026-12-19: E51M's 2012 window |
| OURS-3 | grid is the entity's, not the operation's |  | one grid per DXCC entity; see rbn.dxpedition_signatures OURS-3 | the operating location where known, flagged where it's the entity's |
| OURS-4 | every GDXF window 6 or 7 hours late | 332 | GDXF gives times in UTC; the catalogue read them as US Mountain time and converted them, so every window from GDXF started and ended 6 hours late (summer) or 7 (winter), and a window GDXF gives as dates only ran 06:00 to 05:59:59 the next day. Found 2026-12-19 while fixing C14-01. The 14 windows of 2026, taken from our spots, were right. CB0ZA's also started 40 hours late: GDXF's operation page and our RBN spots both start it 2024-02-11 15:16, before its list's 02-13 00:45 | done 2026-12-19: GDXF's UTC times, and 00:00:00 to 23:59:59 where it gives dates only. For the same calls our RBN spots inside the windows rise from 5,069,900 to 5,149,986: 231 rows gain, 22 lose a tail after GDXF's stated end Silver: no rule (fixed-in-bronze): done 2026-12-19: GDXF's UTC times |

### Freshness

- **Expected lag:** none; updated by hand
- **Check:** none

### Reconciliation


### Published

Not published.

## `dxpedition.catalog_backup_20260926T154821Z`

**Layer:** bronze · **Status:** retired · **Changed in:** 1.0.0

A hand backup of dxpedition.catalog taken 2026-09-26, identical to it, with no definition in the repository.

**Open:** Drop it; the daily result export already backs up the catalogue.

### Derived from

- Tables: `dxpedition.catalog`

**Reproducible:** yes; it's a copy

### Writer

none (retired)

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `a hand copy` | none | dxpedition.catalog | no |

### Consumers

| Consumer | Use |
|---|---|
| none | only the backup export reads it |

### Storage

MergeTree, partitioned by `none`, ordered by `(callsign, start_ts)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `callsign` | String |  | DXpedition callsign, as the catalog records it | a single callsign |  |  |
| `entity` | String |  | DXCC entity | present |  |  |
| `grid` | String |  | entity-level grid square | a real grid square |  |  |
| `year` | UInt16 |  | year of operation | 2005 to now |  |  |
| `qsos` | UInt32 |  | QSOs GDXF reports | positive |  |  |
| `start_ts` | DateTime |  | operation start | 2005 to now |  |  |
| `end_ts` | DateTime |  | operation end | after start, within 200 days (VK9NK 2020 ran 174) |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | a duplicate with no purpose |  | identical to dxpedition.catalog, carrying its defects | drop it |

### Freshness

- **Expected lag:** none (retired)
- **Check:** none

### Reconciliation

- Against **dxpedition.catalog:** identical

### Published

Not published.

## `pskr.bronze`

**Layer:** bronze · **Status:** active · **Changed in:** 6.0.0

PSK Reporter spots recorded by our former collector from 2026-02-10 to 2026-09-26, HF only, 8 of the feed's 13 fields. About 7.25 billion rows. Frozen on 2026-09-26, when pskr.capture_bronze replaced it. Its grids were damaged on the way in and can't be recovered (OURS-1).

### Derived from

- **PSK Reporter MQTT feed:** spots, through our former collector, which kept 8 of 13 fields and filtered the grids. Kept: the collector's own output files only; PSK Reporter's bytes were never kept.

**Reproducible:** from the collector's files, which this table equals on every day and field; not from the feed

### Writer

none (frozen 2026-09-26; pskr-capture replaced it)

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `pskr-collector and pskr-ingest (removed in ionis-apps 4.9.0)` | IONIS-AI/ionis-apps | PSK Reporter MQTT feed | no |

### Consumers

| Consumer | Use |
|---|---|
| ham-stats.com | PSK Reporter spot counts and activity figures |
| pskr.signatures build | its input (February 2026 only) |
| pskr.silver build | its collector era, report times before 2026-09-26 14:12:00 (planned) |
| service-intelligence and the daily health check | monitoring |

### Storage

MergeTree, partitioned by `toYYYYMM(timestamp)`, ordered by `(band, timestamp, sender_grid, receiver_grid)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `timestamp` | DateTime | UTC | spot time | 2026-02-10 to 2026-09-26 |  |  |
| `sender_call` | String |  | transmitting station | present |  |  |
| `sender_grid` | String |  | the sender's locator as the collector kept it | Maidenhead 4 or 6 | erased by our collector (OURS-1) or not sent; the two can't be told apart |  |
| `receiver_call` | String |  | receiving station | present |  |  |
| `receiver_grid` | String |  | the receiver's locator as the collector kept it | Maidenhead 4 or 6 | erased by our collector (OURS-1) or not sent |  |
| `frequency` | UInt64 | Hz | received frequency | 1.8 to 30 MHz (the collector kept HF only) |  |  |
| `band` | Int32 |  | IONIS band code | 102-111 |  |  |
| `mode` | LowCardinality(String) |  | mode as PSK Reporter sends it | FT8, FT4, WSPR, CW, JS8 and others |  |  |
| `snr` | Int16 | dB | SNR as the receiving software reports it: WSJT-X, JTDX and others measure differently, so it is noisier than WSPR's and never pooled with it | -50 to 50 |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | grids erased by our collector, unrecoverable | 6,746,970,499 | The collector's regex erased upper-case subsquares, 8- and 10-character locators and lower-case fields: sender empty on 5,747,597,992 rows, receiver on 4,942,541,019; 6.75 billion rows have no usable pair (2.81 billion lose one end). The feed's bytes were never kept, so this era cannot be redone. The rows exist; the grid pairs in them do not. | None for this era. A v2 may place a station from its grid in the capture era or another source, flagged as imputed, never as measured |
| OURS-2 | 5 of the feed's 13 fields dropped |  | sequence number, DXCC entities, report and transmit times among them; lost for this era | none for this era; pskr.capture_bronze keeps all of them |
| OURS-3 | a 7¼-hour gap on 2026-02-25 |  | The collector's file spots-130635 stops mid-write (a truncated gzip): its last line is 13:51:45, the latest spot time in it 13:53:45; the next file, spots-210645, begins 21:06:45. Counted on timestamp (the spot time; the collector kept no receive time) over the window after 13:53:45 and before 21:06:45, both excluded: 45,956 rows, 45,954 of them late reports in the next file. The same window holds 13,451,576 rows on 02-24 and 12,757,592 on 02-26, so about 13.06 million spots were never recorded (the mean less the 45,956); 10 million was said before this was counted | none; a stated gap |
| OURS-4 | HF only |  | the collector discarded every other band | none for this era |
| OURS-5 | ham-stats.com publishes its PSK Reporter totals from this bronze table |  | published figures come only from gold tables, without station identifiers (the spec's privacy rule) | the totals come from a gold table (#67) Silver: no rule (gold-only): published figures are gold's; pskr.silver is never published as rows |
| OURS-6 | a 7-hour gap on 2026-05-07/08 |  | The collector stalled: its file spots-175111 stops at 18:28:15 in file order (the latest spot time in it 18:28:46) and was closed only when the collector was restarted at 01:33:22 on 05-08; the next file, spots-013322, begins then. The collector left no reason. Counted on timestamp over the window after 18:28:46 and before 05-08 01:33:22, both excluded: 58,547 rows, 58,544 of them late reports in the next file. The same window holds 10,074,323 rows a day before and 10,375,538 a day after, so about 10.17 million spots were never recorded | none; a stated gap |
| OURS-7 | every spot written twice, 2026-05-09 19:02 to 05-12 22:13 | 109,044,403 | For about 75 hours the collector wrote each spot twice into its own files; each file was loaded once and pskr.ingest_log agrees with the files, so bronze holds both copies. An hour outside the window has 7 identical rows in 1.22 million | none in bronze, which equals the files; silver counts each spot once (pskr.silver RULE-4) |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | reporters' clocks 74 at epoch zero, 11 dated 2023 to 2025 | timestamp | 85 | reject from silver |
| SOURCE-2 | SNR outside ±50 | snr | 97,636 | kept in silver with snr NULL: a heard message is an observation (pskr.silver RULE-6) |

### Freshness

- **Expected lag:** none: frozen 2026-09-26
- **Check:** none

### Reconciliation

- Against **the collector's files:** every day equals its files on every field
- Against **pskr.ingest_log:** rows equal the logged row counts

### Published

Not published under the spec's rule. Today ham-stats.com counts this table for its PSK Reporter totals (OURS-5).

## `pskr.capture_bronze`

**Layer:** bronze · **Status:** active · **Changed in:** 6.0.0

Every line pskr-capture recorded from the PSK Reporter MQTT feed since 2026-09-26, one row per line, every payload field as sent, all bands, plus the capture's own event lines (connects, drops). About 2.6 billion rows and growing by about 34 million a day (2026-12). The table equals the capture files line by line, and the files are the feed's bytes. A standby capture's files (file_path ../...) add only the messages the capture lacked, around planned work on the capture host.

### Derived from

- **PSK Reporter MQTT feed:** every message, written verbatim to hourly files with the receive time. Kept: every file unaltered.
- **standby capture files:** the same feed recorded by a second machine around planned work on the capture host, copied beside the capture root. Kept: every file unaltered, read-only, with SHA256SUMS.

**Reproducible:** yes: the capture files row for row; then the standby files, which give back the same messages, though where two standby files hold one message the copy loaded first is the row, its rx (and so its partition), file_path and line_no

### Writer

pskr-capture (files), then pskr-capture-ingest (this table)

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `pskr-capture` | IONIS-AI/ionis-apps | PSK Reporter MQTT feed | yes |
| `pskr-capture-ingest` | IONIS-AI/ionis-apps | the capture files; with -standby, the standby files | yes |

### Consumers

| Consumer | Use |
|---|---|
| pskr.silver build | its capture era (planned) |

### Storage

MergeTree, partitioned by `toYYYYMM(rx)`, ordered by `(file_path, line_no)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `file_path` | LowCardinality(String) |  | the capture file | YYYY/MM/DD/capture-HHMMSS.jsonl.gz; a file from a standby capture (loaded with pskr-capture-ingest -standby): ../<standby folder>/<its path there>, e.g. ../capture-standby/<machine>/YYYY/MM/DD/capture-HHMMSS.jsonl.gz |  |  |
| `line_no` | UInt32 |  | line in the file | positive |  |  |
| `rx` | Nullable(DateTime64(9, 'UTC')) |  | when pskr-capture received the line | 2026-09-26 to now |  |  |
| `topic` | String |  | the MQTT topic | pskr/filter/v2/... on a message line | an event line |  |
| `event` | LowCardinality(String) |  | the kind of capture event (connect, disconnect, dropped...) | a known event | a message line |  |
| `event_detail` | String |  | the event's detail | only on event lines |  |  |
| `event_count` | Nullable(UInt64) |  | messages lost when a buffer filled | only on dropped events |  |  |
| `sq` | Nullable(UInt64) |  | PSK Reporter's sequence number | present on a message line |  |  |
| `f` | Nullable(UInt64) | Hz | frequency | up to 300 GHz |  |  |
| `md` | LowCardinality(String) |  | mode as sent | FT8, WSPR, FT4, CW, JS8 and others |  |  |
| `rp` | Nullable(Int16) | dB | the report (SNR), as the receiving software measured it | -127 to 127 | NULL: sent as null |  |
| `t` | Nullable(DateTime('UTC')) |  | report time | a real time | 1970-01-01: sent as 0; NULL: absent, null, or outside 1970..2106 (the value is then in extra) |  |
| `t_tx` | Nullable(DateTime('UTC')) |  | transmission time | a real time | NULL: absent, null, or outside 1970..2106 (the value is then in extra) |  |
| `sc` | String |  | sender callsign as sent | present on a message line |  |  |
| `sl` | String |  | sender locator as sent, 4 to 10 characters, any case | Maidenhead-shaped | not sent |  |
| `rc` | String |  | receiver callsign as sent | present on a message line |  |  |
| `rl` | String |  | receiver locator as sent | Maidenhead-shaped | not sent |  |
| `sa` | Nullable(UInt16) |  | sender's ADIF DXCC entity | 1-522 |  |  |
| `ra` | Nullable(UInt16) |  | receiver's ADIF DXCC entity | 1-522 |  |  |
| `b` | LowCardinality(String) |  | band as sent | present on a message line |  |  |
| `extra` | Map(String, String) |  | payload fields the table has no column for, so a field the feed adds is kept; also a listed field whose value its column can't hold (another type, or a time outside 1970..2106), as JSON text | only such fields; a null for a listed field is not here: it is that column's NULL, or for the text columns (md, sc, sl, rc, rl, b), which can't hold NULL, an empty string, so a null and an empty string are the same there |  |  |
| `band_adif` | Nullable(Int32) |  | derived: IONIS band code from f | a code the band table defines |  |  |
| `payload_text` | String |  | the payload as text when it isn't compact JSON | empty (every payload so far is JSON) |  |  |
| `raw_line` | String |  | the whole line, kept when it can't be parsed | set exactly when parse_error is |  |  |
| `parse_error` | String |  | why the line couldn't be read | empty (none so far) |  |  |
| `ingested_at` | DateTime | UTC | when the line was loaded | after rx |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | a JSON null is also filed under extra | 106,991,392 | for 'rp':null or 'ra':null the column rightly holds NULL, but extra also gets the key, which hides any genuinely new field | a null for a field with a column is that column's NULL only (3.1.0); the 106,991,392 rows with a null in extra are reloaded without it Silver: no rule (fixed-in-bronze): no row holds a null under extra (checked 2026-12-22) |
| OURS-2 | a negative t_tx wraps to 2106 | 1 | the feed sent -15; an unsigned DateTime wrapped it | a time DateTime can't hold is NULL with the value in extra, never wrapped (3.1.0); the row is reloaded so Silver: no rule (fixed-in-bronze): no t_tx after 2100 (checked 2026-12-22) |
| OURS-3 | ingested_at has no column comment |  |  | added in src/50 (3.1.0); the reload builds the table from it Silver: no rule (fixed-in-bronze): the comment is on the live table |
| OURS-4 | a 93-second gap on 2026-12-10, counted by sq |  | The capture host was restarted for an OS update. Its capture stopped at 11:22:57.36 (last sq 75780272665) and resumed at 11:26:37.37 (first sq 75780365218). The feed's sq is not dense: either side of the gap 99.1% of numbers carry a message, so a range is not a count. A second capture on another machine, started beforehand, received 53,661 messages in sq 75780272666 to 75780326771 (11:23:01 to 11:25:04), kept raw apart from the capture files; its other 78,915 are all in this table. Its network went through the restarted host, so it dropped too: sq 75780326772 to 75780365217 (11:25:04.31 to 11:26:37.34, 93 s, a range 38,446 wide) were received by neither, about 38,100 messages at that density | The second capture's 53,661 messages are loaded (2026-12-16) from its file, sha256 c649d4fbf58f393ac4daa0dabe143434a09f13564920722d05738ed6e264e817, kept read-only in a raw folder beside the capture root, which their file_path names; the 78,915 it shares with this table were left out by sq, and its 13 connection events too, as its pskr.capture_ingest_log row records. The rest is a stated gap. For planned work, capture is to move to a standby machine whose network does not go through the capture host |
| OURS-5 | gaps in which PSK Reporter sent and the capture received nothing, 2026-09-27 to 12-17 | a sequence range of 7,482,487 across 77 gaps; at the 99% density seen near OURS-4, about 7.4 million messages | 2026-12-17 16:39:48 to 18:56:10, sq range 3,825,122: the broker stopped delivering on our subscription while the connection stayed up (keepalive passing, no connection_lost), and the capture wrote "silent" at 16:44:50 and waited until delivery came back by itself. 2026-11-15 16:31:45 to 17:30:27, 2,382,391. 2026-10-30 10:19:26 to 10:41:30, 507,329. 2026-10-23 20:26 to 21:57, four gaps, 207,931. Daily at 05:50 from 2026-09-27 to 10-14, 18 gaps of 1.5 to 5 minutes, 3,681 to 33,990 each, 243,385 in all; none since. And 52 shorter gaps of 1 to 2 minutes, 2 to 71,348 each, 316,329 in all, most of them between 20 and 31 minutes past an hour, from 09-28 to 12-02 (date, last and next receipt UTC, sq range): 09-28 20:20-20:21 (570); 09-30 00:24-00:25 (86); 09-30 13:23-13:24 (3); 09-30 16:50-16:52 (2015); 09-30 19:30-19:31 (1010); 09-30 21:27-21:28 (7754); 10-01 18:22-18:23 (348); 10-02 14:22-14:23 (108); 10-03 11:27-11:29 (2004); 10-03 12:27-12:29 (2049); 10-03 21:22-21:24 (2186); 10-03 22:27-22:28 (2004); 10-03 23:20-23:22 (29); 10-04 00:28-00:30 (353); 10-04 11:24-11:26 (759); 10-04 11:41-11:43 (663); 10-04 12:28-12:29 (1007); 10-04 13:29-13:30 (2011); 10-04 14:26-14:28 (524); 10-04 15:27-15:28 (1115); 10-04 16:31-16:32 (1004); 10-04 18:31-18:32 (3044); 10-04 19:22-19:23 (96); 10-04 20:27-20:28 (2053); 10-06 02:48-02:49 (20071); 10-07 05:25-05:26 (3603); 10-09 17:21-17:23 (17); 10-09 20:50-20:51 (1128); 10-10 09:29-09:30 (17); 10-10 21:20-21:21 (60); 10-11 13:22-13:24 (160); 10-11 17:23-17:24 (821); 10-11 20:23-20:24 (9); 10-11 21:22-21:23 (1283); 10-11 22:20-22:21 (65); 10-12 11:31-11:32 (1021); 10-13 18:22-18:23 (590); 10-13 19:22-19:23 (127); 10-13 20:20-20:22 (2); 10-13 23:20-23:22 (23); 10-14 04:16-04:17 (12946); 10-14 13:32-13:34 (4888); 10-14 17:23-17:25 (1024); 10-14 22:19-22:21 (46); 10-16 23:17-23:20 (6622); 10-19 19:11-19:13 (71348); 10-25 16:21-16:23 (23346); 10-29 09:21-09:23 (50664); 11-04 00:30-00:32 (10191); 11-13 01:39-01:42 (50340); 11-27 22:27-22:30 (1037); 12-02 04:20-04:22 (22085). The causes of all but 12-17 are not known: the capture recorded no events before they were added on 2026-12-17. No standby capture ran in any of these windows (the standby runs only for planned work), so none can be filled | For 12-17's cause, pskr-capture restarts for a fresh client and subscription when the feed is silent for 5 minutes with the connection up (ionis-apps 4.29.0). The gaps are stated, not filled; silver reads a gap as no observation |
| OURS-6 | a standby load logged its connection events as bridge_event | 1 | The 2026-12-16 load of the 12-10 standby file (OURS-4) recorded its 13 connection events under the reject reason bridge_event; the loader has since named them standby_event, which is what pskr.capture_ingest_log's contract lists | none to the data: the row stands as logged, and bridge_event reads as standby_event Silver: no rule (no-silver-consequence): an ingest-log label; the events are not messages (pskr.silver RULE-4) |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | locators that aren't Maidenhead-shaped (to 2026-12-19 00:00, scripts/bronze-checks/: a non-empty locator that is not 4 to 10 characters of Maidenhead pairs (A-R and digits, then optionally A-X, digits, A-X, any case)) 226,764 sender, 166,304 receiver, 30 rows both. The 358,659 recorded before was a narrower test | sl, rl | 393,038 | position NULL in silver; the spot is kept |
| SOURCE-2 | a report time sent as 0 | t | 1 | use rx; flag |
| SOURCE-4 | the broker sent 3,708 messages twice (excess over distinct sq, whole table, the bronze re-audit (P1, 2026-12-19); scripts/bronze-checks/ recounts it) sq 75839802835 to 75839806593 (3,708 of the numbers in that range) arrived twice, identical in topic and payload: first in 2026/12/11/capture-235600.jsonl.gz lines 114087 to 117794, received 2026-12-12 00:00:21.5 to 00:00:27.4, then again in 2026/12/12/capture-000028.jsonl.gz lines 3 to 3710, received 00:00:28.9 to 00:00:34.4. The capture stopped at 00:00:27 for a package upgrade and started again at 00:00:28 as a new client (its own client ID, clean session, so nothing of the old session could be resumed), and the broker sent the new subscription the last 6 seconds it had already sent the old one. Of about 20 restarts from 2026-11-01 to 12-19 this is the only one that did | sq | 3,708 | bronze keeps both deliveries as received; silver counts a message once per sq |
| SOURCE-3 | PSK Reporter sent nothing, or next to nothing (the capture files' receive times and sq, by the bronze audit (C14-02, 2026-12-19)) gaps of 15 minutes to 3.7 hours across which sq advanced by 0 to 860, against tens of thousands a minute in normal running, so the feed itself published nothing (sq range 0) or at most that many messages, which no capture holds. So 5 of those gaps span no sq at all; besides them, 20 pauses of 1 to 4 minutes in which sq did not advance either, 25 in all (scripts/bronze-checks/ lists every gap): 2026-10-02 16:17 to 16:32 (sq range 0), 10-11 15:44 to 16:00 (860), 10-17 16:02:03 to 19:43:16 (15; hours 17 and 18 empty), 11-11 16:03 to 16:22 (0; two gaps, either side of a few messages at 16:06), 11-18 13:31 to 14:32 (0), 11-23 15:56 to 16:46 (0) |  | at most 875 messages lost in all | none: no capture holds these minutes; silver reads them as no observation |
| SOURCE-5 | placeholder and generic receiver names (to 2026-12-19 00:00, scripts/bronze-checks/: messages whose rc is exactly one of wspr.bronze SOURCE-22's names) N0CALL 710,648, SWL 150,661, AUTO 37,945, NOCALL 33,329, TEST 3,201, KIWISDR 853; the other names none. A default callsign in receiver software (wspr.bronze SOURCE-22, reported by Phil, WSPRnet): N0CALL's messages carry 80 receiver squares in 27 fields, and it is in two or more fields at once in 93% of the hours it reports | rc | 936,637 | keep in bronze; flag in silver as a placeholder receiver and never use it as a station identity |

### Freshness

- **Expected lag:** about an hour (files close hourly)
- **Settle:** Final immediately. PSK Reporter is a live feed and keeps nothing upstream, so a missed period cannot be fetched again. Gaps are recorded automatically from the feed's sequence numbers (OURS-5, SOURCE-3), not investigated by hand; a standby capture can reduce them. Silver treats every hour as final once received.
- **Check:** the newest rx is under 2 hours old

### Reconciliation

- Against **the capture files:** every capture file equals the table line by line; a standby file (file_path ../...) is loaded only in part, so not this
- Against **pskr.capture_ingest_log:** rows per file equal the logged count, for every file; for a standby file also rows_read = row_count + the sum of rejects, rows_read present

### Published

Not published yet; pskr.silver will feed the public figures.

## `pskr.silver`

**Layer:** silver · **Status:** planned · **Changed in:** 6.0.0

Every PSK Reporter message that's a real observation, one row per message, cleaned and flagged but never aggregated, from two recordings: the former collector (pskr.bronze, report times before the seam, 2026-09-26 14:12:00) and the capture (pskr.capture_bronze, from the seam on). Not built yet. PSK Reporter is used for heard or not heard: its SNR comes from many decoders on different scales, and V28 doesn't read it. No grid is invented: a position lost in the collector era stays NULL.

### Planned (not built yet)

The fix package builds to this:

- one row per message; aggregation happens only in gold
- rejects in rule order: a row two rules reject belongs to the first; each era's bronze rows = silver rows + rejected rows, per rule
- station identity kept on every row, for internal use only (training, analysis); never published, plain or hashed (PSK Reporter permission, see pskr.signatures)

### Derived from

- Tables: `pskr.bronze`, `pskr.capture_bronze`, `data_mgmt.gap_register`

**Reproducible:** yes; rebuilt from the two bronze tables and the register build it names

### Writer

one curation program, built to these rules, from bronze only

### Consumers

| Consumer | Use |
|---|---|
| PSKR signature build (v2) | its only input |
| ham-stats.com | public PSK Reporter figures, as aggregates, instead of bronze |
| IONIS model training (V28) | heard or not heard, never the SNR (F5) |

### Storage

MergeTree, partitioned by `toYYYYMM(timestamp)`, ordered by `(timestamp, band, sender_call)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `era` | Enum: collector, capture |  | which recording the row comes from (RULE-1) | one of the two |  |  |
| `timestamp` | DateTime | UTC | the report time: pskr.bronze timestamp, or the capture's t (RULE-3) | 2026-02-10 to now |  |  |
| `time_from_rx` | Bool |  | the report time was sent as 0 or not at all, so timestamp is the receive time truncated to the second (RULE-3) | true or false |  |  |
| `rx` | Nullable(DateTime64(9, 'UTC')) |  | when the capture received the message, kept for the gap register's receive-time coverage (RULE-3) | 2026-09-26 on | collector era: not kept (pskr.bronze OURS-2) |  |
| `sq` | Nullable(UInt64) |  | PSK Reporter's sequence number, one row per value (RULE-4) | unique | collector era: not kept |  |
| `sender_call` | String |  | transmitting station, as sent | present |  |  |
| `receiver_call` | String |  | receiving station, as sent | present |  |  |
| `sender_grid` | Nullable(FixedString(4)) |  | the sender's 4-character square, upper-case (RULE-5, ADR 0006) | Maidenhead square, AA00 to RR99 | not known: not sent or not Maidenhead-shaped (capture), erased or not sent (collector, which can't tell them apart) |  |
| `receiver_grid` | Nullable(FixedString(4)) |  | the receiver's 4-character square, upper-case (RULE-5) | Maidenhead square, AA00 to RR99 | as sender_grid |  |
| `sender_dxcc` | Nullable(UInt16) |  | sender's ADIF DXCC entity, as sent | 1-522 | collector era, or not sent |  |
| `receiver_dxcc` | Nullable(UInt16) |  | receiver's ADIF DXCC entity, as sent | 1-522 | collector era, or not sent |  |
| `frequency_hz` | UInt64 | Hz | received frequency | inside an amateur band (RULE-4) |  |  |
| `band` | Int32 |  | IONIS band code, from frequency | an amateur band; 102 to 111 in the collector era |  |  |
| `mode` | LowCardinality(String) |  | mode as sent | FT8, FT4, WSPR, CW, JS8 and others |  |  |
| `snr` | Nullable(Int8) | dB | the report as the receiving software measured it; decoders differ, so never pooled and never read by V28 (RULE-6) | -50 to 50 | sent as null, or outside -50 to 50 |  |
| `placeholder_receiver` | Bool |  | receiver_call is a placeholder or generic name, never a station identity (RULE-7) | true or false |  |  |

### Silver rules

| Id | Rule | Covers | Output | Test | Credit | Status |
|---|---|---|---|---|---|---|
| RULE-1 | **two eras, one owner per message, at the seam.** The collector era is pskr.bronze's rows with a report time before the seam, 2026-09-26 14:12:00, the first whole minute after the capture's first message (received 14:11:30); the capture era is pskr.capture_bronze's messages with a report time from the seam on, the report time being timestamp as RULE-3 sets it (rx where t was sent as 0 or not at all). Both recorded 14:12 to 15:24:48, so a row on the other side of the seam is rejected, reason 'seam', and no message is in both eras: 1,778,498 collector rows and 49,182 capture messages. One clock decides: the collector's timestamp is the feed's report time (all 90,843 collector rows of 14:15 to 14:20 match a capture message on t, sender, receiver and frequency). era is stated on every row. The collector kept 8 fields and HF only (OURS-2, OURS-4): rx, sq and the DXCC entities are NULL in its era, and a reader comparing the eras keeps to bands 102 to 111. A day the gap register marks partial for either feed is built and its partial span read as such by readers, never as silence | pskr.bronze OURS-2, pskr.bronze OURS-4 | reject | fixtures: a collector row at 14:11:59 is kept; one at 14:12:00 is rejected 'seam'; a capture message with t 14:11:50 received at 14:12:05 is rejected 'seam'; one with t 14:12:00 is kept; a collector row has NULL rx and sq |  | settled |
| RULE-2 | **impossible report times rejected, in both eras.** The collector kept no receive time, so its report time is checked against its era: a row dated before 2026-02-10, the collector's first day (74 at epoch zero, 11 in 2023 to 2025, SOURCE-1), is rejected. A capture message is checked against its rx: a report time more than an hour after rx or more than 24 hours before it is a reporter's clock, not a late report, and is rejected (to 2026-12-22, 340 messages more than a day early and none more than an hour ahead, of 3.05 billion; 88,423 were reported 1 to 24 hours late and are kept). Rejections are counted per era, reason 'clock'. A capture t that is NULL with its value under extra['t'] (a time DateTime can't hold) is such a clock, rejected, never replaced by rx | pskr.bronze SOURCE-1 | reject | fixtures: a collector row at 1970-01-01 is rejected; one dated 2024-05-01 is rejected; one at 2026-02-10 00:00:05 is kept; a capture t two days before rx is rejected; t three hours before rx is kept |  | settled |
| RULE-3 | **report time, or the receive time where none was sent; rx kept.** A capture message's timestamp is its t. Where t was sent as 0 (1970-01-01, SOURCE-2) or not at all, timestamp is rx truncated to the second and time_from_rx is set. rx is kept on every capture row: the gap register measures the capture's coverage on receive time (its RULE-5), and a reader joins this era to it on rx, never on the report time | pskr.capture_bronze SOURCE-2 | flag | fixtures: t 12:00:00 received 12:00:09.3 gives timestamp 12:00:00, time_from_rx false and rx kept; t sent as 0 received 12:00:09.3 gives 12:00:09 and time_from_rx true |  | settled |
| RULE-4 | **one row per message; events, unparsed lines and off-band rejected.** A capture message is counted once per sq: where the broker delivered one twice (SOURCE-4: 3,708 after a restart) or two files hold it, the first received is kept (lowest rx, then file_path, line_no) and the others are rejected, reason 'repeat delivery'. A collector row identical on all eight fields to another is the same spot written twice (OURS-7: 109,044,403, 2026-05-09 19:02 to 05-12 22:13): one is kept, the rest rejected, reason 'repeat delivery'. An event line (topic empty) is not a message, and a line with a parse_error can't be read: both are rejected and counted. A message whose frequency is in no amateur band (the capture keeps every band) is rejected, reason 'off band' | pskr.capture_bronze SOURCE-4, pskr.bronze OURS-7 | reject | fixtures: two deliveries of one sq keep the earlier, the later rejected 'repeat delivery'; two different sq both kept; a collector row written twice is counted once; a connect event is rejected; 13.555 MHz is rejected 'off band' |  | settled |
| RULE-5 | **squares only where sent and Maidenhead-shaped; none invented.** A square is the first four characters of the locator sent, upper-cased, when the locator is 4 to 10 characters of Maidenhead pairs (SOURCE-1's test); otherwise NULL, and the message is kept. A collector-era grid the collector erased (OURS-1) can't be told from one never sent, and stays NULL: silver imputes no position, so any square a later reader imputes is that reader's, flagged there as imputed, never here as measured. Where both squares are present, the path's geometry is wspr.path_geometry's, by the two squares (this table's pairs are added to it when it is built), never a column here (README.md, "Silver stores observations") | pskr.capture_bronze SOURCE-1, pskr.bronze OURS-1 | column | fixtures: 'fn42ab' gives FN42; 'FN4' gives NULL; 'FN42AB12CD' gives FN42; 'ZZ99' gives NULL; a collector row with an empty sender_grid gives NULL |  | settled |
| RULE-6 | **the report kept where in range, never used across decoders.** snr is the report as sent where it is -50 to 50; outside that (97,636 collector rows, SOURCE-2, and the capture's -127 to 127) it is NULL and the message is kept: a message heard is an observation whatever its report says. V28 reads no PSK Reporter SNR (F5) | pskr.bronze SOURCE-2 | column | fixtures: a report of -12 is kept; 63 gives NULL and the row kept; a null report gives NULL |  | settled |
| RULE-7 | **placeholder receivers flagged.** placeholder_receiver is set where receiver_call is exactly one of wspr.bronze SOURCE-22's names (N0CALL, SWL, AUTO, NOCALL, TEST, KIWISDR and the rest), in either era. The row stays; such a name is never a station identity, gets no station code (D17) and counts as no receiver | pskr.capture_bronze SOURCE-5 | flag | fixtures: rc N0CALL is flagged; rc K1ABC is not |  | settled |

### Freshness

- **Expected lag:** as pskr.capture_bronze, plus the curation run
- **Check:** every day the capture holds is built; the collector era is frozen

### Reconciliation

- Against **pskr.bronze:** its rows = collector-era silver rows + rejected rows (seam, clock, repeat delivery), per rule
- Against **pskr.capture_bronze:** its lines = capture-era silver rows + rejected rows (seam, clock, repeat delivery, events, unparsed, off band), per rule; sq is unique in silver

### Published

Not published itself, and never as rows: the PSK Reporter permission covers aggregated signatures only. ham-stats.com's PSK Reporter figures move here from bronze, as aggregates.

## `pskr.signatures`

**Layer:** gold · **Status:** active · **Changed in:** 1.1.0

PSK Reporter propagation signatures for February 2026 only: every sender square, receiver square, HF band, UTC hour and month with at least 3 spots, reduced to the median SNR. About 8.4 million rows, built once on 2026-02-26. Published as the PSKR signatures dataset (v1.0).

**Open:** It can't be rebuilt (the build script asks solar.silver for columns it doesn't have), and it covers one month. v2 replaces it (decided 2026-12-10, see planned).

### Planned (not built yet)

The fix package builds to this:

- v2 has a PSK Reporter set (decided 2026-12-10), built from pskr.silver's capture era (every field as sent)
- collector-era rows go in only where both squares are present in pskr.silver; silver imputes none, and a square a reader imputes stays out of signatures, never presented as measured
- the set grows as the capture accumulates (about 34 million lines a day), so each release states its date range
- kept a separate source: PSK Reporter SNR mixes WSJT-X, JTDX and other decoders and is never pooled with WSPR SNR without its own normalisation
- per signature: distinct senders, distinct receivers, the top station's share, a coverage count; counts only
- no station identifier of any kind in anything published, plain or hashed: a pseudonym is still personal data (the GDPR statement) and would let one operator's activity be followed, which the PSK Reporter permission excludes. Station ids stay in pskr.silver and internal training extracts
- a published cell needs at least 3 distinct transmitting stations; a one-station cell is that operator's activity. Cells below the threshold are dropped or merged, and counted
- avg_sfi and avg_kp NULL, not 0, when no solar row matches; built on solar.silver
- split by mode (FT8, FT4, WSPR, CW...), never one pool; a mode dimension is within the permission, since no callsigns are provided

### Derived from

- Tables: `pskr.bronze`, `solar.bronze (retired)`

**Reproducible:** no; its solar input is retired and the build script is broken

### Writer

ionis-core scripts/populate_pskr_signatures.py, run by hand

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `populate_pskr_signatures.py` | IONIS-AI/ionis-core | pskr.bronze, solar | no |

### Consumers

| Consumer | Use |
|---|---|
| PSKR signatures dataset | published as pskr-signatures (v1.0) |
| validation.model_results | copied its solar values (see OURS-1) |

### Storage

MergeTree, partitioned by `none`, ordered by `(band, hour, tx_grid_4, rx_grid_4)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `tx_grid_4` | FixedString(4) |  | sender's square | field A-R, square 0-9 |  |  |
| `rx_grid_4` | FixedString(4) |  | receiver's square | field A-R, square 0-9 |  |  |
| `band` | Int32 |  | IONIS band code | 102-111 |  |  |
| `hour` | UInt8 | UTC | hour of day | 0-23 |  |  |
| `month` | UInt8 |  | month | 2 (February 2026 only) |  |  |
| `median_snr` | Float32 | dB | median SNR, all modes and decoders pooled | -50 to +50 |  |  |
| `spot_count` | UInt32 |  | spots in the bucket | 3 or more |  |  |
| `snr_std` | Float32 | dB | SNR standard deviation | 0 to 50 |  |  |
| `reliability` | Float32 |  | fraction of spots above -20 dB | 0 to 1 |  |  |
| `avg_sfi` | Float32 | solar flux units | mean flux from the former solar.bronze | 50 to 400 | 0: the join missed (OURS-1) |  |
| `avg_kp` | Float32 |  | mean Kp from the former solar.bronze | 0 to 9 | 0 is also what a missed join gives (OURS-1) |  |
| `avg_distance` | UInt32 | km | distance between the square centres | 1 to 20038 |  |  |
| `avg_azimuth` | UInt16 | degrees | bearing between the square centres | 0 to 359 |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | missed solar joins stored as 0 | 3,490,233 | avg_kp is 0 on 3,490,233 rows (41.3%), evenly across the hours, against 2.3% of real Kp intervals that month. avg_sfi is 0 on 79,842 rows and 0 to 50 on 12,767 (zeros averaged with real readings). A missed join becomes 0 twice: in the stored zeros and in the build's own fallback. validation.model_results copied the values. | NULL, built on solar.silver |
| OURS-2 | built only from spots with both grids |  | inherits pskr.bronze OURS-1: most spots had a grid erased, so the signatures cover the minority that kept both | build from the capture era |
| OURS-3 | modes and decoders pooled |  | FT8, FT4, WSPR, CW and others, from WSJT-X, JTDX and other software, in one median | split by mode; state the decoder mix |
| OURS-4 | the build script can't run |  | it asks solar.silver for date and observed_flux | rewrite against solar.silver |

### Freshness

- **Expected lag:** none: built once, 2026-02-26
- **Check:** none

### Reconciliation

- Against **pskr.bronze:** spot_count summed per band equals February 2026's spots with both grids that pass the build's filters

### Published

| Figure | Where | Conforms to | Meaning | Query |
|---|---|---|---|---|
| pskr-signatures (v1.0) | SourceForge | none: v1.0 predates the spec | this table as built, February 2026 only, defects above included. No callsigns; cells need 3 spots, not 3 stations, so a cell may hold one station (the 3-station rule applies from v2) | `SELECT * FROM pskr.signatures` |

**Privacy of pskr-signatures (v1.0):** anonymised in part: no station identifier. The 3-station rule applies from v2; v1.0 cells need 3 spots, not stations

**Terms for pskr-signatures (v1.0):** PSK Reporter permission from its operator (email, 2026-03-02). Will distribute: aggregated signatures only (median SNR, spot count, reliability per grid-pair × band × hour × month); callsigns stripped during aggregation; no individual spots recoverable; CC BY 4.0 with attribution to Philip Gladstone and Tom Sevart (M0LTE) for the MQTT feed. Will NOT distribute: raw spots; individual callsign data; anything that could identify a specific operator's activity.

## `pskr.capture_ingest_log`

**Layer:** meta · **Status:** active · **Changed in:** 6.0.0

The load log for pskr.capture_bronze, one row per capture file, so a file isn't loaded twice.

### Derived from


**Reproducible:** no; it recorded loads as they happened

### Writer

pskr-capture-ingest

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `pskr-capture-ingest` | IONIS-AI/ionis-apps | the capture files | yes |

### Consumers

| Consumer | Use |
|---|---|
| pskr-capture-ingest | skips files already loaded |

### Storage

ReplacingMergeTree, partitioned by `none`, ordered by `(file_path)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `file_path` | String |  | the capture file | YYYY/MM/DD/capture-HHMMSS.jsonl.gz; a file from a standby capture (loaded with pskr-capture-ingest -standby): ../<standby folder>/<its path there>, e.g. ../capture-standby/<machine>/YYYY/MM/DD/capture-HHMMSS.jsonl.gz |  |  |
| `file_size` | UInt64 | bytes | its size when loaded | positive |  |  |
| `rows_read` | Nullable(UInt64) |  | rows read from the file: row_count + the sum of rejects | at least row_count | NULL: not measured (a loader that does not record reconciliation yet, or a load before spec 1.2.0) |  |
| `row_count` | UInt64 |  | lines loaded: every line of a capture file; of a standby file, only the messages the table lacked | positive; 0 possible for a standby file |  |  |
| `rejects` | Map(String, UInt64) |  | rows not loaded, by reason; only standby files have any: in_capture_already (its sq is in the table, or already taken from an earlier line or file in the same load), standby_event (the standby's own connection event), no_sq | reason to a positive count | empty: nothing rejected (every capture file) |  |
| `skipped_rows` | UInt64 |  | lines not loaded, an older field: always 0; a standby file's unloaded lines are in rejects | 0 |  |  |
| `loaded_at` | DateTime | UTC | when it was loaded | not in the future |  |  |
| `elapsed_ms` | UInt32 | ms | how long the load took | under 10 minutes |  |  |
| `hostname` | LowCardinality(String) |  | the loading machine | present |  |  |

### Freshness

- **Expected lag:** as pskr.capture_bronze
- **Check:** none

### Reconciliation

- Against **the file itself:** rows_read = row_count + the sum of rejects, for every file with rows_read; the loader refuses to record a file whose numbers do not add up
- Against **pskr.capture_bronze:** row counts sum to the table's rows

### Published

Not published.

## `pskr.ingest_log`

**Layer:** meta · **Status:** active · **Changed in:** 1.0.0

The load log for pskr.bronze, one row per collector file. Frozen with pskr.bronze on 2026-09-26.

### Derived from


**Reproducible:** no; it recorded loads as they happened

### Writer

none (retired)

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `pskr-ingest (removed in ionis-apps 4.9.0)` | IONIS-AI/ionis-apps | the collector files | no |

### Consumers

| Consumer | Use |
|---|---|
| service-intelligence | monitoring |

### Storage

ReplacingMergeTree, partitioned by `none`, ordered by `(file_path)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `file_path` | String |  | the collector file | YYYY/MM/DD/spots-HHMMSS.jsonl.gz |  |  |
| `file_size` | UInt64 | bytes | its size when loaded | positive |  |  |
| `row_count` | UInt64 |  | rows loaded | positive |  |  |
| `loaded_at` | DateTime | UTC | when it was loaded | not after 2026-09-26 |  |  |
| `elapsed_ms` | UInt32 | ms | how long the load took | under 10 minutes |  |  |
| `hostname` | LowCardinality(String) |  | the loading machine | present |  |  |

### Freshness

- **Expected lag:** none: frozen
- **Check:** none

### Reconciliation

- Against **pskr.bronze:** row counts sum to the table's rows

### Published

Not published.

## `rbn.bronze`

**Layer:** bronze · **Status:** active · **Changed in:** 6.0.0

Every Reverse Beacon Network spot, one row per line of RBN's daily archive files, as RBN sent it: CW, RTTY and PSK signals decoded by skimmers worldwide, with the SNR each skimmer measured. 2,386,083,444 rows to 2026-12-17 (2026-12-19), 2009-02-21 to yesterday.

### Derived from

- **Reverse Beacon Network daily archive:** one zip per UTC day, a CSV of that day's spots. Kept: every file unaltered.

**Reproducible:** yes, from the daily files; every source date equals this table on every column but frequency (audit, 2026-12-10)

### Writer

ionis-apps rbn-download then rbn-ingest, daily

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `rbn-download` | IONIS-AI/ionis-apps | RBN daily archive | yes |
| `rbn-ingest` | IONIS-AI/ionis-apps | the downloaded daily files | yes |

### Consumers

| Consumer | Use |
|---|---|
| ham-stats.com | RBN spot counts and activity figures |
| RBN signature builds | the input to rbn.signatures and rbn.dxpedition_paths |
| service-intelligence and the daily health check | load monitoring |

### Storage

MergeTree, partitioned by `toYYYYMM(timestamp)`, ordered by `(timestamp, band, dx_call)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `timestamp` | DateTime | UTC | spot time | 2009-02-21 to now |  |  |
| `de_call` | String |  | the skimmer's callsign as RBN sends it | present |  |  |
| `de_pfx` | String |  | the skimmer's DXCC prefix | present |  |  |
| `de_cont` | FixedString(2) |  | the skimmer's continent | AF, AN, AS, EU, NA, OC or SA |  |  |
| `frequency` | UInt64 | Hz | spot frequency, exactly as RBN sent it: kHz to a tenth, and on 15,732,477 spots to a hundredth (a multiple of 10 Hz; none finer). Before 2.0.0: whole kHz, the tenth dropped (OURS-1) | 135 kHz to 2.4 GHz |  |  |
| `band` | Int32 |  | IONIS band code (ionis-apps internal/bands), computed from the full-precision frequency | an amateur band: 100 to 111 (2190 m to 10 m), 200 to 202 (6 m, 4 m, 2 m), 300, 302, 303 (70, 23, 13 cm); or 3, 4 or 5, the LF, MF or HF range outside every amateur band (SOURCE-4) |  |  |
| `dx_call` | String |  | the spotted station's callsign as RBN sends it | a callsign shape |  |  |
| `dx_pfx` | String |  | the spotted station's DXCC prefix | present |  |  |
| `dx_cont` | FixedString(2) |  | the spotted station's continent | AF, AN, AS, EU, NA, OC or SA |  |  |
| `spot_type` | LowCardinality(String) |  | what the skimmer heard | CQ, BEACON, DX or NCDXF B |  |  |
| `snr` | Int16 | dB | SNR as the skimmer measures it; not comparable with WSPR's SNR in 2500 Hz | -50 to 100 |  |  |
| `speed` | Int16 |  | CW words per minute or RTTY baud, as sent | 0 to 100; negative values are the source's | 0: absent |  |
| `tx_mode` | LowCardinality(String) |  | the mode as RBN sends it | CW, RTTY, PSK31 and others | empty before 2011: RBN sent no mode |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | frequency drops RBN's tenth of a kHz | 1,586,796,704 | RBN sends 0.1 kHz (7032.9); the loader truncates to whole kHz on purpose, recorded only in a code comment. 67% of spots lose a tenth. band is unaffected. Anything matching RBN spots to contest QSO frequencies loses the skimmer's real resolution. Recoverable from the raw files. | frequency in Hz, UInt64 (2.0.0). An existing table is reloaded from the daily files and swapped in (a reload playbook) Silver: no rule (fixed-in-bronze): the 2.0.0 reload holds frequency in Hz as RBN sent it |
| OURS-2 | 2026-01-01 to 02-18 loaded more than once | 58,078,732 | 2026-01-01 to 02-12 is held three times, 02-13 to 02-18 twice. The load log keeps one row per file and each reload replaced the previous record, so the log can't show it happened. | the reload holds each day once. rbn-ingest now refuses a file whose time range the table already holds without a log record: the old --full meant to drop the day first but looked for rbndata-YYYYMMDD.zip, which RBN files are not called, so it never dropped anything Silver: no rule (fixed-in-bronze): the reload holds each day once, and rbn-ingest refuses a second load; the gap register marks a day partial if it recurs (data_mgmt.gap_register RULE-4) |
| OURS-3 | a negative speed is stored as 0 |  | the source value is lost | speed Int16, kept as sent (2.0.0), with the reload Silver: no rule (fixed-in-bronze): speed is Int16 as sent since the 2.0.0 reload; silver reads a negative speed as unknown (rbn.silver RULE-5) |
| OURS-4 | the DDL calls the truncated frequency "RBN native" |  | RBN's native form has tenths | corrected in src/10 (2.0.0) Silver: no rule (no-silver-consequence): a comment in the DDL; silver reads the values |
| OURS-6 | 2009-02-26 was never loaded and 2009-02-25 is held twice | 11,558 | 20090226.zip carries two CSVs, 20090225.csv (a byte-identical copy of 20090225.zip) and then 20090226.csv. The loader read only the first member, so 2009-02-25 was loaded twice (5,627 rows) and 2009-02-26's 5,931 spots never. | rbn-ingest loads the member named for the zip's own day and counts the other as a reject; the reload applies it Silver: no rule (fixed-in-bronze): the reload holds 2009-02-25 once and 2009-02-26 from its own member (5,627 and 5,931 rows, 2026-12-22) |
| OURS-7 | a spot exactly on a band edge can be put outside the band | 8 | The loader divided the kHz value in floating point, so 5287.2 kHz became 5.287199999... MHz, just below 60 m's lower edge (5.2872 in the WSPR segment table), and band was coded as outside every allocation. 8 spots, on 2021-11-27 and 2026-11-23 among others; the frequency is right. | band is computed from the exact integer Hz (5287200 / 1e6 is exactly 60 m's edge, 5.2872), not from kHz divided in floating point; the reload applies it Silver: no rule (fixed-in-bronze): band is computed from the exact Hz, so a band-edge spot is in its band |
| OURS-8 | the table comment still describes the v1 archive |  | 'RBN bulk archive spots v1 — 2.2B spots, 2009-2026'; found by the bronze re-audit | src/10 says what the table is (this change); the live table takes it with ALTER TABLE rbn.bronze MODIFY COMMENT, or at a reload Silver: no rule (no-silver-consequence): a table comment; silver reads the rows |
| OURS-5 | ham-stats.com publishes its RBN totals from this bronze table |  | published figures come only from gold tables, without station identifiers (the spec's privacy rule) | the totals come from a gold table (#67) Silver: no rule (gold-only): the published totals move to a gold table (#67) |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | station calls with characters no callsign has (a character outside A-Z, 0-9 and /, to 2026-12-17, the final bronze re-audit 2026-12-19 (C14-R1) and scripts/bronze-checks/) from 44 skimmers (de_call), not one. 85,240 hold a space: 85,222 of them a call, a run of two spaces or more, and more characters (71 of them ending '<') from 26 skimmers, most of them from two skimmers in 2016-05 to 08 and on 2021-05-01. The other 1,443 have no space but '<>', a backslash, '<', '+', a tab, '@' or '_'. Examples: 20160510.csv line 50,548 and 20210501.csv line 231,299 (padded, two skimmers); 20220415.csv line 100,708 (plus signs). Silver's junk-call rule also catches calls of the right characters that aren't callsigns: 283 under 3 characters and 138 of letters and slashes only, such as GRID or CQ/DX | dx_call | 86,683 | reject from silver |
| SOURCE-2 | SNR outside -50 to 100 (to 2026-12-17, bronze re-audit 2026-12-19; all above 100, up to 553 (the lowest SNR is -46)) | snr | 38,031 | reject from silver |
| SOURCE-3 | speed above 100, or negative 37,353 above 100 (up to 900); 79 negative (down to -28), kept as sent (OURS-3) | speed | 37,432 | flag in silver; the spot may be real. A negative speed is unknown |
| SOURCE-4 | off-band frequencies (band 3, 4 or 5, to 2026-12-17, bronze re-audit 2026-12-19: 4, 7,717 and 106,559. The 115,256 recorded before was counted before the reload and OURS-7) | band, frequency | 114,280 | reject from silver |
| SOURCE-5 | days RBN never published 11 dates: 2009-10-20 to 23, 2010-06-12, 06-14, 2010-07-01 to 03, 2015-01-05 to 06 |  |  | none; a gap in the record, stated |
| SOURCE-6 | spots RBN repeats within a day (excess over distinct (time, skimmer, station, frequency, SNR), whole table to 2026-12-17, 2026-12-19) the same time, skimmer, station, frequency and SNR more than once, in the daily file itself: the loads hold each day once (OURS-2) |  | 8,676,181 | flag as a repeat in silver |
| SOURCE-7 | 20090224.zip holds 2009-02-23's spots, and 2009-02-24 has none (the bronze re-audit, 2026-12-19 (R1)) 20090223.zip is empty and 20090224.zip's only member is 20090223.csv: 6,028 spots, every one timestamped 2009-02-23, which the table holds as such. No file holds 2009-02-24, so the day is a gap (SOURCE-8). The log records the 6,028 under 20090224.zip |  | 6,028 | none to the data: the spots keep their own times. Reconciliation is by the member's date, so 2009-02-23 is checked against 20090224.zip |
| SOURCE-8 | hours RBN's files hold no spot for (every UTC hour from 2009-02-21 to 2026-12-17, bronze re-audit 2026-12-19 (R2); scripts/bronze-checks/ recounts them) 483 hours in 44 runs: the 11 days of SOURCE-5 (264 hours), 2009-02-24 (SOURCE-7), and 195 hours on 41 days the file covers only in part; in each, the day's CSV itself has no line in those hours. Runs (first hour, consecutive hours): 2009-02-24 00 +24, 2009-02-27 11 +1, 2009-05-12 12 +2, 2009-10-20 00 +113, 2010-02-25 04 +1, 2010-02-25 06 +4, 2010-04-01 13 +3, 2010-05-25 12 +1, 2010-06-11 04 +2, 2010-06-12 00 +31, 2010-06-14 00 +33, 2010-07-01 00 +72, 2011-06-17 04 +1, 2011-07-04 21 +1, 2011-10-16 22 +1, 2011-10-22 23 +5, 2011-11-14 09 +1, 2012-04-09 16 +3, 2013-02-28 05 +4, 2014-11-10 04 +9, 2014-11-11 04 +10, 2014-11-12 04 +10, 2014-12-27 01 +2, 2015-01-05 00 +48, 2015-01-07 23 +1, 2015-03-11 05 +6, 2016-01-06 05 +5, 2016-06-10 09 +4, 2016-07-04 22 +1, 2017-11-15 06 +5, 2018-02-10 20 +3, 2018-02-11 00 +1, 2018-02-14 21 +13, 2018-05-06 06 +28, 2018-06-27 11 +3, 2019-03-12 12 +3, 2019-03-12 17 +1, 2019-03-12 19 +1, 2019-11-25 00 +11, 2019-11-26 13 +2, 2020-07-28 14 +1, 2021-01-09 16 +1, 2023-09-18 14 +9, 2024-12-03 04 +2 |  | 0 | none: a gap in the record, stated; silver reads it as no observation |

### Freshness

- **Expected lag:** 1 day: RBN publishes each day's file the next day; rbn-download fetches it at 16:00 UTC and rbn-ingest loads it at 16:30
- **Settle:** Final on load (window 0). Measured 2026-12-16: 31 days fetched again (one per year 2009-2025, and 2026-12-01 to 12-14) were identical by content to what was loaded, no line added or removed. Rechecked for 2026-12-01 to 12-14 on 2026-12-23.
- **Check:** from 17:00 UTC the newest spot is from yesterday; before then, from yesterday or the day before (the bronze audit, C14-03, checked at 06:00 against the after-16:30 rule)

### Reconciliation

- Against **the daily files:** every source date equals this table on every column but frequency; 2009-02-23 is in 20090224.zip (SOURCE-7)
- Against **rbn.ingest_log:** rows per day equal the logged row count for that day's file, except 2009-02-23 and 24 (SOURCE-7); the table's rows equal the log's sum

### Published

Not published under the spec's rule. Today ham-stats.com counts this table for its RBN totals (OURS-5).

## `rbn.dxpedition_paths`

**Layer:** silver · **Status:** active · **Changed in:** 1.0.0

RBN spots of DXpedition callsigns inside their operating windows, one row per spot, with the entity's grid and the skimmer's grid attached. About 3.9 million rows. Built by matching rbn.bronze against the DXpedition catalogue.

### Derived from

- Tables: `rbn.bronze`, `dxpedition.catalog`, `wspr.callsign_grid`

**Reproducible:** yes, from those tables (the solar step that follows is broken; see rbn.dxpedition_signatures)

### Writer

ionis-core scripts/populate_dxpedition_paths.sh (its first step), run by hand

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `populate_dxpedition_paths.sh` | IONIS-AI/ionis-core | rbn.bronze, dxpedition.catalog, wspr.callsign_grid | no |

### Consumers

| Consumer | Use |
|---|---|
| rbn.dxpedition_signatures | its only input |
| service-intelligence | monitoring |

### Storage

MergeTree, partitioned by `toYYYYMM(timestamp)`, ordered by `(timestamp, band, dx_call)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `timestamp` | DateTime | UTC | spot time | inside the DXpedition's window |  |  |
| `dx_call` | String |  | the DXpedition callsign | one the catalogue lists |  |  |
| `dx_entity` | String |  | its DXCC entity | one the catalogue lists |  |  |
| `dx_grid` | String |  | the entity's grid from the catalogue, not the station's own | Maidenhead 4 or 6 |  |  |
| `skimmer_call` | String |  | the skimmer | present |  |  |
| `skimmer_grid` | String |  | the skimmer's square, from wspr.callsign_grid | Maidenhead 4 |  |  |
| `band` | Int32 |  | IONIS band code | 102-111 |  |  |
| `frequency` | UInt32 | kHz | frequency in whole kHz, as rbn.bronze | 1800 to 30000 |  |  |
| `snr` | Int16 | dB | skimmer SNR | -50 to 100 |  |  |
| `tx_mode` | LowCardinality(String) |  | mode as RBN sends it | a mode RBN sends |  |  |
| `source_type` | LowCardinality(String) |  | marks the rows as derived | rbn-dxpedition-synthesis |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | no HF or SNR filter | 436 | 213 rows off HF, 179 frequencies outside 1.8-30 MHz, 44 SNRs outside -50 to 100: bronze's garbage passes through | build from rbn.silver |
| OURS-2 | skimmer squares come from wspr.callsign_grid |  | inheriting its contest-log grids and its latest-seen locator (wspr.callsign_grid OURS-1, OURS-3) | measured positions only: read wspr.callsign_square's grid_4, with its top_share, once that is built; covered by the rule that moves this table's build |
| OURS-3 | no guard against rbn.bronze's triple load |  | built with no date limit; no row falls in 2026-01-01 to 02-18 today, but a rebuild after a DXpedition in a duplicated window would count it up to three times (rbn.bronze OURS-2) | fix rbn.bronze OURS-2; build from silver |

### Freshness

- **Expected lag:** none; rebuilt by hand
- **Check:** none

### Reconciliation

- Against **rbn.bronze:** every row matches a bronze spot of a catalogued callsign inside its window

### Published

Not published itself; its signatures are.

## `rbn.silver`

**Layer:** silver · **Status:** planned · **Changed in:** 6.0.0

Every RBN spot that's a real observation, one row per spot, cleaned and flagged but never aggregated: the input to every RBN signature and to the DXpedition paths. Not built yet. RBN sends no positions, so a station's square is attached only where WSPR measured it; no grid is invented. An RBN spot without both squares has no path, so it gives a model SNR by band and time only: about 2.7% of spots had both on 2025-06-01 (7,383 of 275,249). SNR is RBN's own measure, never pooled with WSPR's or PSK Reporter's without its own normalisation. RBN records only decodes, so it makes no trials.

### Planned (not built yet)

The fix package builds to this:

- one row per spot; aggregation happens only in gold
- the NCDXF/IARU beacons and their sites, from NCDXF's beacon locations page (www.ncdxf.org/beacon/beaconlocations.html, read 2026-12-22), the 4-character square of each published locator: 4U1UN FN30, VE8AT CP38, W6WX CM97, KH6RS BL10, ZL6B RE78, VK6RBP OF87, JA2IGY PM84, RR9O NO14, VR2B OL72, 4S7B MJ96, ZS6DN KG33, 5Z4B KI88, 4X6TU KM72, OH2B KP20, CS3B IM12, LU4AA GF05, OA4B FH17, YV5B FK60. Their 3-minute rotation is a schedule a run can test against (DC5, M2), not silver's
- rejects in rule order: a row two rules reject belongs to the first; bronze rows of the days built = silver rows + rejected rows, per rule; RULE-2's per-field counts are diagnostics, outside that sum

### Derived from

- Tables: `rbn.bronze`, `data_mgmt.gap_register`, `wspr.callsign_square`, `dxpedition.catalog`

**Reproducible:** yes; rebuilt from bronze, the register build and the versions of wspr.callsign_square and the catalogue it names

### Writer

one curation program, built to these rules, from bronze only

### Consumers

| Consumer | Use |
|---|---|
| RBN signature builds (v2) | the only input to rbn.signatures |
| rbn.dxpedition_paths | its rows: rbn.silver's spots with is_dxpedition set (RULE-8) |
| IONIS model training (V28) | spot-level skimmer SNR (E2 Tier B), with wspr.path_geometry's geometry where both squares are measured |

### Storage

MergeTree, partitioned by `toYYYYMM(timestamp)`, ordered by `(timestamp, band, dx_call)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `timestamp` | DateTime | UTC | spot time | 2009-02-21 to now |  |  |
| `skimmer_call` | String |  | the skimmer, rbn.bronze de_call as sent | passes RULE-2 |  |  |
| `dx_call` | String |  | the spotted station, as sent | passes RULE-2 |  |  |
| `band` | Int32 |  | IONIS band code | an amateur band (RULE-4) |  |  |
| `frequency_hz` | UInt64 | Hz | frequency as RBN sent it, a tenth of a kHz or finer (rbn.bronze frequency) | inside the band |  |  |
| `tx_mode` | LowCardinality(String) |  | mode as RBN sends it | CW, RTTY, PSK31 and others | RBN sent no mode (before 2011) |  |
| `spot_type` | LowCardinality(String) |  | what the skimmer heard | CQ, BEACON, DX or NCDXF B |  |  |
| `snr` | Int16 | dB | skimmer SNR, RBN's own measure (RULE-3) | -50 to 100 |  |  |
| `speed` | Nullable(Int16) |  | CW wpm or RTTY baud, as sent (RULE-5) | 1 and up | 0 or negative as sent: absent or unknown |  |
| `speed_suspect` | Bool |  | speed above 100 (RULE-5) | true or false |  |  |
| `is_repeat` | Bool |  | a repeat of another row in RBN's own file (RULE-6) | true or false |  |  |
| `skimmer_grid` | Nullable(FixedString(4)) |  | the skimmer's square where WSPR measured it (RULE-7, ADR 0006) | Maidenhead square, AA00 to RR99 | no measured position |  |
| `skimmer_grid_share` | Nullable(Float32) |  | wspr.callsign_square top_share for skimmer_grid: how much of its WSPR life the square holds | above 0 to 1 | skimmer_grid is NULL |  |
| `dx_grid` | Nullable(FixedString(4)) |  | the spotted station's square where WSPR measured it (RULE-7) | Maidenhead square, AA00 to RR99 | no measured position |  |
| `dx_grid_share` | Nullable(Float32) |  | wspr.callsign_square top_share for dx_grid | above 0 to 1 | dx_grid is NULL, or an NCDXF beacon's published site |  |
| `is_ncdxf` | Bool |  | an NCDXF/IARU beacon spot: spot_type 'NCDXF B' and one of the 18 beacons (RULE-7) | true or false |  |  |
| `is_dxpedition` | Bool |  | dx_call is a catalogued DXpedition callsign and the spot is inside its window (RULE-8) | true or false |  |  |

### Silver rules

| Id | Rule | Covers | Output | Test | Credit | Status |
|---|---|---|---|---|---|---|
| RULE-1 | **a day is built only when the register shows it whole.** rbn.silver builds a UTC day from rbn.bronze only when the gap register build it names marks feed rbn observed or gap for every hour of the day, never partial (data_mgmt.gap_register RULE-4: a day whose bronze rows don't equal its file's own count, such as a load held twice). A partial day is left out and counted, and rebuilt when it reconciles. Hours that are gaps hold no spot and make no row: no observation, never a closed band. The register, wspr.callsign_square and the catalogue come first | rbn.bronze SOURCE-8 | order | fixtures: a reconciled day is built; a day the register marks partial is left out and counted; a day with gap hours is built with its other hours |  | settled |
| RULE-2 | **junk callsigns rejected.** A spot is rejected when its skimmer_call or dx_call isn't a callsign: a character outside A-Z, 0-9 and '/' (a space, '<', '+', a tab and the rest of SOURCE-1), fewer than 3 characters, or no digit (letters and slashes only, such as GRID or CQ/DX). A skimmer may end in '-' and digits, RBN's mark of a second skimmer at one station: the checks apply to the name before it, and the name is kept whole. Counted per call field | rbn.bronze SOURCE-1 | reject | fixtures: a dx_call with two spaces is rejected; 'CQ/DX' is rejected; 'K1' is rejected; skimmer 'KM3T-2' is kept; 'VP2V/SP9X' is kept |  | settled |
| RULE-3 | **SNR outside -50 to 100 rejected.** A spot whose snr is outside -50 to 100 dB is rejected and counted (SOURCE-2: all above 100, up to 553). The skimmer's SNR is its own measure, kept as sent inside the range | rbn.bronze SOURCE-2 | reject | fixtures: snr 101 is rejected; snr 100 is kept; snr -50 is kept |  | settled |
| RULE-4 | **off-band spots rejected.** A spot whose band is 3, 4 or 5 (outside every amateur band, from the exact Hz, SOURCE-4) is rejected and counted. A spot exactly on a band edge is in the band | rbn.bronze SOURCE-4 | reject | fixtures: band 5 is rejected; 5287.2 kHz (60 m's lower edge) is kept |  | settled |
| RULE-5 | **speed kept, absent or impossible speeds marked.** speed is NULL where bronze holds 0 (absent) or a negative value (unknown, SOURCE-3); otherwise kept as sent. speed_suspect is set above 100 wpm or baud: the spot may be real, the speed unlikely. The spot is kept either way | rbn.bronze SOURCE-3 | flag | fixtures: speed 120 is kept with speed_suspect; speed 30 is not; speed -4 gives NULL; speed 0 gives NULL |  | settled |
| RULE-6 | **RBN's own repeats flagged, one kept.** Rows of one day sharing timestamp, skimmer_call, dx_call, frequency_hz and snr are one spot sent more than once in RBN's file (SOURCE-6). One is kept unflagged, the lowest by spot_type, tx_mode and speed (NULL last); every other has is_repeat set. The rows stay; a count of spots leaves the repeats out. Conservation: rows = unflagged + repeats, by the key | rbn.bronze SOURCE-6 | flag | fixtures: two rows equal on the five fields give one flagged; equal but for snr, none flagged; equal on the five but for speed, the one with the lower speed kept |  | settled |
| RULE-7 | **positions only where measured.** A station's square is wspr.callsign_square's grid_4 for the same callsign, with its top_share; a skimmer is looked up by its base name, without the '-N' suffix. An NCDXF/IARU beacon is the exception: is_ncdxf is set where spot_type is 'NCDXF B' and dx_call is one of the 18 beacons, and dx_grid is then the beacon's published site from the list in planned (share NULL); a plain 'BEACON' spot gets no special position. A callsign WSPR never measured has NULL: no grid is invented, never a DXCC entity's or the catalogue's entity grid (dxpedition.catalog OURS-3), never a contest log's. A reader judges a station that moved by the share, and by square_count in wspr.callsign_square. Where both squares are present, the path's geometry is wspr.path_geometry's, by the two squares (this table's pairs are added to it when it is built), never a column here (README.md, "Silver stores observations") | dxpedition.catalog OURS-3, rbn.dxpedition_paths OURS-2 | column | fixtures: a skimmer and station both in wspr.callsign_square get both squares; KM3T-2 takes KM3T's square; a station WSPR never measured has NULL dx_grid; a DXpedition call never gets the catalogue's grid; an NCDXF B spot of 4X6TU gets KM72 and is_ncdxf; a BEACON spot of 4X6TU gets neither |  | settled |
| RULE-8 | **DXpedition spots flagged, and the paths built from silver.** is_dxpedition is set where dx_call is a dxpedition.catalog callsign and timestamp is inside that callsign's [start_ts, end_ts]. rbn.dxpedition_paths is these rows of rbn.silver on HF (bands 102 to 111), never a separate pass over bronze: they pass silver's rejects and the HF limit (rbn.dxpedition_paths OURS-1), hold each day once (OURS-3) and take silver's measured squares (RULE-7), NULL where unmeasured. It keeps rbn.silver's columns and adds the catalogue's entity; its current schema (whole kHz, the entity's grid) retires with its build. A 6 m spot stays in silver, flagged, and is no path | rbn.dxpedition_paths OURS-1, rbn.dxpedition_paths OURS-3 | flag | fixtures: E51M inside 2012-03-28 04:11 to 04-10 10:00 is flagged; one second after the end is not; a 6 m spot inside the window is flagged and is no path |  | settled |

### Freshness

- **Expected lag:** as rbn.bronze, plus the curation run
- **Check:** every day the register marks whole is built, from the current bronze (RULE-1); a new wspr.callsign_square or catalogue version rebuilds every day, so an incremental build equals a full one

### Reconciliation

- Against **rbn.bronze:** for every day built, silver rows plus rejected rows (per rule) equal bronze rows; days left out are counted (RULE-1)

### Published

Not published itself.

## `rbn.dxpedition_signatures`

**Layer:** gold · **Status:** active · **Changed in:** 1.1.0

Signatures of DXpedition paths: the RBN spots in rbn.dxpedition_paths, reduced the same way as rbn.signatures, with a floor of 5 spots. About 260,000 rows from rare and remote entities that WSPR barely covers. The V22 model's RBN input, and published as the DXpedition signatures dataset (v1.0).

**Open:** as rbn.signatures, the build script can't run against solar.silver

### Planned (not built yet)

The fix package builds to this:

- built from rbn.silver, never from bronze
- same-square cells (groundwave) flagged, not dropped (decided 2026-12-10)
- per signature: distinct transmitters, distinct skimmers, the top station's share, a coverage count
- privacy exemption for the transmitter (decided 2026-12-10): a DXpedition is a publicly announced group operation whose purpose is to be heard, so the expedition is published by name. A DXpedition publishes its own call and grid. We publish that, and the grids the network heard it in. Receivers appear only as grids, and each cell needs ≥ 3 distinct receivers. Never published: individual QSO logs (Club Log uploads etc.), which are the operators' own records.
- cells with fewer than 3 distinct receivers are dropped or merged, and counted (the transmitter rule does not apply)
- station squares from measured positions only; contest-log grids and invented subsquares never used (wspr.callsign_grid OURS-1)
- avg_sfi NULL, not 0, when no solar row matches; built on solar.silver's burst-screened flux
- RBN SNR kept as its own measure, never pooled with WSPR SNR without its own normalisation
- reliability dropped or replaced: RBN has no not-heard record

### Derived from

- Tables: `rbn.dxpedition_paths`, `solar.bronze (retired)`

**Reproducible:** no; its solar input is retired and the build script is broken

### Writer

ionis-core scripts/populate_dxpedition_paths.sh (its second step), run by hand

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `populate_dxpedition_paths.sh` | IONIS-AI/ionis-core | rbn.dxpedition_paths, solar | no |

### Consumers

| Consumer | Use |
|---|---|
| IONIS model training | the RBN input of V22 (upsampled) |
| DXpedition signatures dataset | published as dxpedition-signatures (v1.0) |
| ham-stats.com | signature counts by band |

### Storage

MergeTree, partitioned by `none`, ordered by `(band, hour, tx_grid_4, rx_grid_4)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `tx_grid_4` | FixedString(4) |  | the spotted station's square, from wspr.callsign_grid | field A-R, square 0-9 |  |  |
| `rx_grid_4` | FixedString(4) |  | the skimmer's square, from wspr.callsign_grid | field A-R, square 0-9 |  |  |
| `band` | Int32 |  | IONIS band code | 102-111 (160 m to 10 m) |  |  |
| `hour` | UInt8 | UTC | hour of day | 0-23 |  |  |
| `month` | UInt8 |  | month of year | 1-12 |  |  |
| `median_snr` | Float32 | dB | median skimmer SNR (RBN's measure, not WSPR's) | -20 to 80 |  |  |
| `spot_count` | UInt32 |  | spots in the bucket | 5 or more |  |  |
| `snr_std` | Float32 | dB | SNR standard deviation | 0 to 50 |  |  |
| `reliability` | Float32 |  | always 1: RBN records only decodes, so there is no not-heard count | 1 |  |  |
| `avg_sfi` | Float32 | solar flux units | mean raw DRAO 10.7 cm flux per 3-hour slot, from the former solar.bronze | 50 to 400 | 0: the solar join missed (OURS) |  |
| `avg_kp` | Float32 |  | mean planetary Kp | 0 to 9 |  |  |
| `avg_distance` | UInt32 | km | mean distance between the two square centres | 0 to 20038 | 0: both stations in the same square |  |
| `avg_azimuth` | UInt16 | degrees | bearing between the two square centres | 0 to 359 |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | a missed solar join becomes avg_sfi 0 | 10 |  | NULL, built on solar.silver |
| OURS-2 | avg_distance beyond the possible | 93 | outside 1 to 20,038 km | compute from the square centres; reject an invalid square |
| OURS-3 | the DXpedition's square is the entity's, not the station's |  | one grid per DXCC entity from the catalogue; for a large entity the real position may be squares away | the operating location where the catalogue knows it, flagged where it's the entity's |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | avg_sfi outside 50-400 | avg_sfi | 139 | v2 uses solar.silver's curated flux |

### Freshness

- **Expected lag:** none; rebuilt for each release
- **Check:** none

### Reconciliation

- Against **rbn.dxpedition_paths:** spot_count summed per band equals the paths that pass the build's filters

### Published

| Figure | Where | Conforms to | Meaning | Query |
|---|---|---|---|---|
| dxpedition-signatures (v1.0) | Hugging Face, SourceForge | none: v1.0 predates the spec | this table as built for v1.0, defects above included | `SELECT * FROM rbn.dxpedition_signatures` |

**Privacy of dxpedition-signatures (v1.0):** v1.0: no station identifier. From v2, the DXpedition exemption: A DXpedition publishes its own call and grid. We publish that, and the grids the network heard it in. Receivers appear only as grids, and each cell needs ≥ 3 distinct receivers. Never published: individual QSO logs (Club Log uploads etc.), which are the operators' own records.

## `rbn.signatures`

**Layer:** gold · **Status:** active · **Changed in:** 1.1.0

RBN propagation signatures: every transmitter square, skimmer square, HF band, UTC hour and month with at least 3 CW, RTTY or PSK31 spots from 2009 to 2025, reduced to the median skimmer SNR and the solar conditions. About 67.3 million rows. Published as the RBN signatures dataset (v1.0); earlier model versions trained on it (V22 did not).

**Open:** The build script was repointed to solar.silver but still asks for columns silver doesn't have, so it fails at its first check and the table can't be rebuilt as it stands.

### Planned (not built yet)

The fix package builds to this:

- built from rbn.silver, never from bronze
- same-square cells (groundwave) flagged, not dropped (decided 2026-12-10)
- per signature: distinct transmitters, distinct skimmers, the top station's share, a coverage count
- no station identifier of any kind in anything published, plain or hashed (the GDPR statement: a pseudonym is still personal data). Station ids stay in silver and internal, unpublished training extracts
- at least 3 distinct transmitting stations per published cell; cells below that are dropped or merged, and counted
- station squares from measured positions only; contest-log grids and invented subsquares never used (wspr.callsign_grid OURS-1)
- avg_sfi NULL, not 0, when no solar row matches; built on solar.silver's burst-screened flux
- RBN SNR kept as its own measure, never pooled with WSPR SNR without its own normalisation
- reliability dropped or replaced: RBN has no not-heard record

### Derived from

- Tables: `rbn.bronze`, `wspr.callsign_grid`, `solar.bronze (retired)`

**Reproducible:** no; its solar input is retired and the build script is broken (open)

### Writer

ionis-core scripts/populate_rbn_signatures.sh, run by hand for each release

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `populate_rbn_signatures.sh` | IONIS-AI/ionis-core | rbn.bronze, wspr.callsign_grid, solar | no |

### Consumers

| Consumer | Use |
|---|---|
| RBN signatures dataset | published as rbn-signatures (v1.0) |
| ham-stats.com | signature counts by band |
| IONIS model training | earlier versions (the 'RBN full' sample); not V22 |

### Storage

MergeTree, partitioned by `none`, ordered by `(band, hour, tx_grid_4, rx_grid_4)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `tx_grid_4` | FixedString(4) |  | the spotted station's square, from wspr.callsign_grid | field A-R, square 0-9 |  |  |
| `rx_grid_4` | FixedString(4) |  | the skimmer's square, from wspr.callsign_grid | field A-R, square 0-9 |  |  |
| `band` | Int32 |  | IONIS band code | 102-111 (160 m to 10 m) |  |  |
| `hour` | UInt8 | UTC | hour of day | 0-23 |  |  |
| `month` | UInt8 |  | month of year | 1-12 |  |  |
| `median_snr` | Float32 | dB | median skimmer SNR (RBN's measure, not WSPR's) | -20 to 80 |  |  |
| `spot_count` | UInt32 |  | spots in the bucket | 3 or more |  |  |
| `snr_std` | Float32 | dB | SNR standard deviation | 0 to 50 |  |  |
| `reliability` | Float32 |  | always 1: RBN records only decodes, so there is no not-heard count | 1 |  |  |
| `avg_sfi` | Float32 | solar flux units | mean raw DRAO 10.7 cm flux per 3-hour slot, from the former solar.bronze | 50 to 400 | 0: the solar join missed (OURS) |  |
| `avg_kp` | Float32 |  | mean planetary Kp | 0 to 9 |  |  |
| `avg_distance` | UInt32 | km | mean distance between the two square centres | 0 to 20038 | 0: both stations in the same square |  |
| `avg_azimuth` | UInt16 | degrees | bearing between the two square centres | 0 to 359 |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | a missed solar join becomes avg_sfi 0 | 14,179 |  | NULL, built on solar.silver |
| OURS-2 | no distance floor and no record of why | 145,003 | cells with both stations in the same square; WSPR's build drops paths under 500 km. Decided 2026-12-10: flag, don't drop | a same-square flag in v2 |
| OURS-3 | station squares come from wspr.callsign_grid |  | so they inherit its contest-log grids and invented 'MM' subsquares (wspr.callsign_grid OURS-1); stations with no WSPR or contest grid are left out | measured positions only; say how many spots are dropped for want of a square |
| OURS-4 | the build script can't run |  | it asks solar.silver for date and observed_flux, which silver doesn't have | rewrite against solar.silver |
| OURS-5 | 2026-01 to 02 triple load is outside the build |  | the build stops at 2026-01-01, so rbn.bronze OURS-2 doesn't reach it; a rebuild past that date must wait for the fix | fix rbn.bronze OURS-2 first |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | avg_sfi outside 50-400 (up to 938.6) raw DRAO burst readings, as in wspr.signatures_v2_terrestrial SOURCE-1 | avg_sfi | 37,025 | v2 uses solar.silver's curated flux |

### Freshness

- **Expected lag:** none; rebuilt for each release
- **Check:** none

### Reconciliation

- Against **rbn.bronze:** spot_count summed per band equals the bronze spots that pass the build's filters and have both squares

### Published

| Figure | Where | Conforms to | Meaning | Query |
|---|---|---|---|---|
| rbn-signatures (v1.0) | SourceForge | none: v1.0 predates the spec | this table as built for v1.0, defects above included | `SELECT * FROM rbn.signatures` |

**Privacy of rbn-signatures (v1.0):** anonymised in part: no station identifier. The 3-station rule applies from v2; v1.0 cells need 3 spots, not stations

## `rbn.ingest_log`

**Layer:** meta · **Status:** active · **Changed in:** 1.2.0

The load log for rbn.bronze, one row per daily file loaded, so a file isn't loaded twice.

### Derived from


**Reproducible:** no; it records loads as they happen

### Writer

rbn-ingest

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `rbn-ingest` | IONIS-AI/ionis-apps | the daily files | yes |

### Consumers

| Consumer | Use |
|---|---|
| rbn-ingest | skips files already loaded |
| service-intelligence | load monitoring |

### Storage

ReplacingMergeTree, partitioned by `none`, ordered by `(file_path)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `file_path` | String |  | the daily file | YYYY/YYYYMMDD.zip |  |  |
| `file_size` | UInt64 | bytes | its size when loaded | positive |  |  |
| `rows_read` | Nullable(UInt64) |  | rows read from the file: row_count + the sum of rejects | at least row_count | NULL: not measured (a loader that does not record reconciliation yet, or a load before spec 1.2.0) |  |
| `row_count` | UInt64 |  | rows loaded | 0 or more | 0: primed, recorded as loaded without a load (files loaded before the log existed) |  |
| `rejects` | Map(String, UInt64) |  | rows not loaded, by reason (e.g. 'frequency negative') | reason to a positive count | empty: nothing rejected |  |
| `loaded_at` | DateTime | UTC | when it was loaded | not in the future |  |  |
| `elapsed_ms` | UInt32 | ms | how long the load took | under 10 minutes |  |  |
| `hostname` | LowCardinality(String) |  | the loading machine | present |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | a reload replaces the record of the earlier load |  | one row per file, so the triple load of 2026-01 to 02 (rbn.bronze OURS-2) left no trace | rbn-ingest refuses a file the table already holds without a record; a reload builds its own log beside this one and replaces it whole |
| OURS-2 | primed rows carry no row count | 6,147 | every primed date's rows are in bronze and equal the file, so nothing is missing; the log just can't reconcile them | the reload logs every file with real counts |

### Freshness

- **Expected lag:** as rbn.bronze
- **Check:** none

### Reconciliation

- Against **the file itself:** rows_read = row_count + the sum of rejects, for every file with rows_read; the loader refuses to record a file whose numbers do not add up

### Published

Not published.

## `solar.dscovr`

**Layer:** bronze · **Status:** active · **Changed in:** 6.0.0

NOAA SWPC's real-time solar wind, one row per minute: the interplanetary magnetic field and the plasma speed, density and temperature, from whichever spacecraft at L1 is active (DSCOVR, ACE or SOLAR-1). About 340,000 rows. Published as the DSCOVR dataset (v1.0).

### Derived from

- **NOAA SWPC real-time solar wind feeds:** the 1-minute JSON feeds, polled. Kept: every poll from 2026-12-11 00:00, unaltered, in the raw folder's dscovr-rtsw/YYYY/MM/DD/ (a mag and a plasma file a poll); before then only the rows.

**Reproducible:** from 2026-12-11 yes, from the kept polls (the bronze re-audit matched all 13,276 minutes from 2026-12-10 00:00 to the cutoff); before then no: the feed covers only the last day

### Writer

ionis-apps dscovr-ingest

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `dscovr-ingest` | IONIS-AI/ionis-apps | SWPC real-time feeds | yes |

### Consumers

| Consumer | Use |
|---|---|
| ham-stats.com | the solar-wind panel |
| DSCOVR dataset | published as dscovr (v1.0) |
| service-intelligence and the daily health check | monitoring |

### Storage

ReplacingMergeTree(updated_at), partitioned by `none`, ordered by `(date, time)`. one row per minute survives a merge, the latest updated_at. Read with FINAL.

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `date` | Date32 |  | date part of time | equals toDate(time) |  |  |
| `time` | DateTime | UTC | minute, UTC | on a whole minute |  |  |
| `bz_gsm` | Nullable(Float32) | nT | IMF component, nT | within ±200 nT | NULL: missing (a 0 before 2026-09-24, OURS-1) |  |
| `bt` | Nullable(Float32) | nT | IMF magnitude, nT | 0-200 nT | NULL: missing (a 0 before 2026-09-24, OURS-1) |  |
| `bx_gsm` | Nullable(Float32) | nT | IMF component, nT | within ±200 nT | NULL: missing (a 0 before 2026-09-24, OURS-1) |  |
| `by_gsm` | Nullable(Float32) | nT | IMF component, nT | within ±200 nT | NULL: missing (a 0 before 2026-09-24, OURS-1) |  |
| `speed` | Nullable(Float32) | km/s | solar wind bulk speed, km/s | 200 to 2000 | NULL: missing (a 0 before 2026-09-24, OURS-1) |  |
| `density` | Nullable(Float32) | per cm³ | proton density, cm^-3 | 0 to 200 | NULL: missing (a 0 before 2026-09-24, OURS-1) |  |
| `temperature` | Nullable(Float32) | K | proton temperature, K | 1e3 to 1e8 | NULL: missing (a 0 before 2026-09-24, OURS-1) |  |
| `source_file` | LowCardinality(String) |  | feed and spacecraft | a known feed |  |  |
| `updated_at` | DateTime |  | ReplacingMergeTree version key | not before the minute it describes |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | 0 stored for missing before 2026-09-24 | 12,510 | dscovr-ingest 4.3.2 and earlier wrote the feed's null as 0 into a column that couldn't hold NULL; 4.4.0 (installed 2026-09-24 05:24:57 UTC) stores NULL. Rows written before then (measured 2026-12-16), 2026-02-14 to 2026-09-23: speed 7,046, density 6,430 and temperature 7,631 zeros; Bt 4,947 zeros, each with all three components 0. A Bz of 0 with Bt above 0 is a reading, not this | dscovr-ingest -null-false-zeros (ionis-apps) restores NULL where the feed sent null: each plasma 0, and Bt with its components where all four are 0. The rows as they were are kept first in the raw folder's history/ (Parquet, SHA-256). The NCEI archive is not written into this table: it stays in solar.dscovr_f1m_bronze and solar.dscovr_m1m_bronze, and differs from this feed (see reconciliation); a combined series is an open item Silver: no rule (fixed-in-bronze): no zero of this kind remains before 2026-09-24 05:25 (checked 2026-12-22) |
| OURS-2 | 66 days with no solar wind |  | 2026-07-01 to 2026-09-04: the old feed's last row is 2026-06-30, the new feed's first 2026-09-05, and the NCEI archive ends 2026-06-29; no table holds them. NOAA retired its /products/solar-wind/ feed (mag-7-day.json and plasma-7-day.json returned 404) and dscovr-ingest failed every 15 minutes from 2026-06-30 until it moved to the RTSW endpoints on 2026-09-05 (ionis-apps 4.0.4); the failure went unseen because the fleet health check was down too. The RTSW endpoints keep about 24 hours, so the gap cannot be fetched again from them | fill from NCEI when it publishes them; until then a stated gap |
| OURS-3 | the feed's responses weren't kept before 2026-12-11 |  | nothing to rebuild a row before then from | applied: dscovr-ingest keeps each response as received before parsing it, from 2026-12-11 00:00 (the raw layer) Silver: no rule (no-silver-consequence): silver reads the rows bronze holds; the kept responses only make them rebuildable |
| OURS-4 | published from bronze: the v1.0 dscovr dataset (SourceForge) and ham-stats.com's solar-wind panel |  | published figures come only from gold tables, without station identifiers (the spec's privacy rule) | publish from a gold table built on solar.silver; v1.0 stays as published Silver: no rule (gold-only): published figures come from gold; silver is never published |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-2 | hours the feed carried no minute for (every UTC hour from 2026-02-14 23:00 to 2026-12-18 00:00 (the feed revises its last day), on FINAL, by the bronze re-audit (D1) and scripts/bronze-checks/) 1,632 whole hours: OURS-2's 1,603 (2026-06-30 19:00 to 09-05 14:59) and 29 more in 13 runs. Also 966 hours that hold some minutes but not all 60, 5,680 minutes missing in them. Runs (first hour, consecutive hours): 2026-03-09 23 +2, 2026-06-12 05 +5, 2026-06-13 05 +5, 2026-06-14 05 +2, 2026-06-14 09 +1, 2026-06-15 05 +1, 2026-06-25 05 +4, 2026-06-30 19 +1603, 2026-09-10 21 +1, 2026-09-25 03 +1, 2026-09-25 08 +1, 2026-09-25 11 +1, 2026-10-31 18 +3, 2026-12-07 02 +2. The cause is not established. The feed holds about a day and is polled every 15 minutes, so losing an hour takes a day of failed polls, and the run log from 2026-12-10 shows no failure longer than one poll; before 2026-12-11 no poll was kept to say what the feed held |  | 0 | none: a gap is no observation, never a quiet solar wind; silver marks it |
| SOURCE-3 | minutes with a measurement missing (on FINAL, to 2026-12-18 00:00 (the feed revises its last day), the bronze re-audit (D2) and scripts/bronze-checks/) The feed sends null where a reading is missing: the magnetic field (all four together) on 6,930 minutes, speed 15,611, density 14,995, temperature 16,196. On 68 minutes nothing at all: one of the old feed's (2026-03-09 22:52) and 67 of SOLAR-1's | bt, bx_gsm, by_gsm, bz_gsm, speed, density, temperature | 68 | a NULL is missing; a row with nothing is a minute with no observation |
| SOURCE-4 | the components' magnitude above Bt (on FINAL, to 2026-12-18 00:00, the bronze re-audit (D3) and scripts/bronze-checks/) sqrt(Bx² + By² + Bz²) exceeds Bt by more than 0.02 nT on 1,124 minutes, by more than 0.1 on 31, up to 1.918 nT (2026-10-10 15:33). Averaged over the same samples the vector's magnitude cannot exceed the average magnitude, so NOAA's minute values for the two come from different samples or processing. No single component exceeds Bt | bt, bx_gsm, by_gsm, bz_gsm | 1,124 | silver uses Bt as sent and never derives a magnitude from the components |
| SOURCE-5 | two polls padded with NUL bytes The magnetometer responses of 2026-12-15 20:45 and 2026-12-18 11:30 ended in 851 and 874 NUL bytes after the JSON, as received (the run log counts them in the body's bytes, and the kept files hold them). JSON parsing refused them, so those runs inserted nothing; the next poll, 15 minutes later, carried the same minutes, and no minute was lost (the re-audit's D4 match) |  | 0 | a replay of a kept poll strips trailing NUL bytes before parsing; nothing else changes Silver: no rule (replay): no minute was lost, and a replay strips the bytes |
| SOURCE-1 | two spacecraft for one minute before a merge both rows exist; one is kept, by updated_at |  | 12,832 | read with FINAL; record which spacecraft (solar.silver RULE-4) |
| SOURCE-6 | the real-time density reads about a quarter of an independent measurement (2026-12-22, hourly medians against OMNI's 1-minute data (NASA SPDF, from the Wind spacecraft), March 2026: density 0.23 times OMNI's (log correlation 0.61, 731 hours), while speed is 1.001 and Bt 0.986 times; NCEI's archived DSCOVR density for the same hours is 1.29 times OMNI's) Monthly medians of this feed's density run 1.2 to 4.9 cm⁻³ from 2026-02 to 2026-12, on both feeds and all three spacecraft, against 6 to 10 in the NCEI archive to 2026-06. Speed and the field agree with OMNI, so the timing and the spacecraft do; the density alone is low. One month gives no calibration, so none is applied | density |  | kept as sent under its source, never pooled with the archive's; V28 reads density from the archive only (solar.silver RULE-4) |

### Freshness

- **Expected lag:** up to one poll: dscovr-ingest polls NOAA's real-time feed every 15 minutes, and NOAA's newest minute is already a few minutes old when polled, so just before a poll the newest minute is about 18 minutes old
- **Check:** the newest minute is under 25 minutes old: one poll interval, NOAA's lag and the run. One missed poll fails it. (The bronze audit, C14-07, found 993 s against the old 900 s check, at 06:13:33 just before the 06:15 poll, which brought it to 204 s.)

### Reconciliation

- Against **solar.dscovr_m1m_bronze and dscovr_f1m_bronze:** where they overlap, minute by minute. Checked for 2026-03-01 00:00 to 03-31 00:00 inclusive (29,094 minutes with a speed in both, NCEI overall_quality 0; the whole of 03-31 gives 30,352): speed r 0.914, median difference -5 km/s; proton density r 0.63, median ratio this feed / NCEI 0.18 (NCEI about 5.5 times higher); Bz mean \|difference\| 1.82 nT on all of March in the magnetic table, 1.79 on the minutes this feed holds where both NCEI tables (m1m and f1m) have overall_quality 0. Shifting this feed +2 minutes moves Bz there only from r 0.809 to 0.826 and 1.79 to 1.71 nT (the final bronze re-audit, 2026-12-19), so the minutes are compared as stamped. Not the same numbers, so neither replaces the other here; which density is right is an open item, to be checked against an independent series (OMNI 1-min)

### Published

Not published under the spec's rule. Today it is the v1.0 dscovr dataset (SourceForge) and ham-stats.com's solar-wind panel (OURS-4).

## `solar.dscovr_f1m_bronze`

**Layer:** bronze · **Status:** active · **Changed in:** 1.0.0

NOAA NCEI's DSCOVR Faraday cup (solar wind plasma: proton speed, density, temperature), 1-minute averages: every record of every daily file from 2016-07-26 to 2026-06-29, when the archive ends. About 5.25 million rows.

### Derived from

- **NOAA NCEI DSCOVR archive:** one netCDF file per day. Kept: every file unaltered.

**Reproducible:** yes, from the files

### Writer

ionis-apps dscovr-archive-download then dscovr-archive-ingest

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `dscovr-archive-download` | IONIS-AI/ionis-apps | NCEI DSCOVR archive | no |
| `dscovr-archive-ingest` | IONIS-AI/ionis-apps | the downloaded files | no |

### Consumers

| Consumer | Use |
|---|---|
| the daily health check | presence |
| none else yet | the long solar-wind record for training and analysis |

### Storage

MergeTree, partitioned by `toYear(observed_at)`, ordered by `(file_path, record_no)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `observed_at` | DateTime64(3, 'UTC') | UTC | start of the 1-minute average, UTC | on a whole minute |  |  |
| `sample_count` | Int16 |  | samples averaged into the minute; 0 means no measurement | 0-72 |  |  |
| `proton_vx_gse` | Nullable(Float32) |  | proton bulk velocity component, km/s (NULL = source missing_value -99999) | within ±2000 km/s |  |  |
| `proton_vy_gse` | Nullable(Float32) |  | proton bulk velocity component, km/s (NULL = source missing_value -99999) | within ±2000 km/s |  |  |
| `proton_vz_gse` | Nullable(Float32) |  | proton bulk velocity component, km/s (NULL = source missing_value -99999) | within ±2000 km/s |  |  |
| `proton_vx_gsm` | Nullable(Float32) |  | proton bulk velocity component, km/s (NULL = source missing_value -99999) | within ±2000 km/s |  |  |
| `proton_vy_gsm` | Nullable(Float32) |  | proton bulk velocity component, km/s (NULL = source missing_value -99999) | within ±2000 km/s |  |  |
| `proton_vz_gsm` | Nullable(Float32) |  | proton bulk velocity component, km/s (NULL = source missing_value -99999) | within ±2000 km/s |  |  |
| `proton_speed` | Nullable(Float32) |  | proton bulk speed, km/s | 200-2000 km/s |  |  |
| `proton_density` | Nullable(Float32) |  | proton density, cm^-3 | 0-200 |  |  |
| `proton_temperature` | Nullable(Float32) |  | proton temperature, K | 1e3-1e8 K |  |  |
| `alpha_vx_gse` | Nullable(Float32) |  | alpha-particle moment; NOAA publishes the f1m alpha block as missing (-99999) in every file | NULL, as the source sends it (files 2017, 2021, 2025 checked: every value -99999) |  |  |
| `alpha_vy_gse` | Nullable(Float32) |  | alpha-particle moment; NOAA publishes the f1m alpha block as missing (-99999) in every file | NULL, as the source sends it (files 2017, 2021, 2025 checked: every value -99999) |  |  |
| `alpha_vz_gse` | Nullable(Float32) |  | alpha-particle moment; NOAA publishes the f1m alpha block as missing (-99999) in every file | NULL, as the source sends it (files 2017, 2021, 2025 checked: every value -99999) |  |  |
| `alpha_vx_gsm` | Nullable(Float32) |  | alpha-particle moment; NOAA publishes the f1m alpha block as missing (-99999) in every file | NULL, as the source sends it (files 2017, 2021, 2025 checked: every value -99999) |  |  |
| `alpha_vy_gsm` | Nullable(Float32) |  | alpha-particle moment; NOAA publishes the f1m alpha block as missing (-99999) in every file | NULL, as the source sends it (files 2017, 2021, 2025 checked: every value -99999) |  |  |
| `alpha_vz_gsm` | Nullable(Float32) |  | alpha-particle moment; NOAA publishes the f1m alpha block as missing (-99999) in every file | NULL, as the source sends it (files 2017, 2021, 2025 checked: every value -99999) |  |  |
| `alpha_speed` | Nullable(Float32) |  | alpha-particle moment; NOAA publishes the f1m alpha block as missing (-99999) in every file | NULL, as the source sends it (files 2017, 2021, 2025 checked: every value -99999) |  |  |
| `alpha_density` | Nullable(Float32) |  | alpha-particle moment; NOAA publishes the f1m alpha block as missing (-99999) in every file | NULL, as the source sends it (files 2017, 2021, 2025 checked: every value -99999) |  |  |
| `alpha_temperature` | Nullable(Float32) |  | alpha-particle moment; NOAA publishes the f1m alpha block as missing (-99999) in every file | NULL, as the source sends it (files 2017, 2021, 2025 checked: every value -99999) |  |  |
| `overall_quality` | Int8 |  | NOAA sample quality 0 normal, 1 suspect, 2 bad (as sent) | 0, 1 or 2 |  |  |
| `flags` | Map(LowCardinality(String), Int8) |  | every *_flag variable in the file, by name | not empty |  |  |
| `file_path` | String |  | source file, relative to the archive mirror | an f1m daily file |  |  |
| `record_no` | UInt32 |  | record index in the file | 0-1439 |  |  |
| `ingested_at` | DateTime |  | load time | not in the future |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | not scheduled |  | loaded once (2026-09-24); a day NCEI adds or reprocesses doesn't reach the table | run the download and ingest on a schedule Silver: no rule (no-silver-consequence): silver reads what bronze holds; the archive ended 2026-06-29, and a schedule would only bring a reprocessed day in |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | one day in two processing versions 64 days published more than once (59 in two files, 5 in three: 69 extra files); bronze keeps every file |  | 99,360 | take the latest version |
| SOURCE-2 | days with no file 46 in 2025-08/09, when DSCOVR was out of service |  | 51 | none; a stated gap |
| SOURCE-3 | the alpha-particle block is always missing NOAA publishes it as -99999 in every file (2017, 2021, 2025 checked); stored as NULL | alpha_vx_gse, alpha_vy_gse, alpha_vz_gse, alpha_vx_gsm, alpha_vy_gsm, alpha_vz_gsm, alpha_speed, alpha_density, alpha_temperature |  | none; the columns stay NULL Silver: no rule (no-silver-consequence): silver reads proton values only |

### Freshness

- **Expected lag:** none: the archive ends 2026-06-29
- **Check:** every file NCEI lists is loaded

### Reconciliation

- Against **the NCEI file list:** every listed file loaded, 1,440 rows each
- Against **solar.ingest_log:** rows per file equal the logged count

### Published

Not published itself.

## `solar.dscovr_m1m_bronze`

**Layer:** bronze · **Status:** active · **Changed in:** 1.0.0

NOAA NCEI's DSCOVR magnetometer (interplanetary magnetic field), 1-minute averages: every record of every daily file from 2016-07-26 to 2026-06-29, when the archive ends. About 5.25 million rows.

### Derived from

- **NOAA NCEI DSCOVR archive:** one netCDF file per day. Kept: every file unaltered.

**Reproducible:** yes, from the files

### Writer

ionis-apps dscovr-archive-download then dscovr-archive-ingest

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `dscovr-archive-download` | IONIS-AI/ionis-apps | NCEI DSCOVR archive | no |
| `dscovr-archive-ingest` | IONIS-AI/ionis-apps | the downloaded files | no |

### Consumers

| Consumer | Use |
|---|---|
| the daily health check | presence |
| none else yet | the long solar-wind record for training and analysis |

### Storage

MergeTree, partitioned by `toYear(observed_at)`, ordered by `(file_path, record_no)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `observed_at` | DateTime64(3, 'UTC') | UTC | start of the 1-minute average, UTC | on a whole minute |  |  |
| `sample_count` | Int16 |  | samples averaged into the minute (50 Hz instrument); 0 means no measurement | 0-3750 |  |  |
| `measurement_mode` | Int8 |  | range selection mode, 0 auto, 1 manual | 0 or 1 |  |  |
| `measurement_range` | Int8 |  | measurement range step | 0-7 |  |  |
| `bt` | Nullable(Float32) |  | IMF magnitude, nT | 0-200 nT |  |  |
| `bx_gse` | Nullable(Float32) |  | IMF component, nT (NULL = source missing_value -99999) | within ±200 nT |  |  |
| `by_gse` | Nullable(Float32) |  | IMF component, nT (NULL = source missing_value -99999) | within ±200 nT |  |  |
| `bz_gse` | Nullable(Float32) |  | IMF component, nT (NULL = source missing_value -99999) | within ±200 nT |  |  |
| `theta_gse` | Nullable(Float32) |  | IMF latitude angle, degrees | -90..90 |  |  |
| `phi_gse` | Nullable(Float32) |  | IMF longitude angle, degrees | 0..360 |  |  |
| `bx_gsm` | Nullable(Float32) |  | IMF component, nT (NULL = source missing_value -99999) | within ±200 nT |  |  |
| `by_gsm` | Nullable(Float32) |  | IMF component, nT (NULL = source missing_value -99999) | within ±200 nT |  |  |
| `bz_gsm` | Nullable(Float32) |  | IMF component, nT (NULL = source missing_value -99999) | within ±200 nT |  |  |
| `theta_gsm` | Nullable(Float32) |  | IMF latitude angle, degrees | -90..90 |  |  |
| `phi_gsm` | Nullable(Float32) |  | IMF longitude angle, degrees | 0..360 |  |  |
| `overall_quality` | Int8 |  | NOAA sample quality 0 normal, 1 suspect, 2 bad (as sent) | 0, 1 or 2 |  |  |
| `flags` | Map(LowCardinality(String), Int8) |  | every *_flag variable in the file, by name | not empty |  |  |
| `file_path` | String |  | source file, relative to the archive mirror | an m1m daily file |  |  |
| `record_no` | UInt32 |  | record index in the file | 0-1439 |  |  |
| `ingested_at` | DateTime |  | load time | not in the future |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | not scheduled |  | loaded once (2026-09-24); a day NCEI adds or reprocesses doesn't reach the table | run the download and ingest on a schedule Silver: no rule (no-silver-consequence): silver reads what bronze holds; the archive ended 2026-06-29, and a schedule would only bring a reprocessed day in |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | one day in two processing versions 64 days published more than once (58 in two files, 6 in three: 70 extra files); bronze keeps every file |  | 100,800 | take the latest version |
| SOURCE-2 | days with no file 46 in 2025-08/09, when DSCOVR was out of service |  | 51 | none; a stated gap |

### Freshness

- **Expected lag:** none: the archive ends 2026-06-29
- **Check:** every file NCEI lists is loaded

### Reconciliation

- Against **the NCEI file list:** every listed file loaded, 1,440 rows each
- Against **solar.ingest_log:** rows per file equal the logged count

### Published

Not published itself.

## `solar.goes_xrs_1m_bronze`

**Layer:** bronze · **Status:** active · **Changed in:** 1.0.0

NOAA NCEI's GOES-16 to 19 X-ray Sensor 1-minute science averages: every record of every daily file, all satellites and both published processing versions. About 20 million rows. The flare record (X-ray flux) for solar.silver.

### Derived from

- **NOAA NCEI GOES-R XRS 1-minute science files:** one netCDF file per satellite per day. Kept: every file unaltered.

**Reproducible:** yes, from the files

### Writer

ionis-apps goes-xrs-download then goes-xrs-ingest, daily

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `goes-xrs-download` | IONIS-AI/ionis-apps | NCEI GOES XRS archive | yes |
| `goes-xrs-ingest` | IONIS-AI/ionis-apps | the downloaded files | yes |

### Consumers

| Consumer | Use |
|---|---|
| solar.silver build (planned) | the X-ray peak per interval, replacing the retired xray_bronze |
| the daily health check | freshness |

### Storage

MergeTree, partitioned by `toYear(observed_at)`, ordered by `(file_path, record_no)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `satellite` | LowCardinality(String) |  | GOES spacecraft, from the file name | g16-g19 |  |  |
| `observed_at` | Nullable(DateTime64(3, 'UTC')) |  | record start, UTC | present |  |  |
| `xrsa_flux` | Nullable(Float32) |  | X-ray flux, W/m2 (NULL = source _FillValue) | 1e-9 to 1e-2 W/m2 |  |  |
| `xrsa_flux_observed` | Nullable(Float32) |  | X-ray flux, W/m2 (NULL = source _FillValue) | 1e-9 to 1e-2 W/m2 |  |  |
| `xrsa_flux_electrons` | Nullable(Float32) |  | estimated electron contamination, W/m2 | 0 to 1e-4 W/m2 |  |  |
| `xrsb_flux` | Nullable(Float32) |  | X-ray flux, W/m2 (NULL = source _FillValue) | 1e-9 to 1e-2 W/m2 |  |  |
| `xrsb_flux_observed` | Nullable(Float32) |  | X-ray flux, W/m2 (NULL = source _FillValue) | 1e-9 to 1e-2 W/m2 |  |  |
| `xrsb_flux_electrons` | Nullable(Float32) |  | estimated electron contamination, W/m2 | 0 to 1e-4 W/m2 |  |  |
| `xrsa_flag` | Nullable(UInt8) |  | quality flag bits for the channel | a published bit pattern (< 256) |  |  |
| `xrsb_flag` | Nullable(UInt8) |  | quality flag bits for the channel | a published bit pattern (< 256) |  |  |
| `xrsa_num` | Nullable(UInt8) |  | measurements averaged into the minute | 0-60 |  |  |
| `xrsb_num` | Nullable(UInt8) |  | measurements averaged into the minute | 0-60 |  |  |
| `time` | Nullable(Float64) |  | record start, seconds since 2000-01-01 12:00 UTC (leap seconds neglected) | present |  |  |
| `xrsa_flag_excluded` | Nullable(UInt16) |  | quality flag bits | a published bit pattern (< 1024) |  |  |
| `xrsb_flag_excluded` | Nullable(UInt16) |  | quality flag bits | a published bit pattern (< 1024) |  |  |
| `au_factor` | Nullable(Float32) |  | 1-AU normalisation factor | 0.96-1.04 |  |  |
| `corrected_current_xrsb2` | Array(Nullable(Float32)) |  | corrected currents of the four XRS-B2 quadrant diodes, A | four values |  |  |
| `roll_angle` | Nullable(Float32) |  | spacecraft roll, degrees | at most 360 |  |  |
| `xrsa1_flux` | Nullable(Float32) |  | X-ray flux, W/m2 (NULL = source _FillValue) | 1e-9 to 1e-2 W/m2 |  |  |
| `xrsa1_flux_observed` | Nullable(Float32) |  | X-ray flux, W/m2 (NULL = source _FillValue) | 1e-9 to 1e-2 W/m2 |  |  |
| `xrsa1_flux_electrons` | Nullable(Float32) |  | estimated electron contamination, W/m2 | 0 to 1e-4 W/m2 |  |  |
| `xrsa2_flux` | Nullable(Float32) |  | X-ray flux, W/m2 (NULL = source _FillValue) | 1e-9 to 1e-2 W/m2 |  |  |
| `xrsa2_flux_observed` | Nullable(Float32) |  | X-ray flux, W/m2 (NULL = source _FillValue) | 1e-9 to 1e-2 W/m2 |  |  |
| `xrsa2_flux_electrons` | Nullable(Float32) |  | estimated electron contamination for the secondary diode; the source sends 0 in every record | 0, as the source sends it (g17 2020-07-20 checked) |  |  |
| `xrsb1_flux` | Nullable(Float32) |  | X-ray flux, W/m2 (NULL = source _FillValue) | 1e-9 to 1e-2 W/m2 |  |  |
| `xrsb1_flux_observed` | Nullable(Float32) |  | X-ray flux, W/m2 (NULL = source _FillValue) | 1e-9 to 1e-2 W/m2 |  |  |
| `xrsb1_flux_electrons` | Nullable(Float32) |  | estimated electron contamination, W/m2 | 0 to 1e-4 W/m2 |  |  |
| `xrsb2_flux` | Nullable(Float32) |  | X-ray flux, W/m2 (NULL = source _FillValue) | 1e-9 to 1e-2 W/m2 |  |  |
| `xrsb2_flux_observed` | Nullable(Float32) |  | X-ray flux, W/m2 (NULL = source _FillValue) | 1e-9 to 1e-2 W/m2 |  |  |
| `xrsb2_flux_electrons` | Nullable(Float32) |  | estimated electron contamination for the secondary diode; the source sends 0 in every record | 0, as the source sends it (g17 2020-07-20 checked) |  |  |
| `xrs_primary_chan` | Nullable(UInt8) |  | primary XRS channel (NULL = source _FillValue 0) | 5-10 |  |  |
| `xrsa1_flag` | Nullable(UInt16) |  | quality flag bits | a published bit pattern (< 1024) |  |  |
| `xrsa2_flag` | Nullable(UInt16) |  | quality flag bits | a published bit pattern (< 1024) |  |  |
| `xrsb1_flag` | Nullable(UInt16) |  | quality flag bits | a published bit pattern (< 1024) |  |  |
| `xrsb2_flag` | Nullable(UInt16) |  | quality flag bits | a published bit pattern (< 1024) |  |  |
| `xrsa1_num` | Nullable(UInt8) |  | measurements averaged into the minute | 0-60 |  |  |
| `xrsa2_num` | Nullable(UInt8) |  | measurements averaged into the minute | 0-60 |  |  |
| `xrsb1_num` | Nullable(UInt8) |  | measurements averaged into the minute | 0-60 |  |  |
| `xrsb2_num` | Nullable(UInt8) |  | measurements averaged into the minute | 0-60 |  |  |
| `xrsa1_flag_excluded` | Nullable(UInt16) |  | quality flag bits | a published bit pattern (< 1024) |  |  |
| `xrsa2_flag_excluded` | Nullable(UInt16) |  | quality flag bits | a published bit pattern (< 1024) |  |  |
| `xrsb1_flag_excluded` | Nullable(UInt16) |  | quality flag bits | a published bit pattern (< 1024) |  |  |
| `xrsb2_flag_excluded` | Nullable(UInt16) |  | quality flag bits | a published bit pattern (< 1024) |  |  |
| `yaw_flip_flag` | Nullable(UInt8) |  | spacecraft inverted (yaw flip) 0, 1 or 2 in transition | 0-2 |  |  |
| `electron_correction_flag` | Nullable(UInt16) |  | electron contamination correction flag bits | a published bit pattern (< 1024) |  |  |
| `file_path` | String |  | source file, relative to the solar data dir | an XRS 1-minute daily file |  |  |
| `record_no` | UInt32 |  | record index in the file | 0-1439 |  |  |
| `ingested_at` | DateTime |  | load time | not in the future |  |  |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | the same satellite-minute in two processing versions NCEI publishes most days as v2-2-1 and v2-2-2; bronze keeps both |  | 9,848,160 | a consumer takes the latest version and one satellite per minute (the primary) |
| SOURCE-2 | roll_angle placeholders GOES-17's 2020-07-20 file writes -999 and -940.06 instead of its declared fill value -9999 | roll_angle | 1,440 | read as missing Silver: no rule (no-silver-consequence): silver reads the X-ray flux, not roll_angle |

### Freshness

- **Expected lag:** about 2 days (NCEI's processing)
- **Check:** the newest minute is within 4 days

### Reconciliation

- Against **the files:** every file on disk is loaded; no satellite-day missing inside each satellite's span
- Against **solar.ingest_log:** rows per file equal the logged count

### Published

Not published itself.

## `solar.hp30_bronze`

**Layer:** bronze · **Status:** active · **Changed in:** 6.0.0

Every line of GFZ's Hp30 and ap30 file: the half-hourly, open-ended member of the Hpo geomagnetic index family, since 1985. About 735,000 rows. Rebuilt as an exact copy of the file each run. Gives storm history finer than Kp's 3 hours (HamSCI review). CC BY 4.0: credit Geomagnetic Observatory Niemegk, GFZ; cite Yamazaki et al. (2024), doi:10.22541/essoar.171838396.68563140/v1, and Matzka et al. (2024), Geomagnetic Hpo index V. 3.0, GFZ Data Services, doi:10.5880/Hpo.0003.

### Derived from

- **GFZ Hp30 and ap30 complete series (kp.gfz.de/app/files/Hp30_ap30_complete_series.txt):** the whole file. Kept: the downloaded file, and a dated copy of each changed fetch.

**Reproducible:** yes, from the file; every value equals its raw line

### Writer

ionis-apps solar-hp30-download then solar-hp30-ingest, daily (one fetch a day); ships with the ionis-apps B6 change (nothing writes it before then)

### Consumers

| Consumer | Use |
|---|---|
| solar.silver build (planned) | half-hourly geomagnetic activity |
| the daily health check | freshness |

### Storage

MergeTree, partitioned by `none`, ordered by `(source_file, line_no)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `observed_at` | Nullable(DateTime64(0, 'UTC')) | UTC | start of the 30-minute interval, UTC | on the 30-minute grid, 1985 on |  |  |
| `hour_mid` | Nullable(Float32) |  | hh._m, interval midpoint hour | as sent |  |  |
| `days` | Nullable(Float64) |  | days since 1932-01-01, interval start | as sent |  |  |
| `days_mid` | Nullable(Float64) |  | days_m, interval midpoint | as sent |  |  |
| `hp30` | Nullable(Float32) |  | Hp30; NULL where GFZ publishes -1.000 | 0 or more | NULL: GFZ publishes -1.000 (missing) |  |
| `ap30` | Nullable(UInt16) |  | ap30; NULL where GFZ publishes -1 | as sent | NULL: GFZ publishes -1 |  |
| `definitive` | Nullable(UInt8) |  | D: reserved by GFZ, currently always 0 | 0 |  |  |
| `line_no` | UInt32 |  | line in the file | after the 30 comment lines |  |  |
| `raw_line` | String |  | the line as the file holds it | ten fields |  |  |
| `parse_error` | String |  | why the line could not be read | empty when it was |  |  |
| `source_file` | LowCardinality(String) |  | source file name | Hp30_ap30_complete_series.txt |  |  |
| `ingested_at` | DateTime |  | load time | not in the future |  |  |

### Freshness

- **Expected lag:** 1 day
- **Check:** the newest interval is within a day

### Reconciliation

- Against **the GFZ file:** every data line loaded, and every value equals its raw line

### Published

Not published itself.

## `solar.hp30_versions`

**Layer:** bronze · **Status:** active · **Changed in:** 6.0.0

Every version of GFZ's Hp30 and ap30 for each 30-minute interval, with when we first saw it. GFZ's D flag is reserved, so revisions are visible only here.

### Derived from

- **GFZ Hp30 and ap30 complete series:** every kept copy of the file, in fetch order. Kept: dated raw copies with their .meta.json, never overwritten.

**Reproducible:** yes, from the kept copies (2026-12-11 on); versions before them are only what the first copy held

### Writer

ionis-apps solar-versions, one program for all five versions tables. It reads the kept copies in history/ in fetch order and appends what each changes (solar-versions.timer, hourly at :50; no outbound call). The backfill is the same program over the copies already kept

### Consumers

| Consumer | Use |
|---|---|
| solar.silver build (planned) | the value as of each observation: among versions with first_seen <= t, the greatest copy_order; none if it is withdrawn |

### Storage

MergeTree, append-only: a load adds a row for a key only when its values differ from that key's latest version (or, across the downloader fix, the same values with an earlier first_seen), and a withdrawn row when a complete copy no longer holds the key; nothing is updated or deleted, partitioned by `none`, ordered by `(observed_at, ingested_at)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `observed_at` | DateTime64(0, 'UTC') | UTC | start of the 30-minute interval (hp30_bronze.observed_at) | on the 30-minute grid, 1985 on |  |  |
| `hp30` | Nullable(Float32) |  | Hp30; NULL where GFZ publishes -1.000 | 0 or more (open-ended, unlike Kp) |  |  |
| `ap30` | Nullable(UInt16) |  | ap30; NULL where GFZ publishes -1 | as sent |  |  |
| `definitive` | Nullable(UInt8) |  | D, as sent: reserved by GFZ, currently always 0 | 0 |  |  |
| `withdrawn` | UInt8 |  | 1: the key is gone from this copy (values NULL); it has no as-of value from first_seen on. Only a copy in which every line parsed can withdraw; for NOAA, coverage runs from 00:00 UTC seven days before the fetch's UTC date to the fetch time, by NOAA's window policy | 0, 1 |  |  |
| `copy_order` | DateTime64(3, 'UTC') | UTC | the kept copy's fetched_at as recorded, unadjusted; orders the versions of one key, newest wins | 2026-12-11 or later |  |  |
| `first_seen` | DateTime64(3, 'UTC') | UTC | when the response holding this version was received: the kept copy's fetched_at. Copies kept before the downloaders' B6 fix stamped the request start, so for them fetched_at + 5 minutes + 1 second (the downloaders' timeout, which no unit overrides, plus the truncated second). A copy whose .meta.json has fetched_at_kind = receipt is new; one without it is old. New receipts are rounded up to the millisecond. For asof_known = 0, the first kept copy's time, an upper bound | 2026-12-11 or later |  |  |
| `asof_known` | UInt8 |  | 1: first appeared between the previous kept copy and first_seen; 0: already in the first kept copy, published at an unknown earlier time (SOURCE-1) | 0, 1 |  |  |
| `source_file` | String |  | the kept raw copy, relative to the raw directory | history/YYYY/MM/DD/HHMMSS-<file>.gz |  |  |
| `source_sha256` | String |  | SHA-256 of that copy's content, from its .meta.json or computed | 64 hex characters |  |  |
| `ingested_at` | DateTime |  | load time | not in the future |  |  |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | as-of unknown before the raw layer Dated raw copies of this feed are kept from the first Hp30 download (ionis-apps raw layer). Until then each download overwrote the last and the bronze table was replaced whole, so when a value first appeared, and what it was before a revision, is lost. Every version in the first kept copy is stored with asof_known = 0 and first_seen = that copy's receipt bound (for a copy kept before the downloaders' fix, its recorded fetch time + 5 min 1 s), an upper bound on when it was published. |  | all with asof_known = 0 versions | hindcast use is unaffected. An as-of join takes the latest version with first_seen <= t, asof_known 0 or 1: a baseline value is valid from its stored first_seen on, which for a legacy copy is 5 min 1 s after its recorded fetch time. An observation with no version first_seen <= its time has no as-of value; silver takes the latest version, if one exists, and flags the row hindcast; with none, the value stays NULL. |

### Freshness

- **Expected lag:** as solar.hp30_bronze, plus up to an hour: solar-versions runs hourly at :50
- **Check:** the newest kept copy of the feed has a row in solar.ingest_log (copies processed, not values changed: an unchanged copy adds no version)

### Reconciliation

- Against **the kept raw copies:** replaying every kept copy in fetch order reproduces the table
- Against **the bronze snapshot:** for every key bronze holds with no parse error, the latest version is not withdrawn and equals that row; every key whose latest version is withdrawn is absent from bronze; and every key whose latest version is visible is in bronze, so a missed withdrawal fails. A key on a line that failed to parse keeps its last version and is not compared

### Published

Not published itself.

## `solar.kp_bronze`

**Layer:** bronze · **Status:** active · **Changed in:** 1.0.0

Every line of GFZ Potsdam's Kp and ap file, one row per 3-hour interval since 1932, with the flag saying whether the value is definitive or provisional. About 277,000 rows. Rebuilt as an exact copy of the file on each run, so GFZ's provisional-to-definitive updates reach it.

### Derived from

- **GFZ Potsdam Kp and ap since 1932:** the whole file. Kept: the downloaded file.

**Reproducible:** yes, from the file; every value equals its raw line

### Writer

ionis-apps solar-kp-download then solar-kp-ingest, daily

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `solar-kp-download` | IONIS-AI/ionis-apps | GFZ Kp file | yes |
| `solar-kp-ingest` | IONIS-AI/ionis-apps | the downloaded file | yes |

### Consumers

| Consumer | Use |
|---|---|
| solar.silver build | Kp and ap per interval |
| the daily health check | freshness |

### Storage

MergeTree, partitioned by `none`, ordered by `(source_file, line_no)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `observed_at` | Nullable(DateTime64(0, 'UTC')) | UTC | start of the 3-hour interval, UTC | on the 3-hour grid |  |  |
| `hour_mid` | Nullable(Float32) |  | hh._m, interval midpoint hour | as sent |  |  |
| `days` | Nullable(Float64) |  | days since 1932-01-01 | as sent |  |  |
| `days_mid` | Nullable(Float64) |  | days_m | as sent |  |  |
| `kp` | Nullable(Float32) |  | Kp, real-valued; NULL where GFZ publishes -1 | 0-9 | NULL: GFZ publishes -1 (not yet available) |  |
| `ap` | Nullable(UInt16) |  | ap; NULL where GFZ publishes -1 | as sent | NULL: GFZ publishes -1 |  |
| `definitive` | Nullable(UInt8) |  | D: 1 definitive, 0 provisional | as sent |  |  |
| `line_no` | UInt32 |  | line in the file | after the 30 comment lines |  |  |
| `raw_line` | String |  | the line as the file holds it | ten fields |  |  |
| `parse_error` | String |  | why the line could not be read | empty (no line has failed) |  |  |
| `source_file` | LowCardinality(String) |  | source file name | gfz_kp_ap_since_1932.txt |  |  |
| `ingested_at` | DateTime |  | load time | not in the future |  |  |

### Freshness

- **Expected lag:** 1 day
- **Settle:** Never final in place: GFZ revises values (provisional, then definitive). Every version is kept in solar.kp_versions with when it was first seen; silver reads the value as it was known at time t.
- **Check:** the newest interval is within a day

### Reconciliation

- Against **the GFZ file:** every data line loaded, and every value equals its raw line

### Published

Not published itself.

## `solar.kp_noaa_versions`

**Layer:** bronze · **Status:** active · **Changed in:** 6.0.0

Every version of NOAA SWPC's estimated planetary Kp, with when we first saw it: the nowcast a forecaster actually had, settling over the following hours. GFZ (kp_versions) is the source of record; this is the as-of view HamSCI's review asked for.

### Derived from

- **NOAA SWPC planetary K-index (7-day JSON):** every kept copy of the file, in fetch order. Kept: history/ copies with their .meta.json only (from 2026-12-11 06:45:07Z); live-history/ snapshots are not used: their names are stamped before the copy, so they do not bound receipt.

**Reproducible:** yes, from the kept copies (2026-12-11 on); versions before them are only what the first copy held. A hole on 2026-12-11 from 00:00:52Z to 06:45:07Z (6.7 h): only live-history/ snapshots exist for it, and they are not used, so a revision NOAA made in those hours has no version of its own. The baseline is the copy fetched at 06:45:07Z (its recorded fetched_at, the request's start); by the legacy rule its first_seen is 06:50:08Z, and an as-of join may use it only from then

### Writer

ionis-apps solar-versions, one program for all five versions tables. It reads the kept copies in history/ in fetch order and appends what each changes (solar-versions.timer, hourly at :50; no outbound call). The backfill is the same program over the copies already kept

### Consumers

| Consumer | Use |
|---|---|
| solar.silver build (planned) | the value as of each observation: among versions with first_seen <= t, the greatest copy_order; none if it is withdrawn |

### Storage

MergeTree, append-only: a load adds a row for a key only when its values differ from that key's latest version (or, across the downloader fix, the same values with an earlier first_seen), and a withdrawn row when a complete copy no longer holds the key; nothing is updated or deleted, partitioned by `none`, ordered by `(observed_at, ingested_at)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `observed_at` | DateTime64(0, 'UTC') | UTC | time_tag: start of the 3-hour interval | on the 3-hour grid, the last 7 days of each copy |  |  |
| `kp` | Nullable(Float32) |  | Kp, as sent | 0-9 |  |  |
| `a_running` | Nullable(UInt16) |  | a_running, as sent | as sent |  |  |
| `station_count` | Nullable(UInt8) |  | magnetometers in the estimate; rises as late data arrive | as sent |  |  |
| `withdrawn` | UInt8 |  | 1: the key is gone from this copy (values NULL); it has no as-of value from first_seen on. Only a copy in which every line parsed can withdraw; for NOAA, coverage runs from 00:00 UTC seven days before the fetch's UTC date to the fetch time, by NOAA's window policy | 0, 1 |  |  |
| `copy_order` | DateTime64(3, 'UTC') | UTC | the kept copy's fetched_at as recorded, unadjusted; orders the versions of one key, newest wins | 2026-12-11 or later |  |  |
| `first_seen` | DateTime64(3, 'UTC') | UTC | when the response holding this version was received: the kept copy's fetched_at. Copies kept before the downloaders' B6 fix stamped the request start, so for them fetched_at + 5 minutes + 1 second (the downloaders' timeout, which no unit overrides, plus the truncated second). A copy whose .meta.json has fetched_at_kind = receipt is new; one without it is old. New receipts are rounded up to the millisecond. For asof_known = 0, the first kept copy's time, an upper bound | 2026-12-11 or later |  |  |
| `asof_known` | UInt8 |  | 1: first appeared between the previous kept copy and first_seen; 0: already in the first kept copy, published at an unknown earlier time (SOURCE-1) | 0, 1 |  |  |
| `source_file` | String |  | the kept raw copy, relative to the raw directory | history/YYYY/MM/DD/HHMMSS-<file>.gz |  |  |
| `source_sha256` | String |  | SHA-256 of that copy's content, from its .meta.json or computed | 64 hex characters |  |  |
| `ingested_at` | DateTime |  | load time | not in the future |  |  |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | as-of unknown before the raw layer Dated raw copies of this feed are kept from 2026-12-11 (ionis-apps raw layer). Until then each download overwrote the last and the bronze table was replaced whole, so when a value first appeared, and what it was before a revision, is lost. Every version in the first kept copy is stored with asof_known = 0 and first_seen = that copy's receipt bound (for a copy kept before the downloaders' fix, its recorded fetch time + 5 min 1 s), an upper bound on when it was published. |  | all with asof_known = 0 versions | hindcast use is unaffected. An as-of join takes the latest version with first_seen <= t, asof_known 0 or 1: a baseline value is valid from its stored first_seen on, which for a legacy copy is 5 min 1 s after its recorded fetch time. An observation with no version first_seen <= its time has no as-of value; silver takes the latest version, if one exists, and flags the row hindcast; with none, the value stays NULL. |

### Freshness

- **Expected lag:** as the NOAA Kp feed's copies, plus up to an hour: solar-versions runs hourly at :50
- **Check:** the newest kept copy of the feed has a row in solar.ingest_log (copies processed, not values changed: an unchanged copy adds no version)

### Reconciliation

- Against **the latest kept copy of noaa_kp_index.json:** for every interval in that copy, the latest version equals the copy's values; every key in the copy's coverage whose latest version is withdrawn is absent from it, and every visible one in that coverage is present
- Against **the kept raw copies:** replaying every kept copy in fetch order reproduces the table

### Published

Not published itself.

## `solar.kp_versions`

**Layer:** bronze · **Status:** active · **Changed in:** 6.0.0

Every version of GFZ's Kp and ap for each 3-hour interval, with when we first saw it: provisional, then definitive. The value as of time t is the latest version first seen at or before t.

### Derived from

- **GFZ Potsdam Kp and ap since 1932:** every kept copy of the file, in fetch order. Kept: dated raw copies with their .meta.json, never overwritten.

**Reproducible:** yes, from the kept copies (2026-12-11 on); versions before them are only what the first copy held

### Writer

ionis-apps solar-versions, one program for all five versions tables. It reads the kept copies in history/ in fetch order and appends what each changes (solar-versions.timer, hourly at :50; no outbound call). The backfill is the same program over the copies already kept

### Consumers

| Consumer | Use |
|---|---|
| solar.silver build (planned) | the value as of each observation: among versions with first_seen <= t, the greatest copy_order; none if it is withdrawn |

### Storage

MergeTree, append-only: a load adds a row for a key only when its values differ from that key's latest version (or, across the downloader fix, the same values with an earlier first_seen), and a withdrawn row when a complete copy no longer holds the key; nothing is updated or deleted, partitioned by `none`, ordered by `(observed_at, ingested_at)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `observed_at` | DateTime64(0, 'UTC') | UTC | start of the 3-hour interval (kp_bronze.observed_at) | on the 3-hour grid, 1932 on |  |  |
| `kp` | Nullable(Float32) |  | Kp, real-valued; NULL where GFZ publishes -1 | 0-9 |  |  |
| `ap` | Nullable(UInt16) |  | ap; NULL where GFZ publishes -1 | as sent |  |  |
| `definitive` | Nullable(UInt8) |  | D: 1 definitive, 0 provisional | 0, 1 |  |  |
| `withdrawn` | UInt8 |  | 1: the key is gone from this copy (values NULL); it has no as-of value from first_seen on. Only a copy in which every line parsed can withdraw; for NOAA, coverage runs from 00:00 UTC seven days before the fetch's UTC date to the fetch time, by NOAA's window policy | 0, 1 |  |  |
| `copy_order` | DateTime64(3, 'UTC') | UTC | the kept copy's fetched_at as recorded, unadjusted; orders the versions of one key, newest wins | 2026-12-11 or later |  |  |
| `first_seen` | DateTime64(3, 'UTC') | UTC | when the response holding this version was received: the kept copy's fetched_at. Copies kept before the downloaders' B6 fix stamped the request start, so for them fetched_at + 5 minutes + 1 second (the downloaders' timeout, which no unit overrides, plus the truncated second). A copy whose .meta.json has fetched_at_kind = receipt is new; one without it is old. New receipts are rounded up to the millisecond. For asof_known = 0, the first kept copy's time, an upper bound | 2026-12-11 or later |  |  |
| `asof_known` | UInt8 |  | 1: first appeared between the previous kept copy and first_seen; 0: already in the first kept copy, published at an unknown earlier time (SOURCE-1) | 0, 1 |  |  |
| `source_file` | String |  | the kept raw copy, relative to the raw directory | history/YYYY/MM/DD/HHMMSS-<file>.gz |  |  |
| `source_sha256` | String |  | SHA-256 of that copy's content, from its .meta.json or computed | 64 hex characters |  |  |
| `ingested_at` | DateTime |  | load time | not in the future |  |  |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | as-of unknown before the raw layer Dated raw copies of this feed are kept from 2026-12-12 (ionis-apps raw layer). Until then each download overwrote the last and the bronze table was replaced whole, so when a value first appeared, and what it was before a revision, is lost. Every version in the first kept copy is stored with asof_known = 0 and first_seen = that copy's receipt bound (for a copy kept before the downloaders' fix, its recorded fetch time + 5 min 1 s), an upper bound on when it was published. |  | all with asof_known = 0 versions | hindcast use is unaffected. An as-of join takes the latest version with first_seen <= t, asof_known 0 or 1: a baseline value is valid from its stored first_seen on, which for a legacy copy is 5 min 1 s after its recorded fetch time. An observation with no version first_seen <= its time has no as-of value; silver takes the latest version, if one exists, and flags the row hindcast; with none, the value stays NULL. |

### Freshness

- **Expected lag:** as solar.kp_bronze, plus up to an hour: solar-versions runs hourly at :50
- **Check:** the newest kept copy of the feed has a row in solar.ingest_log (copies processed, not values changed: an unchanged copy adds no version)

### Reconciliation

- Against **the kept raw copies:** replaying every kept copy in fetch order reproduces the table
- Against **the bronze snapshot:** for every key bronze holds with no parse error, the latest version is not withdrawn and equals that row; every key whose latest version is withdrawn is absent from bronze; and every key whose latest version is visible is in bronze, so a missed withdrawal fails. A key on a line that failed to parse keeps its last version and is not compared

### Published

Not published itself.

## `solar.sfi_bronze`

**Layer:** bronze · **Status:** active · **Changed in:** 1.0.0

Every line of DRAO Penticton's 10.7 cm solar flux table, as published: usually three readings a day (17, 20 and 23 UT), from 2004-10-28. About 24,000 rows. Rebuilt as an exact copy of the file on each run, so a correction DRAO makes reaches it.

### Derived from

- **DRAO Penticton flux table:** the whole table, one line per reading. Kept: the downloaded file.

**Reproducible:** yes, from the file; every parsed value equals its raw line

### Writer

ionis-apps solar-sfi-download then solar-sfi-ingest, daily

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `solar-sfi-download` | IONIS-AI/ionis-apps | DRAO flux table | yes |
| `solar-sfi-ingest` | IONIS-AI/ionis-apps | the downloaded file | yes |

### Consumers

| Consumer | Use |
|---|---|
| solar.silver build | the daily flux |
| the daily health check | freshness |

### Storage

MergeTree, partitioned by `none`, ordered by `(source_file, line_no)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `observed_at` | Nullable(DateTime) | UTC | fluxdate + fluxtime, UTC as the file gives it | 2004-10-28 to now |  |  |
| `julian` | Nullable(Float64) |  | fluxjulian | as sent |  |  |
| `carrington` | Nullable(Float64) |  | fluxcarrington | as sent |  |  |
| `observed_flux` | Nullable(Float32) | solar flux units | measured 10.7 cm flux, sfu | 50 to 400 on a quiet reading; bursts above 400 are real (SOURCE-1) |  |  |
| `adjusted_flux` | Nullable(Float32) | solar flux units | fluxadjflux | as sent |  |  |
| `ursi_flux` | Nullable(Float32) | solar flux units | fluxursi | as sent |  |  |
| `line_no` | UInt32 |  | line in the file | after the two header lines |  |  |
| `raw_line` | String |  | the line as the file holds it | seven fields |  |  |
| `parse_error` | String |  | why the line could not be read | empty (no line has failed) |  |  |
| `source_file` | LowCardinality(String) |  | source file name | penticton_fluxtable.txt |  |  |
| `ingested_at` | DateTime |  | load time | not in the future |  |  |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | radio bursts among the readings readings above 400 sfu (up to 1645.2), real measurements of a burst, not the quiet-Sun flux | observed_flux | 10 | silver takes the day's median and flags the burst |
| SOURCE-2 | two readings for one day-hour as published, e.g. 2019-09-17 23 UT: 66.8 and 1645.2 |  | 50 | both kept; the daily median handles them |

### Freshness

- **Expected lag:** 1 day
- **Settle:** Never final in place: DRAO can correct a measurement. Every version is kept in solar.sfi_versions with when it was first seen; silver reads the value as it was known at time t.
- **Check:** the newest reading is from yesterday or today

### Reconciliation

- Against **the DRAO file:** every line loaded, and every parsed value equals its raw line

### Published

Not published itself; the flux reaches the public through solar.silver and the signatures.

## `solar.sfi_versions`

**Layer:** bronze · **Status:** active · **Changed in:** 6.0.0

Every version of each Penticton 10.7 cm flux measurement, with when we first saw it. Penticton has no definitive flag; a correction is a new version. A measurement is (observed_at, julian, carrington): Penticton has published two readings in one rounded hour 49 times, and 13 with the same julian too. The value as of time t is the latest version first seen at or before t.

### Derived from

- **Penticton 10.7 cm flux table:** every kept copy of the file, in fetch order. Kept: dated raw copies with their .meta.json, never overwritten.

**Reproducible:** yes, from the kept copies (2026-12-11 on); versions before them are only what the first copy held

### Writer

ionis-apps solar-versions, one program for all five versions tables. It reads the kept copies in history/ in fetch order and appends what each changes (solar-versions.timer, hourly at :50; no outbound call). The backfill is the same program over the copies already kept

### Consumers

| Consumer | Use |
|---|---|
| solar.silver build (planned) | the value as of each observation: among versions with first_seen <= t, the greatest copy_order; none if it is withdrawn |

### Storage

MergeTree, append-only: a load adds a row for a key only when its values differ from that key's latest version (or, across the downloader fix, the same values with an earlier first_seen), and a withdrawn row when a complete copy no longer holds the key; nothing is updated or deleted, partitioned by `none`, ordered by `(observed_at, julian, carrington, ingested_at)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `observed_at` | DateTime | UTC | fluxdate + fluxtime (sfi_bronze.observed_at) | up to three a day, 2004-10-28 on |  |  |
| `julian` | Float64 |  | fluxjulian, the exact time | as sent |  |  |
| `carrington` | Float64 |  | fluxcarrington, as sent; 13 pairs share observed_at and julian (2021-2024) and differ only here. Key: (observed_at, julian, carrington), unique on the file (24,213 rows and keys) | as sent |  |  |
| `observed_flux` | Nullable(Float32) | sfu | fluxobsflux | as sent |  |  |
| `adjusted_flux` | Nullable(Float32) | sfu | fluxadjflux, adjusted to 1 AU | as sent |  |  |
| `ursi_flux` | Nullable(Float32) | sfu | fluxursi | as sent |  |  |
| `withdrawn` | UInt8 |  | 1: the key is gone from this copy (values NULL); it has no as-of value from first_seen on. Only a copy in which every line parsed can withdraw; for NOAA, coverage runs from 00:00 UTC seven days before the fetch's UTC date to the fetch time, by NOAA's window policy | 0, 1 |  |  |
| `copy_order` | DateTime64(3, 'UTC') | UTC | the kept copy's fetched_at as recorded, unadjusted; orders the versions of one key, newest wins | 2026-12-11 or later |  |  |
| `first_seen` | DateTime64(3, 'UTC') | UTC | when the response holding this version was received: the kept copy's fetched_at. Copies kept before the downloaders' B6 fix stamped the request start, so for them fetched_at + 5 minutes + 1 second (the downloaders' timeout, which no unit overrides, plus the truncated second). A copy whose .meta.json has fetched_at_kind = receipt is new; one without it is old. New receipts are rounded up to the millisecond. For asof_known = 0, the first kept copy's time, an upper bound | 2026-12-11 or later |  |  |
| `asof_known` | UInt8 |  | 1: first appeared between the previous kept copy and first_seen; 0: already in the first kept copy, published at an unknown earlier time (SOURCE-1) | 0, 1 |  |  |
| `source_file` | String |  | the kept raw copy, relative to the raw directory | history/YYYY/MM/DD/HHMMSS-<file>.gz |  |  |
| `source_sha256` | String |  | SHA-256 of that copy's content, from its .meta.json or computed | 64 hex characters |  |  |
| `ingested_at` | DateTime |  | load time | not in the future |  |  |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | as-of unknown before the raw layer Dated raw copies of this feed are kept from 2026-12-12 (ionis-apps raw layer). Until then each download overwrote the last and the bronze table was replaced whole, so when a value first appeared, and what it was before a revision, is lost. Every version in the first kept copy is stored with asof_known = 0 and first_seen = that copy's receipt bound (for a copy kept before the downloaders' fix, its recorded fetch time + 5 min 1 s), an upper bound on when it was published. |  | all with asof_known = 0 versions | hindcast use is unaffected. An as-of join takes the latest version with first_seen <= t, asof_known 0 or 1: a baseline value is valid from its stored first_seen on, which for a legacy copy is 5 min 1 s after its recorded fetch time. An observation with no version first_seen <= its time has no as-of value; silver takes the latest version, if one exists, and flags the row hindcast; with none, the value stays NULL. |

### Freshness

- **Expected lag:** as solar.sfi_bronze, plus up to an hour: solar-versions runs hourly at :50
- **Check:** the newest kept copy of the feed has a row in solar.ingest_log (copies processed, not values changed: an unchanged copy adds no version)

### Reconciliation

- Against **the kept raw copies:** replaying every kept copy in fetch order reproduces the table
- Against **the bronze snapshot:** for every key bronze holds with no parse error, the latest version is not withdrawn and equals that row; every key whose latest version is withdrawn is absent from bronze; and every key whose latest version is visible is in bronze, so a missed withdrawal fails. A key on a line that failed to parse keeps its last version and is not compared

### Published

Not published itself.

## `solar.ssn_bronze`

**Layer:** bronze · **Status:** active · **Changed in:** 6.0.0

Every line of SIDC's (Royal Observatory of Belgium) daily total sunspot number file since 1818, with its uncertainty, observation count and definitive flag. About 76,000 rows. Rebuilt as an exact copy each run.

### Derived from

- **SIDC daily total sunspot number:** the whole file. Kept: the downloaded file.

**Reproducible:** yes, from the file; every value equals its raw line

### Writer

ionis-apps solar-ssn-download then solar-ssn-ingest, daily

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `solar-ssn-download` | IONIS-AI/ionis-apps | SIDC file | yes |
| `solar-ssn-ingest` | IONIS-AI/ionis-apps | the downloaded file | yes |

### Consumers

| Consumer | Use |
|---|---|
| solar.silver build | the daily sunspot number |
| the daily health check | freshness |

### Storage

MergeTree, partitioned by `none`, ordered by `(source_file, line_no)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `observed_on` | Nullable(Date32) |  | Year;Month;Day | as sent |  |  |
| `decimal_year` | Nullable(Float64) |  | DecimalDate | as sent |  |  |
| `ssn` | Nullable(Int16) |  | daily total sunspot number; NULL where the source gives -1 | 0-600 | NULL: SIDC gives -1 (no value) |  |
| `ssn_stddev` | Nullable(Float32) |  | SNerror; NULL where -1 | as sent | NULL: SIDC gives -1 |  |
| `observations` | Nullable(UInt16) |  | Nobs | as sent |  |  |
| `definitive` | Nullable(UInt8) |  | 1 definitive, 0 provisional | as sent |  |  |
| `line_no` | UInt32 |  | line in the file | positive |  |  |
| `raw_line` | String |  | the line as the file holds it | eight fields |  |  |
| `parse_error` | String |  | why the line could not be read | empty (no line has failed) |  |  |
| `source_file` | LowCardinality(String) |  | source file name | sidc_ssn_daily.csv |  |  |
| `ingested_at` | DateTime |  | load time | not in the future |  |  |

### Freshness

- **Expected lag:** up to a month and a half: SIDC publishes the daily series once a month, through the end of the previous month (the file fetched 2026-12-19 ends 2026-11-30). solar-ssn-refresh fetches daily, so a new month is loaded the day after SIDC publishes it
- **Settle:** Never final in place: SIDC revises the daily series. Every version is kept in solar.ssn_versions with when it was first seen; silver reads the value as it was known at time t.
- **Check:** from the 15th of a month the newest day is no earlier than the last day of the previous month; before the 15th, no earlier than the last day of the month before that. The 15th is our margin, not SIDC's date: its December 2026 update was in the file by the 11th. (The bronze audit, C14-04, read it against the old 3-day target.)

### Reconciliation

- Against **the SIDC file:** every line loaded, and every value equals its raw line

### Published

Not published itself.

## `solar.ssn_versions`

**Layer:** bronze · **Status:** active · **Changed in:** 6.0.0

Every version of SIDC's daily sunspot number, with when we first saw it: provisional, then definitive. The value as of time t is the latest version first seen at or before t.

### Derived from

- **SIDC daily total sunspot number:** every kept copy of the file, in fetch order. Kept: dated raw copies with their .meta.json, never overwritten.

**Reproducible:** yes, from the kept copies (2026-12-11 on); versions before them are only what the first copy held

### Writer

ionis-apps solar-versions, one program for all five versions tables. It reads the kept copies in history/ in fetch order and appends what each changes (solar-versions.timer, hourly at :50; no outbound call). The backfill is the same program over the copies already kept

### Consumers

| Consumer | Use |
|---|---|
| solar.silver build (planned) | the value as of each observation: among versions with first_seen <= t, the greatest copy_order; none if it is withdrawn |

### Storage

MergeTree, append-only: a load adds a row for a key only when its values differ from that key's latest version (or, across the downloader fix, the same values with an earlier first_seen), and a withdrawn row when a complete copy no longer holds the key; nothing is updated or deleted, partitioned by `none`, ordered by `(observed_on, ingested_at)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `observed_on` | Date32 | UTC | the day (ssn_bronze.observed_on); Date32 holds 1818 on here, as in ssn_bronze (76,305 distinct days) | 1818 on |  |  |
| `ssn` | Nullable(Int16) |  | daily total sunspot number; NULL where SIDC publishes -1 | 0 or more |  |  |
| `ssn_stddev` | Nullable(Float32) |  | its standard deviation | as sent |  |  |
| `observations` | Nullable(UInt16) |  | number of observations | as sent |  |  |
| `definitive` | Nullable(UInt8) |  | 1 definitive, 0 provisional | 0, 1 |  |  |
| `withdrawn` | UInt8 |  | 1: the key is gone from this copy (values NULL); it has no as-of value from first_seen on. Only a copy in which every line parsed can withdraw; for NOAA, coverage runs from 00:00 UTC seven days before the fetch's UTC date to the fetch time, by NOAA's window policy | 0, 1 |  |  |
| `copy_order` | DateTime64(3, 'UTC') | UTC | the kept copy's fetched_at as recorded, unadjusted; orders the versions of one key, newest wins | 2026-12-11 or later |  |  |
| `first_seen` | DateTime64(3, 'UTC') | UTC | when the response holding this version was received: the kept copy's fetched_at. Copies kept before the downloaders' B6 fix stamped the request start, so for them fetched_at + 5 minutes + 1 second (the downloaders' timeout, which no unit overrides, plus the truncated second). A copy whose .meta.json has fetched_at_kind = receipt is new; one without it is old. New receipts are rounded up to the millisecond. For asof_known = 0, the first kept copy's time, an upper bound | 2026-12-11 or later |  |  |
| `asof_known` | UInt8 |  | 1: first appeared between the previous kept copy and first_seen; 0: already in the first kept copy, published at an unknown earlier time (SOURCE-1) | 0, 1 |  |  |
| `source_file` | String |  | the kept raw copy, relative to the raw directory | history/YYYY/MM/DD/HHMMSS-<file>.gz |  |  |
| `source_sha256` | String |  | SHA-256 of that copy's content, from its .meta.json or computed | 64 hex characters |  |  |
| `ingested_at` | DateTime |  | load time | not in the future |  |  |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | as-of unknown before the raw layer Dated raw copies of this feed are kept from 2026-12-11 (ionis-apps raw layer). Until then each download overwrote the last and the bronze table was replaced whole, so when a value first appeared, and what it was before a revision, is lost. Every version in the first kept copy is stored with asof_known = 0 and first_seen = that copy's receipt bound (for a copy kept before the downloaders' fix, its recorded fetch time + 5 min 1 s), an upper bound on when it was published. |  | all with asof_known = 0 versions | hindcast use is unaffected. An as-of join takes the latest version with first_seen <= t, asof_known 0 or 1: a baseline value is valid from its stored first_seen on, which for a legacy copy is 5 min 1 s after its recorded fetch time. An observation with no version first_seen <= its time has no as-of value; silver takes the latest version, if one exists, and flags the row hindcast; with none, the value stays NULL. |

### Freshness

- **Expected lag:** as solar.ssn_bronze, plus up to an hour: solar-versions runs hourly at :50
- **Check:** the newest kept copy of the feed has a row in solar.ingest_log (copies processed, not values changed: an unchanged copy adds no version)

### Reconciliation

- Against **the kept raw copies:** replaying every kept copy in fetch order reproduces the table
- Against **the bronze snapshot:** for every key bronze holds with no parse error, the latest version is not withdrawn and equals that row; every key whose latest version is withdrawn is absent from bronze; and every key whose latest version is visible is in bronze, so a missed withdrawal fails. A key on a line that failed to parse keeps its last version and is not compared

### Published

Not published itself.

## `solar.silver`

**Layer:** silver · **Status:** planned · **Changed in:** 6.0.0

Every solar and geomagnetic observation at its native resolution, one row per series, time and version: Kp and ap every 3 hours, Hp30 and ap30 every 30 minutes, NOAA's estimated Kp, each DRAO 10.7 cm flux reading, SIDC's daily sunspot number, GOES X-ray flux and L1 solar wind by the minute. Never aggregated: a daily flux, an interval's X-ray peak or an hourly mean is a reader's. Versioned series keep every version with when it was first seen, so a value can be read as of any time. Built in full by scripts/silver/build_production.sh solar, which renames the old 3-hourly table to solar.silver_v1 (retired, kept) on its first run.

### Planned (not built yet)

The fix package builds to this:

- one row per observation and version; aggregation happens only in a reader or gold
- a row's key is (series, observed_at, source, julian, carrington) and its version copy_order; the storage order_by is not a key. An SFI reading's key is observed_at with julian and carrington, never observed_at alone: two readings DRAO publishes in one hour share observed_at (RULE-2)
- the as-of join (RULE-1) can run here or in the extract (E2): the rule fixes its result, not its place
- a missing value is NULL, never 0; a minute or interval with no row is no observation
- the primary GOES X-ray satellite by date (RULE-3): g16 to 2025-04-07, its last day in the archive and the day NCEI dates GOES-19's takeover of GOES-East; g18 from 2025-04-08, SWPC's primary in services.swpc.noaa.gov/json/goes/instrument-sources.json (read 2026-12-22). NOAA publishes no dated history; a dated one replaces this list

### Derived from

- Tables: `solar.kp_versions`, `solar.kp_noaa_versions`, `solar.hp30_versions`, `solar.sfi_versions`, `solar.ssn_versions`, `solar.goes_xrs_1m_bronze`, `solar.dscovr`, `solar.dscovr_m1m_bronze`, `solar.dscovr_f1m_bronze`

**Reproducible:** yes; rebuilt from the versions and bronze tables at any time

### Writer

one curation program, built to these rules, daily

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `scripts/silver/build_production.sh solar (build SQL scripts/silver/solar.silver/)` | IONIS-AI/ionis-core | the nine tables in derived_from | no |

### Consumers

| Consumer | Use |
|---|---|
| IONIS model training (V28) | a hindcast (E2's V28 policy): the final values (is_latest) of SFI, Kp, Hp30, the solar wind and X-ray at each observation's time, from one frozen snapshot of this table (RULE-1) |
| signature builds | solar conditions per signature |
| gold solar tables | the published solar datasets and ham-stats.com's figures, built from here (solar.dscovr OURS-4) |

### Storage

MergeTree, partitioned by `series, toYear(observed_at)`, ordered by `(series, observed_at, source)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `series` | LowCardinality(String) |  | the quantity: kp, ap, kp_noaa, hp30, ap30, sfi_observed, sfi_adjusted, ssn, xrs_long, xrs_short, bt, bx_gsm, by_gsm, bz_gsm, speed, density, temperature | one of these |  |  |
| `observed_at` | DateTime64(3, 'UTC') | UTC | start of the interval (Kp, Hp30, minute), the reading time as DRAO publishes it (SFI, fluxdate + fluxtime), or 00:00 of the day (SSN) | by series: SSN from 1818, Kp from 1932, Hp30 from 1985, SFI from 2004, X-ray from 2017, solar wind from 2016 |  |  |
| `interval_s` | UInt32 | seconds | the series' native interval | 10800, 1800, 60, 86400; 0 for an SFI reading |  |  |
| `source` | LowCardinality(String) |  | who measured it: gfz, noaa, drao, sidc, a GOES satellite (g16 to g19), or the solar-wind feed and spacecraft (rtsw-7day, rtsw-SOLAR1, rtsw-ACE, ncei-dscovr) | present |  |  |
| `value` | Nullable(Float64) |  | the value as published, in the series' unit (sfu, W/m², nT, km/s, cm⁻³, K) | as published | missing, or withdrawn (RULE-1) |  |
| `julian` | Nullable(Float64) |  | an SFI reading's julian date, part of its key (solar.sfi_versions) | as sent | not an SFI series |  |
| `carrington` | Nullable(Float64) |  | an SFI reading's Carrington time, part of its key (solar.sfi_versions) | as sent | not an SFI series |  |
| `definitive` | Nullable(UInt8) |  | 1 definitive, 0 provisional, as the source flags it | 0, 1 | the source flags none |  |
| `first_seen` | Nullable(DateTime64(3, 'UTC')) |  | when this version was first seen, from the versions table (RULE-1) | 2026-12-11 on | a series without versions |  |
| `copy_order` | Nullable(DateTime64(3, 'UTC')) |  | orders the versions of one key, newest last (RULE-1) | 2026-12-11 on | a series without versions |  |
| `asof_known` | Nullable(UInt8) |  | 1: first_seen is when it appeared; 0: it was in the first kept copy, published earlier at an unknown time | 0, 1 | a series without versions |  |
| `withdrawn` | Bool |  | this version is the key's removal from the source (RULE-1) | true or false |  |  |
| `is_latest` | Bool |  | the key's version with the greatest copy_order: the hindcast value (RULE-1) | true or false |  |  |
| `burst` | Bool |  | an SFI reading above 1.5 times its day's median reading (RULE-2) | true or false |  |  |
| `xrs_fallback` | Bool |  | an X-ray value taken from another satellite because the primary had no record or a NULL flux that minute (RULE-3); source names the satellite used | true or false |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | stale and can't be rebuilt |  | the installed table: newest interval 2026-09-21; its build needs solar.xray_bronze, retired on 2026-09-25 | replaced by this spec's build, from goes_xrs_1m_bronze |
| OURS-2 | the daily flux averages radio bursts in |  | the installed table: 69 days differ from the median of their readings by more than 5%; 2019-09-17 stores 593.6, the mean of 68.1, 67.5 and a 1645.2 burst | every reading kept with a burst flag (RULE-2) |
| OURS-3 | one of two readings for an hour kept |  | the installed table: built before sfi_bronze kept both lines of a day-hour | every reading kept (RULE-2) |

### Silver rules

| Id | Rule | Covers | Output | Test | Credit | Status |
|---|---|---|---|---|---|---|
| RULE-1 | **every version kept; the as-of value.** Kp, ap, NOAA's Kp, Hp30, ap30, SFI and SSN come from their versions tables, one row per version. The value of a key as of time t is the version with the greatest copy_order among those with first_seen at or before t. If that version is withdrawn, the key has no value at t: an older version is never taken in its place, so a withdrawn value is never resurrected. A key with no version first seen by t has no as-of value; a hindcast reader takes is_latest instead and says so. asof_known 0 marks a version that was already published when kept copies began (the SOURCE-1 of each versions table): its first_seen is an upper bound, and an as-of read before it is a hindcast. The X-ray and solar-wind minutes have no versions: they are hindcast only, the latest processing, and an as-of read at t takes a minute only once it has ended (observed_at plus 60 seconds at or before t). The join to an observation's time can run here or in the extract (E2); either gives these values | solar.kp_versions SOURCE-1, solar.kp_noaa_versions SOURCE-1, solar.hp30_versions SOURCE-1, solar.sfi_versions SOURCE-1, solar.ssn_versions SOURCE-1 | keep | fixtures: a minute starting 12:00 is read as of 12:01, not as of 12:00:15; two versions first seen 12-12 and 12-15 give the first as of 12-14 and the second as of 12-16; a withdrawal first seen 12-18 gives no value as of 12-19, not the 12-15 version, and is the latest; without it, as of 12-11 there is no value; a copy ordered later wins once both are first seen, even with the earlier first_seen |  | settled |
| RULE-2 | **every SFI reading kept, bursts flagged.** Each DRAO reading is its own row, keyed as solar.sfi_versions keys it (time, julian date and Carrington time), so two readings in one hour are both kept (SOURCE-2: 50 such lines). burst is set where a reading's observed flux exceeds 1.5 times the median of its UTC day's readings, latest versions: a radio burst, a real measurement but not the quiet-Sun flux (SOURCE-1, up to 1645.2 sfu). The stored flag is the hindcast's; an as-of read at t recomputes it from the day's readings as of t (RULE-1), so a later correction never changes what was known then. A reader's daily flux is the median of the day's readings without a burst. The adjusted flux of a burst reading is flagged with it | solar.sfi_bronze SOURCE-1, solar.sfi_bronze SOURCE-2 | flag | fixtures: readings of 68.1, 67.5 and 1645.2 on one day flag only the 1645.2; two readings in one hour are both kept; a day of 150, 152 and 149 flags none |  | settled |
| RULE-3 | **GOES X-ray, one satellite per minute, the latest version.** The X-ray flux (xrsb, 0.1-0.8 nm, as xrs_long; xrsa, 0.05-0.4 nm, as xrs_short) is one row per minute: the latest processing version of the satellite's day (v2-2-2 over v2-2-1, SOURCE-1) from the primary satellite on that date in planned; where the primary has no record that minute, or a record with a NULL flux (a missing measurement either way), the next in the order g19, g18, g17, g16 (the newest first, the primary left out) with a flux that minute, with xrs_fallback set and source naming the satellite used. Each series chooses alone, so xrs_long and xrs_short of one minute can come from different satellites. Where no satellite has a flux, the row is the primary's (or, without one, the first in that order with a record) with a NULL value. NOAA publishes no dated history of its primary X-ray satellite, so the dates in planned are ours, with their sources | solar.goes_xrs_1m_bronze SOURCE-1 | flag | fixtures: a g16 minute in 2024 in both versions gives one row from v2-2-2; a 2024 minute g16 lacks, with g18 and g19 both present, takes g19 with xrs_fallback; a primary record with a NULL flux takes another satellite's value with xrs_fallback; a 2026 minute takes g18 |  | settled |
| RULE-4 | **the real-time solar wind, read with FINAL, by spacecraft.** solar.dscovr is read with FINAL, so a minute two spacecraft reported before a merge is one row (SOURCE-1), and its source names the feed and spacecraft from source_file (rtsw-7day before 2026-07; rtsw-SOLAR1 or rtsw-ACE from 2026-09-05). A NULL stays NULL, a minute with nothing is no row, and Bt is as sent, never computed from the components (SOURCE-4). The real-time density reads about a quarter of an independent one (SOURCE-6), so it is kept as sent under its source, never pooled with the archive's, and V28 reads density from the archive only | solar.dscovr SOURCE-1, solar.dscovr SOURCE-4, solar.dscovr SOURCE-6 | column | fixtures: two rows for one minute read with FINAL give the later updated_at's; a rtsw-1m/ACE row gives source rtsw-ACE; a null speed stays NULL |  | settled |
| RULE-5 | **the NCEI archive, latest version, good minutes.** The NCEI magnetometer and Faraday-cup minutes (2016-07-26 to 2026-06-29) come from the latest file of each day, by its production date (SOURCE-1: 64 days in two or more files), as source ncei-dscovr. A minute whose overall_quality isn't 0 has NULL values. Where the real-time feed and the archive both hold a minute, both rows are kept under their own source; a reader picks one and never averages them | solar.dscovr_m1m_bronze SOURCE-1, solar.dscovr_f1m_bronze SOURCE-1 | keep | fixtures: a day in files produced 06-27 and 06-28 takes the 06-28 file; a quality-1 minute has NULL values; a minute in both the archive and the real-time feed is two rows |  | settled |

### Freshness

- **Expected lag:** 1 day
- **Check:** every series' newest row is within 2 days of its source's

### Reconciliation

- Against **the versions tables:** silver holds each version row of each, once
- Against **solar.goes_xrs_1m_bronze:** one row per series and minute where any satellite has a record

### Published

Never published: the public solar datasets and figures come from gold tables built on it.

## `solar.silver_v1`

**Layer:** silver · **Status:** retired · **Changed in:** 6.0.0

The old solar.silver: every solar parameter on one 3-hour grid (Kp's), the day's mean flux and sunspot number carried across the day's eight intervals, the X-ray peak per interval. Stale since 2026-09-21 and can't be rebuilt (its X-ray input is retired). Renamed from solar.silver by build_production.sh solar when the new solar.silver (D9) replaced it; kept, not deleted.

### Derived from

- Tables: `solar.kp_bronze`, `solar.sfi_bronze`, `solar.ssn_bronze`, `solar.xray_bronze`

**Reproducible:** no; solar.xray_bronze was retired on 2026-09-25

### Writer

none (retired)

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `scripts/populate_solar_silver.sh` | IONIS-AI/ionis-core | the four bronze tables, into the old name solar.silver: retired, it refuses to run (it would truncate the new solar.silver, and its X-ray input is retired) | no |

### Consumers

| Consumer | Use |
|---|---|
| hand-run signature builds in IONIS-AI/ionis-core scripts/: populate_signatures.sh, populate_signatures_v2_terrestrial.sh, populate_continuous.sh, populate_stratified.sh, populate_rbn_signatures.sh, populate_pskr_signatures.py, populate_contest_signatures.sh, populate_dxpedition_paths.sh, populate_dxpedition_contest_paths.sh | read the retired table (repointed from solar.silver to solar.silver_v1 by name only, D9) until gold v2 (E1) replaces them; make test checks no script reads these columns through solar.silver (scripts/silver-checks/old_solar_columns.sh) |

### Storage

ReplacingMergeTree(built_at), partitioned by `toYear(observed_at) - toYear(observed_at) % 10`, ordered by `(observed_at)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `observed_at` | DateTime64(0) | UTC | start of the 3-hour interval | 1932 to 2026-09-21 |  |  |
| `kp` | Nullable(Float32) |  | planetary K | 0 to 9 | no observation |  |
| `ap` | Nullable(UInt16) |  | ap, Kp's linear equivalent | 0 to 400 | no observation |  |
| `sfi_observed` | Nullable(Float32) | sfu | the day's mean observed 10.7 cm flux, bursts averaged in | as computed | no reading that day |  |
| `sfi_adjusted` | Nullable(Float32) | sfu | the day's mean flux adjusted to 1 AU | as computed | no reading that day |  |
| `ssn` | Nullable(Int16) |  | the day's sunspot number | as published | unobserved |  |
| `xray_short_max` | Nullable(Float64) | W/m² | 0.05-0.4 nm peak in the interval | as computed | before 2026-09-15 |  |
| `xray_long_max` | Nullable(Float64) | W/m² | 0.1-0.8 nm peak in the interval | as computed | before 2026-09-15 |  |
| `built_at` | DateTime |  | when the row was built | a build time |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | stale and can't be rebuilt |  | newest interval 2026-09-21; its build needs solar.xray_bronze, retired on 2026-09-25 | retired; solar.silver replaces it |
| OURS-2 | the daily flux averages radio bursts in |  | 69 days differ from the median of their readings by more than 5% | retired; solar.silver flags bursts (RULE-2) |

### Freshness

- **Expected lag:** none (retired)
- **Check:** none

### Reconciliation


### Published

Never published.

## `solar.iri_lookup`

**Layer:** gold · **Status:** active · **Changed in:** 1.1.0

IRI-2020 model ionosphere, precomputed: the F2 critical frequency and peak height and the E-layer critical frequency for every 4-character grid square in the signature tables, each UTC hour, month and solar-flux bucket. About 319 million rows. A model output, not an observation. Published as the IRI atlas (v1.0).

### Derived from

- **IRI-2020 model:** the model, run for each grid, hour, month and flux bucket. Kept: the model version used.
- Tables: `the grid squares in the signature tables`

**Reproducible:** not from the repository as it stands: the script defaults to 10-sfu buckets, the table holds 5 (OURS-2)

### Writer

ionis-core scripts/populate_iri_lookup.py, run by hand

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `populate_iri_lookup.py` | IONIS-AI/ionis-core | signature grids, IRI-2020 | no |

### Consumers

| Consumer | Use |
|---|---|
| ham-stats.com | ionosphere figures by grid |
| IRI atlas dataset | published as iri-atlas (v1.0), via an exported array file |

### Storage

ReplacingMergeTree, partitioned by `none`, ordered by `(grid_4, hour, month, sfi_bucket)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `grid_4` | FixedString(4) |  | Maidenhead field and square | a real grid square |  |  |
| `hour` | UInt8 | UTC | UTC hour | 0-23 |  |  |
| `month` | UInt8 |  | month | 1-12 |  |  |
| `sfi_bucket` | UInt16 | solar flux units | bucket centre, 70 to 240 in steps of 5 (the column comment says 10) | 70-240, a multiple of 5 |  |  |
| `foF2` | Float32 | MHz | F2 critical frequency, MHz | 0.1-30 MHz |  |  |
| `hmF2` | Float32 | km | F2 peak height, km | 150-700 km |  |  |
| `foE` | Float32 | MHz | E-layer critical frequency, MHz | 0.3-5 MHz |  |  |
| `updated_at` | DateTime |  | when the row was computed | not in the future |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | 38 grid squares that don't exist | 383,040 | e.g. GV37, DW04, MZ27, taken from signature tables whose invalid grids passed curation; 13 lie past the pole and give NaN for foF2 and hmF2 (63,648 rows) | valid squares only |
| OURS-2 | can't be reproduced from the repository |  | the script defaults to steps of 10; the table holds 35 buckets in steps of 5; the column comment says 10 | the script's default matches the table, and the comment is corrected |
| OURS-3 | 708 valid squares missing |  | it covers the squares seen in signatures, not all 32,400 | every valid square |

### Freshness

- **Expected lag:** none; recomputed by hand
- **Check:** none

### Reconciliation


### Published

| Figure | Where | Conforms to | Meaning | Query |
|---|---|---|---|---|
| iri-atlas (v1.0) | SourceForge | none: v1.0 predates the spec | this table's values, exported to an array file | `SELECT * FROM solar.iri_lookup` |
| ionosphere figures by grid | ham-stats.com | — | IRI-2020 model values, not observations | `SELECT foF2, hmF2, foE FROM solar.iri_lookup WHERE grid_4 = ? AND hour = ? AND month = ? AND sfi_bucket = ?` |

**Privacy of iri-atlas (v1.0):** no station data: a model output
**Privacy of ionosphere figures by grid:** no station data: a model output

## `solar.ingest_log`

**Layer:** meta · **Status:** active · **Changed in:** 6.0.0

The load log for the DSCOVR archive and GOES X-ray tables, one row per file loaded, and for the solar *_versions loaders, one row per kept raw copy processed (5.1.0), even when it adds no version.

### Derived from


**Reproducible:** no; it records loads as they happen

### Writer

dscovr-archive-ingest, goes-xrs-ingest, and solar-versions (one row per kept copy it processes, for all five *_versions tables), which ships with the ionis-apps B6 change

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `dscovr-archive-ingest` | IONIS-AI/ionis-apps | DSCOVR archive files | no |
| `goes-xrs-ingest` | IONIS-AI/ionis-apps | GOES XRS files | yes |

### Consumers

| Consumer | Use |
|---|---|
| the ingesters and versions loaders | skip files already loaded |
| the daily health check | versions freshness (newest kept copy processed) |

### Storage

ReplacingMergeTree, partitioned by `none`, ordered by `(file_path)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `file_path` | String |  | source file, relative to the solar data dir | a DSCOVR or GOES archive file, or a kept raw copy (history/YYYY/MM/DD/HHMMSS-<file>.gz) |  |  |
| `file_size` | UInt64 |  | bytes at load time | positive |  |  |
| `row_count` | UInt64 |  | rows loaded from the file | 1440 for a DSCOVR/GOES day; for a kept copy, the versions stored with that copy as source_file, counted after the insert (so a retry counts an earlier attempt's rows too), often 0. Written only once that count is verified |  |  |
| `skipped_rows` | UInt64 |  | records not loaded; for a kept copy, keys unchanged from their latest version | zero for DSCOVR/GOES; any for a kept copy |  |  |
| `loaded_at` | DateTime |  | load time, UTC | not in the future |  |  |
| `elapsed_ms` | UInt32 |  | processing time | under 10 minutes |  |  |
| `hostname` | LowCardinality(String) |  | host that loaded the file | present |  |  |

### Freshness

- **Expected lag:** as the tables it logs
- **Check:** none

### Reconciliation

- Against **solar.dscovr_f1m_bronze, dscovr_m1m_bronze and goes_xrs_1m_bronze:** every logged file's row count equals its rows in the table
- Against **the solar *_versions tables:** every logged kept copy's row count equals the versions whose source_file is that copy

### Published

Not published.

## `station.device`

**Layer:** silver · **Status:** planned · **Changed in:** 6.0.0

The station registry's devices: one row per WsprDaemon receiver at one site, with an opaque code that is never reused. A device is a receiver the source names; a site (station.site) is a callsign at a square. They are kept apart: several devices can share a site, and neither is inferred from the other. WSPRnet names no device, so its sites have none. Versioned with station.site. Not built yet.

### Planned (not built yet)

The fix package builds to this:

- about 230 devices: 227 distinct (rx_sign, rx_id) in June 2025's wspr.wsprdaemon_raw, measured 2026-12-23

### Derived from

- Tables: `wspr.wsprdaemon_silver`, `station.site`

**Reproducible:** yes; rebuilt with station.site from the same inputs and the previous registry_version

### Writer

the build that writes station.site, in the same run and registry_version (RULE-1)

### Consumers

| Consumer | Use |
|---|---|
| IONIS model training (V28) | per-receiver work (noise, health, DC5's witness) by device code; two devices at one site are never pooled by accident |

### Storage

MergeTree, partitioned by ``, ordered by `(registry_version, device_id)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `registry_version` | UInt32 |  | the station.site build that wrote the row | 1 and up |  |  |
| `device_id` | UInt32 |  | the device's opaque code: never reused, never changed (RULE-1) | 1 and up; a separate sequence from site_id |  |  |
| `site_id` | UInt32 |  | the station.site the device's rows place it at (RULE-1) | a site_id of the same registry_version |  |  |
| `rx_sign` | String |  | the site name as WsprDaemon serves it, case kept | as wspr.wsprdaemon_silver rx_sign |  |  |
| `rx_id` | String |  | the receiver id at the site, as served, case kept | as wspr.wsprdaemon_silver rx_id |  |  |
| `status` | Enum: active, withdrawn |  | withdrawn when the previous version had the device and no evidence remains | active or withdrawn |  |  |
| `first_seen` | Nullable(DateTime) | UTC | the device's earliest row | a time | withdrawn |  |
| `last_seen` | Nullable(DateTime) | UTC | the device's latest row | a time | withdrawn |  |
| `n_days` | UInt32 |  | distinct UTC days with rows | 0 only when withdrawn |  |  |
| `n_rows` | UInt64 |  | the device's accepted rows | 0 only when withdrawn |  |  |

### Silver rules

| Id | Rule | Covers | Output | Test | Credit | Status |
|---|---|---|---|---|---|---|
| RULE-1 | **a device is one WsprDaemon receiver at one site, coded like a site.** A device's key is rx_sign and rx_id as served, case kept (SOURCE-6, SOURCE-20), and the site its rows give: the station.site key of rx_sign, upper-cased, and the square of its locator. Its evidence is the receiver ends station.site RULE-1 accepts from wspr.wsprdaemon_silver; an excluded receiver has no device. Two receivers of one site (KIWI_0 and KIWI_1 under W7WKR) are two devices with one site_id; KIWI_0 and kiwi_0 are two devices, since rx_id is kept as served; a receiver whose rows move to a second square is a second device at the second site, with its own dates. WSPRnet names no device, so its rows place a site and no device, and a site is never inferred from devices or a device from a site. device_id is a sequence of its own, assigned as station.site RULE-4 assigns site_id: the previous version's keys keep theirs, new keys take the next ids in order of first_seen, then rx_sign, rx_id and site_id bytewise, never freed, withdrawn when the evidence is gone. A device's counts are its own rows, never its site's | wspr.wsprdaemon_raw SOURCE-6, wspr.wsprdaemon_raw SOURCE-20 | column | fixtures: KIWI_0 and KIWI_1 at one site are two devices, one site_id; KIWI_0 and kiwi_0 two devices; a receiver at a second square a second device and site; a WSPRnet receiver a site and no device; a device in the previous version keeps its id |  | settled |

### Freshness

- **Expected lag:** as station.site
- **Check:** written in the same build and registry_version as station.site

### Reconciliation

- Against **wspr.wsprdaemon_silver:** every accepted receiver end belongs to exactly one device (station.site RULE-1's exclusions aside); every device's site_id is a site of the same version; every device_id of the previous version is in the new one

### Published

Not published: codes stay internal.

## `station.site`

**Layer:** silver · **Status:** planned · **Changed in:** 6.0.0

The lab-wide station registry's sites: one row per callsign at one 4-character square, with an opaque code that is never reused, the locators its evidence gave, its dates and how far it can be trusted as a fixed place. It records evidence and never guesses: no callsign is merged with another, and any learned alias resolution is the training run's, inside its folds (M2). Versioned: every build writes a new registry_version. WSPR and WsprDaemon only for now; RBN, PSK Reporter and contest are added with their builds. Not built yet.

### Planned (not built yet)

The fix package builds to this:

- about 143,000 sites from June 2025's bronze (distinct callsign and square at either end, before silver's rejects), measured 2026-12-23
- a new database, station: cross-source, so neither wspr nor data_mgmt; its DDL and grants are on the build list

### Derived from

- Tables: `wspr.silver`, `wspr.wsprdaemon_silver`, `wspr.bronze`, `wspr.wsprdaemon_raw`

**Reproducible:** yes; rebuilt from the silver tables' accepted rows, their bronze locators and the previous registry_version (RULE-4)

### Writer

the curation program that builds the silver tables, after wspr.silver and wspr.wsprdaemon_silver and before their codes are written (RULE-4)

### Consumers

| Consumer | Use |
|---|---|
| wspr.silver | tx_code and rx_code are the site_id of each end's key |
| station.device | a device belongs to one site |
| IONIS model training (V28) | per-station work by code, never by callsign; DC5 finds a witness's site by its silver rows' rx_code, never by callsign, and recomputes status in its folds (RULE-3); the extract names the registry_version |

### Storage

MergeTree, partitioned by ``, ordered by `(registry_version, site_id)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `registry_version` | UInt32 |  | the build that wrote the row, one more than the last (RULE-4) | 1 and up |  |  |
| `built_at` | DateTime | UTC | when that build ran | a time |  |  |
| `site_id` | UInt32 |  | the site's opaque code: never reused, never changed (RULE-4) | 1 and up |  |  |
| `callsign` | String |  | the callsign as reported, upper-case, every suffix kept (RULE-2) | passes the silver table's own callsign rule |  |  |
| `square` | FixedString(4) |  | the 4-character square: with callsign, the site's key (RULE-2) | Maidenhead square, AA00 to RR99 |  |  |
| `locator` | String |  | the longest locator the evidence gave, where they agree; the square where they conflict (RULE-2) | 4 or 6 characters, upper-case |  |  |
| `locators` | Array(String) |  | every distinct locator the evidence gave, upper-case, sorted (RULE-2) | one or more; empty only when withdrawn |  |  |
| `status` | Enum: verified, provisional, portable, ambiguous, withdrawn |  | how far the site can be trusted as a fixed place (RULE-3) | one of the five |  |  |
| `first_seen` | Nullable(DateTime) | UTC | the earliest evidence time | a time | withdrawn: no evidence remains |  |
| `last_seen` | Nullable(DateTime) | UTC | the latest evidence time | a time | withdrawn |  |
| `n_days` | UInt32 |  | distinct UTC days with evidence | 0 only when withdrawn |  |  |
| `n_rows` | UInt64 |  | evidence ends counted (RULE-1) | 0 only when withdrawn |  |  |
| `sources` | Array(Enum: wspr_tx, wspr_rx, wd_tx, wd_rx) |  | which silver table and end the evidence came from, sorted | one or more; empty only when withdrawn |  |  |

### Silver rules

| Id | Rule | Covers | Output | Test | Credit | Status |
|---|---|---|---|---|---|---|
| RULE-1 | **evidence is an accepted silver row's station at one end.** Each accepted row of wspr.silver and wspr.wsprdaemon_silver gives two ends: its transmitter (tx_call) and its receiver (rx_call, or rx_sign). The locator is bronze's as reported (ADR 0006), null bytes stripped and upper-cased: wspr.bronze's grid and reporter_grid by spot_id, and wspr.wsprdaemon_raw's tx_loc and rx_loc by bronze's key (time, rx_sign, rx_id, tx_sign, wd_band), never its hashed id. A row silver rejected is no evidence at either end, so a missing, short, 8-character or invalid locator never arrives: silver's own locator rules reject the row. An end is excluded, and counted by reason, when it is no station: a placeholder_receiver or receiver_multi_field receiver, or a transmitter named on RULE-15's placeholder list (SOURCE-22, wspr.silver RULE-15 and RULE-16), a WsprDaemon receiver name judged as wspr.silver RULE-19 judges it (a placeholder upper-cased and less anything from its first - or _, or a name wspr.silver flags receiver_multi_field in that hour); the receiver of a row with rx_grid_from_tx, whose subsquare is the transmitter's (SOURCE-19); or a WsprDaemon transmitter with tx_hashed (wspr.wsprdaemon_raw SOURCE-19), a callsign from a hash that can collide, and the transmitter of a WSPR row wspr.wsprdaemon_link pairs with it. The other end of such a row still counts. Every other end is evidence for the site its callsign and square name (RULE-2). The key is the link to the site's rows: no list of rows is stored | wspr.bronze SOURCE-22, wspr.bronze SOURCE-19, wspr.wsprdaemon_raw SOURCE-19 | reject | fixtures: N0CALL and a receiver_multi_field receiver give no site; an rx_grid_from_tx receiver is excluded and its transmitter kept; a hashed WsprDaemon transmitter is excluded; a row silver rejected (empty or 8-character locator) is no evidence; an ordinary receiver is |  | settled |
| RULE-2 | **a site is one callsign at one square, never merged with another.** The key is the callsign as reported, upper-cased with every suffix kept, and the locator's first four characters: K1ABC, K1ABC/P and W7WKR-2 are three sites, and k1abc is K1ABC. The key is never the full locator, so a subsquare seen later never changes a site or its code. locators lists the distinct locators the evidence gave. They agree when each is a prefix of the longest (FN42 and FN42AB): locator is then the longest. They conflict when two 6-character ones differ (FN42AB and FN42CD): locator is the square and the site is ambiguous (RULE-3); nothing is resolved. A callsign at a second square is a second site with its own dates, however it got there. No callsign is joined to another: a base call and its suffixed forms, a WsprDaemon site name and the name WSPRnet shows (wspr.wsprdaemon_raw SOURCE-20), or several names reporting from one site (wspr.bronze SOURCE-23), stay apart. Learning that two sites are one station is the training run's, fitted inside its folds (M2), so no alias can cross a held-out split. first_seen, last_seen, n_days, n_rows and sources summarise the site's evidence | wspr.wsprdaemon_raw SOURCE-20, wspr.bronze SOURCE-23 | column | fixtures: FN42 and FN42ab are one site, locator FN42AB; FN42AB and FN42CD one site, locator FN42; K1ABC and K1ABC/P two sites; k1abc is K1ABC; K1ABC at FN42 then EM12 two sites with their own dates; WsprDaemon's w7wkr-2 and WSPRnet's W7WKR two sites |  | settled |
| RULE-3 | **status is a fixed rule of counts; a common location is never promoted.** status says how far a site can be trusted as a fixed place; DC5's witness test is its reader. ambiguous: the locators conflict (RULE-2). portable: the callsign ends in /P, /M, /MM or /AM. verified: neither, and evidence on 7 or more distinct UTC days. provisional: every other site with evidence. withdrawn: the previous registry_version had the site and no evidence remains (RULE-4). The first that applies wins: withdrawn, ambiguous, portable, verified, provisional. Status follows the evidence and can change either way between versions; the code never does. Being a callsign's most-seen square verifies nothing: a second square seen on 7 days is verified as well, so a station that moved, or keeps two homes, has two verified sites, and one seen on 6 days is provisional. A verified site is a square, never a point, and a 6-character locator is as reported, not proven: wspr.live gave whole days of wrong receiver subsquares (wspr.bronze SOURCE-19). Status and counts are registry-wide: DC5 recomputes them by this rule from its training fold's evidence, found by the key, so no held-out day verifies a witness (M2) | wspr.bronze SOURCE-19 | column | fixtures: 7 days gives verified, 6 days provisional; K1ABC/P on 30 days portable; conflicting subsquares ambiguous; a second square on 7 days verified alongside the first |  | settled |
| RULE-4 | **codes are append-only, never reused; every build is a new version.** A build reads the previous registry_version. A key it holds keeps its site_id. New keys take the next ids after the greatest ever issued, in order of first_seen, then callsign, then square, compared bytewise. An id is never freed or issued twice: a key whose evidence is gone keeps its row, status withdrawn, counts 0, NULL dates and locator its square, and returns under the same id if evidence comes back. Each build writes every site under a new registry_version, one more than the last, with built_at. Since a key's code never changes, the tx_code and rx_code a silver table holds are the same in every version; an extract still names the version it read, for status and counts. Rebuilding from the same silver inputs and the same previous version gives identical rows whatever the input order, and building twice in a row changes only registry_version and built_at. Settling-window rebuilds (D13), such as a day completed after a partial download (wspr.bronze OURS-6), move first_seen and the counts, never a code. Versions are kept: a build from empty issues other codes, so it is never done once codes are used | wspr.bronze OURS-6 | column | fixtures: a key in the previous version keeps its id; new keys after the greatest id, by first_seen then callsign; a site with no evidence left is withdrawn under its id and returns under it; an empty registry starts at 1; check: a rebuild from shuffled inputs and the same previous version is identical but for registry_version and built_at |  | settled |

### Freshness

- **Expected lag:** as the silver tables: built after each of their runs
- **Check:** the latest registry_version is built from the silver tables' current rows (RULE-4)

### Reconciliation

- Against **wspr.silver and wspr.wsprdaemon_silver:** every accepted end is evidence for exactly one site or counted as excluded by reason (RULE-1); per site, n_rows equals the accepted ends with its key; every site_id of the previous version is in the new one

### Published

Not published: codes stay internal; callsigns stay with the build.

## `training.epochs`

**Layer:** meta · **Status:** retired · **Changed in:** 1.0.0

The per-epoch trace of each legacy training run (913 rows), frozen with training.runs.

### Derived from


**Reproducible:** no; it recorded runs as they happened

### Writer

none (retired)

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `each version's trainer` | IONIS-AI/ionis-training | a training run | no |

### Consumers

| Consumer | Use |
|---|---|
| none | only the backup export reads it |

### Storage

MergeTree, partitioned by `none`, ordered by `(run_id, epoch)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `run_id` | UUID |  | run | a run in training.runs |  |  |
| `epoch` | UInt16 |  | epoch number | at least 1 |  |  |
| `train_loss` | Float32 |  | training loss | finite and positive |  |  |
| `val_loss` | Float32 |  | validation loss | finite and positive |  |  |
| `val_rmse` | Float32 |  | validation RMSE | finite and positive |  |  |
| `val_pearson` | Float32 |  | validation Pearson | -1..1 |  |  |
| `sfi_benefit` | Float32 |  | SFI sidecar benefit | not negative |  |  |
| `storm_cost` | Float32 |  | Kp sidecar storm cost | not negative |  |  |
| `epoch_seconds` | Float32 |  | epoch wall time | positive |  |  |
| `is_best` | UInt8 |  | 1 if lowest val_loss so far | 0 or 1 |  |  |
| `recorded_at` | DateTime |  | insert time | not in the future |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | epochs with no run | 200 | two runs' epochs have no training.runs row | none; recorded, not repaired |

### Freshness

- **Expected lag:** none: frozen
- **Check:** none

### Reconciliation

- Against **training.runs:** every run_id has a run (200 epochs don't)

### Published

Not published.

## `training.runs`

**Layer:** meta · **Status:** retired · **Changed in:** 1.0.0

One row per training run up to the February 2026 runs (22 runs), with configuration, data range and results. Legacy: each version's trainer inserted directly. The current training pipeline records each run as a folder of files and writes no table, so this one is frozen.

### Derived from


**Reproducible:** no; it recorded runs as they happened

### Writer

none (retired; the pipeline records runs as files)

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `each version's trainer (e.g. versions/v23/train_v23.py)` | IONIS-AI/ionis-training | a training run | no |

### Consumers

| Consumer | Use |
|---|---|
| none | only the backup export reads it |

### Storage

ReplacingMergeTree, partitioned by `none`, ordered by `(run_id)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `run_id` | UUID |  | run identifier | not nil |  |  |
| `version` | LowCardinality(String) |  | model version | present |  |  |
| `variant` | String |  | run variant | lower-case words (may be empty) |  |  |
| `status` | LowCardinality(String) |  | running | one of the three |  |  |
| `hostname` | LowCardinality(String) |  | training host | present |  |  |
| `git_sha` | String |  | commit trained from | recorded |  |  |
| `started_at` | DateTime |  | start | not in the future |  |  |
| `completed_at` | Nullable(DateTime) |  | end | present exactly when completed |  |  |
| `wall_seconds` | Nullable(UInt32) |  | wall-clock seconds | present when completed |  |  |
| `config_json` | String |  | the run's config file | recorded (not empty or {}) |  |  |
| `dnn_dim` | UInt8 |  | trunk input dimension | positive |  |  |
| `hidden_dim` | UInt16 |  | hidden dimension | positive |  |  |
| `input_dim` | UInt8 |  | total input dimension | at least dnn_dim |  |  |
| `training_epochs` | UInt16 |  | configured epochs | positive |  |  |
| `batch_size` | UInt32 |  | batch size | positive |  |  |
| `trunk_lr` | Float64 |  | trunk learning rate | in (0, 1) |  |  |
| `sidecar_lr` | Float64 |  | sidecar learning rate | in (0, 1) |  |  |
| `wspr_sample` | UInt32 |  | WSPR rows sampled | positive |  |  |
| `rbn_full_sample` | UInt32 |  | RBN rows sampled (0 = disabled) | at most 1e9 |  |  |
| `rbn_dx_upsample` | UInt16 |  | DXpedition upsample factor | at least 1 |  |  |
| `contest_upsample` | UInt16 |  | contest upsample factor | at least 1 |  |  |
| `total_train_rows` | UInt32 |  | training rows after split | positive when completed |  |  |
| `total_val_rows` | UInt32 |  | validation rows | positive when completed |  |  |
| `data_date_min` | Nullable(Date) |  | earliest training date | recorded when completed |  |  |
| `data_date_max` | Nullable(Date) |  | latest training date | recorded when completed |  |  |
| `features` | Array(String) |  | ordered feature list | not empty |  |  |
| `val_rmse` | Nullable(Float32) |  | best validation RMSE | present when completed, positive |  |  |
| `val_pearson` | Nullable(Float32) |  | best validation Pearson | -1..1 |  |  |
| `sfi_benefit` | Nullable(Float32) |  | SFI sidecar benefit | not negative |  |  |
| `storm_cost` | Nullable(Float32) |  | Kp sidecar storm cost | not negative |  |  |
| `best_epoch` | Nullable(UInt16) |  | epoch with the lowest validation loss | within the configured epochs |  |  |
| `tst_900_score` | String |  | TST-900 result, n/m | empty or n/m |  |  |
| `tst_901_delta` | Nullable(Float32) |  | 10 m day/night SNR delta | within ±30 dB |  |  |
| `notes` | String |  | free-form notes | under 10,000 characters |  |  |
| `updated_at` | DateTime |  | version key | not before started_at |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | gaps in the record |  | git_sha for 1 of 22 runs; config_json empty for 4; data dates missing on 5 completed runs; 6 runs still marked running from 2026-02-23/24; one completed v26 row with zeros for epochs, learning rates and samples | none; recorded, not repaired (frozen). The pipeline's run folders replace it |

### Freshness

- **Expected lag:** none: frozen
- **Check:** none

### Reconciliation


### Published

Not published.

## `validation.dxpedition_contest_paths`

**Layer:** gold · **Status:** active · **Changed in:** 1.0.0

Contest QSOs with a DXpedition: each contest station's logged contact with a catalogued DXpedition during its operating window. About 81,500 rows. Proven paths from rare entities, held out to check the model against a source it didn't train on.

### Derived from

- Tables: `contest.bronze`, `dxpedition.catalog`, `wspr.callsign_grid`

**Reproducible:** yes, from those tables

### Writer

ionis-core scripts/populate_dxpedition_contest_paths.sh, run by hand

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `populate_dxpedition_contest_paths.sh` | IONIS-AI/ionis-core | contest.bronze, dxpedition.catalog, wspr.callsign_grid | no |

### Consumers

| Consumer | Use |
|---|---|
| model validation | cross-source checks on rare paths |

### Storage

ReplacingMergeTree, partitioned by `none`, ordered by `(dxe_callsign, ctr_callsign, band, timestamp)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `dxe_callsign` | String |  | DXpedition callsign (GDXF catalog) | callsign shape |  |  |
| `dxe_entity` | String |  | DXCC entity name | present |  |  |
| `dxe_grid` | FixedString(4) |  | DXpedition grid square (catalog) | a real grid square |  |  |
| `ctr_callsign` | String |  | contester callsign | callsign shape |  |  |
| `ctr_grid` | FixedString(4) |  | contester grid square (wspr.callsign_grid) | a real grid square |  |  |
| `band` | Int32 |  | IONIS band code | 102-111 |  |  |
| `timestamp` | DateTime |  | observation time | 2005 to now |  |  |
| `hour_utc` | UInt8 |  | hour of timestamp | equals toHour(timestamp) |  |  |
| `month` | UInt8 |  | month of timestamp | equals toMonth(timestamp) |  |  |
| `day_of_year` | UInt16 |  | day of year of timestamp | equals toDayOfYear(timestamp) |  |  |
| `contest` | LowCardinality(String) |  | contest id | present |  |  |
| `mode` | LowCardinality(String) |  | CW | one of the four |  |  |
| `sfi` | Float32 |  | daily SFI | 50-400 sfu |  |  |
| `kp` | Float32 |  | daily mean Kp | 0-9 |  |  |
| `distance_km` | Float32 |  | great-circle distance | 1-20038 km |  |  |
| `updated_at` | DateTime |  | build time | not in the future |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | one row off HF | 1 | band code 5 | build from contest.silver |
| OURS-2 | two rows with no contest | 2 |  | build from contest.silver |
| OURS-3 | positions from wspr.callsign_grid and the entity's grid |  | inherits wspr.callsign_grid OURS-1 and dxpedition.catalog OURS-3 | measured positions, with grid_source |

### Freshness

- **Expected lag:** none; rebuilt by hand
- **Check:** none

### Reconciliation

- Against **contest.bronze:** every row matches a logged QSO with a catalogued callsign inside its window

### Published

Not published.

## `validation.model_results`

**Layer:** gold · **Status:** active · **Changed in:** 1.0.0

A model's predicted SNR against the observed SNR for every signature path it was scored on, with the path's solar conditions. About 33.5 million rows from the February 2026 scoring runs, PSK Reporter signatures scored twice (source pskr_sig and pskr_sig_no_override, 16.7 million each).

### Derived from

- Tables: `pskr.signatures`, `the scored model`

**Reproducible:** only with the same model and pskr.signatures as built in February 2026

### Writer

ionis-training tools/score_model.py

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `score_model.py` | IONIS-AI/ionis-training | a trained model, pskr.signatures | no |

### Consumers

| Consumer | Use |
|---|---|
| model evaluation | error by band, hour, path and source |

### Storage

MergeTree, partitioned by `none`, ordered by `(source, band, hour, tx_grid_4, rx_grid_4)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `run_id` | UUID |  | scoring run | not nil |  |  |
| `run_timestamp` | DateTime |  | when the run scored | not in the future |  |  |
| `model_version` | LowCardinality(String) |  | model identifier | vNN |  |  |
| `source` | LowCardinality(String) |  | ground-truth source | a named source |  |  |
| `profile` | LowCardinality(String) |  | station profile for the link budget | present |  |  |
| `tx_grid_4` | FixedString(4) |  | transmitter grid square | a real grid square |  |  |
| `rx_grid_4` | FixedString(4) |  | receiver grid square | a real grid square |  |  |
| `band` | Int32 |  | IONIS band code | 102-111 |  |  |
| `hour` | UInt8 |  | UTC hour | 0-23 |  |  |
| `month` | UInt8 |  | month | 1-12 |  |  |
| `distance_km` | UInt32 |  | great-circle distance | 1-20038 km |  |  |
| `azimuth` | UInt16 |  | bearing | 0-359 |  |  |
| `actual_snr` | Float32 |  | observed SNR | within ±50 dB |  |  |
| `actual_mode` | LowCardinality(String) |  | observed mode | a mode in validation.mode_thresholds |  |  |
| `predicted_snr` | Float32 |  | model prediction | finite, within ±60 dB |  |  |
| `snr_error` | Float32 |  | predicted_snr - actual_snr | equals predicted - actual |  |  |
| `ft8_viable` | UInt8 |  | 1 if the predicted SNR clears the mode's threshold (validation.mode_thresholds) | 0 or 1 |  |  |
| `cw_viable` | UInt8 |  | 1 if the predicted SNR clears the mode's threshold (validation.mode_thresholds) | 0 or 1 |  |  |
| `rtty_viable` | UInt8 |  | 1 if the predicted SNR clears the mode's threshold (validation.mode_thresholds) | 0 or 1 |  |  |
| `ssb_viable` | UInt8 |  | 1 if the predicted SNR clears the mode's threshold (validation.mode_thresholds) | 0 or 1 |  |  |
| `mode_hit` | UInt8 |  | 1 if the model predicted viable for the actual mode | 0 or 1 |  |  |
| `avg_sfi` | Float32 |  | SFI of the scored bucket, carried from the signature table | within 50-400 sfu |  |  |
| `avg_kp` | Float32 |  | Kp of the scored bucket, carried from the signature table | 0-9 |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | fake zeros copied from pskr.signatures |  | avg_kp 0 on 41.7% of rows against 2.3% of real intervals that month; avg_sfi below 50 on 51,068 rows (down to 3.4, zeros averaged with readings). See pskr.signatures OURS-1 | score against signatures built with NULL for missed joins |

### Freshness

- **Expected lag:** none; written by scoring runs
- **Check:** none

### Reconciliation

- Against **pskr.signatures:** one row per scored signature

### Published

Not published.

## `validation.quality_test_paths`

**Layer:** gold · **Status:** active · **Changed in:** 1.0.0

100,000 held-out WSPR signature buckets, the ground truth for comparing IONIS with VOACAP (Step K). Each carries the path, band, hour, month, observed SNR and solar conditions.

### Derived from

- Tables: `wspr.signatures_v2_terrestrial`

**Reproducible:** from the signatures it was sampled from, with the script's seed

### Writer

ionis-core scripts/populate_quality_test_paths.sh

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `populate_quality_test_paths.sh` | IONIS-AI/ionis-core | WSPR signatures | no |

### Consumers

| Consumer | Use |
|---|---|
| the VOACAP comparison (Step K) | its ground truth |

### Storage

MergeTree, partitioned by `none`, ordered by `(path_id)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `path_id` | UInt32 |  | sequential id | 1-100000 |  |  |
| `tx_grid_4` | String |  | transmitter grid square | a real grid square |  |  |
| `rx_grid_4` | String |  | receiver grid square | a real grid square |  |  |
| `tx_lat` | Float32 |  | latitude of the grid-square centre | within ±90 |  |  |
| `tx_lon` | Float32 |  | longitude of the grid-square centre | within ±180 |  |  |
| `rx_lat` | Float32 |  | latitude of the grid-square centre | within ±90 |  |  |
| `rx_lon` | Float32 |  | longitude of the grid-square centre | within ±180 |  |  |
| `band` | Int32 |  | IONIS band code | 102-111 |  |  |
| `freq_mhz` | Float32 |  | VOACAP frequency for the band | 1.8-30 MHz |  |  |
| `hour` | UInt8 |  | UTC hour | 0-23 |  |  |
| `month` | UInt8 |  | month | 1-12 |  |  |
| `spot_count` | UInt32 |  | spots in the bucket | at least 5 |  |  |
| `median_snr` | Float32 |  | observed median SNR | within ±50 dB |  |  |
| `snr_std` | Float32 |  | SNR standard deviation | 0-50 |  |  |
| `reliability` | Float32 |  | fraction of spots above -20 dB | 0-1 |  |  |
| `avg_sfi` | Float32 |  | SFI of the bucket | a solar row was found (0 means the join missed) |  |  |
| `avg_kp` | Float32 |  | Kp of the bucket | 0-9 |  |  |
| `avg_distance` | UInt32 |  | mean path length | 500-20038 |  |  |
| `ssn` | Float32 |  | derived sunspot number, max(0, (avg_sfi - 63.7) / 0.727) | equals the formula |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | a missed solar join as avg_sfi 0 | 2,978 | 2,974 also have avg_kp 0 | resample from v2 signatures, which carry NULL |
| OURS-2 | burst-averaged flux | 7,488 | outside 50-400 (see solar.silver OURS-2) | resample from v2 signatures |
| OURS-3 | three invalid grid squares | 3 | coordinates past ±90/±180 | resample from v2 signatures |

### Freshness

- **Expected lag:** none; fixed sample
- **Check:** 100,000 rows

### Reconciliation


### Published

Not published.

## `validation.quality_test_voacap`

**Layer:** gold · **Status:** active · **Changed in:** 1.0.0

VOACAP (Method 30) predictions for the 100,000 quality_test_paths: the VOACAP side of the Step K comparison. Empty: the results were lost (OURS-1).

**Open:** Re-run it; the inputs survive. Results now go to files as well as the table.

### Derived from

- Tables: `validation.quality_test_paths`

**Reproducible:** yes: the inputs, VOACAP and its coefficients survive

### Writer

ionis-training scripts, writing a result file as well as the table

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `voacap_quality_test.py` | IONIS-AI/ionis-training | validation.quality_test_paths, VOACAP | no |

### Consumers

| Consumer | Use |
|---|---|
| the IONIS-versus-VOACAP comparison | the result the site quoted |

### Storage

MergeTree, partitioned by `none`, ordered by `(path_id)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `path_id` | UInt32 |  | matches quality_test_paths.path_id | a path in quality_test_paths |  |  |
| `voacap_snr` | Float32 |  | VOACAP predicted SNR | finite, within ±100 dB |  |  |
| `voacap_rel` | Float32 |  | circuit reliability | 0-1 |  |  |
| `voacap_mufday` | Float32 |  | MUF-day fraction | 0-1 |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | the results are lost |  | they existed (the site quoted the Step K comparison) but were written only to this table, with no file copy and no snapshot before 2026-03-15; the table held 0 rows by 2026-09-22. When or how is not known. The project's data dictionary calls it 'never populated', which is wrong. Result tables have been exported daily since 2026-12-09 | re-run; write a result file beside the table |

### Freshness

- **Expected lag:** none; written by a study run
- **Check:** holds the study's rows

### Reconciliation


### Published

Not published.

## `validation.step_i_paths`

**Layer:** gold · **Status:** active · **Changed in:** 1.0.0

Step I: IONIS V12 predictions for contest QSO paths, the recall head-to-head with VOACAP. Empty: the results were lost (OURS-1).

**Open:** Re-run it; the inputs survive. Results now go to files as well as the table.

### Derived from

- Tables: `contest.bronze`

**Reproducible:** yes: the inputs, VOACAP and its coefficients survive

### Writer

ionis-training scripts, writing a result file as well as the table

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `score_model.py` | IONIS-AI/ionis-training | contest QSO paths, the V12 model | no |

### Consumers

| Consumer | Use |
|---|---|
| the IONIS-versus-VOACAP comparison | the result the site quoted |

### Storage

MergeTree, partitioned by `none`, ordered by `(year, month, mode)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `tx_lat` | Float32 |  | latitude | within ±90 |  |  |
| `tx_lon` | Float32 |  | longitude | within ±180 |  |  |
| `rx_lat` | Float32 |  | latitude | within ±90 |  |  |
| `rx_lon` | Float32 |  | longitude | within ±180 |  |  |
| `freq_mhz` | Float32 |  | frequency | 1.8-30 |  |  |
| `year` | UInt16 |  | QSO year | 2005 to now |  |  |
| `month` | UInt8 |  | QSO month | 1-12 |  |  |
| `hour_utc` | UInt8 |  | QSO hour | 0-23 |  |  |
| `ssn` | Float32 |  | smoothed sunspot number | 0-400 |  |  |
| `mode` | LowCardinality(String) |  | contest mode | CW, PH, RY or DG |  |  |
| `ionis_snr` | Float32 |  | IONIS V12 predicted SNR | finite, within ±100 dB |  |  |
| `threshold` | Float32 |  | mode band-open threshold | -40 to +20 |  |  |
| `band_open` | UInt8 |  | 1 if ionis_snr >= threshold | equals the comparison |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | the results are lost |  | they existed (the site quoted the Step K comparison) but were written only to this table, with no file copy and no snapshot before 2026-03-15; the table held 0 rows by 2026-09-22. When or how is not known. The project's data dictionary calls it 'never populated', which is wrong. Result tables have been exported daily since 2026-12-09 | re-run; write a result file beside the table |

### Freshness

- **Expected lag:** none; written by a study run
- **Check:** holds the study's rows

### Reconciliation


### Published

Not published.

## `validation.step_i_voacap`

**Layer:** gold · **Status:** active · **Changed in:** 1.0.0

Step I: VOACAP predictions for the same contest QSO paths. Empty: the results were lost (OURS-1).

**Open:** Re-run it; the inputs survive. Results now go to files as well as the table.

### Derived from

- Tables: `contest.bronze`

**Reproducible:** yes: the inputs, VOACAP and its coefficients survive

### Writer

ionis-training scripts, writing a result file as well as the table

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `voacap_batch_runner.py` | IONIS-AI/ionis-training | contest QSO paths, VOACAP | no |

### Consumers

| Consumer | Use |
|---|---|
| the IONIS-versus-VOACAP comparison | the result the site quoted |

### Storage

MergeTree, partitioned by `none`, ordered by `(year, month, mode)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `tx_lat` | Float32 |  | latitude | within ±90 |  |  |
| `tx_lon` | Float32 |  | longitude | within ±180 |  |  |
| `rx_lat` | Float32 |  | latitude | within ±90 |  |  |
| `rx_lon` | Float32 |  | longitude | within ±180 |  |  |
| `freq_mhz` | Float32 |  | frequency | 1.8-30 |  |  |
| `year` | UInt16 |  | QSO year | 2005 to now |  |  |
| `month` | UInt8 |  | QSO month | 1-12 |  |  |
| `hour_utc` | UInt8 |  | QSO hour | 0-23 |  |  |
| `ssn` | Float32 |  | smoothed sunspot number | 0-400 |  |  |
| `mode` | LowCardinality(String) |  | contest mode | CW, PH, RY or DG |  |  |
| `voacap_snr` | Float32 |  | VOACAP Method 30 SNR | finite, within ±100 dB |  |  |
| `voacap_rel` | Float32 |  | circuit reliability | 0-1 |  |  |
| `voacap_mufday` | Float32 |  | MUF-day fraction | 0-1 |  |  |
| `threshold` | Float32 |  | mode band-open threshold | -40 to +20 |  |  |
| `voacap_band_open` | UInt8 |  | 1 if voacap_snr >= threshold | equals the comparison |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | the results are lost |  | they existed (the site quoted the Step K comparison) but were written only to this table, with no file copy and no snapshot before 2026-03-15; the table held 0 rows by 2026-09-22. When or how is not known. The project's data dictionary calls it 'never populated', which is wrong. Result tables have been exported daily since 2026-12-09 | re-run; write a result file beside the table |

### Freshness

- **Expected lag:** none; written by a study run
- **Check:** holds the study's rows

### Reconciliation


### Published

Not published.

## `validation.mode_thresholds`

**Layer:** meta · **Status:** active · **Changed in:** 1.0.0

The SNR each of 15 modes needs to be usable (FT8, CW, SSB...): the reference for turning a predicted SNR into 'workable or not'.

### Derived from


**Reproducible:** yes; seeded by ionis-core src/27-mode_thresholds.sql

### Writer

the seed in src/27-mode_thresholds.sql, applied once

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `27-mode_thresholds.sql` | IONIS-AI/ionis-core | fixed values | no |

### Consumers

| Consumer | Use |
|---|---|
| model validation and scoring | mode viability |

### Storage

MergeTree, partitioned by `none`, ordered by `(mode)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `mode` | String |  | ADIF mode name | present |  |  |
| `family` | LowCardinality(String) |  | threshold family | digital, cw, rtty or phone |  |  |
| `threshold_db` | Float32 |  | minimum SNR for a viable decode | -40 to +20 |  |  |
| `description` | String |  | human description | present |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | each mode three times | 30 | the DDL seeds rows into a MergeTree and has been applied three times: 45 rows for 15 modes | a ReplacingMergeTree on mode, or seed only when empty; delete the extra rows |

### Freshness

- **Expected lag:** none; fixed values
- **Check:** one row per mode

### Reconciliation


### Published

Not published.

## `validation.sfi_audit_runs`

**Layer:** meta · **Status:** active · **Changed in:** 1.0.0

The record of the 7 solar-flux clamp audit runs (2026-02-23 to 24): one row per training run under audit, with its recipe, clamp bounds, results and the measured SFI benefit and Kp cost. The record of how the clamp floor was decided.

### Derived from


**Reproducible:** no; created by hand during the investigation and kept as history. Its DDL is now ionis-core src/39-validation_sfi_audit.sql

### Writer

none: an audit history, appended by hand during the 2026-02 investigation

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `the AUDIT-03 experiments (by hand)` | IONIS-AI/ionis-training | the audited training runs | no |

### Consumers

| Consumer | Use |
|---|---|
| model validation history | what was audited and when |

### Storage

MergeTree, partitioned by `none`, ordered by `(audit_id, run_timestamp)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `audit_id` | String |  | audit run id | present |  |  |
| `run_timestamp` | DateTime |  | run time | not in the future |  |  |
| `description` | String |  | description | present |  |  |
| `recipe` | String |  | training recipe | present |  |  |
| `dnn_dim` | UInt8 |  | trunk input dimension | positive |  |  |
| `iri_buckets` | UInt8 |  | 0 none, 18 ten-unit, 35 five-unit | 0, 18 or 35 |  |  |
| `clamp_min` | Float32 |  | sidecar clamp bound | 0-10 |  |  |
| `clamp_max` | Float32 |  | sidecar clamp bound | 0-10 |  |  |
| `epochs` | UInt16 |  | epochs run | positive |  |  |
| `best_rmse` | Float32 |  | best RMSE | positive |  |  |
| `best_pearson` | Float32 |  | best Pearson | -1..1 |  |  |
| `final_sfi_benefit` | Float32 |  | SFI benefit | not negative |  |  |
| `final_kp_cost` | Float32 |  | Kp cost | not negative |  |  |
| `sun_fc1_min` | Float32 |  | sidecar clamp bound | 0-10 |  |  |
| `sun_fc1_max` | Float32 |  | sidecar clamp bound | 0-10 |  |  |
| `sun_fc2_min` | Float32 |  | sidecar clamp bound | 0-10 |  |  |
| `sun_fc2_max` | Float32 |  | sidecar clamp bound | 0-10 |  |  |
| `storm_fc1_min` | Float32 |  | sidecar clamp bound | 0-10 |  |  |
| `storm_fc1_max` | Float32 |  | sidecar clamp bound | 0-10 |  |  |
| `storm_fc2_min` | Float32 |  | sidecar clamp bound | 0-10 |  |  |
| `storm_fc2_max` | Float32 |  | sidecar clamp bound | 0-10 |  |  |
| `tst900_passed` | UInt8 |  | TST-900 tests passed | at most the total |  |  |
| `tst900_total` | UInt8 |  | TST-900 tests run | 0-20 |  |  |
| `training_minutes` | Float32 |  | training time | not negative |  |  |
| `notes` | String |  | notes | present |  |  |

### Freshness

- **Expected lag:** none; written per audit
- **Check:** none

### Reconciliation


### Published

Not published.

## `validation.tst900_results`

**Layer:** meta · **Status:** active · **Changed in:** 1.0.0

Per-test outcomes of the TST-900 physics gate for those audit runs (43 rows), joined on audit_id.

### Derived from


**Reproducible:** no; created by hand during the investigation and kept as history. Its DDL is now ionis-core src/39-validation_sfi_audit.sql

### Writer

none: an audit history, appended by hand during the 2026-02 investigation

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `the AUDIT-03 experiments (by hand)` | IONIS-AI/ionis-training | the audited training runs | no |

### Consumers

| Consumer | Use |
|---|---|
| model validation history | gate results per test |

### Storage

MergeTree, partitioned by `none`, ordered by `(audit_id, test_id)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `audit_id` | String |  | audit run | a run in sfi_audit_runs |  |  |
| `run_timestamp` | DateTime |  | run time | not in the future |  |  |
| `test_id` | String |  | a TST-900 test id: TST-9nn, a lettered variant (TST-901b, defined in ionis-validate tests/test_tst900_band_time.py), or a named gate (ACID, the V26 gate in ionis-training versions/v26-alpha/tests/test_tst900_band_time.py) | TST-9nn, TST-9nn plus a letter, or ACID |  |  |
| `test_name` | String |  | test name | present |  |  |
| `passed` | UInt8 |  | 1 passed | 0 or 1 |  |  |
| `measured_value` | Float32 |  | measured value | finite |  |  |
| `threshold` | Float32 |  | pass threshold | finite |  |  |
| `notes` | String |  | notes | present |  |  |

### Freshness

- **Expected lag:** none; written per gate run
- **Check:** none

### Reconciliation


### Published

Not published.

## `wspr.bronze`

**Layer:** bronze · **Status:** active · **Changed in:** 6.0.0

Every WSPR spot published by WSPRnet since March 2008: one row per spot, as the source reported it. About 13.27 billion rows. Bronze keeps the source's values, garbage included. Curated layers reject or correct; bronze never does.

### Derived from

- **WSPRnet monthly archive:** one CSV per month, 15 columns, frequency in MHz with 6 decimals. Kept: every file unaltered, with the server's ETag, so bronze can be rebuilt from it.
- **wspr.live daily export:** the days the monthly archive doesn't have yet, one file per day. Kept: every daily file as last fetched; a day whose file holds fewer lines than wspr.live's current count within the 30-day late check is fetched again and its file replaced (OURS-12), never with fewer rows or an id lost.
- **wspr.live refetch:** one file per UTC day, 2025-01-01 to 2026-05-21 plus 2026-08-25 and 2026-12-01, fetched 2026-12-12; 2025-09-26, 2025-12-10 and 2025-12-14 fetched again 2026-12-13 in counted 6-hour pieces after their cut copies were set aside (OURS-11), and a clean 2026-12-10. The cut daily files for 2026-08-25 and 2026-12-10 are kept for audit and are not reload inputs: the refetched copies replace them, and the reload names both days in -skip-daily (a refetch replaces older refetches, not daily files); the dry-run check confirms neither daily file is listed and the 2026-05 export is a May input. The daily download is paused from the dry run until the merge, so the daily files the dry run lists are the ones staged; if it ran meanwhile, the dry run (which lists each input's size and modification time) is taken again and compared before staging goes on; a daily file whose size or modification time differs since is taken to have changed, and the reload starts again in a new target. The two -skip-daily days name these cut copies only: a later reload checks each skipped day's daily file against its refetch's ids before skipping it again. A third folder, fetched 2026-12-13..14 in counted pieces, holds 117 days fetched again because their files were short of wspr.live's count (OURS-12): 2025-01-13 and 2025-09-22, whose cut 2026-12-12 copies it replaces, and the 115 daily days of 2026-08-01..2026-12-08 whose files were short. Of that range's other 15 days, 13 have complete daily files (bronze holds wspr.live's count for each), and 2026-08-25 and 2026-12-01 come from the 2026-12-12 refetch. Where a day is in more than one refetch folder, only the newest folder's file is an input. Each folder's day list is kept beside it as a manifest, and the reload refuses to start unless every listed day's file is present and every day file in the folder is listed, so it never runs on a batch still being fetched nor reads a day nobody asked for (audit copies are kept outside the folder). The reload is given all three folders, newest first, and before staging its dry-run list is checked against the three manifests: every listed day is an input from the newest folder that lists it (a folder left out is named by no manifest check, so this is where it is caught). The per-day count against wspr.live stays a separate reconciliation. A short daily file stays an input (its ids are a subset of the refetch, which ranks first); a reload input. Kept: every file unaltered, in a folder named for the fetch date; never overwritten.
- **export of bronze's own 2026-05 rows:** 208,096,751 rows in Parquet, equal to bronze by count and by a hash of all 17 columns (2026-12-13); the only copy of the 2026-05 spots wspr.live lacks (OURS-10). Frequency is whole MHz. Kept: read-only, with a provenance record; never overwritten.

**Reproducible:** Yes: every row comes from one of the kept inputs above (archive, refetch, daily files, the 2026-05 export), by the merge rule, and records which in `source`. Rebuilt from the current files it gives the current union: a daily file replaced by the late check since can change it, so an exact replay of an earlier table needs the files it read (the reload records each one's size and lines, not the file). The same holds for the rows the daily ingest added after a reload: it keeps the first copy of an id it loaded, so replaying it needs the file versions it read, in order; a reload from the current files can keep a later copy instead.

**Merge:** The reload builds the table from the union of the inputs listed under sources (the monthly archive, exactly the refetch files listed there, the wspr.live daily files other than the two cut ones, and the 2026-05 export), keyed by id. wspr.live alone is not enough: it lacks 4,625 archive ids, and 26,501 held only in bronze's 2026-05 export (SOURCE-17). First, inside each input, an id that appears twice keeps one copy (the rule below). Then, where an id is in more than one input, the row is taken from the first in this order: the monthly archive, the wspr.live refetch, the wspr.live daily files, the 2026-05 export; so wspr.live adds only ids the archive lacks, and a tie between equal copies always keeps the same source. Inside an input, an id that appears twice keeps the copy with the earliest timestamp, then a non-zero distance, then the lowest row hash (SOURCE-18). Frequency is stored in Hz from every input (OURS-1); a negative frequency is rejected and counted, never wrapped (OURS-4). Rejection happens as each input is read, before any of this: a rejected line is no copy of its id, so where the archive's line is rejected and wspr.live has the id, the wspr.live row is kept (11 ids, OURS-4). 2026-05 is the exception (OURS-10): May 1 comes from the archive file; for May 2-31 an id also in wspr.live takes wspr.live's row (full precision); an id held only in the export of bronze's own 2026-05 rows comes from that export with frequency_precision 'MHz': its frequency column holds the whole MHz in Hz (14 MHz as 14,000,000), which is not a measurement to the Hz; silver never reads it as one and never derives a band from it (the export's band code is kept). Each row records which input it came from (`source`). After a reload, wspr-live-ingest adds each day's spots with the same parser, converter and copy order, as source 'wspr.live daily'. The daily path is append-only by id: an id the table holds within the file's UTC day and an hour either side (the window the ingest looks up) keeps its row, and a later copy of it in a file fetched again is not compared with it (measured 2026-12-14 against the reload over every day the earlier ingest loaded the same way: no kept copy differed). So corrections wspr.live makes after it first published a spot (SOURCE-10, SOURCE-19, copies arriving late) reach bronze through the next reload, not the daily run. A -full run of the ingest passes over the two cut daily files kept for audit (2026-08-25 and 2026-12-10, OURS-11) by path and size (-skip-files): their clean refetches are the inputs, and a file the download later replaces loads as any other. A scheduled run passes no -skip-files: there both copies are skipped by the load log, which records them at their current size; on a host whose log does not, they are kept outside the live directory, or every run refuses them. When a reloaded table is swapped in, the daily ingest stays stopped from the reload's dry run until the swap, and one -full run follows it before the schedule resumes: the load log survives the swap, so a file it records at its current size would otherwise be skipped though its rows are only in the old table.

### Writer

Two programs, one set of rules: wspr-reload builds the table from the kept inputs into a new table, which replaces this one; wspr-live-ingest adds each day. Both read and convert through one parser and one converter and refuse a target not in this shape. Download and insert are separate steps, so every inserted row has a raw file to be checked against.

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `wspr-reload` | IONIS-AI/ionis-apps | the archive, the refetch and daily files, the 2026-05 export | no |
| `wspr-live-ingest` | IONIS-AI/ionis-apps | wspr.live daily files | yes |

To retire: `wspr-ingest`, `wspr-ingest-cpu`, `wspr-ingest-fast`, `wspr-shredder`, `wspr-parquet-native`, `wspr-turbo`, `wspr-backfill`.

### Consumers

| Consumer | Use |
|---|---|
| WSPR signature build | source of wspr.signatures_v2_terrestrial, the published WSPR signatures and the model's training data |
| wspr.bronze_uniform | view: the minutes 10-59 subset for time-of-day work (SOURCE-1) |
| ham-stats.com | WSPR totals and band breakdown (reads bronze directly; see the note under published) |
| ionis-ai.com | the observation count on the landing page |
| service-intelligence | freshness and volume monitoring |
| lab health check | daily freshness report |

### Storage

MergeTree, partitioned by `toYYYYMM(timestamp, 'UTC')`, ordered by `(timestamp, band, callsign)`. Callsigns, locators and mode are fixed-width and pad with NUL bytes; read them with trimRight(toString(col), '\0'). The table no longer matches the C struct of the CUDA tools (wspr_structs.h), which describes the 17-column layout before 5.0.0.

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `id` | UInt64 |  | WSPRnet's spot id | positive, unique per spot |  | equals the archive's `id` |
| `timestamp` | DateTime | UTC | start of the transmission window | 2008-03-01 onwards, on a whole minute, on the mode's minute grid (2 min for WSPR-2, 15 for WSPR-15, 2/5/15/30 for FST4W) |  | equals the archive's timestamp |
| `reporter` | FixedString(16) |  | receiving station's callsign, with an optional -N suffix when one station runs several receivers | 3-12 of A-Z 0-9 /, optional -suffix of 1-2 |  | equals the archive's `reporter` |
| `reporter_grid` | FixedString(8) |  | receiver's Maidenhead locator | 4 or 6 characters |  |  |
| `snr` | Int8 | dB in 2500 Hz | signal-to-noise ratio | -50 to +50 |  |  |
| `frequency` | UInt64 | Hz; how much of it is measured is in frequency_precision | received frequency | inside an amateur allocation; see band | with frequency_precision 'Hz', 0 is the source's own 0: frequency unknown (SOURCE-20); its band code is outside every amateur band, so silver rejects the row (SOURCE-11) and bronze keeps it. With 'MHz' (bronze's 2026-05 export), 0 is a 2200 m or 630 m frequency cut to whole MHz, a real spot whose band comes from the export's band code | the archive's MHz value times 1,000,000 |
| `frequency_precision` | LowCardinality(String) |  | how much of frequency is measured | 'Hz' for every row from the archive and wspr.live; 'MHz' for the 26,501 rows taken from the export of bronze's own 2026-05 rows (OURS-10), whose frequency is the whole MHz in Hz (14 MHz as 14,000,000) and whose band is the export's band code |  |  |
| `callsign` | FixedString(16) |  | transmitting station's callsign | 3-12 of A-Z 0-9 / |  |  |
| `grid` | FixedString(8) |  | transmitter's Maidenhead locator as the WSPR message carries it | 4 or 6 characters |  |  |
| `power` | Int8 | dBm | transmitter power, as the WSPR message encodes it | 0 to 60 |  |  |
| `drift` | Int8 | Hz per minute | frequency drift as decoded | -4 to +4 |  |  |
| `distance` | UInt32 | km | short-path great-circle distance between the two grids, as WSPRnet computes it. Some spots on 60, 40, 30 and 17 m travelled the long path; silver classifies them | 0 to 20,038; 0 only when both stations are in the same 4-character square |  |  |
| `azimuth` | UInt16 | degrees | short-path bearing from transmitter to receiver | 0 to 359. The source writes 360 for bearings that round up to north; read 360 as 0 |  |  |
| `band` | Int32 |  | IONIS band code, computed from the frequency at load (ionis-apps internal/bands) | an amateur-band code (100 and up). Codes 0-11 mean outside every amateur allocation |  |  |
| `mode` | FixedString(8) |  | always WSPR. The actual mode is in `code` | WSPR |  |  |
| `version` | String |  | reporter's decoding software and version, as reported | free text; empty when the software didn't report one | not reported by the source |  |
| `code` | Int8 |  | the mode, as WSPRnet codes it: 1 WSPR-2, 2 WSPR-15, 3 FST4W-120, 4 FST4W-300, 5 FST4W-900, 8 FST4W-1800. Before 2023-01-16 FST4W-120 and FST4W-900 were sent as 1. The source also sends 0 (to 2020) and -1 (from 2023), undocumented | 0, 1, 2, 3, 4, 5, 8, and -1 |  |  |
| `column_count` | UInt8 |  | columns in the source row | 15 |  |  |
| `source` | LowCardinality(String) |  | the input the row came from (derived_from.sources), so a curation rule keyed to a source (SOURCE-19) applies to the row actually kept | archive, wspr.live refetch, wspr.live daily, bronze 2026-05 export |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | frequency holds whole MHz | 13,240,154,455 | wspr-turbo, wspr-live-ingest, wspr-backfill and wspr-parquet-native store uint64(MHz), so 14.097120 MHz is stored as 14. Every source frequency below 1 MHz becomes 0: 249,257,121 rows on 2200 m and 630 m. | Done (5.0.0): reloaded from the raw files, which hold the full precision, and the daily ingest converts the same way. The 26,501 rows only in bronze's 2026-05 export stay whole MHz and say so (frequency_precision 'MHz', OURS-10) |
| OURS-2 | version cut at 8 characters | 3,282,242,864 | the column is FixedString(8); archive rows with a longer version (WD_3.3.2-2 → WD_3.3.2) | Done (5.0.0): version is a String, reloaded from raw; 4,167,259,553 rows have more than 8 characters |
| OURS-3 | the source's code -1 is lost, two different ways | 4,448,116 | wspr-turbo stores -1 as 0 (4,150,103 rows; recoverable by date, since the source uses 0 only through 2020). wspr-live-ingest stores it as 255 (298,013 rows) and still writes them. | Done (5.0.0): code is Int8 and both writers use one converter; 4,499,627 rows hold -1 |
| OURS-4 | negative source frequencies wrap around | 118 | values like -1.7 MHz become numbers near 2^64, or 0. Counted by the reload's rejects (2026-12-14), 118 archive lines with a negative frequency: 107 have no other copy (2008-04 3, 2013-01 1, 2017-08 48, 2018-10 40, 2021-03 4, 2022-11 11; each read back from its archive file), which bronze holds near 2^64 (80) or as 0 (27); 11 have a wspr.live copy with frequency 0 (2025-05-07 1, 2025-09-13 1, 2026-02-24 9), which the merge keeps (SOURCE-20). Their callsigns and locators are valid | Done (5.0.0): the reload and the daily ingest reject a negative frequency and count it; bronze keeps what arrived only when the type can hold it |
| OURS-5 | an escaped comma shifts the columns | 2 | ids 38447903 and 339290536 (callsigns with a trailing backslash-comma) | Done (5.0.0): the reload parses the CSV escape Silver: no rule (fixed-in-bronze): the reload parses the escape, so bronze holds the two rows correctly |
| OURS-6 | the live download can make a partial day final | 1,175,856 | If a day's first fetch is partial and the refreshes time out, the day is treated as final when its settle window ends, and the run reports success. 1,175,856 spots missing for 2026-12-01. The smaller shortfall in 2026-08…11, once put down to the same cause, is OURS-12 (its cause not measured). | a day is final only when its count matches the source's |
| OURS-7 | the backfill only fetches minutes 0-9, and keeps no raw file | 1,778,141 | The backfill recovers spots WSPRnet's archive dropped by querying wspr.live, but only for minutes 0-9, so spots dropped in minutes 10-59 are never recovered: 1,116,714 in 2025-04…08 and 661,427 in 2026-01. It fetches and inserts in one step, keeping no raw file. | Done (5.0.0): wspr-backfill is removed. The reload takes wspr.live's spots, any minute, from the kept refetch and daily files Silver: no rule (fixed-in-bronze): the backfill is gone; the reload takes wspr.live spots of every minute |
| OURS-8 | an archive month that grows deletes the other loaders' rows (latent) | 0 | wspr-turbo drops a month's whole partition and reloads it from the archive whenever the archive file grows. That also deletes the rows wspr-live-ingest and wspr-backfill wrote for that month, and their watermarks then skip those files, so the rows aren't reloaded. A failed partition drop only logs a warning and the month is then loaded twice. It hasn't happened yet: the newest archive month we hold is 2026-05 (our download of the archive has been off since WSPRnet replaced that month in place; WSPRnet still publishes), and live loading began 2026-09. | Done (5.0.0): wspr-turbo is retired (ionis-apps 4.19.0); the table is rebuilt whole by wspr-reload, never a month at a time Silver: no rule (fixed-in-bronze): wspr-turbo is retired and the table is rebuilt whole; nothing reached the rows |
| OURS-10 | 2026-05-02 to 05-21 have no raw file | 0 | On 2026-05-24 a changed ETag made wspr-download replace the 2.28 GB wsprspots-2026-05.csv.gz (126,113,837 rows when loaded) with WSPRnet's new 14 MB copy, which holds May 1 only. wspr.live files start on 05-22. Bronze still holds the 20 days (about 130 million spots), but nothing can rebuild them, and no older copy survives anywhere. | refetch the 20 days from wspr.live as raw files before the reload. wspr-download now refuses a copy smaller than the file it holds, even with --force. Done 2026-12-12: the refetch holds every id bronze has for 05-02..17, but lacks 478 on 05-18..21 (SOURCE-17), so bronze's own 2026-05 rows were also exported to a read-only file (208,096,751 rows, equal to bronze by count and by a hash of all 17 columns) and kept as raw. Its frequencies are whole MHz (OURS-1); the merge rule says how it is used |
| OURS-11 | the wspr.live download saved days the server cut short as complete | 436,645 | wspr.live stops a query after 15 s. By then it has sent status 200 and started the rows, so it writes its error text (Code 159, timeout exceeded) into the answer and stops. The download checked the status and the compression, both passed, and the day was kept as complete; later runs skipped it as final. Five files: the daily files for 2026-08-25 (6,410,082 spots; bronze holds 436,645 more for the day) and 2026-12-10, and three refetched days, 2025-09-26, 2025-12-10 and 2025-12-14. Bronze for 2026-12-10 is complete (7,484,347, equal to a clean refetch): the rest of that day came from other files. | ionis-apps 4.18.0: each day is fetched in 6-hour pieces, each counted on the server first; a piece is kept only if every line is a row timed inside it and the rows match the count (exactly, once the window has settled). The five days were refetched that way and every piece matched. The loader refuses a file that ends in a server error |
| OURS-12 | the wspr.live files hold fewer spots than wspr.live has for the day | 1,171,428 | Two kinds, counted on each day's best file (a refetched copy where one exists, so the cut 2026-08-25 and 2026-12-10 files of OURS-11 and the 2026-12-01 file of OURS-6 are not counted here). Measured 2026-12-13, each file's lines against wspr.live's own count for its day. 115 daily files of 2026-08-01..12-08 are short by 0.01 to 0.4% of their day, 768,541 spots in all (the other 13 days of that range are complete) (2026-08: 315,659; 09: 231,113; 10: 86,776; 11: 132,955; 12: 2,038): the cause is not measured. The likely one is late arrival (spots reaching wspr.live after the download's 3-day settle window, after which it never fetched a day again), but wspr.live records no arrival time, and a file already short at its last fetch would look the same; the shortfall is a count, not an arrival rate. Bronze is short the same: its distinct ids per day against wspr.live's count come to 768,541 short on those days, and it holds no id more than wspr.live on any day of 2026-08-01..12-08. Days to 2026-07-31 are complete (fetched again in bulk on 2026-09-06). And two refetched days were cut short with no error in the file: 2025-01-13 (98,967 short) and 2025-09-22 (303,920); they are the 400,402 of SOURCE-17 that were never wspr.live's gap. | The two days were fetched again in counted pieces (ionis-apps 4.18.0) and now hold wspr.live's count, with every id bronze holds; the short days are fetched again for the reload (sources). Going forward (ionis-apps PR 76): each scheduled run, after its own window, asks wspr.live for its counts of the 30 days before the first day that run downloads (a run on 2026-12-13 checks 2026-11-11..12-10) and fetches again, oldest first, up to 7 days whose file holds fewer lines than that count, never keeping fewer rows or losing an id. Runs given -start/-end and dry runs don't check. A daily file can so grow in place after a reload has read it (see reproducible) |
| OURS-9 | the column comments in the database are wrong |  | frequency says Hz (it is MHz), azimuth says 0-359 (360 occurs), band says ADIF band id (it is the IONIS code), mode says WSPR-15 is possible (always WSPR), code says status (it is the mode). | Done in part (5.0.0): the wrong comments went with the old table. The reloaded table comments frequency (Hz), frequency_precision and source; the other columns carry none. Comments generated from this spec are still to be built Silver: no rule (no-silver-consequence): database comments only; silver columns are defined by this spec |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | minutes 0-9 under-reported since 2023-10-16 Months where minutes 0-9 hold less than 0.150 of the spots (about 0.166 is normal): 2023-10 to 2025-05 except 2025-01, with 2025-02 and 2025-05 partly affected. WSPRnet's export keeps few minute 0-9 spots, and wspr.live is depleted the same way. It's permanent upstream; the backfill has recovered every id wspr.live still holds for those minutes. |  | 19 months | time-of-day work uses wspr.bronze_uniform (minutes 10-59). WsprDaemon's own uploads restore about half the minute 0-9 spots for WsprDaemon receivers (about 195 million in the depleted months); they go into a separate table tagged with their source, never into bronze |
| SOURCE-2 | receiver name isn't a callsign | reporter | 56,309,434 | reject from silver |
| SOURCE-3 | transmitter name isn't a callsign | callsign | 1,550 | reject from silver |
| SOURCE-4 | invalid Maidenhead locator | reporter_grid, grid | 213,161 | reject from silver |
| SOURCE-5 | SNR outside -50..+50 (e.g. -99) | snr | 38,280 | reject from silver |
| SOURCE-6 | power outside 0..60 dBm | power | 61,627 | reject from silver |
| SOURCE-7 | drift outside -4..+4 | drift | 7,891 | reject from silver |
| SOURCE-8 | distance 0 between different squares | distance | 171,341 | recompute distance from the grids |
| SOURCE-9 | azimuth above 360 | azimuth | 2 | recompute from the grids |
| SOURCE-10 | azimuth 360 for north | azimuth | 8,405,410 | read as 0 |
| SOURCE-11 | outside every amateur band | band, frequency | 5,857,008 | reject from silver |
| SOURCE-12 | timestamp off the mode's minute grid | timestamp | 2,616,963 | reject from silver |
| SOURCE-13 | version not reported | version | 1,802,880,170 | none needed; empty means not reported |
| SOURCE-14 | re-uploads under a new id (2026-05 (60,578); 2026-01-03 (1,617,254 duplicates within the burst: the reload against bronze, 2026-12-14)) On 2026-01-03 22:10-23:56 one receiver has a burst of 1,618,131 rows in wspr.live that are 877 distinct spots (reporter, callsign, timestamp, frequency, snr), so 1,617,254 are duplicates within the burst (how many the deduplicated view removes depends on the rows outside it); counted against rows outside the burst, 1,613,845 share that key with a spot held under an id not in the burst. Their ids run from 11,482,499,053 to 12,641,438,435, so they were uploaded again and again over months. The WSPRnet archive doesn't have them; bronze gets them from the reload, which takes every id with an accepted row in the wspr.live files it reads. No other receiver-day in the reload's additions is more than 5 rows per distinct spot with 5,000 rows or more |  | 1,677,832 | flag as a re-upload in silver; the deduplicated view keeps one row per spot, the predicate being wspr.silver RULE-17 (these five fields and the code, placeholder and multi-field names exempt, 'MHz' matches counted apart); the five fields stay this defect's measure |
| SOURCE-15 | balloon and telemetry transmitters, not stations (2008-03 to 2026-12-10, HF, 500 km or more; rising fast: 12,152,177 in 2025 and 18,831,779 in 2026 so far) Telemetry from balloons and other trackers uses transmitter "callsigns" starting with Q, 0 or 1 that encode data, not a station. The existing balloon lists catch about 0.02% of them. The 1,550 in SOURCE-3 don't cover these. | callsign | 47,597,461 | reject callsigns starting with Q or 0; reject those starting with 1 unless they have the structure of a real callsign (1A is a DXCC entity); also reject the known balloon lists (velocity by day, type-2 telemetry) |
| SOURCE-17 | wspr.live lacks spots the archive has (wspr.live refetch, 508 days: 2025-01-01..2026-05-21, 2026-08-25 and 2026-12-01 against bronze, and the reload rehearsal for 2026-05-22; corrected 2026-12-13) Ids bronze holds that wspr.live lacks: 4,625 from the monthly archive (4,605 on 2025-10-30, 20 on 2025-10-31), 478 on 2026-05-18..21 (198, 49, 56, 175) and 26,023 on 2026-05-22 between 10:00 and 12:00 UTC, whose only copy is bronze's 2026-05 export, where wspr.live is also short in minutes 10-59 (the 05-22 ids were looked up in wspr.live by query, 2026-12-13, not only against the kept file). Every other day compared has every id bronze holds. First recorded as 405,505: 400,402 of those, on 2025-01-13 and 2025-09-22, were our refetch files cut short (OURS-12), and a clean fetch of both days holds every id bronze does. |  | 31,126 | none in silver; the merge is a union, archive first (derived_from.merge) Silver: no rule (fixed-in-bronze): the merge is a union, archive first, so bronze holds the archive-only ids |
| SOURCE-18 | wspr.live lists some spots twice under one id (wspr.live refetch, 508 days: 2025-01-01..2026-05-21, 2026-08-25 and 2026-12-01, 2026-12-13) 2,368 ids (2025-01..03) appear twice, the same spot 60 s apart, every other field equal; where the archive has the id (all 2,368), it has the earlier time. Two more are exact copies (2026-01-23), and one (id 9968389759, 2025-05-07) has the same time with distance 0 in one copy and 2036 in the other. Never more than two copies. |  | 2,371 | one row per id at load (derived_from.merge); nothing left for silver Silver: no rule (fixed-in-bronze): bronze is one row per id, chosen at load |
| SOURCE-19 | wspr.live gives the transmitter's grid as the receiver's on 13 days (wspr.live refetch against the archive, ids in both, 2026-12-13) On 2025-10-29..31 and 2026-05-12..21 wspr.live's 6-character receiver locator is the transmitter's own (a fixed receiver shown in three subsquares, each its transmitter's): 10,883 shared ids differ from the archive in reporter_grid, none on any other day. The same days carry 1,364 transmitter locators at 6 characters where the archive has the same square at 4. The receiver's own square survives in the first 4 characters: in all 10,883 shared ids they equal the archive's receiver square, so wspr.live adds the transmitter's subsquare to the receiver's real square. Outside 2026-05 the archive's row wins in the merge. The 12,247 rows and the archive comparison cover those 13 days. A separate measure, 2026-05-22 (no archive copy; the wspr.live daily file against bronze's own rows, 2026-12-14): 636 receiver locators equal the transmitter's 6 characters where bronze has the same square at 4. That shows the pattern but can't tell a wrong subsquare from a real self-spot. | reporter_grid, grid | 12,247 | on those 13 days, for a row taken from wspr.live (by its source, whether or not another input also had the id; for 2026-05 the merge keeps wspr.live's row), a 6-character receiver locator equal to the transmitter's is cut to its first 4 characters and flagged. A raw count of locators equal to the transmitter's is not the measure: real self-spots give 200,000-500,000 a month. 2026-05-22 is treated the same way (KI7MT 2026-12-21): a row from the wspr.live daily file whose 6-character receiver locator equals the transmitter's is flagged, and silver keeps only its 4-character square, as it does for every locator; there a wrong subsquare can't be told from a real self-spot, and for skywave the subsquare adds nothing. Bronze keeps the received locator (wspr.silver RULE-12) |
| SOURCE-20 | the source's frequency 0 (wspr.live and the archive) (the reload, 2026-12-14, frequency 0 with frequency_precision 'Hz': wspr.live refetch 176,900, archive 1,714) 176,773 are one window, 2025-05-07 09:44-15:10 UTC (1,078 receivers, 1,248 transmitters, the first at 09:44, then every hour from 10 to 15, none outside 09:44-15:10): wspr.live has frequency 0 and distance 0 for them, and the WSPRnet archive has no accepted row for those ids: it has no line for 176,772, and one, 9968389759, has a line with a negative frequency (OURS-4). As kept after the merge, 176,772 have distance 0; 9968389759 is listed twice by wspr.live (SOURCE-18) and the merge keeps its copy with distance 2036. Callsigns, locators, SNR, power and time are intact. The band code computed from 0 is outside every amateur band (code 1 for all 178,614). The rest: 2025-01 76, 2025-10 41, 2025-09 1, 2026-02 9 from wspr.live, and 1,714 archive rows from 2018 on. Not counted here: 42 rows of bronze's 2026-05 export with frequency 0 and precision 'MHz', which are 2200 m and 630 m spots (band codes 100 and 101), and bronze's other zeros: 251,456,088 whose reload copy is a sub-MHz frequency (cut to whole MHz, OURS-1) and 27 negative archive lines (OURS-4) | frequency | 178,614 | reject from silver (outside every amateur band, SOURCE-11) |
| SOURCE-21 | the WSPRnet archive lacks spots wspr.live has (the reload against bronze, ids in neither the archive nor bronze, less the 2026-01-03 burst, 2025-01..2026-04, 2026-12-14) 4,063,256 ids from wspr.live that the monthly archive and bronze don't have, less every row of SOURCE-14's 2026-01-03 burst (1,618,131 rows from one receiver): 2,445,125 ids from 2,365 receivers, counted as ids, not deduplicated by spot key. Ids an earlier backfill already put in bronze aren't counted, so this is what the reload adds, not the archive's whole gap. Two kinds. Late uploads: a station that uploads weeks after the fact misses the month's archive file; one receiver alone has 1,088,789 (2025-04..08, each month's last 8-15 days), and its spots of 2025-04-23..30 carry ids wspr.live assigned around 2025-05-15. And an hour the archive drops: 2026-01-17 14:00-14:59 holds 16,381 archive lines against about 300,000 in the hours around it, and wspr.live adds 217,486. The rest is spread across every month |  | 2,445,125 | none; the reload takes every id with an accepted row in the wspr.live files it reads (derived_from.merge; a rejected line adds no id); a spot uploaded after those files were fetched is still missing |
| SOURCE-22 | placeholder and generic receiver names (to 2026-12-18 00:00, scripts/bronze-checks/: reporter exactly one of the 13 names below; 4,129,553 on settled days (before 2026-09-19), 287,106 on days still settling) Receiver software that ships with a default callsign uploads spots under it when the operator never sets their own; N0CALL is mostly OpenWebRX's default, and its jumps line up with OpenWebRX releases. Reported by Phil, WSPRnet, whose counts match ours for 2014-2023. N0CALL 2,229,536 (2009 193, 2014 582, 2015 4, 2016 1, 2017 7, 2018 11, 2019 121, 2020 22, 2021 1,330, 2022 196,726, 2023 298,610, 2024 454,082, 2025 773,641, 2026 504,206); NOCALL 73,160 (2019 19,155, 2025 37,533, the rest under 8,000 a year); AB1CDE 30. It is many stations under one name, not one station: in 2025 N0CALL reports from 57 squares in 23 fields, and in 53.5% of the hours it reports at all it is in two or more fields at once (up to 7). The names are callsign-shaped, so SOURCE-2 doesn't count them. Generic receiver names found the same way, by one name reporting from many fields (added 2026-12-21): SWLNXZ 997,886, SWL 608,705, AUTO 375,851, SDRNXZ 86,328, NA00SDR 15,225, TEST 13,224, NA001SWL 12,317, NA001SDR 1,749, NA02SDR 1,508, KIWISDR 1,140. Exact, upper-case names only (no other case occurs). Real callsigns are never listed here, even one reported from two places at once, and stations that move (ships, balloons, rovers) are not placeholders | reporter | 4,416,659 | keep in bronze; flag in silver as a placeholder receiver, keep the spots for path and propagation work, and never use the name as a station identity: excluded from anything per station (receiver counts, station codes, per-station aggregates) |
| SOURCE-23 | several reports of one transmission at one site (to 2026-12-18 00:00, scripts/bronze-checks/: rows beyond the first under (timestamp, reporter, callsign, band, code), less those that repeat another row of their group in frequency and SNR (SOURCE-14's five-field key within the group): 101,564,025 under this key, 5,728,717 of them repeats. Settled days (before 2026-09-19): 100,985,575 and 5,379,486. 17,083 of the rows are under a SOURCE-22 placeholder name) One receiver name reports one transmission (transmitter, cycle, band and mode) more than once, each report with its own frequency and SNR: several receivers or decoders at one site, or alias decodes of a strong signal. The origin is not always resolved. WSPRnet rejects a second report under that key from 2022-03-15 (found by wspr.rocks, Phil VK7JJ): these rows are 1.1-1.5% of a day to 2022-03-14 and 0.006% from 2022-03-16; 94,433,856 before 2022-03-15 and 1,401,452 after. By year, as a share of the rows: 2008 1.06%, 2009 1.17%, 2010 0.49%, 2011-2015 0.01-0.19%, 2016 1.98%, 2017 3.86%, 2018 3.37%, 2019 2.96%, 2020 2.33%, 2021 2.41%, 2022 0.41%, 2023-2026 0.01-0.02%. On 2021-06-02 (83,145 groups, up to 25 rows): the receiver's locator differs in 98 groups and the source in none. Two reports within 10 Hz (38.6% of the day's extra rows, mostly two software versions) look like two decoders; two reports more than 10 Hz apart (28.8%, one version, SNR about 10 dB apart) like two receivers; groups of three or more spread over more than 50 Hz (16.9%, SNR spread 28 dB, on paths half the day's average length) are alias decodes of one strong transmission: one transmitter that day was decoded 11 to 17 times across 200 Hz by each of 12 receivers. Mode in the key separates 3,976 rows; before 2023-01-16 WSPRnet sent FST4W-120 and FST4W-900 as code 1, so the key can't separate those | reporter, frequency, snr, version | 95,835,308 | keep every row in bronze. Silver's reporting view keeps one row per (timestamp, reporter, callsign, band, mode), mode by day, in every era: the lowest id, WSPRnet's own rule since 2022-03-15. A SOURCE-22 placeholder name is never a site, so its rows are not collapsed by name: each stays its own observation. The others are flagged, never deleted, and the kept row carries the group's id, its members, group_n, the frequency spread, SNR minimum and maximum and the number of versions; alias_suspect where group_n is 3 or more and the spread over 50 Hz. SOURCE-14's re-upload flag stays (wspr.silver RULE-17); the view is wspr.silver RULE-18. Trials are built per receiving device (WsprDaemon's rx_id), never from the reporting view, and decode counts for crowding are taken after the collapse |
| SOURCE-16 | singletons, possible false decodes (not yet measured) A transmission heard by only one receiver in its cycle and band may be a false decode, or a genuine rare opening. | callsign, reporter |  | flag, never reject: a singleton flag in silver, so genuine rare openings survive; the receivers are counted per transmitter, start time, band and mode, after the union with WsprDaemon, as wspr.silver RULE-19 defines |
| SOURCE-24 | hours with no spots (the whole table, 2026-12-22: every hour from the first (2008-03-11 22:00) to 2026-12-21 20:00) 42 hours hold no row, in 10 runs (first hour, consecutive hours): 2008-03-12 03 +8, 2008-03-12 13 +8, 2008-03-13 04 +9, 2008-03-14 03 +2, 2008-03-14 06 +3, 2008-03-15 04 +1, 2008-03-16 10 +1, 2008-03-20 07 +1, 2020-04-30 16 +8, 2023-04-20 03 +1. All but two runs are WSPRnet's first nine days | timestamp | 0 | none: a gap in the record; the gap register holds each hour as a gap (data_mgmt.gap_register RULE-2), never as a band with nothing heard |

### Freshness

- **Expected lag:** under 48 hours
- **Settle:** Each scheduled run fetches again the newest 3 UTC days (wspr-live-download -settle-days 3), whatever an earlier fetch matched. It also counts wspr.live's rows for the 90 days before that (-verify-days 90) and fetches again any day that has grown since its file, at most 7 a night, the furthest behind first (-verify-max 7). Days grow after fetch: usually a tail of 0.4% or less, but catch-ups of +16% (2026-12-01) and +42% (2026-12-10), delayed upstream between WSPRnet and wspr.live (WsprDaemon received 12-10's spots a median 203 s after the spot). Silver treats a day as final 90 days after it; days inside that window are rebuilt in silver as they change.
- **Check:** the newest spot is under 48 hours old

### Reconciliation

- Against **the reload's inputs:** after a reload, per day: the table's ids equal the union of the ids of the input rows accepted (a rejected line adds no id, but its id stays when another input has an accepted row for it, OURS-4), the rejected lines are counted apart, and the rows from each input are counted; a per-source count can't check a union, since days like 2025-10-30 rightly hold ids wspr.live lacks
- Against **WSPRnet monthly archive:** every archive month, ids and counts against bronze
- Against **wspr.live:** every day by count; sampled days column by column

### Published

Bronze itself isn't published. ham-stats.com reads it directly today for its WSPR totals; the spec's rule is that a public figure comes from a curated table, so those figures move to silver or gold in the fix package.

## `wspr.bronze_uniform`

**Layer:** bronze · **Status:** active · **Changed in:** 5.0.0

wspr.bronze without minutes 0-9 of each hour: a view, for time-of-day work. Since 2023-10-16 WSPRnet has under-reported minutes 0-9 (wspr.bronze SOURCE-1), so a share-by-minute or share-by-hour figure from bronze is biased; this view is uniform across the whole record.

### Derived from

- Tables: `wspr.bronze`

**Reproducible:** yes; it's a view

### Writer

ionis-core src/38-wspr_bronze_uniform.sql (the view's definition)

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `38-wspr_bronze_uniform.sql` | IONIS-AI/ionis-core | wspr.bronze | no |

### Consumers

| Consumer | Use |
|---|---|
| none yet | meant for time-of-day analysis; nothing reads it today |

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `all of wspr.bronze's` | as wspr.bronze |  | as wspr.bronze | as wspr.bronze, with toMinute(timestamp) >= 10 |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | inherits wspr.bronze's defects |  | the same rows minus minutes 0-9 | as wspr.bronze Silver: no rule (no-silver-consequence): silver reads wspr.bronze, whose defects its own rules cover; nothing reads this view |
| OURS-2 | the view keeps the columns it was made with |  | A view's columns are fixed when it is created. Before 5.0.0 the file created it only if missing, so after wspr.bronze was replaced the view would have kept the 17-column layout (version FixedString(8), code UInt8: a longer version fails, -1 reads as 255) | Done (5.0.0): CREATE OR REPLACE VIEW; whenever wspr.bronze is replaced, 01-wspr_schema_v2.sql (v_data_integrity) and 38-wspr_bronze_uniform.sql are run again Silver: no rule (fixed-in-bronze): the view's columns equal wspr.bronze's, in order and type (checked 2026-12-22) |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | inherits wspr.bronze's source classes |  |  | as wspr.bronze Silver: no rule (no-silver-consequence): silver reads wspr.bronze, whose source classes its own rules cover |

### Freshness

- **Expected lag:** as wspr.bronze
- **Check:** as wspr.bronze

### Reconciliation

- Against **wspr.bronze:** holds no minute 0-9 row; every other bronze row is in it

### Published

Not published.

## `wspr.wsprdaemon_noise`

**Layer:** bronze · **Status:** active · **Changed in:** 6.0.0

WsprDaemon's noise table as wsprdaemon.org serves it: the noise each receiver measured on each band every two minutes, in WsprDaemon's units, one row per receiver and band. The input for silver's opportunity rows (a receiver listening and a transmitter active, but no decode). Whole UTC days from 2020-06-01: 1,389,130,372 rows from 2,385 daily files (2026-12-19).

### Derived from

- **WsprDaemon noise database (its noise table):** one Parquet file per UTC day, under a noise* folder. Kept: every file unaltered.

**Reproducible:** yes, from the daily files

### Writer

wsprdaemon-ingest, loading the whole-day files wsprdaemon-download keeps (ionis-apps 4.17.0), a day once it is 8 days old

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `wsprdaemon-ingest` | IONIS-AI/ionis-apps | the daily Parquet files, through ClickHouse's Parquet reader | no |

### Consumers

| Consumer | Use |
|---|---|
| wspr.wsprdaemon_noise_silver (planned) | the curated noise rows, its only reader in silver; the opportunity table (D5) reads that |

### Storage

MergeTree, partitioned by `toYYYYMM(time)`, ordered by `(time, site, receiver, band)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `time` | DateTime | UTC | start of the two-minute measurement interval | even minutes; odd is SOURCE-5 |  |  |
| `site` | LowCardinality(String) |  | the WsprDaemon reporting site (the station's callsign) | present |  |  |
| `receiver` | LowCardinality(String) |  | a receiver at the site, kept apart from the site's others | present |  |  |
| `rx_loc` | LowCardinality(String) |  | receiver's Maidenhead locator | 4 or 6 characters of Maidenhead, any case; anything else is SOURCE-6 |  |  |
| `band` | LowCardinality(String) |  | the band as WsprDaemon names it | metres as text (2200, 630, 160, 80, 60, 40, 30, 20, 17, 15, 12, 10, 8, 6), 60eu and 80eu, 22 (WsprDaemon's name for 13.555 MHz, an ISM frequency), or a time-station channel (WWV_2_5 to WWV_25, CHU_3, CHU_7, CHU_14, WWVB); other labels are SOURCE-8 |  |  |
| `rms_level` | Float32 | dBm in 1 Hz | noise from the RMS of the quietest 50 ms between transmissions; the absolute level depends on the receiver's calibration offset | -200 to 0; outside it is SOURCE-4 | -999.9: not measured |  |
| `c2_level` | Float32 | dBm in 1 Hz | noise from the FFT of wsprd's c2 file; the absolute level depends on the receiver's calibration offset | -200 to 0; outside it is SOURCE-4 | -999.9: not measured |  |
| `ov` | Int32 |  | times the receiver set its overload flag in the interval | 0 or more; a billion or more is SOURCE-9 |  |  |
| `wd_ingested_at` | DateTime |  | WsprDaemon's own ingested_at, as served | WsprDaemon's default, 1970-01-01, on most rows; a real arrival time on 23,556,555 (to 2026-12-11) |  |  |
| `file_path` | LowCardinality(String) |  | the file the row came from, relative to the WsprDaemon data folder | noise*/YYYY-MM-DD.parquet |  |  |
| `fetched_day` | Date |  | the UTC day the file covers | the file's day |  |  |
| `source` | LowCardinality(String) |  | where the row came from | wsprdaemon |  |  |
| `ingested_at` | DateTime | UTC | when the row was loaded (our load time) | not in the future |  |  |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | noise rows that reach WsprDaemon after the day is fetched a day is fetched once, at 8 days old. Over the 60 days to 2026-12-11, 2.2 thousand of 57 million noise rows arrived more than 7 days late; those after the fetch are not in the file |  | under 0.01% of a day | wsprdaemon-download -verify (ionis-apps 4.26.0) compares every fetched day with the servers' day counts and reports; a day the servers now hold more of is fetched again with -refetch (4.27.0), or, where their copy lacks some of ours, with -refetch -consensus (4.28.0, two of three servers agreeing), the old kept in history/ |
| SOURCE-2 | WsprDaemon's servers hold different copies of 2026-04-19 to 05-21 (count() per day on wd10, wd20 and wd30, 2026-12-18; our files fetched 2026-12-13, one server per day in turn) on 30 of the 33 days wd20's count differs from wd10's and wd30's, which agree on every day: 383,509 fewer in all, up to 20,879 a day; on 05-16 and 05-17 wd20 holds more. Our files are a mix: 10 days came from wd20 (04-20, 04-23, 04-26, 04-29, 05-02, 05-05, 05-08, 05-11, 05-14, 05-17), the rest from wd10 or wd30, and each file's fetch record names its server. A -verify count against one server therefore reports some days as the server holding more and others as fewer, when they are the same disagreement. The same weeks differ in the spots table (wspr.wsprdaemon_raw SOURCE-10). Separately, 12-07: wd30 counts 2 rows fewer than our file (992,975 against 992,977, -verify 2026-12-19); after the consensus runs it is the only day outside this range that differs |  | 383,509 | bronze keeps the copy two of the three servers agree on (KI7MT 2026-12-18): the wd20 days are fetched again with wsprdaemon-download -refetch -consensus (ionis-apps 4.28.0), at exactly the agreed count; the outvoted copies are kept in raw history/ with every server's count. To be reported to WsprDaemon |
| SOURCE-3 | no noise for 2024-10 (the fetch, 2026-12-12 (wd10, wd20 and wd30 in turn), and wsprdaemon-download -verify, 2026-12-18 (wd20)) WsprDaemon holds no noise rows for any day of October 2024: all 31 files are empty Parquet (0 rows, 303 bytes) as the servers served them (the fetch records name wd10 on 11 days, wd20 and wd30 on 10 each), and wd20 counted no day of the month at verify time. -verify counts a day empty on both sides as equal, so the month was compared, not skipped. Spots for the month are there |  | 0 | none: a gap in the source; silver has no noise-based opportunity rows for 2024-10 and says so |
| SOURCE-4 | noise levels no receiver measures (fetched days to 2026-12-11, the bronze re-audit (N3) and scripts/bronze-checks/; the counts overlap) -999.9 is WsprDaemon's 'not measured': c2_level on 2,286,114 rows, rms_level on none. 4,119 rows hold a level below -1,000, down to about -9.9e11, which is not that marker (the count recorded here before put them under it). Beyond those, rms_level is outside -200 to 0 on 561,669 rows and c2_level on 691,163, up to 2,163 and 2,173 dBm; 490,048 rows hold a level above 2,000 | rms_level, c2_level | 2,995,884 | silver reads -999.9 as not measured and any other level outside -200 to 0 as unknown: the row still shows the receiver was listening, with no noise level |
| SOURCE-5 | a measurement starting on an odd minute (the whole table, 2026-12-19, from 2022-04-27; found by the bronze audit (C14-06)) | time | 3,418,923 | kept and flagged as off WsprDaemon's two-minute grid; silver matches it, like any row, to the transmission windows its interval overlaps |
| SOURCE-6 | a receiver locator that isn't a Maidenhead locator (fetched days to 2026-12-11, the bronze audits (C14-06, N1) and scripts/bronze-checks/) not 4 or 6 characters on 1,939,127 rows: empty on 1,554,339, 5 characters (FN30h) on 363,616, 1 or 2 on 21,172. 4 or 6 characters but not Maidenhead pairs on 21,206 | rx_loc | 1,960,333 | silver takes a 5-character locator's first 4 if they are a Maidenhead field and square; any other is an unknown location |
| SOURCE-7 | days and hours with no noise at all (every UTC hour from 2020-06-01 to 2026-12-11, the bronze re-audit (N2) and scripts/bronze-checks/) 47 daily files hold no rows: 2020-06-24 and 25, 2020-08-08 to 17, 2022-03-01 to 03, 2022-07-14 and all of 2024-10 (SOURCE-3). With the days the files cover only in part, 1,242 hours, 498 of them outside 2024-10. Runs (first hour, consecutive hours): 2020-06-22 07 +34, 2020-06-23 18 +68, 2020-08-07 16 +248, 2020-08-18 01 +22, 2022-01-15 02 +1, 2022-03-01 00 +72, 2022-07-13 07 +3, 2022-07-13 11 +43, 2022-07-15 07 +1, 2024-10-01 00 +744, 2024-11-01 18 +6 |  | 0 | none: a gap in the source. Missing noise is never evidence that a receiver was listening; silver has no opportunity rows for these hours |
| SOURCE-8 | band labels that aren't metres (fetched days to 2026-12-11, the bronze re-audit (N1) and scripts/bronze-checks/) '0' 10,205 rows, '1' 39,014, '2' 25,953, '8_1' 754, '8_2' 754 and '40680400Hz' 2,249. 0, 1 and 2 are WsprDaemon's VHF and UHF bands, not unknowns as recorded here before: the same receivers' spots in the same intervals are at 1296.50 MHz (label 0, 866 matched), 432.30 MHz (1, 7,845) and 144.49 MHz (2, 354), 2026-12-21 | band | 78,929 | silver reads 0 as 23 cm, 1 as 70 cm and 2 as 2 m (wspr.wsprdaemon_noise_silver RULE-2); it rejects the rest, counted per label (RULE-3): 40680400Hz is 40.6804 MHz, 8 m, outside every amateur band wspr.silver keeps, and 8_1 and 8_2 name no band |
| SOURCE-9 | overload counts too large for two minutes (fetched days to 2026-12-11, the bronze re-audit (N4) and scripts/bronze-checks/) a billion or more on 317,280 rows; 59 hold 2,147,483,647, the largest Int32, which looks like a counter that saturated. None is negative | ov | 317,280 | kept as served; silver reads an ov of a billion or more as unknown, not a count |

### Freshness

- **Expected lag:** 8 days: a day is fetched once it is 8 days old (SOURCE-1)
- **Settle:** As wspr.wsprdaemon_raw: fetched once at 8 days old and final; -verify (by hand) and -refetch -consensus correct later differences (SOURCE-2). Silver treats a day as final once loaded.
- **Check:** the newest fetched_day is 8 or 9 days ago

### Reconciliation

- Against **the daily files:** wspr.wsprdaemon_ingest_log: each file's footer row count = rows loaded from it, none rejected
- Against **wspr.wsprdaemon_ingest_log:** row counts per file_path sum to the table's rows

### Published

Not published.

## `wspr.wsprdaemon_raw`

**Layer:** bronze · **Status:** active · **Changed in:** 6.0.0

WsprDaemon's spots table as wsprdaemon.org serves it: every column, WsprDaemon's units, one row per receiver. Kept separate from wspr.bronze and tagged with its source, never merged into it. Whole UTC days from 2020-03-29: 4,189,449,825 rows from 2,449 daily files (2026-12-19). WsprDaemon changed its format in 2025: from 2025-01-09 code is its own mode number and version is filled, and from 2025-05-04 band mixes metres and MHz (SOURCE-11, SOURCE-12).

### Derived from

- **WsprDaemon spot database (its spots table):** one Parquet file per UTC day, under a spots* folder: spots, whole days fetched by wsprdaemon-download from wsprdaemon.org's public servers, each with a fetch record; spots-minute-0-9, the earlier extract of minutes 0-9. Kept: every file unaltered.

**Reproducible:** yes, from the daily files, one file per table and day: the loader refuses two files for a day, or a day another file already holds. The whole days replace the extract by a --full reload into new tables from spots/ (and noise/), with the extract outside the loader's folder, unaltered; the swap waits until every day the live table holds has its whole day in the new one, compared column by column with the azimuths cast to Float32.

### Writer

wsprdaemon-ingest, loading the whole-day files wsprdaemon-download keeps (ionis-apps 4.17.0), a day once it is 8 days old.

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `wsprdaemon-ingest` | IONIS-AI/ionis-apps | the daily Parquet files, through ClickHouse's Parquet reader | no |

### Consumers

| Consumer | Use |
|---|---|
| wspr.wsprdaemon_silver (planned) | the curated WsprDaemon spots, its only reader of spots in silver; its minute 0-9 spots stay there, never in wspr.bronze or wspr.silver (D8) |
| wspr.balloon_list (planned) | location evidence only: a callsign with a valid locator here is not type-2 telemetry (its RULE-3) |

### Storage

MergeTree, partitioned by `toYYYYMM(time)`, ordered by `(time, rx_sign, tx_sign)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `time` | DateTime | UTC | start of the transmission window | a whole minute within the file's UTC day, on the grid of the mode code gives for the row's day (see code): even minutes for WSPR-2 and FST4W-120, every 5 for FST4W-300, every 15 for WSPR-15 and FST4W-900, every 30 for FST4W-1800; off the grid is SOURCE-7 |  |  |
| `band` | Int16 |  | WsprDaemon's band: in metres to 2025-05-03; from 2025-05-04 in metres on some rows and in whole MHz on others (SOURCE-12) | to 2025-05-03, metres 2200 to 2 (70 and 23 when WsprDaemon reports them); from 2025-05-04 also 7, 14, 3, 21, 18, 28, 24, 1, 5, 50 and 13 (MHz), 0 for 630 m and -1 for 2200 m, so 10 and 40 can each mean two bands | to 2025-05-03, 9999 or 0: not a band WsprDaemon names |  |
| `rx_sign` | LowCardinality(String) |  | receiver's callsign | present |  |  |
| `rx_lat` | Float32 | degrees | receiver latitude | -90 to +90 | -999: unknown (WsprDaemon's placeholder); another value out of range is SOURCE-16 |  |
| `rx_lon` | Float32 | degrees | receiver longitude | -180 to +180 | -999: unknown; another value out of range is SOURCE-16 |  |
| `rx_loc` | LowCardinality(String) |  | receiver's Maidenhead locator | 4 or 6 characters of Maidenhead, any case; anything else is SOURCE-16 |  |  |
| `tx_sign` | LowCardinality(String) |  | transmitter's callsign | present |  |  |
| `tx_lat` | Float32 | degrees | transmitter latitude | -90 to +90 | -999: unknown; another value out of range is SOURCE-16 |  |
| `tx_lon` | Float32 | degrees | transmitter longitude | -180 to +180 | -999: unknown; another value out of range is SOURCE-16 |  |
| `tx_loc` | LowCardinality(String) |  | transmitter's Maidenhead locator | 4 or 6 characters of Maidenhead, any case; anything else is SOURCE-3 |  |  |
| `distance` | Int32 | km | short-path great-circle distance | 0 to 20038 | -999: unknown; another value out of range is SOURCE-16 |  |
| `azimuth` | Float32 | degrees | short-path bearing | 0 to 360 | -999: unknown; another value out of range is SOURCE-16 |  |
| `rx_azimuth` | Float32 | degrees | short-path bearing | 0 to 360 | -999: unknown; another value out of range is SOURCE-16 |  |
| `frequency` | UInt64 | Hz | received frequency | frequency_mhz in Hz |  |  |
| `power` | Int8 | dBm | transmitter power | 0 to 60 |  |  |
| `snr` | Int8 | dB in 2.5 kHz | signal-to-noise ratio | -50 to +50 |  |  |
| `drift` | Int8 | Hz per minute | drift as decoded | -4 to +4 |  |  |
| `version` | LowCardinality(Nullable(String)) |  | the reporting software's version, as WsprDaemon serves it | the strings as served, not a list of allowed values. NULL to 2025-01-08; from 2025-01-09 filled on some rows (602,163,058 in all). By the part before the first hyphen, WD_ kept distinct (whole table, the final bronze re-audit 2026-12-19, C14-W2): 3.2.3-<build> 37,394,096 (2025-01-09 to 11-23; 28,652,147 of them in 2025-05 to 10); from 2025-05-04 to 11-23 also 3.3.2-<build> 244,561,854, 3.2.3 36,733,962, 3.1.7 19,764,210, 3.2.1 12,090,513, 3.0.6 4,681,293, 3.1.5 3,839,647 (to 10-20), 3.0.3.4 2,819,389, 3.3.1-<build> 2,518,419, and 3.1.4 561 (2025-10-23); WD_3.3.2-<build> 206,135,350 (2025-08-07 10:30 to 2026-02-23); 4.0 31,623,764 (2026-05-18 on). NULL on the rest |  |  |
| `code` | Int8 |  | the mode. To 2025-01-08 as WSPRnet codes it: 0 and 1 WSPR-2 (1 also covering FST4W-120 and -900 before 2023-01-16, as in wspr.bronze), 2 WSPR-15, 3 FST4W-120, 4 FST4W-300, 5 FST4W-900, 8 FST4W-1800. From 2025-01-09 as WsprDaemon numbers it (SOURCE-11): 1 (to 2026-02-23), 0 (2026-04-19 to 05-14) and 2 WSPR-2, 3 FST4W-120, 6 FST4W-300, 16 FST4W-900, 31 FST4W-1800 (6, 16 and 31 from 2025-01-19); 4, 5 and 8 keep their old meaning until 2025-04-08 | -1, 0, 1, 2, 3, 4, 5, 6, 8, 16, 31; -1 (39,556 rows, 2025-10-18 to 2026-02-23) names no mode |  |  |
| `frequency_mhz` | Float64 | MHz | received frequency | 0.1 to 1300 |  |  |
| `rx_id` | LowCardinality(String) |  | WsprDaemon's receiver id | present |  |  |
| `v_lat` | Float32 | degrees | WsprDaemon's vertex latitude | -90 to +90 | -999: unknown; another value out of range is SOURCE-16 |  |
| `v_lon` | Float32 | degrees | WsprDaemon's vertex longitude | -180 to +180 | -999: unknown; another value out of range is SOURCE-16 |  |
| `c2_noise` | Float32 | dBm in 1 Hz | noise from the FFT of wsprd's c2 file; the absolute level depends on the receiver's calibration offset | -200 to 0 | -999: not measured; another value outside -200 to 0 is SOURCE-17 |  |
| `sync_quality` | UInt16 |  | decoder sync quality | 0 to 10000; above is SOURCE-18 |  |  |
| `dt` | Float32 | seconds | time offset | -10 to +10 |  |  |
| `decode_cycles` | UInt32 |  | decoder cycles | under 100000; above is SOURCE-18 |  |  |
| `jitter` | Int16 | Hz | frequency jitter | -100 to +100 |  |  |
| `rms_noise` | Float32 | dBm in 1 Hz | noise from the RMS of the quietest 50 ms between transmissions; the absolute level depends on the receiver's calibration offset | -200 to 0 | -999: not measured; another value outside -200 to 0 is SOURCE-17 |  |
| `blocksize` | UInt16 |  | decoder block size | 0 to 4; above is SOURCE-18 |  |  |
| `metric` | Int32 |  | decoder metric | -1000 to 100000 |  |  |
| `osd_decode` | UInt8 |  | 1 if decoded by ordered-statistics decoding | 0 or 1; above is SOURCE-18 |  |  |
| `nhardmin` | UInt16 |  | hard errors in the decode | 0 to 200; above is SOURCE-18 |  |  |
| `ipass` | UInt8 |  | decoder pass | 0 to 3; above is SOURCE-18 |  |  |
| `proxy_upload` | UInt8 |  | 1 if uploaded by proxy | 0 or 1 |  |  |
| `ov_count` | UInt32 |  | times the receiver set its overload flag in the two-minute interval | under 1e9; above is SOURCE-18 |  |  |
| `rx_status` | LowCardinality(String) |  | receiver status | present |  |  |
| `band_m` | Int16 | metres | band in metres; equal to band to 2025-05-03 | 2200 to 2 | 0: to 2025-05-03 not a band WsprDaemon names (1,908 rows, with band 0, SOURCE-4), from 2025-05-04 not set; 9999: a frequency WsprDaemon names no band for (2,052,510 rows from 2020-07-25, SOURCE-4), nearly all 13.555 MHz or 40.68 MHz (8 m) |  |
| `id` | UInt64 ALIAS |  | WsprDaemon's spot id, defined as WsprDaemon defines it: cityHash64(rx_sign, tx_sign, band, rx_id, time, frequency). An ALIAS there too, so computed and never in a file | equal to WsprDaemon's id for the same row (checked on a sample) |  |  |
| `wd_ingested_at` | DateTime |  | WsprDaemon's own ingested_at, as served | 1970-01-01, WsprDaemon's default, on most rows; a real arrival time on 81,645,048 (to 2026-12-11) |  |  |
| `file_path` | LowCardinality(String) |  | the file the row came from, relative to the WsprDaemon data folder | spots*/YYYY-MM-DD.parquet |  |  |
| `fetched_day` | Date |  | the UTC day the file covers | the file's day |  |  |
| `source` | LowCardinality(String) |  | where the row came from | wsprdaemon |  |  |
| `ingested_at` | DateTime | UTC | when the row was loaded (our load time) | not in the future |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | two columns carry nothing | 21,979,802 | id was 0 on every row and the table recorded no load time. The 0 was ours: WsprDaemon's id is an ALIAS (a hash of the spot), which a SELECT * export never includes, and our loader filled the missing column with 0. ingested_at held WsprDaemon's 1970-01-01 default | id is the same ALIAS WsprDaemon uses; WsprDaemon's ingested_at is kept as wd_ingested_at and ingested_at is our load time (4.0.0); the reload rebuilds the table so Silver: no rule (fixed-in-bronze): every row now carries WsprDaemon's id and our load time, so silver reads them as they are |
| OURS-2 | the loader isn't merged |  | wsprdaemon-backfill.sh was on an unmerged ionis-apps branch, and downloaded and loaded in one step | wsprdaemon-ingest, packaged in ionis-apps-wspr, loads the kept files with a per-file load log; downloading is a separate downloader's job (4.0.0) Silver: no rule (fixed-in-bronze): the loader is merged and packaged; nothing reaches silver from the old branch |
| OURS-3 | azimuths held narrower than served | 0 | WsprDaemon serves them as Int16 in its early files and Float32 in later ones (2023 on); held as Int16, a fraction would be cut off on load without a word. None was. 362 rows hold a fraction in at least one of them (the bronze re-audit, W5), which Float32 keeps | Float32, which holds both exactly; src/53 changes an existing table in place (4.2.0) Silver: no rule (fixed-in-bronze): no fraction was ever lost, and silver recomputes bearings from the squares (wspr.wsprdaemon_silver RULE-10) |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | unknown positions (the whole table, 2026-12-19) | rx_lat, rx_lon, tx_lat, tx_lon, v_lat, v_lon, distance, azimuth, rx_azimuth | 76,935,431 | read -999 as unknown; silver recomputes position from the locators |
| SOURCE-2 | noise not measured (the whole table, 2026-12-19) | c2_noise, rms_noise | 3,031,544 | read -999 as unknown |
| SOURCE-3 | transmitter locator not valid (the whole table, 2026-12-19: not two letters A-R, two digits and optionally two letters A-X (25,779,008 of them not 4 or 6 characters long). 501,154 on the minute 0-9 extract) | tx_loc | 70,398,346 | reject from silver |
| SOURCE-4 | not a band WsprDaemon names (the whole table, 2026-12-19) band_m 0 to 2025-05-03 on 1,908 rows (band 0), and band_m 9999 on 2,052,510 (704,896 before 2025-05-04, every one with band 9999 too; 1,347,614 from): 1,806,852 at 13.555 MHz (an ISM frequency, not an amateur band; first 2022-05-10 18:40, 700,989 before 2025-05-04 and 1,105,863 from), 242,262 at 40.68 MHz (8 m, which ADIF defines as 40 to 45 MHz; first 2023-03-07 15:30, 512 before and 241,750 from), and 3,396 at other frequencies (first 2020-07-25 10:48, 3,395 before and one on 2026-02-03 at 7,851,561 Hz). 2025-05-04 is where band's encoding changes (SOURCE-12), not where 9999 starts. From 2025-05-04 band 0 is 630 m (SOURCE-12), not this. One more row, 2020-03-29 10:00, holds band and band_m 44 at 7.04 MHz, a band nobody names | band, band_m | 2,054,418 | silver takes the band from frequency (SOURCE-12), on both sides of 2025-05-04, by the band function wspr.bronze uses, and rejects a frequency outside every amateur band it names, as wspr.silver does: 13.555 MHz and 40.68 MHz among them, so both inputs of the join hold the same bands |
| SOURCE-5 | power outside 0-60 or SNR outside ±50 (the whole table, 2026-12-19) | power, snr | 103,137 | reject from silver |
| SOURCE-6 | one station's receivers each report the same spot (fetched days to 2026-12-11, the whole table, scripts/bronze-checks/ (the bronze re-audit, W4, found it on a sample)) On (time, rx_sign, tx_sign, band) 1,342,155,116 rows are in excess, about a third of the table: a WsprDaemon site runs several receivers under one callsign, and each reports what it decodes. Adding rx_id, the receiver, leaves none, and no two rows with the same time, receiver call and transmitter share WsprDaemon's id (which includes rx_id). So no row is a repeat of another. The 8,487,909 recorded here before counted re-uploads on the callsign key, which is the wrong key |  | 1,342,155,116 | none in bronze: every row is one receiver's decode, unique on (time, rx_sign, rx_id, tx_sign, band) as served. Silver keys a spot on the receiver too, never the callsign alone: it keeps this key as served and checks it unique (wspr.wsprdaemon_silver RULE-13). Its cleaned values (band from frequency, SOURCE-12; the transmitter without brackets, SOURCE-19) can coincide where the served ones don't, and both rows are kept; a figure that wants one decode per station chooses among its receivers by a stated rule, and never calls the others duplicates |
| SOURCE-7 | a start minute off the mode's transmission grid (the whole table, 2026-12-19, each row's mode read from code as its day's numbering gives it (SOURCE-11)) 7,350 to 2025-01-08 and 95,308 from 2025-01-09. Code 1 before 2023-01-16 can be FST4W-900, so it is on its grid at even minutes or at :15 and :45 (72 rows are at :15 or :45). Code -1 names no mode, so its 39,556 rows can't be checked (32,550 of them are on odd minutes). Read with the old numbering, 1,011,410,044 code 2 rows from 2025-01-09 would be off WSPR-15's 15-minute grid: they are WSPR-2 on its 2-minute grid, not this defect | time, code | 102,658 | reject from silver, the mode taken from code by its day's numbering, never the old numbering for every day; code -1 names no mode, and its rows are rejected too |
| SOURCE-9 | half as many receivers from 2024-05-11 (the WsprDaemon bulk download, 4,818 days, distinct receivers per day, 2026-12-12) distinct receivers per day fall from 68-75 to 36 on 2024-05-11 and stay at 34-41, while spots per remaining receiver are unchanged, so spots per day step down by about half. Observed in the download only: whether those receivers stopped reporting or their rows are missing from WsprDaemon's database is not yet checked against an independent source (wspr.live lists WsprDaemon receivers too) |  |  | none until the cause is known; a figure or model that counts spots across the date states the step |
| SOURCE-8 | spots that reach WsprDaemon after the day is fetched (lateness in the file, spots timed 2026-10-13 00:00 to 2026-12-11 23:59 (60 UTC days), lateness = wd_ingested_at - time in seconds, rows with wd_ingested_at in 1970 left out; the final bronze re-audit 2026-12-19 (C14-W1) and scripts/bronze-checks/) a day is fetched once, at 8 days old. Of 158,390,071 spots in the window, 76,759,657 (48.5%) carry WsprDaemon's ingested_at default (1970-01-01), so their arrival is unknown; of the 81,630,414 with a real arrival, 8,182,898 (10.0%) arrived more than 86,400 s late, 5,241,581 (6.4%) more than 172,800 s and 7,737 more than 604,800 s (7 days), at most 29.94 days: 2026-10-25 19, 11-04 81, 11-08 4,544, 11-10 3,072, 11-15 21. Those are spots that reached the servers late and were still fetched (a refetch brings later ones in); how many arrive after a day's fetch can't be counted from the file |  | unknown: spots that arrive after the fetch are in no file | wsprdaemon-download -verify (ionis-apps 4.26.0) compares every fetched day with the servers' day counts and reports; a day the servers now hold more of is fetched again with -refetch (4.27.0), the new copy replacing the file only holding every row of it, the old kept in history/. Where the servers hold a copy that lacks some of ours (June 2026: all three agree on copies lacking up to a few hundred rows of what we fetched), the two-of-three rule decides, through -refetch -consensus (4.28.0) |
| SOURCE-10 | WsprDaemon's servers hold different copies of 2026-04-19 to 05-21 (count() per day on wd10, wd20 and wd30, 2026-12-18; our files fetched 2026-12-13, one server per day in turn) on 30 of the 33 days wd20 holds fewer spots than wd10 and wd30, which agree on every day: 1,446,247 in all, up to 79,851 a day. It is not a subset: wd10's copy of 04-24 lacks 56,506 of the spots in wd20's. Our files are a mix: 10 days came from wd20 (04-21, 04-24, 04-27, 04-30, 05-03, 05-06, 05-09, 05-12, 05-15, 05-21), the rest from wd10 or wd30, and each file's fetch record names its server. A -verify count against one server therefore reports the wd20 days as the server holding more, and the others as fewer, when they are the same disagreement. 04-21 was fetched again on 2026-12-18 and came from wd20 with the same 2,077,719 rows; the earlier copy is kept. Separately, 12-07: the server counted 1 spot fewer than our file; equal after the consensus runs (-verify 2026-12-19: 2,449 days compared, 2,449 equal) |  | 1,446,247 | bronze keeps the copy two of the three servers agree on (KI7MT 2026-12-18): the wd20 days are fetched again with wsprdaemon-download -refetch -consensus (ionis-apps 4.28.0), which takes a day from an agreeing server at exactly the agreed count; the outvoted copies are kept in raw history/ with every server's count and the rows of ours the agreed copy lacks. A plain -refetch is not used in this range: its every-row check cannot pass where wd20 holds rows the others lack. To be reported to WsprDaemon |
| SOURCE-11 | WsprDaemon numbers the modes its own way from 2025-01-09 (the whole table, 2026-12-19; found by the bronze audit (C14-05)) to 2025-01-08 code is WSPRnet's (2 is WSPR-15). From 2025-01-09 code 2 is WSPR-2: 1,083,702,969 rows, all but 60,067 on even minutes; code 1 (WSPR-2) carries on beside it until 2026-02-23. From 2025-01-19 FST4W-300, -900 and -1800 are 6, 16 and 31 (the transmission minutes plus one), while 4, 5 and 8 last until 2025-04-08. The same day version starts to be filled, with the reporting software's version, so the change looks like WsprDaemon's new release reporting in its own terms | code, version | 1,083,702,969 | silver maps code to mode by the row's day, as the code column lists; WsprDaemon to be asked to confirm the numbering. Never apply the old numbering to rows from 2025-01-09: SOURCE-7 would then reject about a billion real WSPR-2 spots |
| SOURCE-12 | band in metres or in MHz from 2025-05-04 (the whole table, 2026-12-19; found by the bronze audit (C14-05)) from 2025-05-04 band and band_m disagree on 287,830,516 rows: band holds the band in whole MHz on some (7 for 40 m, 14 for 20 m, 3 for 80 m, 1 for 160 m, 0 for 630 m, -1 for 2200 m) and metres on others, so 10 (30 m and 10 m) and 40 (40 m and 8 m) are ambiguous. band_m holds metres, or 0 where it isn't set | band, band_m | 287,830,516 | silver takes the band from frequency, never from band or band_m |
| SOURCE-13 | decoder figures outside their ranges (the whole table, 2026-12-19; no row is in two of the three) metric outside -1,000 to 100,000 on 28,139,458 rows (WsprDaemon 4.0 serves -378,000 to 810,000; the lowest at 2026-11-08 22:56); a time offset beyond ±10 s on 692 (up to 1,599 s, 2022-08-26 20:10); drift beyond ±4 Hz a minute on 1,921 | metric, dt, drift | 28,142,071 | metric is kept as served and silver doesn't use it; a time offset beyond ±10 s or drift beyond ±4 is not a valid decode, and silver rejects it |
| SOURCE-14 | receiver names with no letter (fetched days to 2026-12-11, 2026-12-21, and scripts/bronze-checks/) 320 names with no letter at all: 0 on 1,047 rows (from 2022-04-08), and 1, 84, -999 and others | rx_sign | 2,652 | silver rejects every receiver name with no letter |
| SOURCE-15 | days and hours with no spots (every UTC hour from 2020-03-29 to 2026-12-11, the bronze re-audit and scripts/bronze-checks/) Nine daily files hold no rows: 2020-03-30 and 31, 2020-05-05 to 07, 2022-03-01 to 03 and 2024-12-05; 2020-03-29, the first day, holds 15 spots. With the days covered only in part, 388 hours in 20 runs (first hour, consecutive hours): 2020-03-29 00 +10, 2020-03-29 11 +5, 2020-03-29 17 +62, 2020-04-01 08 +1, 2020-04-01 13 +3, 2020-04-01 17 +1, 2020-04-01 19 +13, 2020-05-04 08 +101, 2022-01-15 02 +1, 2022-03-01 00 +87, 2022-07-06 22 +2, 2022-07-07 18 +1, 2022-07-13 16 +1, 2022-07-14 06 +16, 2024-12-02 13 +2, 2024-12-02 16 +1, 2024-12-02 18 +1, 2024-12-02 20 +24, 2024-12-03 21 +2, 2024-12-04 01 +54 |  | 0 | none: a gap in the source; silver reads it as no observation |
| SOURCE-16 | positions out of range that aren't the placeholder, and receiver locators not valid (fetched days to 2026-12-11, the bronze re-audit (W1) and scripts/bronze-checks/) Besides SOURCE-1's -999, 660,821 rows hold a coordinate, distance or bearing out of range: receiver latitude 594,602 and longitude 626,185 (e.g. 361.5 and 653.1 degrees), transmitter 1,475 and 1,477, vertex 159,901 and 153,769 (to about 3e8 degrees; four v_lon are NaN, spots/2026-08-23.parquet rows 54,778 to 54,798, already counted by their v_lat of -146.5), distance 5 (down to -41 km), azimuth 978, reverse bearing 960; the counts overlap. Separately, rx_loc is not a Maidenhead locator on 8,733,506 rows, 8,720,145 of them not 4 or 6 characters | rx_lat, rx_lon, tx_lat, tx_lon, v_lat, v_lon, distance, azimuth, rx_azimuth, rx_loc | 660,821 | silver never uses a served coordinate, distance or bearing: it computes them from the locators, both checked as Maidenhead (any case, the field upper-cased); a spot with either locator not valid is rejected, as SOURCE-3 and wspr.silver's invalid-locator rule say |
| SOURCE-17 | spot noise outside -200 to 0 that isn't -999 (fetched days to 2026-12-11, the bronze re-audit (W3) and scripts/bronze-checks/) c2_noise on 143,635 rows, rms_noise on 15,544, up to 2,164.5 and 2,200 | c2_noise, rms_noise | 151,491 | silver reads a noise value outside -200 to 0 as unknown, as it does -999 |
| SOURCE-18 | decoder figures outside the ranges given here (fetched days to 2026-12-11, the bronze re-audit (W2) and scripts/bronze-checks/; the counts overlap) sync_quality above 10,000 on 34,202 rows (up to 65,535); decode_cycles 100,000 or more on 28 (up to 4,294,967,295); blocksize above 4 on 35 (up to 65,528); osd_decode above 1 on 555 (up to 248); nhardmin above 200 on 10 (up to 460); ipass above 3 on 55,417 (up to 80); ov_count a billion or more on 677,087 (up to 2,147,483,646). jitter and proxy_upload are all in range | sync_quality, decode_cycles, blocksize, osd_decode, nhardmin, ipass, ov_count | 767,254 | kept as served; silver uses none of these figures, and a value out of range is unknown wherever one is read |
| SOURCE-19 | a transmitter callsign in angle brackets (the whole table, 2026-12-21, from 2020-03-29 16:08) WsprDaemon serves a hashed-callsign decode as <CALL> (<HB9BPG>); WSPRnet holds the same spots without the brackets: in wspr.bronze no transmitter has them (2025-06-01: 0 of 4,112,310 rows), and all 725 bracketed WsprDaemon transmitters of 2025-06-01 12:00 to 12:20 are in wspr.bronze at the same minute unbracketed. 256,284,179 are a callsign once the brackets are removed; 2,897,770 are not | tx_sign | 259,181,949 | silver removes one enclosing pair of brackets and judges what is left as wspr.silver judges a transmitter (wspr.wsprdaemon_silver RULE-5 and RULE-6) |
| SOURCE-20 | receiver names in WsprDaemon's own form, not WSPRnet's (the whole table, 2026-12-21: names with a letter that don't match WSPRnet's reporter shape ^[A-Z0-9/]{3,12}(-[A-Z0-9]{1,2})?$) 21 names, real WsprDaemon sites: lower case (w7wkr-2 9,486,042 rows, w7wkr-k1 4,273,451), longer suffixes (WA2TP-DEV 7,976,196, AB4EJ-RX888 922,669, N8UR-SIGMOND 455,112), underscores (K8NVH_K0, KIWI_1) and plain names (TuhuraOtago 92,398). Names with no letter at all are SOURCE-14 | rx_sign | 23,925,247 | silver keeps rx_sign as served: with rx_id it names the receiver, and it is never judged by wspr.silver's reporter shape; mapping a site name to the name WSPRnet shows is the WSPR/WsprDaemon join's (D4) |
| SOURCE-21 | a mode code the decoder's fields disagree with (2025-06-01 to 14, 26,783,914 spots, 2026-12-22) WsprDaemon's FST4W decoder leaves ipass 0 and fills sync_quality; its WSPR decoder does the reverse (wspr.wsprdaemon_silver RULE-12). 34,799 FST4W-coded spots carry the WSPR shape (sync_quality 0, ipass 1 to 3) and 1,035 WSPR-coded spots the FST4W shape (sync_quality 1 to 10,000, ipass 0), as served, the same counts with or without those ranges: about 0.14% whose code may name the wrong mode. FST4W and WSPR differ in sensitivity, so a wrong mode can bias SNR | code, sync_quality, ipass | 35,834 | silver keeps the coded mode and sets mode_ambiguous (wspr.wsprdaemon_silver RULE-2); nothing more |

### Freshness

- **Expected lag:** 8 days: a day is fetched once it is 8 days old (SOURCE-8)
- **Settle:** A day is fetched once, when it is 8 days old (wsprdaemon-download -settle-days 8), and then treated as final. Later differences on WsprDaemon's servers are found by -verify (report only, run by hand) and corrected by -refetch -consensus, which keeps the copy two of the three servers agree on (SOURCE-10). Silver treats a day as final once loaded.
- **Check:** the newest fetched_day is 8 or 9 days ago

### Reconciliation

- Against **the daily files:** wspr.wsprdaemon_ingest_log: each file's footer row count = rows loaded from it, none rejected
- Against **wspr.wsprdaemon_ingest_log:** row counts per file_path sum to the table's rows

### Published

Not published.

## `wspr.balloon_callsigns_v2`

**Layer:** silver · **Status:** active · **Changed in:** 1.1.0

Transmitters flagged as balloons or telemetry, so the signature build can leave them out. Two kinds: a callsign heard from 45 or more different grid squares in one day (it's moving), and type-2 telemetry callsigns that never appear as a station. 1,495 rows. Replaced by wspr.balloon_list (planned), built from bronze alone in frozen versions; retired only once that is built and its readers here have moved to it or been retired. The lists catch about 0.02% of the telemetry in wspr.bronze (wspr.bronze SOURCE-15); silver keeps them beside its callsign-prefix rule (wspr.silver RULE-8), which is the main filter.

### Derived from

- Tables: `wspr.bronze`, `wspr.callsign_grid`

**Reproducible:** yes, from wspr.bronze and wspr.callsign_grid

### Writer

ionis-core scripts/populate_balloon_callsigns.sh

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `populate_balloon_callsigns.sh` | IONIS-AI/ionis-core | wspr.bronze, wspr.callsign_grid | no |

### Consumers

| Consumer | Use |
|---|---|
| WSPR signature build | excludes these transmitters from wspr.signatures_v2_terrestrial |
| balloon callsign dataset | published as the v1.0 balloon callsign list |

### Storage

MergeTree, partitioned by `none`, ordered by `(callsign, flag_date)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `callsign` | String |  | the flagged transmitter | upper case, no blanks |  |  |
| `flag_reason` | LowCardinality(String) |  | why it's flagged | velocity_day (45 or more squares in a day) or type2_telemetry (never seen as a station) |  |  |
| `flag_date` | Date |  | the day it moved (velocity_day); 1970-01-01 for type2_telemetry, which applies on every day | a date |  |  |
| `daily_grids` | UInt16 |  | distinct 4-character squares that day | 45 or more for velocity_day; 0 for type2_telemetry |  |  |
| `total_spots` | UInt64 |  | spots behind the flag | positive |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | a published list of callsigns |  | published figures come only from gold tables, without station identifiers (the spec's privacy rule) | withdrawn from v2 (decided 2026-12-10). The rule is published instead, in the spec and docs: the callsign pattern, the velocity method, and the 1A structure check. Publish clean, teach the method. v1.0 stays as published Silver: no rule (no-silver-consequence): a publishing decision: silver reads the list and publishes nothing; wspr.balloon_list is never published either |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | moving transmitters (balloons) | callsign | 1,495 | this table is the curation: the flagged transmitters are excluded from the signatures |

### Freshness

- **Expected lag:** none; rebuilt before each signature build
- **Check:** the signature build refuses fewer than 100 rows

### Reconciliation


### Published

Not published from v2: the list is withdrawn and the method is published instead (OURS-1). The v1.0 balloon callsign list (SourceForge, 1,495 callsigns) stays as published.

## `wspr.balloon_list`

**Layer:** silver · **Status:** planned · **Changed in:** 6.0.0

Transmitters that are balloons or telemetry, for the silver builds to leave out beside their callsign-prefix rule. Two kinds: a callsign heard from 45 or more 4-character squares in one UTC day (it's moving), and a callsign never heard with a valid locator (type-2 telemetry). Built from bronze alone (wspr.bronze, and wspr.wsprdaemon_raw as location evidence; data_mgmt.gap_register, built first from bronze, only to check completeness), in numbered versions that are never changed once made; each silver build names the version it read. Replaces wspr.balloon_callsigns_v2, which read wspr.callsign_grid and so depended on what silver feeds. Not built yet.

### Planned (not built yet)

The fix package builds to this:

- the build order is wspr.bronze, then data_mgmt.gap_register, then this list, then wspr.silver and wspr.wsprdaemon_silver, then wspr.callsign_square: nothing here reads a spot silver table or anything built from one (M4)
- a version is frozen: never rebuilt in place, never changed; a new version gets the next list_version and every older one is kept, so any silver build can be repeated
- never published: the method is published instead, in this spec and the docs (wspr.balloon_callsigns_v2 OURS-1)
- the freeze's reconciliation is scripts/silver/wspr.balloon_list/reconcile.sql, RULE-2 and RULE-3 written apart from the builders, and its completeness record wspr.balloon_list_days (each version's bronze rows per day of wspr and wsprdaemon_spots through bronze_through); `build_production.sh balloon-check` reconciles a published version again

### Derived from

- Tables: `wspr.bronze`, `wspr.wsprdaemon_raw`, `wspr.wsprdaemon_ingest_log`, `data_mgmt.gap_register`

**Reproducible:** yes; a version is rebuilt from wspr.bronze and wspr.wsprdaemon_raw through its bronze_through day, and gives the same rows while they hold the same rows for those days

### Writer

one program, built to these rules, from bronze only (wspr.bronze, and wspr.wsprdaemon_raw as location evidence), its completeness checked against data_mgmt.gap_register; it runs after the register and before the silver builds

### Consumers

| Consumer | Use |
|---|---|
| wspr.silver | rejects the listed transmitters (its RULE-8), from the version the build names |
| wspr.wsprdaemon_silver | the same, by the same version (its RULE-6) |

### Storage

MergeTree, partitioned by `none`, ordered by `(list_version, callsign, flag_date)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `list_version` | UInt32 |  | the list's version, 1 and up; a silver build names one (RULE-1) | 1 and up |  |  |
| `bronze_through` | Date |  | the last UTC day of wspr.bronze this version read; every row of the version carries the same day | a day bronze held when the version was built |  |  |
| `callsign` | String |  | the transmitter, wspr.bronze callsign with null bytes stripped, exactly as silver compares it (RULE-2) | passes wspr.silver RULE-7: ^[A-Z0-9/]{3,12}$ |  |  |
| `flag_reason` | LowCardinality(String) |  | why it's listed (RULE-2, RULE-3) | velocity_day or type2_telemetry |  |  |
| `flag_date` | Date |  | the UTC day it moved (velocity_day); 1970-01-01 for type2_telemetry, which applies on every day through bronze_through (wspr.silver RULE-8) | a date |  |  |
| `daily_squares` | UInt16 |  | distinct 4-character squares it was heard from that day (velocity_day); 0 for type2_telemetry | 45 or more, or 0 |  |  |
| `total_spots` | UInt64 |  | its wspr.bronze spots behind the entry: that day's (velocity_day), every day's through bronze_through (type2_telemetry) | positive |  |  |

### Silver rules

| Id | Rule | Covers | Output | Test | Credit | Status |
|---|---|---|---|---|---|---|
| RULE-1 | **built from bronze only, in frozen versions, before silver.** A version reads wspr.bronze (and wspr.wsprdaemon_raw, for RULE-3's location evidence) through one UTC day, bronze_through; to check completeness before freezing it reads only wspr.wsprdaemon_ingest_log, the gap register's wspr and wsprdaemon_spots intervals (data_mgmt.gap_register RULE-2, RULE-3), built before it, and the kept WsprDaemon spots files, to check them against the register build's fingerprint (a file replaced since stops the freeze). Nothing else: never wspr.silver, wspr.wsprdaemon_silver, wspr.callsign_grid or wspr.callsign_square, so the order bronze, list, silver, callsign_square has no cycle (M4). A version once written is never changed; a new one takes the next list_version, and every earlier version stays. A silver build names the version it reads, and a new version reaches silver only through a full rebuild (wspr.silver RULE-1, wspr.wsprdaemon_silver RULE-1) | wspr.balloon_callsigns_v2 SOURCE-1 | order | check: from a database holding the bronze inputs only (data_mgmt.gap_register's inputs, which hold this list's), build data_mgmt.gap_register, then version 1, then wspr.wsprdaemon_silver, wspr.silver (whose singleton flag reads it) and wspr.callsign_square; drop every silver table, the register and the list and build again in the same order, with the same register cutoff, the same bronze_through and the same build time (so wspr.silver RULE-5's later-than-the-build test answers alike); the two builds agree by key and value. Building version 2 leaves version 1's rows unchanged by key and value, and with both kept a silver build naming version 2 accepts a callsign only version 1 lists (wspr.silver's cases) |  | settled |
| RULE-2 | **a transmitter heard from 45 or more squares in one day, with no home square, is a balloon that day.** Only a transmitter callsign that passes wspr.silver RULE-7 (null bytes stripped, case kept) can be listed. For each such callsign and UTC day through bronze_through, count the distinct 4-character squares of its locators valid by wspr.silver RULE-9's test, and the share of the day's located spots in its busiest square (top_share). A velocity_day entry, for that day only, needs 45 or more squares and top_share below 0.9: a square is about 200 km by 100 km, so 45 in a day means thousands of km, while a ground station with stray decodes keeps its home square (WA4DT on 2025-06-21: 45 squares, 98% in EM94). Measured on the copied list's 553 velocity days (2026-12-23): 434 below 0.3, 34 from 0.3 to 0.6, 21 from 0.6 to 0.9, 64 at 0.9 or more; AB0VZ, DF6AK, KC2TER and YO3FFF have days on both sides, so 0.9 removes the home-square shape and is not a clean boundary. total_spots counts the day's spots, located or not. A version screens days through its bronze_through only; a silver build names the version, and later spots are not yet balloon-screened (the callsign-prefix rule still applies) | wspr.balloon_callsigns_v2 SOURCE-1 | column | fixtures: a callsign heard from 45 squares on 2024-06-01, one spot each, is listed for 2024-06-01 with daily_squares 45, and not for 2024-06-02 when it was heard from one; a callsign heard from 44 is not listed; 45 locators that make 44 squares are not listed; 45 squares with 98% of the spots in one (WA4DT's shape) are not listed; 395 of 439 spots in one square (0.8998) is listed, 396 of 440 (exactly 0.9) is not | the velocity method: the IONIS balloon list v1.0 | settled |
| RULE-3 | **a transmitter never heard with a valid locator is telemetry.** A transmitter callsign that passes wspr.silver RULE-7 (as RULE-2) and, in wspr.bronze through bronze_through, never has a locator valid by wspr.silver RULE-9's test, as transmitter or as reporter (a reporter name, null bytes stripped, equal to it exactly), nor in wspr.wsprdaemon_raw as tx_sign (one pair of brackets stripped) with a valid tx_loc or as rx_sign with a valid rx_loc, is a type2_telemetry entry, flag_date 1970-01-01, daily_squares 0, total_spots all its spots. A type-2 WSPR message carries a compound callsign and no locator, and a station heard even once with a locator is a station. Silver applies an entry only to spots through the version's bronze_through (wspr.silver RULE-8). PSK Reporter isn't read: its bronze lost locators (pskr.bronze OURS-1); it joins when pskr.silver exists. This is the evidence wspr.balloon_callsigns_v2 took from wspr.callsign_grid, read from bronze directly | wspr.balloon_callsigns_v2 SOURCE-1 | column | fixtures: a callsign located only by a WsprDaemon spot is not listed; a callsign heard only with locator '' and 'FN4' is listed; a callsign heard once with 'FN42' and otherwise with '' is not; a callsign never heard as transmitter with a locator but heard as reporter with 'IO91' is not |  | settled |

### Freshness

- **Expected lag:** none; a version is made by hand before a full silver rebuild
- **Check:** a production silver build refuses a list_version that doesn't exist, and one with fewer than 100 rows; the known-answer cases build from their own synthetic lists, which the minimum doesn't apply to

### Reconciliation

- Against **wspr.bronze:** before a version is frozen, RULE-2 and RULE-3 recomputed from bronze through bronze_through give exactly the version's keys (callsign, flag_reason, flag_date), both ways, and the same daily_squares and total_spots; a version that differs is never frozen
- Against **the inputs' completeness:** bronze_through is a day both inputs have settled: at least 93 days back (wspr.bronze re-counts its last 93 days, its settle), and every UTC day from WsprDaemon's first through it has a logged spots file that reconciles by wspr.wsprdaemon_silver RULE-1's file test (a logged file of zero rows counts; a day with no logged file stops the freeze). Evidence loaded later changes no frozen version: it reaches silver through the next version and a full rebuild. And a production version is frozen only when no UTC day through bronze_through, old or newly covered, is partial in the gap register's wspr intervals (data_mgmt.gap_register RULE-2: a day wspr.bronze records as short, or one still settling) or in its wsprdaemon_spots intervals (RULE-3, which also checks the kept file itself). Each version's build record names the register build it read (its build_id and cutoff) and keeps that build's intervals through bronze_through, so the evidence for a frozen version outlives the register's rebuilds. Every such day also holds at least as many rows as when the previous version was built (each version's build record keeps bronze's rows per day); a day that doesn't stops the freeze. RULE-3 reads a missing locator as telemetry, so a short bronze would list real stations

### Published

Not published: the list holds callsigns. The method is published in this spec and the docs (wspr.balloon_callsigns_v2 OURS-1).

## `wspr.callsign_grid`

**Layer:** silver · **Status:** active · **Changed in:** 1.0.0

A Maidenhead locator for each callsign heard on WSPR or PSK Reporter, as transmitter or receiver: the one seen latest, not the most common (OURS-3). It places RBN skimmers and contest stations, whose own data carry no grid. About 3.68 million callsigns. Replaced by wspr.callsign_square (planned); retired only once that is built and every reader and writer named here has moved to it or been retired.

### Derived from

- Tables: `wspr.bronze`, `pskr.bronze`

**Reproducible:** no: the contest-log rows (OURS-1) can't be rebuilt, and where two locators share the latest last_seen either can survive (OURS-3)

### Writer

ionis-core scripts/populate_callsign_grid.sh, from wspr.bronze only

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `populate_callsign_grid.sh` | IONIS-AI/ionis-core | wspr.bronze, pskr.bronze | no |
| `contest-ingest --enrich` | IONIS-AI/ionis-apps | GRID-LOCATOR lines in contest logs | no |

### Consumers

| Consumer | Use |
|---|---|
| contest ingest | places contest stations by callsign |
| RBN and contest signature builds | places skimmers and stations by callsign |
| rbn.dxpedition_paths | the skimmer's square |
| validation.dxpedition_contest_paths | the contester's square |
| wspr.balloon_callsigns_v2 | finds type-2 telemetry callsigns (never seen as a station); wspr.balloon_list reads bronze for this instead |

### Storage

ReplacingMergeTree(last_seen), partitioned by `none`, ordered by `(callsign)`. one row per callsign survives a merge, the one with the latest last_seen. Read with FINAL.

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `callsign` | String |  | the station | upper case, no blanks |  |  |
| `grid` | FixedString(6) |  | the locator of the row the table kept: the one seen latest (OURS-3) | Maidenhead 4 or 6 |  |  |
| `grid_4` | FixedString(4) |  | its field and square | the first 4 characters of grid |  |  |
| `spot_count` | UInt32 |  | spots behind the kept row: one locator, from one of the builder's four inserts (WSPR or PSK Reporter, as transmitter or receiver), not the callsign's total nor all its spots in that locator (OURS-3) | positive; 0 on contest-log rows (OURS-1) |  |  |
| `last_seen` | Date |  | its latest spot | 2008-03 to today |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | a second writer replaces measured rows with contest-log rows | 23,680 | contest-ingest --enrich inserts a grid from a contest log's header with spot_count 0 and last_seen set to the day it ran (2026-02-08). The table keeps the row with the latest last_seen, so these replace the WSPR-measured grid for any callsign last heard on WSPR before that day. It also pads a 4-character grid with "MM", inventing a subsquare: 1,372 rows. | one writer; enrichment never overwrites a measured row. Contest-log grids go to their own table, as a separate source |
| OURS-2 | garbage from bronze reaches a curated table | 328 | invalid grids (326) and lower-case callsigns (2) | build from silver |
| OURS-3 | the latest locator, not the most common |  | The builder inserts one row per (callsign, locator) and the table, a ReplacingMergeTree(last_seen) read after OPTIMIZE FINAL, keeps the one with the latest last_seen; a tie keeps either. A station that operated portable last month has that square for every day, however few spots it has there. spot_count is the kept row's count from one of four separate inserts (WSPR transmitters, WSPR receivers, PSK Reporter senders and receivers): 100 spots sent from a square and one received there later leave 1. The spec and the table's comment said "most common" until 6.0.0 | the most common square, a tie broken by the latest and then the alphabet, with total_spots, square_count and top_share beside it (wspr.callsign_square RULE-2, RULE-3) |
| OURS-4 | an undeclared PSK Reporter input |  | The builder also inserts pskr.bronze's senders and receivers (its steps 3 and 4) whenever pskr.bronze holds rows, so its rows compete with WSPR's for the latest last_seen. This spec named wspr.bronze as the only input until 6.0.0 | WSPR silver only, until pskr.silver exists and is added as its own source (wspr.callsign_square RULE-4) |

### Freshness

- **Expected lag:** none; rebuilt by hand
- **Check:** none yet

### Reconciliation


### Published

Not published.

## `wspr.callsign_square`

**Layer:** silver · **Status:** planned · **Changed in:** 6.0.0

Each callsign's most common 4-character square on WSPR, as transmitter or receiver, with how much of its WSPR spots that square holds. It places RBN skimmers and contest stations, whose own data carry no square, so a station that moves gets the square it used most, wherever it was that day: square_count and top_share tell a reader how far to trust it. Built from wspr.silver after silver; never read by silver or the balloon list. Replaces wspr.callsign_grid. Not built yet.

### Planned (not built yet)

The fix package builds to this:

- the build order is wspr.bronze, wspr.balloon_list, wspr.silver, then this table: wspr.balloon_list and the silver builds never read it (M4)
- measured WSPR positions only: no contest-log, PSK Reporter or other source writes here (wspr.callsign_grid OURS-1, OURS-4); PSK Reporter is added from pskr.silver once that is built, as its own source
- the square only, never a 6-character locator (ADR 0006): station identity reads the full locator from bronze

### Derived from

- Tables: `wspr.silver`, `the silver build's record (the balloon list version and its bronze_through)`

**Reproducible:** yes; rebuilt in full from wspr.silver and its build record after every silver build

### Writer

one program, built to these rules, from wspr.silver only; the only writer

### Consumers

| Consumer | Use |
|---|---|
| RBN and contest signature builds | places skimmers and stations by callsign, with square_count and top_share to judge it, once each moves from wspr.callsign_grid; a silver table that reads this one names it in its own derived_from and is built after it |
| contest.silver | a station's square where the log's exchange gives none (its RULE-7) |
| rbn.silver | the skimmer's and the spotted station's squares, with top_share (its RULE-7); rbn.dxpedition_paths takes them from there |

### Storage

MergeTree, partitioned by `none`, ordered by `(callsign)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `callsign` | String |  | the station: wspr.silver's tx_call or rx_call | upper case, no blanks; one row per callsign |  |  |
| `grid_4` | FixedString(4) |  | its most common square (RULE-2) | Maidenhead square, AA00 to RR99 |  |  |
| `spot_count` | UInt64 |  | its observations in grid_4: transmissions sent from there and receptions reported there (RULE-2) | positive |  |  |
| `last_seen` | Date |  | its latest spot in grid_4 (RULE-2) | 2008-03 to the silver build's last day |  |  |
| `total_spots` | UInt64 |  | its observations in every square, counted as RULE-2 counts them (RULE-3) | spot_count or more |  |  |
| `square_count` | UInt32 |  | distinct squares it was heard from (RULE-3) | 1 and up |  |  |
| `top_share` | Float32 |  | spot_count / total_spots: how much of its WSPR life grid_4 holds (RULE-3) | above 0 to 1 |  |  |

### Silver rules

| Id | Rule | Covers | Output | Test | Credit | Status |
|---|---|---|---|---|---|---|
| RULE-1 | **built from silver, after silver, and read by nothing silver depends on.** Built from wspr.silver once a silver build is complete, in full each time, so bronze's garbage (invalid locators, callsigns that aren't callsigns) never reaches it: silver has rejected it. wspr.silver, wspr.wsprdaemon_silver and wspr.balloon_list never read this table (wspr.balloon_list RULE-1), so a build from a database with no silver at all gives the same table as one over an old silver | wspr.callsign_grid OURS-2 | order | check: the clean build of wspr.balloon_list RULE-1 gives the same rows by key and value both times; a build over a database still holding an older silver and callsign_square gives them too |  | settled |
| RULE-2 | **the most common square, ties broken without chance.** A callsign is observed two ways in wspr.silver. As a transmitter: each transmission once, that is each distinct (tx_call, timestamp, band, mode), silver's transmission identity, however many receivers reported it, so re-uploads, alias decodes and reports by placeholder or multi-field receivers add nothing; a transmission whose reports give more than one tx_grid counts for none; not counted where tx_call is a name on wspr.silver RULE-15's placeholder list (N0CALL and the like pass RULE-7), nor after the balloon list version's bronze_through, whose days aren't yet balloon-screened (wspr.balloon_list RULE-2). As a receiver: each wspr.silver row in the reporting view (in_reporting_view, RULE-18: one row per transmission and receiver), not counted where placeholder_receiver or receiver_multi_field is set (the name isn't one station); a row with rx_grid_from_tx counts, since its square is the receiver's own in every proven case (wspr.silver RULE-12). grid_4 is the callsign's square with the most observations; a tie goes to the square seen on the latest UTC day (last_seen, a date, not the time of day), then to the first in alphabetical order. spot_count and last_seen are that square's. The table never keeps whichever square was seen last for its own sake (wspr.callsign_grid OURS-3) | wspr.callsign_grid OURS-3 | column | fixtures: 10 spots in FN42 and 3 in FN31 seen later give FN42 with spot_count 10; 5 and 5, FN42 seen later, give FN42; 5 and 5 last seen the same day, FN42 later in it, give FN31; a re-upload or an alias decode adds nothing, so 5 reports of one transmission in FN31 don't outweigh 3 transmissions in FN42, as a receiver or a transmitter; a transmission after the list's bronze_through adds nothing; a placeholder or multi-field receiver's square adds nothing for it; a receiver square flagged rx_grid_from_tx counts |  | settled |
| RULE-3 | **how far to trust the square.** total_spots counts the callsign's observations in every square, square_count its distinct squares, and top_share is spot_count / total_spots. A station that moved (a portable operation, a new home) still gets its most common square, which can be wrong for a given day: a reader that places a station by this table weighs it by top_share and square_count, and no reader treats it as where the station was on a day. No time window is applied | wspr.callsign_grid OURS-3 | column | fixtures: 10 spots in FN42 and 3 in FN31 give total_spots 13, square_count 2, top_share 0.769 (to 0.001); one square gives square_count 1, top_share 1 |  | settled |
| RULE-4 | **one writer, WSPR positions only.** This program is the table's only writer, and wspr.silver its only input: no contest-log grid, no padded or invented subsquare (a 4-character square is all it holds), no PSK Reporter row until pskr.silver exists and is added as a source by a change to this spec. A reader that wants a contest log's own grid reads it from that log (contest.silver) | wspr.callsign_grid OURS-1, wspr.callsign_grid OURS-4 | keep | check: every row's grid_4 and counts are reproduced from wspr.silver and its build record's bronze_through alone |  | settled |

### Freshness

- **Expected lag:** rebuilt after each silver build
- **Check:** its build names the silver build it read, and the table is refused if that is not the latest

### Reconciliation

- Against **wspr.silver:** the sum of total_spots equals RULE-2's two counts recomputed from wspr.silver: distinct eligible transmissions, plus eligible receiver sides of rows in the reporting view

### Published

Not published: it holds callsigns.

## `wspr.opportunity`

**Layer:** silver · **Status:** planned · **Changed in:** 6.0.0

The trials: one row per WsprDaemon receiver-segment and transmission in a 2-minute cycle where both were active, with the state decoded, not decoded or unknown. A stated, deterministic view over tested silver inputs (the noise table, wspr.transmission_evidence, the WsprDaemon spots and their rejects, the gap register), never a stored table: about 29 million candidate trials a day would be mostly transmitters a run never qualifies, so the extract (E2) materialises it only for the transmitters M2 qualifies (DC5). The query is scripts/silver/wspr.opportunity/opportunity.sql, for a day range inside a split and a register build.

### Planned (not built yet)

The fix package builds to this:

- the receiver is the device (rx_sign, rx_id), never the reporting view: two receivers of one site are two trials
- trials = decoded + not decoded + unknown, per receiver-segment and cycle; a gap holds none

### Derived from

- Tables: `wspr.wsprdaemon_noise_silver`, `wspr.transmission_evidence`, `wspr.wsprdaemon_silver`, `data_mgmt.gap_register`, `wspr.silver`, `station.device`

**Reproducible:** yes; a view, the same rows from the same inputs and register build

### Writer

none: a view, materialised by the extract (E2) for the transmitters and receivers a run selects

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `scripts/silver/wspr.opportunity/opportunity.sql, a query of its day range, the split holding it and its register build (day_from, day_to, split_from, split_to, build_id) that E2 runs, with its inputs' databases (wd_db, ev_db, silver_db, link_db, station_db, dm_db)` | IONIS-AI/ionis-core | the inputs' databases as parameters | no |

### Consumers

| Consumer | Use |
|---|---|
| IONIS model training (V28) | Tier A trials (E2): the state, with noise and the receiver-health inputs joined by receiver, band, segment and the noise rows overlapping the window, as RULE-1 matches them |

### Storage

View (E2 materialises it per extract), partitioned by `none`, ordered by `(cycle, rx_sign, rx_id, band, segment, tx_call, mode)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `cycle` | DateTime | UTC | the 2-minute cycle | an even minute |  |  |
| `rx_sign` | String |  | the WsprDaemon site, as wspr.wsprdaemon_noise_silver | present |  |  |
| `rx_id` | String |  | the receiver at the site, as wspr.wsprdaemon_noise_silver | present |  |  |
| `rx_device` | Nullable(UInt32) |  | the receiver's station.device device_id, by rx_sign, rx_id and its square (RULE-5) | a code | the device is not in the registry, or the noise rows give no one square |  |
| `rx_grid` | Nullable(String) |  | the receiver's 4-character square in the trial's noise rows (RULE-5), the receiving end of the path's geometry (docs/spec/GEOMETRY.md) | a Maidenhead square | the noise rows give no one square |  |
| `band` | Int32 |  | IONIS band code | an amateur-band code, 100 and up |  |  |
| `segment` | Enum: main, eu |  | the receive segment, as wspr.wsprdaemon_noise_silver | main or eu |  |  |
| `tx_call` | String |  | the transmitter, as wspr.transmission_evidence | present |  |  |
| `tx_code` | Nullable(UInt32) |  | the transmitter's station.site site_id, from the transmission's WSPRnet decodes by other receivers (RULE-6) | a code | no such decode with a code, or decodes with two codes |  |
| `tx_grid` | Nullable(String) |  | the transmitter's 4-character square, from the transmission's decodes by other receivers (RULE-6), the transmitting end of the path's geometry | a Maidenhead square | no such decode gives one, or they give two |  |
| `tx_power_dbm` | Nullable(Int8) | dBm | the transmitter's reported power, from the transmission's decodes by other receivers (RULE-6) | as the silver tables' power_dbm | no such decode gives one, or they give two |  |
| `mode` | Enum: WSPR-2, FST4W-120 |  | the transmission's mode: trials are 2-minute modes only, one transmission per cycle (RULE-1) | one of the two |  |  |
| `state` | Enum: decoded, not_decoded, unknown |  | whether this receiver decoded the transmission (RULE-2) | one of the three |  |  |
| `unknown_reason` | LowCardinality(String) |  | why the state is unknown (RULE-2) | 'feed partial', 'rejected spot' or 'ambiguous mode' | the state is not unknown |  |
| `snr` | Nullable(Int8) | dB in 2500 Hz | the receiver's SNR for the decode (RULE-2) | -50 to +50 | not decoded, or unknown |  |
| `evidence_receivers` | UInt16 |  | callsigns other than the target's that decoded the transmission, each once (RULE-1's names, upper-cased and cut) | 1 and up |  |  |
| `crowding` | UInt16 |  | accepted decodes of the device (the receiver at its square) in the band, segment and cycle, less its own of the trial's transmitter (DC2's p_crowd input, RULE-4) | 0 and up |  |  |
| `rx_generation` | LowCardinality(String) |  | the device's decoder generation in the cycle's UTC hour, for the trial mode's decoder side, from its decodes other than the trial's (RULE-5) | wd-M.m/wspr or wd-M.m/fst4w, as wspr.wsprdaemon_silver decoder_generation, or unknown |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | the trials could read past the split |  | the query read every row of its days and the off-grid noise row before them, with no split to stop it, so a trial could depend on the hold-out or the sealed set (D15 audit, 2026-12-27) | RULE-7: split_from and split_to, no row outside read |
| OURS-2 | crowding and the generation could carry the outcome |  | crowding counted the target's own decode of the transmission and the generation could be set by it alone, so both covariates differed between a decoded and a missed trial; neither was per device (the receiver at its square) (D15 audit) | RULE-4 and RULE-5: the target's own decodes of the transmitter left out, per device |
| OURS-3 | the transmitter's code on part of its key, and no square or power for a miss |  | tx_code was read by tx_call, time and band only, from every WSPRnet decode, the target's included; no trial carried the transmitter's square or power, so an unheard path had no geometry (D15 audit) | RULE-6: tx_code, tx_grid and tx_power_dbm from other receivers on the whole key; rx_grid (RULE-5) |

### Silver rules

| Id | Rule | Covers | Output | Test | Credit | Status |
|---|---|---|---|---|---|---|
| RULE-1 | **a trial needs both sides active in the same cycle.** A trial is a receiver-segment (rx_sign, rx_id, band, segment) and a transmission of wspr.transmission_evidence (tx_call, band, segment, WSPR-2 or FST4W-120 starting on an even minute, cycle) when: a noise row of the receiver-segment overlaps the transmission window (wspr.wsprdaemon_noise_silver RULE-7; several give one trial); the transmission was decoded by a receiver other than the target; and the register build the view names covers the cycle with both WsprDaemon feeds observed or partial (no interval or a gap: no trial). Other means another callsign: each name upper-cased and cut at its first '/', '-' or '_', so a site's WSPRnet name is never its own evidence; the target's own decode never shows a transmission was on the air. A receiver-segment with no noise row there is idle: no trial, its outcome unknown, never not decoded. Longer modes make no trial here. This is evidence, not qualification (RULE-4) | wspr.wsprdaemon_noise SOURCE-7, wspr.wsprdaemon_raw SOURCE-15 | keep | fixtures: a listening receiver and a transmission decoded elsewhere make a trial; a noise row at 12:03 makes the 12:04 trial; no overlapping noise row, no trial; decoded only by the target, or by its WSPRnet name, no trial; a cycle in a WsprDaemon gap, or past the spots feed's end, no trial; an FST4W-300 transmission, or code 1 at :15, no trial | both sides active in the same cycle, an idle receiver unknown: David Lengacher KR4QIB | settled |
| RULE-2 | **decoded, not decoded or unknown, and why.** The state is read in this order. Unknown, 'ambiguous mode', where another receiver's decode of the transmission is ambiguous (wspr.transmission_evidence's ambiguous_receivers, the target left out, so it never depends on the target's reception), decoded or not. Decoded, where the receiver has an accepted wspr.wsprdaemon_silver spot of the transmission (tx_call, time, band, segment, the same mode) with mode_ambiguous false; snr is that spot's, the lowest by frequency_hz, tx_sign then wd_band where it has two. Otherwise unknown, the first reason that holds: 'feed partial' where the gap register marks either WsprDaemon feed partial in the cycle; 'rejected spot' where a wspr.wsprdaemon_silver reject of this receiver can belong to the trial; 'ambiguous mode' where an accepted ambiguous spot of this receiver can (a pre-2023 code 1, or a decoder mismatch, SOURCE-21), as wspr.wsprdaemon_silver's ambiguity contract says. Otherwise not decoded. Unknown is never scored as not decoded. A spot is the receiver's by its names (rx_sign, rx_id), whatever its square: measured 2026-12-28, no trial on the five check days (2022-07-13, 2023-01-15, 2023-01-16, 2024-12-02, 2025-06-01) matches a decode at another square than its noise rows', and 32 of 231,354 receiver-days in wspr.wsprdaemon_silver hold spots at two squares | wspr.wsprdaemon_raw SOURCE-21 | column | fixtures: an accepted spot gives decoded with its snr; a spot under the receiver's names at another square still gives decoded; none gives not decoded; a partial spots feed gives unknown 'feed partial'; a rejected spot of the receiver gives unknown 'rejected spot'; an accepted spot beside a rejected one gives decoded; a transmission another receiver decoded as code 1 in 2022 gives unknown 'ambiguous mode', decoded by the target or not; an accepted decoder-mismatch spot gives unknown 'ambiguous mode', never decoded |  | settled |
| RULE-3 | **WSPRnet's minutes 0-9 depletion is not applied.** WSPRnet's minutes 0-9 depletion (wspr.bronze SOURCE-1, D8) is WSPRnet's, and WsprDaemon holds its own minute 0-9 decodes, so a trial's state never reads it. A WSPRnet decode missing in those minutes can only take away another receiver's evidence, so a trial can be lost, never turned into not decoded. The gap register's 'minutes 0-9' substream is for readers of wspr.silver | wspr.bronze SOURCE-1 | keep | fixture: a trial at minute 4 in 2024-03, decoded elsewhere and not by the target, is not decoded |  | settled |
| RULE-4 | **evidence, not qualification; crowding counted.** On-air evidence is one other receiver's decode, which can be false (SOURCE-16) and fails exactly when a band is closed everywhere; it puts a trial in the denominator and qualifies nothing. Transmitter qualification (DC5's witnesses and schedules) and receiver health (DC4) are fitted by the run inside its folds (M2), from evidence_receivers, the receivers in wspr.transmission_evidence and the noise table's inputs; this view applies neither. crowding is the count of the device's (the receiver at the trial's square, as rx_device) accepted decodes in the band, segment and cycle, less its own decodes of the trial's transmitter in the cycle, so a decoded trial and a missed one count the same others: a covariate never carries the outcome | wspr.bronze SOURCE-16, wspr.opportunity OURS-2 | keep | fixture: a trial evidenced by one other receiver is kept with evidence_receivers 1; three decodes in the cycle give crowding 3 on a missed trial and 2 on the decoded one, its own left out; a decode of the receiver at another square is not counted |  | settled |
| RULE-5 | **the receiver's device and square and its decoder generation.** rx_device is the station.device device_id of (rx_sign, rx_id) at the site whose square is the receiver's in the trial's noise rows, from the latest registry version (a receiver that moved squares is two devices); NULL where the noise rows give no one square or no device matches. rx_grid is that square, NULL where there is none. rx_generation is the decoder_generation of the device's (rx_sign, rx_id at that square, its rx_grid) accepted wspr.wsprdaemon_silver spots in the cycle's UTC hour whose side is the trial mode's (WSPR-2: wspr, FST4W-120: fst4w), 'unknown' spots left out, and its own decodes of the trial's transmitter in the cycle, on any band, left out, so whether the target decoded cannot set its generation; 'unknown' where none remains or two do (the receiver changed version in the hour), or the noise rows give no one square. Identity and generation are read beside a trial; none of them makes or removes one | wspr.wsprdaemon_raw SOURCE-6, wspr.wsprdaemon_raw SOURCE-20, wspr.opportunity OURS-2 | column | fixtures: a registered device gives its device_id, an unregistered one NULL; noise rows at two squares give no rx_grid; another WSPR-2 spot in the hour of wd-3.3/wspr gives wd-3.3/wspr on a decoded and a missed trial alike, none gives unknown; the target's own decode of the transmission gives none, at another version makes no second, and on another band in the cycle gives none; a spot of the receiver at another square gives none; noise rows at two squares give no generation and crowding 0 |  | settled |
| RULE-6 | **the transmitter's code, square and power, from other receivers on the whole transmission key.** Each is the one value the transmission's decodes by receivers other than the target give, on the whole key (tx_call, time, band, segment, mode), by the receivers wspr.transmission_evidence counts (its RULE-1 and -2, so no placeholder or multi-field name): wspr.silver's reporting-view decodes, keyed as that table keys them (a decode wspr.wsprdaemon_link selects takes its WsprDaemon row's key, another its segment from the frequency, an MHz 80 m or 60 m one none) and, for the square and power, wspr.wsprdaemon_silver's (a hashed transmitter's left out, its square and power not its own). tx_code is station.site's site_id (D17), which only WSPRnet decodes carry. A receiver is the target when its name, upper-cased and cut at the first '/', '-' or '_', is the target's (RULE-1's names), so the target's own decode, on either side, never sets a value, and a missed trial resolves them as a decoded one would. NULL where no other decode gives one, or they give two: an unresolved conflict is NULL in every outcome. A trial's geometry is that of (tx_grid, rx_grid), from wspr.path_geometry where a spot table holds the pair and otherwise computed with the ionis_geo_ functions (docs/spec/GEOMETRY.md), as an unheard pair | wspr.bronze SOURCE-19, wspr.opportunity OURS-3 | column | fixtures: another receiver's decodes give the grid and power; WSPRnet decodes coded 42 give 42, coded 42 and 43 NULL; the target's own WSPRnet decode is left out of tx_code; a decoded trial's own grid is left out, so it resolves as its miss does; a decode in another mode or segment is not the transmission's; a linked code 1 WSPRnet decode is its FST4W-120 transmission's; a WsprDaemon placeholder gives nothing; two grids give none; the missed trial's pair IO91 to DN13 is a geometry known answer (docs/spec/tests/geometry.cases.yaml) |  | settled |
| RULE-7 | **nothing read outside the split.** The query runs for days inside a split (split_from to split_to, UTC days, given by the run's protocol: docs/spec/VALIDATION.md) and reads no row outside it, so a trial and its columns are the same whatever lies past the split's ends. A noise row before the split overlapping its first cycle is not read, and makes no trial there. day_from to day_to outside the split stops the query before any row is read | wspr.opportunity OURS-1 | keep | fixtures: every case run again with the rows outside its split removed gives the same rows; a noise row before the split makes no trial at its first cycle; June's rows change no trial of a May split. check (scripts/silver-checks/split_guard_check.sh): days before the split, past it or in reverse are refused with no input rows, days inside run |  | settled |

### Freshness

- **Expected lag:** a view: as current as its inputs and the register build it names
- **Check:** none: E2 records the register build and the silver builds it read

### Reconciliation

- Against **wspr.wsprdaemon_noise_silver:** every trial's receiver-segment has a noise row overlapping its window; per receiver-segment and cycle, trials = decoded + not_decoded + unknown
- Against **wspr.wsprdaemon_silver:** every accepted WsprDaemon spot with mode_ambiguous false, of a 2-minute mode starting on an even minute, whose transmission another receiver decoded, in a cycle with an overlapping noise row and both feeds covered and not a gap, is exactly one trial: decoded, unless another receiver's decode of the transmission is ambiguous, when RULE-2 makes it unknown

### Published

Not published.

## `wspr.path_geometry`

**Layer:** silver · **Status:** planned · **Changed in:** 6.0.0

The geometry of every path between two 4-character squares that a silver spot table holds: one row per (tx_grid, rx_grid) pair, the square centres, the short-path distance and bearing, the vertex and the midpoint. It depends on the two squares alone, so it is kept here once and the spot tables (wspr.silver, wspr.wsprdaemon_silver) keep only the squares and join on them. Values that depend on the time as well (the Sun's elevation at the ends and the midpoint, the midpoint's solar hour and light, high_latitude) are computed by the extract (E2) with the same functions. About 5.5 million pairs (5,481,543 in wspr.silver and wspr.wsprdaemon_silver, measured 2026-12-24).

### Planned (not built yet)

The fix package builds to this:

- one row per pair; a run adds the pairs it doesn't hold and never changes a row

### Derived from

- Tables: `wspr.silver`, `wspr.wsprdaemon_silver`

**Reproducible:** yes; a function of the two squares (docs/spec/GEOMETRY.md), whatever source names the pair

### Writer

scripts/silver/wspr.path_geometry/build.sql, after the spot tables (scripts/silver/build_production.sh)

### Consumers

| Consumer | Use |
|---|---|
| IONIS model training (V28) | the path features of every spot of the extract (E2), by its two squares |
| pskr.silver, rbn.silver, contest.silver | their pairs are added here when they are built, so a path has one geometry whichever source reports it |

### Storage

MergeTree, partitioned by ``, ordered by `(tx_grid, rx_grid)`. DDL: scripts/silver/wspr.path_geometry/ddl.sql

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `tx_grid` | FixedString(4) |  | the transmitter's square, as the spot tables hold it | a valid 4-character square |  |  |
| `rx_grid` | FixedString(4) |  | the receiver's square, as the spot tables hold it | a valid 4-character square |  |  |
| `tx_lat` | Float32 | degrees | centre of tx_grid (RULE-2) | -89.5 to 89.5 |  |  |
| `tx_lon` | Float32 | degrees | centre of tx_grid (RULE-2) | -179 to 179 |  |  |
| `rx_lat` | Float32 | degrees | centre of rx_grid (RULE-2) | -89.5 to 89.5 |  |  |
| `rx_lon` | Float32 | degrees | centre of rx_grid (RULE-2) | -179 to 179 |  |  |
| `distance_km` | UInt32 | km | short-path great-circle distance between the square centres (RULE-2) | 0 to 20038 |  |  |
| `azimuth` | Nullable(UInt16) | degrees | short-path bearing, transmitter to receiver (RULE-2) | 0 to 359 | not defined for this path: antipodal centres or the same square (RULE-2) |  |
| `vertex_lat` | Nullable(Float32) | degrees | the highest latitude the great circle reaches between the two ends (RULE-2) | -90 to 90 | antipodal centres (RULE-2) |  |
| `mid_lat` | Nullable(Float32) | degrees | path midpoint latitude (RULE-2) | -90 to 90 | antipodal centres (RULE-2) |  |
| `mid_lon` | Nullable(Float32) | degrees | path midpoint longitude (RULE-2) | -180 to 180 | antipodal centres, or a midpoint at a pole (RULE-2) |  |

### Silver rules

| Id | Rule | Covers | Output | Test | Credit | Status |
|---|---|---|---|---|---|---|
| RULE-1 | **one row per pair of squares any spot table holds, added and never changed.** Every (tx_grid, rx_grid) pair of wspr.silver and wspr.wsprdaemon_silver has exactly one row, whichever table or how many spots name it. The pair is ordered: tx to rx, so FN42 to IO91 and IO91 to FN42 are two rows. A build adds the pairs the table doesn't hold and leaves every row it holds as it is, since a pair's geometry never changes | wspr.bronze SOURCE-8, wspr.wsprdaemon_raw SOURCE-1 | keep | fixtures: a pair named by both tables has one row; a pair already held keeps its row; the reverse pair is a second row |  | settled |
| RULE-2 | **the geometry between the two square centres, by docs/spec/GEOMETRY.md.** From the two square centres by docs/spec/GEOMETRY.md, which gives each value's formula, unit and known answers: the ionis_geo_ functions (src/56-geometry_functions.sql). Served distances, bearings and coordinates are never carried (wspr.bronze SOURCE-8..10, wspr.wsprdaemon_raw SOURCE-1, SOURCE-16). Antipodal centres (FN42 and OE47) give distance_km 20,015 and NULL for azimuth, vertex_lat and the midpoint. The same square gives distance_km 0, azimuth NULL and the square's centre as midpoint. A midpoint at a pole (FN42 and ON42) has mid_lat 90 and mid_lon NULL. Different squares never give distance 0, near a pole included; a bearing that rounds to 360 is 0 | wspr.bronze SOURCE-8, wspr.bronze SOURCE-9, wspr.bronze SOURCE-10, wspr.wsprdaemon_raw SOURCE-1, wspr.wsprdaemon_raw SOURCE-16 | column | fixtures: FN31 to ER09 azimuth 0; AR09 to AR19 not distance 0; FN42 to OE47 20,015 and the NULLs; DN13 to PM95 8,353 km, midpoint 53.17, -173.22; QF56 to DM04 across the date line; the same square; FN42 to ON42 the pole; every value reproduces docs/spec/tests/geometry.cases.yaml | distance between square centres, not points: David Owen G3LRC | settled |

### Freshness

- **Expected lag:** built after the spot tables, in the same run
- **Check:** every pair of wspr.silver and wspr.wsprdaemon_silver has its row

### Reconciliation

- Against **wspr.silver, wspr.wsprdaemon_silver:** the table's pairs equal the distinct (tx_grid, rx_grid) pairs of the two tables, each once

### Published

Not published itself.

## `wspr.receiver_health`

**Layer:** silver · **Status:** planned · **Changed in:** 6.0.0

The DC4 receiver-health inputs: one row per WsprDaemon receiver-segment (rx_sign, rx_id, band, segment) and 2-minute cycle that a noise row overlaps, with both noise measures, the ADC overload count, the receiver's decodes on any band within a day either side, and the clock offset of its decodes in the hour before. Raw inputs only: DC4's limits, the noise floor, the censoring near it and the flat-floor detector are fitted by the run inside its folds (M2), never here, and noise is never added to an SNR. A stated, deterministic query over tested silver inputs, never a stored table: E2 runs scripts/silver/wspr.receiver_health/receiver_health.sql for a day range inside a split and joins it to the trials by receiver, band, segment and cycle.

### Planned (not built yet)

The fix package builds to this:

- the receiver is the device (rx_sign, rx_id), as in wspr.opportunity
- no censoring flag, floor or threshold: G3ZIL's noise rules are relative noise per receiver and band, censoring near the floor fitted in the folds (M2), never SNR plus noise
- no flat-floor column: the detector (a sudden step to a steady, very quiet floor) is fitted over the rms_level and c2_level series by M2

### Derived from

- Tables: `wspr.wsprdaemon_noise_silver`, `wspr.wsprdaemon_silver`

**Reproducible:** yes; a query, the same rows from the same inputs

### Writer

none: a query, materialised by the extract (E2) for the receivers a run selects

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `scripts/silver/wspr.receiver_health/receiver_health.sql, a query of its day range and the split holding it (day_from, day_to, split_from, split_to) that E2 runs` | IONIS-AI/ionis-core | the inputs' database as a parameter | no |

### Consumers

| Consumer | Use |
|---|---|
| IONIS model training (V28) | Tier A receiver health (DC4, E2): overload, cross-band decodes, clock offset, the flat-floor series and the two noise measures, joined to wspr.opportunity's trials; the limits fitted in M2 |

### Storage

View (E2 materialises it per extract), partitioned by `none`, ordered by `(cycle, rx_sign, rx_id, band, segment)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `cycle` | DateTime | UTC | the 2-minute cycle | an even minute |  |  |
| `rx_sign` | String |  | the WsprDaemon site, as wspr.wsprdaemon_noise_silver | present |  |  |
| `rx_id` | String |  | the receiver at the site, as wspr.wsprdaemon_noise_silver | present |  |  |
| `band` | Int32 |  | IONIS band code | an amateur-band code, 100 and up |  |  |
| `segment` | Enum: main, eu |  | the receive segment, as wspr.wsprdaemon_noise_silver | main or eu |  |  |
| `square` | String |  | the receiver's 4-character square in the overlapping noise rows (RULE-1) | a Maidenhead square | the rows give no one square: the decode columns are NULL |  |
| `noise_rows` | UInt8 |  | the noise rows overlapping the cycle (RULE-1) | 1 to 3 (an even-minute row and the off-grid rows either side) |  |  |
| `rms_level` | Nullable(Float64) | dB | the receiver's RMS noise level, the mean of the overlapping rows' (RULE-1) | as wspr.wsprdaemon_noise_silver | no overlapping row measured it |  |
| `c2_level` | Nullable(Float64) | dB | the receiver's C2 (FFT) noise level, the mean of the overlapping rows' (RULE-1) | as wspr.wsprdaemon_noise_silver | no overlapping row measured it |  |
| `ov` | Nullable(UInt32) |  | the ADC overload count, the largest of the overlapping rows' (RULE-1) | 0 and up | not reported, or unknown (wspr.wsprdaemon_noise_silver RULE-6) |  |
| `decodes_24h` | Nullable(UInt32) |  | the device's accepted spots on any band and segment from 24 h before the cycle to 24 h after (RULE-2) | 0 and up | no square, so no device, or the window reaches outside the split (RULE-3): explicit missing |  |
| `dt_recent_n` | Nullable(UInt32) |  | the device's accepted spots on any band in the hour before the cycle (RULE-2) | 0 and up | no square, so no device, or the hour starts before the split (RULE-3): explicit missing |  |
| `dt_recent_median` | Nullable(Float64) | s | the median dt of those spots (RULE-2) | as wspr.wsprdaemon_silver dt | no spot in the hour before, or no square, or the hour starts before the split |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | a day's window could cross a split |  | decodes_24h read every spot a day either side and dt_recent the hour before, with no split to stop them, so a cycle near a boundary depended on the next split: a training cycle on May 31 on June's spots (D15 audit, 2026-12-27) | RULE-3: split_from and split_to; a window reaching outside is NULL |

### Silver rules

| Id | Rule | Covers | Output | Test | Credit | Status |
|---|---|---|---|---|---|---|
| RULE-1 | **one row per receiver-segment and cycle a noise row overlaps.** A noise row's two-minute interval overlaps the cycles it touches: an even-minute row its own, an off-grid row (SOURCE-5, wspr.wsprdaemon_noise_silver RULE-7) the cycle before and the cycle after, as wspr.opportunity RULE-1 matches it. Each receiver-segment and cycle with an overlapping row is one row, with the receiver's square where the rows give one. rms_level and c2_level are the mean of the overlapping rows' non-NULL values; ov is the largest non-NULL count, NULL where every row's is (not reported, or too large for two minutes, SOURCE-9). A level is never added to an SNR | wspr.wsprdaemon_noise SOURCE-5, wspr.wsprdaemon_noise SOURCE-9 | keep | fixtures: an even-minute row is one row; an off-grid row at 12:03 makes rows at 12:02 and 12:04; rows at 12:02 and 12:03 average in 12:02, with noise_rows 2; three rows at 12:01, 12:02 and 12:03 make 12:02 with noise_rows 3; a missing level is the other row's; a missing ov is NULL, beside a reported one the reported one, and of two the larger; no noise row, no row | noise relative per receiver and band, censored near the floor in the folds, never SNR plus noise: Gwyn Griffiths G3ZIL | settled |
| RULE-2 | **the receiver's valid decodes, a day either side and the hour before.** A decode is an accepted wspr.wsprdaemon_silver spot of the device, any band, segment or mode: the receiver (rx_sign, rx_id) at the cycle's square, its rx_grid, since a receiver that moved squares is two devices (station.device RULE-1, as wspr.opportunity RULE-5 resolves it); where the noise rows give no one square the decode columns are NULL, an explicit missing. Each decode is valid, since silver rejects a time offset beyond ±10 s or drift beyond ±4 Hz a minute (SOURCE-13). decodes_24h counts those with time in [cycle - 24 h, cycle + 24 h): DC4 asks for one on any band within ±24 h, so a band closed for days doesn't make a dead receiver. dt_recent_n counts those in [cycle - 1 h, cycle), and dt_recent_median is the exact median of their dt, NULL where there are none. The counts are raw; DC4's tests and its ±1 s limit are the run's (M2) | wspr.wsprdaemon_raw SOURCE-13 | column | fixtures: a spot 24 h before the cycle counts; one 24 h after does not; a spot on another band counts; another rx_id at the site does not; the same receiver at another square does not; no one square gives NULL counts; two spots in the hour, dt 0.2 and 0.6, give n 2 and median 0.4; a spot at the cycle itself is not recent and one 1 h before is; none gives 0, 0 and NULL |  | settled |
| RULE-3 | **nothing read outside the split.** The query runs for days inside a split (split_from to split_to, UTC days, given by the run's protocol: docs/spec/VALIDATION.md) and reads no row outside it, so no row depends on what lies past the split's ends: a training cycle can't see the hold-out, nor a hold-out cycle the sealed set. A window that reaches outside is NULL, an explicit missing, never counted from the part it can see: decodes_24h where [cycle - 24 h, cycle + 24 h) leaves the split, dt_recent_n and dt_recent_median where the hour before starts before it. day_from to day_to outside the split stops the query before any row is read | wspr.receiver_health OURS-1 | column | fixtures: every case run again with the rows outside its split removed gives the same rows; a 24 h window into June is NULL for a May split, so June cannot change May; a window inside the split counts; the hour before the split's start is NULL. check (scripts/silver-checks/split_guard_check.sh): days outside the split are refused with no input rows |  | settled |

### Freshness

- **Expected lag:** a query: as current as its inputs
- **Check:** none: E2 records the silver builds it read

### Reconciliation

- Against **wspr.wsprdaemon_noise_silver:** every receiver-segment and cycle a noise row overlaps is exactly one row, and no row has none
- Against **wspr.wsprdaemon_silver:** decodes_24h and dt_recent_n equal a direct count over the spots on sampled keys

### Published

Not published.

## `wspr.silver`

**Layer:** silver · **Status:** planned · **Changed in:** 6.0.0

Every WSPR spot from wspr.bronze (the WSPRnet archive and wspr.live) that's a real observation, one row per spot, cleaned and flagged but never aggregated: the curated layer every WSPR signature and figure is built from. Not built yet. Rows that aren't real spots (telemetry, impossible values) are rejected and counted per rule; rows that could be real but are unusual (singletons, long path, re-uploads, several reports of one transmission) are kept and flagged. WsprDaemon's spots have their own silver table and join this one by the WSPR/WsprDaemon join (wspr.wsprdaemon_link); the trials (decoded, not decoded, unknown) are the opportunity table's, never rows here.

### Planned (not built yet)

The fix package builds to this:

- one row per bronze spot that passes the rejects; aggregation happens only in gold
- rules applied in the order listed under rules: inputs, then source-specific columns, then rejects, then geometry, then cross-row flags
- every reject counted per rule and per defect; bronze rows = silver rows + rejected rows

### Derived from

- Tables: `wspr.bronze`, `wspr.balloon_list`, `WsprDaemon's silver spots (the singleton flag only)`, `station.site`

**Reproducible:** yes; rebuilt from wspr.bronze, a frozen version of the balloon list (RULE-8), and WsprDaemon's silver spots for the singleton flag only (RULE-19); tx_code and rx_code are written after, from station.site, so they reproduce only with its kept registry history (its RULE-4)

### Writer

one curation program, built to these rules, from bronze only

### Consumers

| Consumer | Use |
|---|---|
| WSPR signature build (v2) | the only input to wspr.signatures_v2 |
| IONIS model training (V28) | Tier B spots and the WSPR side of the extract (E2), which joins wspr.path_geometry by the squares and computes the time-dependent features (GEOMETRY.md, where each value lives) |
| wspr.wsprdaemon_link | the reporting view (one row per transmission at a receiver name) and its flags |
| wspr.transmission_evidence | the reporting view's decodes, by receiver name, as on-air evidence for trials; placeholder and multi-field names excluded |
| ham-stats.com | public WSPR figures, instead of bronze |

### Storage

MergeTree, partitioned by `toYYYYMM(timestamp)`, ordered by `(timestamp, rx_call, tx_call, spot_id)`. Reject records in wspr.silver_rejects, one per rejected bronze row, never in the table: spot_id, timestamp, cycle, rx_call, tx_call, band, code, mode, mode_ambiguous, the first rule that rejected it and its defects (every defect of a RULE-9 or RULE-10 reject, comma-separated); MergeTree, partitioned by toYYYYMM(timestamp), ordered by (rule, timestamp, spot_id). RULE-17's uncertain matches, counted apart, in wspr.silver_reupload_uncertain: spot_id and timestamp, ordered by (timestamp, spot_id). The three tables' DDL: scripts/silver/wspr.silver/ddl.sql

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `spot_id` | UInt64 |  | wspr.bronze id (WSPRnet's spot id) | unique per row |  |  |
| `source` | Enum: archive, wspr.live refetch, wspr.live daily, bronze 2026-05 export |  | the input bronze took the row from (wspr.bronze source) | one of the four |  |  |
| `timestamp` | DateTime | UTC | start of the transmission window | on the mode's minute grid (RULE-5) |  |  |
| `cycle` | DateTime | UTC | the 2-minute cycle the transmission starts in (timestamp rounded down to an even minute) | an even minute |  |  |
| `code` | Int8 |  | the mode as WSPRnet coded it, kept signed (wspr.bronze code) | 0, 1, 2, 3, 4, 5, 8, -1 |  |  |
| `mode` | Enum: WSPR-2, WSPR-15, FST4W-120, FST4W-300, FST4W-900, FST4W-1800, unknown |  | the mode, from code (RULE-3) | one of the seven |  |  |
| `mode_ambiguous` | Bool |  | code 1 before 2023-01-16, which also covered FST4W-120 and -900 (RULE-3) | true or false |  |  |
| `version` | String |  | the receiver's software and version, whole, as reported | free text | not reported (wspr.bronze SOURCE-13) |  |
| `decoder_generation` | Nullable(String) |  | the reporting software's family and major.minor version, and the decoder side its mode gives, by RULE-21's mapping table (D22); for E2 Tier B's per-generation decode floor (DC2) | family-major.minor/side, the side wspr, fst4w, mixed or unknown (wsjtx-2.6/wspr, kiwi-1.4/fst4w, wd-3.3/mixed, wspr-2.0/unknown, sparksdr/wspr), or unknown alone | never NULL: unknown is explicit (nullable only so the table could exist before the mapping did) |  |
| `tx_call` | String |  | transmitting station | passes RULE-7 and RULE-8 |  |  |
| `rx_call` | String |  | receiving station, its suffix kept (K1ABC-2 and PE1RDP-KIWI are sites apart from K1ABC and PE1RDP) | passes RULE-6 |  |  |
| `tx_code` | Nullable(UInt32) |  | the transmitter's station.site site_id, by its callsign and square (D17) | a code | NULL until D17; a placeholder or receiver_multi_field name never gets one |  |
| `rx_code` | Nullable(UInt32) |  | the receiver's station.site site_id, by its callsign and square (D17) | a code | NULL until D17, and always for placeholder_receiver, receiver_multi_field or rx_grid_from_tx rows, which are no evidence for a site (station.site RULE-1) |  |
| `tx_grid` | FixedString(4) |  | transmitter's 4-character square, upper-case (RULE-9) | Maidenhead square, AA00 to RR99 |  |  |
| `rx_grid` | FixedString(4) |  | receiver's 4-character square, upper-case (RULE-9) | Maidenhead square, AA00 to RR99 |  |  |
| `rx_grid_from_tx` | Bool |  | wspr.live gave the transmitter's 6-character locator as the receiver's (RULE-12, wspr.bronze SOURCE-19) | true or false |  |  |
| `band` | Int32 |  | IONIS band code (RULE-2) | an amateur-band code, 100 and up |  |  |
| `frequency_hz` | Nullable(UInt64) | Hz | received frequency, where bronze holds it to the Hz (RULE-2) | inside the band | bronze holds it only to the whole MHz (frequency_precision MHz) |  |
| `frequency_precision` | Enum: Hz, MHz |  | wspr.bronze frequency_precision | Hz or MHz |  |  |
| `snr` | Int8 | dB in 2500 Hz | signal-to-noise ratio | -50 to +50 |  |  |
| `power_dbm` | Int8 | dBm | transmit power as the WSPR message encodes it | 0 to 60 |  |  |
| `drift` | Int8 | Hz per minute | drift as decoded | -4 to +4 |  |  |
| `path_class` | Enum: same_square, short, long_possible |  | how the spot may have travelled (RULE-13) | one of the three |  |  |
| `coverage_unknown` | Bool |  | minute 0-9 in a month WSPRnet under-reported (RULE-14) | true or false |  |  |
| `placeholder_receiver` | Bool |  | rx_call is a placeholder or generic name (RULE-15) | true or false |  |  |
| `receiver_multi_field` | Bool |  | rx_call reports from two or more non-adjacent fields in this UTC hour (RULE-16) | true or false |  |  |
| `is_reupload` | Bool |  | repeats a lower id's (reporter, callsign, timestamp, frequency, snr) (RULE-17) | true or false |  |  |
| `in_reporting_view` | Bool |  | the row the reporting view keeps for its (timestamp, reporter, callsign, band, mode) group (RULE-18) | true or false |  |  |
| `group_id` | UInt64 |  | the lowest spot_id of the row's reporting group (RULE-18) | a spot_id; equal to spot_id on the kept row |  |  |
| `group_n` | UInt16 |  | rows in the reporting group | 1 and up |  |  |
| `group_members` | Array(UInt64) |  | the group's other spot_ids, on the kept row | empty unless group_n is 2 or more and in_reporting_view |  |  |
| `group_freq_spread_hz` | Nullable(UInt32) | Hz | highest less lowest frequency in the group | 0 and up | a member has no frequency in Hz |  |
| `group_snr_min` | Int8 | dB | lowest SNR in the group | -50 to +50 |  |  |
| `group_snr_max` | Int8 | dB | highest SNR in the group | -50 to +50 |  |  |
| `group_versions` | UInt8 |  | distinct versions in the group | 1 and up |  |  |
| `alias_suspect` | Bool |  | group_n 3 or more and group_freq_spread_hz over 50 (RULE-18) | true or false |  |  |
| `is_singleton` | Nullable(Bool) |  | the only receiver of this transmission (RULE-19) | true or false | the receiver name is not one station (placeholder or multi-field) |  |
| `crowding` | Nullable(UInt16) |  | decodes at this receiver, band and cycle in the reporting view (RULE-20) | 1 and up | the receiver name is not one station (placeholder or multi-field) |  |

### Silver rules

| Id | Rule | Covers | Output | Test | Credit | Status |
|---|---|---|---|---|---|---|
| RULE-1 | **silver follows bronze, rebuilt inside the settling window.** Silver reads wspr.bronze as it stands at the build and never patches a spot bronze lacks. Days inside WSPR's 90-day settling window are rebuilt as bronze changes (D13), so a day bronze held short (OURS-6, OURS-11, OURS-12) or that gains late uploads (SOURCE-21) changes in silver only through bronze. A day bronze still holds short of the source's own count is recorded as partial in the gap register (D16), so its missing spots read as unknown, never as not decoded. An incremental run rebuilds every day bronze changed since the run before (the settling window bounds where that happens, but the run follows the change, not the window) and any day an input of RULE-19 changes, and any day holding a row RULE-5 rejected as later than its build, until that time has passed; a full rebuild reads every day from bronze as it stands, so a settled day changes only when bronze itself was reloaded. A new version of the balloon list (RULE-8) reaches every day, so it is applied by a full rebuild, never an incremental run | wspr.bronze OURS-6, wspr.bronze OURS-11, wspr.bronze OURS-12, wspr.bronze SOURCE-21 | order | fixture: a bronze day inside the window gains rows and silver's day changes by the same ids; a day outside the window is unchanged by key and value |  | settled |
| RULE-2 | **frequency to the Hz only where bronze measured it; band from the export where not.** frequency_hz is bronze's frequency where frequency_precision is 'Hz', and NULL where it is 'MHz' (the 26,501 rows held only in bronze's 2026-05 export): silver never invents a frequency. band is computed from frequency_hz by the band function bronze uses, except on an 'MHz' row, which keeps the export's band code and never has one derived from its frequency. frequency_precision is carried. This settles wspr.bronze's open NULL-Hz proposal (D12 review, must-fix 6) | wspr.bronze OURS-1, wspr.bronze OURS-10 | column | fixtures: an 'MHz' row of 14,000,000 with band code 20 m gives frequency_hz NULL and band 20 m; the 42 'MHz' rows with frequency 0 and band 100 or 101 are kept with NULL Hz; an 'Hz' row of 14,097,100 keeps it and its band |  | settled |
| RULE-3 | **mode from WSPRnet's code, ambiguity and unknowns kept.** code is kept signed. mode: 1 WSPR-2, 2 WSPR-15, 3 FST4W-120, 4 FST4W-300, 5 FST4W-900, 8 FST4W-1800; 0, -1 and any other value 'unknown' (WSPRnet doesn't document 0 or -1; decided here for WSPRnet, separately from WsprDaemon's codes). mode_ambiguous is true for code 1 before 2023-01-16 UTC, when WSPRnet also sent FST4W-120 and -900 as 1. Only mode WSPR-2 with mode_ambiguous false is confirmed WSPR-2; WSPR-15, FST4W, unknown and ambiguous rows never enter a confirmed WSPR-2 trial (D12 review, must-fix 7) | wspr.bronze OURS-3 | column | fixtures: code 1 at 2023-01-15 23:58 is WSPR-2 and ambiguous, at 2023-01-16 00:00 not ambiguous; code -1 and 0 are unknown and kept; code 8 is FST4W-1800 |  | settled |
| RULE-4 | **version kept whole; empty means not reported.** version is carried as bronze holds it, whole (OURS-2 fixed the cut at 8 characters). Empty means the software didn't report one, never a guessed decoder. decoder_generation comes from the decoder-generation mapping (RULE-21), with an explicit unknown | wspr.bronze OURS-2, wspr.bronze SOURCE-13 | keep | fixtures: a 10-character version is carried unchanged; an empty version stays empty and maps to unknown |  | settled |
| RULE-5 | **reject a time off the mode's minute grid, or outside the archive's span.** A row is rejected when its timestamp is not a whole minute, is before 2008-03-01 or after the build, or is off its mode's grid: even minutes for WSPR-2 and FST4W-120, minutes divisible by 5, 15 or 30 for FST4W-300, -900 and -1800, and by 15 for WSPR-15. A row whose mode is unknown or ambiguous is kept when the minute fits the grid of any mode its code can mean (code 1 before 2023-01-16: even, or divisible by 15; unknown: any of the grids) | wspr.bronze SOURCE-12 | reject | fixtures: WSPR-2 at :03 rejected, at :04 kept; WSPR-15 at :30 kept, at :20 rejected; ambiguous code 1 at :15 kept; unknown mode at :05 kept, at :07 rejected |  | settled |
| RULE-6 | **reject a receiver name that is no station's name.** reporter, null bytes stripped, must be 3 to 20 characters of capital letters and digits, with single -, _, / or . separators between them (^[A-Z0-9]+([-_/.][A-Z0-9]+)*$), and hold at least one letter (bronze holds 16 characters, so the 20 never binds). A receiver's name is its identity, whole (PE2BZ-KI-V and PE2BZ-KI-H are two receivers): a callsign with a label for a second receiver (DL6OW-WTM, M0JFG_KIWI, RZ3DVP_2), a listener's name (DL-SWL, SWL-SP-ORO, I1-12387) or a site's (HAXX.SPACE). Rejected: other characters ($, #, &, @, \, brackets, spaces), a separator at an end or two together, no letter, lower case. Until 2026-12 the rule was a callsign base and one suffix of up to 8 characters, which rejected 11,916,014 spots of the whole history from 434 names, most of them real receivers with valid locators (PE2BZ-KI-V alone 6,645,296). Under this rule, measured 2026-12-28 on wspr.silver_rejects as published through 2026-12-23: 1,914,118 spots from 295 names, of them 1,653,897 from 20 names with no letter (01231, 000000), 199,937 from 189 with other characters (EB$HDM, VE6JY-888#1), 60,271 from 82 with a separator at an end or doubled (VE7UTS/, DD0UL_) and 13 from 4 in lower case (9v1lf). Placeholder names pass; RULE-15 flags them | wspr.bronze SOURCE-2 | reject | fixtures: 'K1ABC-2' kept, 'K1ABC/P' kept, 'PE1RDP-KIWI' kept, 'K1ABC-KI-V' kept, 'M0JFG_KIWI' kept, 'DL-SWL' kept, 'HAXX.SPACE' kept, 'k1abc' rejected, 'AB' rejected, 'EB$HDM' rejected, 'VE6JY-888#1' rejected, 'K1ABC_' rejected, '12345' rejected, 'N0CALL' kept (then flagged by RULE-15) |  | settled |
| RULE-7 | **reject a transmitter name that isn't a callsign.** callsign, null bytes stripped, must match ^[A-Z0-9/]{3,12}$ | wspr.bronze SOURCE-3 | reject | fixtures: 'G3ABC' kept, 'G3ABC/MM' kept, 'G3-ABC' rejected |  | settled |
| RULE-8 | **reject telemetry transmitters.** A transmitter callsign starting with Q or 0 is rejected. One starting with 1 is rejected unless it is 1A, a digit and one to four letters or digits (1A is a DXCC entity; no other 1 prefix is a station). Also rejected: every callsign on the balloon list of the frozen version the build names (wspr.balloon_list list_version), by its own dates: a velocity_day entry on its flag_date only (UTC), a type2_telemetry entry on every day through the version's bronze_through (a later spot waits for a version that has seen it, since its station may since have been heard with a locator). The list is never regenerated from this silver build (D12 review, must-fix 4); its own spec says how a new version is made | wspr.bronze SOURCE-15 | reject | fixtures: 'Q12ABC' and '0A1BCD' rejected; '1A0KM' kept; '1X2ABC' rejected; with a synthetic frozen list, a velocity_day callsign rejected on its flag_date and kept the day after, a type2_telemetry callsign rejected on any day through bronze_through and kept after it | wspr.rocks (Phil VK7JJ) | settled |
| RULE-9 | **reject an invalid locator at either end.** reporter_grid and grid, null bytes stripped and compared case-insensitively, must each be a Maidenhead locator of 4 characters ([A-R][A-R][0-9][0-9]) or 6 (plus [A-X][A-X]). Silver keeps only the 4-character square, upper-case: a subsquare adds nothing usable for skywave, in practice or in physics (KI7MT, 2026-12-21). Bronze keeps the locator as reported | wspr.bronze SOURCE-4 | reject | fixtures: 'FN42' kept as 'FN42'; 'fn42ab' kept as 'FN42'; 'FN4', 'SZ42', 'FN42zz' and '' rejected |  | settled |
| RULE-10 | **reject impossible SNR, power and drift.** rejected when snr is outside -50..+50, power outside 0..60 dBm, or drift outside -4..+4; counted per defect | wspr.bronze SOURCE-5, wspr.bronze SOURCE-6, wspr.bronze SOURCE-7 | reject | fixtures: snr -99 rejected and -50 kept; power 61 rejected and 60 kept; drift 5 rejected and -4 kept |  | settled |
| RULE-11 | **reject a row outside every amateur band.** Rejected when RULE-2's band is outside every amateur band (code below 100). An 'Hz' row with frequency 0 (SOURCE-20: 178,614) and a wrapped negative frequency bronze still holds (OURS-4) are rejected this way. An 'MHz' row is judged by the export's band code, never its frequency, so the 42 coarse zeros on 2200 m and 630 m are kept (D12 review, must-fix 6) | wspr.bronze SOURCE-11, wspr.bronze SOURCE-20, wspr.bronze OURS-4 | reject | fixtures: 'Hz' frequency 0 rejected; frequency near 2^64 rejected; 'MHz' frequency 0 with band 101 kept; 'Hz' 14,097,100 kept |  | settled |
| RULE-12 | **the wspr.live receiver locator that is the transmitter's, flagged.** On a row whose source is 'wspr.live refetch' or 'wspr.live daily', dated 2025-10-29..31, 2026-05-12..21 or 2026-05-22 UTC, a 6-character reporter_grid equal to the 6-character grid sets rx_grid_from_tx. Its first 4 characters are the receiver's own square in every proven case, and silver keeps only the square (RULE-9), so the wrong subsquare never reaches silver; on 2026-05-22 a wrong subsquare can't be told from a real self-spot, and both are treated alike. Bronze keeps the received locator. The predicate is applied to the rows bronze kept, so its count is not SOURCE-19's 12,247, which counts differences on shared ids before the merge chose a row (D12 review, must-fix 6). Decided by KI7MT 2026-12-21 (open question (a)) | wspr.bronze SOURCE-19 | flag | fixtures: a wspr.live row on 2026-05-15 and a wspr.live daily row on 2026-05-22, each with reporter_grid = grid = 'JO62qm', give rx_grid 'JO62' and the flag; the same row from the archive, or on 2026-05-11 (a real self-spot), or with different locators, gives 'JO62' and no flag; the flagged ids equal the predicate on kept rows |  | settled |
| RULE-13 | **the path class from the squares; the geometry kept per pair, not per spot.** Bronze's distance and azimuth are not carried. A path's geometry depends on its two squares alone and is wspr.path_geometry's (its RULE-2), one row per (tx_grid, rx_grid), which this table joins on; what depends on the spot's time as well (the Sun's elevation at both ends and the midpoint, the midpoint's local solar time and light, and high_latitude, IGRF-14's dipole for the year) is computed by the extract (E2) from the same functions, never stored here (docs/spec/README.md, "Silver stores observations"). Both follow docs/spec/GEOMETRY.md. The one value kept is path_class: same_square when both squares are the same; long_possible when the short path is over 4,000 km, the band is 60, 40, 30 or 17 m and the midpoint is within 3 hours of local noon at the spot's time; short otherwise. long_possible is a classification, not proof. Antipodal centres (FN42 and OE47) and a midpoint at a pole (FN42 and ON42) have no midpoint solar time, so are short, never long_possible. Until 2026-12 every geometry value was a column of every spot, 227.6 GiB of the table's 379.8 GiB | wspr.bronze SOURCE-8, wspr.bronze SOURCE-9, wspr.bronze SOURCE-10 | column | fixtures: same square gives same_square; a 5,000 km 30 m path at midpoint noon is long_possible, at midnight short; antipodal centres and a midpoint at the pole are short; joined to wspr.path_geometry, a spot has its pair's distance, bearing and midpoint | long-path class: Phil VK7JJ; distance between square centres, not points: David Owen G3LRC; high-latitude flag: Pierre Fogal VE3KTB | settled |
| RULE-14 | **minutes 0-9 in the depleted months marked as coverage unknown.** coverage_unknown is set on every row with minute 0-9 in 2023-10 through 2025-05, except 2025-01, the months being taken from the calendar, not from the spots present (D8). For trials those cells are unknown, never not decoded. Time-of-day work uses the uniform minutes 10-59 view (wspr.bronze_uniform) | wspr.bronze SOURCE-1 | flag | fixtures: 2024-03-05 00:04 flagged; 2024-03-05 00:12 not; 2025-01-10 00:04 not; 2025-05-31 00:08 flagged; 2025-06-01 00:04 not |  | settled |
| RULE-15 | **placeholder receivers flagged, never a station.** placeholder_receiver is set where reporter's first part, before any -, _, / or . (RULE-6), is exactly one of SOURCE-22's names (N0CALL, NOCALL, AB1CDE, SWL, TEST, AUTO, KIWISDR, SDRNXZ, SWLNXZ, NA00SDR, NA001SWL, NA001SDR, NA02SDR): SWL-JO72FG is a placeholder, as SWL is. The spots stay for path and propagation work; the name never gets a station code and is left out of anything per station | wspr.bronze SOURCE-22 | flag | fixtures: 'N0CALL' and 'SWLNXZ' flagged with rx_code NULL; 'SWL-JO72FG', 'N0CALL_KIWI' and 'N0CALL-KI-V' flagged; 'N0CALLX' not flagged | Phil (WSPRnet) | settled |
| RULE-16 | **one receiver name in two or more non-adjacent fields in one hour.** receiver_multi_field is set on every row of a receiver name that, within one UTC hour, reports from two or more Maidenhead fields that are not adjacent (fields are adjacent when their longitude letters differ by at most 1, counting R and A as neighbours, and their latitude letters by at most 1). Flag only: the row stays, but gets no station code (D17). Approved by KI7MT 2026-12-21; it finds unlisted names that are many stations, as SOURCE-22's generic names were found | wspr.bronze SOURCE-22 | flag | fixtures: one name in FN and JO in one hour flagged; in FN and FO (adjacent) not; in FN at 10:58 and JO at 11:00 not |  | settled |
| RULE-17 | **re-uploads flagged; the deduplicated view keeps the lowest id.** Rows sharing (reporter, callsign, timestamp, frequency, snr), taken from bronze's values, and the same code, are one spot (the code keeps two modes from ever being one spot; SOURCE-14's figure is on the five fields); every row but the lowest id has is_reupload set, and the deduplicated view drops them. A placeholder receiver (RULE-15), or a name flagged receiver_multi_field (RULE-16) in that hour, is never one station, so its rows are never re-uploads of each other. An 'MHz' row's frequency is whole MHz, so a match involving one is counted apart as uncertain and not flagged (D12 review, must-fix 6). Conservation: rows in = rows out + re-uploads, by the key | wspr.bronze SOURCE-14 | flag | fixtures: three rows equal on the five fields give one kept (lowest id) and two flagged; equal but for SNR, none flagged; equal but for code, none flagged; two N0CALL rows equal on the five fields, none flagged; two 'MHz' rows equal on the five fields counted as uncertain |  | settled |
| RULE-18 | **the reporting view, one row per transmission at one receiver name.** In every era, the rows RULE-17 keeps that share (timestamp, reporter, callsign, band, mode) are one reporting group; in_reporting_view is set on the lowest id, WSPRnet's own rule since 2022-03-15. No row is deleted. Every row of the group carries group_id (the lowest id), group_n, group_freq_spread_hz, group_snr_min and _max and group_versions; the kept row also carries group_members. A re-upload (RULE-17) is no member: it takes the group values of the row it repeats, with in_reporting_view false. alias_suspect is set where group_n is 3 or more and the spread is over 50 Hz. A placeholder receiver (RULE-15), or a name flagged receiver_multi_field (RULE-16) in that hour, is never a site: its rows each form their own group. Trials are built per receiving device (WsprDaemon's rx_id), never from this view. A fixed-hash choice of kept row is a V28 sensitivity check, not this rule | wspr.bronze SOURCE-23 | flag | fixtures: two rows 5 Hz apart give one kept, group_n 2; three rows over 200 Hz give alias_suspect; two N0CALL rows of one transmission are both kept, group_n 1 each; a WSPR-2 and an FST4W-300 row of one transmitter and cycle are two groups | wspr.rocks (Phil VK7JJ) | settled |
| RULE-19 | **singletons flagged after the WSPR and WsprDaemon union.** is_singleton is set when, in the reporting view united with WsprDaemon's silver spots (matched as wspr.wsprdaemon_link defines), exactly one receiver decoded this transmission: transmitter, start time (timestamp, not the 2-minute cycle, which two accepted grids can share), band and mode, compatible as wspr.wsprdaemon_link RULE-2 defines (a pre-2023 code 1 report and a WsprDaemon FST4W-120 decode are one transmission). Receivers are counted by name, and only those that are one station: a placeholder_receiver or receiver_multi_field report is no receiver count (SOURCE-22), and its own row has is_singleton NULL; nor is a WsprDaemon name that is a placeholder (RULE-15's list, judged upper-cased and less anything from its first - or _) or that wspr.silver flags receiver_multi_field in that hour. A WsprDaemon row the join links is its WSPR row's receiver, counted under that row's mode only; its unlinked rows are receivers of their own. Flag only: a genuine rare opening survives. A WsprDaemon-only decode by a second receiver clears it. WsprDaemon's spots arrive eight days late, so a day's singleton flags are recomputed whenever WsprDaemon's silver spots for that day arrive or change | wspr.bronze SOURCE-16 | flag | fixtures: one receiver only gives a singleton; a second WSPRnet receiver clears it; a second receiver only in WsprDaemon clears it; so does a WsprDaemon FST4W-120 decode beside a pre-2023 code 1 report; an ambiguous code 1 at :14 and one at :15 are two transmissions; K1ABC with N0CALL leaves K1ABC a singleton and N0CALL NULL; a WsprDaemon N0CALL decode is no second receiver |  | settled |
| RULE-20 | **crowding counted after the collapse.** crowding is the number of reporting-view rows at this receiver name, band and cycle, so several reports of one transmission count once. It is NULL where the name is not one station: placeholder_receiver or receiver_multi_field rows, whose decodes belong to receivers that can't be told apart | wspr.bronze SOURCE-23 | column | fixtures: two transmitters decoded once each and one decoded three times at one receiver in one cycle give crowding 3; an N0CALL row gives NULL |  | settled |
| RULE-21 | **decoder generation from version and mode, unknown kept as a value.** decoder_generation is the reporting software's family and major.minor version, then '/' and the decoder side the mode gives: wspr for WSPR-2 and WSPR-15, fst4w for FST4W, mixed where mode_ambiguous is true (code 1 before 2023-01-16, which also carried FST4W-120 and -900), unknown where the mode is (code 0 or -1: WSPRnet's code is 0 on every row before 2020, so the family is kept without a side rather than lost). The family comes from version by this table, in order, the first match winning (regular expressions, case kept; M.m is the version's first two numbers): ^WD_M.m gives wd-M.m (WsprDaemon); M.m then anything then ' Kiwi' at the end gives kiwi-M.m (KiwiSDR); ^M.m_rN gives wspr-M.m (the WSPR program, its revision after _r); ^M.m.p with M 1 to 3 gives wsjtx-M.m (WSJT-X; a suffix such as -rc3 or -deve is ignored); ^SparkSDR gives sparksdr; ^web-888 gives web-888; ^UberSDR gives ubersdr; ^CWSL_DIGI gives cwsl_digi; ^DS_M.m gives digiskimmer-M.m; ^RP and a digit gives redpitaya. An empty version (SOURCE-13) or a version no row matches gives 'unknown', alone. The generation names software, not a decoder floor: which generations share a floor is E2's to estimate inside its folds (DC2), so silver groups nothing further. It is a column value only: no row is rejected or dropped for it, so silver plus rejects still equals bronze. The one implementation is the ionis_decoder_ SQL functions (src/57-decoder_generation.sql), which the build and the runner's in-place fill (build_production.sh decoder) call. Measured on wspr.silver 2026-12-26: 18.7% of rows match no family (13.6% an empty version); the runner logs the unknown share per year, and a year whose rows are all unknown fails (D12 review, must-fix 7) | wspr.bronze SOURCE-13 | column | fixtures: 2.6.1 WSPR-2 gives wsjtx-2.6/wspr; 2.7.0-rc3 FST4W-120 gives wsjtx-2.7/fst4w; WD_3.3.2-2 gives wd-3.3/wspr; 1.4A Kiwi gives kiwi-1.4/wspr; 2.0_r1714 gives wspr-2.0/wspr; SparkSDR gives sparksdr/wspr; code 1 at 2023-01-15 23:58 with 2.6.1 gives wsjtx-2.6/mixed and at 2023-01-16 00:00 wsjtx-2.6/wspr; an empty version with code -1 is in silver, not rejected, with unknown; v1.2.1 and 18.1.0 give unknown; 2.6.1 with code 0 gives wsjtx-2.6/unknown |  | settled |

### Freshness

- **Expected lag:** as wspr.bronze, plus the curation run
- **Check:** silver's newest spot within a day of bronze's

### Reconciliation

- Against **wspr.bronze:** silver rows plus rejected rows (per rule) equal bronze rows, by id: each bronze id is in silver or in exactly one rule's rejects, the first rule in order that rejects it

### Published

Not published itself; ham-stats.com's WSPR figures move here from bronze.

## `wspr.transmission_evidence`

**Layer:** silver · **Status:** planned · **Changed in:** 6.0.0

Which receivers decoded each transmission: one row per transmitter, start time, band, segment and mode that any receiver decoded, WSPRnet's or WsprDaemon's, with the receivers named. It is the on-air evidence the opportunity view reads: a transmission decoded by a receiver other than the target was on the air in that cycle. Evidence, not qualification: a decode can be false and a transmitter heard by no one makes no row, so which transmitters a run trusts is M2's (DC5), never this table's. Built from 2020, the first WsprDaemon year: only the opportunity view reads it, and its trials exist only where WsprDaemon noise does.

### Planned (not built yet)

The fix package builds to this:

- one row per decoded transmission; 271,360 on 2025-06-01 (a day builds in under a second, a month in about 100 s)
- from 2020 on (the WsprDaemon years); a year is rebuilt whenever its silver is published again
- a receiver is a name, never a device: a WsprDaemon site's receivers are one receiver here, since they share an antenna site

### Derived from

- Tables: `wspr.silver`, `wspr.wsprdaemon_silver`, `wspr.wsprdaemon_link`

**Reproducible:** yes; rebuilt from the two silver tables, per UTC day

### Writer

the curation program that builds wspr.silver and wspr.wsprdaemon_silver, after both and wspr.wsprdaemon_link (RULE-1)

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `scripts/silver/build_production.sh txevidence (build SQL scripts/silver/wspr.transmission_evidence/)` | IONIS-AI/ionis-core | wspr.silver, wspr.wsprdaemon_silver and wspr.wsprdaemon_link, a year at a time, a month per build | no |

### Consumers

| Consumer | Use |
|---|---|
| wspr.opportunity | a transmission is on the air in a cycle when a receiver other than the target decoded it (its RULE-1) |
| IONIS model training (V28) | through wspr.opportunity; M2 reads the receivers to qualify transmitters (DC5) |

### Storage

MergeTree, partitioned by `toYYYYMM(cycle)`, ordered by `(cycle, band, tx_call, time, segment, mode)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `time` | DateTime | UTC | start of the transmission window | on the mode's minute grid |  |  |
| `cycle` | DateTime | UTC | the 2-minute cycle time starts in | an even minute |  |  |
| `tx_call` | String |  | the transmitter, as both silver tables give it | passes their callsign rules |  |  |
| `band` | Int32 |  | IONIS band code, from frequency | an amateur-band code, 100 and up |  |  |
| `segment` | Enum: main, eu |  | the WsprDaemon receive segment the frequency falls in, as wspr.wsprdaemon_silver RULE-3 sets it | main or eu; main on every band but 80 m and 60 m |  |  |
| `mode` | Enum: WSPR-2, WSPR-15, FST4W-120, FST4W-300, FST4W-900, FST4W-1800, unknown |  | the mode, as each silver table reads it by its day; unknown where wspr.silver has it so (its RULE-3) | one of the seven |  |  |
| `ambiguous_receivers` | Array(String) |  | the names in receivers whose decode has mode_ambiguous set in its own silver table: a pre-2023 code 1, or a decoder mismatch (RULE-2) | a subset of receivers, sorted |  |  |
| `receivers` | Array(String) |  | the receiver names that decoded it, sorted, each once (RULE-2) | one or more names |  |  |
| `receiver_sources` | Array(Enum: wspr, wsprdaemon, both) |  | for each name in receivers, where its decode came from | same length as receivers |  |  |
| `n_receivers` | UInt16 |  | length of receivers | 1 and up |  |  |

### Silver rules

| Id | Rule | Covers | Output | Test | Credit | Status |
|---|---|---|---|---|---|---|
| RULE-1 | **built from both sources' accepted decodes, after the join.** The table reads wspr.silver's reporting view (in_reporting_view true) and every wspr.wsprdaemon_silver row; rejected rows are no evidence. A decode is one row's transmitter, start time, band, segment and mode. A WSPR row linked by wspr.wsprdaemon_link is counted under its selected WsprDaemon row's key, so a site that uploads to WSPRnet counts once, as both, and the segment comes from WsprDaemon's frequency to the Hz. An unlinked WSPR row takes its segment from its frequency as wspr.wsprdaemon_silver RULE-3 does; an 'MHz'-precision one on 80 m or 60 m, whose segment can't be told, is no evidence. A WSPR row of mode unknown is kept, and never makes a trial. Built after wspr.wsprdaemon_link; a UTC day is rebuilt whenever either silver table's day changes | wspr.wsprdaemon_raw SOURCE-6 | order | check: every decode of either input by a name that is one station is in exactly one row, or counted as an MHz 80 m or 60 m row; rebuilding from shuffled inputs is equal by key and value |  | settled |
| RULE-2 | **receivers are names that are one station.** receivers holds the names that decoded the transmission: wspr.silver's rx_call and wspr.wsprdaemon_silver's rx_sign, as served, each once. A placeholder_receiver or receiver_multi_field name is not one station and is never a receiver here (SOURCE-22); a transmission only such names decoded makes no row. receiver_sources says, per name, whether its decode came from WSPRnet, WsprDaemon or both. A WsprDaemon site and its WSPRnet name can differ (SOURCE-20), so one site can appear under two names; the opportunity view compares names by callsign, never as they stand (its RULE-1). ambiguous_receivers names those whose decode has mode_ambiguous set in its own silver table (a pre-2023 code 1, or wspr.wsprdaemon_silver's decoder mismatch), so a reader can judge the mode without the target's own decode | wspr.bronze SOURCE-22, wspr.wsprdaemon_raw SOURCE-20 | column | fixtures: two receivers give n_receivers 2, sorted; a WsprDaemon site that also uploads to WSPRnet is one name, source both; N0CALL is no receiver; a transmission only N0CALL decoded has no row |  | settled |

### Freshness

- **Expected lag:** as wspr.wsprdaemon_silver: a day is complete when its WsprDaemon spots arrive
- **Check:** every day both silver tables hold is built, from their current rows (RULE-1)

### Reconciliation

- Against **wspr.silver and wspr.wsprdaemon_silver:** every accepted decode by a name that is one station is in exactly one row, under its name, except an MHz-precision WSPR row on 80 m or 60 m, counted apart; per day, the rows' distinct (receiver, transmission) pairs equal the inputs' after the join

### Published

Not published.

## `wspr.wsprdaemon_link`

**Layer:** silver · **Status:** planned · **Changed in:** 6.0.0

The WSPR/WsprDaemon join: one row per WsprDaemon silver spot, saying which WSPR row of wspr.silver's reporting view it is the same decode as. A WsprDaemon site runs several receivers under the one name WSPRnet shows, so one WSPR row can have several WsprDaemon rows; exactly one is selected, and its per-spot fields (rx_id, dt, noise, decoder figures) are the ones attached to that WSPR row. The others are counted, never a second WSPR row. Not built yet.

### Planned (not built yet)

The fix package builds to this:

- one row per wspr.wsprdaemon_silver row, by that table's key; a WSPR row with no selected link has no row here and is WSPR-only
- never chosen by signal strength. link_by_rule says the selected receiver may not be the one WSPRnet reports; an exact pair has equal SNR by construction, so the links never measure SNR agreement between the sources
- the site name is matched exactly; a mapping from WsprDaemon's own name forms (wspr.wsprdaemon_raw SOURCE-20) to WSPRnet reporters is a later item, from shared-spot evidence

### Derived from

- Tables: `wspr.silver`, `wspr.wsprdaemon_silver`

**Reproducible:** yes; rebuilt from the two silver tables, per UTC day

### Writer

the curation program that builds wspr.silver and wspr.wsprdaemon_silver, after both, before wspr.silver's singleton flag (RULE-1)

### Consumers

| Consumer | Use |
|---|---|
| wspr.silver | RULE-19's singleton flag counts a WsprDaemon decode once, by this table |
| IONIS model training (V28) | WsprDaemon's per-spot fields attached to the WSPR row of each selected link (E2); a WSPR row with no selected link gets NULL for them, never 0 (D10) |
| wspr.transmission_evidence | a linked WsprDaemon decode and its WSPR row are one decode, so a site that uploads to WSPRnet counts once (its RULE-1) |

### Storage

MergeTree, partitioned by `toYYYYMM(time)`, ordered by `(time, rx_sign, rx_id, tx_sign, wd_band)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `time` | DateTime | UTC | wspr.wsprdaemon_silver time: part of its key | as that table |  |  |
| `rx_sign` | String |  | wspr.wsprdaemon_silver rx_sign: part of its key | as that table |  |  |
| `rx_id` | String |  | wspr.wsprdaemon_silver rx_id: part of its key | as that table |  |  |
| `tx_sign` | String |  | wspr.wsprdaemon_silver tx_sign: part of its key | as that table |  |  |
| `wd_band` | Int16 |  | wspr.wsprdaemon_silver wd_band: part of its key | as that table |  |  |
| `link` | Enum: selected, other_linked, unlinked |  | selected: this row's fields attach to spot_id's WSPR row; other_linked: another receiver's row was selected for its key (RULE-3); unlinked: no WSPR row shares its key (RULE-2) | one of the three |  |  |
| `spot_id` | Nullable(UInt64) |  | the wspr.silver spot_id it links to: the selected row's, the same for other_linked rows | a wspr.silver spot_id with in_reporting_view true | unlinked (D10: never 0) |  |
| `link_by_rule` | Bool |  | selected by the fallback (lowest rx_id), not by a unique exact frequency and SNR match, so its SNR may not be the one WSPRnet reports (RULE-3) | true only on selected rows |  |  |

### Silver rules

| Id | Rule | Covers | Output | Test | Credit | Status |
|---|---|---|---|---|---|---|
| RULE-1 | **built after both silver tables, from the reporting view.** The join reads wspr.silver's reporting view (rows with in_reporting_view true, RULE-18: one row per transmission at a receiver name, re-uploads already out, RULE-17) and every wspr.wsprdaemon_silver row; rejected rows on either side are not inputs. A reporting group's other members are the same site's other WSPRnet uploads, counted by wspr.silver's group_n, never linked. It reads only wspr.silver columns set before RULE-19, and RULE-19's singleton flag reads it, so the order is the two silver tables, then this join, then RULE-19. A UTC day is rebuilt whenever either side's day changes (WsprDaemon's arrive eight days late), and RULE-19 for that day after it | wspr.bronze SOURCE-14, wspr.bronze SOURCE-23 | order | check: reporting-view rows = rows a selected link names + WSPR-only rows; wspr.wsprdaemon_silver rows = selected + other_linked + unlinked, by key; no spot_id is selected twice; a build from shuffled inputs is equal by key and value |  | settled |
| RULE-2 | **the key, exact names, band from frequency, compatible mode.** A WsprDaemon row and a reporting-view row share a key when time equals timestamp, tx_call equals tx_call, rx_sign equals rx_call exactly (case and suffix as served, no mapping), band equals band (each side's from its own frequency, never WsprDaemon's served band, SOURCE-12) and the modes are compatible: equal, or one side's code 1 before 2023-01-16 and the other WSPR-2, FST4W-120 or FST4W-900 (each side's mode read by its day, SOURCE-11; a decoder mismatch, SOURCE-21, gives no exception). A reporting-view row whose name is placeholder_receiver or receiver_multi_field is no one site and is never linked. Where a WsprDaemon row shares a key with two reporting-view rows, it takes the one of equal mode, then the lowest spot_id. A WsprDaemon row that shares a key with none is unlinked, spot_id NULL; a site WsprDaemon names in its own form (SOURCE-20) is unlinked and counted, until a mapping is its own item | wspr.wsprdaemon_raw SOURCE-11, wspr.wsprdaemon_raw SOURCE-12, wspr.wsprdaemon_raw SOURCE-20 | column | fixtures: equal on every part links; rx_sign w7wkr-2 against rx_call W7WKR-2 is unlinked; two minutes apart is unlinked; a decoder-mismatch FST4W-300 against WSPR-2 is unlinked; a multi-field name is never linked; an ambiguous WSPR code 1 against WsprDaemon FST4W-120 links |  | settled |
| RULE-3 | **one WsprDaemon row selected per WSPR row, never by strength.** Of the WsprDaemon rows a reporting-view row takes (RULE-2), the one that matches it exactly (snr equal, and the WSPR frequency_hz equal to WsprDaemon's or 1 Hz above it: WsprDaemon truncates its 0.1 Hz reading to the Hz, 630,248 of 1,451,792 rows on 2025-06-01) is selected, link_by_rule false, when exactly one does. Otherwise the one lowest by the rest of its key, rx_id, tx_sign and wd_band, is selected, link_by_rule true: lowest of the exact matches where several match, of them all where none does. The others are other_linked, with that spot_id. A site's receivers each decode the transmission (SOURCE-6), so the others are counted, never a second WSPR row. Strength never chooses: WSPRnet's row is the site's strongest receiver only most of the time. A reporting-view row with no WsprDaemon row is WSPR-only. Input order changes nothing | wspr.wsprdaemon_raw SOURCE-6 | column | fixtures: one rx_id gives selected; two rx_id with one exact match select it, the other other_linked; two with no exact match select the lower rx_id by rule, even when weaker; WsprDaemon 1 Hz below is exact, 2 Hz below is not; two equal exact matches fall to the rule, the lower of the two even beside a lower non-matching rx_id; a WSPR row held only to the MHz falls to the rule |  | settled |

### Freshness

- **Expected lag:** as wspr.wsprdaemon_silver: a day is joined when its WsprDaemon spots arrive
- **Check:** every day both silver tables hold is joined, from their current rows (RULE-1)

### Reconciliation

- Against **wspr.silver:** reporting-view rows (in_reporting_view true) = rows a selected link names + WSPR-only rows, per day; no spot_id selected twice; with RULE-17 and RULE-18, deduplicated rows = reporting-view rows + other group members
- Against **wspr.wsprdaemon_silver:** its rows = selected + other_linked + unlinked rows here, per day, by its key

### Published

Not published.

## `wspr.wsprdaemon_noise_silver`

**Layer:** silver · **Status:** planned · **Changed in:** 6.0.0

Every WsprDaemon noise measurement from wspr.wsprdaemon_noise, one row per receiver, band and two-minute interval: the evidence that a receiver was listening, and how noisy its band was. Not built yet. Levels are relative (each receiver's own calibration), kept as measured, and never added to an SNR. A level no receiver measures is unknown, and the row still shows the receiver listening. A receiver here is the one wspr.wsprdaemon_silver names: site is its rx_sign, receiver its rx_id.

### Planned (not built yet)

The fix package builds to this:

- one row per bronze row that passes the rejects; aggregation happens only in gold
- every reject counted per rule and per defect; bronze rows = silver rows + rejected rows
- listening evidence is never a non-decode by itself (an accepted decode of the trial makes it decoded, whatever else was rejected): a receiver's spots that wspr.wsprdaemon_silver rejects (an invalid locator, telemetry, any rule) still show it heard those transmissions, and the opportunity table reads such a trial as unknown (wspr.wsprdaemon_silver's rejects, recorded by key)
- never SNR plus noise; the noise floor and any censoring near it are fitted in the model's training folds (M2), not here
- linked to a spot only by (rx_sign, rx_id) equal to the spot's, case kept, the band and the segment holding the spot's frequency: never one receiver's SNR with another's noise (M5)

### Derived from

- Tables: `wspr.wsprdaemon_noise`, `wspr.wsprdaemon_ingest_log`, `data_mgmt.gap_register`

**Reproducible:** yes; rebuilt from wspr.wsprdaemon_noise and its load records (which days are built, RULE-1)

### Writer

one curation program, built to these rules, from bronze only, the same program as wspr.silver

### Consumers

| Consumer | Use |
|---|---|
| wspr.opportunity | listening evidence and the noise level per receiver, band and cycle (D5), with the receiver-health inputs it adds from the spots |
| IONIS model training (V28) | through the opportunity table (E2), never directly |

### Storage

MergeTree, partitioned by `toYYYYMM(time)`, ordered by `(time, rx_sign, rx_id, band, segment)`. Reject records in wspr.wsprdaemon_noise_silver_rejects, one per rejected bronze row, never in the table: bronze's key (time, site, receiver, and the band label as label), the rule and its defect (the label for RULE-3, site_no_letter for RULE-4); MergeTree, partitioned by toYYYYMM(time), ordered by (rule, time, site, receiver, label). Both tables' DDL: scripts/silver/wspr.wsprdaemon_noise_silver/ddl.sql

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `time` | DateTime | UTC | start of the two-minute measurement interval | a whole minute; odd minutes are flagged (RULE-7) |  |  |
| `cycle` | DateTime | UTC | the 2-minute cycle the interval starts in (time rounded down to an even minute) | an even minute |  |  |
| `rx_sign` | String |  | the WsprDaemon site (bronze site), as served; wspr.wsprdaemon_silver's rx_sign | present |  |  |
| `rx_id` | String |  | the receiver at the site (bronze receiver), as served; wspr.wsprdaemon_silver's rx_id | present |  |  |
| `rx_grid` | Nullable(FixedString(4)) |  | the receiver's 4-character square, upper-case (RULE-8, ADR 0006) | Maidenhead square, AA00 to RR99 | the reported locator gives no square |  |
| `rx_lat` | Nullable(Float32) | degrees | centre of rx_grid | -89.5 to 89.5 | rx_grid is NULL |  |
| `rx_lon` | Nullable(Float32) | degrees | centre of rx_grid | -179 to 179 | rx_grid is NULL |  |
| `band` | Int32 |  | IONIS band code, from WsprDaemon's band label (RULE-2) | an amateur-band code, 100 and up |  |  |
| `segment` | Enum: main, eu |  | which of WsprDaemon's two receive segments on 80 m or 60 m the label names: eu for 80eu and 60eu, main for every other label (RULE-2) | main or eu |  |  |
| `rms_level` | Nullable(Float32) | dBm in 1 Hz | noise from the RMS of the quietest 50 ms between transmissions, relative (RULE-5) | -200 to 0 | not measured, or a level no receiver measures |  |
| `c2_level` | Nullable(Float32) | dBm in 1 Hz | noise from the FFT of wsprd's c2 file, relative (RULE-5) | -200 to 0 | not measured, or a level no receiver measures |  |
| `ov` | Nullable(UInt32) |  | times the receiver set its overload flag in the interval (RULE-6) | 0 to 999999999 | negative, or a billion or more: not a count |  |
| `off_grid` | Bool |  | the interval starts on an odd minute (RULE-7) | true or false |  |  |

### Silver rules

| Id | Rule | Covers | Output | Test | Credit | Status |
|---|---|---|---|---|---|---|
| RULE-1 | **silver follows bronze, a day rebuilt whenever bronze replaces it.** As wspr.wsprdaemon_silver RULE-1 (the gap register's wsprdaemon_noise intervals included: a day is built only when the register build it names covers it, not partial): silver reads bronze as it stands at the build, a day is built only when its file reconciles, by the same test (bronze's current count for the file_path equal to row_count and rows_read of its latest load record, rejects empty, and no row's ingested_at after that record's loaded_at) (a day that doesn't is left out and recorded as partial in the gap register, so it is never listening evidence), a day is final once loaded unless a -refetch or -refetch -consensus replaces its file (SOURCE-1, SOURCE-2), and an incremental run rebuilds every day whose bronze rows, load record or gap-register state changed since the run before | wspr.wsprdaemon_noise SOURCE-1, wspr.wsprdaemon_noise SOURCE-2 | order | fixtures: a bronze day replaced by a refetch with one more row changes silver's day by that row; a day not replaced is unchanged; a day the gap register build marks partial or a gap, or doesn't cover, is left out |  | settled |
| RULE-2 | **band from WsprDaemon's label.** The label in metres gives the IONIS band code: 2200 100, 630 101, 160 102, 80 and 80eu 103, 60 and 60eu 104, 40 105, 30 106, 20 107, 17 108, 15 109, 12 110, 10 111, 6 200, 4 201 (none so far), and WsprDaemon's VHF and UHF labels 2 (2 m) 202, 1 (70 cm) 300 and 0 (23 cm) 302: a receiver's noise rows under them fall in the same intervals as its spots at 144.49, 432.30 and 1296.50 MHz (all to 2026-12-11: label 0 with 866 spots at 1296 MHz, 1 with 7,845 at 432 MHz, 2 with 354 at 144 MHz). Every other label names no amateur band and RULE-3 rejects the row. 80eu and 60eu are a second receive segment on the same band, measured at the same time as 80 and 60 (2025-06-01 to 07: 737,442 rows on 80 m and 694,264 on 60 m have both segments in one interval), so segment keeps them apart: a row is (time, rx_sign, rx_id, band, segment), and two segments are never pooled. A spot on 80 m or 60 m is linked by its frequency (wspr.wsprdaemon_silver's segment column): on 80 m below 3,582,000 Hz to main and from it to eu, on 60 m below 5,327,000 Hz to main and from it to eu, the midpoints between the segments' WSPR sub-bands (spots measured 2025-06-01 to 07: 80 m main 3,570,000 to 3,570,200 Hz, eu 3,594,100 to 3,594,200; 60 m main 5,288,700 to 5,288,800, eu 5,366,100 to 5,366,300). Every other band has segment main. A spot whose segment its receiver didn't measure in that interval has no noise, never the other segment's | wspr.wsprdaemon_noise SOURCE-8 | column | fixtures: '0' gives 302, '1' 300, '2' 202, '4' 201; '20' gives 107, segment main; '80eu' gives 103, segment eu; '60eu' gives 104, segment eu; '6' gives 200; '80' and '80eu' in one interval give two rows |  | settled |
| RULE-3 | **reject a label that names no amateur band.** Rejected, counted per label: 8 and 40680400Hz (8 m, outside every amateur band wspr.silver keeps, as wspr.wsprdaemon_silver RULE-9 rejects 40.68 MHz spots), 22 (13.555 MHz, an ISM frequency), the time-station channels (WWV_2_5 to WWV_25, CHU_3, CHU_7, CHU_14, WWVB) and 8_1 and 8_2, which name no band (SOURCE-8). None can be a WSPR opportunity | wspr.wsprdaemon_noise SOURCE-8 | reject | fixtures: '22' rejected; 'WWV_10' rejected; '40680400Hz' rejected; '8_1' rejected; '20' kept |  | settled |
| RULE-4 | **the receivers the spot table rejects are rejected here too.** A site name with no letter is rejected, as wspr.wsprdaemon_silver RULE-6 rejects the spots of such a receiver: its decodes are never in silver, so its noise rows must never make a trial that reads as not decoded. None is in the noise table so far (to 2026-12-11) | wspr.wsprdaemon_raw SOURCE-14 | reject | fixtures: site '0' rejected; site 'AC0G/B1A' kept |  | settled |
| RULE-5 | **a level no receiver measures is unknown; the row is kept.** rms_level and c2_level are carried as measured where inside -200..0 dBm in 1 Hz, and NULL for -999.9 (not measured) or any other level outside it (SOURCE-4). The row stays: the receiver was listening even when a level is unknown. Both levels are kept, side by side; neither is ever added to an SNR (D6) | wspr.wsprdaemon_noise SOURCE-4 | column | fixtures: c2_level -999.9 gives NULL and the row kept; rms_level 2,163 gives NULL; rms_level -9.9e11 gives NULL; rms_level -148.2 kept | noise rules: Gwyn Griffiths G3ZIL | settled |
| RULE-6 | **an overload count too large for two minutes is unknown.** ov is carried where 0 or more and under a billion, and NULL otherwise: from a billion up is a saturated counter (SOURCE-9), and a negative value (none so far, but bronze's Int32 could hold one) is no count either | wspr.wsprdaemon_noise SOURCE-9 | column | fixtures: ov 2,147,483,647 gives NULL; ov -1 gives NULL; ov 3 kept |  | settled |
| RULE-7 | **an interval starting on an odd minute, flagged.** off_grid is set where time is an odd minute (SOURCE-5). The row is kept; the opportunity table matches it, like any row, to the transmission windows its two-minute interval overlaps | wspr.wsprdaemon_noise SOURCE-5 | flag | fixtures: 12:03 flagged; 12:04 not |  | settled |
| RULE-8 | **the receiver's square, where the locator gives one.** rx_loc, compared case-insensitively: a Maidenhead locator of 4 or 6 characters gives its first four, upper-case; a 5-character one gives its first four if they are a Maidenhead field and square (FN30h gives FN30); anything else, empty included, gives NULL, an unknown location (ADR 0006). The row is kept | wspr.wsprdaemon_noise SOURCE-6 | column | fixtures: 'fn42ab' gives 'FN42'; 'FN30h' gives 'FN30'; '' gives NULL and the row kept; 'SZ42' gives NULL |  | settled |
| RULE-9 | **no noise is no observation.** Days and hours with no noise at all (SOURCE-7), the whole of 2024-10 among them (SOURCE-3), are gaps in the source. The gap register (D16) records them; missing noise is never evidence that a receiver was listening, so the opportunity table makes no trial there | wspr.wsprdaemon_noise SOURCE-3, wspr.wsprdaemon_noise SOURCE-7 | keep | check: every hour with no noise rows in the bronze being built is a gap in the gap register, and no opportunity row falls in one (SOURCE-7's list holds for the snapshot it was measured on) |  | settled |

### Freshness

- **Expected lag:** as wspr.wsprdaemon_noise (8 days), plus the curation run
- **Check:** the newest day the build processed (by its build record, so a day with no surviving rows counts) equals the newest bronze day whose load record reconciles and that the gap register build it names covers and doesn't mark partial (RULE-1); a newer day left out is in the gap register as partial

### Reconciliation

- Against **wspr.wsprdaemon_noise:** on every day built (its load record reconciles, RULE-1), silver rows plus rejected rows (per rule) equal bronze rows, by bronze's key (time, site, receiver, band label): each bronze row is in silver or in exactly one rule's rejects. A day left out is counted apart, with its bronze rows, as partial in the gap register

### Published

Not published.

## `wspr.wsprdaemon_silver`

**Layer:** silver · **Status:** planned · **Changed in:** 6.0.0

Every WsprDaemon spot from wspr.wsprdaemon_raw that's a real observation, one row per receiver's decode, cleaned and flagged but never aggregated. Not built yet. A WsprDaemon site runs several receivers under one callsign, so a row is keyed on the receiver (rx_id), never the callsign alone. WsprDaemon's own fields the model needs (dt, both noise measures, the decoder figures, the overload count) are kept per spot. Its minute 0-9 spots stay here, tagged by this table, and never enter wspr.bronze or wspr.silver (D8). FST4W is its own set of modes, never pooled into WSPR-2. It joins wspr.silver by the WSPR/WsprDaemon join (wspr.wsprdaemon_link), and links to wspr.wsprdaemon_noise_silver by (rx_sign, rx_id).

### Planned (not built yet)

The fix package builds to this:

- one row per bronze spot that passes the rejects; aggregation happens only in gold
- rules applied in the order listed under rules: inputs, then the source-specific columns (computed for every bronze row, so each reject record carries them), then the rejects, the name rules (source-specific first, then wspr.silver's), then the other rejects, then geometry and unknowns
- every reject counted per rule and per defect; bronze rows = silver rows + rejected rows
- locators (ADR 0006): tx_grid and rx_grid are the 4-character squares all propagation reads; work that tells stations apart inside a square reads the reported locator from bronze
- never SNR plus noise: snr and the noise levels are carried side by side, each in its own units
- a rejected spot is recorded with bronze's key, the rule that rejected it and the trial it belongs to, from the source-specific columns: time, cycle, rx_sign, rx_id, tx_call (RULE-4), band and segment (RULE-3), and code, mode and mode_ambiguous (RULE-2; mode NULL where the code names none). It still shows its receiver heard a transmission, so the opportunity table reads every trial that record can belong to, and no accepted spot decoded, as unknown, never as not decoded (an accepted decode of the trial, <G3ABC> rejected beside G3ABC kept, makes it decoded): with no mode, or a start minute no mode it can mean starts on (an off-grid reject, RULE-5), every mode of that transmitter, receiver, band, segment and the cycle holding that minute; with mode_ambiguous, whatever made it so (code 1 before 2023-01-16 or SOURCE-21, or both), every mode that can start at that minute, whatever the code says; the no-mode reading applies only where this one gives no mode. An accepted mode_ambiguous spot is kept for matching the two sources by its coded mode, but decodes no trial, as wspr.silver keeps ambiguous rows out of confirmed trials: every mode that can start at its minute, the coded one included, is unknown for that transmitter, receiver, band and segment unless an accepted spot without mode_ambiguous decoded it

### Derived from

- Tables: `wspr.wsprdaemon_raw`, `wspr.wsprdaemon_ingest_log`, `wspr.balloon_list`, `data_mgmt.gap_register`

**Reproducible:** yes; rebuilt from wspr.wsprdaemon_raw, its load records (which days are built, RULE-1) and the frozen version of the balloon list wspr.silver's RULE-8 names, the same version for both tables in one build

### Writer

one curation program, built to these rules, from bronze only, the same program as wspr.silver

### Consumers

| Consumer | Use |
|---|---|
| wspr.wsprdaemon_link | WsprDaemon's per-spot fields attached to the one WSPR row (D4) |
| wspr.silver | the singleton flag only (wspr.silver RULE-19): a WsprDaemon-only decode by a second receiver clears it |
| wspr.opportunity | the decodes and rejects of each WsprDaemon receiver (D5), with the noise table |
| wspr.transmission_evidence | every accepted decode, by site name, as on-air evidence |
| IONIS model training (V28) | through the join and the opportunity table (E2), never directly; the geometry by wspr.path_geometry, the time-dependent features computed by E2 |

### Storage

MergeTree, partitioned by `toYYYYMM(time)`, ordered by `(time, rx_sign, rx_id, tx_sign, wd_band)`. Reject records in wspr.wsprdaemon_silver_rejects, one per rejected bronze row, never in the table: bronze's key (time, rx_sign, rx_id, tx_sign, wd_band), the first rule that rejected it and its defects (every defect of a RULE-7 or RULE-8 reject, comma-separated), and the trial columns cycle, tx_call, band, segment, code, mode and mode_ambiguous; MergeTree, partitioned by toYYYYMM(time), ordered by (rule, time, rx_sign, rx_id, tx_sign, wd_band). Both tables' DDL: scripts/silver/wspr.wsprdaemon_silver/ddl.sql

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `spot_id` | UInt64 |  | WsprDaemon's spot id, as wspr.wsprdaemon_raw computes it (its id): the upstream identifier, a 64-bit hash, so not a key | as computed; never relied on to be unique |  |  |
| `time` | DateTime | UTC | start of the transmission window | on the mode's minute grid (RULE-5) |  |  |
| `cycle` | DateTime | UTC | the 2-minute cycle the transmission starts in (time rounded down to an even minute) | an even minute |  |  |
| `code` | Int8 |  | the mode as WsprDaemon coded it, kept signed (wspr.wsprdaemon_raw code) | the codes wspr.wsprdaemon_raw lists |  |  |
| `mode` | Enum: WSPR-2, WSPR-15, FST4W-120, FST4W-300, FST4W-900, FST4W-1800 |  | the mode, from code by the row's day (RULE-2) | one of the six |  |  |
| `mode_ambiguous` | Bool |  | code 1 before 2023-01-16, which also covered FST4W-120 and -900, as wspr.silver sets it; or a code the decoder's fields disagree with (SOURCE-21) (RULE-2) | true or false |  |  |
| `version` | Nullable(String) |  | the reporting software's version, whole, as WsprDaemon serves it | free text | not served (every row to 2025-01-08, most after) |  |
| `decoder_generation` | Nullable(String) |  | WsprDaemon's major.minor version and the decoder side its mode gives, by RULE-16 (wspr.silver RULE-21's mapping, D22) | wd-M.m/side (wd-3.3/wspr, wd-4.0/fst4w), or unknown | never NULL: unknown is explicit |  |
| `tx_sign` | String |  | the transmitter exactly as WsprDaemon served it, brackets included: part of bronze's key, kept so every silver row traces to one bronze row | as served |  |  |
| `wd_band` | Int16 |  | WsprDaemon's band exactly as served (bronze band): part of bronze's key, never read for the band (RULE-3) | as served |  |  |
| `tx_call` | String |  | transmitting station: tx_sign without enclosing angle brackets (RULE-4) | RULE-4; passes RULE-6 |  |  |
| `tx_hashed` | Bool |  | tx_sign was served in angle brackets: the callsign was resolved from a 15-bit hash, so a hash collision can name the wrong station. The square is in the message itself, so propagation is unaffected; station identity (D17) reads this (RULE-4) | true or false |  |  |
| `rx_sign` | String |  | the receiving site's name as WsprDaemon serves it, case and suffix kept (AC0G/B1A, w7wkr-2); with rx_id it names the receiver (RULE-6) | kept as served; passes RULE-6 |  |  |
| `rx_id` | String |  | WsprDaemon's receiver id at the site, as served (case kept) | present |  |  |
| `tx_grid` | FixedString(4) |  | transmitter's 4-character square, upper-case; for propagation (RULE-7, ADR 0006) | Maidenhead square, AA00 to RR99 |  |  |
| `rx_grid` | FixedString(4) |  | receiver's 4-character square, upper-case; for propagation (RULE-7, ADR 0006) | Maidenhead square, AA00 to RR99 |  |  |
| `band` | Int32 |  | IONIS band code, from frequency (RULE-3) | an amateur-band code, 100 and up |  |  |
| `frequency_hz` | UInt64 | Hz | received frequency | inside the band |  |  |
| `segment` | Enum: main, eu |  | the noise table's receive segment this spot's frequency falls in, on 80 m and 60 m (RULE-3) | main or eu; main on every other band |  |  |
| `snr` | Int8 | dB in 2500 Hz | signal-to-noise ratio | -50 to +50 |  |  |
| `power_dbm` | Int8 | dBm | transmit power as the message encodes it | 0 to 60 |  |  |
| `drift` | Nullable(Int8) | Hz per minute | drift as decoded (RULE-12) | -4 to +4 | an FST4W spot's placeholder 0: its decoder reports no drift |  |
| `dt` | Float32 | seconds | time offset of the decode | -10 to +10 |  |  |
| `c2_noise` | Nullable(Float32) | dBm in 1 Hz | noise from the FFT of wsprd's c2 file, relative: its absolute level depends on the receiver's calibration (RULE-11) | -200 to 0 | not measured, or a value no receiver measures |  |
| `rms_noise` | Nullable(Float32) | dBm in 1 Hz | noise from the RMS of the quietest 50 ms between transmissions, relative as c2_noise (RULE-11) | -200 to 0 | not measured, or a value no receiver measures |  |
| `sync_quality` | Nullable(UInt16) |  | decoder sync quality (RULE-12) | 0 to 10000 | out of range as served, or a WSPR spot's placeholder 0 |  |
| `decode_cycles` | Nullable(UInt32) |  | decoder cycles (RULE-12) | under 100000 | out of range as served, or an FST4W spot's placeholder 0 |  |
| `blocksize` | Nullable(UInt16) |  | decoder block size (RULE-12) | 0 to 4 | out of range as served, or an FST4W spot's placeholder 0 |  |
| `metric` | Int32 |  | WsprDaemon's metric field, as served; its meaning depends on WsprDaemon's version and the mode, so it is read only with them (RULE-12) | as served |  |  |
| `osd_decode` | Nullable(UInt8) |  | 1 if decoded by ordered-statistics decoding (RULE-12) | 0 or 1 | out of range as served, or an FST4W spot's placeholder 0 |  |
| `nhardmin` | Nullable(UInt16) |  | hard errors in the decode (RULE-12) | 0 to 200 | out of range as served |  |
| `ipass` | Nullable(UInt8) |  | decoder pass (RULE-12) | 0 to 3 | out of range as served, or an FST4W spot's placeholder 0 |  |
| `jitter` | Nullable(Int16) | Hz | frequency jitter (RULE-12) | -100 to +100 | out of range as served, or an FST4W spot's placeholder 0 |  |
| `ov_count` | Nullable(UInt32) |  | times the receiver set its overload flag in the two-minute interval (RULE-12) | under 1e9 | a billion or more: a counter, not a count |  |
| `proxy_upload` | Nullable(UInt8) |  | 1 if uploaded by proxy (RULE-12) | 0 or 1 | out of range as served |  |
| `path_class` | Enum: same_square, short, long_possible |  | how the spot may have travelled (RULE-10) | one of the three |  |  |

### Silver rules

| Id | Rule | Covers | Output | Test | Credit | Status |
|---|---|---|---|---|---|---|
| RULE-1 | **silver follows bronze, a day rebuilt whenever bronze replaces it.** Silver reads wspr.wsprdaemon_raw as it stands at the build and never patches a spot bronze lacks. A day is built only when the gap register build it names covers it and marks it observed for wsprdaemon_spots (data_mgmt.gap_register RULE-3, which also checks the kept file itself), and a change in that state rebuilds the day. A day is built only when its file reconciles: bronze's current row count for that file_path equals both row_count and rows_read of its latest record in wspr.wsprdaemon_ingest_log, whose rejects is empty, as the bronze checks' first check tests, and no bronze row of that file is newer than that record (no ingested_at after its loaded_at: the loader inserts the rows, then writes the record), so rows a refetch left behind after an interrupted load, newer than the stale record, never reconcile; a day without one (a failed or partial load) is left out and recorded as partial in the gap register (D16), so its missing spots are unknown, never not decoded. A day is loaded once it is 8 days old and is then final, unless a later -refetch or -refetch -consensus replaces its file (SOURCE-8, SOURCE-10): an incremental run rebuilds every day whose bronze rows or load record changed since the run before (a day whose load record now reconciles is built, one that no longer does is taken out), and a full rebuild reads every day. The same run recomputes wspr.silver's singleton flags for those days (its RULE-19). A new version of the balloon list (RULE-6) reaches every day without any bronze change, so it is applied by a full rebuild of this table and wspr.silver together, never an incremental run | wspr.wsprdaemon_raw SOURCE-8, wspr.wsprdaemon_raw SOURCE-10 | order | fixtures: a bronze day replaced by a refetch with one more spot changes silver's day by that spot's key; a day not replaced is unchanged by key and value; a new balloon-list version run incrementally is refused; a day whose load record doesn't reconcile is left out; a day the gap register build marks partial or a gap, or doesn't cover, is left out |  | settled |
| RULE-2 | **mode from code by the row's day.** code is kept signed and read by the numbering of the row's UTC day (SOURCE-11). To 2025-01-08, WSPRnet's: 0 and 1 WSPR-2, 2 WSPR-15, 3 FST4W-120, 4 FST4W-300, 5 FST4W-900, 8 FST4W-1800. From 2025-01-09, WsprDaemon's: 2 WSPR-2, 1 WSPR-2 to 2026-02-23, 0 WSPR-2 from 2026-04-19 to 05-14, 3 FST4W-120; 4, 5 and 8 keep their old meanings to 2025-04-08; 6, 16 and 31 are FST4W-300, -900 and -1800 from 2025-01-19. Any other code on a day, -1 among them, names no mode, and RULE-5 rejects the row. mode_ambiguous is true for code 1 before 2023-01-16, exactly as wspr.silver's RULE-3 sets it, so the two tables give one transmission the same mode and the singleton and the join match them (wspr.silver RULE-19). At :15 or :45 such a spot can only be FST4W-900 (72 spots, SOURCE-7): RULE-12 cleans it so; its reject record matches as every mode_ambiguous one does (the reject contract above), and mode stays as wspr.silver gives it. mode_ambiguous is true too where the decoder's fields, as served, have the other decoder's shape (SOURCE-21): an FST4W spot with sync_quality 0 and ipass 1 to 3, a WSPR spot with sync_quality 1 to 10,000 and ipass 0 (a value RULE-12 makes unknown is no evidence) (35,834 of 26,783,914 in 2025-06-01 to 14); mode stays as coded. Never the old numbering after 2025-01-08: it would read about a billion WSPR-2 spots as WSPR-15. FST4W rows are their own modes, never counted as WSPR-2 (D19; Gwyn Griffiths G3ZIL) | wspr.wsprdaemon_raw SOURCE-11, wspr.wsprdaemon_raw SOURCE-21 | column | fixtures: code 2 on 2024-12-01 is WSPR-15, on 2025-06-01 WSPR-2; code 16 on 2025-06-01 is FST4W-900; code 5 on 2025-03-01 FST4W-900, on 2025-06-01 no mode; code 1 on 2023-01-15 ambiguous WSPR-2, at :45 too, as wspr.silver; code 1 on 2026-03-01 no mode; code 16 with sync_quality 0 and ipass 1 FST4W-900 and ambiguous; code 2 in 2025 with sync_quality 50 and ipass 0 WSPR-2 and ambiguous | FST4W kept apart: Gwyn Griffiths G3ZIL | settled |
| RULE-3 | **band from frequency, never from band or band_m.** band is computed from frequency by the band function wspr.bronze uses, on both sides of 2025-05-04 (SOURCE-12): WsprDaemon's band and band_m are never read, so the ambiguous 10 and 40 after that date can't mislead. frequency_hz is bronze's frequency (Hz, from frequency_mhz). segment names the noise table's receive segment (wspr.wsprdaemon_noise_silver RULE-2): on 80 m eu from 3,582,000 Hz and main below it, on 60 m eu from 5,327,000 Hz and main below it, main on every other band. A spot is linked to noise of its own segment only, never the other's | wspr.wsprdaemon_raw SOURCE-12 | column | fixtures: band 40 at 7,040,100 Hz on 2025-06-01 is 40 m; band 10 at 10,140,200 Hz on 2025-06-01 is 30 m; 3,570,100 Hz is 80 m main and 3,594,100 Hz 80 m eu; 5,288,700 Hz is 60 m main and 5,366,200 Hz 60 m eu; 3,581,999 Hz main and 3,582,000 Hz eu; 5,326,999 Hz main and 5,327,000 Hz eu |  | settled |
| RULE-4 | **a bracketed transmitter is the callsign inside the brackets.** WsprDaemon serves a hashed-callsign decode with the callsign in angle brackets (SOURCE-19); WSPRnet holds the same spot without them. tx_call is tx_sign with one enclosing pair of < and > removed, and otherwise tx_sign as served, before any reject, so every reject record carries it. tx_hashed is true where the brackets were removed: the callsign came from a hash, which can collide, so station identity (D17) needs to know; nothing else reads it. RULE-6 then judges tx_call | wspr.wsprdaemon_raw SOURCE-19 | column | fixtures: '<HB9BPG>' gives tx_call 'HB9BPG' and tx_hashed true; 'G3ABC' unchanged, tx_hashed false; '<>' gives '' (then rejected by RULE-6) |  | settled |
| RULE-5 | **reject a time off the mode's grid, or a code that names no mode.** Rejected when RULE-2 gives no mode, or the minute is off that mode's grid: even minutes for WSPR-2 and FST4W-120, every 5 for FST4W-300, every 15 for WSPR-15 and FST4W-900, every 30 for FST4W-1800. An ambiguous code 1 before 2023-01-16 fits even minutes or :15 and :45, as wspr.silver's RULE-5. Counted per defect: off the grid, and no mode | wspr.wsprdaemon_raw SOURCE-7 | reject | fixtures: WSPR-2 at :03 rejected; code -1 at :04 rejected; FST4W-300 at :05 kept; ambiguous code 1 at :45 kept |  | settled |
| RULE-6 | **reject names that aren't stations; the transmitter judged as wspr.silver judges it.** The source-specific rule first: rx_sign is WsprDaemon's own site name (SOURCE-20), kept as served, and with rx_id it names the receiver; it never goes through wspr.silver's RULE-6, whose WSPRnet shape would reject 23.9 million real spots. Only an rx_sign with no letter is rejected (SOURCE-14's '0' and 319 more such names, 2,652 rows). Then the global rules, applied exactly as wspr.silver words them and never copied: tx_call (RULE-4) by its RULE-7, and telemetry and the frozen balloon list by its RULE-8. Mapping a site name to the reporter name WSPRnet shows is the join's (D4), not this table's | wspr.wsprdaemon_raw SOURCE-14, wspr.wsprdaemon_raw SOURCE-20 | reject | fixtures: rx_sign '0' and '-999' rejected; rx_sign 'w7wkr-2' and 'AB4EJ-RX888' kept as served; tx_call 'Q12ABC' rejected; '<X>' stripped to 'X' rejected; tx_call 'G3ABC/MM' kept | telemetry and the balloon list: wspr.rocks (Phil VK7JJ) | settled |
| RULE-7 | **reject an invalid locator at either end; keep the 4-character square.** tx_loc and rx_loc, compared case-insensitively, must each be a Maidenhead locator of 4 characters ([A-R][A-R][0-9][0-9]) or 6 (plus [A-X][A-X]), as wspr.silver RULE-9. tx_grid and rx_grid are the first four, upper-case (ADR 0006). Counted per end | wspr.wsprdaemon_raw SOURCE-3, wspr.wsprdaemon_raw SOURCE-16 | reject | fixtures: tx_loc 'IO9' rejected; rx_loc 'SZ42' rejected; rx_loc 'fn42ab' kept as 'FN42' |  | settled |
| RULE-8 | **reject impossible SNR, power, drift and time offset.** Rejected when snr is outside -50..+50 or power outside 0..60 dBm (SOURCE-5), or drift outside -4..+4 Hz a minute or dt outside -10..+10 s (SOURCE-13): not a valid decode. Counted per defect. Judged on the served values, before RULE-12 makes an FST4W drift unknown | wspr.wsprdaemon_raw SOURCE-5, wspr.wsprdaemon_raw SOURCE-13 | reject | fixtures: snr 51 rejected; power -1 rejected; drift -5 rejected; dt 12.5 rejected; snr -50, power 60, drift 4 and dt -10 kept |  | settled |
| RULE-9 | **reject a frequency outside every amateur band.** Rejected when RULE-3's band is outside every amateur band (code below 100), as wspr.silver RULE-11: 13.555 MHz (an ISM frequency, 1,806,852 rows) and 40.68 MHz among them, so both inputs of the join hold the same bands | wspr.wsprdaemon_raw SOURCE-4 | reject | fixtures: 13,555,400 Hz rejected; 40,680,400 Hz rejected; 14,097,100 Hz kept |  | settled |
| RULE-10 | **the path class from the squares, never served coordinates.** Served latitudes, longitudes, vertex, distance and bearings are never carried: -999 (SOURCE-1) and values out of range (SOURCE-16) are both common. A path's geometry is wspr.path_geometry's, from tx_grid and rx_grid (its RULE-2), so a path has one geometry whichever table it comes from; values that depend on the time as well are computed by the extract (E2), as wspr.silver RULE-13 says. path_class is computed here exactly as wspr.silver RULE-13 says | wspr.wsprdaemon_raw SOURCE-1, wspr.wsprdaemon_raw SOURCE-16 | column | fixtures: rx_lat -999 served, joined to wspr.path_geometry, gives FN42's centre (42.5) and the squares' distance; a served position out of range is ignored; the same square gives same_square and azimuth NULL |  | settled |
| RULE-11 | **noise that wasn't measured, or that no receiver measures, is unknown.** c2_noise and rms_noise are carried as served where inside -200..0 dBm in 1 Hz, and NULL for -999 (not measured, SOURCE-2) or any other value outside it (SOURCE-17). They are relative levels, each receiver's own calibration, and never added to snr (D6) | wspr.wsprdaemon_raw SOURCE-2, wspr.wsprdaemon_raw SOURCE-17 | column | fixtures: c2_noise -999 gives NULL; rms_noise 2,200 gives NULL; c2_noise -151.5 kept |  | settled |
| RULE-12 | **decoder figures out of range, or not reported by the row's decoder, are unknown.** Every decoder field WsprDaemon serves is kept per spot (D19). A value outside the range its bronze column gives is NULL, an unknown, never a value: sync_quality above 10,000, decode_cycles 100,000 or more, blocksize above 4, osd_decode above 1, nhardmin above 200, ipass above 3, jitter outside -100..+100, proxy_upload above 1, ov_count a billion or more (SOURCE-18; jitter and proxy_upload have held none so far). A field the row's decoder doesn't report holds a placeholder 0, which is NULL too, by RULE-2's mode (a non-zero value is kept): on an FST4W spot a 0 in drift, ipass, blocksize, decode_cycles, jitter or osd_decode (WsprDaemon fills them with 0: in 2025-06-01 to 14, ipass, blocksize and decode_cycles are 0 on 2,766,609 of 2,801,408 FST4W spots and drift on 2,797,442), and on a WSPR spot a 0 in sync_quality (0 on 23,981,471 of 23,982,506). An ambiguous code 1 before 2023-01-16 at :15 or :45 can only be FST4W-900 (RULE-2) and is cleaned as FST4W; any other mode_ambiguous spot's decoder can't be told, and its zeros are kept as served. The range checks above apply to every row first, whatever its mode. metric is carried as served and silver never reads it: what WsprDaemon puts there has changed with its version and the mode (a decoder score in some, another figure in others, and a new scale with 4.0, SOURCE-13), so a reader takes it only with version and mode, never compares it across them, and treats it as unknown where version is NULL | wspr.wsprdaemon_raw SOURCE-18 | column | fixtures: ov_count 2,147,483,646 gives NULL; ipass 80 gives NULL; ipass 2 kept; metric -378,000 kept; an FST4W spot's zero drift, ipass, blocksize, decode_cycles, jitter and osd_decode give NULL and its sync_quality is kept; a WSPR spot's zero sync_quality gives NULL; an ambiguous code 1 at :45 with zero ipass gives NULL; a code 16 spot with sync_quality 0 and ipass 1 (SOURCE-21) keeps both |  | settled |
| RULE-13 | **a spot is one receiver's decode, keyed on the receiver.** A site's receivers each report what they decode, so rows equal on (time, rx_sign, tx_sign, wd_band) are different receivers, never duplicates. A silver row keeps bronze's key, (time, rx_sign, rx_id, tx_sign, wd_band), unique as served (SOURCE-6), so every row traces to one bronze row and the silver checks hold that key unique. The cleaned values can coincide where bronze's don't: <G3ABC> and G3ABC at one receiver and time give one tx_call (339 such rows in 2025-06-01 to 07). Both rows are kept; neither is a duplicate of the other here, and a figure that wants one decode per station or per transmission chooses by a stated rule (the join's, D4). (rx_sign, rx_id) is the noise table's (site, receiver), matched exactly, case kept: a spot is linked only to its own receiver's noise (M5) | wspr.wsprdaemon_raw SOURCE-6 | keep | fixtures: two receivers of one site decoding one transmission give two rows; <G3ABC> and G3ABC at one receiver and time give two rows with one tx_call; bronze's key is unique over a built day |  | settled |
| RULE-14 | **the 2024-05-11 receiver step carried as it is.** Distinct receivers per day fall by about half from 2024-05-11. Silver neither fills nor smooths it; the silver checks show the step in receivers per day, and a figure across the date states it | wspr.wsprdaemon_raw SOURCE-9 | keep | check: distinct receivers per day, averaged over the 14 days from 2024-05-11 against the 14 before, by spot time: silver's ratio under 0.6 and within 1% of bronze's (wspr.wsprdaemon_silver.sql check 5) |  | settled |
| RULE-15 | **no spots is no observation.** Days and hours with no spots (SOURCE-15) are gaps in the source. The gap register (D16) records them, and the opportunity table makes no trial there: unknown, never not decoded. Gaps come from the reconciled bronze being built, so an hour a refetch fills stops being one | wspr.wsprdaemon_raw SOURCE-15 | keep | check: every hour with no spots in the bronze being built is a gap in the gap register, and no opportunity row falls in one (SOURCE-15's list holds for the snapshot it was measured on) |  | settled |
| RULE-16 | **decoder generation from WsprDaemon's version and the mode, unknown kept as a value.** decoder_generation is wspr.silver RULE-21's generation, from WsprDaemon's own version forms: a version that starts with M.m, with or without WD_ (3.2.3, 3.3.2-2110, WD_3.3.2-2315, 4.0), gives wd-M.m; then '/' and the decoder side from the mode, as RULE-21 (wspr, fst4w, mixed where mode_ambiguous). A NULL or unmatched version gives 'unknown': every row to 2025-01-08, when WsprDaemon served none (SOURCE-11), and 85.6% of the table in all (measured 2026-12-26). It is a column value only, never a reject. The implementation is the same ionis_decoder_ functions (src/57-decoder_generation.sql, src 'wd') | wspr.wsprdaemon_raw SOURCE-11 | column | fixtures: 3.3.2-2110 WSPR-2 gives wd-3.3/wspr; WD_3.3.2-2315 gives wd-3.3/wspr; a code-1 row before 2023-01-16 gives mixed once a version is set; a NULL version before 2025-01-09 is in silver with unknown |  | settled |

### Freshness

- **Expected lag:** as wspr.wsprdaemon_raw (8 days), plus the curation run
- **Check:** the newest day the build processed (by its build record, so a day with no surviving rows counts) equals the newest bronze day whose load record reconciles and that the gap register build it names covers and doesn't mark partial (RULE-1); a newer day left out is in the gap register as partial

### Reconciliation

- Against **wspr.wsprdaemon_raw:** on every day built (its load record reconciles, RULE-1), silver rows plus rejected rows (per rule) equal bronze rows, by bronze's key (time, rx_sign, rx_id, tx_sign, wd_band), which silver keeps (RULE-13), never by spot_id, a 64-bit hash that 4 billion rows may repeat: each bronze row is in silver or in exactly one rule's rejects, the first rule in order that rejects it. A day left out is counted apart, with its bronze rows, as partial in the gap register

### Published

Not published.

## `wspr.gold_continuous`

**Layer:** gold · **Status:** retired · **Changed in:** 1.0.0

A 10-million-spot WSPR training sample from an earlier model phase, drawn from wspr.bronze with inverse-frequency weighting over sunspot number and latitude. Kept so the models trained on it stay reproducible; nothing current reads it.

### Derived from

- Tables: `wspr.bronze`, `solar.bronze (retired)`

**Reproducible:** no; its solar input is retired

### Writer

none (retired)

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `populate_continuous.sh` | IONIS-AI/ionis-core | wspr.bronze, the former solar.bronze | no |

### Consumers

| Consumer | Use |
|---|---|
| none | earlier model phases; nothing has read it since 2026-09 |

### Storage

MergeTree, partitioned by `none`, ordered by `(band, cityHash64(tx_grid, rx_grid))`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `snr` | Int8 | dB | SNR of the spot | -50 to +50 |  |  |
| `distance` | UInt32 | km | short-path distance | 1 to 20038 |  |  |
| `band` | Int32 |  | IONIS band code | 102-111 |  |  |
| `hour` | UInt8 | UTC | hour of day | 0-23 |  |  |
| `month` | UInt8 |  | month | 1-12 |  |  |
| `azimuth` | UInt16 | degrees | short-path bearing | 0 to 360 |  |  |
| `tx_grid` | String |  | transmitter's Maidenhead locator | 4 or 6 characters |  |  |
| `rx_grid` | String |  | receiver's Maidenhead locator | 4 or 6 characters |  |  |
| `ssn` | Float32 |  | sunspot number | 0 to 600 |  |  |
| `sfi` | Float32 | solar flux units | 10.7 cm solar flux | 50 to 400 | 0 means the solar join missed |  |
| `kp` | Float32 |  | planetary Kp | 0 to 9 |  |  |
| `midpoint_lat` | Float32 | degrees | mean latitude of the two grid centres | -90 to +90 |  |  |
| `sampling_weight` | Float32 |  | 1 / sqrt(density(ssn, latitude)) | finite and positive |  |  |
| `sfi_dist_interact` | Float32 |  | sfi × log10(distance) | as the formula |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | invalid grids passed into the sample | 3,232 | and from them midpoint_lat beyond ±90 (833 rows) | none; retired |
| OURS-2 | a missed solar join becomes sfi 0 | 47,910 |  | none; retired |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | sfi outside 50-400 | sfi | 10,922 | none; retired |

### Freshness

- **Expected lag:** none (retired)
- **Check:** none

### Reconciliation


### Published

Not published.

## `wspr.gold_stratified`

**Layer:** gold · **Status:** retired · **Changed in:** 1.0.0

A 10-million-spot WSPR training sample from an earlier model phase, drawn from wspr.bronze, 2 million spots from each sunspot-number quintile. Kept so the models trained on it stay reproducible; nothing current reads it.

### Derived from

- Tables: `wspr.bronze`, `solar.bronze (retired)`

**Reproducible:** no; its solar input is retired

### Writer

none (retired)

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `populate_stratified.sh` | IONIS-AI/ionis-core | wspr.bronze, the former solar.bronze | no |

### Consumers

| Consumer | Use |
|---|---|
| none | earlier model phases; nothing has read it since 2026-09 |

### Storage

MergeTree, partitioned by `none`, ordered by `(ssn_quintile, band, cityHash64(tx_grid, rx_grid))`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `snr` | Int8 | dB | SNR of the spot | -50 to +50 |  |  |
| `distance` | UInt32 | km | short-path distance | 1 to 20038 |  |  |
| `band` | Int32 |  | IONIS band code | 102-111 |  |  |
| `hour` | UInt8 | UTC | hour of day | 0-23 |  |  |
| `month` | UInt8 |  | month | 1-12 |  |  |
| `azimuth` | UInt16 | degrees | short-path bearing | 0 to 360 |  |  |
| `tx_grid` | String |  | transmitter's Maidenhead locator | 4 or 6 characters |  |  |
| `rx_grid` | String |  | receiver's Maidenhead locator | 4 or 6 characters |  |  |
| `ssn` | Float32 |  | sunspot number | 0 to 600 |  |  |
| `sfi` | Float32 | solar flux units | 10.7 cm solar flux | 50 to 400 | 0 means the solar join missed |  |
| `kp` | Float32 |  | planetary Kp | 0 to 9 |  |  |
| `ssn_quintile` | UInt8 |  | sunspot-number quintile the spot was drawn from | 1-5 |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | invalid grids passed into the sample | 190 |  | none; retired |
| OURS-2 | a missed solar join becomes sfi 0 | 24,665 |  | none; retired |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | sfi outside 50-400 | sfi | 2,559 | none; retired |

### Freshness

- **Expected lag:** none (retired)
- **Check:** none

### Reconciliation


### Published

Not published.

## `wspr.gold_v6`

**Layer:** gold · **Status:** retired · **Changed in:** 1.0.0

wspr.gold_continuous plus a Kp penalty term, the training sample of an earlier model phase (phase 6). Kept so the models trained on it stay reproducible; nothing current reads it.

### Derived from

- Tables: `wspr.bronze`, `solar.bronze (retired)`

**Reproducible:** no; its solar input is retired

### Writer

none (retired)

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `populate_v6_clean.sh` | IONIS-AI/ionis-core | wspr.bronze, the former solar.bronze | no |

### Consumers

| Consumer | Use |
|---|---|
| none | earlier model phases; nothing has read it since 2026-09 |

### Storage

MergeTree, partitioned by `none`, ordered by `(band, cityHash64(tx_grid, rx_grid))`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `snr` | Int8 | dB | SNR of the spot | -50 to +50 |  |  |
| `distance` | UInt32 | km | short-path distance | 1 to 20038 |  |  |
| `band` | Int32 |  | IONIS band code | 102-111 |  |  |
| `hour` | UInt8 | UTC | hour of day | 0-23 |  |  |
| `month` | UInt8 |  | month | 1-12 |  |  |
| `azimuth` | UInt16 | degrees | short-path bearing | 0 to 360 |  |  |
| `tx_grid` | String |  | transmitter's Maidenhead locator | 4 or 6 characters |  |  |
| `rx_grid` | String |  | receiver's Maidenhead locator | 4 or 6 characters |  |  |
| `ssn` | Float32 |  | sunspot number | 0 to 600 |  |  |
| `sfi` | Float32 | solar flux units | 10.7 cm solar flux | 50 to 400 | 0 means the solar join missed |  |
| `kp` | Float32 |  | planetary Kp | 0 to 9 |  |  |
| `midpoint_lat` | Float32 | degrees | mean latitude of the two grid centres | -90 to +90 |  |  |
| `sampling_weight` | Float32 |  | 1 / sqrt(density(ssn, latitude)) | finite and positive |  |  |
| `sfi_dist_interact` | Float32 |  | sfi × log10(distance) | as the formula |  |  |
| `kp_penalty` | Float32 |  | 1 - kp / 9 | as the formula |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | invalid grids passed into the sample | 3,232 | and from them midpoint_lat beyond ±90 (833 rows) | none; retired |
| OURS-2 | a missed solar join becomes sfi 0 | 47,910 |  | none; retired |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | sfi outside 50-400 | sfi | 10,922 | none; retired |

### Freshness

- **Expected lag:** none (retired)
- **Check:** none

### Reconciliation


### Published

Not published.

## `wspr.live_conditions`

**Layer:** gold · **Status:** active · **Changed in:** 1.1.0

Current space-weather conditions for the public site, one row every 15 minutes: Kp, ap, solar flux, X-ray flux and a one-line summary. About 8,800 rows since 2026-09.

### Derived from

- **NOAA SWPC:** Kp, ap, 10.7 cm flux and GOES X-ray flux, fetched each run. Kept: not kept; only this row.

**Reproducible:** no; the fetched values aren't kept

### Writer

ionis-apps scripts/solar-live-update.sh

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `solar-live-update.sh` | IONIS-AI/ionis-apps | NOAA SWPC | yes |

### Consumers

| Consumer | Use |
|---|---|
| ham-stats.com | the current-conditions panel |

### Storage

MergeTree, partitioned by `none`, ordered by `(updated_at)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `kp_index` | Float32 |  | planetary Kp | 0 to 9 |  |  |
| `ap_index` | Float32 |  | planetary ap | 0 to 400 |  |  |
| `solar_flux` | Float32 | solar flux units | 10.7 cm solar flux | 50 to 400 |  |  |
| `xray_short` | Float64 | W/m² | GOES 0.05-0.4 nm X-ray flux | positive |  |  |
| `xray_long` | Float64 | W/m² | GOES 0.1-0.8 nm X-ray flux | positive |  |  |
| `conditions` | String |  | one-line summary for the site | present |  |  |
| `sfi_observed_at` | DateTime | UTC | when the flux was observed | not after updated_at |  |  |
| `kp_observed_at` | DateTime | UTC | when Kp was observed | not after updated_at |  |  |
| `updated_at` | DateTime | UTC | when the row was written | not in the future |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | a failed X-ray fetch is stored as 0 | 250 | 2026-09-10 to 2026-12-09 | NULL, and the site shows it as unavailable |
| OURS-2 | the fetched values aren't kept |  | nothing to rebuild a row from or check it against | keep each fetch as a raw file |

### Freshness

- **Expected lag:** 15 minutes
- **Check:** the newest row is under 30 minutes old

### Reconciliation

- Against **NOAA SWPC:** none yet

### Published

| Figure | Where | Conforms to | Meaning | Query |
|---|---|---|---|---|
| current conditions (ham-stats.com) | ham-stats.com | — | the newest row: Kp, ap, flux, X-ray and summary as fetched | `SELECT * FROM wspr.live_conditions ORDER BY updated_at DESC LIMIT 1` |

**Privacy of current conditions (ham-stats.com):** no station data: space weather

## `wspr.signatures_v1`

**Layer:** gold · **Status:** retired · **Changed in:** 1.0.0

The first WSPR signature build, the same aggregation as wspr.signatures_v2_terrestrial but with balloon and telemetry spots still in it. Superseded by v2; kept, not used. About 93.6 million rows.

### Derived from

- Tables: `wspr.bronze`, `solar.bronze (retired)`

**Reproducible:** no; its solar input is retired

### Writer

none (retired)

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `populate_signatures.sh` | IONIS-AI/ionis-core | wspr.bronze, the former solar.bronze | no |

### Consumers

| Consumer | Use |
|---|---|
| none | nothing has read it since 2026-09 except a one-off check on 2026-09-22 |

### Storage

MergeTree, partitioned by `none`, ordered by `(band, hour, tx_grid_4, rx_grid_4)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `tx_grid_4` | FixedString(4) |  | transmitter's Maidenhead field and square | field A-R, square 0-9 |  |  |
| `rx_grid_4` | FixedString(4) |  | receiver's Maidenhead field and square | field A-R, square 0-9 |  |  |
| `band` | Int32 |  | IONIS band code | 102-111 |  |  |
| `hour` | UInt8 | UTC | hour of day | 0-23 |  |  |
| `month` | UInt8 |  | month of year | 1-12 |  |  |
| `median_snr` | Float32 | dB | median SNR | -50 to +50 |  |  |
| `spot_count` | UInt32 |  | spots in the bucket | 5 or more |  |  |
| `snr_std` | Float32 | dB | SNR standard deviation | 0 to 50 |  |  |
| `reliability` | Float32 |  | fraction of spots above -20 dB | 0 to 1 |  |  |
| `avg_sfi` | Float32 | solar flux units | mean raw DRAO flux per 3-hour slot | 50 to 400 | 0 means the solar join missed |  |
| `avg_kp` | Float32 |  | mean Kp | 0 to 9 |  |  |
| `avg_distance` | UInt32 | km | mean short-path distance | 500 to 20038 |  |  |
| `avg_azimuth` | UInt16 | degrees | bearing | 0 to 360 |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | the same curation defects as signatures_v2_terrestrial |  | linear-mean azimuth (399,129 rows), invalid squares (3,928), SNR -99 medians (19) | none; retired |
| OURS-2 | a missed solar join becomes avg_sfi 0 | 10,168,085 | 10.9% of rows | none; retired |
| OURS-3 | balloon and telemetry spots included |  | the reason v2 replaced it | none; retired |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | avg_sfi outside 50-400 | avg_sfi | 7,124,334 | none; retired |

### Freshness

- **Expected lag:** none (retired)
- **Check:** none

### Reconciliation


### Published

Not published.

## `wspr.signatures_v2_terrestrial`

**Layer:** gold · **Status:** active · **Changed in:** 1.1.0

WSPR propagation signatures: every transmitter square, receiver square, HF band, UTC hour and month with at least 5 spots over 500 km, reduced to its median SNR, reliability and the solar conditions it was heard under. About 93.6 million rows. The model trains on it, and it is published as the WSPR signatures dataset (v1.0).

**Open:** The build script now joins solar.silver, but the published v1.0 was built from the former solar.bronze (retired 2026-09-22). Rebuilding today would not reproduce v1.0, so the next build is v2, with the curation defects below fixed.

### Planned (not built yet)

The fix package builds to this:

- built from wspr.silver, never from bronze, so silver's rejections and flags apply
- WSPR-2 only; FST4W kept in its own signature set, not discarded (it carries frequency-spread information)
- per signature: distinct transmitters, distinct receivers, the top station's share of spots, a coverage count, and transmit-power statistics (mean, median, spread)
- no station identifier of any kind in anything published, plain or hashed (the GDPR statement: a pseudonym is still personal data). Station ids stay in silver and internal, unpublished training extracts, so training can split by path or station and model station effects
- at least 3 distinct transmitting stations per published cell; cells below that are dropped or merged, and counted
- avg_sfi NULL, not 0, when no solar row matches; built on solar.silver's burst-screened flux
- bearing from the square centres or a circular mean, never a linear mean of bearings
- singleton, long-path and re-upload counts per signature from silver's flags; a 'dominated by few stations' flag
- schema room for opportunity counts (decoded, not decoded, unknown) once the opportunity table (D5) carries them

### Derived from

- Tables: `wspr.bronze`, `solar.silver`, `wspr.balloon_callsigns_v2`

**Reproducible:** v1.0 is not reproducible from current tables (its solar input is retired). A v2 build is reproducible from wspr.bronze, solar.silver and the balloon lists.

### Writer

ionis-core scripts/populate_signatures_v2_terrestrial.sh, run by hand for each release

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `populate_signatures_v2_terrestrial.sh` | IONIS-AI/ionis-core | wspr.bronze, solar.silver, wspr.balloon_callsigns_v2 | no |

### Consumers

| Consumer | Use |
|---|---|
| IONIS model training | the WSPR training input (V22) |
| WSPR signatures dataset | published as wspr/wspr_signatures_v2.parquet (signatures v1.0) |
| ham-stats.com | signature counts and band coverage |

### Storage

MergeTree, partitioned by `none`, ordered by `(band, hour, tx_grid_4, rx_grid_4)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `tx_grid_4` | FixedString(4) |  | transmitter's Maidenhead field and square | field A-R, square 0-9 |  |  |
| `rx_grid_4` | FixedString(4) |  | receiver's Maidenhead field and square | field A-R, square 0-9 |  |  |
| `band` | Int32 |  | IONIS band code | 102-111 (160 m to 10 m) |  |  |
| `hour` | UInt8 | UTC | hour of day | 0-23 |  |  |
| `month` | UInt8 |  | month of year | 1-12 |  |  |
| `median_snr` | Float32 | dB | median SNR of the bucket's spots | -50 to +50 |  |  |
| `spot_count` | UInt32 |  | spots in the bucket | 5 or more |  |  |
| `snr_std` | Float32 | dB | population standard deviation of the SNR | 0 to 50 |  |  |
| `reliability` | Float32 |  | fraction of the bucket's spots above -20 dB | 0 to 1 |  |  |
| `avg_sfi` | Float32 | solar flux units | v1.0: the mean, over the bucket's spots, of the raw DRAO 10.7 cm flux readings in each spot's 3-hour slot, bursts included. v2: the same mean over solar.silver's curated values | 50 to 400 | 0 means the solar join found no row; it is not a measurement (OURS) |  |
| `avg_kp` | Float32 |  | mean planetary Kp over the bucket's spots | 0 to 9 |  |  |
| `avg_distance` | UInt32 | km | mean short-path great-circle distance | 500 to 20038 |  |  |
| `avg_azimuth` | UInt16 | degrees | bearing from transmitter to receiver | within 20 degrees of the true bearing between the two square centres |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | avg_azimuth is a linear mean of bearings | 398,844 | Bearings near north average to nonsense: 359 and 1 average to 180. 395,023 rows have a true bearing near north (median error 89 degrees); 3,689 are about 180 degrees off for a reason not yet known. | a circular mean, or the bearing between the square centres |
| OURS-2 | modes mixed into the WSPR-2 statistics | 180,322,449 | FST4W and WSPR-15 spots (bronze code 2-8) go into the median SNR and reliability. Before 2023-01-16 FST4W-120 and FST4W-900 arrive as code 1 and can't be separated. | build from WSPR-2 spots only (code 1, from 2023-01-16; all code 1 before, stated as a limit) |
| OURS-3 | a missed solar join becomes avg_sfi 0 | 20,161 | the LEFT JOIN returns 0 instead of NULL (join_use_nulls = 0) | NULL when no solar row matches, and say so in the dataset |
| OURS-4 | curation misses source garbage from bronze | 3,351 | Invalid squares pass through (tx_grid_4 3,219, rx_grid_4 113), and SNR -99 spots reach 19 medians. The build filters only distance, band and the two balloon lists. | build from silver, which rejects them (wspr.bronze SOURCE-4, SOURCE-5) |
| OURS-5 | telemetry transmitters reach the signatures |  | Only the two balloon lists are excluded. Transmitter callsigns starting Q, 0 or 1 (wspr.bronze SOURCE-15, 47,597,461 HF spots of 500 km or more) are not, and the lists catch about 0.02% of them. How many reach this table isn't measured yet. | build from silver, which rejects them |

### Defects: source (garbage in, handled by curation)

| Id | What arrives | Columns | Rows | Curation |
|---|---|---|--:|---|
| SOURCE-1 | avg_sfi outside 50-400 in v1.0 (up to 938.6) v1.0 averaged the raw DRAO readings, so a 3-hour slot holding a single burst reading keeps it (2011-03-07 20 UT: 938.6). That's what v1.0 means, and v1.0 stays as published. | avg_sfi | 43,554 | v2 uses solar.silver's curated flux |

### Freshness

- **Expected lag:** none; rebuilt for each release
- **Check:** the build refuses to run with fewer than 100 balloon-list rows, and verifies the table was emptied first

### Reconciliation

- Against **wspr.bronze:** spot_count summed per band equals the bronze spots that pass the build's filters

### Published

| Figure | Where | Conforms to | Meaning | Query |
|---|---|---|---|---|
| wspr_signatures_v2.parquet (signatures v1.0) | Hugging Face, SourceForge | none: v1.0 predates the spec | this table as built for v1.0, unchanged. avg_sfi is the mean of raw DRAO readings per 3-hour slot (see avg_sfi), and the defects above are present in it | `SELECT * FROM wspr.signatures_v2_terrestrial` |

**Privacy of wspr_signatures_v2.parquet (signatures v1.0):** anonymised in part: no station identifier. The 3-station rule applies from v2; v1.0 cells need 5 spots, not stations

## `wspr.ingest_log`

**Layer:** meta · **Status:** active · **Changed in:** 5.0.0

The load log for wspr.bronze: one row per archive month or live-day file loaded, with its size, so an unchanged file isn't loaded twice and a grown one is.

### Derived from


**Reproducible:** no; it records loads as they happen

### Writer

wspr-live-ingest, the daily writer of wspr.bronze (wspr-reload keeps its own log of the inputs it read)

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `wspr-live-ingest` | IONIS-AI/ionis-apps | live-day files | yes |

### Consumers

| Consumer | Use |
|---|---|
| wspr-live-ingest | skip files already loaded at the same size |
| service-intelligence | load monitoring |

### Storage

ReplacingMergeTree, partitioned by `none`, ordered by `(file_path)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `file_path` | String |  | the file, relative to the data directory: wsprspots-YYYY-MM.csv.gz or YYYY/MM/DD.jsonl.gz | each file under exactly one name |  |  |
| `file_size` | UInt64 | bytes | the file's size when loaded | positive |  |  |
| `rows_read` | Nullable(UInt64) |  | rows read from the file: row_count + the sum of rejects | at least row_count | NULL: not measured (a load before wspr-live-ingest recorded it, ionis-apps 4.19.0) |  |
| `row_count` | UInt64 |  | rows loaded | 0 or more | 0: recorded without loading (primed) |  |
| `rejects` | Map(String, UInt64) |  | rows not loaded, by reason (e.g. 'frequency negative'; wspr-live-ingest also counts 'id already held' and 'second copy of an id') | reason to a positive count | empty: nothing rejected |  |
| `loaded_at` | DateTime | UTC | when it was loaded | not in the future |  |  |
| `elapsed_ms` | UInt32 | ms | how long the load took | under an hour |  |  |
| `hostname` | LowCardinality(String) |  | the loading machine | present |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | files logged under two names | 202 | wspr-turbo walks into the live directory and logs every live day a second time as live/YYYY/MM/DD.jsonl.gz with 0 rows (201), and one archive month is logged with a relative path climbing out of the data directory. Nothing was loaded twice, but the watermark's key isn't unique. | Done (5.0.0): wspr-turbo is retired, and wspr-live-ingest logs each file under one name. The 202 rows logged under the second name stay; nothing reads them |

### Freshness

- **Expected lag:** as wspr.bronze
- **Check:** none

### Reconciliation

- Against **the file itself:** rows_read = row_count + the sum of rejects, for every file with rows_read; the loader refuses to record a file whose numbers do not add up

### Published

Not published.

## `wspr.v_data_integrity`

**Layer:** meta · **Status:** active · **Changed in:** 5.0.0

A one-row integrity summary of wspr.bronze, as a view.

**Open:** Nothing reads it. Retire it once the health check generated from this spec replaces it.

### Derived from

- Tables: `wspr.bronze`

**Reproducible:** yes; it's a view

### Writer

ionis-core src/01-wspr_schema_v2.sql

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `01-wspr_schema_v2.sql` | IONIS-AI/ionis-core | wspr.bronze | no |

### Consumers

| Consumer | Use |
|---|---|
| none | nothing reads it |

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `total_rows` | UInt64 |  | rows in wspr.bronze | positive |  |  |
| `zero_frequency` | UInt64 |  | rows with frequency 0 and frequency_precision 'Hz': the source's own 0 (wspr.bronze SOURCE-20) | 178,614 after the 5.0.0 reload; silver rejects them |  |  |
| `zero_timestamp` | UInt64 |  | rows at 1970-01-01 | 0 |  |  |
| `empty_callsign` | UInt64 |  | rows with no transmitter | 0 |  |  |
| `empty_reporter` | UInt64 |  | rows with no receiver | 0 |  |  |
| `non_v2_rows` | UInt64 |  | rows whose column_count isn't 15, the source's column count | 0 |  |  |
| `earliest_spot` | DateTime |  | first spot | 2008-03 on |  |  |
| `latest_spot` | DateTime |  | newest spot | within 2 days |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | non_v2_rows counts every row |  | it tests column_count != 17, but every loader writes 15 | Done (5.0.0): it tests 15 |
| OURS-2 | zero_frequency counts the whole-MHz defect | 250,951,300 | every source frequency below 1 MHz stored as 0 (wspr.bronze OURS-1), not missing frequencies | Done (5.0.0): frequency is in Hz, and it counts 'Hz' rows only (a 'MHz' 0 is a real 2200 m or 630 m spot) |

### Freshness

- **Expected lag:** none; computed when read
- **Check:** none

### Reconciliation


### Published

Not published.

## `wspr.v_schema_contract`

**Layer:** meta · **Status:** active · **Changed in:** 1.0.0

wspr.bronze's column list (position, name, type, comment), as a view over the database's own catalogue.

**Open:** Nothing reads it. This spec now states the contract, so the view can be retired or generated from it.

### Derived from

- Tables: `system.columns`

**Reproducible:** yes; it's a view

### Writer

ionis-core src/01-wspr_schema_v2.sql

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `01-wspr_schema_v2.sql` | IONIS-AI/ionis-core | the database catalogue | no |

### Consumers

| Consumer | Use |
|---|---|
| none | nothing reads it |

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `position` | UInt64 |  | column position | 1-17 |  |  |
| `name` | String |  | column name | present |  |  |
| `type` | String |  | column type | present |  |  |
| `comment` | String |  | column comment | present; wrong in 5 places (wspr.bronze OURS-9) |  |  |

### Freshness

- **Expected lag:** none; computed when read
- **Check:** none

### Reconciliation


### Published

Not published.

## `wspr.wsprdaemon_ingest_log`

**Layer:** meta · **Status:** active · **Changed in:** 6.0.0

The load log for wspr.wsprdaemon_raw and wspr.wsprdaemon_noise, one row per WsprDaemon file, so a file isn't loaded twice and every file reconciles.

### Derived from


**Reproducible:** no; it records loads as they happened

### Writer

wsprdaemon-ingest

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `wsprdaemon-ingest` | IONIS-AI/ionis-apps | the WsprDaemon daily files | no |

### Consumers

| Consumer | Use |
|---|---|
| wsprdaemon-ingest | skips files already loaded |
| wspr.wsprdaemon_silver | which days are built: a day whose file reconciles (its RULE-1) |
| wspr.wsprdaemon_noise_silver | which days are built, by the same test (its RULE-1) |

### Storage

ReplacingMergeTree, partitioned by `none`, ordered by `(file_path)`. 

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `file_path` | String |  | the file, relative to the WsprDaemon data folder | spots*/YYYY-MM-DD.parquet or noise*/YYYY-MM-DD.parquet |  |  |
| `file_size` | UInt64 | bytes | its size when loaded | positive |  |  |
| `rows_read` | Nullable(UInt64) |  | rows in the file, from its Parquet footer: row_count + the sum of rejects | equal to row_count |  |  |
| `row_count` | UInt64 |  | rows loaded from the file | equal to rows_read |  |  |
| `rejects` | Map(String, UInt64) |  | rows not loaded, by reason | always empty: a value the table can't hold fails the whole file, which is then not recorded. A failed insert is not a rollback: rows from blocks written before the failure can remain. The loader refuses a file the table holds any row for (by file_path, at any time) while the log has no record of it, until those rows are removed (a reload) | empty: nothing rejected |  |
| `loaded_at` | DateTime | UTC | when it was loaded | not in the future |  |  |
| `elapsed_ms` | UInt32 | ms | how long the load took | under 10 minutes |  |  |
| `hostname` | LowCardinality(String) |  | the loading machine | present |  |  |

### Freshness

- **Expected lag:** as the WsprDaemon tables
- **Check:** none

### Reconciliation

- Against **the file itself:** rows_read (the footer's count, read before the insert) = row_count, and the table holds exactly row_count rows with that file_path; the loader records nothing otherwise. Known limit: the log keeps no content hash, so a refetched file of the same size and footer count but other rows is not detected; it is improbable and changes no propagation
- Against **wspr.wsprdaemon_raw and wspr.wsprdaemon_noise:** row counts sum to the two tables' rows

### Published

Not published.
