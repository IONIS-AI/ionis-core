# Lake and pipeline (LAKE-SPEC-001)

**A chapter of the IONIS Data Spec, normative, draft 0.3.** It carries the Data Spec's version (from
7.0.0). Requirements are numbered `[IONIS-LAKE-NNNN]`, and each one is listed in
[VERIFICATION.md](VERIFICATION.md) with the check that proves it. A citation is checked against this
file, never recalled.

This chapter sets how IONIS data is laid out, identified and built, from the first downloaded byte to a
committed generation that a model may read. The table specs ([README](README.md), the YAML files) say
what each table holds and what curation does; [GEOMETRY](GEOMETRY.md) defines path features;
[VALIDATION](VALIDATION.md) says how a model built from a committed generation is scored.

**Scope: IONIS only.** A lab-wide lake for other sources may follow it as a model. Where the data is
stored, and how its copies are kept, live in the lab's private records, as for every spec here.

## Why

The data never stops arriving, and refinement of the model never stops, whether by us or somebody
else. A new model must not repeat the work of getting raw, bronze and silver right, and anyone must be
able to see exactly what a model was built from.

- **The pipeline is standing, owned by no model.** New data flows through the same specs and checks.
- **A model reads only a committed generation.** It never reopens bronze or silver; a new rule it
  needs goes through the table spec and the runner like any other.
- **Files are the record, once each dataset has proven it can be restored from them.** Until then the
  database is the record for that dataset. ClickHouse stays the engine that builds and serves.

## Layout

```text
lake/
  catalog.json  catalog.md
  manifests/<manifest-id>.json
  raw/<source>/<partition>/rev=<fetched-UTC>/<original files>  _receipt.json
  state/<name>/version=<n>/
  bronze/<database.table>/<partition>/part-<sha256>.parquet
  silver/<database.table>/<partition>/part-<sha256>.parquet
  gold/<database.table>/version=<v>/part-<sha256>.parquet
  models/ionis/extracts/<manifest-id>/  runs/<run-id>/  releases/v<NN>/
```

- **[IONIS-LAKE-0001]** Zone first, then the source (raw) or the qualified table name
  (`silver/wspr.silver/`), then the partition. Folders are Hive-style `key=value`; all dates are UTC.
- **[IONIS-LAKE-0002]** Raw keeps each source's files byte for byte, with their original names. It is
  never converted, edited or deleted.
- **[IONIS-LAKE-0003]** A materialized bronze, silver or gold table is stored as zstd Parquet, under a
  versioned mapping from YAML types to Parquet types that is checked against the DDL. A view
  (`wspr.opportunity`) keeps its definition and inputs, not files.
- **[IONIS-LAKE-0004]** A file, once named by a manifest, is never overwritten: output files are named
  by their content hash, and a partition may hold several.

| What | Partition | Example |
|---|---|---|
| Raw, daily source | as delivered | `raw/wspr.live/year=2026/month=12/day=23/` |
| Raw, monthly archive | as delivered | `raw/wsprnet/year=2008/month=03/` |
| Raw, reference document | by edition | `raw/adif/version=3.1.8/` |
| Spot tables | by month | `silver/wspr.silver/year=2026/month=12/` |
| Solar series | by series and year | `silver/solar.silver/series=kp/year=2026/` |
| Registries, gap register, balloon list | by version | `state/station_registry/version=4/` |
| Path geometry | by definition | `silver/wspr.path_geometry/geometry=1/` |
| Gold | by dataset version | `gold/wspr.signatures/version=2.0.0/` |

How data is stored and how changes are found are separate: storage is by month, while the standing
build finds changes by source day ([IONIS-LAKE-0040]).

## Raw: acquisition and revisions

- **[IONIS-LAKE-0010]** A receipt is recorded **when a file is fetched**, not when it is copied: the
  origin (URL or query), the fetch time to the microsecond, and each file's bytes, rows and SHA-256.
  A fetch time we never recorded is written as unknown, never guessed. A receipt's `status` is `ok`,
  `quarantined` (kept, never selected by a manifest) or `checksum_mismatch` (kept, and listed in the
  opening inventory), with the reason.
- **[IONIS-LAKE-0011]** A refetch is a new sibling `rev=<fetched-UTC>` folder
  (`rev=20261224T081530.123456Z`). Two fetches never share a folder; a resumed transfer completes its
  own revision. A fetch whose bytes match the latest revision of the same file adds no revision: the
  first fetch holding those bytes dates them, and the collector's own log records the later checks. A file
  whose fetch time was never recorded is the revision `rev=opening-<inventory date>-<sha256[:12]>`
  (`rev=opening-20261224-37dcca7464dc`): it is as we held it when the lake opened, two such
  revisions of one file never share a name, and the folder name never stands in for a fetch time.
  A recorded fetch time names its revision at microsecond shape whatever its precision
  (`rev=20261223T201959.000000Z` for a time kept to the second); the receipt's
  `fetched_at_precision` says how precise it is.
- **[IONIS-LAKE-0012]** Collectors write to a local spool first, so an outage of the lake never stops
  collection. A spooled file is not changed until the lake has verified its copy by checksum; transfers
  retry; a backlog raises an alert. The spool is trimmed only after verified replication and an
  independent copy of anything irreplaceable ([IONIS-LAKE-0070]).
- **[IONIS-LAKE-0013]** Which revision is active is chosen by a manifest, never by listing folders.
  How long a source can still change is its settling window ([README](README.md#settling-windows)).

## Kept state and the opening inventory

- **[IONIS-LAKE-0020]** History we made, or that survives nowhere else, is versioned state, never
  overwritten: the 26,501 spots only in bronze's 2026-05 export; ingest order, load records and source
  precedence; the station registry, gap register and balloon list; every solar version with when it
  was first seen.
- **[IONIS-LAKE-0021]** The lake opens with a certified **opening inventory**: every raw file and state
  version held on the day it starts, with checksums, and a list of what cannot be reconstructed (each
  table's `derived_from` names what it needs). Nothing is claimed as reproducible from before the
  inventory unless the inventory holds its inputs.

## Identities and manifests

- **[IONIS-LAKE-0030]** Content is identified by checksum; a rule change by the Data Spec version; a
  build by the SHA-256 of its manifest. A new state version (a new balloon list) changes the build
  without changing the spec. Human numbers (silver build 7) are aliases.
- **[IONIS-LAKE-0031]** One manifest covers one **generation**: every table built together (spots,
  rejects, links, noise, path geometry, registry, gap register). It lists every file of that
  generation, changed or not; an unchanged file is listed by reference to its existing path and
  checksum.
- **[IONIS-LAKE-0032]** The manifest is canonical JSON (RFC 8785), hashed with SHA-256, with its own
  format version. Its hashed content: stage; Data Spec version; code commit; the three times (coverage
  cutoff, effective rule time, build start); ordered input manifest IDs and state versions; per table
  and partition, files sorted by path with checksum and rows; reconciliation results (silver + rejects
  = bronze, rejects by rule, days left out and their rows, link counts). The alias and completion time
  sit outside the hash.
- **[IONIS-LAKE-0033]** `catalog.json` is generated from committed manifests, and `catalog.md` from it.

## Committing a generation

- **[IONIS-LAKE-0034]** A generation is committed only when all of these hold:
  1. one writer built it from a fixed inventory of inputs, and nothing else changed those inputs or its
     tables during the build or the export;
  2. every expected partition and every dependent table is present, and every reconciliation passed;
  3. its files were written to the lake and verified there by checksum;
  4. its manifest was written last, once, atomically.

  A runner that exits cleanly has not committed anything by doing so: a skipped year, a publication
  that stopped part-way, or a table built after a failure leaves the generation uncommitted.
- **[IONIS-LAKE-0035]** Until a generation is committed it does not exist for any reader, and the
  preceding one stays readable. A model's extract reads only a committed generation, resolved by its
  manifest's digest, and only the files that manifest lists.
- **[IONIS-LAKE-0036]** Through V28, ClickHouse builds silver and the lake commits it by export.
  Loading ClickHouse from the lake comes later, dataset by dataset ([IONIS-LAKE-0071]).

## Stages

- **[IONIS-LAKE-0050]** **Raw** adds revisions only.
- **[IONIS-LAKE-0051]** **Bronze** accounts for every input under its spec's parsing, rejection and
  merge rules, and records which revisions it read, in what order, under which precedence and mode
  (daily ingest or reload).
- **[IONIS-LAKE-0052]** **Silver** applies its rules and enforces its own documented prerequisites
  (load records and the gap register, passed by build ID). It does not repeat bronze's checks.
- **[IONIS-LAKE-0053]** Nothing computed only from squares, or from squares and time, is stored per
  row ([GEOMETRY](GEOMETRY.md)), except where a silver rule needs the time-dependent value to set a flag
  (`path_class`). Per-pair values live in a pair table; time-dependent ones are computed by the extract.
- **[IONIS-LAKE-0054]** The extract computes geometry for every pair it needs, including pairs with no
  decoded spot (a real "not heard" can be on a path nobody heard), from the same definition, and a case
  proves it.
- **[IONIS-LAKE-0055]** **Gold** aggregates for a stated product under [Privacy](README.md#privacy).

## The standing build and finality

- **[IONIS-LAKE-0060]** Each run rebuilds what changed, following table dependencies and effective
  times: source days with a new active revision, in any year; days whose settling window or a rule's
  effective time has passed (future-dated rejects becoming eligible); changed load records. It then
  rebuilds every dependent partition (links, singleton flags, transmission evidence) and the gap
  register in full at the run's cutoff.
- **[IONIS-LAKE-0061]** A year is final only after a successful build that ran after every source in
  it passed its settling window (for 2026's WSPR, 2027-04-01 UTC), never because the calendar turned.
  A correction to a final year reopens it. Solar is never final; it stays versioned.
- **[IONIS-LAKE-0062]** A new rule, balloon list or geometry definition is a full rebuild; a new
  geometry definition builds a new pair table. The yearly rebuild stays for recovery.

## Models

- **[IONIS-LAKE-0080]** An extract is immutable and shared by runs. It holds unsplit trials and spots,
  and its manifest names the committed silver generation, the E2 version, the code and the solar
  snapshot.
- **[IONIS-LAKE-0081]** Trials have three states: decoded, not decoded, unknown. Gaps and idle receivers
  produce no trials; unknown never counts as not decoded. The extract's counts conserve trial states by
  receiver segment and cycle.
- **[IONIS-LAKE-0082]** A run pins its extract, environment, code, seeds, preprocessing and split
  assignments, and appends; it is never rewritten.
- **[IONIS-LAKE-0083]** A release names its run and extract, keeps the extract's bytes for as long as
  it exists, and states its promise: the same files (byte for byte), the same observations (regenerated
  and matched by key and value), or the same weights (refitted, best effort). Weights evaluated and
  weights later retrained are different releases.

## Publishing

- **[IONIS-LAKE-0090]** Published data comes only from gold. Exported cells are checked against Privacy
  and each source's terms, with suppressed and merged cells counted; the card's spec version matches
  `published.conforms_to`.
- **[IONIS-LAKE-0091]** A public reference experiment is reproducible from published gold alone.
  Results that depend on private data are labelled private, and are not claimed as reproducible by
  outsiders.
- **[IONIS-LAKE-0092]** Each release has an index linking the sources, this spec, the table specs,
  the DDL, the curation code, the validation report, the immutable Hugging Face revisions and the
  weight checksums.

## Restoring from the lake

- **[IONIS-LAKE-0070]** Irreplaceable inputs, state, manifests, released extracts and results have an
  independent checksummed copy, and restoring them is tested periodically.
- **[IONIS-LAKE-0071]** A dataset's database copy may be dropped only after that dataset has been
  restored from the lake independently and reconciled.
- **[IONIS-LAKE-0072]** Acceptance: one real December month goes through a January refetch, a rule
  change, a publication that stops part-way, and a restore. The interrupted publication leaves the
  preceding generation readable; saved extracts match byte for byte, and regenerated ones match by key
  and value.
- **[IONIS-LAKE-0073]** For a released model: with the production database unavailable, its exact
  inputs are recovered from the lake and its reported scores reproduced from retained artifacts.

## Out of scope

Other lab sources; table formats (Iceberg, Delta) and orchestration tools, until several writers must
commit at once; where the lake is stored.
