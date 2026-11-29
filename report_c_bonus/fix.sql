-- ============================================================
-- Bonus Report C fix - "Your Recent Listening"
-- Database: ex603_data
-- ============================================================
-- Diagnosis: with only idx_plays_played_at, the planner walks that index
-- backwards (newest first) and filters user_id = 1 on every row, discarding
-- other listeners' rows until it has found 50 of user 1's.
--
-- Fix: NO new index. idx_plays_user_played_at_inc (from Report A) already
-- holds user_id, played_at and track_id. Within one user_id its entries are
-- sorted by played_at, so ORDER BY played_at DESC LIMIT 50 reads the last 50
-- entries of user 1 (a backward Index Only Scan) and stops. That is why
-- Report A's index is (user_id, played_at) and not the other way round.
--
-- Run Report A's fix.sql first; this file only repeats the query.

SELECT p.played_at, s.title
FROM   plays p
JOIN   songs s ON s.song_id = p.track_id
WHERE  p.user_id = 1
ORDER  BY p.played_at DESC
LIMIT  50;
