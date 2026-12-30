# IONIS Data Spec changelog

Versions follow the rule in [README.md](README.md#versions): patch for wording or counts, minor for
a new table, column, defect or planned target, major when an existing column's meaning or a layer
rule changes.

## Unreleased

The WSPR feed's lifetime ends at its last kept file too (D15). **Patch:** data_mgmt.gap_register's wspr
intervals now end at the latest of the last day loaded, the last day with rows and the last day a kept
file holds (wspr_kept_files), as its spec states; the day of a file fetched and kept but not loaded is
inside the lifetime, partial while it settles (RULE-2, unchanged), instead of outside it. On today's inputs the three agree (2026-12-29), and
the per-day evidence a year's finality compares is unchanged, so no year is reopened.

The opportunity and refusal cases test what they claim (D15). **Patch:** a wspr.opportunity case with
`enumeration: true` tiles its register around a partial interval and also runs the production suite's
independent enumeration on its day, every comparison of which must be there and agree; the refusal cases
keep what a stopped build would have made apart from the run's output, and balloon_version_check.sh runs
build_production.sh's own year: refused, it runs only its check and its log row. wspr.balloon_list records as open that
`balloon-days` can't yet see a terrestrial spot lost from bronze, so version 1's counts stay unrecorded
and the next version stays refused.

wspr.transmission_evidence checked independently (D15). **Patch:** the suite's sample-day check derives
the decodes from RULE-1 and RULE-2 itself (wspr.transmission_evidence.sql) instead of running the
build's own query, so a defect in that query no longer passes its own check. The build's monthly
reconcile compares each receiver's ambiguity as well as its source. The tx_code check's placeholder
list changes with station.site/build.sql's.

The codes reconciled against their keys (D15). **Patch:** a new suite file, station.sql, checks the
registry from its specs: both tables at the last published registry version, the version before it kept
in both; no site or device key or
id twice; every id of the previous version kept under
its key (station.site and station.device RULE-4); every device at a site of its version; every
wspr.silver tx_code and rx_code naming the site of that row's callsign and square; and every accepted
WsprDaemon receiver row in a device.

The balloon list's next version can be frozen (D15). **Patch:** `build_production.sh balloon` freezes
LIST_VERSION (1 unless set) and skips only that version once published, not every version after the
first; only the next version after the last is built, on a published version only, and a version
after 1 only when the previous version's daily counts are all kept, each day once. A freeze stopped
part-way (rows or daily counts without a publication) is refused until its rows are deleted, and the
silver build reads a published version only. A build log or count that can't be read refuses, never
passes; `balloon-days` records only a published version and refuses counts kept incomplete. Version 1 was frozen before wspr.balloon_list_days was kept, so it
has none: `balloon-days` records a published version's counts once, while it still reconciles with
bronze. No version is frozen by this change (balloon_version_check.sh, make test 19).

The case runner rejects contradictory output (D15). **Patch:** a case whose run the refusal stops
(refuse.sql) is read against the run before's silver and rejects, since a refused run writes nothing,
so a spot the stopped build accepted can no longer pass beside refused: true; the expectations still
name the final input's rows, and the run before is built wherever the balloon list's version changes. A wspr.transmission_evidence expectation matches its decode's whole key
(time, cycle, transmitter, band, segment, mode) as RULE-1 gives it, not its transmitter, cycle and band
alone, and claims only that row, so another row holding the receiver is reported.

The gap register keeps its load records (D15). **Patch:** each register build now writes
data_mgmt.gap_register_loads: per feed and day, the whole latest load record of each file it read
(loaded_at, elapsed time and host included), for wspr (the day's monthly wsprspots CSV and daily
wspr.live file) as for WsprDaemon, and the kept files, WSPR's now listed as WsprDaemon's are
(wspr_kept_files: the archive, the daily files, each refetch folder's files and the 2026-05 export, each
with its size and modification time). It is kept for a
reader to compare at extraction; the runner never compares it, and gap_register_days is unchanged, so no
year is reopened by it. data_mgmt.gap_register RULE-2 states its settling boundary as the runner and its
tests have it: a day that ends exactly 90 days before the cutoff has settled.

The checks after the production rebuild (D15). **Patch:** the silver check suite checks tx_code as it
checks rx_code: NULL exactly where station.site RULE-1 excludes the transmitter, a placeholder name or a
spot paired with a hashed WsprDaemon transmitter (wspr.silver.sql). The freshness and settling DIFFs no
longer say the current year is held until registry v2: no year is held, and a settled 2026 waits for the
year's routine rebuild, since a rebuild clears its codes until the registry's next version.

Smaller D15 items. **Patch:** a wspr.wsprdaemon_silver reject with both locators bad names both defects,
comma-separated (tx_loc,rx_loc), as the spec says, not 'tx_loc_and_rx_loc'; this changes the stored rejects at
the next rebuild. RULE-14's receiver step has its production check (wspr.wsprdaemon_silver.sql check 5).
wspr.transmission_evidence's cases build every case from its inputs read forward and reversed, which must
be equal by key and value (RULE-1). wspr.silver RULE-6 states its rejected spots as measured on production
(1,914,118 from 295 names, by reason), not 200,917. The checks' sealed period starts 2026-06-01, after V28's
development hold-out, not 2025-11-15.

The trial queries' physics (D15). **Minor:** wspr.opportunity and wspr.receiver_health read nothing
outside a split (split_from, split_to; opportunity RULE-7, receiver_health RULE-3), and refuse days outside
it before reading a row (split_guard_check.sh): a receiver-health
window reaching past it is NULL, and every case is run again with the rows outside its split removed,
which must change nothing. Opportunity's crowding and rx_generation leave out the target's own decodes of
the transmitter and are per device, the receiver at its square (RULE-4, RULE-5), so they no longer differ
between a decoded and a missed trial. tx_code, and the new tx_grid and tx_power_dbm, come from other
receivers' decodes on the whole transmission key, keyed and counted as wspr.transmission_evidence keys
and counts them (RULE-6; the query now also takes link_db), and the new rx_grid gives the receiver's square,
so an unheard pair has its geometry (a known answer in geometry.cases.yaml). Three OURS defects record
what the audit found.

The silver runner and the gap register (D15). **Patch:** data_mgmt.gap_register states what it certifies:
the three WSPR feeds, the only ones silver and the trials read; rbn, pskr and dscovr (RULE-4 to -8) are
specified and not built, and their cases are listed as outside the certified feeds. Its build record now
keeps each day's evidence (data_mgmt.gap_register_days), so a silver year built from inputs that changed
since, of any age, is rebuilt, and the production check names it. wspr.balloon_list's freeze runs the
spec's reconciliation (reconcile.sql, wspr.balloon_list_days), and a new list version refuses an
incremental run (refuse.sql, three cases). station.site's registry builds its next version from the last,
and a known-answer check runs evidence.sql, build.sql and codes.sql together through two versions.

wspr.opportunity's reconciliation with wspr.wsprdaemon_silver. **Patch:** an eligible spot is exactly
one trial, decoded unless another receiver's decode of the transmission is ambiguous, when RULE-2 makes
it unknown (the sentence left the exception out). The known-answer cases now compare every output row,
and say what they skip: the WsprDaemon cases' ambiguity expectations about trials moved to
wspr.opportunity's cases (three new: an accepted ambiguous FST4W-120 spot, a code 1 at minute 45 in
2022, two spots of one transmission), and their gap-register expectations are checked against the
register's own build.

wspr.receiver_health specified and written (D6). **Minor:** a new planned view, the DC4 receiver-health
inputs per WsprDaemon receiver-segment and cycle: both noise measures and the overload count from the
noise rows overlapping the cycle (RULE-1), and the receiver's valid decodes on any band within 24 h
either side and in the hour before, with their median dt (RULE-2). Raw inputs only: the floor, the
censoring near it, DC4's limits and the flat-floor detector are fitted in the folds (M2), never silver's
(G3ZIL's noise rules). The query is `scripts/silver/wspr.receiver_health/receiver_health.sql`; 22 cases.

wspr.opportunity's query written (D5): `scripts/silver/wspr.opportunity/opportunity.sql`, for a day
range and a register build, which the extract (E2) runs. **Minor:** RULE-5 adds rx_device (station.device),
tx_code (the transmission's WSPRnet decodes' one station code) and rx_generation (the target's decoder
generation in the hour, for the trial mode's side), with six cases.

wspr.transmission_evidence built (D5). **Patch:** the table is built from 2020, the first WsprDaemon
year, since only wspr.opportunity reads it and trials exist only where WsprDaemon noise does; by
`build_production.sh txevidence`, a month at a time, each month reconciled (every decode's pair on its
side, no key twice) before its months replace. solar.silver: a row's key is named (an SFI reading's is
observed_at with julian and carrington; the storage order_by is not a key).

solar.silver RULE-3 and the NCEI repeats. **Patch:** RULE-3 falls back from the primary GOES satellite
when its record that minute has a NULL flux as well as when it has none (a missing measurement either
way: 21,695 minutes a series on 2026-12-26; 46,939 stay NULL, no satellite having a flux), each
series alone, with source naming the satellite used.
solar.dscovr_m1m_bronze and _f1m_bronze SOURCE-1 and solar.silver RULE-5: 64 days are in more than one
file (m1m 58 in two and 6 in three, f1m 59 and 5), not 69, which was f1m's count of extra files.

solar.silver built (D9). **Minor:** a new table, solar.silver_v1 (retired): the old 3-hourly
solar.silver, renamed and kept, with the hand-run signature scripts that still read it named as its
consumers, repointed to it by name until gold v2 replaces them (the four that truncate their
destination first now stop if solar.silver_v1 is missing or empty), and make test
checking no script reads its columns through solar.silver; its old writer, populate_solar_silver.sh,
refuses to run. solar.silver is now its spec's table, one row per
series, time and version, built in full by `build_production.sh solar` from the nine solar versions
and bronze tables, in a staging database exchanged into place once every series reconciles. The as-of
read (RULE-1) stays the extract's (E2); the build stores every version with first_seen, copy_order,
withdrawn and is_latest, and the burst flag of the latest versions.

wspr.silver and wspr.wsprdaemon_silver: decoder generation (D22). **Minor:** a new column,
wspr.wsprdaemon_silver decoder_generation, and new rules, wspr.silver RULE-21 and wspr.wsprdaemon_silver
RULE-16. A generation is the reporting software's family and major.minor version, from an ordered
mapping table in RULE-21, then the decoder side the mode gives (wspr, fst4w, mixed, unknown); a version
the table doesn't match, or none, is 'unknown'. It is a column value only, never a reject. One
implementation, the ionis_decoder_ SQL functions (src/57-decoder_generation.sql); silver built before it
is filled in place by `build_production.sh decoder`, a partition at a time, so tx_code and rx_code stay.

LAKE: revision names. Patch: [IONIS-LAKE-0011] gives an opening revision the first 12 characters of
its SHA-256 (`rev=opening-20261224-37dcca7464dc`), so two revisions of one file with no recorded fetch
time never share a name, and says a recorded fetch time names its revision at microsecond shape
whatever its precision, which the receipt states.

LAKE: identical refetches. Patch: [IONIS-LAKE-0011] no longer makes a fetch of unchanged bytes a new
revision. The first fetch holding the bytes dates them, which is how solar versions are dated (first
seen), and a revision per unchanged poll (about 2,000 a day for solar) would record nothing new. One
rule for every source.

LAKE: raw revisions with no recorded fetch time, and receipt status. Patch: [IONIS-LAKE-0011] names a
revision whose fetch time was never recorded `rev=opening-<inventory date>`, so a folder name never
stands in for a fetch time; [IONIS-LAKE-0010] gives each receipt a `status` (`ok`, `quarantined`,
`checksum_mismatch`) with its reason. Settled with the first sources' receipt format (wspr.live,
WSPRnet, WsprDaemon, solar).

The lake and validation chapters (LAKE-SPEC-001). **Major:** a layer rule changes, so this is 7.0.0
at release. A model now reads only a committed generation: complete, reconciled, verified in the lake,
its manifest written last ([IONIS-LAKE-0034], -0035). Files become the record dataset by dataset, after
each is restored from the lake and reconciled (-0071). New: [LAKE](LAKE.md), 37 requirements on layout,
raw receipts at fetch time, revisions, kept state and the opening inventory, manifests, committing,
stages, finality, models, publishing and restore; [VALIDATION](VALIDATION.md), 15 on the protocol fixed
before fitting, the sealed set scored once, what is scored, baselines (VOACAP on held-out paths only,
run locally) and the loop after release; [VERIFICATION](VERIFICATION.md), each requirement with its
check and status (3 implemented, 49 specified), kept complete by `docs/spec/verification.py`, now a
`make test` row. README names the chapters.

Published is not final (D16). Patch: a past year is final only when it was published after its last
day plus the longest settling window (90 days, wspr.live), never because the calendar turned, so
2026 is rebuilt by each run until a run on or after 2027-04-01; `make test` checks it on a build log
(scripts/silver-checks/year_final_check.sh). The gap register is built again on every run, and both WsprDaemon builders now apply its half of RULE-1:
a day the register build marks partial is left out and counted apart (IONIS-LAKE-0052). pskr.silver,
rbn.silver and contest.silver (planned) no longer declare a per-row distance_km (nor rbn.silver is_same_square): their geometry is
wspr.path_geometry's. solar.silver's V28 consumer reads the hindcast from one frozen snapshot, as E2
says.

Geometry per pair (D16). Minor: wspr.path_geometry, one row per (tx_grid, rx_grid) with the square
centres, distance, bearing, vertex and midpoint. wspr.silver drops its 14 geometry and solar columns
and wspr.wsprdaemon_silver its 11; both keep path_class. The values that depend on the time are
computed by the extract (E2). README.md's new rule: silver stores observations and flags, never a
value computed from the squares and the time on every row. wspr.silver RULE-6 accepts a receiver name
of parts joined by -, _, / or . (11,715,097 spots come back), and RULE-15 reads the name's first part.

station.site and station.device's build SQL, and wspr.silver's tx_code and rx_code (D17). Patch:
scripts/silver/station.site collects RULE-1's evidence (both ends of every accepted wspr.silver and
wspr.wsprdaemon_silver row, bronze's locator by spot_id or bronze's key, checked against silver's
square), builds a registry_version from it and the previous version (RULE-2 to -4, station.device
RULE-1), and writes the codes into wspr.silver. A build refuses any version but the one after the
latest. RULE-1 now says a WsprDaemon receiver name is judged as wspr.silver RULE-19 judges it. `make
test` runs the 34 registry cases (one added: rx_sign case is kept), each built three ways: ordered,
replayed as the next version, and from evidence read in reverse; all three must give the same rows
but for registry_version and built_at.

wspr.wsprdaemon_link's build SQL and wspr.silver RULE-19 (D4). Patch:
scripts/silver/wspr.wsprdaemon_link joins wspr.silver's reporting view with wspr.wsprdaemon_silver a
UTC day at a time (RULE-2, -3), and scripts/silver/wspr.silver/singleton.sql then sets is_singleton
from the reporting view's one-station receivers and WsprDaemon's unlinked ones. Mode compatibility
is judged by the 2023-01-16 cut-off, never by mode_ambiguous, which WsprDaemon also sets on a
decoder mismatch. RULE-19 now says how WsprDaemon's names count: a placeholder (judged upper-cased,
less anything from its first - or _), or a name wspr.silver flags receiver_multi_field in that hour,
is no receiver, and a linked row counts only under its WSPR row's mode. `make test` runs the join's
22 cases (one added: a code 1 decoder mismatch after 2023-01-16), a shuffled build compared with the
ordered one, and RULE-19's 11 (five added). Every silver build's joins now name ALL, so a session's
join_default_strictness changes no result.

wspr.silver RULE-6 accepts a receiver suffix of up to 8 characters (D3). Minor: the suffix names a
station's second receiver (DL6OW-WTM, PE1RDP-KIWI, G0BZB-SWL), and the old limit of 2 rejected 445,194
of June 2025's spots from 35 real receivers; at 8, June's RULE-6 rejects fall to 5 names and 53,815
spots. The suffix is kept, so each is a site apart from its base call. RULE-15 judges a name less its
suffix, so SWL-JO72FG is a placeholder.

wspr.silver's build SQL (D3, D7, D8). Patch: scripts/silver/wspr.silver builds the table and its
reject records from bronze in one classification pass (RULE-2 to -11), then flags names that are no
one station (RULE-15, -16), re-uploads (RULE-17), reporting groups (RULE-18) and crowding (RULE-20),
with RULE-12 to -14's columns, a UTC day at a time. RULE-19's is_singleton is NULL until
wspr.wsprdaemon_link is built; tx_code, rx_code and decoder_generation wait for D17 and D22. `make
test` runs its 97 cases through it, eight added: fields R and A, either side of the antimeridian,
are neighbours (RULE-16); two equal Hz rows beside an MHz row are a re-upload and an uncertain match
(RULE-17); and RULE-6's and RULE-15's suffixes (above).
scripts/silver-checks/silver_geometry_sample.sh compares 10,000 built rows with geometry.py,
path_class and square centres included. wspr.silver, wspr.wsprdaemon_silver and
wspr.wsprdaemon_noise_silver now name their storage and their reject records.

WsprDaemon silver's build SQL (D19). Patch: scripts/silver/wspr.wsprdaemon_silver and
wspr.wsprdaemon_noise_silver build each table and its reject records from bronze in one
classification pass, a day only when its file reconciles with its load record (RULE-1; the gap
register's half waits for data_mgmt.gap_register). `make test` runs their 109 cases through it, with
the reconciliation (each bronze row of a built day in silver or one rule's rejects, once); what the
cases expect of the gap register, incremental runs and the opportunity table is counted as not checked.

wspr.balloon_list RULE-2 needs no home square (D18). Minor: a velocity_day also needs under 0.9 of
the day's located spots in its busiest square, because a ground station whose stray decodes scatter
over 45 squares keeps its home square (WA4DT on 2025-06-21: 98% in EM94). Measured on the active
list's 553 velocity days: 434 below 0.3, 64 at 0.9 or more, 21 mixed between 0.6 and 0.9, so 0.9 is
not a clean boundary. 63 of the active list's days, 442,741 spots, are no longer balloon days. The
list's build SQL is in scripts/silver/wspr.balloon_list, and `make test` runs its 14 cases through
it in clickhouse-local (scripts/silver-checks/run_cases.py).

GEOMETRY.md names its implementation (D2). Patch: the silver build computes every feature with the
ionis_geo_ SQL functions in src/56-geometry_functions.sql, which `make test` checks in clickhouse-local
against the 13 known answers and geometry.py on 10,000 random paths.

The station registry, specified (D17). Minor: two planned tables in a new database, station.
station.site is one row per callsign at one 4-character square, the callsign as reported with every
suffix kept; station.device one row per WsprDaemon receiver at a site. Both are evidence, never
guesses: no callsign is merged with another, conflicting subsquares make a site ambiguous rather than
resolved, a common location is never promoted, and any learned alias is the training run's, inside its
folds. Codes are append-only, never reused, withdrawn rather than freed; every build is a new
registry_version, and a rebuild from shuffled inputs is identical. Status is a fixed rule: verified
on 7 or more distinct days, portable for /P, /M, /MM and /AM, provisional otherwise. WSPR and
WsprDaemon only; RBN, PSK Reporter and contest are added with their builds. wspr.silver's tx_code and
rx_code now name station.site.

Path geometry and solar features, specified (D2). Minor: docs/spec/GEOMETRY.md gives every feature
from first principles, with unit, range, the paths it isn't defined for and the tolerance an
implementation must meet: distance, initial bearing, the great-circle midpoint (never the average of the
two latitudes and longitudes), the poleward-most latitude on the path, the Sun's geometric elevation at
both ends and the midpoint (NOAA's solar position), apparent local solar time at the midpoint, day,
twilight or night at each, and the high-latitude flag from the IGRF-14 centred dipole.
tests/geometry.cases.yaml holds 13 known paths (D2's three, the same square, near-antipodal both ways
and antipodal centres, both high latitudes, a midpoint at the pole, a bearing that rounds to north, a
mid-latitude control, a two-hop path at 4,000.44 km), and geometry.py reproduces them in `make test`. wspr.silver RULE-13 now points
to it and adds the three solar elevations. wspr.bronze_uniform's three defects say why they need no
silver rule; solar.dscovr OURS-2 records the cause of its 66-day gap. Uncovered defects fall from 3 to 0.

solar.silver, rewritten (D9, M8). Minor: five rules, and the spec is planned, as contest.silver's is:
the installed 3-hourly table, stale since 2026-09-21, is replaced when this build and its DDL ship
together, so it leaves expected-schema.tsv and its own OURS-1 to 3 leave the ledger. Every series at its
native resolution, one row per observation and version, never aggregated. The as-of value of a versioned
series at t is the version with the greatest copy_order among those first seen by t; a withdrawn latest
version means no value, never an older one; the join may run in silver or the extract. Every SFI reading
kept, a burst flagged above 1.5 times its day's median. GOES X-ray: one satellite per minute, the
primary by a dated list (NOAA publishes none), the latest processing version. The real-time solar wind
read with FINAL, its spacecraft named; the NCEI archive by latest file, quality-0 minutes. New
solar.dscovr SOURCE-6: the real-time density reads about a quarter of OMNI's in March 2026 while speed
and Bt agree, so V28 reads density from the archive only. Uncovered defects fall from 26 to 3.

contest.silver, rewritten (D11, M9). Minor: eight rules over contest.bronze. Unreadable lines are
rejected and every row keeps its bronze file, line and patches; a QSO outside its contest's 72-hour
window (from the day before the busiest day) is a logger clock and is rejected, off-year rows included,
no date corrected; only the six contest bands; Cabrillo modes, SSB read as PH; callsigns tested as in
rbn.silver; a line identical to another is counted once (KI7MT's
exact-duplicate rule, kept; new contest.bronze SOURCE-6, 201,806 rows); the two logs of one contact
(new contest.bronze SOURCE-7) are paired within 3 minutes (qso_pair_id, is_confirmed); squares
come from the digi exchange (rst field first, then the exchange field) or WSPR (with top_share), never invented; a busiest-day tie goes to the earlier day. No SNR.
contest.bronze OURS-1 and 2 and contest.log_metadata OURS-1 to 4 are fixed in bronze; log_metadata
SOURCE-1 has no silver consequence; the ham-stats.com defects are gold's. The spec is now planned: the
installed 12-column table is replaced when this build and its DDL ship together, so contest.silver leaves
expected-schema.tsv and its own OURS-1 and 2, defects of the old table, leave the ledger. Uncovered
defects fall from 42 to 26 (14 covered or disposed of, those 2 gone).

pskr.silver, rewritten (D21, M9). Minor: seven rules over both eras. The seam is 2026-09-26
14:12:00 by report time: pskr.bronze owns the messages before it, pskr.capture_bronze those from it on,
so no message is in both; the two share one clock (every collector row of 14:15 to 14:20 matches a
capture message on report time). Collector clocks before 2026-02-10 are rejected; the capture's report time
falls back to rx where sent as 0, and rx is kept for the gap register; a message is counted once per sq;
events, unparsed lines and off-band messages are rejected; squares are the 4-character square of a
Maidenhead-shaped locator, none imputed; SNR outside -50 to 50 is NULL, the message kept, and V28 reads
no PSK Reporter SNR; placeholder receivers are flagged. pskr.bronze gains OURS-7, the collector's
75 hours of every spot written twice (109,044,403 rows, 2026-05-09 19:02 to 05-12 22:13), counted once in silver;
its SOURCE-2 rows are now kept with SNR NULL, not rejected. pskr.capture_bronze OURS-1, 2 and 3 are fixed in
bronze, OURS-6 has no silver consequence, pskr.bronze OURS-5 is gold's. Uncovered defects fall from 56 to
42.

rbn.silver, rewritten (D20, M9). Minor: eight rules over rbn.bronze. A day is built only when the gap
register shows it whole; junk callsigns on either side, SNR outside -50 to 100 and off-band spots are
rejected; speed is NULL where absent or negative and flagged above 100; RBN's own repeats are flagged,
one kept; positions are WSPR-measured squares only (wspr.callsign_square, with top_share), never a
DXCC entity's or the catalogue's grid, with distance and same-square from them; DXpedition spots are
flagged from the catalogue windows, and rbn.dxpedition_paths becomes those rows of silver. NCDXF/IARU
beacon spots are flagged (is_ncdxf) and take the beacon's published square, from NCDXF's list. rbn.bronze
OURS-1, 2, 3, 6 and 7 and dxpedition.catalog OURS-1, 2 and 4 are fixed in bronze; rbn.bronze OURS-4 and
8 have no silver consequence; OURS-5 is gold's. Uncovered defects fall from 76 to 56.

wspr.transmission_evidence and wspr.opportunity, new (D5, M1). Minor: the trials, by option (b).
wspr.transmission_evidence is a planned silver table, one row per decoded transmission (transmitter,
start time, band, segment, mode) with the receiver names that decoded it and where each decode came
from; placeholder and multi-field names are no receivers, and a WsprDaemon site linked to its WSPRnet
upload counts once. wspr.opportunity is a planned view, materialised by the extract (E2) only for the
transmitters a run qualifies: a WsprDaemon receiver-segment and a 2-minute-mode transmission are a
trial when both were active in the cycle (a noise row, and a decode by a receiver of another
callsign), with no WsprDaemon gap there; the state is decoded, not decoded or unknown ('feed
partial', 'rejected spot', 'ambiguous mode'). An idle receiver is no trial, never not decoded (David
Lengacher KR4QIB). WSPRnet's minutes 0-9 depletion is not applied. On-air evidence is evidence, not
qualification: DC4 and DC5 are fitted by the run (M2).

wspr.wsprdaemon_link, new (D4, M5). Minor: a planned silver table, the WSPR/WsprDaemon join. One
row per WsprDaemon silver spot, linked to a row of wspr.silver's reporting view on time,
transmitter, exact site name, band from frequency and a compatible mode. Of a site's receivers,
one is selected: the unique exact match (SNR equal, WSPR's frequency equal to WsprDaemon's or 1 Hz
above, since WsprDaemon truncates to the Hz), else the lowest rx_id, flagged link_by_rule; never
the strongest. The others are counted as other_linked, a WsprDaemon spot with no WSPR row is
unlinked (NULL, never 0), and both inputs are conserved. wspr.silver and wspr.wsprdaemon_silver
name it as the join. Measured on 2025-06-01 from bronze: 1,451,792 WsprDaemon spots, 1,215,997
selected (1,071,115 exact, 144,882 by rule), 130,938 other_linked, 104,857 unlinked.

data_mgmt.gap_register, new (D16, M3). Minor: a planned silver table of intervals [start, end) per
feed and substream (WSPR, WsprDaemon spots and noise, RBN, both PSK Reporter collectors, DSCOVR), each
observed, gap or partial, with reason, evidence, boundary precision and time basis. Built first,
from bronze and the load logs; it makes the per-day WSPR reconciliation that wspr.balloon_list's
freeze now reads. WSPR's minutes 0-9 depletion (D8) is its own substream and applies to readers of
wspr.silver only. The PSK Reporter capture's gaps are measured on receive time and sequence numbers;
the legacy collector's stalls enter as their defects record them, since stray spot times fall inside
them. Every recorded gap window is in it with its hours; an idle receiver is not an entry. It covers
13 defects the ledger held uncovered, and the new SOURCE-24; uncovered defects fall from 89 to 76.

wspr.bronze SOURCE-24, new. Minor: 42 hours with no spots, in 10 runs (the whole table, 2026-12-22),
all but two in WSPRnet's first nine days.

wspr.balloon_list, wspr.wsprdaemon_silver, wspr.wsprdaemon_noise_silver: read the register. Minor:
the list's freeze reads the register's per-day WSPR reconciliation and WsprDaemon spots intervals
and reruns the reconciliation against the rows it freezes; each version's build record names the
register build. The WsprDaemon silver tables build a day only when the named register build covers
it and doesn't mark it partial.

wspr.wsprdaemon_ingest_log: a known limit recorded. Patch: the log keeps no content hash, so a
refetched file of the same size and footer count but other rows is not detected.

wspr.balloon_list and wspr.callsign_square, new (M4). Minor: two planned silver tables that
replace wspr.balloon_callsigns_v2 and wspr.callsign_grid and break the circle between them and silver.
The build order is now wspr.bronze, then the balloon list, then wspr.silver and
wspr.wsprdaemon_silver, then wspr.callsign_square. The balloon list is built from bronze alone, in
frozen numbered versions (list_version, bronze_through) that silver names; its telemetry entries are
the transmitters never heard with a valid locator, read from bronze instead of wspr.callsign_grid.
Measured on bronze through 2026-12-21, by these rules: 1,184 telemetry callsigns and 71,207 spots
(the current list: 944 and 36,612; 908 in both; 113 of the new ones first heard after that list was
built) and 634 velocity days of 125 callsigns, 1,369,468 spots (551, 103 and 1,070,237). The
callsign table holds each callsign's most common square from wspr.silver, ties broken by the
latest and then the alphabet, with square_count and top_share so a reader can judge a station that
moved; the square only (ADR 0006); one writer, WSPR only. A clean build from the bronze inputs
alone gives the same tables. wspr.silver RULE-8 and wspr.wsprdaemon_silver RULE-6 read
wspr.balloon_list, and rbn.dxpedition_paths OURS-2's fix names wspr.callsign_square (it stays
uncovered until that table's build moves). The ledger's uncovered defects fall from 93 to 89.

wspr.callsign_grid OURS-3 and OURS-4, new. Minor: the table keeps each callsign's latest-seen
locator, not its most common (a ReplacingMergeTree on last_seen), and its builder also reads
pskr.bronze, which the spec didn't name. The summary, inputs and column meanings now say so.
wspr.balloon_callsigns_v2's open question is closed: silver keeps the list beside its prefix rule.

wspr.wsprdaemon_silver and wspr.wsprdaemon_noise_silver, new (D19). Minor: two planned silver tables
and their rules, covering all 22 wspr.wsprdaemon_raw and 9 wspr.wsprdaemon_noise defects. Spots: one
row per receiver's decode, keyed on the receiver (rx_id), never the callsign alone; the mode read
from code by the row's day; band from frequency, never band or band_m; source-specific rejects
first, then wspr.silver's transmitter and telemetry rules; geometry from the 4-character squares by
the shared function; every decoder field kept, a value out of range, or one the row's decoder doesn't report (FST4W's
placeholder zeros, WSPR's sync_quality), unknown; FST4W its own modes
(Gwyn Griffiths G3ZIL). Noise: one row per receiver, band and two-minute interval; band from the
label, with 80eu and 60eu kept apart as their own segment (a receiver measures both at once);
a level no receiver measures unknown and the row kept as listening evidence; odd minutes
flagged; the square from a 5-character locator; a receiver the spot table rejects rejected here too. A spot links to its own receiver's noise by
(rx_sign, rx_id), measured equal to the noise table's (site, receiver). Neither table adds SNR and
noise; the floor and censoring are the model's, fitted in its folds. Each table has a known-answer
cases file. The ledger's uncovered defects fall from 123 to 93.

wspr.wsprdaemon_raw SOURCE-19, SOURCE-20 and SOURCE-21, new. Minor: three defects found writing the
silver rules. SOURCE-19 (the whole table, 2026-12-21): 259,181,949 transmitter callsigns in angle
brackets, a hashed-callsign decode, which WSPRnet holds without them; silver strips the brackets and
marks the row tx_hashed, since a hash can collide. SOURCE-20:
23,925,247 rows under 21 receiver names in WsprDaemon's own form (w7wkr-2, WA2TP-DEV,
AB4EJ-RX888), real sites WSPRnet's reporter shape would refuse; silver keeps them as served. SOURCE-21
(2025-06-01 to 14): 35,834 spots whose decoder fields have the other mode's shape, so the code may
be wrong; silver sets mode_ambiguous on them.
SOURCE-14 now counts every receiver name with no letter (320 names, 2,652 rows), and its bronze
check with it. wspr.wsprdaemon_raw
SOURCE-4 and wspr.wsprdaemon_noise SOURCE-8: 40.68 MHz (8 m) is rejected in silver, as wspr.silver
rejects it, no longer kept. wspr.wsprdaemon_noise SOURCE-8: labels 0, 1 and 2 are WsprDaemon's
23 cm, 70 cm and 2 m, matched to the same receivers' spots, not unknown bands; silver reads them so.
OURS-1 to OURS-3 are marked fixed in bronze.

wspr.silver rules (D12). Minor: wspr.silver gets its 20 rules, in build order, covering all 35
wspr.bronze defects (29 by a rule, 6 with a reason no rule is needed), and the columns they and the
V28 extract need: cycle, signed code and an `unknown` mode, version whole, station codes (filled by
D17), 4-character squares only and their centres (KI7MT 2026-12-21: a subsquare adds nothing for
skywave; bronze keeps the locator as reported), frequency_hz NULL where bronze holds only whole MHz (this settles
wspr.bronze's NULL-Hz proposal), the SOURCE-19 flag, geometry with midpoint, solar
time and a high-latitude flag, placeholder and multi-field flags, re-upload, the reporting view and
its group columns, singleton and crowding. Opportunity rows move to the opportunity table; wspr.silver
holds spots only. SOURCE-19 settled (KI7MT 2026-12-21, open question (a)): on the 13 days and on
2026-05-22 alike, a wspr.live receiver locator equal to the transmitter's is flagged, and silver
carries its 4-character square like every other; bronze keeps the received locator; wspr.bronze's
open note is closed. Credits: wspr.rocks (Phil VK7JJ),
Phil (WSPRnet), David Owen G3LRC, Pierre Fogal VE3KTB. New `no-silver-consequence` reason for a defect
silver never reads. New `docs/spec/cases.py` and wspr.silver's known-answer cases
(`docs/spec/tests/silver/`), in `make test`: every reject, flag and column rule has a case each way.

Spec format: silver rules and the coverage ledger. Minor: a silver table's `rules` (id, title,
covers, output, detail, test, credit, status) say what curation does and which bronze or silver
defects each rule handles; a defect can instead say why no silver rule is needed (`silver: {none,
why}`). specgen checks both, and that every rule covers a defect some spec defines. New
`docs/spec/coverage.py` lists the defects no rule covers yet, with fixtures in `make test`. No
table's content changes.

wspr.bronze SOURCE-23, new. Minor: a new source defect, several reports of one transmission at one
site (95,835,308 rows to 2026-12-18 beyond SOURCE-14's), which WSPRnet rejects from 2022-03-15
(found by wspr.rocks, Phil VK7JJ): 2-4% of the rows in 2016-2021, 0.01-0.02% since 2023. Silver's
reporting view keeps one row per (timestamp, reporter, callsign, band, mode), the lowest id, and
flags the rest. A bronze check counts it.

Placeholder receiver callsigns, new. Minor: two new source defects, wspr.bronze SOURCE-22
(2,302,726 rows) and pskr.capture_bronze SOURCE-5 (743,977 messages): spots uploaded under a
receiver program's default callsign (N0CALL, mostly OpenWebRX's; NOCALL; AB1CDE), many stations
under one name. Reported by Phil, WSPRnet. Kept in bronze, flagged in silver, never a station
identity. wspr.wsprdaemon_raw has none. Each has a bronze check, and wspr.bronze its first.
Then generic receiver names were added to both (SWL, TEST, AUTO, KIWISDR, SDRNXZ, SWLNXZ and the
NA00SDR family), one name reporting from many fields: SOURCE-22 4,416,659 rows, SOURCE-5 936,637.

data_mgmt.source_daily and data_mgmt.source_daily_refresh, new. Minor: two new tables. One row per daily
source and UTC day (rows, distinct transmitters and receivers, one source-specific figure), recomputed
for the last 14 days every day at 07:00 UTC by a refreshable materialised view (src/55), so the
health check can see a source shift that no load failure shows. The capture is read from files one
day older than the window, because an hourly file from 23:xx holds messages received after midnight;
read from the window's first day only, that day missed them and kept the low figure. Standby and
bridge capture files (../...) are not counted. solar.dscovr, the one ReplacingMergeTree source, is
counted with FINAL, one row per minute; without it a day counted re-fetched minutes twice until a
merge. The refresh first ran at 23:00 UTC, before the solar loads of the day (they finish by 05:47
the next morning), so the check's "yesterday" had no Kp, SFI or GOES row and was an hour short for
the capture and DSCOVR; 07:00 follows the last load and precedes the 14:00 check.

Settling windows. Patch: wording. Each daily source's `freshness.settle` says how long its days
can change and when silver treats them as final, and docs/spec/README.md gathers them in one table:
WSPR 90 days, WsprDaemon 8, PSK Reporter and RBN final on arrival, solar indices versioned.
wspr.bronze's rule now matches the downloader (newest 3 days fetched again each night; 90 days
re-counted, at most 7 grown days fetched a night), not 2 and 30.

## 6.0.0 (2026-12)

Editorial, no change to any table: references to the lab's private tracker, repositories,
hosts and team members removed from table summaries and defect text.

The last bronze re-audit (2026-12-19): wspr.wsprdaemon_raw SOURCE-4 gave 2025-05-04 as the
start of both band_m 9999 groups. 13.555 MHz starts 2022-05-10 and 40.68 MHz 2023-03-07; 704,896 of
the 2,052,510 rows are before 2025-05-04. A check in scripts/bronze-checks/ counts them by group and
side of that date. rbn.bronze SOURCE-1 notes the short and letters-only calls the silver rule also
catches.

The final bronze re-audit (2026-12-19): three counts and descriptions corrected, each with
a check in scripts/bronze-checks/.
- rbn.bronze SOURCE-1 (C14-R1): the junk station calls come from 44 skimmers, not one; 85,222 padded
  calls from 26 of them, and 1,443 with other characters and no space.
- wspr.wsprdaemon_raw SOURCE-8 (C14-W1): late arrivals given with their window and calculation.
  7,737 spots arrived more than 604,800 s late, not about 12,000; 48.5% of the window carry the 1970
  default, not a quarter. SOURCE-13: dt up to 1,599 s, version 4.0's metric down to -378,000.
- wspr.wsprdaemon_raw version (C14-W2): every served form listed with its rows and dates, unprefixed
  3.3.1 and 3.3.2 and WD_3.3.2 from 2025-08-07 among them, as served strings, not allowed values.
- Wording: SOURCE-4 and SOURCE-16 of wspr.wsprdaemon_raw (the band_m 9999 rows; four NaN vertex
  longitudes), wspr.wsprdaemon_noise SOURCE-3 (the three servers of the 2024-10 fetch), and
  solar.dscovr's NCEI comparison (its window, and the Bz figures at +2 minutes).

The bronze re-audit (2026-12-19): every anomaly it found in the five failing tables is
recorded or given a silver rule, and scripts/bronze-checks/ reruns its checks against these figures.
Every count is measured on 2026-12-19 on the data before each table's horizon in run.sh.
- pskr.capture_bronze: OURS-5 now holds all 77 gaps in which the feed's sequence advanced and the
  capture received nothing (7,482,487; the 52 short ones were missing). SOURCE-4, new: the broker
  sent 3,708 messages twice after a restart; silver counts a sq once. OURS-6, new: the legacy
  bridge_event reject name. SOURCE-1 recounted with the full Maidenhead test (393,038).
- rbn.bronze: SOURCE-7, new: 20090224.zip holds 2009-02-23, and 2009-02-24 has no file. SOURCE-8,
  new: the 483 empty hours. frequency's precision is 10 Hz on 15,732,477 spots; band lists its
  codes, 3, 4 and 5 being off-band. SOURCE-2, -4 and -6 recounted (SNR 38,031; off-band 114,280;
  repeats 8,676,181). OURS-8, new: the stale table comment, corrected in src/10.
- solar.dscovr: SOURCE-2 to -5, new: the hours with no minute (29 outside OURS-2) and 966 partial
  hours; missing measurements; the components' magnitude above Bt; two polls NOAA padded with NUL
  bytes. Polls are kept from 2026-12-11 (OURS-3 applied).
- wspr.wsprdaemon_raw: SOURCE-6 rewritten: the callsign key was the wrong one; rows are unique with
  rx_id, so the 1,342,155,116 rows that repeat on the callsign key are a station's several receivers,
  not re-uploads. SOURCE-15 to -18, new: empty hours, out-of-range positions and receiver locators,
  spot noise, decoder figures. version, wd_ingested_at and azimuth described as served.
- wspr.wsprdaemon_noise: SOURCE-4 corrected: no rms_level is -999.9; 4,119 rows hold a level below
  -1,000. SOURCE-7 to -9, new: the 47 empty days and 1,242 empty hours, unnamed band labels, overload
  counts a billion or more. SOURCE-6 adds 21,206 locators of the right length that aren't Maidenhead.

The bronze acceptance audit. Major: the meaning of
wspr.wsprdaemon_raw `code` and `band` now depends on the row's day.
- wspr.wsprdaemon_raw (C14-05): WsprDaemon changed its format in 2025, and the contract described
  only the old one. From 2025-01-09 `code` is WsprDaemon's own mode number (2 is WSPR-2, not
  WSPR-15; 6, 16 and 31 are FST4W-300, -900 and -1800) and `version` is filled; from 2025-05-04
  `band` holds MHz on some rows and metres on others, and `band_m` holds metres or 0. New
  SOURCE-11 to 14 (the renumbering, the band mix, decoder figures outside their ranges, a receiver
  called 0). SOURCE-7 now reads each day's numbering and rejects code -1, which names no mode:
  102,658 rows off their grid, not the 1,011,410,044 the old numbering gives, which would have
  rejected a billion real spots. SOURCE-4 keeps 8 m (40.68 MHz).
  SOURCE-1 to 5 counted on the whole table; the summary and freshness check no longer describe the minute
  0-9 extract.
- wspr.wsprdaemon_noise (C14-06): SOURCE-4 (levels no receiver measures, -999.9 read as not
  measured), SOURCE-5 (odd-minute rows, flagged) and SOURCE-6 (locators not 4 or 6 characters), each with
  its curation; a freshness check. SOURCE-2 records 12-07 (2 rows fewer on wd30).
- dxpedition.catalog (C14-01): OURS-1 fixed in the catalogue file, one callsign per row, 398 rows
  for 346 operations, the calls GDXF's operation pages list where its list has none or shorthand.
  `qsos` is the operation's total, repeated on each of its calls. OURS-2 corrected and fixed: E51M
  operated in 2012, as its year says; its window was two years late. OURS-4, new and fixed: every
  window from GDXF was 6 or 7 hours late (UTC read as Mountain time), 332 rows.
- pskr.capture_bronze (C14-02): OURS-5, new, the gaps in which PSK Reporter's sequence advanced
  and the capture received nothing (a range of 7,166,158, 2026-09-27 to 12-17), stated, not
  filled; 12-17's cause fixed in ionis-apps 4.29.0. SOURCE-3, new, the gaps in which the feed
  itself sent nothing or next to nothing (at most 875), among them 10-17 16:02 to 19:43.
- Freshness rules set to when each source publishes and we fetch: rbn.bronze (C14-03) from 17:00
  UTC, after the 16:00 download and 16:30 load; solar.ssn_bronze (C14-04) the previous month, as
  SIDC publishes the daily series monthly, as a minimum date; solar.dscovr (C14-07) under 25 minutes, one 15-minute
  poll plus NOAA's lag.

WsprDaemon's servers disagree. Patch: the cause of two defects
corrected.
- wspr.wsprdaemon_raw SOURCE-10 and wspr.wsprdaemon_noise SOURCE-2 were read as WsprDaemon removing
  rows after we fetched. Counting every day on all three servers shows otherwise: for 2026-04-19 to
  05-21 wd20 holds a different copy from wd10 and wd30, which agree. Our files are a mix, one
  server per day, so a -verify against one server reads the same disagreement as "more" on some
  days and "fewer" on others. Both now say so, with the days we took from wd20.
- Curation of both (KI7MT 2026-12-18): bronze keeps the copy two of the three servers agree on. The
  wd20 days are fetched again with -refetch -consensus (ionis-apps 4.28.0); the outvoted copies are
  kept in raw history/. June's server-more days, where all three agree on a copy lacking a few of
  our rows, go the same way (raw SOURCE-8, noise SOURCE-1).

WsprDaemon against its servers. Minor: three new defects.
- wspr.wsprdaemon_raw SOURCE-10, new: 13 days WsprDaemon now holds 613,910 fewer spots of than it
  served us (12 days of May 2026 and 12-07), each day's counts listed; our files are kept.
- wspr.wsprdaemon_noise SOURCE-2, new: 9 days it now holds 114,120 fewer noise rows of (late April
  2026 and 05-17); kept. SOURCE-3, new: no noise for 2024-10, empty both at the fetch and at -verify.
- wspr.wsprdaemon_raw SOURCE-8 and wspr.wsprdaemon_noise SOURCE-1: late rows are now checked
  (-verify) and the days the server holds more of fetched again (-refetch, ionis-apps 4.27.0),
  not "no second fetch".

pskr standby captures. Minor: new values.
- pskr.capture_bronze and pskr.capture_ingest_log `file_path` may name a standby capture's file,
  `../<standby folder>/...`; from those only the messages the table lacked are loaded, and the load
  log's `rejects` says why each other line was not (`in_capture_already`, `standby_event`, `no_sq`).
- `scripts/verify_pskr_capture_ingest.sh` checks standby files against their load-log rows (section
  1b) instead of line for line, which they cannot meet; capture files are checked as before.

pskr gaps counted. Minor: two new defects.
- pskr.bronze OURS-3 (2026-02-25) measured from its files and counted over a stated window: about
  13.06 million spots never recorded, not 10 million.
- pskr.bronze OURS-6, new: 2026-05-07 18:28 to 05-08 01:33, the collector stalled; about 10.17 million
  spots never recorded.
- pskr.capture_bronze OURS-4, new: 2026-12-10, 93 s received by no capture (about 38,100 messages; sq
  is 99.1% dense, so a range is not a count); the 53,661 a second capture received are loaded, from a read-only file named with its SHA-256.

solar.dscovr OURS-1. Patch: counts and wording.
- OURS-1 measured again (12,510 rows written before 4.4.0, per column), its cause stated, and its fix
  changed: NULL restored by ionis-apps `dscovr-ingest -null-false-zeros`, the rows as they were kept
  first. The NCEI archive is no longer to be written into this table.
- density and temperature name OURS-1 as the other columns do.
- Reconciliation against the NCEI archive is checked (March 2026): proton density differs about 5.5
  times; a combined series and the right density are an open item.

## 5.2.0 (2026-12)

The writer of the versions tables, as the ionis-apps change built it (
B6). Minor: a new planned target (one hourly writer in place of five per-feed ones).
- The writer of all five versions tables is ionis-apps `solar-versions`, one program reading the
  kept copies in fetch order (hourly at :50; the backfill is the same program), not the bronze
  ingesters as 5.1.0 had it; solar.ingest_log and the DDL header say the same. Expected lag
  includes up to an hour for that run.
- SOURCE-1 on each: a baseline value is valid from its stored first_seen, which for a legacy copy
  is its recorded fetch time + 5 min 1 s. An observation with no
  eligible version takes the latest one, if any, flagged hindcast; with none, the value stays NULL.
- solar.kp_noaa_versions names its hole: 2026-12-11 00:00:52Z to 06:45:07Z, where only the unused
  live-history/ snapshots exist; a revision NOAA made in those hours has no version of its own.
- The package requires ClickHouse 26 or later, the version the versions DDL was proven on.

## 5.1.0 (2026-12)

Solar values as of when we first saw them. A daily index joined
by date leaks later revisions into training rows (HamSCI's review of the V28 plan); these tables keep
every version with its first-seen fetch time. Minor: new tables.
- New solar.kp_versions, solar.sfi_versions, solar.ssn_versions, solar.hp30_versions and
  solar.kp_noaa_versions: append-only; a load adds a row for a key only when its values differ
  from that key's latest version. first_seen is the fetch time of the kept raw copy. An SFI
  measurement is (observed_at, julian, carrington): 49 hours hold two readings, 13 of them with
  the same julian, told apart only by carrington.
- SOURCE-1 on each: as-of unknown before the raw layer (dated copies from 2026-12-11/12). Versions
  in the first kept copy have asof_known = 0 and first_seen = that copy's fetch time (an upper
  bound); valid as-of values from then on.
- Each versions table records withdrawals: a key a complete copy no longer holds gets a row with
  withdrawn = 1 (NOAA: only inside the copy's own 7-day span). first_seen is the response's
  receipt, rounded up to the millisecond; copies kept before the downloaders' fix get fetched_at +
  5 minutes + 1 second. copy_order (the
  copy's recorded fetched_at) decides which eligible version is newest. Only a copy in which every
  line parsed can withdraw; NOAA coverage runs from 00:00 UTC seven days before the fetch's date to the fetch, by its
  window policy. first_seen keeps
  milliseconds. NOAA Kp: history/ only, live-history/ is not used.
- solar.ingest_log: also one row per kept copy a versions loader processes, even when it adds
  none; versions freshness is measured on it.
- New solar.hp30_bronze: GFZ Hp30 and ap30 since 1985, every line a row, rebuilt each run.
  CC BY 4.0; credits and citations in its entry.
- solar.kp_noaa_versions is NOAA SWPC's estimated Kp, the nowcast; GFZ stays the source of record.

## 5.0.0 (2026-12)

wspr.bronze is the table wspr-reload builds swapped in for the
old one. Major: frequency's meaning changes from whole MHz to Hz.
- wspr.bronze: 19 columns. `frequency` is Hz; new `frequency_precision` ('Hz', or 'MHz' for
  the 26,501 rows from the 2026-05 export) and `source` (the input the row came from);
  `version` String; `code` Int8. Partitioned by `toYYYYMM(timestamp, 'UTC')`. The `planned`
  list is built and removed. About 13.27 billion rows.
- wspr.bronze writers: wspr-reload (history) and wspr-live-ingest (each day), one parser and
  one converter. wspr-turbo and wspr-backfill retired; the backfill's source entry removed
  (its spots are in the kept wspr.live files).
- wspr.bronze merge: the daily path is append-only by id. A held id keeps its row; wspr.live's
  later corrections arrive with the next reload. A -full run passes over the two cut daily files
  kept for audit by path and size.
- wspr.bronze OURS-1, 2, 3, 4, 5, 7, 8 done; OURS-9 done in part.
- wspr.bronze_uniform: OURS-2 (new, done): CREATE OR REPLACE VIEW, run again after a swap.
- wspr.v_data_integrity: OURS-1 and OURS-2 done (column_count 15; zero frequency in 'Hz' rows).
- wspr.ingest_log: wspr-live-ingest is its one writer, and records rows read and rejects;
  OURS-1 done.

## 4.5.0 (2026-12)

From the id-level diff of the full WSPR reload against wspr.bronze (every id range, measured
columns; 2026-12-14). Bronze 13,268,278,682 ids, the reload 13,274,300,789: +6,022,214 ids only
in the reload, all from wspr.live, and 107 only in bronze; no id is in bronze twice.
- wspr.bronze **SOURCE-21 (new):** the WSPRnet archive lacks spots wspr.live has: 2,445,125 ids in neither the
  archive nor bronze (so not counting any an earlier backfill recovered), less the 2026-01-03 burst
  (2025-01..2026-04): late uploads (one receiver, 1,088,789, about three weeks late) and a dropped
  hour (2026-01-17 14:00, +217,486).
- wspr.bronze **SOURCE-14:** 60,578 → 1,677,832. 2026-01-03 22:10-23:56: a burst of 1,618,131
  rows from one receiver, 877 distinct spots (1,617,254 duplicates within the burst),
  uploaded again under new ids over months.
- wspr.bronze **SOURCE-20:** now the source's frequency 0 from wspr.live and the archive:
  177,535 (wspr.live refetch only) → 178,614 kept by the reload (wspr.live 176,900, archive
  1,714). Cause of the wspr.live rows: one window,
  2025-05-07 09:44-15:10 (176,773 with no archive row kept; 176,772 with distance 0 after the
  merge). Curation unchanged.
- wspr.bronze `frequency` **empty_means:** with precision 'Hz', 0 is the source's own 0,
  frequency unknown, and silver rejects it; with 'MHz' (the 2026-05 export), 0 is a 2200 m or
  630 m frequency cut to whole MHz, a real spot banded from the export's code.
- wspr.bronze **SOURCE-19:** 2026-05-22 (wspr.live daily, no archive copy) shows the same
  pattern against bronze (636 rows); proposed: flagged, not cut, since nothing tells a wrong
  subsquare from a self-spot that day (decided with the fix package).
- wspr.bronze **OURS-4:** 91 → 118 archive lines with a negative frequency; 107 have no other
  copy, 11 have a wspr.live copy with frequency 0. `derived_from.merge` says rejection comes
  before source order, so those 11 keep the wspr.live row.

## 4.4.0 (2026-12)

From counting every wspr.live file against wspr.live's own daily counts, and the WsprDaemon bulk download:
- wspr.bronze **OURS-12 (new):** the wspr.live files hold fewer spots than wspr.live has. Daily
  files from 2026-08-01 are short 768,541 spots (cause not measured; late arrival after the 3-day settle window is likely),
  and bronze with them; two refetched days were cut short with no error in the file (402,887).
- wspr.bronze **SOURCE-17:** 405,505 → 31,126. The 400,402 ids on 2025-01-13 and 2025-09-22
  were our cut files, not wspr.live's gap: a clean fetch holds every id bronze does. Adds
  26,023 export-only ids on 2026-05-22.
- wspr.bronze **OURS-6:** 1,552,274 → 1,175,856; the 2026-08…11 shortfall it guessed at is OURS-12.
- wspr.bronze `derived_from.sources`: a third refetch folder (2026-12-13..14, 117 days) replaces
  the cut copies; only the newest folder's file for a day is an input. `merge` and
  `reconciliation` take the corrected SOURCE-17 counts.
- wspr.wsprdaemon_raw **SOURCE-9 (new):** half as many receivers from 2024-05-11, spots per
  remaining receiver unchanged; the cause is not yet checked.

## 4.3.0 (2026-12)

From comparing a fresh wspr.live refetch (508 days: 2025-01-01..2026-05-21, 2026-08-25 and 2026-12-01) with wspr.bronze:
- wspr.bronze `derived_from.merge` (new): the reload is a union of the archive, the wspr.live
  refetch and the daily files, keyed by id; the archive row wins; wspr.live duplicates keep the
  earliest time, then a non-zero distance, then the lowest row hash; frequency in Hz from every
  input, negatives rejected and counted; 2026-05 takes wspr.live's row for shared ids and marks
  the frequency of ids held only in bronze's own export as whole MHz.
- wspr.bronze `planned` (new): frequency in Hz; a `frequency_precision` column ('MHz' only for
  rows from the 2026-05 export); a `source` column naming each row's input.
- wspr.bronze `open` (new): how wspr.silver holds a row with no frequency in Hz (proposal:
  frequency_hz null, band from bronze's band code), and its flag for a receiver locator cut to 4
  characters.
- wspr.bronze `reconciliation`: after a reload, each day's ids equal the union of the inputs'
  ids less the counted rejects.
- wspr.bronze `derived_from.merge`: an id in several inputs is taken from the first of archive,
  refetch, daily files, 2026-05 export, after each input keeps one copy of an id it repeats. The
  export's band code is kept for its 'MHz' rows, and silver takes their band from it.
- wspr.bronze `derived_from.sources`: the wspr.live refetch and the 2026-05 export are reload
  inputs, kept unaltered; after the reload the table is reproducible in full.
- wspr.bronze **SOURCE-17 (new):** wspr.live lacks 405,505 ids bronze holds, on eight days:
  405,027 from the monthly archive and 478 whose only copy is the 2026-05 export.
- wspr.bronze **SOURCE-18 (new):** wspr.live lists 2,371 ids twice (2,368 as the same spot 60 s
  apart).
- wspr.bronze **SOURCE-19 (new):** on 13 days wspr.live gives the transmitter's locator as the
  receiver's (10,883 ids) and 6-character transmitter locators (1,364).
- wspr.bronze **SOURCE-20 (new):** 177,535 wspr.live spots with frequency 0.
- wspr.bronze OURS-11 now covers all five days the wspr.live download saved cut short, fixed in
  ionis-apps 4.18.0; OURS-10 records the refetch and the 2026-05 export; OURS-8 no longer says
  the newest archive month is 2026-05 as if WSPRnet had stopped: it still publishes.

## 4.2.0 (2026-12)

- wspr.wsprdaemon_raw `azimuth`, `rx_azimuth`: **Float32** (were Int16). WsprDaemon serves them as
  Int16 in its early files and Float32 in later ones; Int16 would cut a fraction off without a word
  (OURS-3, new; no row affected, every value so far a whole degree or -999). src/53 changes an
  existing table in place.
- wspr.wsprdaemon_raw **SOURCE-8 (new)**, wspr.wsprdaemon_noise **SOURCE-1 (new):** rows that reach
  WsprDaemon after a day is fetched (once, at 8 days old) are not in its file: about 0.01% of
  spots, under 0.01% of noise, measured over 60 days; a quarter of spot rows carry WsprDaemon's
  1970 ingested_at default, so their arrival is unknown.
- Both: the writer is wsprdaemon-download's whole-day files (ionis-apps 4.17.0), 8 days behind.
- wspr.wsprdaemon_raw `derived_from`: one file per table and day; the whole days replace the minute
  0-9 extract by a --full reload and a swap, which waits until every day the live table holds has
  its whole day in the new one; the extract is kept outside the loader's folder.

## 4.1.0 (2026-12)

From an independent review:
- wspr.wsprdaemon_raw **SOURCE-7 (new):** 23 spots start off their mode's transmission grid (15
  WSPR-2 and 4 FST4W-120 on odd minutes, 4 FST4W-300 at :01 or :03); reject from silver.
- wspr.wsprdaemon_raw `time`: a whole minute within the file's UTC day, on the mode's grid (even
  minutes for WSPR-2 and FST4W-120, every 5 for FST4W-300, 15 for WSPR-15 and FST4W-900, 30 for
  FST4W-1800); minutes 0-9 is the first extract's property, not the table's.
- wspr.wsprdaemon_ingest_log: a failed insert is not a rollback; rows written before the failure can
  remain. The loader refuses a file the table holds any row for (by file_path, at any time) while
  the log has no record of it, until a reload removes them.
- pskr.capture_bronze `extra`: src/50 applies the corrected comment to an existing table.
- pskr.capture_bronze `extra`: a null for a text column (md, sc, sl, rc, rl, b) is an empty string,
  since those columns can't hold NULL; a null and an empty string are the same there.
- wspr.silver's changed_in is 4.0.1, where its noise source and spot id were last changed.
- README: all times are UTC, a plain DateTime included, since the server runs in UTC; the README no
  longer names a version, which had stayed at 1.1.0.

## 4.0.1 (2026-12)

- wspr.silver: the opportunity rows' noise is WsprDaemon's, in dBm in 1 Hz as WsprDaemon defines it;
  that is the definition the noise-floor rule uses.

## 4.0.0 (2026-12)

**Major: wspr.wsprdaemon_raw `id` and `ingested_at` change meaning.** `id` was 0 on every row and is
now WsprDaemon's own spot id; `ingested_at` was WsprDaemon's 1970-01-01 default and is now our load
time, with WsprDaemon's value kept as `wd_ingested_at`. Nothing read the table yet.

**WsprDaemon loader (wsprdaemon-ingest).**
- wspr.wsprdaemon_raw is WsprDaemon's `spots` table in general, not shaped around the minute 0-9
  extract that is its first content: every column as served, WsprDaemon's units, one row per receiver.
  **OURS-1 fixed:** the 0 in `id` was ours. WsprDaemon's id is an ALIAS (a hash of the spot), so its
  exports never hold it and our loader filled the gap with 0; it is now the same ALIAS, and matches
  WsprDaemon's id on a sample. **OURS-2 fixed:** the loader is merged and packaged, and loads from the
  kept files with a load log; downloading moves to a separate WsprDaemon downloader. New columns `file_path` and
  `wd_ingested_at`; noise units stated as WsprDaemon defines them (dBm in 1 Hz, receiver-calibrated);
  the table comment no longer points to the non-existent wspr.backfill_wsprdaemon.
- **New wspr.wsprdaemon_noise:** WsprDaemon's `noise` table as served, with `band` as WsprDaemon
  names it (text: metres, 60eu/80eu, time-station channels). The input for silver's opportunity rows;
  empty until the WsprDaemon downloader keeps its files.
- **New wspr.wsprdaemon_ingest_log:** one row per file, with reconciliation from the file's own
  Parquet footer (rows_read = row_count, nothing rejected).
An existing table moves by a reload playbook (`wsprdaemon-reload.yml`): the files are reloaded beside the live
table, compared day by day, then swapped in.

## 3.1.0 (2026-12)

**PSK Reporter capture loader (pskr-capture-ingest).**
- pskr.capture_bronze **OURS-1, OURS-2, OURS-3 fixed:** a JSON null for a field with a column is that
  column's NULL only, so `extra` holds nothing but fields without a column (106,991,392 rows held
  `rp`/`ra` nulls there); a time DateTime can't hold is NULL with the value in `extra`, never wrapped
  (the feed's t_tx -15 had become 2106-02-07); `ingested_at` has a comment (src/50). The OURS-1 count
  is corrected to 106,991,392.
- pskr.capture_ingest_log records reconciliation for every load: one row per line, so rows_read =
  row_count with no rejects.
An existing table moves by a reload playbook (`pskr-capture-reload.yml`): the capture files are reloaded beside
the live tables, compared file by file, then swapped in.

## 3.0.0 (2026-12)

**Major: contest.log_metadata `claimed_score` changes meaning**, UInt32 with 0 for a missing score →
Nullable(Int64) with NULL for a missing or unreadable one. A reader that filtered on 0, or expects an
integer in every row, has to change.

**Contest loader (contest-ingest).**
- contest.bronze **OURS-1, OURS-2 fixed:** every change the parser makes is tagged in `patches`
  (call-upcased, mode-upcased, nbsp-replaced, call-from-header, their-call-positional, time-z-dropped,
  time-seconds-dropped, time-digits-cut, time-zero-padded, date-us-format, frequency-fraction-dropped).
  Upper-casing touches ASCII letters only, so 173 callsigns keep their bytes as sent instead of U+FFFD.
  Every file is in the load log, one with no QSO line as 0 read and 0 loaded. A frequency UInt32 kHz
  can't hold is parse-failed, never wrapped.
- contest.log_metadata **OURS-1, OURS-2, OURS-3 fixed:** contest-ingest writes it, one row per log in
  the same pass as bronze. `claimed_score` UInt32 → **Nullable(Int64)**: signed, NULL when absent or
  unreadable (it was 0, and -1 wrapped to 4294967295). Values are upper-cased as before; the spec
  wording said "as written" and now says what the table holds.
- contest.ingest_log records reconciliation (rows_read, rejects) for every load; `file_size` may be 0
  (an empty log is recorded too). src/31 creates `skipped_rows`, which the live table had and the DDL
  did not; src/51 adds it to an existing table.
- contest.log_metadata `contest` is upper-cased, and empty when the log has no CONTEST header.
- contest.bronze: an empty `patches` names no change; whitespace between fields is not kept.
An existing database moves by a reload playbook (`contest-reload.yml`): the archive is reloaded beside the live
tables, compared file by file, then swapped in.

## 2.0.0 (2026-12)

**Major: rbn.bronze changes two columns' meaning.**
- `frequency` UInt32 whole kHz → **UInt64 Hz**, so RBN's tenth of a kHz is kept (OURS-1).
- `speed` UInt16 → **Int16**, so a negative speed is kept as sent instead of 0 (OURS-3).
src/10 creates the new layout. An existing table moves by a reload playbook (`rbn-reload.yml`): every daily
file is reloaded into a table beside it, compared day by day, then swapped in. Readers of
rbn.bronze.frequency that expect kHz divide by 1000 (populate_dxpedition_paths.sh does, by the
column's type).

**Load reconciliation**. Each bronze load log (wspr, rbn, contest, pskr capture) gains
`rows_read` and `rejects`: every row read from a raw file is loaded or rejected for a counted reason,
so `rows_read = row_count + rejects` for each file, and raw rows = bronze rows + rejects for each
source. A loader that records them refuses to record a file whose numbers do not add up. Today that
is rbn-ingest only; the WSPR, contest and PSK Reporter loaders follow. `rows_read` NULL means not
measured, whenever the file was loaded.
- **rbn.bronze OURS-6** (new): 2009-02-26 was never loaded and 2009-02-25 is held twice; one zip
  carries two days and only the first was read.
- **wspr.bronze OURS-10, OURS-11** (new): raw files lost or cut short. The 2026-05 archive was
  replaced by a one-day copy on 2026-05-24, so May 2-21 have no raw file; the 2026-08-25 wspr.live
  file ends in the server's timeout error. Both days are refetched before the reload.
- **rbn.bronze OURS-7** (new): a spot exactly on a band edge (5287.2 kHz) was put outside the band
  by a floating-point division; 8 spots.
- **rbn.bronze OURS-1..4** name their fix: Hz, signed speed, the reload, and the cause of the triple
  load (a partition drop that matched no file name).

## 1.1.0 (2026-12)

**Privacy: published data is anonymous** (our GDPR statement; Recital 26), and PSK Reporter's
permission is recorded.
- **Only gold is published.** Bronze and silver may hold station identifiers and are never published.
  `--check` refuses a `published` entry on a non-gold table, and requires `privacy` on every one.
- **Every published signature set**, planned v2 (WSPR, RBN, DXpedition, PSK Reporter, contest):
  - no station identifier of any kind, plain or hashed;
  - at least 3 distinct transmitting stations per published cell, with cells below that dropped or
    merged, and counted.
  This replaces 1.0.0's "station identity carried through (hashed when published)".
- **Six figures published today from bronze or silver** are now defects (OURS), with fixes:
  - ham-stats.com's RBN, PSK Reporter and contest totals, and its logging-program figures;
  - the v1.0 dscovr dataset and ham-stats.com's solar-wind panel;
  - the v1.0 balloon callsign list (1,495 callsigns): withdrawn from v2, with the method published
    instead; v1.0 stays as published.
- **DXpedition signatures: exempt from the transmitter rule.** A DXpedition is a public operation
  meant to be heard, so it is published by name. Receivers appear only as grids, at least 3 distinct
  receivers per cell, and individual QSO logs are never published.
- **PSK Reporter:** the operator's permission (email, 2026-03-02) is the pskr entry's `terms`, in its
  exact wording. A mode dimension is within it.
- **`published` entries carry `privacy`,** and may carry `terms`.

## 1.0.0 (2026-12)

The first version. The measured figures in it come from a field audit of every column in December 2026.

- **57 tables.**
  - **54 built**, across wspr, rbn, pskr, contest, solar, dxpedition, validation and training. Every
    column matches the live table.
  - **3 planned:** `wspr.silver`, `rbn.silver` and `pskr.silver`.
- **Layers:**
  - raw: the source's own bytes;
  - bronze: what the source sent, kept as sent;
  - silver: curated, one row per observation, never aggregated;
  - gold: what the model and the public figures read;
  - meta: load logs, check views and run records.
- **Reject or flag.** Curation rejects what is physically impossible or isn't a real observation,
  and counts each class. It flags, and keeps, what could be real but is unusual.
- **Defects are of two kinds:**
  - **ours:** damage our pipeline did, each with its fix;
  - **source:** garbage that arrived, each with how curation handles it.
- **Planned v2 targets** for the signature sets and silver tables, from the V28 data requirements:
  - station identity and transmit power kept;
  - per-signature station and coverage counts;
  - FST4W in its own set;
  - room for opportunity rows;
  - same-square RBN cells flagged, not dropped;
  - PSK Reporter kept a separate source;
  - no invented contest SNR.
- **Every published figure** says where it is published and which spec version it conforms to.
