-- ============================================================
-- indexes.sql - every index I am keeping on plays (database ex603_data)
-- ============================================================
-- plays_pkey (play_id) is the primary key and is not listed here.

-- 1. From the sprint starting script. Serves Report B: once DATE() is removed
--    from the WHERE clause, December 2025 is a plain range on played_at.
CREATE INDEX IF NOT EXISTS idx_plays_played_at
    ON plays (played_at);

-- 2. Serves Report A (one listener's 2025 plays) and Report C (their 50 newest).
--    Equality column (user_id) first, range/sort column (played_at) second;
--    INCLUDE (track_id) makes both reports index-only (no heap visits).
CREATE INDEX IF NOT EXISTS idx_plays_user_played_at_inc
    ON plays (user_id, played_at) INCLUDE (track_id);

-- No overlap: the two indexes lead with different columns (played_at vs
-- user_id), so neither is a prefix of the other. Report C needed no index of
-- its own. A separate index on user_id alone would be redundant, because
-- idx_plays_user_played_at_inc already starts with user_id.

-- ------------------------------------------------------------
-- Overlap check (run it and paste the result into the README):
--   SELECT indexname, indexdef FROM pg_indexes WHERE tablename = 'plays';
--   SELECT indexrelid::regclass AS index,
--          pg_size_pretty(pg_relation_size(indexrelid)) AS size
--   FROM pg_index WHERE indrelid = 'plays'::regclass;
-- ------------------------------------------------------------
