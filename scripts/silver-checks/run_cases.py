#!/usr/bin/env python3
"""Run silver tables' known-answer cases against their build SQL in clickhouse-local.

Two steps, run by run_cases.sh around clickhouse-local (no server, no network):
  run_cases.py sql OUT.sql        for every case of every table with an adapter below: a database of its
                                  own, the bronze tables from src/*.sql, the case's rows, then the table's
                                  own build SQL (scripts/silver/<table>/) with the case's parameters, and
                                  a query of what it built, tagged with the case
  run_cases.py compare IN.json    compare what was built with each case's expectations; exit 1 on any
                                  difference or missing answer

The build SQL is the same file the pilot and production builds run: a case changes only the database
names and parameters it is given.
"""
import json
import re
from collections import Counter
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[2]
CASES = ROOT / "docs/spec/tests/silver"
BUILD = ROOT / "scripts/silver"
VALID = re.compile(r"^[A-R]{2}[0-9]{2}([A-X]{2})?$")


def statements(text):
    """Split SQL into statements on ';' outside quotes and comments."""
    out, cur, q, i = [], [], None, 0
    while i < len(text):
        ch = text[i]
        if q:
            cur.append(ch)
            if ch == "\\":
                cur.append(text[i + 1]); i += 1
            elif ch == q:
                q = None
        elif text.startswith("--", i):
            j = text.find("\n", i)
            i = len(text) if j < 0 else j
            continue
        elif ch in "'\"`":
            q = ch; cur.append(ch)
        elif ch == ";":
            out.append("".join(cur).strip()); cur = []
        else:
            cur.append(ch)
        i += 1
    if "".join(cur).strip():
        out.append("".join(cur).strip())
    return [s for s in out if s]


def source_ddl(table, db):
    """wspr.<table>'s CREATE TABLE and later ALTERs from src/*.sql, moved into database db."""
    out = []
    for f in sorted((ROOT / "src").glob("*.sql")):
        for s in statements(f.read_text()):
            if re.match(rf"(CREATE TABLE IF NOT EXISTS|ALTER TABLE)\s+wspr\.{table}\b", s):
                out.append(s.replace(f"wspr.{table}", f"{db}.{table}", 1) + ";")
    if not out:
        sys.exit(f"no DDL for wspr.{table} in src/")
    return out


def lit(v):
    if v is None:
        return "NULL"
    if isinstance(v, bool):
        return "1" if v else "0"
    if isinstance(v, (int, float)):
        return repr(v)
    return "'" + str(v).replace("\\", "\\\\").replace("'", "\\'") + "'"


def insert(db, table, row):
    cols = ", ".join(row)
    return f"INSERT INTO {db}.{table} ({cols}) VALUES ({', '.join(lit(v) for v in row.values())});"


def params(**kw):
    return [f"SET param_{k} = {lit(str(v))};" for k, v in kw.items()]


def build_file(table, name):
    return [s + ";" for s in statements((BUILD / table / name).read_text())]


def strip(s):
    return str(s).replace("\0", "")


def expand(rows):
    """A case row with `repeat: N` stands for N identical bronze rows."""
    out = []
    for r in rows:
        r = dict(r)
        n = r.pop("repeat", 1)
        if not isinstance(n, int) or isinstance(n, bool) or n < 1:
            sys.exit(f"repeat must be a positive integer, not {n!r}")
        out += [r] * n
    return out


def inserts(db, table, rows):
    """One INSERT per run of rows with the same columns, so a repeated row is not thousands of parts."""
    out, run = [], []
    for r in rows + [None]:
        if run and (r is None or list(r) != list(run[0])):
            vals = ", ".join("(" + ", ".join(lit(v) for v in x.values()) + ")" for x in run)
            out.append(f"INSERT INTO {db}.{table} ({', '.join(run[0])}) VALUES {vals};")
            run = []
        if r is not None:
            run.append(r)
    return out


# --- wspr.balloon_list ----------------------------------------------------------------------------
class BalloonList:
    table = "wspr.balloon_list"

    def versions(self, doc, c):
        base = doc.get("base") or {}
        n = max(len(c.get("bronze_through") or []), 2 if "rows_after" in c else 1)
        out = []
        for v in range(1, n + 1):
            rows = expand(c["rows_after"] if (v >= 2 and "rows_after" in c) else c["rows"])
            through = (c.get("bronze_through") or [None] * n)[v - 1] or max(str({**base, **r}["timestamp"])[:10] for r in rows)
            out.append((v, rows, through))
        return out

    def sql(self, tag, db, doc, c):
        base = doc.get("base") or {}
        out = [f"CREATE DATABASE {db};"] + source_ddl("bronze", db) + source_ddl("wsprdaemon_raw", db)
        out += params(db=db, src=db) + build_file("wspr.balloon_list", "ddl.sql")
        loaded = None
        for v, rows, through in self.versions(doc, c):
            if rows != loaded:
                out.append(f"TRUNCATE TABLE {db}.bronze;")
                out += inserts(db, "bronze", [{**base, **r} for r in rows])
                loaded = rows
            if v == 1:
                out += [insert(db, "wsprdaemon_raw", w) for w in c.get("wsprdaemon") or []]
            out += params(list_version=v, bronze_through=through, velocity_from="1970-01-01", velocity_to=through)
            out += build_file("wspr.balloon_list", "velocity.sql") + build_file("wspr.balloon_list", "type2.sql")
        out.append(f"SELECT {lit(tag)} AS case_tag, list_version, toString(bronze_through) AS bronze_through, callsign, "
                   f"flag_reason, toString(flag_date) AS flag_date, daily_squares, total_spots FROM {db}.balloon_list "
                   f"FORMAT JSONEachRow;")
        out.append(f"SELECT {lit(tag)} AS case_tag, 'done' AS marker FORMAT JSONEachRow;")
        return out

    def oracle(self, doc, c, rows, through, wd):
        """RULE-2 and RULE-3 recomputed in Python from the case's rows: the whole expected version."""
        base = doc.get("base") or {}
        ok = re.compile(r"^[A-Z0-9/]{3,12}$")
        rows = [{**base, **r} for r in rows if str({**base, **r}["timestamp"])[:10] <= through]
        wd = [w for w in wd if str(w["time"])[:10] <= through]
        valid = lambda g: bool(VALID.match(strip(g or "").upper()))
        out, days = set(), {}
        for r in rows:
            cs = strip(r["callsign"])
            if ok.match(cs):
                d = days.setdefault((cs, str(r["timestamp"])[:10]), [{}, 0])
                d[1] += 1
                if valid(r.get("grid")):
                    k = strip(r["grid"]).upper()[:4]
                    d[0][k] = d[0].get(k, 0) + 1
        for (cs, day), (sq, n) in days.items():
            located = sum(sq.values())
            if len(sq) >= 45 and max(sq.values()) / located < 0.9:
                out.add((cs, "velocity_day", day, len(sq), n))
        located = ({strip(r["callsign"]) for r in rows if valid(r.get("grid"))}
                   | {strip(r["reporter"]) for r in rows if valid(r.get("reporter_grid"))}
                   | {re.sub(r"^<(.*)>$", r"\1", w["tx_sign"]) for w in wd if valid(w.get("tx_loc"))}
                   | {w["rx_sign"] for w in wd if valid(w.get("rx_loc"))})
        spots = {}
        for r in rows:
            cs = strip(r["callsign"])
            if ok.match(cs):
                spots[cs] = spots.get(cs, 0) + 1
        out |= {(cs, "type2_telemetry", "1970-01-01", 0, n) for cs, n in spots.items() if cs not in located}
        return out

    def check(self, doc, c, got):
        base = doc.get("base") or {}
        bad = []
        vers = {v: rows for v, rows, _ in self.versions(doc, c)}
        expected_versions = {v for v, _, _ in self.versions(doc, c)}
        for g in got:
            if g["list_version"] not in expected_versions:
                bad.append(f"unexpected version {g['list_version']}: {g['callsign']}")
        for v, rows, through in self.versions(doc, c):
            built = Counter((g["callsign"], g["flag_reason"], g["flag_date"], g["daily_squares"], g["total_spots"])
                            for g in got if g["list_version"] == v)
            want = Counter(self.oracle(doc, c, rows, through, c.get("wsprdaemon") or []))
            for k in sorted((built - want).elements()):
                bad.append(f"version {v}: unexpected entry {k}")
            for k in sorted((want - built).elements()):
                bad.append(f"version {v}: missing entry {k}")
            for g in got:
                if g["list_version"] == v and g["bronze_through"] != through:
                    bad.append(f"version {v}: bronze_through {g['bronze_through']}, expected {through}")
        for e in c["expect"]:
            v = e.get("version", 1)
            rows = {r.get("id", base.get("id")): {**base, **r} for r in vers[v]}
            row = rows[e["id"]]
            cs, day = strip(row["callsign"]), str(row["timestamp"])[:10]
            hits = [g for g in got if g["list_version"] == v and g["callsign"] == cs
                    and (g["flag_reason"] == "type2_telemetry" or g["flag_date"] == day)]
            entry = hits[0] if hits else None
            for k, want in e.items():
                if k in ("id", "version"):
                    continue
                have = (entry is not None) if k == "listed" else (entry or {}).get(k)
                if k == "flag_date" and want is not None:
                    want = str(want)
                if have != want:
                    bad.append(f"id {e['id']} version {v}: {k} = {have!r}, expected {want!r}")
            if len(hits) > 1:
                bad.append(f"id {e['id']} version {v}: {len(hits)} entries for one callsign and day")
        return bad


ADAPTERS = [BalloonList()]


def all_cases():
    for a in ADAPTERS:
        doc = yaml.safe_load((CASES / f"{a.table}.cases.yaml").read_text())
        for i, c in enumerate(doc["cases"], 1):
            yield a, doc, c, f"{a.table} case {i} ({c['name']})", f"case_{a.table.replace('.', '_')}_{i}"


def write_sql(path):
    out = []
    for a, doc, c, tag, db in all_cases():
        out += a.sql(tag, db, doc, c)
    Path(path).write_text("\n".join(out) + "\n")


def compare(path):
    got, done = {}, set()
    for line in Path(path).read_text().splitlines():
        r = json.loads(line)
        tag = r.pop("case_tag")
        if r.get("marker") == "done":
            done.add(tag)
        else:
            got.setdefault(tag, []).append(r)
    n, bad = 0, []
    for a, doc, c, tag, _ in all_cases():
        n += 1
        if tag not in done:
            bad.append(f"{tag}: no answer (the build did not finish)")
            continue
        bad += [f"{tag}: {m}" for m in a.check(doc, c, got.get(tag, []))]
    for m in bad:
        print(m)
    print(f"silver cases: {n} cases, {len(bad)} differences:", "FAIL" if bad else "PASS")
    return 1 if bad else 0


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[1] not in ("sql", "compare"):
        sys.exit(__doc__)
    sys.exit(write_sql(sys.argv[2]) if sys.argv[1] == "sql" else compare(sys.argv[2]))
