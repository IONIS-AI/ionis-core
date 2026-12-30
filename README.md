# ionis-core

**The IONIS Data Spec, the ClickHouse schemas, and the build and checks of IONIS's raw and cleaned data**

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](https://www.gnu.org/licenses/gpl-3.0)
[![COPR](https://img.shields.io/badge/COPR-ki7mt%2Fionis--ai-blue)](https://copr.fedorainfracloud.org/coprs/ki7mt/ionis-ai/)
[![Platform: EL9](https://img.shields.io/badge/Platform-EL9-green.svg)](https://rockylinux.org/)

## Status (December 2026)

- **Raw layer ("bronze"): accepted.** All 24 tables, about 31.9 billion rows, passed an independent audit on 19 December.
- **Cleaned layer ("silver"): WSPR, WsprDaemon and solar are built.** 13.3 billion WSPR reports, linked to
  WsprDaemon's, with a station registry and the evidence needed to say when a path was *not* heard. An independent
  audit rejected it twice, then accepted it with fixes on 30 December.
- **Not built yet:** the cleaned Reverse Beacon Network, PSK Reporter and contest tables. Their rules and test
  cases are written.
- **Next:** V28-Spectre, in [ionis-training](https://github.com/IONIS-AI/ionis-training), learns from silver. It has not been trained yet.

How the layers work: **bronze** holds what each source sent, defects included. **Silver** rejects only the
impossible, keeps every rejected row with its reason, and flags the doubtful. **Gold** tables are derived from
those layers; today's published version 1 signatures predate silver.

## Package Contents

This package installs:

```text
File                       Path                              Description
ionis-db-init              /usr/bin/                         Database initialization script
ionis-env                  /usr/bin/                         Environment variables setup
ionis-core.conf            /etc/ionis-core/                  Site configuration (ClickHouse host and so on)
*.sql (63 files)           /usr/share/ionis-core/ddl/        ClickHouse DDL schemas
populate_* (18 files)      /usr/share/ionis-core/scripts/    Population scripts
verify_*.sh (9 files)      /usr/share/ionis-core/scripts/    Ingest and schema audits
adif_tier.py, pg/*.sql     /usr/share/ionis-core/            PostgreSQL ADIF tier and its generator
*.tsv, *.json              /usr/share/ionis-core/data/       Expected schema, DXpedition catalogue, ADIF checksums
```

### Database Schemas

```text
DDL                               Creates
-----------------------------------------
01-wspr_schema_v2.sql             wspr: bronze, v_schema_contract, v_data_integrity; (function): fn_wspr_validate_schema_v2, fn_wspr_expected_struct_size
02-solar_indices.sql              solar: (database only; solar.bronze retired 2026-09-22)
04-data_mgmt.sql                  data_mgmt: config
05-geo_functions.sql              geo: v_grid_validation_example
06-lab_versions.sql               data_mgmt: lab_versions, v_lab_versions_latest
07-callsign_grid.sql              wspr: callsign_grid
10-rbn_schema_v1.sql              rbn: bronze
11-contest_schema_v1.sql          contest: bronze
12-signatures_v1.sql              wspr: signatures_v1
13-training_stratified.sql        wspr: gold_stratified
14-training_continuous.sql        wspr: gold_continuous
15-training_v6_clean.sql          wspr: gold_v6
16-validation_step_i.sql          validation: step_i_paths, step_i_voacap
17-rbn_ingest_log.sql             rbn: ingest_log
18-validation_quality_test.sql    validation: quality_test_paths, quality_test_voacap
19-dxpedition_synthesis.sql       dxpedition: catalog; rbn: dxpedition_paths
20-signatures_v2_terrestrial.sql  wspr: signatures_v2_terrestrial
21-balloon_callsigns_v2.sql       wspr: balloon_callsigns_v2
22-pskr_schema_v1.sql             pskr: bronze
23-contest_signatures.sql         contest: signatures
24-rbn_signatures.sql             rbn: signatures
25-live_conditions.sql            wspr: live_conditions
26-validation_model_results.sql   validation: model_results
27-mode_thresholds.sql            validation: mode_thresholds
28-pskr_ingest_log.sql            pskr: ingest_log
29-rbn_dxpedition_signatures.sql  rbn: dxpedition_signatures
30-wspr_ingest_log.sql            wspr: ingest_log
31-contest_ingest_log.sql         contest: ingest_log
32-training_runs.sql              training: runs, epochs
33-solar_dscovr.sql               solar: dscovr
34-solar_iri_lookup.sql           solar: iri_lookup
35-dxpedition_contest_paths.sql   validation: dxpedition_contest_paths
36-pskr_signatures.sql            pskr: signatures
38-wspr_bronze_uniform.sql        wspr: bronze_uniform
39-validation_sfi_audit.sql       validation: sfi_audit_runs, tst900_results
40-contest_log_metadata.sql       contest: log_metadata
41-contest_silver.sql             contest: silver
42-solar_kp_bronze.sql            solar: kp_bronze
43-solar_sfi_bronze.sql           solar: sfi_bronze
44-solar_ssn_bronze.sql           solar: ssn_bronze
46-solar_silver.sql               solar: silver_v1 (retired: the old 3-hourly solar.silver)
47-contest_parse_rejects.sql      contest: parse_rejects, v_parse_rejects_by_reason
48-solar_dscovr_archive.sql       solar: dscovr_f1m_bronze, dscovr_m1m_bronze, ingest_log
49-solar_goes_xrs_bronze.sql      solar: goes_xrs_1m_bronze
50-pskr_capture_bronze.sql        pskr: capture_bronze, capture_ingest_log
51-ingest_log_reconcile.sql       alters wspr.ingest_log, rbn.ingest_log, contest.ingest_log, pskr.capture_ingest_log
52-wsprdaemon.sql                 wspr: wsprdaemon_raw, wsprdaemon_ingest_log, wsprdaemon_noise
53-wsprdaemon_azimuth_float.sql   alters wspr.wsprdaemon_raw
54-solar_asof_versions.sql        solar: kp_versions, sfi_versions, ssn_versions, kp_noaa_versions, hp30_bronze, hp30_versions
55-source_daily.sql               data_mgmt: source_daily, source_daily_refresh
56-geometry_functions.sql         (functions): ionis_geo_* — the silver path geometry and solar features (docs/spec/GEOMETRY.md)
57-decoder_generation.sql         (functions): ionis_decoder_* — the silver decoder-generation mapping (wspr.silver RULE-21)
60-silver_gap_register.sql        data_mgmt: gap_register and its inputs (loads, day status, kept files, recorded days)
61-silver_balloon_list.sql        wspr: balloon_list, balloon_list_days
62-silver_wsprdaemon.sql          wspr: wsprdaemon_silver, wsprdaemon_silver_rejects
63-silver_wsprdaemon_noise.sql    wspr: wsprdaemon_noise_silver, wsprdaemon_noise_silver_rejects
64-silver_wspr.sql                wspr: silver, silver_rejects, silver_reupload_uncertain
65-silver_wsprdaemon_link.sql     wspr: wsprdaemon_link
66-silver_station.sql             station: site, device, site_evidence, site_end_code
67-silver_path_geometry.sql       wspr: path_geometry
68-silver_solar.sql               solar: silver (generated from scripts/silver/solar.silver/ddl.sql)
69-silver_transmission_evidence.sql wspr: transmission_evidence (generated from scripts/silver/wspr.transmission_evidence/ddl.sql)
```

The table above lists `src/*.sql`. `scripts/verify_schema_complete.sh` checks the DDL against the
live database in both directions: a table with no DDL here, or DDL here with no table. Run it after
any schema change. **Everything in `src/` is applied**: the `Makefile` and `ionis-core.spec` both glob
`src/*.sql`, so deleting a table without deleting its DDL means the next apply brings it straight back.

## The IONIS Data Spec

**What every table should contain is defined by the IONIS Data Spec:
[docs/IONIS-DATA-SPEC-TABLES.md](docs/IONIS-DATA-SPEC-TABLES.md).** It is authoritative; if another
document disagrees with it, that document is wrong.

- One YAML file per table in [`docs/spec/`](docs/spec/): 80 tables from raw to model-facing, 8 of them retired.
- For every column: type, meaning, allowed values, unit. For every table: its sources, whether it can
  be rebuilt, the one program that writes it, and what reads it.
- Every known defect, classed **SOURCE** (it arrived that way; bronze keeps it) or **OURS** (damage the
  pipeline did), with the rows affected and the treatment.
- The readable page and [`data/expected-schema.tsv`](data/expected-schema.tsv) are generated from the
  YAML by `docs/spec/specgen.py`; `ionis-db-init` checks the database against the expected schema, and
  `specgen.py --check` fails when either file is out of date.
- Versioned separately from this package: see [`docs/spec/VERSION`](docs/spec/VERSION) and
  [`docs/spec/CHANGELOG.md`](docs/spec/CHANGELOG.md).

The design behind it is in [docs/IONIS-DATA-SPEC.md](docs/IONIS-DATA-SPEC.md).
[docs/DATA-DICTIONARY.md](docs/DATA-DICTIONARY.md) is the earlier lineage record (September 2026),
kept for its history; where it and the spec differ, the spec is right.

## Bronze checks

[`scripts/bronze-checks/`](scripts/bronze-checks/) holds 75 read-only checks that test the data against
the spec: counts against source files and load logs, duplicates on the spec's identity keys, ranges and
impossible values, hour-by-hour gaps against those the spec records, and freshness. They cover the five
bronze tables that needed fixes during the independent bronze acceptance audit of December 2026
(`pskr.capture_bronze`, `rbn.bronze`, `solar.dscovr`, `wspr.wsprdaemon_raw`, `wspr.wsprdaemon_noise`);
all 24 bronze tables passed that audit. Value counts stop at the date the spec's figures were measured,
so later loads don't change them.

```bash
scripts/bronze-checks/run.sh rbn.bronze wspr.wsprdaemon_raw   # named tables
scripts/bronze-checks/run.sh                                   # all five
```

Each check prints `PASS`, `DIFF` (the table holds something the spec does not account for: a finding)
or `REGISTER` (a figure the spec records without a single value to compare). They run from a checkout and are not packaged.

## Building silver

[`scripts/silver/`](scripts/silver/) holds the build SQL for each cleaned table, and `build_production.sh` runs the
steps in order: data gaps, balloon list, the WSPR and WsprDaemon years, path geometry, station registry, station
codes, solar and transmission evidence. Each step reconciles before it is published. Its header lists every step.
"Not heard" is a query, not a table: [`scripts/silver/wspr.opportunity/`](scripts/silver/wspr.opportunity/).

## Silver checks

[`scripts/silver-checks/production/`](scripts/silver-checks/production/) re-proves each built silver
table's reconciliation from its spec on production, read-only, in the bronze checks' format: every
bronze row in silver or one rule's rejects, by id or key, on every day a build names (wspr.silver and
the WsprDaemon tables); the link one row per WsprDaemon row; every pair of squares once in
path_geometry; solar.silver against its versions tables; transmission_evidence's keys every month and
its whole (key, receiver, source, ambiguity) set on two sample days; the trials query against a second,
independent enumeration of the trials from the spec (every key, state, reason, snr and evidence count,
both directions) on five days holding gaps and both sides of 2023-01-16; receiver health on a sample
day. A skipped, empty or stale input is a `DIFF` too: every step published, each after what it
reads, and silver within a day of bronze. Rebuild a stale step (`scripts/silver/build_production.sh`)
and run again before reading a `DIFF` as a defect. Rejects per rule per day over five times their
28-day median, in the newest 90 days, are a `REGISTER`: a new source defect to look at, not a silver one.

```bash
make silver-check                                            # all of them (about 10 min)
make silver-check TABLES="wspr.silver solar.silver"          # named ones
SAMPLE_DAY=2025-06-01 scripts/silver-checks/production/run.sh   # the sample day (the default)
OPP_DAYS="2024-12-02" scripts/silver-checks/production/run.sh wspr.opportunity   # the trials' days
```

The known-answer cases (`make test`, `scripts/silver-checks/run_cases.sh`) compare every output row,
so a row no expectation names is a difference. An assertion the runner can't execute is listed as
skipped, never passed. Acceptance runs them with `--accept`, which also fails on a mandatory skip (any
not owned by E2):

```bash
bash scripts/silver-checks/run_cases.sh --accept
```

## Installation

### From COPR (Recommended)

```bash
# Enable the repository
sudo dnf copr enable ki7mt/ionis-ai

# Install
sudo dnf install ionis-core
```

### From Source

```bash
git clone https://github.com/IONIS-AI/ionis-core.git
cd ionis-core
make build
sudo make install
```

## Usage

### 1. Start ClickHouse

```bash
sudo dnf install -y clickhouse-server clickhouse-client
sudo systemctl enable --now clickhouse-server
clickhouse-client --query="SELECT version()"
```

### 2. Initialize the Database

```bash
ionis-db-init
```

**Options:**
```
--dry-run        Show what would be done without executing
--force          Drop and recreate tables (DESTROYS DATA)
--auto-confirm   Skip confirmation prompts (for automation)
--stamp-version  Record installed version in data_mgmt.lab_versions
```

### 3. Load Environment Variables

```bash
source /usr/bin/ionis-env
```

**Variables exported:**
```
CLICKHOUSE_HOST=localhost
CLICKHOUSE_PORT=9000
CLICKHOUSE_DB=wspr
DDL_PATH=/usr/share/ionis-core/ddl
```

## Upgrading from ki7mt-ai-lab-core

The `ionis-core` package includes `Obsoletes: ki7mt-ai-lab-core < 3.0.0`, so a standard `dnf upgrade` will seamlessly replace the old package. Scripts are renamed:

- `ki7mt-lab-db-init` -> `ionis-db-init`
- `ki7mt-lab-env` -> `ionis-env`

## Testing

```bash
make build    # Process templates
make test     # Check the build output (substitutions, permissions, syntax)
```

The silver checks in `make test` (Test 11 on) run SQL in ClickHouse's local mode, with no server and
no network: `clickhouse-local` where it is installed (the ClickHouse RPM), otherwise `clickhouse local`
(Homebrew's cask installs only `clickhouse`). Without either they fail, never skip, with "needs
clickhouse-local or clickhouse": a FAIL there on a host without ClickHouse is not a regression.
Versions differ between hosts; the production database host is the reference when
results differ.

---

## License

GPL-3.0-or-later - See [COPYING](COPYING)

## Author

Greg Beam, KI7MT

## Links

- **GitHub:** https://github.com/IONIS-AI/ionis-core
- **COPR:** https://copr.fedorainfracloud.org/coprs/ki7mt/ionis-ai/
- **Issues:** https://github.com/IONIS-AI/ionis-core/issues
