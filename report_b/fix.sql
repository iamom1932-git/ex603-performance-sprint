-- ============================================================
-- Report B fix - "Top Listeners This Month"
-- Database: ex603_data
-- ============================================================
-- Diagnosis: idx_plays_played_at exists, but the WHERE clause wraps the
-- indexed column in a function: DATE(p.played_at). The index is on the raw
-- timestamp, not on DATE(timestamp), so the predicate is not SARGable and the
-- planner falls back to a Seq Scan on plays.
--
-- Fix: compare the bare column against a half-open range. This returns the
-- same rows (proved in verify_equivalence.sql): every timestamp on 31 Dec
-- is < '2026-01-01', and none on 1 Jan 2026 is included.
-- No new index needed: the existing idx_plays_played_at now applies.

SELECT a.account_id, a.name,
       ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
FROM   accounts a
JOIN   plays p ON p.user_id = a.account_id
WHERE  p.played_at >= '2025-12-01'
  AND  p.played_at <  '2026-01-01'
GROUP  BY a.account_id, a.name
ORDER  BY minutes DESC NULLS LAST, a.account_id ASC
LIMIT  20;

-- ------------------------------------------------------------
-- OPTIONAL EXPERIMENT (not kept in indexes.sql): a covering version of the
-- played_at index lets this query use an Index Only Scan:
--   DROP INDEX idx_plays_played_at;
--   CREATE INDEX idx_plays_played_at_cov
--       ON plays (played_at) INCLUDE (user_id, play_duration_seconds);
--   VACUUM ANALYZE plays;
-- It is faster still, but the index is bigger and every new play (the table
-- grows with each listen) pays more to maintain it. For a report that reads
-- ~4% of the table, I keep the cheaper index. If you try it, restore the
-- original afterwards so indexes.sql stays accurate:
--   DROP INDEX idx_plays_played_at_cov;
--   CREATE INDEX idx_plays_played_at ON plays (played_at);
--   VACUUM ANALYZE plays;
