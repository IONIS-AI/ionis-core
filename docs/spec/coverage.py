#!/usr/bin/env python3
"""The silver coverage ledger: list every bronze or silver defect that no silver rule covers.

  python3 docs/spec/coverage.py              the ledger for docs/spec/*.yaml
  python3 docs/spec/coverage.py --dir DIR    the same for the specs in DIR (the tests use this)

A defect of an active bronze or silver table is covered when a silver rule lists it in `covers`
('table SOURCE-n' or 'table OURS-n'), or when the defect itself says why no silver rule is needed
(`silver: {none: <reason>, why: ...}`). Gold and meta tables, and retired tables, are out of scope:
silver reads neither. Format: docs/spec/README.md, "Silver rules".

Prints three lists: defects no rule covers, rules that cover a defect no spec defines, and rules
still open. Exits 0 only when all three are empty, which is D12's sign-off condition; 1 when any is not; 2
when there are no spec files to read. Run specgen.py --check first: this assumes well-formed specs.
"""
import argparse
import sys
from pathlib import Path

import yaml

from specgen import dangling, live_rules

HERE = Path(__file__).resolve().parent
IN_SCOPE = {"bronze", "silver"}


def ledger(specs):
    covered = {c for s in specs for r in live_rules(s) for c in r.get("covers") or []}
    uncovered = []
    for s in specs:
        if s.get("layer") not in IN_SCOPE or s.get("status") != "active":
            continue
        for kind in ("source", "ours"):
            for d in (s.get("defects") or {}).get(kind) or []:
                key = f"{s['table']} {d['id']}"
                if key not in covered and "silver" not in d:
                    uncovered.append(f"{key}\t{' '.join(str(d.get('title', '')).split())}")
    open_rules = [f"{s['table']} {r['id']}\t{' '.join(str(r.get('open', '')).split())}"
                  for s in specs for r in live_rules(s) if r.get("status") == "open"]
    return uncovered, dangling(specs), open_rules


def main():
    ap = argparse.ArgumentParser(description="List bronze and silver defects no silver rule covers.")
    ap.add_argument("--dir", type=Path, default=HERE, help="the specs to read (default: docs/spec)")
    d = ap.parse_args().dir
    files = sorted(d.glob("*.yaml"))
    if not files:
        print(f"no spec files in {d}", file=sys.stderr)
        return 2
    specs = [yaml.safe_load(p.read_text()) for p in files]
    uncovered, bad, open_rules = ledger(specs)
    for title, items in (("no silver rule", uncovered), ("rule covers an unknown defect", bad), ("rule still open", open_rules)):
        print(f"# {title}: {len(items)}")
        print("\n".join(items) + ("\n" if items else ""), end="")
    return 1 if uncovered or bad or open_rules else 0


if __name__ == "__main__":
    sys.exit(main())
