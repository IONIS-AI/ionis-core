#!/usr/bin/env python3
"""Check the known-answer cases of every silver table with rules (docs/spec/tests/silver/).

  python3 docs/spec/cases.py

Every silver table with rules has a cases file, docs/spec/tests/silver/<table>.cases.yaml. Each case
names an existing rule, says whether the rule acts on it (`fires`), gives bronze rows and what silver
must do. Every reject, flag and column rule has a case each way; every keep and order rule at least
one. The silver build runs the cases as its tests (D14); this checks only that they are there.
"""
import sys
from pathlib import Path

import yaml

HERE = Path(__file__).resolve().parent
CASES = HERE / "tests" / "silver"


def check(specs, cases_dir):
    out = []
    with_rules = {s["table"] for s in specs if s.get("rules")}
    for f in sorted(cases_dir.glob("*.cases.yaml")):
        if f.name.removesuffix(".cases.yaml") not in with_rules:
            out.append(f"{f.name}: no silver table with rules has this name; remove it or add the rules")
    for s in specs:
        rules = {r["id"]: r for r in s.get("rules") or []}
        if not rules:
            continue
        f = cases_dir / f"{s['table']}.cases.yaml"
        if not f.exists():
            out.append(f"{s['table']}: no cases file ({f.name})")
            continue
        doc = yaml.safe_load(f.read_text())
        seen, labels = {}, {}
        for i, c in enumerate(doc.get("cases") or []):
            where = f"{f.name} case {i + 1} ({c.get('name')!r})"
            if c.get("rule") not in rules:
                out.append(f"{where}: names rule {c.get('rule')}, which {s['table']} doesn't have")
                continue
            rows, expect = c.get("rows"), c.get("expect")
            if (not isinstance(c.get("fires"), bool)
                    or not isinstance(rows, list) or not rows or not all(isinstance(r, dict) for r in rows)
                    or not isinstance(expect, list) or not expect
                    or not all(isinstance(e, dict) and "id" in e and len(e) >= 2 for e in expect)):
                out.append(f"{where}: needs fires (true or false), rows (a list of mappings) and expect "
                           "(a list of mappings, each naming a row and at least one value)")
                continue
            # Expectations are about the last bronze state the case builds from.
            final = c["rows_after"] if "rows_after" in c else rows
            if not isinstance(final, list):
                out.append(f"{where}: rows_after must be a list")
                continue
            ids = {r.get("id", (doc.get("base") or {}).get("id")) for r in final if isinstance(r, dict)}
            dangling = [e["id"] for e in expect if e["id"] not in ids]
            if dangling:
                out.append(f"{where}: expects ids {dangling} that none of its rows has")
                continue
            rule = rules[c["rule"]]

            cols = set(s.get("columns") or {})

            def survives(e):
                return "rejected_by" not in e and e.get("in_silver") is not False

            def shows_survival(e):
                return survives(e) and (e.get("in_silver") is True or bool(set(e) & cols))
            if rule["output"] == "reject":
                # fires: some row is rejected by this rule; not: some row reaches it and survives.
                ok = (any(e.get("rejected_by") == c["rule"] for e in expect) if c["fires"]
                      else any(shows_survival(e) for e in expect)
                      and not any(e.get("rejected_by") == c["rule"] for e in expect))
                if not ok:
                    out.append(f"{where}: fires is {c['fires']} but no expected row "
                               f"{'is rejected by' if c['fires'] else 'survives'} {c['rule']}")
                    continue
            if rule.get("sets") and not any(survives(e) and set(e) & set(rule["sets"]) for e in expect):
                out.append(f"{where}: no surviving expected row checks a column {c['rule']} sets ({', '.join(rule['sets'])})")
                continue
            if rule.get("flag_column"):
                # fires: some row has the rule's flag set; not: some row has it unset.
                fc = rule["flag_column"]
                on = rule.get("fires_value", True)
                want = on if c["fires"] else (not on)
                if (not any(survives(e) and e.get(fc) is want for e in expect)
                        or (not c["fires"] and any(survives(e) and e.get(fc) is on for e in expect))):
                    out.append(f"{where}: fires is {c['fires']} but the expected rows don't show "
                               f"{fc} {str(want).lower()} (and never {str(on).lower()} when it doesn't act)")
                    continue
            key = (c["rule"], yaml.safe_dump({k: v for k, v in c.items() if k not in ("name", "fires")}, sort_keys=True))
            if key in labels and labels[key] != c["fires"]:
                out.append(f"{where}: the same input and expectation appear with fires true and false")
                continue
            labels[key] = c["fires"]
            seen.setdefault(c["rule"], set()).add(c["fires"])
        for rid, r in rules.items():
            need = {True, False} if r["output"] in ("reject", "flag", "column") else {True}
            missing = need - seen.get(rid, set())
            if missing and not (r["output"] in ("keep", "order") and seen.get(rid)):
                out.append(f"{s['table']} {rid}: no case where it {'acts' if True in missing else 'does not act'}")
    return out


def main():
    specs = [yaml.safe_load(p.read_text()) for p in sorted(HERE.glob("*.yaml"))]
    errs = check(specs, CASES)
    print("\n".join(errs) if errs else "cases: every silver rule has its cases")
    return 1 if errs else 0


if __name__ == "__main__":
    sys.exit(main())
