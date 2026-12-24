# Verification matrix

Every requirement in [LAKE](LAKE.md) and [VALIDATION](VALIDATION.md), the check that proves it, and
where it stands. `python3 docs/spec/verification.py` fails if a requirement is missing here, listed
twice, or listed here but not in a chapter, or if a row claims more than its evidence.

**Status:** `specified` (written, not built), `implemented` (built; evidence names where), `verified`
(built, and its check runs in `make test` or on a schedule). A check marked *(to write)* does not
exist yet.

| Requirement | What it says | Check | Status | Evidence |
|---|---|---|---|---|
| IONIS-LAKE-0001 | zone, then source or qualified table, then Hive partition | lake layout check (to write) | specified |  |
| IONIS-LAKE-0002 | raw kept byte for byte, never edited | receipt checksums against the files (to write) | specified |  |
| IONIS-LAKE-0003 | materialized tables as zstd Parquet, typed from the YAML | type mapping checked against the DDL (to write) | specified |  |
| IONIS-LAKE-0004 | files named by content hash, never overwritten | manifest files re-hashed (to write) | specified |  |
| IONIS-LAKE-0010 | receipt at fetch time, microseconds, unknown stated | collector receipt test (to write) | specified |  |
| IONIS-LAKE-0011 | a refetch is a new rev= folder | collector revision test (to write) | specified |  |
| IONIS-LAKE-0012 | spool untouched until the lake verifies; retry; backlog alert | sync test with a failed transfer (to write) | specified |  |
| IONIS-LAKE-0013 | active revision chosen by a manifest | reader ignores unlisted revisions (to write) | specified |  |
| IONIS-LAKE-0020 | kept state versioned, never overwritten | state versions re-hashed (to write) | specified |  |
| IONIS-LAKE-0021 | certified opening inventory | the inventory and its gap list (to write) | specified |  |
| IONIS-LAKE-0030 | three identities: checksum, spec version, manifest hash | manifest schema check (to write) | specified |  |
| IONIS-LAKE-0031 | one manifest per generation, every file listed | manifest completeness check (to write) | specified |  |
| IONIS-LAKE-0032 | canonical JSON, SHA-256, its own format version | manifest round-trip test (to write) | specified |  |
| IONIS-LAKE-0033 | catalog generated from manifests | catalog regenerated and compared (to write) | specified |  |
| IONIS-LAKE-0034 | commit conditions, manifest written last | interrupted-export test (to write) | specified |  |
| IONIS-LAKE-0035 | readers see only committed generations | reader test on an uncommitted generation (to write) | specified |  |
| IONIS-LAKE-0036 | through V28, ClickHouse builds and the lake commits by export | the export runner (to write) | specified |  |
| IONIS-LAKE-0050 | raw adds revisions only | as IONIS-LAKE-0002 | specified |  |
| IONIS-LAKE-0051 | bronze accounts for every input, records revisions read | bronze reconciliation per table spec | specified |  |
| IONIS-LAKE-0052 | silver enforces its prerequisites, gap register by build ID | WsprDaemon RULE-1 cases | implemented | the year-finality PR: both WsprDaemon builders take the register's build_id and leave out its partial days, counted apart by the runner; RULE-1 case "a day the gap register marks partial is left out" in both |
| IONIS-LAKE-0053 | no per-row values computed from squares (path_class excepted) | `make test`: silver DDL matches its build SQL; geometry known answers | implemented | ionis-core#112: wspr.silver and wspr.wsprdaemon_silver; the year-finality PR: the pskr, rbn and contest specs (distance_km, is_same_square) |
| IONIS-LAKE-0054 | the extract computes geometry for unheard pairs | E2 case with a pair absent from path_geometry (to write) | specified |  |
| IONIS-LAKE-0055 | gold aggregates under Privacy | `specgen.py --check` (privacy statement per published entry) | implemented | the check sees the spec, not the data |
| IONIS-LAKE-0060 | rebuild what changed, in any year; gap register every run | standing-build test (to write) | specified | in part, by the year-finality PR: the gap register is built every run, and every year not yet final is rebuilt whole; rebuilding only changed days, and reopening a final year, wait for the manifests |
| IONIS-LAKE-0061 | a year is final only after its settling windows | year finality check | implemented | the year-finality PR: `final_from` and `done_already` in build_production.sh, checked by scripts/silver-checks/year_final_check.sh (`make test`) |
| IONIS-LAKE-0062 | new rule, list or geometry = full rebuild | runner migrate log | implemented | ionis-core#112 (`migrate` row) |
| IONIS-LAKE-0070 | independent copy of irreplaceable data, restores tested | restore drill (to write) | specified |  |
| IONIS-LAKE-0071 | drop a database copy only after a verified restore | per-dataset restore record (to write) | specified |  |
| IONIS-LAKE-0072 | acceptance test on one December month | the acceptance run | specified |  |
| IONIS-LAKE-0073 | a release's inputs and scores recovered without the database | release recovery run | specified |  |
| IONIS-LAKE-0080 | extracts immutable, name their generation | extract manifest check (to write) | specified |  |
| IONIS-LAKE-0081 | three trial states; unknown never negative; conservation | E2 trial-state cases (to write) | specified | E2 contract |
| IONIS-LAKE-0082 | runs pin everything and append | run record check (to write) | specified |  |
| IONIS-LAKE-0083 | a release states its promise and keeps its extract | release index check (to write) | specified |  |
| IONIS-LAKE-0090 | published data only from gold, privacy-checked cells | export cell check (to write) | specified |  |
| IONIS-LAKE-0091 | a public reference experiment from published gold | the reference experiment | specified |  |
| IONIS-LAKE-0092 | a release index links everything | release index check (to write) | specified |  |
| IONIS-VAL-0001 | protocol fixed before fitting | the model plan's committed protocol | specified | V28: IONIS-V28-PLAN M0 |
| IONIS-VAL-0002 | sealed set scored once, access logged | sealed-set access log | specified | V28: sealed from 2026-06-01 |
| IONIS-VAL-0003 | held-out after cutoff and buffer; random split is fit | split configuration check | specified | V28: cutoff 2025-11-15, 14-day buffer |
| IONIS-VAL-0010 | score known trial states; unknown excluded and counted | scoring test (to write) | specified |  |
| IONIS-VAL-0011 | proper score as skill over training climatology; calibration | scoring test (to write) | specified |  |
| IONIS-VAL-0012 | uncertainty by episode and station or path group | scoring test (to write) | specified |  |
| IONIS-VAL-0013 | cross-source results labelled | report check | specified |  |
| IONIS-VAL-0020 | VOACAP on held-out paths only, inputs recorded | baseline run record | specified | V28 plan: never on training paths |
| IONIS-VAL-0021 | VOACAP reliability vs reception, strength vs decodes | baseline scoring | specified |  |
| IONIS-VAL-0022 | persistence and the previous model on unseen cases | baseline scoring | specified | V28: V22-gamma from 2026-02-22 |
| IONIS-VAL-0023 | VOACAP run locally, never redistributed | release contents check | specified |  |
| IONIS-VAL-0030 | continuous scoring after release | scheduled scoring run | specified |  |
| IONIS-VAL-0031 | each comparison recorded with checksums | comparison record check | specified |  |
| IONIS-VAL-0032 | every finding routed; community recommendations answered | issue or plan item per finding | specified |  |
| IONIS-VAL-0040 | the validation report's contents | report check | specified |  |
