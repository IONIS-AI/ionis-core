# IONIS Data Spec changelog

Versions follow the rule in [README.md](README.md#versions): patch for wording or counts, minor for
a new table, column, defect or planned target, major when an existing column's meaning or a layer
rule changes.

## 2.0.0 (2026-12)

**Major: rbn.bronze changes two columns' meaning.**
- `frequency` UInt32 whole kHz → **UInt64 Hz**, so RBN's tenth of a kHz is kept (OURS-1).
- `speed` UInt16 → **Int16**, so a negative speed is kept as sent instead of 0 (OURS-3).
src/10 creates the new layout. An existing table moves by fleet-ops `rbn-reload.yml`: every daily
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
