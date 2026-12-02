-- ============================================================================
-- ionis-core: Parks on the Air Activator Spots
-- ============================================================================
-- Source: https://api.pota.app/spot/activator, the current spot per activator.
-- pota-spots polls every two minutes. Spots that expire or are replaced
-- between polls may be missed. Each captured spot carries its reported
-- frequency and mode for band-activity analysis.
--
-- ReplacingMergeTree collapses repeated snapshots of the same spot ID.
-- Use FINAL to count unique spots before background merges finish.
-- ============================================================================

CREATE DATABASE IF NOT EXISTS pota;

CREATE TABLE IF NOT EXISTS pota.spots (
    spot_id         UInt64                     COMMENT 'Unique spot ID assigned by POTA',
    spot_time       DateTime                   COMMENT 'Time the spot was reported, interpreted as UTC',
    activator       String                     COMMENT 'Callsign of the station activating the park',
    frequency_khz   Float64                    COMMENT 'Reported operating frequency in kHz',
    band            Int32                      COMMENT 'IONIS-AI band ID derived from frequency',
    band_name       LowCardinality(String)     COMMENT 'Band name or spectrum class derived from frequency',
    mode            LowCardinality(String)     COMMENT 'Operating mode reported by the feed',
    reference       String                     COMMENT 'POTA park reference',
    park_name       String                     COMMENT 'Park name reported by the feed',
    location_desc   LowCardinality(String)     COMMENT 'POTA location code or description',
    grid6           String                     COMMENT 'Six-character Maidenhead grid reported for the park',
    spotter         String                     COMMENT 'Callsign of the station that submitted the spot',
    source          LowCardinality(String)     COMMENT 'Spot submission source reported by the feed',
    comments        String                     COMMENT 'Spot comment reported by the feed',
    ingested_at     DateTime DEFAULT now()     COMMENT 'Capture time and ReplacingMergeTree version key'
)
ENGINE = ReplacingMergeTree(ingested_at)
PARTITION BY toYYYYMM(spot_time)
ORDER BY spot_id
COMMENT 'Parks on the Air activator spots captured from the current-spot feed.';
