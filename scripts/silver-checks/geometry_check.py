#!/usr/bin/env python3
"""Check src/56-geometry_functions.sql against docs/spec/GEOMETRY.md's known answers and its reference.

Two steps, run by geometry_check.sh around clickhouse-local:
  geometry_check.py sql OUT.sql        write the queries: every case of docs/spec/tests/geometry.cases.yaml
                                       and N seeded random paths, each through every ionis_geo_ function
  geometry_check.py compare IN.json    compare clickhouse-local's JSONEachRow answers with the cases'
                                       expected values and with docs/spec/geometry.py, within GEOMETRY.md's
                                       tolerances; exit 1 on any difference
"""
import json
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "docs" / "spec"))
import geometry as g  # noqa: E402
import yaml  # noqa: E402

N_RANDOM = 10000
SEED = 20261223
FIELDS = ["distance_km", "azimuth", "mid_lat", "mid_lon", "vertex_lat", "tx_elevation", "rx_elevation",
          "mid_elevation", "mid_solar_hour", "tx_light", "rx_light", "mid_light", "high_latitude"]
SQL_OF = {
    "distance_km": "ionis_geo_distance_km(tx, rx)",
    "azimuth": "ionis_geo_azimuth(tx, rx)",
    "mid_lat": "ionis_geo_mid_lat(tx, rx)",
    "mid_lon": "ionis_geo_mid_lon(tx, rx)",
    "vertex_lat": "ionis_geo_vertex_lat(tx, rx)",
    "tx_elevation": "ionis_geo_sq_elevation(tx, t)",
    "rx_elevation": "ionis_geo_sq_elevation(rx, t)",
    "mid_elevation": "ionis_geo_mid_elevation(tx, rx, t)",
    "mid_solar_hour": "ionis_geo_mid_solar_hour(tx, rx, t)",
    "tx_light": "ionis_geo_light(ionis_geo_sq_elevation(tx, t))",
    "rx_light": "ionis_geo_light(ionis_geo_sq_elevation(rx, t))",
    "mid_light": "ionis_geo_light(ionis_geo_mid_elevation(tx, rx, t))",
    "high_latitude": "ionis_geo_high_latitude(tx, rx, t)",
}


def cases():
    doc = yaml.safe_load((ROOT / "docs/spec/tests/geometry.cases.yaml").read_text())
    return [(c["name"], c["tx"], c["rx"], str(c["time"]), c["expect"]) for c in doc["cases"]]


def random_paths():
    rnd = random.Random(SEED)
    sq = lambda: (chr(65 + rnd.randrange(18)) + chr(65 + rnd.randrange(18)) + str(rnd.randrange(10)) + str(rnd.randrange(10)))
    out = []
    for i in range(N_RANDOM):
        a = sq()
        b = a if i % 500 == 0 else sq()                         # some same-square paths
        t = f"{rnd.randrange(2008, 2027)}-{rnd.randrange(1, 13):02d}-{rnd.randrange(1, 29):02d} " \
            f"{rnd.randrange(24):02d}:{rnd.randrange(60):02d}:{rnd.randrange(60):02d}"
        out.append((f"random {i}", a, b, t, None))
    return out


def write_sql(path):
    """The DDL, then one query reading the paths from paths.tsv beside it."""
    rows = cases() + random_paths()
    Path(path).with_name("paths.tsv").write_text("".join(f"{n}\t{a}\t{b}\t{t}\n" for n, a, b, t, _ in rows))
    cols = ",\n  ".join(f"{SQL_OF[f]} AS {f}" for f in FIELDS)
    sql = (ROOT / "src/56-geometry_functions.sql").read_text()
    sql += (f"\nSELECT name, {cols}\nFROM file('paths.tsv', TSV, 'name String, tx String, rx String, t DateTime(\\'UTC\\')')"
            "\nFORMAT JSONEachRow;\n")
    Path(path).write_text(sql)


def close(field, got, want):
    if got is None or want is None:
        return got is None and want is None
    if isinstance(want, bool) or isinstance(want, str):
        return got == want
    if isinstance(got, (str, bool)):                    # 'nan' or 'inf' quoted, or a wrong type
        return False
    return abs(got - want) <= g.TOL.get(field, 0) + 1e-9


def compare(path):
    got = {r["name"]: r for r in map(json.loads, Path(path).read_text().splitlines())}
    bad, n_case, n_rand = [], 0, 0
    for name, a, b, t, expect in cases() + random_paths():
        r = got.get(name)
        if r is None:
            bad.append(f"{name}: no answer")
            continue
        ref = g.features(a, b, g.utc(t))
        wants = [("case", expect)] if expect else []
        wants.append(("geometry.py", ref))
        for label, want in wants:
            for f in FIELDS:
                if f in want and not close(f, r[f], want[f]):
                    bad.append(f"{name} ({a} {b} {t}): {f} = {r[f]}, {label} gives {want[f]}")
        n_case += bool(expect)
        n_rand += not expect
    for line in bad[:40]:
        print(line)
    print(f"geometry functions: {n_case} cases and {n_rand} random paths, {len(bad)} differences:",
          "FAIL" if bad else "PASS")
    return 1 if bad else 0


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[1] not in ("sql", "compare"):
        sys.exit(__doc__)
    sys.exit(write_sql(sys.argv[2]) if sys.argv[1] == "sql" else compare(sys.argv[2]))
