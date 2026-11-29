-- ============================================================
-- Report A - "Your Top Songs This Year" (user_id = 1, year 2025)
-- Database: ex603_data
-- Problem : the only index on plays is on played_at. A filter on user_id
--           cannot use it, so the planner reads all 3M rows (Seq Scan) to find
--           one listener's ~10,000 plays in 2025.
-- Fix     : a composite index with the equality column first (user_id), the
--           range column second (played_at), and track_id carried along with
--           INCLUDE so the join key is in the index too (covering ->
--           Index Only Scan, no table reads).
-- The query itself is unchanged; the fix is the index.
-- ============================================================

-- A-1  BEFORE: run this (State: only idx_plays_played_at) and save to before_plan.txt
-- EXPLAIN (ANALYZE, BUFFERS)
-- SELECT s.song_id, s.title, COUNT(*) AS play_count
-- FROM   plays p
-- JOIN   songs s ON s.song_id = p.track_id
-- WHERE  p.user_id = 1
--   AND  p.played_at >= '2025-01-01'
--   AND  p.played_at <  '2026-01-01'
-- GROUP  BY s.song_id, s.title
-- ORDER  BY play_count DESC, s.song_id ASC
-- LIMIT  20;

-- A-2  THE FIX
CREATE INDEX idx_plays_user_played_cov
    ON plays (user_id, played_at) INCLUDE (track_id);

-- Index-only scans need an up-to-date visibility map. Run with auto-commit ON
-- (VACUUM cannot run inside a transaction).
VACUUM ANALYZE plays;

-- A-3  AFTER: same query with EXPLAIN (ANALYZE, BUFFERS) -> after_plan.txt
EXPLAIN (ANALYZE, BUFFERS)
SELECT s.song_id, s.title, COUNT(*) AS play_count
FROM   plays p
JOIN   songs s ON s.song_id = p.track_id
WHERE  p.user_id = 1
  AND  p.played_at >= '2025-01-01'
  AND  p.played_at <  '2026-01-01'
GROUP  BY s.song_id, s.title
ORDER  BY play_count DESC, s.song_id ASC
LIMIT  20;

-- A-4  Evidence that it is index-only (Heap Fetches should be 0 or very small)
--      and what the index costs on disk:
SELECT pg_size_pretty(pg_relation_size('idx_plays_user_played_cov')) AS new_index,
       pg_size_pretty(pg_relation_size('plays'))                     AS table_size;
