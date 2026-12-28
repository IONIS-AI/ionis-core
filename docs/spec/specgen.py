#!/usr/bin/env python3
"""Generate docs/IONIS-DATA-SPEC-TABLES.md from the table specs in docs/spec/*.yaml.

  python3 docs/spec/specgen.py           write the page
  python3 docs/spec/specgen.py --check   exit 1 if the page or the schema list is out of date, or a
                                         spec is incomplete

The YAML files are the spec; the page is generated, never edited by hand. Format: docs/spec/README.md.

It also writes data/expected-schema.tsv: every active table's columns in order, with type, which
ionis-db-init checks the database against. Retired and planned tables are not in it.
"""
import re
import sys
from pathlib import Path

import yaml

HERE = Path(__file__).resolve().parent
OUT = HERE.parent / "IONIS-DATA-SPEC-TABLES.md"
SCHEMA_OUT = HERE.parent.parent / "data" / "expected-schema.tsv"
INHERIT = re.compile(r"^all of (\S+)'s$")
VERSION_FILE = HERE / "VERSION"
SEMVER = re.compile(r"^(\d+)\.(\d+)\.(\d+)$")
REQUIRED = ["table", "layer", "status", "changed_in", "summary", "derived_from", "writer", "consumers", "columns",
            "defects", "freshness", "reconciliation", "published"]
LAYERS = {"raw", "bronze", "silver", "gold", "meta"}
STATUSES = {"active", "retired", "planned"}
COLUMN_KEYS = {"type", "meaning", "values"}
DATASET_PLATFORMS = {"Hugging Face", "Zenodo", "SourceForge"}
# Silver rules and the coverage ledger (docs/spec/README.md, "Silver rules"): every bronze or silver
# defect is covered by a silver rule, or says why no rule is needed (one of NO_RULE).
RULE_KEYS = {"id", "title", "covers", "output", "detail", "test", "status"}
RULE_OUTPUTS = {"reject", "flag", "column", "keep", "order"}
RULE_STATUSES = {"settled", "open"}
NO_RULE = {"fixed-in-bronze", "upstream-only", "retired", "replay", "gold-only", "no-silver-consequence"}
COVERS = re.compile(r"^(\S+) ((?:SOURCE|OURS)-\d+[a-z]?)$")


def semver(v):
    m = SEMVER.match(str(v))
    return tuple(int(x) for x in m.groups()) if m else None


def problems(spec, path, version):
    out = [f"{path.name}: missing `{k}`" for k in REQUIRED if k not in spec]
    changed = semver(spec.get("changed_in"))
    if changed is None:
        out.append(f"{path.name}: changed_in must be a version, MAJOR.MINOR.PATCH")
    elif changed > version:
        out.append(f"{path.name}: changed_in {spec['changed_in']} is above the spec VERSION")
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
    ids = [d.get("id") for kind in ("ours", "source") for d in (spec.get("defects") or {}).get(kind) or []]
    for dup in sorted({i for i in ids if i is not None and ids.count(i) > 1}):
        out.append(f"{path.name}: defect id {dup} is used more than once")
    for kind in ("ours", "source"):
        for d in (spec.get("defects") or {}).get(kind) or []:
            if "id" not in d or "title" not in d:
                out.append(f"{path.name}: a {kind} defect needs id and title")
            if kind == "source" and "curation" not in d:
                out.append(f"{path.name}: {d.get('id')} is SOURCE and must say how curation handles it")
            # The title says what's wrong; an OURS defect is ours to fix, so it must say how, always.
            if kind == "ours" and not str(d.get("fix") or "").strip():
                out.append(f"{path.name}: {d.get('id')} is OURS and must say the fix")
    for kind in ("ours", "source"):
        for d in (spec.get("defects") or {}).get(kind) or []:
            if "silver" in d and spec.get("layer") not in ("bronze", "silver"):
                out.append(f"{path.name}: {d.get('id')} silver: only a bronze or silver defect says why no silver rule is needed")
            elif "silver" in d:
                v = d["silver"]
                if (not isinstance(v, dict) or set(v) != {"none", "why"} or not isinstance(v["none"], str)
                        or v["none"] not in NO_RULE or not isinstance(v["why"], str) or not v["why"].strip()):
                    out.append(f"{path.name}: {d.get('id')} silver: needs none (one of {sorted(NO_RULE)}) and why")
    rules = spec.get("rules", [])
    if not isinstance(rules, list) or not all(isinstance(r, dict) for r in rules):
        return out + [f"{path.name}: rules must be a list of entries"]
    if rules and spec.get("layer") != "silver":
        out.append(f"{path.name}: only a silver table may have rules; this one is {spec.get('layer')}")
    rids = [r.get("id") for r in rules if isinstance(r.get("id"), str)]
    for dup in sorted({i for i in rids if i is not None and rids.count(i) > 1}):
        out.append(f"{path.name}: rule id {dup} is used more than once")
    for r in rules:
        missing = {k for k in RULE_KEYS - {"covers"} if not isinstance(r.get(k), str) or not r[k].strip()}
        if missing:
            out.append(f"{path.name}: rule {r.get('id')} missing {sorted(missing)}")
        if not isinstance(r.get("output"), str) or r["output"] not in RULE_OUTPUTS:
            out.append(f"{path.name}: rule {r.get('id')} output must be one of {sorted(RULE_OUTPUTS)}")
        if not isinstance(r.get("status"), str) or r["status"] not in RULE_STATUSES:
            out.append(f"{path.name}: rule {r.get('id')} status must be one of {sorted(RULE_STATUSES)}")
        cols = spec.get("columns") or {}
        fc = r.get("flag_column")
        if fc is not None and (r.get("output") != "flag" or not isinstance(fc, str)
                               or str((cols.get(fc) or {}).get("type")).strip('"') not in ("Bool", "Nullable(Bool)")):
            out.append(f"{path.name}: rule {r.get('id')} flag_column must be a Bool column of the table, on a flag rule")
        if r.get("output") == "flag" and fc is None:
            out.append(f"{path.name}: rule {r.get('id')} is a flag rule and must name its flag_column")
        if r.get("output") == "column" and not r.get("sets"):
            out.append(f"{path.name}: rule {r.get('id')} is a column rule and must list the columns it sets")
        if "fires_value" in r and not isinstance(r["fires_value"], bool):
            out.append(f"{path.name}: rule {r.get('id')} fires_value must be true or false")
        sets = r.get("sets")
        if sets is not None and (r.get("output") not in ("column", "flag") or not isinstance(sets, list) or not sets
                                 or not all(isinstance(c, str) and c in cols for c in sets)):
            out.append(f"{path.name}: rule {r.get('id')} sets must list columns of the table, on a column or flag rule")
        if r.get("status") == "open" and (not isinstance(r.get("open"), str) or not r["open"].strip()):
            out.append(f"{path.name}: rule {r.get('id')} is open and must say what is to be decided (open:)")
        covers = r.get("covers")
        if not isinstance(covers, list) or not covers:
            out.append(f"{path.name}: rule {r.get('id')} covers must be a list of one or more defects")
            covers = []
        for c in covers:
            if not isinstance(c, str) or not COVERS.match(c):
                out.append(f"{path.name}: rule {r.get('id')} covers {c!r}: write 'table SOURCE-n' or 'table OURS-n'")
    pub = spec.get("published")
    if isinstance(pub, list) and pub and spec.get("layer") != "gold":
        out.append(f"{path.name}: only a gold table may have published figures (the privacy rule); this one is {spec.get('layer')}")
    if isinstance(pub, list):
        for x in pub:
            if not x.get("privacy"):
                out.append(f"{path.name}: published figure {x.get('figure')!r} must state its privacy")
            if not x.get("where"):
                out.append(f"{path.name}: published figure {x.get('figure')!r} must say where it's published")
            if set(x.get("where") or []) & DATASET_PLATFORMS and not x.get("conforms_to"):
                out.append(f"{path.name}: published dataset {x.get('figure')!r} must say which spec version it conforms_to")
    return out


def defect_ids(specs):
    """Every defect a silver rule may cover, as 'table ID': those of active bronze and silver tables."""
    return {f"{s['table']} {d['id']}" for s in specs if s.get("layer") in ("bronze", "silver") and s.get("status") == "active"
            for kind in ("ours", "source") for d in (s.get("defects") or {}).get(kind) or [] if "id" in d}


def own_planned(spec):
    """A planned silver table's own defects (OURS), which only its own rules may cover: they are what fixes them."""
    if spec.get("layer") != "silver" or spec.get("status") != "planned":
        return set()
    return {f"{spec['table']} {d['id']}" for d in (spec.get("defects") or {}).get("ours") or [] if "id" in d}


def live_rules(spec):
    """A retired silver table's rules cover nothing; a planned one's do (they are what gets built)."""
    return spec.get("rules") or [] if spec.get("status") in ("active", "planned") else []


def dangling(specs):
    """Rules that cover a defect no spec has."""
    known = defect_ids(specs)
    exempt = {f"{s['table']} {d['id']}" for s in specs for kind in ("ours", "source")
              for d in (s.get("defects") or {}).get(kind) or [] if "id" in d and "silver" in d}
    out = []
    for s in specs:
        for r in live_rules(s):
            for c in r.get("covers") or []:
                if c not in known and c not in own_planned(s):
                    out.append(f"{s['table']}.yaml: rule {r.get('id')} covers {c}, which no active bronze or silver spec defines")
                elif c in exempt:
                    out.append(f"{s['table']}.yaml: rule {r.get('id')} covers {c}, which says no silver rule is needed")
    return out


def cell(v):
    return " ".join(str(v).split()).replace("|", "\\|") if v is not None else ""


def num(v):
    return f"{v:,}" if isinstance(v, int) else cell(v)


def no_rule(d):
    v = d.get("silver")
    return f" Silver: no rule ({v['none']}): {cell(v['why'])}" if v else ""


def render(spec):
    t = spec["table"]
    L = [f"## `{t}`", "", f"**Layer:** {spec['layer']} · **Status:** {spec['status']} · **Changed in:** {spec['changed_in']}", "", cell(spec["summary"]), ""]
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
    if d.get("merge"):
        L += [f"**Merge:** {cell(d['merge'])}", ""]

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
        L += [f"| {x['id']} | {cell(x['title'])} | {num(x.get('rows'))} | {cell(x.get('detail'))} | {cell(x.get('fix'))}{no_rule(x)} |"
              for x in ours]
        L.append("")
    if source:
        L += ["### Defects: source (garbage in, handled by curation)", "",
              "| Id | What arrives | Columns | Rows | Curation |", "|---|---|---|--:|---|"]
        for x in source:
            rows = num(x.get("rows")) + (f" {x['rows_unit']}" if x.get("rows_unit") else "")
            title = cell(x["title"]) + (f" ({cell(x['measured'])})" if x.get("measured") else "")
            detail = f" {cell(x['detail'])}" if x.get("detail") else ""
            L.append(f"| {x['id']} | {title}{detail} | {', '.join(x.get('columns', []))} | {rows} | {cell(x['curation'])}{no_rule(x)} |")
        L.append("")
    if spec.get("rules"):
        L += ["### Silver rules", "", "| Id | Rule | Covers | Output | Test | Credit | Status |", "|---|---|---|---|---|---|---|"]
        for r in spec["rules"]:
            status = r["status"] + (f": {cell(r['open'])}" if r["status"] == "open" else "")
            L.append(f"| {r['id']} | **{cell(r['title'])}.** {cell(r['detail'])} | {', '.join(r['covers'])} | {r['output']} | "
                     f"{cell(r['test'])} | {cell(r.get('credit'))} | {status} |")
        L.append("")

    f = spec["freshness"]
    L += ["### Freshness", ""] + [f"- **{k.replace('_', ' ').capitalize()}:** {cell(v)}" for k, v in f.items()] + [""]
    L += ["### Reconciliation", ""] + [f"- Against **{cell(r['against'])}:** {cell(r['how'])}" for r in spec["reconciliation"]] + [""]

    p = spec["published"]
    L += ["### Published", ""]
    if isinstance(p, dict) and "none_directly" in p:
        L += [cell(p["none_directly"]), ""]
    else:
        L += ["| Figure | Where | Conforms to | Meaning | Query |", "|---|---|---|---|---|"]
        L += [f"| {cell(x['figure'])} | {', '.join(x['where'])} | {cell(x.get('conforms_to', '—'))} | {cell(x['meaning'])} | `{cell(x['query'])}` |" for x in p]
        L.append("")
        L += [f"**Privacy of {cell(x['figure'])}:** {cell(x['privacy'])}" for x in p]
        L.append("")
        for x in p:
            if x.get("terms"):
                L += [f"**Terms for {cell(x['figure'])}:** {cell(x['terms'])}", ""]
    return L


def schema_rows(specs):
    """(table, column, type, kind) for every active table, columns in spec order.

    A type written "T ALIAS" or "T MATERIALIZED" is type T of that kind, as ClickHouse reports it. A column written
    "all of X's" stands for every column of table X, in X's order.
    """
    by_name = {s["table"]: s for s in specs}

    def columns(spec, seen=()):
        if spec["table"] in seen:
            raise ValueError(f"{spec['table']}: its columns refer back to itself")
        out = []
        for name, col in spec["columns"].items():
            m = INHERIT.match(name)
            if m:
                if m.group(1) not in by_name:
                    raise ValueError(f"{spec['table']}: {name!r} names a table with no spec")
                out += columns(by_name[m.group(1)], seen + (spec["table"],))
                continue
            raw = (col or {}).get("type")
            if not isinstance(raw, str) or not raw.strip():
                raise ValueError(f"{spec['table']}.{name}: a column needs a type")
            typ = raw.strip()
            kind = ""
            for k in ("ALIAS", "MATERIALIZED"):
                if typ.endswith(" " + k):
                    typ, kind = typ[: -len(k) - 1].strip(), k
            out.append((name, typ, kind))
        return out

    rows = []
    for spec in sorted(specs, key=lambda s: s["table"]):
        if spec["status"] != "active":
            continue
        cols = columns(spec)
        if not cols:
            raise ValueError(f"{spec['table']}: an active table with no columns")
        for name, typ, kind in cols:
            for v in (spec["table"], name, typ):
                if "\t" in v or "\n" in v:
                    raise ValueError(f"{spec['table']}: a tab or newline in {v!r}")
            rows.append((spec["table"], name, typ, kind))
    return rows


def main():
    raw_version = VERSION_FILE.read_text().strip()
    version = semver(raw_version)
    if version is None:
        print(f"{VERSION_FILE.name} must hold MAJOR.MINOR.PATCH", file=sys.stderr)
        return 1
    files = sorted(HERE.glob("*.yaml"))
    specs, errs = [], []
    for path in files:
        spec = yaml.safe_load(path.read_text())
        errs += problems(spec, path, version)
        specs.append(spec)
    if errs:
        print("\n".join(errs), file=sys.stderr)
        return 1
    # References are resolved only once every spec is well formed.
    errs = dangling(specs)
    if errs:
        print("\n".join(errs), file=sys.stderr)
        return 1
    order = {"raw": 0, "bronze": 1, "silver": 2, "gold": 3, "meta": 4}
    specs.sort(key=lambda s: (s["table"].split(".")[0], order[s["layer"]], s["table"]))
    L = ["# IONIS data spec: tables", "",
         f"**IONIS Data Spec {raw_version}.** Changes are listed in [docs/spec/CHANGELOG.md](spec/CHANGELOG.md).", "",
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
    try:
        rows = schema_rows(specs)
    except ValueError as e:
        print(e, file=sys.stderr)
        return 1
    schema = (f"# Generated by docs/spec/specgen.py from IONIS Data Spec {raw_version}. Don't edit.\n"
              "# Active tables only: table, column, type, kind (ALIAS, MATERIALIZED or empty). Read by ionis-db-init.\n"
              f"# rows: {len(rows)}\n"
              + "".join("\t".join(r) + "\n" for r in rows))
    if "--check" in sys.argv:
        stale = [p.name for p, t in ((OUT, text), (SCHEMA_OUT, schema)) if not p.exists() or p.read_text() != t]
        if stale:
            print(f"{', '.join(stale)} out of date: run docs/spec/specgen.py", file=sys.stderr)
            return 1
        return 0
    OUT.write_text(text)
    SCHEMA_OUT.write_text(schema)
    tables = len({r[0] for r in rows})
    print(f"wrote {OUT.relative_to(HERE.parent.parent)} ({len(specs)} tables) and "
          f"{SCHEMA_OUT.relative_to(HERE.parent.parent)} ({tables} active tables, {len(rows)} columns)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
