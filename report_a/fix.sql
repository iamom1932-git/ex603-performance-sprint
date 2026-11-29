-- ============================================================
-- Report A fix - "Your Top Songs This Year"
-- Database: ex603_data
-- ============================================================
-- Diagnosis: the before plan is a Parallel Seq Scan on plays. The filter is
--   user_id = 1 (equality) AND played_at in a range (2025).
-- The only index, idx_plays_played_at, helps with the date range alone, and
-- 2025 is half the table, so the planner correctly ignores it.
--
-- Fix: a composite index with the EQUALITY column first and the RANGE column
-- second, so the database walks straight to user 1's 2025 plays.
-- INCLUDE (track_id) makes it covering: the query needs only user_id,
-- played_at and track_id from plays, so no table (heap) visits are needed
-- (Index Only Scan). The same index also serves Report C.
--
-- The query itself is unchanged; it is repeated last so scripts/capture.sh
-- can run the fix and then EXPLAIN the final statement.

CREATE INDEX IF NOT EXISTS idx_plays_user_played_at_inc
    ON plays (user_id, played_at) INCLUDE (track_id);

-- Refresh stats and the visibility map (needed for Index Only Scan).
VACUUM ANALYZE plays;

SELECT s.song_id, s.title, COUNT(*) AS play_count
FROM   plays p
JOIN   songs s ON s.song_id = p.track_id
WHERE  p.user_id = 1
  AND  p.played_at >= '2025-01-01'
  AND  p.played_at <  '2026-01-01'
GROUP  BY s.song_id, s.title
ORDER  BY play_count DESC, s.song_id ASC
LIMIT  20;
