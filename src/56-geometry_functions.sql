-- ==============================================================================
-- Name..........: @PROGRAM@ - Silver path geometry and solar features
-- Version.......: @VERSION@
-- Copyright.....: @COPYRIGHT@
-- Description...: The one implementation of docs/spec/GEOMETRY.md every silver table uses
-- ==============================================================================
--
-- SQL functions (server-wide, prefix ionis_geo_), built from GEOMETRY.md's formulas and checked
-- against docs/spec/tests/geometry.cases.yaml and the reference docs/spec/geometry.py by
-- scripts/silver-checks/geometry_check.sh, which runs this file in clickhouse-local. Inputs are
-- 4-character squares (ADR 0006), either case, and a UTC DateTime. A point is a unit vector
-- (x, y, z); angles are degrees at the boundary, radians inside.
--
-- Public: ionis_geo_distance_km, _azimuth, _mid_lat, _mid_lon, _vertex_lat, _sq_elevation,
-- _mid_elevation, _mid_solar_hour, _light, _high_latitude (and _solar_elevation, _solar_hour for
-- any point). Not defined (NULL), as GEOMETRY.md says: azimuth for the same square and antipodal
-- centres; the midpoint, vertex, midpoint elevation, solar hour and high-latitude flag for antipodal
-- centres; mid_lon and the solar hour for a midpoint at a pole.
--
-- A SQL function is substituted where it is called, argument by argument, so an argument used
-- twice is computed twice and nesting multiplies. Each function that uses an argument more than
-- once binds it first, arrayMap(x -> ..., [argument])[1], so every argument is evaluated once.
-- CREATE OR REPLACE: applying the file again replaces the definitions. A function only calls
-- functions defined above it.
-- ==============================================================================

-- Vectors -----------------------------------------------------------------------
CREATE OR REPLACE FUNCTION ionis_geo_vec AS (lat, lon) ->
    arrayMap((p, l) -> (cos(p) * cos(l), cos(p) * sin(l), sin(p)), [radians(lat)], [radians(lon)])[1];
CREATE OR REPLACE FUNCTION ionis_geo_cross AS (a, b) ->
    arrayMap((x, y) -> (x.2 * y.3 - x.3 * y.2, x.3 * y.1 - x.1 * y.3, x.1 * y.2 - x.2 * y.1), [a], [b])[1];
CREATE OR REPLACE FUNCTION ionis_geo_dot AS (a, b) ->
    arrayMap((x, y) -> x.1 * y.1 + x.2 * y.2 + x.3 * y.3, [a], [b])[1];
CREATE OR REPLACE FUNCTION ionis_geo_norm AS (v) ->
    arrayMap(x -> sqrt(x.1 * x.1 + x.2 * x.2 + x.3 * x.3), [v])[1];
CREATE OR REPLACE FUNCTION ionis_geo_unit AS (v) ->
    arrayMap((x, n) -> (x.1 / n, x.2 / n, x.3 / n), [v], [ionis_geo_norm(v)])[1];
CREATE OR REPLACE FUNCTION ionis_geo_lat AS (v) -> degrees(asin(greatest(-1., least(1., v.3))));
CREATE OR REPLACE FUNCTION ionis_geo_lon AS (v) ->
    arrayMap(x -> if(sqrt(x.1 * x.1 + x.2 * x.2) < 1e-9, CAST(NULL, 'Nullable(Float64)'), degrees(atan2(x.2, x.1))), [v])[1];
-- The central angle, accurate near 0 and near pi, where acos is not.
CREATE OR REPLACE FUNCTION ionis_geo_angle AS (a, b) ->
    arrayMap((x, y) -> atan2(ionis_geo_norm(ionis_geo_cross(x, y)), ionis_geo_dot(x, y)), [a], [b])[1];
CREATE OR REPLACE FUNCTION ionis_geo_antipodal AS (a, b) ->
    arrayMap((x, y) -> ionis_geo_norm(ionis_geo_cross(x, y)) < 1e-12 AND ionis_geo_dot(x, y) < 0, [a], [b])[1];
CREATE OR REPLACE FUNCTION ionis_geo_slerp AS (a, b, f) ->
    arrayMap((x, y, s, g) -> if(s < 1e-12, x, ionis_geo_unit((
            (sin((1 - g) * s) * x.1 + sin(g * s) * y.1) / sin(s),
            (sin((1 - g) * s) * x.2 + sin(g * s) * y.2) / sin(s),
            (sin((1 - g) * s) * x.3 + sin(g * s) * y.3) / sin(s)))),
        [a], [b], [ionis_geo_angle(a, b)], [toFloat64(f)])[1];

-- A square's centre -------------------------------------------------------------
CREATE OR REPLACE FUNCTION ionis_geo_centre_lat AS (sq) ->
    toFloat64((ascii(upper(substring(sq, 2, 1))) - 65) * 10 - 90 + toUInt8(substring(sq, 4, 1))) + 0.5;
CREATE OR REPLACE FUNCTION ionis_geo_centre_lon AS (sq) ->
    toFloat64((ascii(upper(substring(sq, 1, 1))) - 65) * 20 - 180 + toUInt8(substring(sq, 3, 1)) * 2 + 1);
CREATE OR REPLACE FUNCTION ionis_geo_sqvec AS (sq) ->
    ionis_geo_vec(ionis_geo_centre_lat(sq), ionis_geo_centre_lon(sq));

-- Distance and bearing ----------------------------------------------------------
CREATE OR REPLACE FUNCTION ionis_geo_distance_raw_km AS (tx, rx) ->
    6371.0088 * ionis_geo_angle(ionis_geo_sqvec(tx), ionis_geo_sqvec(rx));
CREATE OR REPLACE FUNCTION ionis_geo_distance_km AS (tx, rx) ->
    toUInt32(round(ionis_geo_distance_raw_km(tx, rx)));
CREATE OR REPLACE FUNCTION ionis_geo_bearing AS (la1, lo1, la2, lo2) ->
    arrayMap((p1, p2, dl) -> degrees(atan2(sin(dl) * cos(p2), cos(p1) * sin(p2) - sin(p1) * cos(p2) * cos(dl))),
        [radians(la1)], [radians(la2)], [radians(lo2 - lo1)])[1];
CREATE OR REPLACE FUNCTION ionis_geo_azimuth AS (tx, rx) ->
    if(upper(tx) = upper(rx) OR ionis_geo_antipodal(ionis_geo_sqvec(tx), ionis_geo_sqvec(rx)),
       CAST(NULL, 'Nullable(UInt16)'),
       arrayMap(th -> toUInt16(toUInt32(round(th - 360 * floor(th / 360))) % 360),
           [ionis_geo_bearing(ionis_geo_centre_lat(tx), ionis_geo_centre_lon(tx), ionis_geo_centre_lat(rx), ionis_geo_centre_lon(rx))])[1]);

-- Midpoint: the normalised sum of the two ends; the square's centre for the same square.
CREATE OR REPLACE FUNCTION ionis_geo_mid_lat AS (tx, rx) ->
    arrayMap((a, b) -> if(ionis_geo_antipodal(a, b), CAST(NULL, 'Nullable(Float64)'),
                          if(upper(tx) = upper(rx), ionis_geo_lat(a), ionis_geo_lat(ionis_geo_unit((a.1 + b.1, a.2 + b.2, a.3 + b.3))))),
        [ionis_geo_sqvec(tx)], [ionis_geo_sqvec(rx)])[1];
CREATE OR REPLACE FUNCTION ionis_geo_mid_lon AS (tx, rx) ->
    arrayMap((a, b) -> if(ionis_geo_antipodal(a, b), CAST(NULL, 'Nullable(Float64)'),
                          if(upper(tx) = upper(rx), ionis_geo_lon(a), ionis_geo_lon(ionis_geo_unit((a.1 + b.1, a.2 + b.2, a.3 + b.3))))),
        [ionis_geo_sqvec(tx)], [ionis_geo_sqvec(rx)])[1];

-- The poleward-most latitude on the path, signed --------------------------------
-- The ends' best, a tie going north; each of the great circle's two vertices that lies on the
-- segment (the angles from both ends add up to the path's) replaces it if it is more poleward.
CREATE OR REPLACE FUNCTION ionis_geo_poleward AS (x, y) ->
    arrayMap((p, q) -> if((abs(q), q) > (abs(p), p), q, p), [x], [y])[1];
CREATE OR REPLACE FUNCTION ionis_geo_on_segment AS (a, b, v) ->
    abs(ionis_geo_angle(a, v) + ionis_geo_angle(v, b) - ionis_geo_angle(a, b)) < 1e-9;
CREATE OR REPLACE FUNCTION ionis_geo_vertex_of AS (a, b) ->
    arrayMap((x, y, n, e) ->
        arrayMap(p -> if(ionis_geo_norm(p) < 1e-12, e,
            arrayMap(v -> ionis_geo_poleward(
                    ionis_geo_poleward(e, if(ionis_geo_on_segment(x, y, v), ionis_geo_lat(v), 0.)),
                    if(ionis_geo_on_segment(x, y, (-v.1, -v.2, -v.3)), -ionis_geo_lat(v), 0.)),
                [ionis_geo_unit(p)])[1]),
            [(0. - n.3 * n.1, 0. - n.3 * n.2, 1. - n.3 * n.3)])[1],
        [a], [b], [ionis_geo_unit(ionis_geo_cross(a, b))], [ionis_geo_poleward(ionis_geo_lat(a), ionis_geo_lat(b))])[1];
CREATE OR REPLACE FUNCTION ionis_geo_vertex_lat AS (tx, rx) ->
    arrayMap((a, b) -> if(ionis_geo_antipodal(a, b), CAST(NULL, 'Nullable(Float64)'),
                          if(upper(tx) = upper(rx), ionis_geo_lat(a), ionis_geo_vertex_of(a, b))),
        [ionis_geo_sqvec(tx)], [ionis_geo_sqvec(rx)])[1];

-- The Sun (NOAA GML, after Meeus): T is the Julian century from J2000 -----------
CREATE OR REPLACE FUNCTION ionis_geo_jcent AS (t) ->
    (toUnixTimestamp(t) / 86400. + 2440587.5 - 2451545.) / 36525.;
CREATE OR REPLACE FUNCTION ionis_geo_sun_l0 AS (T) ->
    arrayMap(x -> x - 360 * floor(x / 360), [280.46646 + T * (36000.76983 + T * 0.0003032)])[1];
CREATE OR REPLACE FUNCTION ionis_geo_sun_m AS (T) -> radians(357.52911 + T * (35999.05029 - 0.0001537 * T));
CREATE OR REPLACE FUNCTION ionis_geo_sun_e AS (T) -> 0.016708634 - T * (0.000042037 + 0.0000001267 * T);
CREATE OR REPLACE FUNCTION ionis_geo_sun_omega AS (T) -> radians(125.04 - 1934.136 * T);
CREATE OR REPLACE FUNCTION ionis_geo_sun_eps AS (T) ->
    radians(23. + (26. + (21.448 - T * (46.815 + T * (0.00059 - T * 0.001813))) / 60.) / 60.
            + 0.00256 * cos(ionis_geo_sun_omega(T)));
CREATE OR REPLACE FUNCTION ionis_geo_sun_applong AS (T) ->
    radians(arrayMap(m -> ionis_geo_sun_l0(T)
        + sin(m) * (1.914602 - T * (0.004817 + 0.000014 * T)) + sin(2 * m) * (0.019993 - 0.000101 * T)
        + sin(3 * m) * 0.000289 - 0.00569 - 0.00478 * sin(ionis_geo_sun_omega(T)), [ionis_geo_sun_m(T)])[1]);
-- Declination (degrees) and the equation of time (minutes) at a UTC time.
CREATE OR REPLACE FUNCTION ionis_geo_sun_decl AS (t) ->
    arrayMap(T -> degrees(asin(sin(ionis_geo_sun_eps(T)) * sin(ionis_geo_sun_applong(T)))), [ionis_geo_jcent(t)])[1];
CREATE OR REPLACE FUNCTION ionis_geo_sun_eqt AS (t) ->
    arrayMap(T -> arrayMap((y, l, m, e) ->
            4 * degrees(y * sin(2 * l) - 2 * e * sin(m) + 4 * e * y * sin(m) * cos(2 * l)
                        - 0.5 * y * y * sin(4 * l) - 1.25 * e * e * sin(2 * m)),
        [pow(tan(ionis_geo_sun_eps(T) / 2), 2)], [radians(ionis_geo_sun_l0(T))], [ionis_geo_sun_m(T)], [ionis_geo_sun_e(T)])[1],
    [ionis_geo_jcent(t)])[1];

-- Apparent local solar time (hours, 0 to under 24) and geometric elevation (degrees) at any point.
CREATE OR REPLACE FUNCTION ionis_geo_solar_hour AS (lon, t) ->
    arrayMap(x -> (x - 1440 * floor(x / 1440)) / 60.,
        [(toUnixTimestamp(t) % 86400) / 60. + ionis_geo_sun_eqt(t) + 4 * lon])[1];
CREATE OR REPLACE FUNCTION ionis_geo_solar_elevation AS (lat, lon, t) ->
    arrayMap((p, d, h) -> 90. - degrees(acos(greatest(-1., least(1., sin(p) * sin(d) + cos(p) * cos(d) * cos(h))))),
        [radians(lat)], [radians(ionis_geo_sun_decl(t))], [radians(ionis_geo_solar_hour(lon, t) * 15. - 180.)])[1];
CREATE OR REPLACE FUNCTION ionis_geo_sq_elevation AS (sq, t) ->
    ionis_geo_solar_elevation(ionis_geo_centre_lat(sq), ionis_geo_centre_lon(sq), t);
-- At a midpoint on a pole the elevation is the declination, signed by the pole.
CREATE OR REPLACE FUNCTION ionis_geo_mid_elevation AS (tx, rx, t) ->
    arrayMap((la, lo) -> if(la IS NULL, CAST(NULL, 'Nullable(Float64)'),
                            if(lo IS NULL, sign(assumeNotNull(la)) * ionis_geo_sun_decl(t),
                               ionis_geo_solar_elevation(assumeNotNull(la), assumeNotNull(lo), t))),
        [ionis_geo_mid_lat(tx, rx)], [ionis_geo_mid_lon(tx, rx)])[1];
CREATE OR REPLACE FUNCTION ionis_geo_mid_solar_hour AS (tx, rx, t) ->
    arrayMap(lo -> if(lo IS NULL, CAST(NULL, 'Nullable(Float64)'), ionis_geo_solar_hour(assumeNotNull(lo), t)),
        [ionis_geo_mid_lon(tx, rx)])[1];
CREATE OR REPLACE FUNCTION ionis_geo_light AS (elev) ->
    arrayMap(e -> if(e IS NULL, CAST(NULL, 'Nullable(String)'), multiIf(e > -0.833, 'day', e > -12., 'twilight', 'night')), [elev])[1];

-- The high-latitude flag (IGRF-14 centred dipole) -------------------------------
CREATE OR REPLACE FUNCTION ionis_geo_decimal_year AS (t) ->
    arrayMap((y0, y1) -> toYear(t) + (toUnixTimestamp(t) - y0) / (y1 - y0),
        [toUnixTimestamp(toStartOfYear(t))], [toUnixTimestamp(addYears(toStartOfYear(t), 1))])[1];
-- One degree-1 Gauss coefficient (nT) at a decimal year: linear between the 2000-2025 epochs,
-- the 2025-2030 secular variation after 2025.0. Before 2000 the table must be extended: it fails.
CREATE OR REPLACE FUNCTION ionis_geo_igrf AS (c, sv, year) ->
    arrayMap((y, i) -> if(y >= 2025, c[6] + sv * (y - 2025), c[i] + ((y - 2000) / 5 - (i - 1)) * (c[i + 1] - c[i])),
        [year + throwIf(year < 2000, 'ionis_geo: before 2000, extend the IGRF-14 table')],
        [toUInt8(least(5, floor((year - 2000) / 5) + 1))])[1];
-- The northern geomagnetic pole's unit vector, -(g11, h11, g10) normalised.
CREATE OR REPLACE FUNCTION ionis_geo_dipole AS (t) ->
    arrayMap(y -> ionis_geo_unit((
            -ionis_geo_igrf([-1728.2, -1669.05, -1586.42, -1501.77, -1451.37, -1410.3], 10.0, y),
            -ionis_geo_igrf([5186.1, 5077.99, 4944.26, 4795.99, 4653.35, 4545.5], -21.5, y),
            -ionis_geo_igrf([-29619.4, -29554.63, -29496.57, -29441.46, -29403.41, -29350.0], 12.6, y))),
        [ionis_geo_decimal_year(t)])[1];
-- Hops on the unrounded distance; a control point at each hop's middle on the great circle.
CREATE OR REPLACE FUNCTION ionis_geo_high_latitude AS (tx, rx, t) ->
    arrayMap((a, b, m, n) -> if(ionis_geo_antipodal(a, b), CAST(NULL, 'Nullable(Bool)'),
            CAST(arrayExists(k -> abs(degrees(asin(greatest(-1., least(1.,
                    ionis_geo_dot(ionis_geo_slerp(a, b, (k + 0.5) / n), m)))))) >= 55., range(n)), 'Nullable(Bool)')),
        [ionis_geo_sqvec(tx)], [ionis_geo_sqvec(rx)], [ionis_geo_dipole(t)],
        [toUInt32(greatest(1, ceil(ionis_geo_distance_raw_km(tx, rx) / 4000. - 1e-9)))])[1];
