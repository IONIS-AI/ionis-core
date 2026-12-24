#!/usr/bin/env python3
"""verification.py — the verification matrix covers every requirement exactly once.

Reads the numbered requirements in LAKE.md and VALIDATION.md and the rows of VERIFICATION.md.
Fails (exit 1) when a requirement has no row, a row is listed twice, a row names no requirement in
a chapter, a status is not one of the three, or a row claims implemented or verified with no
evidence, or verified while its check is still to be written.
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
REQ = re.compile(r"^- \*\*\[(IONIS-(?:LAKE|VAL)-\d{4})\]\*\*", re.M)
STATUSES = {"specified", "implemented", "verified"}


def main():
    defined = []
    for chapter in ("LAKE.md", "VALIDATION.md"):
        defined += REQ.findall((HERE / chapter).read_text())
    errors = [f"{r}: defined twice in the chapters" for r in sorted({r for r in defined if defined.count(r) > 1})]
    rows = {}
    for line in (HERE / "VERIFICATION.md").read_text().splitlines():
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) != 5 or not re.fullmatch(r"IONIS-(LAKE|VAL)-\d{4}", cells[0]):
            continue
        req, _, check, status, evidence = cells
        if req in rows:
            errors.append(f"{req}: listed twice in VERIFICATION.md")
        rows[req] = (check, status, evidence)
        if status not in STATUSES:
            errors.append(f"{req}: status {status!r} is not one of {sorted(STATUSES)}")
        if status in ("implemented", "verified") and not evidence:
            errors.append(f"{req}: {status} with no evidence")
        if status == "verified" and "(to write)" in check:
            errors.append(f"{req}: verified, but its check is still to be written")
    errors += [f"{r}: in a chapter but not in VERIFICATION.md" for r in defined if r not in rows]
    errors += [f"{r}: in VERIFICATION.md but in no chapter" for r in rows if r not in defined]
    for e in errors:
        print(e)
    counts = {s: sum(1 for v in rows.values() if v[1] == s) for s in sorted(STATUSES)}
    print(f"{len(set(defined))} requirements; " + ", ".join(f"{n} {s}" for s, n in counts.items()), file=sys.stderr)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
