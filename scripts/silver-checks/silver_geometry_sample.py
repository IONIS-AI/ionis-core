#!/usr/bin/env python3
"""Compare a sample of a built silver table's geometry with docs/spec/geometry.py.

  silver_geometry_sample.py IN.json    IN.json: JSONEachRow of silver rows (tx_grid, rx_grid, timestamp,
                                       band, path_class) with their wspr.path_geometry columns, as
                                       silver_geometry_sample.sh selects them; exit 1 on any difference
                                       beyond GEOMETRY.md's tolerances

The geometry functions are checked on their cases and random paths by geometry_check.py; this checks
what a real build wrote, from real squares and times: the pair's stored geometry, the square centres and
path_class (wspr.silver RULE-13), which geometry_check.py does not. The values that depend on the time
are not stored, so there is nothing of theirs to check here.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "docs/spec"))
import geometry as g  # noqa: E402

# wspr.path_geometry column -> geometry.py feature
FEATURE = {"distance_km": "distance_km", "azimuth": "azimuth", "mid_lat": "mid_lat", "mid_lon": "mid_lon",
           "vertex_lat": "vertex_lat"}
LONG_BANDS = {104, 105, 106, 108}   # 60, 40, 30 and 17 m


def close(field, got, want):
    if got is None or want is None:
        return got is None and want is None
    if isinstance(want, bool) or isinstance(got, (bool, str)):
        return got == want
    # Float32 storage: allow two units in its last place on top of GEOMETRY.md's tolerance
    return abs(got - want) <= g.TOL.get(field, 0) + 2.4e-7 * max(1.0, abs(want))


def path_class(tx, rx, band, ref):
    if tx == rx:
        return "same_square"
    msh = ref["mid_solar_hour"]
    if ref["distance_km"] > 4000 and band in LONG_BANDS and msh is not None and abs(msh - 12) <= 3:
        return "long_possible"
    return "short"


def main(path):
    rows = [json.loads(line) for line in Path(path).read_text().splitlines()]
    bad = []
    for r in rows:
        tx, rx = r["tx_grid"], r["rx_grid"]
        ref = g.features(tx, rx, g.utc(r["timestamp"]))
        where = f"spot {r['spot_id']} ({tx} {rx} {r['timestamp']})"
        if r["distance_km"] is None:
            bad.append(f"{where}: no wspr.path_geometry row for the pair")
            continue
        for col, feat in FEATURE.items():
            if not close(feat, r[col], ref[feat]):
                bad.append(f"{where}: {col} = {r[col]}, geometry.py gives {ref[feat]}")
        for end, sq in (("tx", tx), ("rx", rx)):
            lat, lon = g.square_centre(sq)
            if abs(r[f"{end}_lat"] - lat) > 1e-4 or abs(r[f"{end}_lon"] - lon) > 1e-4:
                bad.append(f"{where}: {end} centre ({r[end + '_lat']}, {r[end + '_lon']}), expected ({lat}, {lon})")
        want = path_class(tx, rx, r["band"], ref)
        if r["path_class"] != want:
            bad.append(f"{where}: path_class = {r['path_class']}, expected {want}")
    for line in bad[:40]:
        print(line)
    if len(rows) == 0:
        bad.append("no rows")
    print(f"silver geometry sample: {len(rows)} rows, {len(bad)} differences:", "FAIL" if bad else "PASS")
    return 1 if bad else 0


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    sys.exit(main(sys.argv[1]))
