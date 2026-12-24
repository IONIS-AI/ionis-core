# IONIS in two pages

**What it is.** IONIS is an open project to predict HF propagation, the question every operator asks:
*is this band open from here to there, right now?* It learns from what amateur radio stations actually
hear, billions of times over, and it is checked against what they hear next.

**What it is not.** It is not the last word on propagation, and it is not finished. Where it is wrong,
we say so, and we publish how we know.

For the full story of one real signal, from the air to the model, see the [Handbook](HANDBOOK.md). For
the exact rules, see the [IONIS Data Spec](spec/README.md).

## Where the data comes from

Every day, thousands of stations run **WSPR**, a low-power beacon mode: they transmit a short signal
every two minutes, and thousands of receivers report what they decode. Each report says who was heard,
by whom, on which band, and how strongly. IONIS uses:

- **WSPR reports** from 2008 to today: about **13.3 billion**, from WSPRnet's archive and wspr.live;
- **WsprDaemon**: about **4.1 billion** more, with the receivers' noise measurements;
- **space weather**: solar flux, the Kp and Hp30 geomagnetic indices, solar wind and X-rays.

We also collect PSK Reporter, the Reverse Beacon Network and contest logs, for later work.

## How we look after it

- **We keep every original file, exactly as downloaded.** Nothing is edited. If anyone doubts a later
  step, the original is there to check.
- **We clean it by written rules, and keep what we throw out.** A report is rejected only if it is
  impossible or not a real signal: a time off the WSPR schedule, a locator that doesn't exist, a
  frequency outside every amateur band, or a balloon tracker sending telemetry. Every rejected report
  is kept with the rule that rejected it, and the kept and the rejected always add up to exactly the
  reports we started from.
- **We record every build.** Each version of the cleaned data is fixed and named, so a model can say
  exactly what it was trained on, and anyone can rebuild it.

## How the model learns

A model that only sees the signals that were heard would think every path is always open. So IONIS
also counts the times a signal was **not** heard: every receiver that was listening on that band, in
that two-minute window, and didn't decode it. And when we can't tell whether a receiver was listening,
we say "unknown", and never count it as a failure.

## How we test it

- **We test only on data the model never saw.** The next model, V28, learns from reports up to
  15 November 2025. Everything after that is held back for testing.
- **Part of it is sealed.** Everything from 1 June 2026 is not looked at by anyone until the rule for
  what counts as success is written down. Then it is scored once.
- **We compare it fairly with VOACAP,** the long-standing prediction program, on the same paths, bands
  and hours, with every assumption written down. Then you can see where each one does better.
- **We score it against what really happened:** was the signal heard or not, and how strongly.

## What we got wrong, in the open

Our earlier model, V22-gamma, was published with performance figures that turned out to be fitted to
its own training data. Tested on data it had never seen, such as the 3Y0K Bouvet Island DXpedition in
March 2026, it showed no skill. We corrected the figures publicly, and built V28's testing so that the
same mistake can't happen quietly again.

## What we publish, and what we don't

- **We publish** the rules, the code, the data spec, aggregated datasets, the models and how they were
  tested.
- **We never publish a station's callsign** or any identifier for it, even disguised. Published
  datasets are built so that no single station can be picked out.
- **Results that depend on data we can't publish are labelled as such,** so nobody mistakes them for
  something they can check themselves.

## How you can check us, and help

Everything we claim can be checked: the rules, the counts and the tests are public, and versioned so
they can be cited. If something looks wrong, tell us. Every report is either fixed or answered with a
measured reason, and credited to whoever raised it.

**Links:** [ionis-ai.com](https://ionis-ai.com) · [Datasets on Hugging Face](https://huggingface.co/ionis-ai) ·
[Source code](https://github.com/IONIS-AI)
