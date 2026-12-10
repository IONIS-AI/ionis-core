#!/usr/bin/env python3
"""Generate docs/IONIS-DATA-SPEC-TABLES.md from the table specs in docs/spec/*.yaml.

  python3 docs/spec/specgen.py           write the page
  python3 docs/spec/specgen.py --check   exit 1 if the page is out of date or a spec is incomplete

The YAML files are the spec; the page is generated, never edited by hand. Format: docs/spec/README.md.
"""
import sys
from pathlib import Path

import yaml

HERE = Path(__file__).resolve().parent
OUT = HERE.parent / "IONIS-DATA-SPEC-TABLES.md"
REQUIRED = ["table", "layer", "status", "summary", "derived_from", "writer", "consumers", "columns",
            "defects", "freshness", "reconciliation", "published"]
LAYERS = {"raw", "bronze", "silver", "gold", "meta"}
STATUSES = {"active", "retired", "planned"}
COLUMN_KEYS = {"type", "meaning", "values"}


def problems(spec, path):
    out = [f"{path.name}: missing `{k}`" for k in REQUIRED if k not in spec]
    if spec.get("layer") not in LAYERS:
        out.append(f"{path.name}: layer must be one of {sorted(LAYERS)}")
    if spec.get("status") not in STATUSES:
        out.append(f"{path.name}: status must be one of {sorted(STATUSES)}")
    if path.stem != spec.get("table"):
        out.append(f"{path.name}: file name must be the table name")
    for col, c in (spec.get("columns") or {}).items():
        missing = COLUMN_KEYS - set(c or {})
        if missing:
            out.append(f"{path.name}: column {col} missing {sorted(missing)}")
    for kind in ("ours", "source"):
        for d in (spec.get("defects") or {}).get(kind) or []:
            if "id" not in d or "title" not in d:
                out.append(f"{path.name}: a {kind} defect needs id and title")
            if kind == "source" and "curation" not in d:
                out.append(f"{path.name}: {d.get('id')} is SOURCE and must say how curation handles it")
            if kind == "ours" and "fix" not in d and "detail" not in d:
                out.append(f"{path.name}: {d.get('id')} is OURS and must say what's wrong and the fix")
    pub = spec.get("published")
    if isinstance(pub, list):
        for x in pub:
            if not x.get("where"):
                out.append(f"{path.name}: published figure {x.get('figure')!r} must say where it's published")
    return out


def cell(v):
    return " ".join(str(v).split()).replace("|", "\\|") if v is not None else ""


def num(v):
    return f"{v:,}" if isinstance(v, int) else cell(v)


def render(spec):
    t = spec["table"]
    L = [f"## `{t}`", "", f"**Layer:** {spec['layer']} · **Status:** {spec['status']}", "", cell(spec["summary"]), ""]
    if spec.get("open"):
        L += [f"**Open:** {cell(spec['open'])}", ""]
    if spec.get("planned"):
        L += ["### Planned (not built yet)", "", "The fix package builds to this:", ""]
        L += [f"- {cell(x)}" for x in spec["planned"]] + [""]

    d = spec["derived_from"]
    L += ["### Derived from", ""]
    for s in d.get("sources", []):
        L.append(f"- **{cell(s['name'])}:** {cell(s.get('what'))}. Kept: {cell(s.get('kept'))}.")
    if d.get("tables"):
        L.append("- Tables: " + ", ".join(f"`{x}`" for x in d["tables"]))
    L += ["", f"**Reproducible:** {cell(d.get('reproducible'))}", ""]

    w = spec["writer"]
    L += ["### Writer", "", cell(w.get("target")), ""]
    if w.get("today"):
        L += ["| Today | Repo | Input | Scheduled |", "|---|---|---|---|"]
        L += [f"| `{x['program']}` | {x['repo']} | {cell(x.get('input'))} | {'yes' if x.get('scheduled') else 'no'} |"
              for x in w["today"]]
        L.append("")
    if w.get("retire"):
        L += ["To retire: " + ", ".join(f"`{x}`" for x in w["retire"]) + ".", ""]
    if w.get("open"):
        L += [f"**Open:** {cell(w['open'])}", ""]

    L += ["### Consumers", "", "| Consumer | Use |", "|---|---|"]
    L += [f"| {cell(c['name'])} | {cell(c['use'])} |" for c in spec["consumers"]]
    L.append("")

    if spec.get("storage"):
        s = spec["storage"]
        L += ["### Storage", "", f"{s.get('engine', '')}, partitioned by `{s.get('partition_by', '')}`, "
              f"ordered by `({', '.join(s.get('order_by', []))})`. {cell(s.get('layout_note'))}", ""]

    L += ["### Columns", "", "| Column | Type | Unit | Meaning | Values | Empty / zero means | Checked against source |",
          "|---|---|---|---|---|---|---|"]
    for name, c in spec["columns"].items():
        L.append(f"| `{name}` | {c['type']} | {cell(c.get('unit'))} | {cell(c['meaning'])} | {cell(c['values'])} | "
                 f"{cell(c.get('empty_means'))} | {cell(c.get('source_check'))} |")
    L.append("")

    ours = spec["defects"].get("ours") or []
    source = spec["defects"].get("source") or []
    if ours:
        L += ["### Defects: ours (to fix)", "", "| Id | Defect | Rows | Detail | Fix |", "|---|---|--:|---|---|"]
        L += [f"| {x['id']} | {cell(x['title'])} | {num(x.get('rows'))} | {cell(x.get('detail'))} | {cell(x.get('fix'))} |"
              for x in ours]
        L.append("")
    if source:
        L += ["### Defects: source (garbage in, handled by curation)", "",
              "| Id | What arrives | Columns | Rows | Curation |", "|---|---|---|--:|---|"]
        for x in source:
            rows = num(x.get("rows")) + (f" {x['rows_unit']}" if x.get("rows_unit") else "")
            title = cell(x["title"]) + (f" ({cell(x['measured'])})" if x.get("measured") else "")
            detail = f" {cell(x['detail'])}" if x.get("detail") else ""
            L.append(f"| {x['id']} | {title}{detail} | {', '.join(x.get('columns', []))} | {rows} | {cell(x['curation'])} |")
        L.append("")

    f = spec["freshness"]
    L += ["### Freshness", ""] + [f"- **{k.replace('_', ' ').capitalize()}:** {cell(v)}" for k, v in f.items()] + [""]
    L += ["### Reconciliation", ""] + [f"- Against **{cell(r['against'])}:** {cell(r['how'])}" for r in spec["reconciliation"]] + [""]

    p = spec["published"]
    L += ["### Published", ""]
    if isinstance(p, dict) and "none_directly" in p:
        L += [cell(p["none_directly"]), ""]
    else:
        L += ["| Figure | Where | Meaning | Query |", "|---|---|---|---|"]
        L += [f"| {cell(x['figure'])} | {', '.join(x['where'])} | {cell(x['meaning'])} | `{cell(x['query'])}` |" for x in p]
        L.append("")
    return L


def main():
    files = sorted(HERE.glob("*.yaml"))
    specs, errs = [], []
    for path in files:
        spec = yaml.safe_load(path.read_text())
        errs += problems(spec, path)
        specs.append(spec)
    if errs:
        print("\n".join(errs), file=sys.stderr)
        return 1
    order = {"raw": 0, "bronze": 1, "silver": 2, "gold": 3, "meta": 4}
    specs.sort(key=lambda s: (s["table"].split(".")[0], order[s["layer"]], s["table"]))
    L = ["# IONIS data spec: tables", "",
         "Generated from `docs/spec/*.yaml` by `docs/spec/specgen.py`. Don't edit this page; edit the YAML.",
         "The design behind it is in [IONIS-DATA-SPEC.md](IONIS-DATA-SPEC.md).", "",
         "Bronze keeps what the source sent; curation (silver) rejects or corrects it; gold is what the model and the",
         "public figures read. Defects are of two kinds: **ours** (damage the pipeline did, to be fixed) and **source**",
         "(garbage that arrived, which bronze keeps and curation must handle). **Meta** tables record loads and checks;",
         "they hold no observations.", "",
         "| Table | Layer | Status |", "|---|---|---|"]
    L += [f"| [`{s['table']}`](#{s['table'].replace('.', '')}) | {s['layer']} | {s['status']} |" for s in specs]
    L.append("")
    for s in specs:
        L += render(s)
    text = "\n".join(L).rstrip() + "\n"
    if "--check" in sys.argv:
        if not OUT.exists() or OUT.read_text() != text:
            print(f"{OUT.name} is out of date: run docs/spec/specgen.py", file=sys.stderr)
            return 1
        return 0
    OUT.write_text(text)
    print(f"wrote {OUT.relative_to(HERE.parent.parent)} ({len(specs)} tables)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
