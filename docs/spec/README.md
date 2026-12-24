# Table specs

One YAML file per IONIS table, named after the table (`wspr.bronze.yaml`). These files are the spec;
[`../IONIS-DATA-SPEC-TABLES.md`](../IONIS-DATA-SPEC-TABLES.md) is generated from them by `specgen.py`.
It also generates [`data/expected-schema.tsv`](../../data/expected-schema.tsv), every active table's
columns and types, which `ionis-db-init` checks the database against. `specgen.py --check` fails when a
spec is incomplete or either file is out of date.

**This is the IONIS Data Spec.** Its version is in [`VERSION`](VERSION), and its changes are in
[`CHANGELOG.md`](CHANGELOG.md). The spec has its own version, separate from ionis-core's software
version.

| Key | What it says |
|---|---|
| `table`, `layer`, `status` | the table; raw, bronze, silver, gold, or meta (load logs and check views, no observations); active, retired or planned. Planned means specified but not built yet; retired means nothing current writes or reads it; it's kept, not deleted |
| `changed_in` | the spec version that last changed this table's entry; never above `VERSION` |
| `open` | optional: a decision still to be made about the table |
| `planned` | optional, on a built table: what its next version must change, which the fix package builds to |
| `summary` | what the table is, for a reader of ionis-ai.com |
| `derived_from` | its sources (raw files or tables), how they're kept, and whether it can be rebuilt from them; optional `merge`: how rows from several sources become one, where they overlap |
| `writer` | the one program that should write it, what writes it today, and what's to be retired |
| `consumers` | every program, page or report that reads it, by role or product name |
| `storage` | engine, partitioning and ordering |
| `columns` | for every column: `type`, `meaning`, `values` (range or allowed values); optional `unit`, `empty_means`, `source_check` |
| `defects.ours` | damage the pipeline did: `id`, `title`, `rows`, `detail`, `fix` |
| `defects.source` | garbage that arrives: `id`, `title`, `rows`, and `curation`, which says how curation handles it |
| `defects.*.silver` | optional, on a bronze or silver defect: why no silver rule is needed, `{none: <reason>, why: ...}` (see Silver rules) |
| `rules` | silver tables only: the rules curation applies, each with `id`, `title`, `covers`, `output`, `detail`, `test`, `status`, and optional `credit` (see Silver rules) |
| `freshness` | the expected lag and the check |
| `reconciliation` | what it's checked against upstream, and how |
| `published` | gold tables only: each public figure it produces, with where (Hugging Face, SourceForge, ham-stats.com), the spec version it conforms to (`conforms_to`), its `privacy`, the source's terms where they limit what may be published (`terms`), what it means and the query. Otherwise, why it publishes nothing directly |

**Reject or flag.** Curation **rejects** what's physically impossible or not a real spot: an SNR
of -99, an invalid grid, a frequency outside every amateur band, telemetry, a time off the mode's
grid. It **flags** what could be real: singletons, long-path spots, re-uploads before
deduplication. A flagged row stays in silver; a user of the data decides.

**Silver rules.** A silver table's `rules` say what curation does, one rule per entry:

- `covers`: the defects the rule handles, each as `table SOURCE-n` or `table OURS-n`;
- `output`: `reject` (not in silver, counted per rule), `flag` (kept, marked), `column` (a value
  silver adds or corrects), `keep` (kept as it is, stated so it's a decision), or `order` (a build
  dependency);
- `detail`: the rule exactly enough to build from, and `test`: the fixture or check that proves it;
- `credit`: whoever the rule came from, by name;
- `flag_column`: on a flag rule, required: the Bool column that shows whether it acted (with
  `fires_value: false` where acting clears it), and `sets`: on a column rule, required, the columns it
  writes (optional on a flag rule); the cases are checked against them;
- `status`: `settled`, or `open` with `open:` saying what is still to be decided.

Every defect of an active bronze or silver table is covered by a rule, or says why none is needed
with `silver: {none: <reason>, why: ...}`. The reasons: `fixed-in-bronze` (bronze now holds the
corrected rows), `upstream-only` (it never reaches silver's inputs), `retired`, `replay` (a reload
reproduces it, no rule), `gold-only` (only a gold table reads it), `no-silver-consequence` (it
changes nothing silver reads). `docs/spec/coverage.py` lists
every defect that is neither, every rule that covers a defect no spec has, and every open rule;
all three lists are empty before silver is built (D12). Gold and meta tables are out of its scope,
because silver reads neither.

**The spec's chapters.** Besides these table files, the IONIS Data Spec has three normative chapters:
[LAKE](LAKE.md) (how data is laid out, identified and committed, from raw to a model's extract),
[VALIDATION](VALIDATION.md) (how a model is scored against what was actually heard), and
[GEOMETRY](GEOMETRY.md). Their requirements are numbered (`[IONIS-LAKE-0034]`), and
[VERIFICATION](VERIFICATION.md) lists each one with the check that proves it and whether it is
specified, implemented or verified; `make test` fails if that list misses or invents one.

**Path geometry and solar features have one definition,** [GEOMETRY.md](GEOMETRY.md), with its known
answers in `tests/geometry.cases.yaml`; every silver table that places a path uses it.

**Silver stores observations.** A silver table stores what was observed and its flags. Anything
computed from the squares and the time is computed at extract time (E2), or kept once in a per-pair
table (wspr.path_geometry), never stored on every row. A value computed from the squares alone repeats
on every spot of the path: in wspr.silver the geometry and solar columns were 227.6 GiB of 379.8 GiB
(2026-12-24). This holds for every source's silver, PSK Reporter's above all, whose bronze grows by
about 350 GiB a year.

**Silver is one row per observation, never aggregated.** Aggregation happens only in gold
(signatures). V22's data threw away what the model later needed (power, station identity, the
listening record); silver keeps it.

**All times are UTC.** Every DateTime column holds UTC. Where the type names no time zone (a
plain `DateTime`), it is read in the server's zone, and the server runs in UTC.

**What stays out of these files:** this repository is public. Consumers are named by role or product,
never by host, address, port, credential path, database user or person. The lab's own checks, and
where the data is stored, live in the lab's private records.

## Settling windows

How long a day can still change at its source, and so when silver treats it as final. Each
table's `freshness.settle` gives the detail and how the downloader keeps up with it (decided by
KI7MT, 2026-12-16).

| Source | Window | Why |
|---|---|---|
| WSPR (`wspr.bronze`, from wspr.live) | 90 days | days grow after fetch, by up to 42% in a catch-up; re-counted nightly for 90 days |
| WsprDaemon (`wspr.wsprdaemon_raw`, `_noise`) | 8 days | fetched once a day is 8 days old; `-verify` and two-of-three consensus correct later differences |
| PSK Reporter (`pskr.capture_bronze`) | none: final immediately | a live feed that keeps nothing upstream; gaps are recorded, not recovered |
| RBN (`rbn.bronze`) | none: final on load | re-fetched days were identical by content (31 of 31, 2026-12-16) |
| Solar indices (`solar.kp_bronze`, `sfi_bronze`, `ssn_bronze`) | never final in place | every version is kept with when it was first seen; silver reads the value as known at the time |

Occasional sources (contest logs, the NCEI DSCOVR archive) are checked for completeness before
each build rather than on a window.

## Versions

The spec follows semantic versioning:

- **Patch:** wording, or refreshed counts.
- **Minor:** a new table, column, defect or planned target.
- **Major:** an existing column's meaning changes, or a layer rule does.

A change to a table's entry sets its `changed_in` to the new version, and adds a line to
`CHANGELOG.md`.

**A published dataset names the spec version it was built to.** Its dataset card (Hugging Face,
Zenodo or SourceForge) says, for example, "IONIS Data Spec 1.x", and its `published` entry here
carries the same as `conforms_to`, which `--check` requires on every entry published to a dataset
or model platform (Hugging Face, Zenodo, SourceForge). Site figures come from gold tables, which
already carry the spec version, so they may leave it out. The v1.0 datasets were built before the spec existed, so they
say `none: v1.0 predates the spec`. Their defects are recorded in the tables they came from.

## Privacy

**Bronze and silver are never published.** They may hold callsigns and station identifiers, and that
is where training reads them when it needs them (station effects, splitting by station), or from an
internal, unpublished extract. A gold table needed internally with identifiers is a separate table,
marked unpublished, with no `published` entry.

**Published gold carries no station identifier of any kind,** plain or hashed, **and needs at least
3 distinct transmitting stations in every published cell.** Cells below that are dropped or merged,
and counted. This is our Data Privacy and GDPR Statement
([ionis-ai.com, data privacy](https://ionis-ai.com/about/data-privacy/)): published data must be
anonymous under GDPR Recital 26, and a pseudonymised callsign is still personal data. Mode and other
dimensions are fine.

**One exemption: DXpedition signatures.** A DXpedition is a publicly announced group operation whose
purpose is to be heard, not a private individual's activity. A DXpedition publishes its own call and grid. We publish that, and the grids the network heard it in. Receivers appear only as grids, and each cell needs ≥ 3 distinct receivers. Never published: individual QSO logs (Club Log uploads etc.), which are the operators' own records.

**Lists of callsigns are not published.** Where a filter depends on one (the balloon list), the method
is published instead, so anyone can rebuild it.

`--check` can't see the data, so it enforces what the spec can show: a `published` entry only on a gold
table, and a `privacy` statement on every one.
