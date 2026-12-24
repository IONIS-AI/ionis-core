# LAKE-SPEC-001 — the IONIS data lake and pipeline

**Status: draft 0.2.** To become the lake and pipeline chapter of the IONIS Data Spec, carrying its
version. Requirements are numbered `[IONIS-LAKE-NNNN]`; a citation is checked against this file,
never recalled.

This chapter sets how IONIS data is laid out, identified and built, from the first downloaded byte to a
released model and its validation. The per-table specs in this folder ([README](README.md)) say what
each table holds and what curation does; [GEOMETRY](GEOMETRY.md) defines path features. This chapter
says where those tables live as files, how each build is named, and what every stage must do.

**Scope: IONIS only.** A lab-wide lake for other sources may follow it as a model. Where the data is
stored, and how its copies are kept, live in the lab's private records, as for every spec here.

## Why

The data never stops arriving, and refinement of the model never stops, whether by us or somebody
else. A new model must not repeat the work of getting raw, bronze and silver right.

- **The pipeline is standing, owned by no model.** New data flows through the same specs and checks.
- **A model is a deliberate act on a committed generation.** It never reopens bronze or silver; a new
  rule it needs goes through the table spec and the runner like any other.
- **Files are the record, once each dataset has proven it can be restored from them.** Until then the
  database is the record for that dataset.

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
  by their content hash.

| What | Partition | Example |
|---|---|---|
| Raw, daily source | as delivered | `raw/wspr.live/year=2026/month=12/day=23/` |
| Raw, monthly archive | as delivered | `raw/wsprnet/year=2008/month=03/` |
| Raw, reference document | by edition | `raw/adif/version=3.1.8/` |
| Spot tables | by month | `silver/wspr.silver/year=2026/month=12/` |
| Gold | by dataset version | `gold/wspr.signatures/version=2.0.0/` |

## Revisions and kept state

- **[IONIS-LAKE-0010]** A refetch is a new sibling `rev=` folder. Its `_receipt.json` records the
  origin, fetch time, and each file's bytes, rows and SHA-256.
- **[IONIS-LAKE-0011]** Which revision is active is chosen by a manifest, never by listing folders.
  How long a source can still change is its settling window ([README](README.md#settling-windows)).
- **[IONIS-LAKE-0012]** History we made, or that survives nowhere else, is versioned state, never
  overwritten: the 26,501 spots only in bronze's 2026-05 export; ingest order, load records and source
  precedence; the station registry, gap register and balloon list; every solar version with when it
  was first seen. Each table's `derived_from` names what it needs; anything it names that is neither
  raw nor state is a gap to close before that table's files can be the record.

## Identities and manifests

- **[IONIS-LAKE-0020]** Content is identified by checksum; a rule change by the Data Spec version; a
  build by the SHA-256 of its manifest. A new state version (a new balloon list) changes the build
  without changing the spec. Human numbers (silver build 7) are aliases.
- **[IONIS-LAKE-0021]** One manifest covers one **generation**: every table built together (spots,
  rejects, links, noise, path geometry, registry). It lists every file of that generation, changed or
  not, so a reader never mixes generations.
- **[IONIS-LAKE-0022]** The manifest is written once, atomically, after every check passes. Until it
  exists, the generation does not; the preceding one stays readable.
- **[IONIS-LAKE-0023]** The manifest is canonical JSON (RFC 8785), hashed with SHA-256. Its hashed
  content: stage; Data Spec and lake chapter versions; code commit; coverage cutoff; ordered input
  manifest IDs and state versions; per table and partition, files sorted by path with checksum and
  rows; reconciliation results (silver + rejects = bronze, rejects by rule, excluded days, link counts).
  The alias and completion time sit outside the hash.
- **[IONIS-LAKE-0024]** `catalog.json` is generated from committed manifests, and `catalog.md` from it.

## Stages

- **[IONIS-LAKE-0030]** **Raw** adds revisions only.
- **[IONIS-LAKE-0031]** **Bronze** accounts for every input under its spec's parsing, rejection and
  merge rules, and records which revisions it read, in what order, under which precedence and mode
  (daily ingest or reload).
- **[IONIS-LAKE-0032]** **Silver** applies its rules and enforces its own documented prerequisites
  (load and coverage). It does not repeat bronze's checks.
- **[IONIS-LAKE-0033]** Nothing computed only from squares, or from squares and time, is stored per
  row ([GEOMETRY](GEOMETRY.md)). Per-pair values live in a pair table; time-dependent ones are computed
  by the extract.
- **[IONIS-LAKE-0034]** **Gold** aggregates for a stated product under [Privacy](README.md#privacy).

## The standing build

- **[IONIS-LAKE-0040]** Each run rebuilds what changed, following table dependencies and effective
  times: source days with a new active revision, in any year; days whose settling window or a rule's
  effective time has passed (future-dated rejects becoming eligible); changed load records. It then
  rebuilds every dependent partition (links, singleton flags, transmission evidence) and the gap
  register in full at the run's cutoff.
- **[IONIS-LAKE-0041]** A year is final only when every source in it is past its settling window,
  never because the calendar turned.
- **[IONIS-LAKE-0042]** A new rule, balloon list or geometry definition is a full rebuild; a new
  geometry definition builds a new pair table. The yearly rebuild stays for recovery.

## Models

- **[IONIS-LAKE-0050]** An extract is immutable and shared by runs. It holds unsplit trials and spots,
  and its manifest names the silver generation, the E2 version, the code and the solar snapshot.
- **[IONIS-LAKE-0051]** Trials have three states: decoded, not decoded, unknown. Gaps and idle receivers
  produce no trials; unknown never counts as not decoded.
- **[IONIS-LAKE-0052]** For V28, solar features are final values from one frozen snapshot, used for
  training and evaluation alike, with withdrawn values missing.
- **[IONIS-LAKE-0053]** A run pins its extract, environment, code, seeds, preprocessing and split
  assignments, and appends; it is never rewritten. Each use of a sealed test set is logged, and it is
  scored once, after the decision rule is committed.
- **[IONIS-LAKE-0054]** A release names its run and extract, keeps the extract's bytes for as long as
  it exists, and states its promise: the same files (byte for byte), the same observations (regenerated
  and matched by key and value), or the same weights (refitted, best effort). Weights evaluated and
  weights later retrained are different releases.

## Publishing and validation

- **[IONIS-LAKE-0060]** Published data comes only from gold. Exported cells are checked against Privacy
  and each source's terms, with suppressed and merged cells counted; the card's spec version matches
  `published.conforms_to`.
- **[IONIS-LAKE-0061]** A public reference experiment is reproducible from published gold alone.
  Results that depend on private data are labelled private.
- **[IONIS-LAKE-0062]** Each release has an index linking the sources, this chapter, the table specs,
  the DDL, the curation code, the validation evidence, the immutable Hugging Face revisions and the
  weight checksums.
- **[IONIS-LAKE-0063]** Validation scores the model against what was actually heard after its training
  cutoff, with VOACAP as the baseline on the same paths, bands and hours. Comparisons run locally; only
  their results are published. Each records its inputs, the model and baseline versions, the scoring
  code, the sample count and its output checksum. Every finding becomes a spec change, a rule or an
  item in the next model's plan.

## Restoring from the lake

- **[IONIS-LAKE-0070]** Irreplaceable inputs, state, manifests, released extracts and results have an
  independent checksummed copy, and restoring them is tested periodically.
- **[IONIS-LAKE-0071]** A dataset's database copy may be dropped only after that dataset has been
  restored from the lake independently and reconciled.
- **[IONIS-LAKE-0072]** Acceptance: one real December month goes through a January refetch, a rule
  change, a publication that stops part-way, and a restore. The interrupted publication leaves the
  preceding generation readable; the saved extracts match byte for byte, and regenerated ones match by
  key and value.

## Out of scope

Other lab sources; table formats (Iceberg, Delta) and orchestration tools, until several writers must
commit at once; where the lake is stored.
