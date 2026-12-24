# Silver path geometry and solar features

Every silver table that places a path computes its geometry and solar features as this page says, from
two 4-character squares (ADR 0006) and the observation's UTC time: wspr.silver RULE-13, and through it
rbn.silver, pskr.silver and contest.silver. One definition, one shared function. Where each value is
kept is under [Where each value lives](#where-each-value-lives). The known answers are in
`tests/geometry.cases.yaml`. `geometry.py` is a reference that reproduces them
(`python3 docs/spec/geometry.py --check`), and an independent implementation must reproduce them too.
The silver build's implementation is `src/56-geometry_functions.sql` (the `ionis_geo_` SQL functions),
checked against the known answers and against `geometry.py` on 10,000 random paths by
`scripts/silver-checks/geometry_check.sh` in `make test`.
Nothing here is taken from earlier code: V22 averaged the two latitudes and longitudes for its midpoint,
which put DN13 to PM95's midpoint in the Atlantic.

## Inputs and constants

- **A square's centre.** For a square `L1 L2 d1 d2`, longitude = 20·(L1 − 'A') − 180 + 2·d1 + 1 and
  latitude = 10·(L2 − 'A') − 90 + d2 + 0.5, in degrees. A square is 2° by 1°, so a point can be up to
  about 110 km from its square's centre. Distances are between centres, and carry that precision.
- **The Earth** is a sphere of radius R = 6,371.0088 km (the IUGG mean radius).
- **Unit vectors.** A point (φ, λ) is p = (cos φ cos λ, cos φ sin λ, sin φ). Every formula below works on
  these vectors, so longitudes wrap at ±180° by construction.

## Features

| Feature | Unit, range | Definition | Not defined (NULL) |
|---|---|---|---|
| `distance_km` | km, 0 to 20,015, whole | R·σ, with the central angle σ = atan2(‖a × b‖, a·b). This form stays accurate near 0 and near π, where acos does not | never |
| `azimuth` | degrees, 0 to 359, whole | the initial great-circle bearing from transmitter to receiver, θ = atan2(sin Δλ cos φ₂, cos φ₁ sin φ₂ − sin φ₁ cos φ₂ cos Δλ), taken mod 360 and rounded; 360 becomes 0 | the same square; antipodal centres |
| `mid_lat`, `mid_lon` | degrees, −90 to 90, −180 to 180 | the great-circle midpoint m = (a + b)/‖a + b‖; lat = asin(m_z), lon = atan2(m_y, m_x). For the same square, its centre | antipodal centres (both); a midpoint at a pole (`mid_lon`) |
| `vertex_lat` | degrees, −90 to 90 | the latitude farthest from the equator on the path between the two ends, with its sign. The great circle's vertices are ±(ẑ − (ẑ·n)n)/‖…‖, with n the unit normal a × b/‖a × b‖. A vertex counts if it lies on the segment, where the angles from a and from b add up to σ. Otherwise the end with the greater \|latitude\|, the northern one if they tie, so the value doesn't depend on direction. For the same square, its centre's latitude | antipodal centres |
| `tx_elevation`, `rx_elevation`, `mid_elevation` | degrees, −90 to 90 | the Sun's geometric elevation, without refraction, at the transmitter's centre, the receiver's centre and the midpoint: 90° − z, with cos z = sin φ sin δ + cos φ cos δ cos h. Here δ is the solar declination and h = 15°·(local solar time − 12 h) is the hour angle. At a pole the elevation is ±δ | the midpoint's, for antipodal centres |
| `mid_solar_hour` | hours, 0 to under 24 | apparent local solar time at the midpoint: (UTC minutes + E + 4·λ) mod 1440, divided by 60, with E the equation of time in minutes and λ in degrees east | antipodal centres; a midpoint at a pole |
| `tx_light`, `rx_light`, `mid_light` | day, twilight or night | from the elevation e: day when e > −0.833° (NOAA's sunrise convention, refraction and the solar semidiameter); twilight when −12° < e ≤ −0.833° (through nautical twilight); night when e ≤ −12° | as the elevation |
| `high_latitude` | true or false | the path is cut into n = ⌈R·σ / 4,000 km⌉ equal hops (at least 1), on the unrounded distance R·σ, not the whole-km `distance_km`. A hop's control point is its midpoint on the great circle, the point a fraction (k + ½)/n of the way along, by spherical interpolation. The flag is set when any control point's geomagnetic latitude is 55° or more, north or south. Geomagnetic latitude = asin(p · m̂), where m̂ = −(g₁¹, h₁¹, g₁⁰)/‖·‖ is the centred dipole's northern pole from IGRF-14. Its degree-1 coefficients are interpolated linearly between the 5-year epochs to the observation's decimal year, and extended by the 2025–2030 secular variation after 2025.0 | antipodal centres |

## Where each value lives

A value that depends on the two squares alone is kept once per pair; one that depends on the time as
well is computed by the extract. Neither is stored on every spot (README.md, "Silver stores
observations").

| Value | Depends on | Where |
|---|---|---|
| the square centres, `distance_km`, `azimuth`, `vertex_lat`, `mid_lat`, `mid_lon` | the two squares | `wspr.path_geometry`, one row per (tx_grid, rx_grid), joined by the squares |
| `tx_elevation`, `rx_elevation`, `mid_elevation`, `mid_solar_hour`, the three lights | the squares and the time | computed by the extract (E2), from the same `ionis_geo_` functions |
| `high_latitude` | the squares and the year (the IGRF-14 dipole) | computed by the extract (E2) |
| `path_class` | the squares, the band and the midpoint's solar hour | a column of each spot table, computed by its build (wspr.silver RULE-13) |

**The solar position** is NOAA's (the Global Monitoring Laboratory's solar calculator, after Meeus).
Julian century T = (JD − 2451545)/36525. Then:

- the geometric mean longitude L₀ = 280.46646 + T(36000.76983 + 0.0003032 T);
- the mean anomaly M = 357.52911 + T(35999.05029 − 0.0001537 T);
- the eccentricity e = 0.016708634 − T(0.000042037 + 0.0000001267 T);
- the equation of centre C = sin M (1.914602 − T(0.004817 + 0.000014 T)) + sin 2M (0.019993 − 0.000101 T) + 0.000289 sin 3M;
- the apparent longitude λ☉ = L₀ + C − 0.00569 − 0.00478 sin Ω, with Ω = 125.04 − 1934.136 T;
- the mean obliquity ε₀ = 23° 26′ + (21.448 − T(46.815 + T(0.00059 − 0.001813 T)))″, in degrees 23 + (26 + (21.448 − …)/60)/60;
- the corrected obliquity ε = ε₀ + 0.00256 cos Ω;
- the declination δ = asin(sin ε sin λ☉);
- the equation of time E = 4·deg(y sin 2L₀ − 2e sin M + 4ey sin M cos 2L₀ − ½y² sin 4L₀ − 1.25e² sin 2M), with y = tan²(ε/2).

Its accuracy (about 0.01° in position and a few seconds in time, 1800–2100) is well inside a square.

## Tolerances

An independent implementation agrees with the known answers to:

- 0 km in distance and 0° in azimuth, both whole;
- 0.01° in the midpoint and vertex;
- 0.05° in elevation;
- 0.005 h (18 s) in local solar time;
- exactly in the light states and the high-latitude flag.

A case near a boundary, an elevation within 0.05° of −0.833° or −12°, or a geomagnetic latitude within
0.05° of 55°, isn't used as a fixture.
