# IONIS data spec: tables

Generated from `docs/spec/*.yaml` by `docs/spec/specgen.py`. Don't edit this page; edit the YAML.
The design behind it is in [IONIS-DATA-SPEC.md](IONIS-DATA-SPEC.md).

Bronze keeps what the source sent; curation (silver) rejects or corrects it; gold is what the model and the
public figures read. Defects are of two kinds: **ours** (damage the pipeline did, to be fixed) and **source**
(garbage that arrived, which bronze keeps and curation must handle).

| Table | Layer | Status |
|---|---|---|
| [`wspr.bronze`](#wsprbronze) | bronze | active |

## `wspr.bronze`

**Layer:** bronze · **Status:** active

Every WSPR spot published by WSPRnet since March 2008: one row per spot, as the source reported it. About 13.24 billion rows. Bronze keeps the source's values, garbage included. Curated layers reject or correct; bronze never does.

### Derived from

- **WSPRnet monthly archive:** one CSV per month, 15 columns, frequency in MHz with 6 decimals. Kept: every file unaltered, with the server's ETag, so bronze can be rebuilt from it.
- **wspr.live daily export:** the days the monthly archive doesn't have yet, one file per day. Kept: every daily file unaltered.
- **wspr.live queries (backfill):** spots WSPRnet's monthly archive dropped, fetched from wspr.live by query. Kept: not kept today (see defect OURS-7).

**Reproducible:** Yes from the archive and daily files. Not yet for backfilled spots, whose raw responses aren't kept.

### Writer

One loader, from the raw files only. Download and insert are separate steps, so every inserted row has a raw file to be checked against.

| Today | Repo | Input | Scheduled |
|---|---|---|---|
| `wspr-turbo` | IONIS-AI/ionis-apps | monthly archive | yes |
| `wspr-live-ingest` | IONIS-AI/ionis-apps | wspr.live daily files | yes |
| `wspr-backfill` | IONIS-AI/ionis-apps | wspr.live queries | no |

To retire: `wspr-ingest`, `wspr-ingest-cpu`, `wspr-ingest-fast`, `wspr-shredder`, `wspr-parquet-native`.

**Open:** Three programs write this table today, each with its own parser, and they disagree (OURS-3). Which program becomes the one loader is a decision for the fix package.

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

MergeTree, partitioned by `toYYYYMM(timestamp)`, ordered by `(timestamp, band, callsign)`. The column types mirror the C struct the CUDA tools read (wspr_structs.h), so fixed-width strings pad with NUL bytes. Read them with trimRight(toString(col), '\0').

### Columns

| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |
|---|---|---|---|---|---|---|
| `id` | UInt64 |  | WSPRnet's spot id | positive, unique per spot |  | equals the archive's `id` |
| `timestamp` | DateTime | UTC | start of the transmission window | 2008-03-01 onwards, on a whole minute, on the mode's minute grid (2 min for WSPR-2, 15 for WSPR-15, 2/5/15/30 for FST4W) |  | equals the archive's timestamp |
| `reporter` | FixedString(16) |  | receiving station's callsign, with an optional -N suffix when one station runs several receivers | 3-12 of A-Z 0-9 /, optional -suffix of 1-2 |  | equals the archive's `reporter` |
| `reporter_grid` | FixedString(8) |  | receiver's Maidenhead locator | 4 or 6 characters |  |  |
| `snr` | Int8 | dB in 2500 Hz | signal-to-noise ratio | -50 to +50 |  |  |
| `frequency` | UInt64 | Hz (target). Today it holds whole MHz (OURS-1) | received frequency | inside an amateur allocation; see band |  | the archive's MHz value times 1,000,000 |
| `callsign` | FixedString(16) |  | transmitting station's callsign | 3-12 of A-Z 0-9 / |  |  |
| `grid` | FixedString(8) |  | transmitter's Maidenhead locator as the WSPR message carries it | 4 or 6 characters |  |  |
| `power` | Int8 | dBm | transmitter power, as the WSPR message encodes it | 0 to 60 |  |  |
| `drift` | Int8 | Hz per minute | frequency drift as decoded | -4 to +4 |  |  |
| `distance` | UInt32 | km | short-path great-circle distance between the two grids, as WSPRnet computes it. Some spots on 60, 40, 30 and 17 m travelled the long path; silver classifies them | 0 to 20,038; 0 only when both stations are in the same 4-character square |  |  |
| `azimuth` | UInt16 | degrees | short-path bearing from transmitter to receiver | 0 to 359. The source writes 360 for bearings that round up to north; read 360 as 0 |  |  |
| `band` | Int32 |  | IONIS band code, computed from the frequency at load (ionis-apps internal/bands) | an amateur-band code (100 and up). Codes 0-11 mean outside every amateur allocation |  |  |
| `mode` | FixedString(8) |  | always WSPR. The actual mode is in `code` | WSPR |  |  |
| `version` | FixedString(8) |  | reporter's decoding software and version, as reported | free text; empty when the software didn't report one | not reported by the source |  |
| `code` | UInt8 |  | the mode, as WSPRnet codes it: 1 WSPR-2, 2 WSPR-15, 3 FST4W-120, 4 FST4W-300, 5 FST4W-900, 8 FST4W-1800. Before 2023-01-16 FST4W-120 and FST4W-900 were sent as 1. The source also sends 0 (to 2020) and -1 (from 2023), undocumented | 0, 1, 2, 3, 4, 5, 8, and -1 (needs a signed type, OURS-3) |  |  |
| `column_count` | UInt8 |  | columns in the source row | 15 |  |  |

### Defects: ours (to fix)

| Id | Defect | Rows | Detail | Fix |
|---|---|--:|---|---|
| OURS-1 | frequency holds whole MHz | 13,240,154,455 | wspr-turbo, wspr-live-ingest, wspr-backfill and wspr-parquet-native store uint64(MHz), so 14.097120 MHz is stored as 14. Every source frequency below 1 MHz becomes 0: 249,257,121 rows on 2200 m and 630 m. | reload from the raw files, which hold the full precision (Collection V2, COLLECTION-V2-MIGRATION.md) |
| OURS-2 | version cut at 8 characters | 3,282,242,864 | the column is FixedString(8); archive rows with a longer version (WD_3.3.2-2 → WD_3.3.2) | a wider type, reloaded from raw |
| OURS-3 | the source's code -1 is lost, two different ways | 4,448,116 | wspr-turbo stores -1 as 0 (4,150,103 rows; recoverable by date, since the source uses 0 only through 2020). wspr-live-ingest stores it as 255 (298,013 rows) and still writes them. | a signed type and one parser |
| OURS-4 | negative source frequencies wrap around | 91 | values like -1.7 MHz become numbers near 2^64 | reject at load and count; bronze keeps what arrived only when the type can hold it |
| OURS-5 | an escaped comma shifts the columns | 2 | ids 38447903 and 339290536 (callsigns with a trailing backslash-comma) | parse the CSV escape |
| OURS-6 | the live download can make a partial day final | 1,552,274 | If a day's first fetch is partial and the refreshes time out, the day is treated as final when its settle window ends, and the run reports success. 1,175,856 spots missing for 2026-12-01; about 376,418 more in 2026-08…11, probably the same cause. | a day is final only when its count matches the source's |
| OURS-7 | the backfill only fetches minutes 0-9, and keeps no raw file | 1,778,141 | The backfill recovers spots WSPRnet's archive dropped by querying wspr.live, but only for minutes 0-9, so spots dropped in minutes 10-59 are never recovered: 1,116,714 in 2025-04…08 and 661,427 in 2026-01. It fetches and inserts in one step, keeping no raw file. | fetch to a raw file first, any minute, then load like any other source |
| OURS-8 | an archive month that grows deletes the other loaders' rows (latent) | 0 | wspr-turbo drops a month's whole partition and reloads it from the archive whenever the archive file grows. That also deletes the rows wspr-live-ingest and wspr-backfill wrote for that month, and their watermarks then skip those files, so the rows aren't reloaded. A failed partition drop only logs a warning and the month is then loaded twice. It hasn't happened yet: the newest archive month is 2026-05 and live loading began 2026-09. | the single loader (see writer). Until then, wspr-turbo must not reload a month other loaders have written to |
| OURS-9 | the column comments in the database are wrong |  | frequency says Hz (it is MHz), azimuth says 0-359 (360 occurs), band says ADIF band id (it is the IONIS code), mode says WSPR-15 is possible (always WSPR), code says status (it is the mode). | comments generated from this spec |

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
| SOURCE-14 | re-uploads under a new id (2026-05 only) |  | 60,578 | flag as a re-upload in silver; the deduplicated view keeps one row per (reporter, callsign, timestamp, frequency, snr) |
| SOURCE-15 | balloon and telemetry transmitters, not stations (2008-03 to 2026-12-10, HF, 500 km or more; rising fast: 12,152,177 in 2025 and 18,831,779 in 2026 so far) Telemetry from balloons and other trackers uses transmitter "callsigns" starting with Q, 0 or 1 that encode data, not a station. The existing balloon lists catch about 0.02% of them. The 1,550 in SOURCE-3 don't cover these. | callsign | 47,597,461 | reject callsigns starting with Q or 0; reject those starting with 1 unless they have the structure of a real callsign (1A is a DXCC entity); also reject the known balloon lists (velocity by day, type-2 telemetry) |
| SOURCE-16 | singletons, possible false decodes (not yet measured) A transmission heard by only one receiver in its cycle and band may be a false decode, or a genuine rare opening. | callsign, reporter |  | flag, never reject: a `singleton` flag in silver (distinct receivers per transmitter, cycle and band), so genuine rare openings survive |

### Freshness

- **Expected lag:** under 48 hours
- **Settle:** a day is final 3 days after it ends, and only when its count matches the source (OURS-6)
- **Check:** the newest spot is under 48 hours old

### Reconciliation

- Against **WSPRnet monthly archive:** every archive month, ids and counts against bronze
- Against **wspr.live:** every day by count; sampled days column by column

### Published

Bronze itself isn't published. ham-stats.com reads it directly today for its WSPR totals; the spec's rule is that a public figure comes from a curated table, so those figures move to silver or gold in the fix package.
