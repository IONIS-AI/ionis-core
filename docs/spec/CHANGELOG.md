# IONIS Data Spec changelog

Versions follow the rule in [README.md](README.md#versions): patch for wording or counts, minor for
a new table, column, defect or planned target, major when an existing column's meaning or a layer
rule changes.

## 1.1.0 (2026-12)

PSK Reporter's permission sets what may be published. Its operator agreed to aggregated signatures
only, with no individual spots, no callsign data and nothing that could identify a specific operator's
activity.
- `pskr.signatures`, planned v2:
  - no station identifier in anything published, plain or hashed;
  - at least 3 distinct transmitting stations per published cell, with cells below that dropped or
    merged, and counted;
  - published dimensions fixed to grid-pair × band × hour × month;
  - a mode dimension or a new count field is checked with the operator before publishing.
- `pskr.silver`: station identity is for internal use only, and silver is never published as rows.
- `published` entries may carry `terms`: the source's terms, where they limit what may be published.
  The PSK Reporter entry carries the permission's exact wording.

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
