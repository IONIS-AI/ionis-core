#!/usr/bin/env python3
"""The silver path geometry and solar features, from first principles (docs/spec/GEOMETRY.md).

A reference for the spec, not production code: the silver build implements GEOMETRY.md, and
docs/spec/tests/geometry.cases.yaml holds known answers an independent implementation must reproduce.
`python3 geometry.py --check` recomputes every case and compares within the stated tolerances.

Standard library only. Angles in degrees at the boundary, radians inside.
"""
import argparse
import datetime as dt
import math
import sys
from pathlib import Path

R_KM = 6371.0088           # IUGG mean Earth radius
HOP_KM = 4000.0            # the longest single hop counted for control points
AURORAL_DEG = 55.0         # geomagnetic latitude that marks a high-latitude path
SAME_EPS = 1e-12           # below this a vector is treated as zero

# IGRF-14 degree-1 Gauss coefficients (nT), main field at each epoch, and the 2025-2030 secular
# variation (nT/yr). From igrf14coeffs.txt (IAGA, 14th generation, 2024).
IGRF_EPOCHS = [2000.0, 2005.0, 2010.0, 2015.0, 2020.0, 2025.0]
IGRF_G10 = [-29619.4, -29554.63, -29496.57, -29441.46, -29403.41, -29350.0]
IGRF_G11 = [-1728.2, -1669.05, -1586.42, -1501.77, -1451.37, -1410.3]
IGRF_H11 = [5186.1, 5077.99, 4944.26, 4795.99, 4653.35, 4545.5]
IGRF_SV = (12.6, 10.0, -21.5)  # g10, g11, h11 per year after 2025.0


def square_centre(sq):
    """A 4-character Maidenhead square's centre, (lat, lon) in degrees."""
    s = sq.upper()
    if len(s) != 4 or not ("A" <= s[0] <= "R" and "A" <= s[1] <= "R" and s[2].isdigit() and s[3].isdigit()):
        raise ValueError(f"not a 4-character square: {sq!r}")
    lon = (ord(s[0]) - 65) * 20 - 180 + int(s[2]) * 2 + 1
    lat = (ord(s[1]) - 65) * 10 - 90 + int(s[3]) + 0.5
    return lat, lon


def vec(lat, lon):
    p, l = math.radians(lat), math.radians(lon)
    return (math.cos(p) * math.cos(l), math.cos(p) * math.sin(l), math.sin(p))


def norm(v):
    n = math.sqrt(sum(c * c for c in v))
    return n


def unit(v):
    n = norm(v)
    return tuple(c / n for c in v)


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def latlon(v):
    x, y, z = v
    lat = math.degrees(math.asin(max(-1.0, min(1.0, z))))
    lon = None if math.hypot(x, y) < 1e-9 else math.degrees(math.atan2(y, x))
    return lat, lon


def central_angle(a, b):
    """Angle between two unit vectors, accurate near 0 and near pi."""
    return math.atan2(norm(cross(a, b)), dot(a, b))


def path(sq1, sq2):
    """Distance, initial bearing, midpoint and vertex for the short great-circle path sq1 -> sq2."""
    (la1, lo1), (la2, lo2) = square_centre(sq1), square_centre(sq2)
    a, b = vec(la1, lo1), vec(la2, lo2)
    sigma = central_angle(a, b)
    out = {"distance_km": round(R_KM * sigma)}
    same = sq1.upper() == sq2.upper()
    antipodal = norm(cross(a, b)) < SAME_EPS and dot(a, b) < 0
    if antipodal:
        out.update(azimuth=None, mid_lat=None, mid_lon=None, vertex_lat=None)
        return out
    if same:
        out.update(azimuth=None, mid_lat=la1, mid_lon=lo1, vertex_lat=la1)
        return out
    p1, p2, dl = math.radians(la1), math.radians(la2), math.radians(lo2 - lo1)
    theta = math.degrees(math.atan2(math.sin(dl) * math.cos(p2),
                                    math.cos(p1) * math.sin(p2) - math.sin(p1) * math.cos(p2) * math.cos(dl)))
    az = round(theta % 360.0) % 360
    m = unit(tuple(x + y for x, y in zip(a, b)))
    mlat, mlon = latlon(m)
    out.update(azimuth=az, mid_lat=mlat, mid_lon=mlon, vertex_lat=vertex_lat(a, b, sigma))
    return out


def vertex_lat(a, b, sigma):
    """The poleward-most latitude on the segment a-b, signed: a great-circle vertex if one lies on
    the segment, else the end with the greater |latitude|."""
    n = unit(cross(a, b))
    best = max((latlon(a)[0], latlon(b)[0]), key=lambda x: (abs(x), x))   # a tie goes north
    zc = (0.0, 0.0, 1.0)
    proj = tuple(z - dot(zc, n) * c for z, c in zip(zc, n))
    if norm(proj) < SAME_EPS:            # the path runs along the equator: no vertex off it
        return best
    v = unit(proj)
    for cand in (v, tuple(-c for c in v)):
        if abs(central_angle(a, cand) + central_angle(cand, b) - sigma) < 1e-9:
            lat = latlon(cand)[0]
            if (abs(lat), lat) > (abs(best), best):
                best = lat
    return best


def slerp(a, b, f):
    sigma = central_angle(a, b)
    if sigma < SAME_EPS:
        return a
    s = math.sin(sigma)
    wa, wb = math.sin((1 - f) * sigma) / s, math.sin(f * sigma) / s
    return unit(tuple(wa * x + wb * y for x, y in zip(a, b)))


def dipole_axis(year):
    """Unit vector of the centred dipole's northern geomagnetic pole, IGRF-14, at a decimal year."""
    if year >= IGRF_EPOCHS[-1]:
        dtv = year - IGRF_EPOCHS[-1]
        g10, g11, h11 = (IGRF_G10[-1] + IGRF_SV[0] * dtv, IGRF_G11[-1] + IGRF_SV[1] * dtv, IGRF_H11[-1] + IGRF_SV[2] * dtv)
    else:
        if year < IGRF_EPOCHS[0]:
            raise ValueError("before 2000: extend the coefficient table")
        i = max(k for k in range(len(IGRF_EPOCHS) - 1) if IGRF_EPOCHS[k] <= year)
        f = (year - IGRF_EPOCHS[i]) / 5.0
        g10, g11, h11 = (c[i] + f * (c[i + 1] - c[i]) for c in (IGRF_G10, IGRF_G11, IGRF_H11))
    return unit((-g11, -h11, -g10))


def decimal_year(t):
    start = dt.datetime(t.year, 1, 1, tzinfo=dt.timezone.utc)
    end = dt.datetime(t.year + 1, 1, 1, tzinfo=dt.timezone.utc)
    return t.year + (t - start).total_seconds() / (end - start).total_seconds()


def control_points(sq1, sq2):
    (la1, lo1), (la2, lo2) = square_centre(sq1), square_centre(sq2)
    a, b = vec(la1, lo1), vec(la2, lo2)
    d = R_KM * central_angle(a, b)
    n = max(1, math.ceil(d / HOP_KM - 1e-9))
    return [slerp(a, b, (k + 0.5) / n) for k in range(n)]


def high_latitude(sq1, sq2, t):
    (la1, lo1), (la2, lo2) = square_centre(sq1), square_centre(sq2)
    a, b = vec(la1, lo1), vec(la2, lo2)
    if norm(cross(a, b)) < SAME_EPS and dot(a, b) < 0:
        return None, []
    m = dipole_axis(decimal_year(t))
    mlats = [math.degrees(math.asin(max(-1.0, min(1.0, dot(p, m))))) for p in control_points(sq1, sq2)]
    return any(abs(x) >= AURORAL_DEG for x in mlats), mlats


def sun(t):
    """NOAA's solar position (the GML solar calculator, after Meeus): declination (deg) and the
    equation of time (minutes) at UTC time t."""
    jd = (t - dt.datetime(2000, 1, 1, 12, tzinfo=dt.timezone.utc)).total_seconds() / 86400.0 + 2451545.0
    T = (jd - 2451545.0) / 36525.0
    L0 = (280.46646 + T * (36000.76983 + T * 0.0003032)) % 360.0
    M = 357.52911 + T * (35999.05029 - 0.0001537 * T)
    e = 0.016708634 - T * (0.000042037 + 0.0000001267 * T)
    Mr = math.radians(M)
    C = (math.sin(Mr) * (1.914602 - T * (0.004817 + 0.000014 * T)) + math.sin(2 * Mr) * (0.019993 - 0.000101 * T)
         + math.sin(3 * Mr) * 0.000289)
    true_long = L0 + C
    omega = 125.04 - 1934.136 * T
    app_long = true_long - 0.00569 - 0.00478 * math.sin(math.radians(omega))
    eps0 = 23.0 + (26.0 + (21.448 - T * (46.815 + T * (0.00059 - T * 0.001813))) / 60.0) / 60.0
    eps = eps0 + 0.00256 * math.cos(math.radians(omega))
    decl = math.degrees(math.asin(math.sin(math.radians(eps)) * math.sin(math.radians(app_long))))
    y = math.tan(math.radians(eps / 2)) ** 2
    L0r = math.radians(L0)
    eqt = 4 * math.degrees(y * math.sin(2 * L0r) - 2 * e * math.sin(Mr) + 4 * e * y * math.sin(Mr) * math.cos(2 * L0r)
                           - 0.5 * y * y * math.sin(4 * L0r) - 1.25 * e * e * math.sin(2 * Mr))
    return decl, eqt


def solar_time_h(lon, t):
    """Apparent (true) local solar time, hours in [0, 24)."""
    _, eqt = sun(t)
    minutes = t.hour * 60 + t.minute + t.second / 60.0
    return ((minutes + eqt + 4.0 * lon) % 1440.0) / 60.0


def solar_elevation(lat, lon, t):
    """Geometric solar elevation in degrees, no refraction, -90 to 90."""
    decl, _ = sun(t)
    ha = math.radians(solar_time_h(lon, t) * 15.0 - 180.0)
    p, d = math.radians(lat), math.radians(decl)
    cz = math.sin(p) * math.sin(d) + math.cos(p) * math.cos(d) * math.cos(ha)
    return 90.0 - math.degrees(math.acos(max(-1.0, min(1.0, cz))))


def light(elev):
    if elev is None:
        return None
    if elev > -0.833:
        return "day"
    if elev > -12.0:
        return "twilight"
    return "night"


def features(sq1, sq2, t):
    out = path(sq1, sq2)
    (la1, lo1), (la2, lo2) = square_centre(sq1), square_centre(sq2)
    e1, e2 = solar_elevation(la1, lo1, t), solar_elevation(la2, lo2, t)
    em = None if out["mid_lon"] is None else solar_elevation(out["mid_lat"], out["mid_lon"], t)
    if out["mid_lat"] is not None and out["mid_lon"] is None:   # a pole: elevation is the declination
        em = math.copysign(1, out["mid_lat"]) * sun(t)[0]
    hl, _ = high_latitude(sq1, sq2, t)
    out.update(
        tx_elevation=e1, rx_elevation=e2, mid_elevation=em,
        mid_solar_hour=None if out["mid_lon"] is None else solar_time_h(out["mid_lon"], t),
        tx_light=light(e1), rx_light=light(e2), mid_light=light(em), high_latitude=hl,
    )
    return out


def utc(s):
    """An ISO time; naive means UTC, an offset is converted to UTC."""
    t = dt.datetime.fromisoformat(str(s))
    return t.replace(tzinfo=dt.timezone.utc) if t.tzinfo is None else t.astimezone(dt.timezone.utc)


TOL = {"distance_km": 0, "azimuth": 0, "mid_lat": 0.01, "mid_lon": 0.01, "vertex_lat": 0.01,
       "tx_elevation": 0.05, "rx_elevation": 0.05, "mid_elevation": 0.05, "mid_solar_hour": 0.005}


def check(path_):
    import yaml
    doc = yaml.safe_load(Path(path_).read_text())
    bad = 0
    for c in doc["cases"]:
        t = utc(c["time"])
        got = features(c["tx"], c["rx"], t)
        for k, want in c["expect"].items():
            g = got[k]
            ok = (g is None and want is None) if (g is None or want is None) else (
                g == want if not isinstance(want, (int, float)) or isinstance(want, bool) else abs(g - want) <= TOL[k] + 1e-9)
            if not ok:
                bad += 1
                print(f"{c['name']}: {k} expected {want}, got {g}")
    print("geometry cases:", "FAIL" if bad else "PASS")
    return 1 if bad else 0


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--check", action="store_true", help="recompute docs/spec/tests/geometry.cases.yaml")
    ap.add_argument("--print", nargs=3, metavar=("TX", "RX", "TIME"), help="print every feature for one path")
    a = ap.parse_args()
    if a.print:
        t = utc(a.print[2])
        for k, v in features(a.print[0], a.print[1], t).items():
            print(f"{k}: {round(v, 4) if isinstance(v, float) else v}")
        return 0
    return check(Path(__file__).parent / "tests" / "geometry.cases.yaml")


if __name__ == "__main__":
    sys.exit(main())
