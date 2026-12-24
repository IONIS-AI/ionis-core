# Validation

**A chapter of the IONIS Data Spec, normative, draft 0.1.** Requirements are numbered
`[IONIS-VAL-NNNN]` and listed in [VERIFICATION.md](VERIFICATION.md).

[LAKE](LAKE.md) proves a model was built from exactly the data it names. This chapter says how that
model is scored against what really happened, so a reader can trust the result, or find where it is
wrong. Every model follows these rules; each model's own plan sets its dates, cases and win rule,
within them.

## The protocol is fixed before training

- **[IONIS-VAL-0001]** Before a model is fitted, its plan states the training cutoff, the buffer after
  it, the development hold-out, the sealed final set, the named cases, the metrics, the baselines and
  the complete win rule. Changing any of them after fitting is a new protocol, recorded as such.
- **[IONIS-VAL-0002]** The sealed final set is not looked at, reported or used for any selection. It is
  scored **once**, after the win rule is committed, and every access to it is logged.
- **[IONIS-VAL-0003]** Held-out data comes after the cutoff and its buffer. Spatial or station
  hold-outs are cut within the training source and leave both ends of a held-out path out; a figure
  from a random split is fit, not skill, and is labelled so.

## What is scored

- **[IONIS-VAL-0010]** "Heard or not" is scored on trials with a known state (decoded, not decoded);
  unknown trials are excluded and counted. Decoded-only comparisons are never presented as reception
  skill, because they reward selection.
- **[IONIS-VAL-0011]** Probability forecasts report a proper score as skill against a climatology fitted
  on the training data only, with calibration and the counts behind every figure. Signal strength is
  scored on decoded observations, conditional on reception, and labelled so.
- **[IONIS-VAL-0012]** Each result carries its uncertainty, with resampling by weather episode and by
  station or path group, not by independent rows.
- **[IONIS-VAL-0013]** Cross-source results (a model trained on WSPR, scored on RBN) are labelled as
  cross-source.

## Baselines

- **[IONIS-VAL-0020]** VOACAP is run on the same held-out paths, bands and hours, never on the model's
  training paths. Its inputs are recorded: method, coefficients, solar inputs, power, antennas, noise
  and thresholds. Where power and antennas are not matched to the observation, VOACAP is compared by
  correlation, not by level.
- **[IONIS-VAL-0021]** VOACAP's reliability is compared with observed reception, and its predicted
  strength with decoded observations.
- **[IONIS-VAL-0022]** Persistence and the previous model are scored too, each only on cases it never
  trained on.
- **[IONIS-VAL-0023]** VOACAP and its coefficient files are run locally and never redistributed; only
  results are published.

## The loop

- **[IONIS-VAL-0030]** After release, new observations past the sealed set are scored the same way, as
  they arrive, and the results published with the model release and spec version they used.
- **[IONIS-VAL-0031]** Each comparison records its inputs, the model and baseline versions, the scoring
  code, the sample counts and its output checksum.
- **[IONIS-VAL-0032]** Every finding becomes a spec change, a silver rule, or an item in the next
  model's plan. A community recommendation is implemented, or answered with a measured reason why not,
  and credited by name.

## The report

- **[IONIS-VAL-0040]** A model's validation report gives: trial-state conservation, every exclusion with
  its count, matched baseline counts, the scores with their uncertainty, and the checksums of the
  results. Published summaries pass [Privacy](README.md#privacy).
