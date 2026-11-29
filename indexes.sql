-- ============================================================
-- indexes.sql - every index I am keeping on plays (Unit 7 Performance Sprint)
-- Database: ex603_data
-- No overlaps: the two indexes lead with different columns
-- (played_at vs user_id), so neither can do the other's job.
-- ============================================================

-- Report B: starting-point index. Once the WHERE is a plain range on played_at,
-- this index serves the December filter (Bitmap Index Scan).
CREATE INDEX IF NOT EXISTS idx_plays_played_at
    ON plays (played_at);

-- Reports A and C: equality on user_id first, range/order on played_at second,
-- track_id in INCLUDE so both queries are Index Only Scans.
CREATE INDEX IF NOT EXISTS idx_plays_user_played_cov
    ON plays (user_id, played_at) INCLUDE (track_id);

-- Needed after building the covering index so index-only scans work.
-- Run with auto-commit ON (VACUUM cannot run in a transaction).
VACUUM ANALYZE plays;
