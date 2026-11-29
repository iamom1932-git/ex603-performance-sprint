-- ============================================================
-- Report B - "Top Listeners This Month" (December 2025)
-- Database: ex603_data
-- Problem : WHERE DATE(p.played_at) BETWEEN ... wraps the indexed column in a
--           function, so the query is not SARGable. idx_plays_played_at cannot
--           be used and the planner scans all of plays.
-- Fix     : compare the bare column to a half-open range. Same rows, no new index.
--           DATE(played_at) BETWEEN '2025-12-01' AND '2025-12-31'
--           is exactly  played_at >= '2025-12-01' AND played_at < '2026-01-01'
--           (half-open, so 23:59:59.x on Dec 31 is still included).
-- ============================================================

-- B-1  BEFORE: save to before_plan.txt
-- EXPLAIN (ANALYZE, BUFFERS)
-- SELECT a.account_id, a.name,
--        ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
-- FROM   accounts a
-- JOIN   plays p ON p.user_id = a.account_id
-- WHERE  DATE(p.played_at) BETWEEN '2025-12-01' AND '2025-12-31'
-- GROUP  BY a.account_id, a.name
-- ORDER  BY minutes DESC NULLS LAST, a.account_id ASC
-- LIMIT  20;

-- B-2  THE FIX (rewritten query) + AFTER plan -> after_plan.txt
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.account_id, a.name,
       ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
FROM   accounts a
JOIN   plays p ON p.user_id = a.account_id
WHERE  p.played_at >= '2025-12-01'
  AND  p.played_at <  '2026-01-01'
GROUP  BY a.account_id, a.name
ORDER  BY minutes DESC NULLS LAST, a.account_id ASC
LIMIT  20;

-- B-3  Proof the rewrite returns identical rows (both EXCEPT directions should be empty)
WITH old_q AS (
    SELECT a.account_id, a.name, ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
    FROM accounts a JOIN plays p ON p.user_id = a.account_id
    WHERE DATE(p.played_at) BETWEEN '2025-12-01' AND '2025-12-31'
    GROUP BY a.account_id, a.name
    ORDER BY minutes DESC NULLS LAST, a.account_id ASC LIMIT 20
), new_q AS (
    SELECT a.account_id, a.name, ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
    FROM accounts a JOIN plays p ON p.user_id = a.account_id
    WHERE p.played_at >= '2025-12-01' AND p.played_at < '2026-01-01'
    GROUP BY a.account_id, a.name
    ORDER BY minutes DESC NULLS LAST, a.account_id ASC LIMIT 20
)
SELECT 'old minus new' AS direction, * FROM (SELECT * FROM old_q EXCEPT SELECT * FROM new_q) x
UNION ALL
SELECT 'new minus old',               * FROM (SELECT * FROM new_q EXCEPT SELECT * FROM old_q) y;

-- B-4  OPTIONAL stretch (NOT part of my kept indexes): the rewrite uses a Bitmap Heap
--      Scan because December is ~4% of the table and the index lacks user_id and
--      play_duration_seconds. A covering index *replacing* idx_plays_played_at gives an
--      Index Only Scan, but costs a bigger index on every insert into plays. To keep
--      indexes.sql free of overlaps I would DROP the old one, never keep both:
--   DROP INDEX idx_plays_played_at;
--   CREATE INDEX idx_plays_played_at_cov
--       ON plays (played_at) INCLUDE (user_id, play_duration_seconds);
--   VACUUM ANALYZE plays;
