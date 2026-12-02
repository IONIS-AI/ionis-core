-- Band share is the fraction of all observed activations seen on a band.
-- One activation can appear on several bands, so band shares can sum above 1.
-- WARC share counts each activation once across 30m, 17m and 12m. For a mode
-- group the denominator is the activations observed in that group. FINAL
-- removes re-ingested spot IDs while preserving distinct re-spots.

WITH spot_activity AS (
    SELECT
        band,
        band_name,
        band_name IN ('30m', '17m', '12m') AS is_warc,
        tuple(activator, reference, toDate(spot_time, 'UTC')) AS activation,
        multiIf(
            upper(mode) = 'CW', 'CW',
            upper(mode) IN ('SSB', 'USB', 'LSB', 'AM', 'FM'), 'phone',
            'data'
        ) AS mode_group
    FROM pota.spots FINAL
),
activity AS (
    SELECT
        band,
        band_name,
        mode_group,
        grouping(band) = 0 AS by_band,
        grouping(mode_group) = 0 AS by_mode,
        uniqExact(activation) AS activations,
        count() AS spots,
        uniqExactIf(activation, is_warc) AS warc_activations
    FROM spot_activity
    GROUP BY GROUPING SETS ((band, band_name), (mode_group), ())
)
SELECT
    multiIf(by_band, 'band', by_mode, 'mode', 'overall') AS scope,
    if(by_band, band, NULL) AS band,
    if(by_band, band_name, NULL) AS band_name,
    if(by_mode, mode_group, NULL) AS mode_group,
    activations,
    spots,
    if(by_band, activations / nullIf(maxIf(activations, NOT by_band AND NOT by_mode) OVER (), 0), NULL) AS activation_share,
    if(by_band, NULL, warc_activations) AS warc_activations,
    if(by_band, NULL, warc_activations / nullIf(activations, 0)) AS warc_share
FROM activity
ORDER BY by_band, by_mode, band, mode_group;
