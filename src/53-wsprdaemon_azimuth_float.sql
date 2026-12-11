-- ============================================================================
-- ionis-core: WsprDaemon azimuths as Float32 (IONIS Data Spec 4.2.0)
-- ============================================================================
-- WsprDaemon serves azimuth and rx_azimuth as Int16 in its early files and as Float32 in later ones.
-- Held as Int16, a fraction would be cut off on load without a word; Float32 holds both encodings
-- exactly, -999 included. src/52 creates the columns as Float32; this changes an existing table in
-- place, keeping every value (whole degrees, and -999, in every row so far). On a table already
-- Float32 it changes nothing.
-- ============================================================================

ALTER TABLE wspr.wsprdaemon_raw
    MODIFY COLUMN azimuth    Float32 COMMENT 'Short-path bearing transmitter to receiver, degrees (-999: unknown)',
    MODIFY COLUMN rx_azimuth Float32 COMMENT 'Short-path bearing receiver to transmitter, degrees (-999: unknown)'
    SETTINGS mutations_sync = 2;
