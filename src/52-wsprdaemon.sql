-- ============================================================================
-- ionis-core: WsprDaemon spots (bronze) and their load log
-- ============================================================================
-- WsprDaemon (https://wsprdaemon.org) runs its own spot database from its receivers' uploads. Its
-- `spots` table is kept here as served: every column, WsprDaemon's units (band in metres, noise in
-- dBm in 1 Hz, as its field definitions state), one row per receiver (no site collapsing). Loaded by
-- ionis-apps wsprdaemon-ingest from the daily Parquet files kept on disk, through ClickHouse's own
-- Parquet reader. Spot and noise data from WsprDaemon, CC BY 4.0.
--
-- Not merged into wspr.bronze; silver decides how the two are used together.
--
-- Columns as `spots` defines them, then ours: file_path (which file), fetched_day (its UTC day),
-- source, ingested_at (our load time). WsprDaemon's own ingested_at is kept as wd_ingested_at, and its
-- id is the same ALIAS WsprDaemon uses (computed, not stored, so SELECT * never exports it).
-- wspr.wsprdaemon_noise is WsprDaemon's `noise` table, the same way: band as WsprDaemon names it (text:
-- metres, plus '60eu', '80eu' and time-station channels such as 'WWV_10'), levels in dBm in 1 Hz.
-- An existing wspr.wsprdaemon_raw (the earlier layout, with id and WsprDaemon's ingested_at) moves by
-- the fleet-ops reload, which builds this layout beside it from the same files.
-- ============================================================================

CREATE TABLE IF NOT EXISTS wspr.wsprdaemon_raw (
    time           DateTime                          COMMENT 'Start of the transmission window, UTC',
    band           Int16                             COMMENT 'Band in metres, as WsprDaemon names it (2200 to 2; 70, 23)',
    rx_sign        LowCardinality(String)            COMMENT 'Receiver callsign, as uploaded',
    rx_lat         Float32                           COMMENT 'Receiver latitude, degrees (-999: unknown, WsprDaemon''s placeholder)',
    rx_lon         Float32                           COMMENT 'Receiver longitude, degrees (-999: unknown)',
    rx_loc         LowCardinality(String)            COMMENT 'Receiver Maidenhead locator, as uploaded',
    tx_sign        LowCardinality(String)            COMMENT 'Transmitter callsign, as decoded',
    tx_lat         Float32                           COMMENT 'Transmitter latitude, degrees (-999: unknown)',
    tx_lon         Float32                           COMMENT 'Transmitter longitude, degrees (-999: unknown)',
    tx_loc         LowCardinality(String)            COMMENT 'Transmitter Maidenhead locator, as decoded',
    distance       Int32                             COMMENT 'Short-path great-circle distance, km (-999: unknown)',
    azimuth        Float32                           COMMENT 'Short-path bearing transmitter to receiver, degrees (-999: unknown)',
    rx_azimuth     Float32                           COMMENT 'Short-path bearing receiver to transmitter, degrees (-999: unknown)',
    frequency      UInt64                            COMMENT 'Received frequency, Hz',
    power          Int8                              COMMENT 'Transmitter power, dBm, as decoded',
    snr            Int8                              COMMENT 'Signal-to-noise ratio, dB in 2.5 kHz, as decoded',
    drift          Int8                              COMMENT 'Drift, Hz per minute',
    version        LowCardinality(Nullable(String))  COMMENT 'Decoder version, as served (NULL when WsprDaemon has none)',
    code           Int8                              COMMENT 'Mode, coded as WSPRnet codes it',
    frequency_mhz  Float64                           COMMENT 'Received frequency, MHz, as served',
    rx_id          LowCardinality(String)            COMMENT 'WsprDaemon receiver id: one receiver of a site, kept apart from the others',
    v_lat          Float32                           COMMENT 'WsprDaemon vertex latitude, degrees (-999: unknown)',
    v_lon          Float32                           COMMENT 'WsprDaemon vertex longitude, degrees (-999: unknown)',
    c2_noise       Float32                           COMMENT 'Noise from the FFT of wsprd''s c2 file, dBm in 1 Hz; absolute level depends on the receiver''s calibration offset (-999: not measured)',
    sync_quality   UInt16                            COMMENT 'Decoder sync quality',
    dt             Float32                           COMMENT 'Time offset, seconds',
    decode_cycles  UInt32                            COMMENT 'Decoder cycles',
    jitter         Int16                             COMMENT 'Frequency jitter, Hz',
    rms_noise      Float32                           COMMENT 'Noise from the RMS of the quietest 50 ms between transmissions, dBm in 1 Hz; absolute level depends on the receiver''s calibration offset (-999: not measured)',
    blocksize      UInt16                            COMMENT 'Decoder block size',
    metric         Int32                             COMMENT 'Decoder metric',
    osd_decode     UInt8                             COMMENT '1 if decoded by ordered-statistics decoding',
    nhardmin       UInt16                            COMMENT 'Hard errors in the decode',
    ipass          UInt8                             COMMENT 'Decoder pass',
    proxy_upload   UInt8                             COMMENT '1 if uploaded by proxy',
    ov_count       UInt32                            COMMENT 'Times the receiver set its overload flag in the two-minute interval',
    rx_status      LowCardinality(String)            COMMENT 'Receiver status, as served',
    band_m         Int16                             COMMENT 'Band in metres (WsprDaemon serves it twice; equals band)',
    id             UInt64 ALIAS cityHash64(rx_sign, tx_sign, band, rx_id, time, frequency) COMMENT 'WsprDaemon''s spot id, defined as WsprDaemon defines it (an ALIAS there too, so never in its files)',
    wd_ingested_at DateTime                          COMMENT 'WsprDaemon''s own ingested_at, as served (its default, 1970-01-01, in every file so far)',
    file_path      LowCardinality(String)            COMMENT 'The file the row was loaded from, relative to the WsprDaemon data folder',
    fetched_day    Date                              COMMENT 'The UTC day the file covers',
    source         LowCardinality(String) DEFAULT 'wsprdaemon' COMMENT 'Where the row came from: wsprdaemon',
    ingested_at    DateTime DEFAULT now()            COMMENT 'When the row was loaded (the loading host''s clock, UTC)'
) ENGINE = MergeTree
PARTITION BY toYYYYMM(time)
ORDER BY (time, rx_sign, tx_sign)
COMMENT 'WsprDaemon spots, as wsprdaemon.org serves its spots table, one row per receiver (ionis-apps wsprdaemon-ingest). Spot and noise data from WsprDaemon (https://wsprdaemon.org), CC BY 4.0.';

CREATE TABLE IF NOT EXISTS wspr.wsprdaemon_ingest_log (
    file_path    String                  COMMENT 'Relative path, e.g. spots-minute-0-9/2023-10-02.parquet',
    file_size    UInt64                  COMMENT 'File size in bytes at load time',
    rows_read    Nullable(UInt64)        COMMENT 'Rows read from the file; = row_count + sum(rejects)',
    row_count    UInt64                  COMMENT 'Rows loaded',
    rejects      Map(String, UInt64)     COMMENT 'Rows rejected, by reason (none: a value the table cannot hold fails the whole file)',
    loaded_at    DateTime DEFAULT now()  COMMENT 'When loaded (UTC)',
    elapsed_ms   UInt32                  COMMENT 'Processing time ms',
    hostname     LowCardinality(String)  COMMENT 'Host that performed the load'
) ENGINE = ReplacingMergeTree(loaded_at)
ORDER BY (file_path)
SETTINGS index_granularity = 256
COMMENT 'wsprdaemon-ingest load log: one row per WsprDaemon file loaded (spots and noise), with reconciliation';

CREATE TABLE IF NOT EXISTS wspr.wsprdaemon_noise (
    time           DateTime                          COMMENT 'Start of the two-minute measurement interval, UTC',
    site           LowCardinality(String)            COMMENT 'WsprDaemon reporting site (callsign of the station)',
    receiver       LowCardinality(String)            COMMENT 'Receiver at the site, kept apart from the others',
    rx_loc         LowCardinality(String)            COMMENT 'Receiver Maidenhead locator, as reported',
    band           LowCardinality(String)            COMMENT 'Band as WsprDaemon names it: metres as text (2200 to 6), 60eu/80eu, or a time-station channel (WWV_10, CHU_7, WWVB)',
    rms_level      Float32                           COMMENT 'Noise from the RMS of the quietest 50 ms between transmissions, dBm in 1 Hz; absolute level depends on the receiver''s calibration offset',
    c2_level       Float32                           COMMENT 'Noise from the FFT of wsprd''s c2 file, dBm in 1 Hz; absolute level depends on the receiver''s calibration offset',
    ov             Int32                             COMMENT 'Times the receiver set its overload flag in the interval',
    wd_ingested_at DateTime                          COMMENT 'WsprDaemon''s own ingested_at, as served',
    file_path      LowCardinality(String)            COMMENT 'The file the row was loaded from, relative to the WsprDaemon data folder',
    fetched_day    Date                              COMMENT 'The UTC day the file covers',
    source         LowCardinality(String) DEFAULT 'wsprdaemon' COMMENT 'Where the row came from: wsprdaemon',
    ingested_at    DateTime DEFAULT now()            COMMENT 'When the row was loaded (the loading host''s clock, UTC)'
) ENGINE = MergeTree
PARTITION BY toYYYYMM(time)
ORDER BY (time, site, receiver, band)
COMMENT 'WsprDaemon noise measurements, as wsprdaemon.org serves its noise table, one row per receiver and band (ionis-apps wsprdaemon-ingest). Spot and noise data from WsprDaemon (https://wsprdaemon.org), CC BY 4.0.';
