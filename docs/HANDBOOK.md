# The IONIS Handbook

**Draft.** This handbook explains the IONIS Data Spec: why each rule exists, and what it does to real
data. It never adds a rule. Where it and the spec disagree, the spec ([docs/spec/](spec/README.md)) is
right and this page is corrected. Requirements are cited by number, such as `[IONIS-LAKE-0034]`, so you
can go from the reason to the exact rule.

For a two-page introduction without the detail, see the overview (to come).

---

## Follow one spot

The quickest way to understand IONIS is to follow one observation, from the moment a signal crossed the
Atlantic to the moment a model's prediction for it is scored. This one is real. The stations are named
only by their grid squares: IONIS never publishes a station's callsign ([Privacy](spec/README.md#privacy)).

### 1. On the air

**20 March 2025, 14:48 UTC, the spring equinox.** A WSPR beacon in grid square **JO31** (the Rhine-Ruhr
area of Germany) sent a two-minute transmission on **20 m, at 14.097160 MHz**, with **10 W**. A receiver
in **FN42** (eastern Massachusetts) decoded it at **−19 dB** signal-to-noise, 5,733 km away, using
WSJT-X 2.7.0.

WSPR is a beacon mode built for this: every even minute, thousands of low-power stations transmit their
callsign, locator and power, and thousands of receivers report what they decode. That day, receivers in
the FN field reported 8,887 such spots from the JO field on 20 m alone.

### 2. Reported, and downloaded

The receiver's software uploaded the spot to WSPRnet. WSPRnet publishes every month as one archive file;
this spot is line 134,649,249 of `wsprspots-2025-03.csv.gz`, a 3.8 GB file. As it arrived (callsigns
masked here):

```text
9652072338,1742482080,<call>,FN42fq,-19,14.09716,<call>,JO31,40,0,5733,293,14,2.7.0,1
```

That is: spot id, time as seconds since 1970, receiver, receiver locator, SNR, frequency in MHz, sender,
sender locator, power in dBm, drift, distance, azimuth, band, software version, and mode code.

**What we keep:** the file exactly as downloaded, byte for byte, with the server's ETag and a SHA-256
checksum (`37dcca74…`). The raw zone never converts or edits anything `[IONIS-LAKE-0002]`. If we ever
doubt a later step, the original is still there to check against. Each download gets a receipt recording
where it came from and when `[IONIS-LAKE-0010]`, and a file fetched again is kept as a new revision
beside the old one, never written over it `[IONIS-LAKE-0011]`.

In the lake, this file lives at `raw/wsprnet/year=2025/month=03/`. The folder names are `key=value`
pairs, so any query tool reads `year` and `month` as columns and skips every other month without
opening a file `[IONIS-LAKE-0001]`.

> *Where it is today:* the file is on the collector's spool and the lake copy is being built (#78 item
> I2). This handbook describes the spec's layout, which the lake follows.

### 3. Bronze: the same spot, typed

Bronze turns each source's format into one table with real types, and records which file every row came
from. It does not judge whether the spot is good: that is curation's job `[IONIS-LAKE-0051]`.

| Field | Raw | Bronze |
|---|---|---|
| time | `1742482080` | `2025-03-20 14:48:00` (UTC) |
| frequency | `14.09716` MHz | `14097160` Hz |
| band | `14` | `107` (the code wspr.live uses, so both sources agree) |
| source | — | `archive` |

The same spot can reach us more than once: from WSPRnet's monthly archive, and from wspr.live's daily
files. Bronze keeps one copy per spot id, taken from the first source in a fixed order (the monthly
archive first, then wspr.live), so wspr.live only adds spots the archive lacks; and it records which
source it kept (`wspr.bronze.yaml`). This spot came from the archive.

### 4. Silver: curated, with reasons

Silver applies the curation rules in [`wspr.silver.yaml`](spec/wspr.silver.yaml). Each rule either
**rejects** a row that is physically impossible or not a real spot, or **flags** one that could be real
but needs care. A rejected row is never lost: it goes to `wspr.silver_rejects` with the rule that
rejected it. **Silver plus its rejects always equals bronze, exactly**; every build checks this.

Our spot passes every reject rule:

| Rule | What it would catch | This spot |
|---|---|---|
| RULE-5 | a time off WSPR's even-minute grid | 14:48 is on it |
| RULE-6 | a receiver name that is no station's name | a real callsign |
| RULE-7 | a sender name that isn't a callsign | a real callsign |
| RULE-8 | telemetry (balloon trackers encode data in the callsign field) | not telemetry |
| RULE-9 | an invalid locator at either end | JO31 and FN42fq are valid |
| RULE-10 | impossible SNR, power or drift | −19 dB, 40 dBm, 0 Hz |
| RULE-11 | a frequency outside every amateur band | inside 20 m |

Flags mark what could be real but needs care. A flagged row stays in silver, and whoever uses the data
decides. Our spot's flags, read from silver after the December 2026 rebuild:

| Flag | This spot | What it means |
|---|---|---|
| `mode` | WSPR-2, not ambiguous | WSPRnet's code 1. After 2023-01-16, code 1 means only WSPR-2, so it can count as a confirmed WSPR-2 trial (RULE-3) |
| `is_reupload` | false | not a copy of a report already uploaded (RULE-17) |
| `in_reporting_view` | true | the one row kept for this transmission at this receiver (RULE-18) |
| `is_singleton` | false | other receivers decoded the same transmission too, so it is not resting on one station's word (RULE-19) |
| `crowding` | 13 | the receiver decoded 13 signals on 20 m in that two-minute cycle: a measure of how busy the band was where it listened (RULE-20) |
| `placeholder_receiver`, `receiver_multi_field` | false, false | the receiver is one identifiable station (RULE-15, RULE-16) |
| `coverage_unknown` | false | not in the months when WSPRnet's archive lost spots in minutes 0–9 (RULE-14) |
| `path_class` | short | taken the short way round the globe (RULE-13) |

**Locators become 4-character squares** ([ADR 0006](spec/GEOMETRY.md)): FN42fq is kept in bronze, and
silver places the receiver in **FN42**. A square is 2° by 1°, so a station can be up to about 110 km
from its square's centre. That is why IONIS puts this path at **5,713 km**, centre to centre, while the
report says 5,733 km from the full locators. Both are right for what they measure; IONIS uses the
square, the same for every spot.

### 5. Path geometry: stored once per pair

Everything about the path that depends only on the two squares is computed once and kept in
`wspr.path_geometry`, one row per pair of squares, whatever the number of spots on it
`[IONIS-LAKE-0053]`. For JO31 to FN42:

| Feature | Value | Meaning |
|---|---|---|
| `distance_km` | 5,713 | great-circle distance between the square centres |
| `azimuth` | 293° | the bearing from JO31 toward FN42 |
| `mid_lat`, `mid_lon` | 54.0° N, 35.9° W | the great-circle midpoint, over the North Atlantic |
| `vertex_lat` | 54.9° N | the furthest north the path reaches |

Every value comes from one definition ([GEOMETRY](spec/GEOMETRY.md)) with published known answers. These are the
values in the table's row for JO31 to FN42, read after the December 2026 rebuild; the reference code
(`docs/spec/geometry.py`) gives the same numbers.

**Why once per pair:** storing these on every spot repeated the same numbers billions of times.
Moving them to a pair table took wspr.silver from 380 GiB to about 152 GiB, with nothing lost.

### 6. The extract: what the model sees

A model never reads silver directly. It reads an **extract**, frozen from one committed generation of
silver `[IONIS-LAKE-0035]`, `[IONIS-LAKE-0080]`. The extract adds what depends on the time:

| Feature | Value | Meaning |
|---|---|---|
| sun at the sender | 25.1° | above the horizon, so the sender is in daylight |
| sun at the receiver | 39.4° | daylight |
| sun at the midpoint | 36.0° | daylight over the mid-Atlantic |
| midpoint solar hour | 12.3 h | local noon at the path's middle |
| `high_latitude` | true | the path reaches 58.6° geomagnetic latitude, past the spec's 55° high-latitude line, toward the auroral zone |

**This spot is one "heard" trial.** The extract also needs the trials where the same transmission was
**not** heard: every receiver that was listening on 20 m in that two-minute cycle and didn't decode it.
Without those, a model only learns from successes, and would think every path is open. A trial is
**heard**, **not heard**, or **unknown** (a receiver that might not have been listening), and unknown
is never counted as not heard `[IONIS-LAKE-0081]`. A "not heard" can be on a path where nobody ever
heard anything, so the extract computes geometry for those pairs too `[IONIS-LAKE-0054]`.

### 7. Scored, honestly

This spot is from March 2025, before V28's training cutoff (2025-11-15), so it is **training data**.
V28 learns from it; it is never used to score V28.

V28 is scored only on data after the cutoff, with a 14-day gap so nothing leaks across
([VALIDATION](spec/VALIDATION.md)):
- the first half-year is the **development** set, used for choosing between designs;
- everything from 2026-06-01 is **sealed**: nobody looks at it until the rule for what counts as a win
  is written down, and then it is scored once `[IONIS-VAL-0002]`.

For each held-out trial, V28 gives a probability that the path was open, and the score compares that
with what actually happened `[IONIS-VAL-0010]`, `[IONIS-VAL-0011]`. VOACAP, the long-standing
prediction program, is scored on exactly the same held-out paths, bands and hours, with its assumptions
written down `[IONIS-VAL-0020]`. Then anyone can see where each one is right, and where it is wrong.

> This example is deliberately from the training period. A spot from the sealed set would be a peek at
> data the model is judged on, even as an illustration.

---

## Why each rule exists

*(To come: one section per chapter of the spec, each rule with the failure that produced it.)*
