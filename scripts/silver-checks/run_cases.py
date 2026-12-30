#!/usr/bin/env python3
"""Run silver tables' known-answer cases against their build SQL in clickhouse-local.

Two steps, run by run_cases.sh around clickhouse-local (no server, no network):
  run_cases.py sql OUT.sql        for every case of every table with an adapter below: a database of its
                                  own, the bronze tables from src/*.sql, the case's rows, then the table's
                                  own build SQL (scripts/silver/<table>/) with the case's parameters, and
                                  a query of what it built, tagged with the case
  run_cases.py compare IN.json    compare what was built with each case's expectations; exit 1 on any
                                  difference or missing answer. Every assertion it cannot run is listed
                                  as skipped; with --accept (the acceptance run) a mandatory skip, any
                                  not owned by E2, also exits 1

The build SQL is the same file the pilot and production builds run: a case changes only the database
names and parameters it is given.
"""
from datetime import datetime, timedelta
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


def source_ddl(table, db, schema="wspr"):
    """<schema>.<table>'s CREATE TABLE and later ALTERs from src/*.sql, moved into database db."""
    out = []
    for f in sorted((ROOT / "src").glob("*.sql")):
        for s in statements(f.read_text()):
            if re.match(rf"(CREATE TABLE IF NOT EXISTS|ALTER TABLE)\s+{schema}\.{table}\b", s):
                out.append(s.replace(f"{schema}.{table}", f"{db}.{table}", 1) + ";")
    if not out:
        sys.exit(f"no DDL for {schema}.{table} in src/")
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


def production_check(name, db):
    """A production suite check (scripts/silver-checks/production/<name>) as its statements, its includes
    in place as run.sh renders them (comment lines dropped), its fixed databases read from db."""
    lines = []
    for line in (ROOT / "scripts/silver-checks/production" / name).read_text().splitlines():
        m = re.match(r"^-- include: (\S+)$", line)
        if m:
            lines += [x for x in (BUILD / m.group(1)).read_text().splitlines() if not x.lstrip().startswith("--")]
        elif not line.lstrip().startswith("--"):
            lines.append(re.sub(r"\bFROM (wspr|data_mgmt|station)\.", f"FROM {db}.", line))
    return [q for q in statements("\n".join(lines)) if q.strip()]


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


# --- skipped assertions ----------------------------------------------------------------------------
# An expectation the runner cannot execute is never passed: it is counted here under what it needs, and
# the summary lists every one. A skip whose owner is "E2" is E2's to run (its as-of reader); every other
# skip is mandatory: `compare --accept`, the acceptance run, fails while any remains.
SKIPPED = Counter()
OWNER = {"as_of (E2's as-of reader)": "E2",
         # data_mgmt.gap_register's certification covers wspr, wsprdaemon_spots and wsprdaemon_noise, the feeds
         # silver and the trials read; the other feeds' rules are specified and have no build and no reader
         "gap register RULE-4 to -8: rbn, pskr and dscovr, outside the certified feeds": "the first reader of those feeds"}


def skip(what, n=1):
    SKIPPED[what] += n


# --- WsprDaemon: wspr.wsprdaemon_silver and wspr.wsprdaemon_noise_silver ------------------------------
REJECT_FIELDS = {"rejected_by", "tx_call", "rx_sign", "rx_id", "band", "segment", "mode", "cycle", "code", "mode_ambiguous", "defect"}


def silver_functions():
    """The server-wide functions the silver builds call: ionis_geo_ and ionis_decoder_."""
    return [s + ";" for f in ("src/56-geometry_functions.sql", "src/57-decoder_generation.sql")
            for s in statements((ROOT / f).read_text())]


def path_select(tag, db, table, kind="silver", where=""):
    """The built rows joined to wspr.path_geometry by their squares, as a consumer reads them: the
    path table, built from the case's own silver, holds the geometry the rows no longer carry."""
    return (f"SELECT {lit(tag)} AS case_tag, {lit(kind)} AS kind, s.*, p.* EXCEPT (tx_grid, rx_grid) "
            f"FROM {table} AS s LEFT JOIN {db}.path_geometry AS p USING (tx_grid, rx_grid) {where}"
            f"SETTINGS join_use_nulls = 1 FORMAT JSONEachRow;")


def path_build(db):
    return (params(db=db, silver_db=db, wd_db=db) + build_file("wspr.path_geometry", "ddl.sql")
            + build_file("wspr.path_geometry", "build.sql"))


def map_literal(d):
    return "map(" + ", ".join(f"{lit(k)}, {lit(v)}" for k, v in (d or {}).items()) + ")" if d else "map()"


def close(a, b):
    if isinstance(a, bool) or isinstance(b, bool) or not isinstance(a, (int, float)) or not isinstance(b, (int, float)):
        return a == b
    return abs(a - b) <= 0.05


def ids_of(rows):
    return {r.get("id", 1): r for r in rows}


class WsprDaemon:
    """A WsprDaemon bronze table, one file a day, each with its latest load record."""

    def final_rows(self, doc, c, prior=False):
        """Bronze at the build: `rows_after` where the case has it; `prior` gives bronze at the run before."""
        base = doc.get("base") or {}
        out = []
        for r in expand(c["rows_after"] if "rows_after" in c and not prior else c["rows"]):
            r = {**base, **r}
            day = str(r["time"])[:10]
            r.setdefault("ingested_at", f"{day} 23:59:00")
            out.append(r)
        return out

    def files(self, rows):
        by = {}
        for r in rows:
            by.setdefault(f"{self.folder}/{str(r['time'])[:10]}.parquet", []).append(r)
        return by

    def reconciled(self, c, path, rows):
        if c.get("register", "observed") != "observed":   # RULE-1: the register doesn't clear the day
            return False
        log = self.load_record(c, path, rows)
        return (log["row_count"] == len(rows) and log["rows_read"] == len(rows) and not log.get("rejects")
                and max(str(r["ingested_at"]) for r in rows) <= log["loaded_at"])

    def load_record(self, c, path, rows):
        if "load_log" in c:
            return c["load_log"]
        n = len(rows) + (0 if c.get("load_reconciled", True) else 1)
        return {"row_count": n, "rows_read": n, "loaded_at": max(str(r["ingested_at"]) for r in rows)}

    def setup(self, db, doc, c, prior=False):
        rows = self.final_rows(doc, c, prior)
        out = [f"CREATE DATABASE {db};"] + source_ddl(self.bronze, db) + source_ddl("wsprdaemon_ingest_log", db)
        for path, rs in self.files(rows).items():
            day = path.split("/")[1][:10]
            out += inserts(db, self.bronze, [{**{k: v for k, v in r.items() if k != "id"}, "file_path": path,
                                              "fetched_day": day} for r in rs])
            log = self.load_record(c, path, rs)
            out.append(f"INSERT INTO {db}.wsprdaemon_ingest_log (file_path, file_size, rows_read, row_count, rejects, "
                       f"loaded_at, elapsed_ms, hostname) VALUES ({lit(path)}, 0, {lit(log['rows_read'])}, "
                       f"{lit(log['row_count'])}, {map_literal(log.get('rejects'))}, {lit(log['loaded_at'])}, 0, 'case');")
        days = sorted(str(r["time"])[:10] for r in rows)
        # the gap register build the builder names (build 1): the register's own build over the case's
        # files and load records (data_mgmt.gap_register), unless the case gives the register's state for
        # its days in `register` (observed, partial, gap, or none: the register doesn't cover them)
        out += params(db=db) + build_file("data_mgmt.gap_register", "ddl.sql")
        state = c.get("register")
        if state is None:
            other = "wsprdaemon_noise" if self.bronze == "wsprdaemon_raw" else "wsprdaemon_raw"
            out += source_ddl("bronze", db) + source_ddl("ingest_log", db) + source_ddl(other, db)
            feed = "wsprdaemon_spots" if self.bronze == "wsprdaemon_raw" else "wsprdaemon_noise"
            for path, rs in self.files(rows).items():
                log = self.load_record(c, path, rs)
                out.append(insert(db, "wd_kept_files", {"feed": feed, "day": path.split("/")[1][:10], "file_path": path,
                                                        "file_size": 0, "footer_rows": log["rows_read"]}))
            cut = (datetime.fromisoformat(days[-1]) + timedelta(days=2)).strftime("%Y-%m-%d 00:00:00")
            p = dict(db=db, src=db, cutoff=cut, day_from=days[0], day_to=days[-1])
            out += params(**p) + build_file("data_mgmt.gap_register", "day_status.sql")
            out += params(**p, build_id=1) + build_file("data_mgmt.gap_register", "build.sql")
        elif state != "none":
            feed = "wsprdaemon_spots" if self.bronze == "wsprdaemon_raw" else "wsprdaemon_noise"
            for path in self.files(rows):
                day = path.split("/")[1][:10]
                out.append(f"INSERT INTO {db}.gap_register (build_id, feed, substream, start, end, state, precision, "
                           f"time_basis, reason, evidence) VALUES (1, {lit(feed)}, '', {lit(day + ' 00:00:00')}, "
                           f"toDateTime({lit(day)}, 'UTC') + INTERVAL 1 DAY, {lit(state)}, 'day', 'file day', 'case', '');")
        return rows, out, days[0], days[-1]

    def sql(self, tag, db, doc, c):
        out = self.build(tag, db, doc, c)
        # an incremental case: the run before, from bronze as it stood then, so `rebuilt: false` compares
        # the row the build makes with the one the run before made; and wherever the balloon list's
        # version may change, bronze unchanged or not, since a refused run is read against the run before
        if "rows_after" in c or "balloons_after" in c:
            out += self.build(tag, f"{db}_p", doc, c, prior=True)
        # a load that doesn't reconcile, built again against a register that calls the day observed, so
        # silver's own half of RULE-1 is tested apart from the register's
        if self.unreconciled(doc, c):
            out += self.build(tag, f"{db}_o", doc, {**c, "register": "observed"}, pre="obs_")
        out.append(f"SELECT {lit(tag)} AS case_tag, 'done' AS marker FORMAT JSONEachRow;")
        return out

    def unreconciled(self, doc, c):
        oc = {**c, "register": "observed"}
        return "register" not in c and any(not self.reconciled(oc, p, rs) for p, rs in self.files(self.final_rows(doc, c)).items())

    def register_select(self, tag, db, kind):
        return f"SELECT {lit(tag)} AS case_tag, {lit(kind)} AS kind, * FROM {db}.gap_register FORMAT JSONEachRow;"

    def register_state(self, got, feed, start, end):
        """The register's state over [start, end): partial where any of it is, else observed where any
        of it is, else gap; None where no interval covers it."""
        xs = sorted((g for g in got if g["kind"] == "register" and g["feed"] == feed and g["start"] < end and g["end"] > start),
                    key=lambda g: g["start"])
        # the intervals must cover the window whole, with no hole: otherwise the register doesn't hold it
        if not xs or xs[0]["start"] > start or max(g["end"] for g in xs) < end \
                or any(a["end"] < b["start"] for a, b in zip(xs, xs[1:])):
            return None
        held = {g["state"] for g in xs}
        return next((x for x in ("partial", "observed", "gap") if x in held), None)

    def check(self, doc, c, got):
        rows = self.final_rows(doc, c)
        silver = [g for g in got if g["kind"] == "silver"]
        rejects = [g for g in got if g["kind"] == "reject"]
        bad = []
        # A refused run writes nothing (refuse.sql: the runner stops before the build): silver and its
        # rejects are the run before's, so every expectation is read against those, never against a
        # build the refusal stopped. The expectations still name rows by their ids in the final input;
        # only the reconciliation reads the run before's bronze, which those silver and rejects came from.
        recon = rows
        if any(g["kind"] == "refusal" and int(g["refused"]) == 1 for g in got):
            # a refused run has no output of its own here (sql() emits none), so any row in it is a fault in
            # the answers; that the runner itself stops is balloon_version_check.sh's to judge
            if silver or rejects:
                bad.append(f"a refused run wrote {len(silver)} silver rows and {len(rejects)} rejects, expected none")
            recon = self.final_rows(doc, c, prior=True)
            silver = [{**g, "kind": "silver"} for g in got if g["kind"] == "prior_silver"]
            rejects = [{**g, "kind": "reject"} for g in got if g["kind"] == "prior_reject"]
        # The reconciliation: each bronze row of a built day in silver or one rule's rejects, once; none of another day.
        want = Counter()
        for path, rs in self.files(recon).items():
            if self.reconciled(c, path, rs):
                want.update(self.key(r) for r in rs)
        have = Counter(self.silver_key(g) for g in silver) + Counter(self.reject_key(g) for g in rejects)
        for k in sorted((have - want).elements(), key=str):
            bad.append(f"row {k} built but not expected (a day left out, or a row twice)")
        for k in sorted((want - have).elements(), key=str):
            bad.append(f"row {k} of a built day is in neither silver nor the rejects")
        feed = "wsprdaemon_spots" if self.bronze == "wsprdaemon_raw" else "wsprdaemon_noise"
        # `gaps`: each hour is one interval of the register's, a gap (the opportunity table's half, no
        # trial in a gap, is wspr.opportunity's case "a cycle in a WsprDaemon gap is no trial")
        for h in c.get("gaps") or []:
            t = datetime.fromisoformat(str(h))
            st = self.register_state(got, feed, str(t), str(t + timedelta(hours=1)))
            if st != "gap":
                bad.append(f"hour {h}: the register holds {st!r}, expected 'gap'")
        prior = {self.silver_key(g): g for g in got if g["kind"] == "prior_silver"}
        if self.unreconciled(doc, c):
            obs = {self.silver_key(g) for g in got if g["kind"] == "obs_silver"}
            for e in c["expect"]:
                if "in_silver" in e and (self.key(ids_of(rows)[e["id"]]) in obs) != e["in_silver"]:
                    bad.append(f"id {e['id']}: in_silver against an observed register = {not e['in_silver']}, expected {e['in_silver']}")
        ids = {r.get("id", 1): r for r in rows}
        for e in c["expect"]:
            row = ids[e["id"]]
            s = [g for g in silver if self.silver_key(g) == self.key(row)]
            j = [g for g in rejects if self.reject_key(g) == self.key(row)]
            # A column expectation is about the silver row, unless the case expects a reject, when it is
            # about the reject record (as docs/spec/cases.py reads survives()). A missing row or field is
            # a difference, never a NULL.
            rejected = e.get("rejected_by") is not None
            src = (j[0] if j else None) if rejected else (s[0] if s else None)
            for k, w in e.items():
                if k == "id":
                    continue
                if k == "refused":
                    r = [g["refused"] for g in got if g["kind"] == "refusal"]
                    if r != [1 if w else 0]:
                        bad.append(f"id {e['id']}: refused = {r}, expected {w!r}")
                    continue
                if k == "gap":
                    day = str(row["time"])[:10]
                    h = self.register_state(got, feed, f"{day} 00:00:00", str(datetime.fromisoformat(day) + timedelta(days=1)))
                elif k == "rebuilt":
                    # not rebuilt: the row is the run before's, by key and value
                    p = prior.get(self.key(row))
                    h = (p is None or s == [] or {x: v for x, v in s[0].items() if x != "kind"}
                         != {x: v for x, v in p.items() if x != "kind"})
                elif k == "in_silver":
                    h = bool(s)
                elif k == "rejected_by":
                    h = j[0]["rule"] if j else None
                elif src is None:
                    h = "<no reject record>" if rejected else "<not in silver>"
                elif rejected and k not in REJECT_FIELDS:
                    h = f"<{k} is not a reject field>"
                else:
                    h = src.get(k, f"<no column {k}>")
                if isinstance(w, str) and len(w) == 19 and w[10] == " ":
                    w = str(w)
                if not close(h, w):
                    bad.append(f"id {e['id']}: {k} = {h!r}, expected {w!r}")
        return bad


class WsprDaemonSilver(WsprDaemon):
    table = "wspr.wsprdaemon_silver"
    bronze = "wsprdaemon_raw"
    folder = "spots"

    def key(self, r):
        return (str(r["time"]), r["rx_sign"], r["rx_id"], r["tx_sign"], r["band"])

    def silver_key(self, g):
        return (g["time"], g["rx_sign"], g["rx_id"], g["tx_sign"], g["wd_band"])

    reject_key = silver_key

    def build(self, tag, db, doc, c, prior=False, pre=None):
        pre = pre or ("prior_" if prior else "")
        rows, out, first, last = self.setup(db, doc, c, prior)
        out = silver_functions() + out
        out += params(db=db) + build_file("wspr.balloon_list", "ddl.sql")
        balloons = (c.get("balloons") if prior else c.get("balloons_after", c.get("balloons"))) or []
        out += [insert(db, "balloon_list", {"list_version": 1, "bronze_through": last, "callsign": b["callsign"],
                                            "flag_reason": b["flag_reason"], "flag_date": b["flag_date"],
                                            "daily_squares": 0, "total_spots": 0}) for b in balloons]
        out += params(db=db, src=db, list_db=db, list_version=1, day_from=first, day_to=last, gap_db=db, gap_build=1)
        out += build_file(self.table, "ddl.sql") + build_file(self.table, "build.sql")
        out += params(db=db) + build_file("wspr.silver", "ddl.sql") + path_build(db)
        # The run's output, kept apart from what the build would make. This script builds regardless (its
        # tables are the hypothetical output) and emits them as the run's only when refuse.sql let it go on.
        # It models the refusal and can't show that the runner stops: balloon_version_check.sh runs
        # build_production.sh's own year and requires a refused one to run nothing after the check.
        where = ""
        if not prior and "balloons_after" in c:
            # the runner's refusal (refuse.sql), on the version the run before read (1) and the one now: a
            # new version when the list changed
            new = 2 if (c.get("balloons_after") or []) != (c.get("balloons") or []) else 1
            q = " ".join(l for l in (BUILD / "wspr.balloon_list" / "refuse.sql").read_text().splitlines() if not l.startswith("--"))
            out += params(built=1, list_version=new, run=c.get("run", "full"))
            out.append(f"CREATE TABLE {db}.run_refusal ENGINE = Memory AS SELECT refused FROM ({q});")
            out.append(f"SELECT {lit(tag)} AS case_tag, 'refusal' AS kind, refused FROM {db}.run_refusal FORMAT JSONEachRow;")
            where = f"WHERE (SELECT count() FROM {db}.run_refusal WHERE refused = 1) = 0 "
        out.append(path_select(tag, db, f"{db}.wsprdaemon_silver", pre + "silver", where))
        out.append(f"SELECT {lit(tag)} AS case_tag, '{pre}reject' AS kind, * FROM {db}.wsprdaemon_silver_rejects {where}FORMAT JSONEachRow;")
        out.append(self.register_select(tag, db, pre + "register"))
        return out


class WsprDaemonNoiseSilver(WsprDaemon):
    table = "wspr.wsprdaemon_noise_silver"
    bronze = "wsprdaemon_noise"
    folder = "noise"
    LABELS = {"2200": 100, "630": 101, "160": 102, "80": 103, "80eu": 103, "60": 104, "60eu": 104, "40": 105,
              "30": 106, "20": 107, "17": 108, "15": 109, "12": 110, "10": 111, "6": 200, "4": 201, "2": 202,
              "1": 300, "0": 302}

    def key(self, r):
        return (str(r["time"]), r["site"], r["receiver"], str(r["band"]))

    def silver_key(self, g):
        # silver holds the band code and segment, not the label: the label they come from, by RULE-2
        label = [l for l, b in self.LABELS.items() if b == g["band"] and l.endswith("eu") == (g["segment"] == "eu")]
        return (g["time"], g["rx_sign"], g["rx_id"], label[0] if len(label) == 1 else f"{g['band']}/{g['segment']}")

    def reject_key(self, g):
        return (g["time"], g["site"], g["receiver"], g["label"])

    def build(self, tag, db, doc, c, prior=False, pre=None):
        pre = pre or ("prior_" if prior else "")
        rows, out, first, last = self.setup(db, doc, c, prior)
        out = silver_functions() + out
        out += params(db=db, src=db, day_from=first, day_to=last, gap_db=db, gap_build=1)
        out += build_file(self.table, "ddl.sql") + build_file(self.table, "build.sql")
        for kind, t in (("silver", "wsprdaemon_noise_silver"), ("reject", "wsprdaemon_noise_silver_rejects")):
            out.append(f"SELECT {lit(tag)} AS case_tag, {lit(pre + kind)} AS kind, * FROM {db}.{t} FORMAT JSONEachRow;")
        out.append(self.register_select(tag, db, pre + "register"))
        return out


# --- wspr.silver ------------------------------------------------------------------------------------
class WsprSilver:
    """wspr.silver, then wspr.wsprdaemon_link and RULE-19 on it, from the case's WsprDaemon silver rows (none
    unless it gives `wsprdaemon`): every column, is_singleton included, is read after RULE-19."""
    table = "wspr.silver"
    WD_BASE = {"tx_sign": None, "wd_band": 0, "code": 0, "mode_ambiguous": False}
    REJECT_FIELDS = {"rejected_by", "rx_call", "tx_call", "band", "code", "mode", "mode_ambiguous", "cycle"}

    def final_rows(self, doc, c, prior=False):
        base = doc.get("base") or {}
        return [{**base, **r} for r in expand(c["rows_after"] if "rows_after" in c and not prior else c["rows"])]

    def sql(self, tag, db, doc, c):
        out = self.build(tag, db, doc, c)
        # an incremental case: the run before (bronze as `rows`, at `build`), so `rebuilt: false`
        # compares the row the build makes with the one the run before made
        if "rows_after" in c or "then_build" in c:
            out += self.build(tag, f"{db}_p", doc, c, prior=True)
        out.append(f"SELECT {lit(tag)} AS case_tag, 'done' AS marker FORMAT JSONEachRow;")
        return out

    def build(self, tag, db, doc, c, prior=False):
        pre = "prior_" if prior else ""
        rows = self.final_rows(doc, c, prior)
        days = sorted(str(r["timestamp"])[:10] for r in rows)
        build = (c.get("build") if prior else c.get("then_build") or c.get("build")) or "2030-01-01 00:00:00"
        out = silver_functions() + [f"CREATE DATABASE {db};"] + source_ddl("bronze", db)
        out += inserts(db, "bronze", rows)
        out += params(db=db) + build_file("wspr.balloon_list", "ddl.sql")
        out += [insert(db, "balloon_list", {"list_version": b.get("list_version", 1),
                                            "bronze_through": b.get("bronze_through", days[-1]),
                                            "callsign": b["callsign"], "flag_reason": b["flag_reason"],
                                            "flag_date": b["flag_date"], "daily_squares": 0, "total_spots": 0})
                for b in c.get("balloons") or []]
        out += params(db=db, src=db, list_db=db, list_version=c.get("list_version", 1),
                      day_from=days[0], day_to=days[-1], build_time=build)
        out += build_file(self.table, "ddl.sql") + build_file(self.table, "build.sql")
        out += build_file("wspr.wsprdaemon_silver", "ddl.sql") + build_file("wspr.wsprdaemon_link", "ddl.sql")
        wd = [{**self.WD_BASE, **r} for r in c.get("wsprdaemon") or []]
        out += inserts(db, "wsprdaemon_silver", [{**r, "tx_sign": r["tx_sign"] or r["tx_call"]} for r in wd])
        wd_days = [str(r["time"])[:10] for r in wd]
        lo, hi = min(days + wd_days), max(days + wd_days)
        out += params(db=db, silver_db=db, wd_db=db, day_from=lo, day_to=hi) + build_file("wspr.wsprdaemon_link", "build.sql")
        out += [f"CREATE DATABASE {db}_s;"] + params(db=f"{db}_s", silver_db=db, wd_db=db, link_db=db, day_from=lo, day_to=hi)
        out += build_file(self.table, "ddl.sql") + build_file(self.table, "singleton.sql")
        out += path_build(db)
        out.append(path_select(tag, db, f"{db}_s.silver", pre + "silver"))
        for kind, t in (("reject", f"{db}.silver_rejects"), ("uncertain", f"{db}.silver_reupload_uncertain")):
            out.append(f"SELECT {lit(tag)} AS case_tag, {lit(pre + kind)} AS kind, * FROM {t} FORMAT JSONEachRow;")
        return out

    def check(self, doc, c, got):
        rows = self.final_rows(doc, c)
        silver = {g["spot_id"]: g for g in got if g["kind"] == "silver"}
        rejects = {g["spot_id"]: g for g in got if g["kind"] == "reject"}
        prior = {g["spot_id"]: g for g in got if g["kind"] == "prior_silver"}
        bad = []
        # The reconciliation: each bronze row in silver or one rule's rejects, once.
        want = Counter(r["id"] for r in rows)
        have = Counter(g["spot_id"] for g in got if g["kind"] in ("silver", "reject"))
        for k in sorted((have - want).elements()):
            bad.append(f"spot {k} built but not expected, or twice")
        for k in sorted((want - have).elements()):
            bad.append(f"spot {k} is in neither silver nor the rejects")
        for e in c["expect"]:
            rejected = e.get("rejected_by") is not None
            s, j = silver.get(e["id"]), rejects.get(e["id"])
            src = j if rejected else s
            for k, w in e.items():
                if k == "id":
                    continue
                if k == "rebuilt":
                    # not rebuilt: the row is the run before's, by key and value
                    p = prior.get(e["id"])
                    h = (p is None or s is None or {x: v for x, v in s.items() if x != "kind"}
                         != {x: v for x, v in p.items() if x != "kind"})
                elif k == "in_silver":
                    h = s is not None
                elif k == "rejected_by":
                    h = j["rule"] if j else None
                elif src is None:
                    h = "<no reject record>" if rejected else "<not in silver>"
                elif k == "counted_as":
                    h = "uncertain" if any(g["kind"] == "uncertain" and g["spot_id"] == e["id"] for g in got) else None
                elif k == "distance_km_not":
                    if src.get("distance_km") == w:
                        bad.append(f"id {e['id']}: distance_km = {w!r}, expected anything else")
                    continue
                elif rejected and k not in self.REJECT_FIELDS:
                    h = f"<{k} is not a reject field>"
                else:
                    h = src.get(k, f"<no column {k}>")
                if not close(h, w):
                    bad.append(f"id {e['id']}: {k} = {h!r}, expected {w!r}")
        return bad


# --- wspr.path_geometry -----------------------------------------------------------------------------
class PathGeometry:
    """wspr.path_geometry from the case's squares: `rows` are (tx_grid, rx_grid) pairs in wspr.silver, or
    in wspr.wsprdaemon_silver with `source: wd`; `held` are pairs the table already has, with the
    distance_km it holds for them. Each expectation names a row, so its pair, and the columns the pair's
    row must have, and `rows`, how many rows the pair has."""
    table = "wspr.path_geometry"

    def sql(self, tag, db, doc, c):
        out = silver_functions() + [f"CREATE DATABASE {db};"] + params(db=db)
        out += build_file("wspr.silver", "ddl.sql") + build_file("wspr.wsprdaemon_silver", "ddl.sql")
        out += build_file(self.table, "ddl.sql")
        for r in c.get("held") or []:
            out.append(insert(db, "path_geometry", {"tx_grid": r["tx_grid"], "rx_grid": r["rx_grid"],
                                                    "distance_km": r.get("distance_km", 0)}))
        for r in c["rows"]:
            t = "wsprdaemon_silver" if r.get("source") == "wd" else "silver"
            out.append(insert(db, t, {"tx_grid": r["tx_grid"], "rx_grid": r["rx_grid"]}))
        out += params(db=db, silver_db=db, wd_db=db) + build_file(self.table, "build.sql")
        out.append(f"SELECT {lit(tag)} AS case_tag, * FROM {db}.path_geometry FORMAT JSONEachRow;")
        out.append(f"SELECT {lit(tag)} AS case_tag, 'done' AS marker FORMAT JSONEachRow;")
        return out

    def check(self, doc, c, got):
        bad = []
        pairs = {r["id"]: (r["tx_grid"], r["rx_grid"]) for r in c["rows"]}
        # The complete key set: each pair of the case's rows or the table's held rows once, no other
        want = set(pairs.values()) | {(r["tx_grid"], r["rx_grid"]) for r in c.get("held") or []}
        have = Counter((strip(g["tx_grid"]), strip(g["rx_grid"])) for g in got)
        bad += [f"pair {k}: {n} rows" for k, n in sorted(have.items()) if n > 1 or k not in want]
        bad += [f"pair {k}: no row" for k in sorted(want - set(have))]
        for e in c["expect"]:
            key = pairs[e["id"]]
            rs = [g for g in got if (strip(g["tx_grid"]), strip(g["rx_grid"])) == key]
            for k, w in e.items():
                if k == "id":
                    continue
                if k == "rows":
                    h = len(rs)
                elif not rs:
                    h = "<no row for the pair>"
                elif k == "distance_km_not":
                    if rs[0].get("distance_km") == w:
                        bad.append(f"{key}: distance_km = {w!r}, expected anything else")
                    continue
                else:
                    h = rs[0].get(k, f"<no column {k}>")
                if not close(h, w):
                    bad.append(f"{key}: {k} = {h!r}, expected {w!r}")
        return bad


# --- wspr.wsprdaemon_link ---------------------------------------------------------------------------
class WsprDaemonLink:
    """The join of wspr.silver's reporting view with wspr.wsprdaemon_silver, from rows of both."""
    table = "wspr.wsprdaemon_link"
    WD_KEY = ("time", "rx_sign", "rx_id", "tx_sign", "wd_band")

    def sides(self, doc, c):
        w, d = [], []
        for r in c["rows"]:
            side = r.get("side") or ("wd" if str(r["id"]).startswith("d") else "wspr")
            base = doc["base_wspr"] if side == "wspr" else doc["base_wd"]
            row = {k: v for k, v in {**base, **r}.items() if k != "side"}
            (w if side == "wspr" else d).append(row)
        return w, d

    def build(self, db, w, d, days):
        out = [f"CREATE DATABASE {db};"] + params(db=db)
        out += build_file("wspr.silver", "ddl.sql") + build_file("wspr.wsprdaemon_silver", "ddl.sql")
        out += build_file(self.table, "ddl.sql")
        out += [insert(db, "silver", {"spot_id": r["id"], **{k: v for k, v in r.items() if k != "id"}}) for r in w]
        out += [insert(db, "wsprdaemon_silver", {k: v for k, v in r.items() if k != "id"}) for r in d]
        out += params(db=db, silver_db=db, wd_db=db, day_from=days[0], day_to=days[-1])
        return out + build_file(self.table, "build.sql")

    def sql(self, tag, db, doc, c):
        w, d = self.sides(doc, c)
        days = sorted(str(r.get("timestamp") or r.get("time"))[:10] for r in w + d)
        out = self.build(db, w, d, days)
        runs = [("link", db)]
        if c.get("shuffled"):
            out += self.build(f"{db}_r", w[::-1], d[::-1], days)
            runs.append(("link_r", f"{db}_r"))
        for kind, x in runs:
            out.append(f"SELECT {lit(tag)} AS case_tag, {lit(kind)} AS kind, * FROM {x}.wsprdaemon_link FORMAT JSONEachRow;")
        out.append(f"SELECT {lit(tag)} AS case_tag, 'view' AS kind, spot_id FROM {db}.silver WHERE in_reporting_view FORMAT JSONEachRow;")
        out.append(f"SELECT {lit(tag)} AS case_tag, 'done' AS marker FORMAT JSONEachRow;")
        return out

    def key(self, r):
        return tuple(str(r[k]) for k in self.WD_KEY)

    def check(self, doc, c, got):
        w, d = self.sides(doc, c)
        links = {self.key(g): {k: v for k, v in g.items() if k != "kind"} for g in got if g["kind"] == "link"}
        view = {g["spot_id"] for g in got if g["kind"] == "view"}
        bad = []
        # RULE-1's identities: one link row per WsprDaemon row; no spot_id selected twice; a selected
        # spot_id is a reporting-view row; and, shuffled, the same links by key and value.
        want = Counter(self.key(r) for r in d)
        have = Counter(self.key(g) for g in got if g["kind"] == "link")
        if want != have:
            bad.append(f"link rows {sorted(have.elements())} for WsprDaemon rows {sorted(want.elements())}")
        sel = Counter(g["spot_id"] for g in links.values() if g["link"] == "selected")
        bad += [f"spot_id {k} selected {n} times" for k, n in sel.items() if n > 1]
        bad += [f"spot_id {k} selected but not in the reporting view" for k in sel if k not in view]
        if c.get("shuffled"):
            again = {self.key(g): {k: v for k, v in g.items() if k != "kind"} for g in got if g["kind"] == "link_r"}
            if Counter(self.key(g) for g in got if g["kind"] == "link_r") != want:
                bad.append("the shuffled build's link rows are not one per WsprDaemon row")
            if again != links:
                bad.append("the shuffled build's links differ")
        by_label = {r["id"]: r for r in d}
        for e in c["expect"]:
            if e["id"] in by_label:
                g = links.get(self.key(by_label[e["id"]]))
                for k, v in e.items():
                    if k == "id":
                        continue
                    h = g.get(k, f"<no column {k}>") if g else "<no link row>"
                    if not close(h, v):
                        bad.append(f"id {e['id']}: {k} = {h!r}, expected {v!r}")
            else:
                h = e["id"] not in sel
                if not close(h, e["wspr_only"]):
                    bad.append(f"id {e['id']}: wspr_only = {h!r}, expected {e['wspr_only']!r}")
        return bad


# --- station.site and station.device ---------------------------------------------------------------
class StationSite:
    """The registry build from evidence rows and a previous version (registry_version 1). Each case is
    also rebuilt as version 3 from version 2 (the replay) and from reversed evidence on version 1 (the
    shuffle), and both must give the same rows but for registry_version and built_at (RULE-4)."""
    table = "station.site"
    sql_dir = "station.site"   # station.device is built by the same files
    FLAGS = ("in_silver", "placeholder_receiver", "receiver_multi_field", "rx_grid_from_tx", "tx_hashed", "linked_to_hashed")
    SITE_KEYS = ("site_id", "callsign", "square", "locator", "locators", "status", "first_seen", "last_seen",
                 "n_days", "n_rows", "sources")

    def evidence(self, doc, c):
        """(case id, evidence row) for every end, a `days: N` row as N rows on consecutive days."""
        out = []
        for r in c["rows"]:
            r = {**doc["base"], **r}
            if r.get("side") == "previous":
                continue
            t = datetime.strptime(str(r["time"]), "%Y-%m-%d %H:%M:%S")
            for k in range(r.get("days", 1)):
                out.append((r["id"], {
                    "source": r["source"], "role": r["end"], "ref": len(out) + 1,
                    "time": (t + timedelta(days=k)).strftime("%Y-%m-%d %H:%M:%S"),
                    "callsign": r["callsign"], "locator": r["locator"], "rx_id": r.get("rx_id") or "",
                    **{f: bool(r.get(f, False)) for f in self.FLAGS}}))
        return out

    def previous(self, doc, c):
        """The previous version's sites and devices. Ids are never freed, so a real version holds every
        id up to the greatest issued: those the case does not name are filled with withdrawn keys."""
        prev = [{**doc["base"], **r} for r in c["rows"] if r.get("side") == "previous"]
        sites, devices = {}, {}
        # Every named site and device first, then the gaps, so a fill never takes a named id.
        for r in prev:
            if "device_id" in r:
                devices[r["device_id"]] = {"device_id": r["device_id"], "site_id": r["site_id"], "rx_sign": r["rx_sign"],
                                           "rx_id": r["rx_id"], "status": "active"}
                sites.setdefault(r["site_id"], {"site_id": r["site_id"], "callsign": r["rx_sign"].upper(),
                                                "square": str(r["locator"])[:4].upper(), "status": "provisional"})
            else:
                sites[r["site_id"]] = {"site_id": r["site_id"], "callsign": r["callsign"], "square": r["square"],
                                       "status": r.get("status", "provisional")}
        for r in prev:
            for i in range(1, r.get("max_id", r["site_id"]) + 1):
                sites.setdefault(i, {"site_id": i, "callsign": f"~FILL{i}", "square": "AA00", "status": "withdrawn"})
            if "device_id" in r:
                for i in range(1, r.get("max_device_id", r["device_id"]) + 1):
                    devices.setdefault(i, {"device_id": i, "site_id": r["site_id"], "rx_sign": f"~FILL{i}", "rx_id": "", "status": "withdrawn"})
        return list(sites.values()), list(devices.values())

    def build(self, db, ev, sites, devices, version, order=None):
        out = [f"CREATE DATABASE {db};"] + params(db=db) + build_file(self.sql_dir, "ddl.sql")
        if order:
            out += [f"CREATE TABLE {db}.site_evidence_in EMPTY AS SELECT * FROM {db}.site_evidence;",
                    f"DROP TABLE {db}.site_evidence;",
                    f"CREATE TABLE {db}.site_evidence ENGINE = MergeTree ORDER BY {order} EMPTY AS SELECT * FROM {db}.site_evidence_in;",
                    f"DROP TABLE {db}.site_evidence_in;"]
        out += [insert(db, "site", {"registry_version": 1, "built_at": "2025-01-01 00:00:00", "locator": x["square"],
                                    **x}) for x in sites]
        out += [insert(db, "device", {"registry_version": 1, **x}) for x in devices]
        out += inserts(db, "site_evidence", ev)
        out += params(db=db, version=version, built_at="2025-07-01 00:00:00") + build_file(self.sql_dir, "build.sql")
        return out

    def sql(self, tag, db, doc, c):
        ev = [e for _, e in self.evidence(doc, c)]
        sites, devices = self.previous(doc, c)
        v = 2 if sites or devices else 1       # the previous version is 1; an empty registry builds 1
        out = self.build(db, ev, sites, devices, v)
        out += params(db=db, version=v + 1, built_at="2025-07-02 00:00:00") + build_file(self.sql_dir, "build.sql")
        # The shuffle reads its evidence in reverse: a table in insertion order, not sorted by ref.
        out += self.build(f"{db}_r", ev[::-1], sites, devices, v, order="tuple()")
        for kind, x, w in (("site", db, v), ("replay", db, v + 1), ("shuffle", f"{db}_r", v)):
            out.append(f"SELECT {lit(tag)} AS case_tag, {lit(kind)} AS kind, * FROM {x}.site WHERE registry_version = {w} FORMAT JSONEachRow;")
            out.append(f"SELECT {lit(tag)} AS case_tag, {lit(kind + '_device')} AS kind, * FROM {x}.device WHERE registry_version = {w} FORMAT JSONEachRow;")
            out.append(f"SELECT {lit(tag)} AS case_tag, {lit(kind + '_end')} AS kind, * FROM {x}.site_end_code WHERE registry_version = {w} FORMAT JSONEachRow;")
        out.append(f"SELECT {lit(tag)} AS case_tag, 'done' AS marker FORMAT JSONEachRow;")
        return out

    @staticmethod
    def strip_version(rows):
        return sorted(json.dumps({k: v for k, v in r.items() if k not in ("kind", "registry_version", "built_at")}, sort_keys=True)
                      for r in rows)

    def check(self, doc, c, got):
        bad = []
        of = lambda kind: [g for g in got if g["kind"] == kind]
        for kind in ("", "_device", "_end"):
            base = self.strip_version(of("site" + kind))
            for other in ("replay", "shuffle"):
                if self.strip_version(of(other + kind)) != base:
                    bad.append(f"the {other} build's {('site' + kind).replace('_', ' ')} rows differ")
        sites = {g["site_id"]: g for g in of("site")}
        by_key = {(g["callsign"], g["square"]): g for g in of("site")}
        ends = {g["ref"]: g for g in of("site_end")}
        # The reconciliation: every evidence row has one end code; every previous site_id is kept.
        ev = self.evidence(doc, c)
        if Counter(g["ref"] for g in of("site_end")) != Counter(e["ref"] for _, e in ev):
            bad.append("end codes are not one per evidence row")
        prev_sites, prev_devices = self.previous(doc, c)
        bad += [f"site_id {x['site_id']} of the previous version is gone" for x in prev_sites if x["site_id"] not in sites]
        devices = {g["device_id"]: g for g in of("site_device")}
        bad += [f"device_id {x['device_id']} of the previous version is gone" for x in prev_devices if x["device_id"] not in devices]
        first_ref = {}
        for cid, e in ev:
            first_ref.setdefault(cid, e["ref"])
        prev = {r["id"]: r for r in c["rows"] if r.get("side") == "previous"}
        for e in c["expect"]:
            if e["id"] in prev:
                p = prev[e["id"]]
                # a previous device keeps its id; a previous site its key
                row = devices.get(p["device_id"]) if "device_id" in p else by_key.get((p["callsign"], p["square"]))
                end = None
            else:
                end = ends.get(first_ref.get(e["id"]))
                if self.table == "station.device":
                    row = devices.get(end["device_id"]) if end and end["device_id"] is not None else None
                else:
                    row = sites.get(end["site_id"]) if end and end["site_id"] is not None else None
            for k, w in e.items():
                if k == "id":
                    continue
                if k == "rejected_by":
                    h = "RULE-1" if end and end["excluded"] else None
                elif k == "device_id":
                    h = end["device_id"] if end else "<no end>"
                elif k == "site_id" and end is not None:
                    h = end["site_id"]
                elif row is None:
                    h = "<no site>"
                else:
                    h = row.get(k, f"<no column {k}>")
                if not close(h, w):
                    bad.append(f"id {e['id']}: {k} = {h!r}, expected {w!r}")
        return bad


class StationDevice(StationSite):
    table = "station.device"

    def evidence(self, doc, c):
        doc = {**doc, "base": {"placeholder_receiver": False, **doc["base"]}}
        return StationSite.evidence(self, doc, c)


# --- data_mgmt.gap_register -----------------------------------------------------------------------
class GapRegister:
    """The gap register's three WSPR feeds (RULE-1 to -3, -9). A case on another feed (rbn, pskr, dscovr:
    RULE-4 to -7, and RULE-8's recorded windows) is not built yet and is listed as not checked."""
    table = "data_mgmt.gap_register"
    FEEDS = {"wspr", "wsprdaemon_spots", "wsprdaemon_noise"}
    TABLES = {"wspr.bronze", "wspr.wsprdaemon_noise", "wspr.wsprdaemon_raw"}
    WD = {"wspr.wsprdaemon_raw": ("wsprdaemon_spots", "spots"), "wspr.wsprdaemon_noise": ("wsprdaemon_noise", "noise")}

    def rows(self, doc, c):
        """The base row is a wspr.bronze row: it fills a row of no other table, and never a probe."""
        base = doc["base"]
        return [r if r.get("probe") is not None or r.get("table", base["table"]) != base["table"] else {**base, **r}
                for r in c["rows"]]

    def built(self, doc, c):
        rows = self.rows(doc, c)
        if any(k in c for k in ("recorded", "file_tree", "ncei_listing")):
            return False
        if any(r.get("probe") is None and r.get("table") not in self.TABLES for r in rows):
            return False
        if any(r.get("probe") is not None and r.get("feed") not in self.FEEDS for r in rows):
            return False
        return all(e.get("feed") in ("wsprdaemon_spots", "wsprdaemon_noise") for e in c.get("ingest_log", []))

    def cutoff(self, c):
        return str(c.get("cutoff", "2026-12-21 00:00:00"))

    def setup(self, db, doc, c):
        rows = [r for r in self.rows(doc, c) if r.get("probe") is None]
        cut = self.cutoff(c)
        out = [f"CREATE DATABASE {db};"] + source_ddl("bronze", db) + source_ddl("ingest_log", db) + source_ddl("wsprdaemon_raw", db) \
            + source_ddl("wsprdaemon_noise", db) + source_ddl("wsprdaemon_ingest_log", db) \
            + params(db=db) + build_file(self.table, "ddl.sql")
        bronze = [{k: v for k, v in r.items() if k != "table"} for r in rows if r["table"] == "wspr.bronze"]
        out += inserts(db, "bronze", bronze)
        # WsprDaemon: one file a day; by default each day with rows has a loaded, reconciling record and is kept.
        files = {}
        for r in rows:
            if r["table"] in self.WD:
                feed, folder = self.WD[r["table"]]
                day = str(r["time"])[:10]
                files.setdefault((feed, folder, day), []).append(r)
        logs = {(e["feed"], str(e["day"])): e for e in c.get("ingest_log", [])}
        kept = {}
        for feed, ks in (c.get("kept_files") or {}).items():
            for k in ks:
                k = k if isinstance(k, dict) else {"day": k}
                kept[(feed, str(k["day"]))] = k
        folder_of = dict(self.WD.values())
        for (feed, day) in list(logs) + list(kept):
            files.setdefault((feed, folder_of[feed], day), [])
        for (feed, folder, day), rs in sorted(files.items()):
            path = f"{folder}/{day}.parquet"
            bt = "wsprdaemon_raw" if folder == "spots" else "wsprdaemon_noise"
            out += inserts(db, bt, [{**{k: v for k, v in r.items() if k not in ("table", "id")}, "file_path": path,
                                     "fetched_day": day, "ingested_at": f"{day} 23:59:00"} for r in rs])
            e = logs.get((feed, day), {})
            n = e.get("rows", len(rs))
            log = {"file_size": e.get("file_size", 1000 + n), "rows_read": e.get("rows_read", n),
                   "row_count": e.get("row_count", n if e.get("reconciles", True) else n + 1)}
            if e.get("logged", True) is not False:
                out.append(f"INSERT INTO {db}.wsprdaemon_ingest_log (file_path, file_size, rows_read, row_count, rejects, "
                           f"loaded_at, elapsed_ms, hostname) VALUES ({lit(path)}, {lit(log['file_size'])}, "
                           f"{lit(log['rows_read'])}, {lit(log['row_count'])}, map(), '{day} 23:59:30', 0, 'case');")
            # the kept file: as the case gives it, else the file the record describes (a day never logged, as read)
            k = kept.get((feed, day), {})
            out.append(insert(db, "wd_kept_files", {"feed": feed, "day": day, "file_path": path,
                                                    "file_size": k.get("file_size", log["file_size"]),
                                                    "footer_rows": k.get("footer_rows", log["rows_read"])}))
        # WSPR: the kept files the case gives (a file fetched and kept, whether or not it was loaded)
        for x in c.get("wspr_kept_files", []):
            out.append(insert(db, "wspr_kept_files", {"path": x["path"], "day_from": str(x["day_from"]),
                                                      "day_to": str(x.get("day_to", x["day_from"])), "file_size": 1000,
                                                      "modified": f"{x['day_from']} 23:59:00"}))
        # WSPR: the days bronze's spec records as short
        for x in c.get("recorded_days", []):
            out.append(insert(db, "wspr_recorded_days", {"day": str(x["day"]), "defect": x["defect"]}))
        return out

    def sql(self, tag, db, doc, c):
        if not self.built(doc, c):
            return [f"SELECT {lit(tag)} AS case_tag, 'done' AS marker FORMAT JSONEachRow;"]
        cut = self.cutoff(c)
        p = dict(db=db, src=db, cutoff=cut, day_from="2008-03-11", day_to=cut[:10])
        out = self.setup(db, doc, c) + params(**p) + build_file(self.table, "day_status.sql")
        builds = 2 if any(e.get("same_in_both_builds") for e in c["expect"]) else 1
        for b in range(1, builds + 1):
            out += params(**p, build_id=b) + build_file(self.table, "build.sql")
        out.append(f"SELECT {lit(tag)} AS case_tag, * FROM {db}.gap_register FORMAT JSONEachRow;")
        out.append(f"SELECT {lit(tag)} AS case_tag, 'done' AS marker FORMAT JSONEachRow;")
        return out

    def check(self, doc, c, got):
        if not self.built(doc, c):
            skip("gap register RULE-4 to -8: rbn, pskr and dscovr, outside the certified feeds", len(c["expect"]))
            return []
        bad = []
        by = {}
        for g in got:
            by.setdefault((g["build_id"], g["feed"], g["substream"]), []).append(g)
        # RULE-1: each feed's intervals tile its lifetime: contiguous, never overlapping.
        for k, xs in sorted(by.items()):
            xs.sort(key=lambda g: g["start"])
            for a, b in zip(xs, xs[1:]):
                if a["end"] != b["start"]:
                    bad.append(f"{k}: {a['start']}..{a['end']} then {b['start']}..{b['end']}: not contiguous")
            for g in xs:
                if g["end"] <= g["start"]:
                    bad.append(f"{k}: an empty interval at {g['start']}")
        if any(e.get("same_in_both_builds") for e in c["expect"]):
            one = sorted(json.dumps({k: v for k, v in g.items() if k != "build_id"}, sort_keys=True) for g in got if g["build_id"] == 1)
            two = sorted(json.dumps({k: v for k, v in g.items() if k != "build_id"}, sort_keys=True) for g in got if g["build_id"] == 2)
            if one != two:
                bad.append("two builds with one cutoff differ")
        probes = {r["id"]: r for r in self.rows(doc, c) if r.get("probe") is not None}
        for e in c["expect"]:
            pr = probes[e["id"]]
            t = str(datetime.fromisoformat(str(pr["probe"])))
            hold = [g for g in by.get((1, pr["feed"], pr.get("substream", "")), []) if g["start"] <= t < g["end"]]
            if e.get("interval", "") is None:
                if hold:
                    bad.append(f"id {e['id']}: an interval holds {t}, expected none")
                continue
            if len(hold) != 1:
                bad.append(f"id {e['id']}: {len(hold)} intervals hold {t}")
                continue
            g = hold[0]
            for k, w in e.items():
                if k in ("id", "same_in_both_builds"):
                    continue
                h = g.get(k, f"<no column {k}>")
                if str(h) != str(w):
                    bad.append(f"id {e['id']}: {k} = {h!r}, expected {w!r}")
        return bad


# --- solar.silver ---------------------------------------------------------------------------------
class SolarSilver:
    """solar.silver from rows of its nine inputs: a row's `table` names its input (kp_versions when absent)
    and takes from `base` only the columns that input has. An expectation names a row and a series and
    finds the silver row that is that row's: a versioned row by its key and copy_order, a minute by its
    time and series, from the input's kind of source (a GOES satellite, rtsw-, ncei-dscovr). `in_silver:
    false` says none of the row's values is in silver at its time and source. An expectation `as_of` a
    time is the as-of reader's (E2): its value and burst are counted as not checked; its other columns are
    the stored row's and are checked."""
    table = "solar.silver"
    INPUTS = ["kp_versions", "kp_noaa_versions", "hp30_versions", "sfi_versions", "ssn_versions",
              "goes_xrs_1m_bronze", "dscovr", "dscovr_m1m_bronze", "dscovr_f1m_bronze"]
    VERSIONED = {"kp_versions", "kp_noaa_versions", "hp30_versions", "sfi_versions", "ssn_versions"}
    # an input's columns that become silver series, for in_silver: false
    SERIES = {"goes_xrs_1m_bronze": {"xrsb_flux": "xrs_long", "xrsa_flux": "xrs_short"},
              "dscovr": {k: k for k in ("bt", "bx_gsm", "by_gsm", "bz_gsm", "speed", "density", "temperature")},
              "dscovr_m1m_bronze": {k: k for k in ("bt", "bx_gsm", "by_gsm", "bz_gsm")},
              "dscovr_f1m_bronze": {"proton_speed": "speed", "proton_density": "density",
                                    "proton_temperature": "temperature"}}
    AS_OF = ("value", "burst")
    # the series each versioned input becomes (the minute inputs': SERIES)
    # (series names single-quoted: scripts/silver-checks/old_solar_columns.sh reads a bare one as an old column)
    VERSION_SERIES = {'kp_versions': {'kp', 'ap'}, 'kp_noaa_versions': {'kp_noaa'}, 'hp30_versions': {'hp30', 'ap30'},
                      'sfi_versions': {'sfi_observed', 'sfi_adjusted'}, 'ssn_versions': {'ssn'}}

    def __init__(self):
        self._cols = {}

    def columns(self, t):
        if t not in self._cols:
            ddl = source_ddl(t, "x", "solar")[0]
            body = ddl[ddl.index("(") + 1:]
            self._cols[t] = set(re.findall(r"^\s*([a-z_][a-z0-9_]*)\s+[A-Z]", body, re.M))
        return self._cols[t]

    def rows(self, doc, c):
        base = doc.get("base") or {}
        out = {}
        for r in c["rows"]:
            t = r.get("table", base.get("table", "kp_versions"))
            row = {k: v for k, v in {**base, **r}.items() if k in self.columns(t)}
            out[r.get("id", base.get("id"))] = (t, row)
        return out

    def sql(self, tag, db, doc, c):
        out = [f"CREATE DATABASE {db};"]
        for t in self.INPUTS:
            out += source_ddl(t, db, "solar")
        for t, row in self.rows(doc, c).values():
            out.append(insert(db, t, row))
        out += params(db=db, src=db) + build_file(self.table, "ddl.sql") + build_file(self.table, "build.sql")
        out.append(f"SELECT {lit(tag)} AS case_tag, * FROM {db}.silver FORMAT JSONEachRow;")
        out.append(f"SELECT {lit(tag)} AS case_tag, 'done' AS marker FORMAT JSONEachRow;")
        return out

    @staticmethod
    def when(v):
        return datetime.fromisoformat(str(v)) if v is not None else None

    @staticmethod
    def same(a, b):
        if isinstance(a, bool) or isinstance(b, bool) or not isinstance(a, (int, float)) or not isinstance(b, (int, float)):
            return a == b
        return abs(a - b) <= 1e-6 * max(abs(a), abs(b))

    def kind(self, t, source):
        if t == "goes_xrs_1m_bronze":
            return source.startswith("g")
        if t == "dscovr":
            return source.startswith("rtsw-")
        return source == "ncei-dscovr"

    def mine(self, t, row, got, series=None):
        """The silver rows that are this input row's (of one series, if given)."""
        out = []
        for g in got:
            if series is not None and g["series"] != series:
                continue
            if t in self.VERSIONED:
                at = row.get("observed_at", row.get("observed_on"))
                if (self.when(g["observed_at"]) != self.when(at) or self.when(g["copy_order"]) != self.when(row.get("copy_order"))
                        or (t == "sfi_versions" and (g["julian"], g["carrington"]) != (row["julian"], row["carrington"]))):
                    continue
            elif self.when(g["observed_at"]) != self.when(row.get("time", row.get("observed_at"))) or not self.kind(t, g["source"]):
                continue
            out.append(g)
        return out

    def check(self, doc, c, got):
        bad, rows = [], self.rows(doc, c)
        claimed = set()
        for e in c["expect"]:
            t, row = rows[e["id"]]
            if e.get("in_silver") is False:
                vals = {self.SERIES[t][k]: v for k, v in row.items() if k in self.SERIES.get(t, {}) and v is not None}
                src = row.get("satellite")
                hits = [g for g in self.mine(t, row, got) if g["series"] in vals and self.same(g["value"], vals[g["series"]])
                        and (src is None or g["source"] == src)] if t not in self.VERSIONED else self.mine(t, row, got)
                if hits:
                    bad.append(f"id {e['id']}: in silver as {hits[0]['series']} {hits[0]['source']} {hits[0]['value']!r}")
                continue
            # one row of the named series; without a series, every series the row gives (an SFI reading's two)
            hits = self.mine(t, row, got, e.get("series"))
            if not hits or ("series" in e and len(hits) != 1):
                bad.append(f"id {e['id']} {e.get('series')}: {len(hits)} silver rows, expected {1 if 'series' in e else 'some'}")
                continue
            for k, w in e.items():
                if k in ("id", "series", "as_of"):
                    continue
                if "as_of" in e and k in self.AS_OF:
                    skip("as_of (E2's as-of reader)")
                    continue
                for g in hits:
                    h, want = g.get(k, f"<no column {k}>"), w
                    if k in ("first_seen", "copy_order", "observed_at"):
                        h, want = self.when(h), self.when(w)
                    if not self.same(h, want):
                        bad.append(f"id {e['id']} {g['series']}: {k} = {h!r}, expected {want!r}")
        # The complete key set: every silver row is one of the case's input rows' (a version history keeps
        # rows no expectation names); a row of no input row is a difference
        made = lambda t: self.VERSION_SERIES.get(t) or set(self.SERIES[t].values())

        def source(t, row):   # the source a minute input's rows carry (RULE-3, -4, -5); None: a versioned input's
            if t == "goes_xrs_1m_bronze":
                return row["satellite"]
            if t == "dscovr":
                f = str(row.get("source_file", ""))
                return "rtsw-7day" if f == "dscovr-7day" else "rtsw-" + f.split("rtsw-1m/", 1)[-1]
            return "ncei-dscovr" if t in ("dscovr_m1m_bronze", "dscovr_f1m_bronze") else None
        claimed = {id(g) for t, row in rows.values() for g in self.mine(t, row, got)
                   if g["series"] in made(t) and source(t, row) in (None, g["source"])}
        # Both directions for the minute inputs: each minute an input row gives holds each of its table's
        # series once (GOES: each series once a minute, whichever satellite it chose), unless an
        # expectation says the row is not in silver
        out_ids = {e["id"] for e in c["expect"] if e.get("in_silver") is False}
        need = set()
        for rid, (t, row) in rows.items():
            if t in self.VERSIONED or rid in out_ids:
                continue
            m = self.when(row.get("time", row.get("observed_at")))
            for x in made(t):
                need.add((x, m, None if t == "goes_xrs_1m_bronze" else source(t, row)))
        have = Counter((g["series"], self.when(g["observed_at"]), None if g["series"].startswith("xrs") else g["source"]) for g in got)
        bad += [f"no {x[0]} row at {x[1]} from {x[2] or 'GOES'}" for x in sorted(need, key=str) if have[x] == 0]
        bad += [f"{x[0]} at {x[1]} from {x[2] or 'GOES'}: {have[x]} rows" for x in sorted(need, key=str) if have[x] > 1]
        k = lambda g: (g["series"], g["observed_at"], g["source"], g.get("julian"), g.get("carrington"), g.get("copy_order"))
        bad += [f"key {x}: {n} rows" for x, n in Counter(k(g) for g in got).items() if n > 1]
        bad += [f"a row of no input row: {g['series']} {g['observed_at']} {g['source']} {g['value']!r}"
                for g in got if id(g) not in claimed]
        return bad


# --- wspr.transmission_evidence -------------------------------------------------------------------
class TransmissionEvidence:
    """wspr.transmission_evidence from rows of its inputs: `side: wspr` rows are wspr.silver reporting-view
    rows, `side: wd` rows wspr.wsprdaemon_silver rows, and a wd row's `link` (a wspr row id; `selected`
    where it is the selected row) a wspr.wsprdaemon_link row. Columns the inputs' own builds set and their
    own cases test are filled as they set them: wspr.silver's mode_ambiguous (code 1 before 2023-01-16,
    its RULE-3) and frequency_precision ('MHz' where frequency_hz is null), wspr.wsprdaemon_silver's
    segment (its RULE-3). An expectation names a decode row and finds the evidence row of its transmitter,
    cycle and band (and `mode`, where given) holding the row's receiver name; `n_receivers: null` says
    no row of that transmitter, cycle and band exists at all."""
    table = "wspr.transmission_evidence"

    def decode_key(self, rows, rid):
        """(time, tx_call, cycle, band, segment, mode) of the evidence row a decode row counts under."""
        r = rows[rid]
        if r["side"] == "wspr":
            w = [x for x in rows.values() if x["side"] == "wd" and str(x.get("link")) == str(rid) and x.get("selected")]
            if not w:
                t = str(r["timestamp"])
                return (t, r["tx_call"], self.cycle(t), r["band"], self.segment(r["band"], r.get("frequency_hz")), r["mode"])
            r = w[0]
        t = str(r["time"])
        return (t, r["tx_call"], self.cycle(t), r["band"], self.segment(r["band"], r.get("frequency_hz")), r["mode"])

    @staticmethod
    def segment(band, hz):
        if hz is not None and ((band == 103 and hz >= 3582000) or (band == 104 and hz >= 5327000)):
            return "eu"
        return "main"

    @staticmethod
    def cycle(t):
        d = datetime.fromisoformat(str(t))
        return (d - timedelta(minutes=d.minute % 2, seconds=d.second)).strftime("%Y-%m-%d %H:%M:%S")

    def rows(self, doc, c):
        out = {}
        for r in c["rows"]:
            side = r.get("side", "wspr" if not str(r["id"]).startswith("d") else "wd")
            out[r["id"]] = {**doc["base_wspr" if side == "wspr" else "base_wd"], **r}
        return out

    def sql(self, tag, db, doc, c):
        out = silver_functions() + [f"CREATE DATABASE {db};"] + params(db=db)
        out += build_file("wspr.silver", "ddl.sql") + build_file("wspr.wsprdaemon_silver", "ddl.sql")
        out += build_file("wspr.wsprdaemon_link", "ddl.sql") + build_file(self.table, "ddl.sql")
        days, rows = set(), []
        for rid, r in self.rows(doc, c).items():
            if r["side"] == "wspr":
                t = str(r["timestamp"]); days.add(t[:10])
                rows.append(("silver", {
                    "spot_id": int(rid), "timestamp": t, "cycle": self.cycle(t), "code": r["code"], "mode": r["mode"],
                    "mode_ambiguous": r["code"] == 1 and t < "2023-01-16", "tx_call": r["tx_call"], "rx_call": r["rx_call"],
                    "band": r["band"], "frequency_hz": r.get("frequency_hz"),
                    "frequency_precision": "MHz" if r.get("frequency_hz") is None else "Hz",
                    "in_reporting_view": True, "placeholder_receiver": r["placeholder_receiver"],
                    "receiver_multi_field": r["receiver_multi_field"]}))
            else:
                t = str(r["time"]); days.add(t[:10])
                key = {"time": t, "rx_sign": r["rx_sign"], "rx_id": r["rx_id"], "tx_sign": r["tx_call"], "wd_band": 0}
                rows.append(("wsprdaemon_silver", {
                    **key, "cycle": self.cycle(t), "mode": r["mode"], "mode_ambiguous": r.get("mode_ambiguous", False),
                    "tx_call": r["tx_call"], "band": r["band"], "frequency_hz": r["frequency_hz"],
                    "segment": self.segment(r["band"], r["frequency_hz"])}))
                if "link" in r:
                    rows.append(("wsprdaemon_link", {**key, "link": "selected" if r.get("selected") else "other_linked",
                                                     "spot_id": int(r["link"]), "link_by_rule": True}))
        out += [insert(db, t, r) for t, r in rows]
        out += params(db=db, silver_db=db, wd_db=db, link_db=db, day_from=min(days), day_to=max(days))
        out += build_file(self.table, "build.sql")
        out.append(f"SELECT {lit(tag)} AS case_tag, * FROM {db}.transmission_evidence FORMAT JSONEachRow;")
        # RULE-1: built from the same rows read in opposite orders, the table is equal by key and value.
        # A MergeTree reads back in its key order whatever the insert order, so both builds read Memory
        # tables, which read back as inserted, one thread each: one forward, one reversed.
        out.append("SET max_threads = 1;")
        for d2, order in ((db + "_fw", rows), (db + "_sh", rows[::-1])):
            out += [f"CREATE DATABASE {d2};"] + params(db=d2) + build_file(self.table, "ddl.sql")
            out += [f"CREATE TABLE {d2}.{t} AS {db}.{t} ENGINE = Memory;" for t in ("silver", "wsprdaemon_silver", "wsprdaemon_link")]
            out += [insert(d2, t, r) for t, r in order]
            out += params(db=d2, silver_db=d2, wd_db=d2, link_db=d2, day_from=min(days), day_to=max(days))
            out += build_file(self.table, "build.sql")
        out.append("SET max_threads = 0;")
        t1, t2 = f"{db}_fw.transmission_evidence", f"{db}_sh.transmission_evidence"
        out.append(f"SELECT {lit(tag)} AS case_tag, 'shuffle' AS marker, (SELECT count() FROM ((SELECT * FROM {t1} EXCEPT "
                   f"SELECT * FROM {t2}) UNION ALL (SELECT * FROM {t2} EXCEPT SELECT * FROM {t1}))) AS n FORMAT JSONEachRow;")
        out.append(f"SELECT {lit(tag)} AS case_tag, 'done' AS marker FORMAT JSONEachRow;")
        return out

    def check(self, doc, c, got):
        bad, rows = [], self.rows(doc, c)
        sh = [g for g in got if g.get("marker") == "shuffle"]
        got = [g for g in got if "marker" not in g]
        if not sh:
            bad.append("the shuffled rebuild did not run")
        elif int(sh[0]["n"]) != 0:
            bad.append(f"{sh[0]['n']} rows differ between builds reading the inputs forward and reversed")
        key = lambda g: (str(g["time"]), g["tx_call"], str(g["cycle"]), g["band"], g["segment"], g["mode"])
        claimed = set()
        for e in c["expect"]:
            r = rows[e["id"]]
            t = str(r["timestamp"] if r["side"] == "wspr" else r["time"])
            name = r["rx_call"] if r["side"] == "wspr" else r["rx_sign"]
            loose = [g for g in got if g["tx_call"] == r["tx_call"] and g["cycle"] == self.cycle(t) and g["band"] == r["band"]]
            if e.get("n_receivers", 0) is None:
                if loose:
                    bad.append(f"id {e['id']}: {len(loose)} evidence rows, expected none")
                continue
            # the whole key the rules give the decode (RULE-1): a linked WSPR row's is its selected
            # WsprDaemon row's, any other row's its own, the segment from its frequency; an expectation's
            # mode or segment, where given, must be that key's
            want = self.decode_key(rows, e["id"])
            for k, i in (("segment", 4), ("mode", 5)):
                if k in e and e[k] != want[i]:
                    bad.append(f"id {e['id']}: the case expects {k} {e[k]!r}, and its rows give {want[i]!r}")
            held = [g for g in loose if name in g["receivers"]]
            hits = [g for g in held if key(g) == want]
            # only the row of the whole key is the expectation's: another row holding the name stays
            # unclaimed, so the check below names it
            claimed |= {id(g) for g in hits}
            if len(hits) != 1:
                bad.append(f"id {e['id']}: {len(hits)} evidence rows with key {want} holding {name}, expected 1"
                           + (f" (under {sorted(key(g) for g in held)})" if held else ""))
                continue
            for k, w in e.items():
                if k != "id" and hits[0].get(k) != w:
                    bad.append(f"id {e['id']}: {k} = {hits[0].get(k)!r}, expected {w!r}")
        # The complete key set: every evidence row is one an expectation names, and no key twice
        bad += [f"an evidence row no expectation names: {key(g)} {g['receivers']}" for g in got if id(g) not in claimed]
        bad += [f"key {k}: {n} evidence rows" for k, n in Counter(key(g) for g in got).items() if n > 1]
        return bad


# --- the split boundary (wspr.opportunity RULE-7, wspr.receiver_health RULE-3) ------------------------------
# A case's `split` is [split_from, split_to], the UTC days the query may read; without one, its year. The
# query is run twice: over the case's rows, then over a copy holding only the rows inside the split.
# The two must be equal by key and value, so no row outside the split can change one inside it.
SPLIT_TIME = {"wsprdaemon_noise_silver": "time", "wsprdaemon_silver": "time", "wsprdaemon_silver_rejects": "time",
              "silver": "timestamp", "transmission_evidence": "cycle", "wsprdaemon_link": "time"}


def split_of(c, first_day):
    s = c.get("split") or [first_day[:4] + "-01-01", first_day[:4] + "-12-31"]
    return str(s[0]), str(s[1])


def split_twin(db, out_table, body, tables, split):
    """Statements that copy db's input tables into db_in (rows inside the split only), run body there
    and count the rows the two results do not share."""
    d2 = db + "_in"
    lo, hi = f"toDateTime({lit(split[0])}, 'UTC')", f"toDateTime({lit(split[1])}, 'UTC') + INTERVAL 1 DAY"
    out = [f"CREATE DATABASE {d2};"]
    for t in tables:
        out.append(f"CREATE TABLE {d2}.{t} AS {db}.{t};")
        col = SPLIT_TIME.get(t)
        cut = f" WHERE {col} >= {lo} AND {col} < {hi}" if col else ""
        out.append(f"INSERT INTO {d2}.{t} SELECT * FROM {db}.{t}{cut};")
    out.append(f"CREATE TABLE {d2}.{out_table} ENGINE = Memory AS {body.replace(db + '.', d2 + '.')};")
    return out, (f"SELECT count() FROM ((SELECT * FROM {db}.{out_table} EXCEPT SELECT * FROM {d2}.{out_table}) "
                 f"UNION ALL (SELECT * FROM {d2}.{out_table} EXCEPT SELECT * FROM {db}.{out_table}))")


def split_bad(got):
    m = [g for g in got if g.get("marker") == "split"]
    if not m:
        return ["the split twin did not run"]
    return [] if int(m[0]["n"]) == 0 else [f"{m[0]['n']} rows change when the rows outside the split are removed"]


# --- wspr.opportunity ----------------------------------------------------------------------------------
class Opportunity:
    """wspr.opportunity's query over rows of its inputs, by `kind`: noise, evidence, spot (accepted),
    reject and register. The register build holds both WsprDaemon feeds observed from a day before the
    first case cycle to a day after the last, the spots feed ending at `end_of_spots` where given; a
    register row adds its interval. An expectation names a noise row (its receiver-segment) and a
    tx_call: `trial: false` means no trial row, otherwise exactly one, with the columns given."""
    table = "wspr.opportunity"
    # the comparisons production/wspr.opportunity.sql must make: its preflight, then query against enumeration
    ENUMERATION = ("register over the day", "count and hash of", "trials by state and reason", "trial keys twice")

    @staticmethod
    def cycle(t):
        d = datetime.fromisoformat(str(t))
        return (d - timedelta(minutes=d.minute % 2, seconds=d.second)).strftime("%Y-%m-%d %H:%M:%S")

    def rows(self, doc, c):
        out = {}
        for r in c["rows"]:
            kind = r.get("kind") or {"n": "noise", "e": "evidence", "s": "spot", "r": "reject", "g": "register"}[str(r["id"])[0]]
            if kind in ("wsprnet", "device"):
                out[r["id"]] = {**({k: v for k, v in doc["base_spot"].items() if k in ("time", "tx_call", "band")}
                                   if kind == "wsprnet" else {}), "rx_call": "K1ABC", **r, "kind": kind}
                continue
            base = {"noise": "base_noise", "evidence": "base_evidence", "spot": "base_spot", "reject": "base_spot"}.get(kind)
            out[r["id"]] = {**(doc[base] if base else {}), **r, "kind": kind}
        return out

    def sql(self, tag, db, doc, c):
        rows = self.rows(doc, c)
        out = silver_functions() + [f"CREATE DATABASE {db};"] + params(db=db)
        for f in ("wspr.wsprdaemon_noise_silver", "wspr.wsprdaemon_silver", "wspr.silver", "wspr.transmission_evidence",
                  "data_mgmt.gap_register", "station.site", "wspr.wsprdaemon_link"):
            out += build_file(f, "ddl.sql")
        times = []
        for r in rows.values():
            k = r["kind"]
            if k == "noise":
                t = str(r.get("time", r["cycle"])); times.append(t)
                out.append(insert(db, "wsprdaemon_noise_silver", {"time": t, "cycle": self.cycle(t), "rx_sign": r["rx_sign"],
                    "rx_grid": r.get("rx_grid"),
                    "rx_id": r["rx_id"], "band": r["band"], "segment": r["segment"], "off_grid": datetime.fromisoformat(t).minute % 2 == 1}))
            elif k == "evidence":
                times.append(str(r["cycle"]))
                out.append(insert(db, "transmission_evidence", {"time": str(r["time"]), "cycle": str(r["cycle"]),
                    "tx_call": r["tx_call"], "band": r["band"], "segment": r["segment"], "mode": r["mode"],
                    "ambiguous_receivers": r["ambiguous_receivers"], "receivers": r["receivers"],
                    "receiver_sources": ["wspr"] * len(r["receivers"]), "n_receivers": len(r["receivers"])}))
            elif k in ("spot", "reject"):
                t = str(r["time"]); key = {"time": t, "rx_sign": r["rx_sign"], "rx_id": r["rx_id"], "tx_sign": r["tx_call"],
                                           "wd_band": 0, "cycle": self.cycle(t), "tx_call": r["tx_call"], "band": r["band"],
                                           "segment": r["segment"], "mode": r["mode"], "mode_ambiguous": r.get("mode_ambiguous", False)}
                if k == "spot":
                    out.append(insert(db, "wsprdaemon_silver", {**key, "frequency_hz": r["frequency_hz"], "snr": r["snr"],
                                                                "decoder_generation": r.get("decoder_generation", "unknown"),
                                                                **{f: r[f] for f in ("rx_grid", "tx_grid", "power_dbm", "tx_hashed") if f in r}}))
                else:
                    out.append(insert(db, "wsprdaemon_silver_rejects", {**key, "rule": "RULE-4", "defect": "case"}))
            elif k == "wsprnet":
                t = str(r["time"]); sid = int.from_bytes(str(r["id"]).encode(), "big") % 10**9
                if "link" in r:   # wspr.wsprdaemon_link selects this decode for the named WsprDaemon spot
                    w = rows[r["link"]]
                    out.append(insert(db, "wsprdaemon_link", {"time": str(w["time"]), "rx_sign": w["rx_sign"], "rx_id": w["rx_id"],
                        "tx_sign": w["tx_call"], "wd_band": 0, "link": "selected", "spot_id": sid, "link_by_rule": True}))
                out.append(insert(db, "silver", {"spot_id": sid, "timestamp": t, "cycle": self.cycle(t),
                    "tx_call": r["tx_call"], "rx_call": r["rx_call"], "band": r["band"], "tx_code": r.get("tx_code"),
                    "in_reporting_view": True, **{f: r[f] for f in ("tx_grid", "power_dbm", "mode", "frequency_hz") if f in r}}))
            elif k == "device":
                out.append(insert(db, "device", {"registry_version": 1, "device_id": r["device_id"], "site_id": r["device_id"],
                    "rx_sign": r["rx_sign"], "rx_id": r["rx_id"], "status": "active"}))
                out.append(insert(db, "site", {"registry_version": 1, "site_id": r["device_id"], "callsign": r["rx_sign"],
                    "square": r["square"], "locator": r["square"], "status": "verified"}))
            else:
                out.append(insert(db, "gap_register", {"build_id": 1, "feed": r["feed"], "substream": "", "start": str(r["start"]),
                    "end": str(r["end"]), "state": r["state"], "precision": "minute", "time_basis": "spot time",
                    "reason": "case", "evidence": ""}))
        lo = (datetime.fromisoformat(min(times)) - timedelta(days=1)).strftime("%Y-%m-%d 00:00:00")
        hi = (datetime.fromisoformat(max(times)) + timedelta(days=2)).strftime("%Y-%m-%d 00:00:00")
        for feed in ("wsprdaemon_spots", "wsprdaemon_noise"):
            end = str(c["end_of_spots"]) if feed == "wsprdaemon_spots" and "end_of_spots" in c else hi
            # `enumeration`: the observed lifetime tiles around the case's own intervals of the feed (no
            # overlap), as a register build's intervals do, so the production check's preflight holds
            spans = [(lo, end)]
            if c.get("enumeration"):
                own = sorted((str(r["start"]), str(r["end"])) for r in rows.values() if r["kind"] == "register" and r["feed"] == feed)
                spans, at = [], lo
                for a, b in own:
                    if at < a:
                        spans.append((at, a))
                    at = max(at, b)
                if at < end:
                    spans.append((at, end))
            for a, b in spans:
                out.append(insert(db, "gap_register", {"build_id": 1, "feed": feed, "substream": "", "start": a, "end": b,
                    "state": "observed", "precision": "minute", "time_basis": "spot time", "reason": "case", "evidence": ""}))
        split = split_of(c, min(times)[:10])
        out += params(wd_db=db, ev_db=db, silver_db=db, link_db=db, station_db=db, dm_db=db, build_id=1,
                      day_from=c.get("day_from", min(times)[:10]), day_to=c.get("day_to", max(times)[:10]),
                      split_from=split[0], split_to=split[1])
        q = build_file(self.table, "opportunity.sql")
        assert len(q) == 1
        body, sep, settings = q[0].rstrip(";").rpartition("SETTINGS")
        out.append(f"CREATE TABLE {db}.opportunity ENGINE = Memory AS {body} SETTINGS {settings};")
        out.append(f"SELECT {lit(tag)} AS case_tag, * FROM {db}.opportunity FORMAT JSONEachRow;")
        twin, diff = split_twin(db, "opportunity", body + " SETTINGS " + settings,
                                ["wsprdaemon_noise_silver", "wsprdaemon_silver", "wsprdaemon_silver_rejects", "silver",
                                 "transmission_evidence", "gap_register", "site", "device", "wsprdaemon_link"], split)
        out += params(wd_db=db + "_in", ev_db=db + "_in", silver_db=db + "_in", link_db=db + "_in", station_db=db + "_in",
                      dm_db=db + "_in") + twin
        out.append(f"SELECT {lit(tag)} AS case_tag, 'split' AS marker, ({diff}) AS n FORMAT JSONEachRow;")
        out.append(f"SELECT {lit(tag)} AS case_tag, 'schema' AS marker, groupArray((name, type)) AS columns FROM "
                   f"(SELECT name, type FROM system.columns WHERE database = {lit(db)} AND table = 'opportunity' ORDER BY position) "
                   f"FORMAT JSONEachRow;")
        # `enumeration`: the production suite's independent enumeration (production/wspr.opportunity.sql,
        # which derives the trials from the spec's rules, not from the query) over the case's inputs, on the
        # case's day; each of its lines must agree, as the suite requires on production
        if c.get("enumeration"):
            out += params(wd_db=db, ev_db=db, silver_db=db, link_db=db, station_db=db, dm_db=db, build_id=1,
                          day_from=min(times)[:10], day_to=min(times)[:10], split_from="2008-01-01", split_to="2099-12-31")
            out += params(sample_day=min(times)[:10])
            for q in production_check("wspr.opportunity.sql", db):
                out.append(f"SELECT {lit(tag)} AS case_tag, 'enumeration' AS marker, [COLUMNS('.*')] AS line FROM ({q}) FORMAT JSONEachRow;")
        out.append(f"SELECT {lit(tag)} AS case_tag, 'done' AS marker FORMAT JSONEachRow;")
        return out

    TYPES = [("cycle", "DateTime('UTC')"), ("rx_sign", "String"), ("rx_id", "String"), ("rx_device", "Nullable(UInt32)"),
             ("rx_grid", "Nullable(String)"), ("band", "Int32"), ("segment", "Enum8('main' = 1, 'eu' = 2)"), ("tx_call", "String"), ("tx_code", "Nullable(UInt32)"),
             ("tx_grid", "Nullable(String)"), ("tx_power_dbm", "Nullable(Int8)"), ("mode", "Enum8('WSPR-2' = 1, 'FST4W-120' = 2)"),
             ("state", "Enum8('decoded' = 1, 'not_decoded' = 2, 'unknown' = 3)"), ("unknown_reason", "LowCardinality(String)"),
             ("snr", "Nullable(Int8)"), ("evidence_receivers", "UInt16"), ("crowding", "UInt16"),
             ("rx_generation", "LowCardinality(String)")]

    def check(self, doc, c, got):
        bad, rows = split_bad(got), self.rows(doc, c)
        schema = [g for g in got if g.get("marker") == "schema"]
        enum = [g["line"] for g in got if g.get("marker") == "enumeration"]
        if c.get("enumeration"):
            # every line the suite compares agrees (a line with no expected value only reports), and each
            # comparison is there once with an expected value: a line lost would otherwise pass unseen
            for name in self.ENUMERATION:
                k = [want for _, what, _, want in enum if name in what]
                if len(k) != 1 or k[0] in ("", "none"):
                    bad.append(f"production enumeration: '{name}' compared {len(k)} times, expected once with a value: {k}")
            for _, what, value, want in enum:
                if want != "" and value != want:
                    bad.append(f"production enumeration: {what}: {value}, expected {want}")
        got = [g for g in got if "marker" not in g]
        cols = [tuple(x) for x in schema[0]["columns"]] if schema else []
        if cols != self.TYPES:
            bad.append(f"columns {cols}, expected the spec's {self.TYPES}")
        # The complete key set: every trial the query made is one an expectation names, and each named
        # trial is exactly one row. A trial no expectation names is a difference, never filtered away.
        key = lambda g: (g["rx_sign"], g["rx_id"], g["band"], g["segment"], g["tx_call"], g["cycle"], g["mode"])
        claimed = set()
        for e in c["expect"]:
            n = rows[e["id"]]
            t = datetime.fromisoformat(str(n.get("time", n["cycle"])))
            heard = {(t + timedelta(minutes=k)).strftime("%Y-%m-%d %H:%M:%S") for k in ((0,) if t.minute % 2 == 0 else (-1, 1))}
            if "cycle" in e:
                heard &= {str(e["cycle"])}
            hits = [g for g in got if g["rx_sign"] == n["rx_sign"] and g["rx_id"] == n["rx_id"] and g["band"] == n["band"]
                    and g["segment"] == n["segment"] and g["tx_call"] == e["tx_call"] and g["cycle"] in heard
                    and ("mode" not in e or g["mode"] == e["mode"])]
            claimed |= {key(g) for g in hits}
            # a trial is at a transmission's cycle and mode: one of the case's evidence rows for the tx_call
            want = {(str(x["cycle"]), x["mode"]) for x in rows.values() if x["kind"] == "evidence"
                    and x["tx_call"] == e["tx_call"] and str(x["cycle"]) in heard}
            for g in hits:
                if (g["cycle"], g["mode"]) not in want:
                    bad.append(f"id {e['id']}: a trial at {(g['cycle'], g['mode'])}, no transmission's cycle and mode")
            if e.get("trial", True) is False:
                if hits:
                    bad.append(f"id {e['id']}: {len(hits)} trials, expected none")
                continue
            if len(hits) != 1:
                bad.append(f"id {e['id']}: {len(hits)} trials {[(g['cycle'], g['mode']) for g in hits]}, expected 1")
                continue
            for k, w in e.items():
                if k not in ("id", "tx_call", "trial") and hits[0].get(k) != w:
                    bad.append(f"id {e['id']}: {k} = {hits[0].get(k)!r}, expected {w!r}")
        for g in got:
            if key(g) not in claimed:
                bad.append(f"a trial no expectation names: {key(g)} {g['state']}")
        return bad


# --- wspr.receiver_health ------------------------------------------------------------------------------
class ReceiverHealth:
    """wspr.receiver_health's query over noise and spot rows. An expectation names a row by its
    receiver-segment (base_noise's unless given) and cycle: `row: false` means none, otherwise exactly
    one, with the columns given; floats within 1e-6, since dt is stored as Float32."""
    table = "wspr.receiver_health"
    TYPES = [("cycle", "DateTime('UTC')"), ("rx_sign", "String"), ("rx_id", "String"), ("band", "Int32"),
             ("segment", "Enum8('main' = 1, 'eu' = 2)"), ("square", "String"), ("noise_rows", "UInt8"),
             ("rms_level", "Nullable(Float64)"), ("c2_level", "Nullable(Float64)"), ("ov", "Nullable(UInt32)"),
             ("decodes_24h", "Nullable(UInt32)"), ("dt_recent_n", "Nullable(UInt32)"), ("dt_recent_median", "Nullable(Float64)")]

    @staticmethod
    def cycle(t):
        d = datetime.fromisoformat(str(t))
        return (d - timedelta(minutes=d.minute % 2, seconds=d.second)).strftime("%Y-%m-%d %H:%M:%S")

    def sql(self, tag, db, doc, c):
        out = silver_functions() + [f"CREATE DATABASE {db};"] + params(db=db)
        out += build_file("wspr.wsprdaemon_noise_silver", "ddl.sql") + build_file("wspr.wsprdaemon_silver", "ddl.sql")
        for i, r in enumerate(c["rows"]):
            kind = r.get("kind") or {"n": "noise", "s": "spot"}[str(r["id"])[0]]
            r = {**doc["base_noise" if kind == "noise" else "base_spot"], **r}
            t = str(r["time"])
            if kind == "noise":
                out.append(insert(db, "wsprdaemon_noise_silver", {"time": t, "cycle": self.cycle(t), "rx_sign": r["rx_sign"],
                    "rx_id": r["rx_id"], "rx_grid": r["rx_grid"], "band": r["band"], "segment": r["segment"], "rms_level": r["rms_level"],
                    "c2_level": r["c2_level"], "ov": r["ov"], "off_grid": datetime.fromisoformat(t).minute % 2 == 1}))
            else:
                out.append(insert(db, "wsprdaemon_silver", {"spot_id": i + 1, "time": t, "cycle": self.cycle(t), "rx_sign": r["rx_sign"],
                    "rx_id": r["rx_id"], "rx_grid": r["rx_grid"], "tx_sign": r["tx_call"], "tx_call": r["tx_call"], "wd_band": 0, "band": r["band"],
                    "segment": r["segment"], "mode": r["mode"], "frequency_hz": r["frequency_hz"], "snr": r["snr"], "dt": r["dt"]}))
        days = sorted({str(e["cycle"])[:10] for e in c["expect"]})
        split = split_of(c, days[0])
        out += params(wd_db=db, day_from=days[0], day_to=days[-1], split_from=split[0], split_to=split[1])
        q = build_file(self.table, "receiver_health.sql")
        assert len(q) == 1
        out.append(f"CREATE TABLE {db}.receiver_health ENGINE = Memory AS {q[0].rstrip(';')};")
        out.append(f"SELECT {lit(tag)} AS case_tag, * FROM {db}.receiver_health FORMAT JSONEachRow;")
        twin, diff = split_twin(db, "receiver_health", q[0].rstrip(";"), ["wsprdaemon_noise_silver", "wsprdaemon_silver"], split)
        out += params(wd_db=db + "_in") + twin
        out.append(f"SELECT {lit(tag)} AS case_tag, 'split' AS marker, ({diff}) AS n FORMAT JSONEachRow;")
        out.append(f"SELECT {lit(tag)} AS case_tag, 'schema' AS marker, groupArray((name, type)) AS columns FROM "
                   f"(SELECT name, type FROM system.columns WHERE database = {lit(db)} AND table = 'receiver_health' ORDER BY position) "
                   f"FORMAT JSONEachRow;")
        out.append(f"SELECT {lit(tag)} AS case_tag, 'done' AS marker FORMAT JSONEachRow;")
        return out

    def check(self, doc, c, got):
        bad = split_bad(got)
        schema = [g for g in got if g.get("marker") == "schema"]
        got = [g for g in got if "marker" not in g]
        cols = [tuple(x) for x in schema[0]["columns"]] if schema else []
        if cols != self.TYPES:
            bad.append(f"columns {cols}, expected the spec's {self.TYPES}")
        keys = ("rx_sign", "rx_id", "band", "segment")
        named = {r["id"]: {**doc["base_noise"], **r} for r in c["rows"]}
        # The complete key set: one row per noise key (cycle, receiver-segment) of the days built, no other
        # (an even-minute row is its cycle's; an odd-minute row overlaps the cycles either side)
        # the days the query was run for: the first to the last expectation's, inclusive
        span = sorted(str(e["cycle"])[:10] for e in c["expect"])
        lo, hi = datetime.fromisoformat(span[0]), datetime.fromisoformat(span[-1])
        days = {(lo + timedelta(days=i)).strftime("%Y-%m-%d") for i in range((hi - lo).days + 1)}
        want = set()
        for r in c["rows"]:
            if (r.get("kind") or {"n": "noise", "s": "spot"}[str(r["id"])[0]]) == "noise":
                r = {**doc["base_noise"], **r}
                t = datetime.fromisoformat(str(r["time"]))
                for m in ((0,) if t.minute % 2 == 0 else (-1, 1)):
                    cy = (t + timedelta(minutes=m)).strftime("%Y-%m-%d %H:%M:%S")
                    if cy[:10] in days:
                        want.add((cy,) + tuple(r[x] for x in keys))
        want = Counter(want)
        have = Counter((g["cycle"],) + tuple(g[x] for x in keys) for g in got)
        bad += [f"a row no noise key gives: {k}" for k in sorted((have - want).elements())]
        bad += [f"no row for the noise key {k}" for k in sorted((want - have).elements())]
        for e in c["expect"]:
            n = named.get(e["id"], doc["base_noise"])
            k = {x: e.get(x, n[x]) for x in keys}
            hits = [g for g in got if g["cycle"] == str(e["cycle"]) and all(g[x] == k[x] for x in keys)]
            if e.get("row", True) is False:
                if hits:
                    bad.append(f"{e['cycle']}: {len(hits)} rows, expected none")
                continue
            if len(hits) != 1:
                bad.append(f"{e['cycle']}: {len(hits)} rows, expected 1")
                continue
            for x, w in e.items():
                if x in ("id", "cycle", "row") + keys:
                    continue
                v = hits[0].get(x)
                same = (abs(v - w) <= 1e-6 * max(1, abs(w))) if isinstance(w, float) and isinstance(v, (int, float)) else v == w
                if not same:
                    bad.append(f"{e['cycle']}: {x} = {v!r}, expected {w!r}")
        return bad


ADAPTERS = [BalloonList(), WsprDaemonSilver(), WsprDaemonNoiseSilver(), WsprSilver(), PathGeometry(), WsprDaemonLink(),
            StationSite(), StationDevice(), GapRegister(), SolarSilver(), TransmissionEvidence(), Opportunity(), ReceiverHealth()]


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


def compare(path, accept=False):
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
    mandatory = {k: v for k, v in SKIPPED.items() if k not in OWNER}
    for k, v in sorted(SKIPPED.items()):
        print(f"skipped, {'owned by ' + OWNER[k] if k in OWNER else 'mandatory'}: {v} x {k}")
    print(f"silver cases: {n} cases, {len(bad)} differences, {sum(SKIPPED.values())} assertions skipped "
          f"({sum(mandatory.values())} mandatory):", "FAIL" if bad else "PASS")
    if accept:
        print("acceptance:", "FAIL (mandatory skips remain)" if mandatory or bad else "PASS")
        return 1 if mandatory or bad else 0
    return 1 if bad else 0


if __name__ == "__main__":
    accept = sys.argv[3:] == ["--accept"]
    if not (len(sys.argv) == 3 or (accept and sys.argv[1] == "compare")) or sys.argv[1] not in ("sql", "compare"):
        sys.exit(__doc__)
    sys.exit(write_sql(sys.argv[2]) if sys.argv[1] == "sql" else compare(sys.argv[2], accept))
