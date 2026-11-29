-- ============================================================
-- Report C (bonus) - "Your Recent Listening" (user_id = 1, 50 newest plays)
-- Database: ex603_data
-- Problem : no index starts with user_id, so the planner either walks
--           idx_plays_played_at backward filtering for user 1, or scans the table.
-- Fix     : NO new index. idx_plays_user_played_cov (user_id, played_at) INCLUDE
--           (track_id), built for Report A, already holds all three plays columns
--           this query needs. user_id = 1 is the equality prefix and played_at is
--           the next key, so rows are already in order: the planner reads the last
--           50 entries of that listener's range backward and stops (Index Only Scan
--           Backward, no sort). One index serves A and C.
-- ORDER OF WORK: capture before_plan.txt BEFORE creating the Report A index.
-- ============================================================

-- C-1  BEFORE: save to before_plan.txt
-- EXPLAIN (ANALYZE, BUFFERS)
-- SELECT p.played_at, s.title
-- FROM   plays p
-- JOIN   songs s ON s.song_id = p.track_id
-- WHERE  p.user_id = 1
-- ORDER  BY p.played_at DESC
-- LIMIT  50;

-- C-2  THE FIX: idx_plays_user_played_cov from report_a/fix.sql (nothing new to create)

-- C-3  AFTER: -> after_plan.txt
EXPLAIN (ANALYZE, BUFFERS)
SELECT p.played_at, s.title
FROM   plays p
JOIN   songs s ON s.song_id = p.track_id
WHERE  p.user_id = 1
ORDER  BY p.played_at DESC
LIMIT  50;
