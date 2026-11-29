# EX 603 Unit 7 Performance Sprint: Cadence "Year in Music"

**Name:** Om Pandey  
**Teammates:** none (completed solo / async)  
**Database:** PostgreSQL, `ex603_data`

Two slow reports (and one bonus) on `plays` (about 3 million rows), each diagnosed with `EXPLAIN (ANALYZE, BUFFERS)`, fixed, and re-measured, plus a schema decision for a regional card.

## Layout

| Path | Contents |
|---|---|
| `report_a/` | `before_plan.txt`, `fix.sql`, `after_plan.txt`: Your Top Songs This Year |
| `report_b/` | `before_plan.txt`, `fix.sql`, `after_plan.txt`: Top Listeners This Month |
| `report_c_bonus/` | `before_plan.txt`, `fix.sql`, `after_plan.txt`: Your Recent Listening |
| `indexes.sql` | Every index I kept, one line of reasoning each |
| `schema_recommendation.md` | Region decision |

## Findings

| Report | Why it was slow | Fix | Before | After |
|---|---|---|---|---|
| A | Filter on `user_id`, but the only index is on `played_at`: Seq Scan over all of `plays` | Composite covering index `(user_id, played_at) INCLUDE (track_id)` | _fill in_ ms | _fill in_ ms |
| B | `DATE(played_at)` wraps the indexed column, so it is not SARGable | Rewrite as `played_at >= '2025-12-01' AND played_at < '2026-01-01'` | _fill in_ ms | _fill in_ ms |
| C (bonus) | Nothing starts with `user_id` | Reuse the Report A index (it already holds all 3 columns) | _fill in_ ms | _fill in_ ms |

## How I ran it (order matters)

1. Unit 4 DDL, Unit 4 data, then `load_data_unit7_scaleup.sql` (auto-commit ON).
2. Starting point: `CREATE INDEX IF NOT EXISTS idx_plays_played_at ON plays (played_at); ANALYZE plays;`
3. **Capture all three BEFORE plans first** (A, B, C), twice each, keeping the second run. Report C's before plan must be taken before the Report A index exists.
4. Report A: run `report_a/fix.sql` (creates the index, vacuums), capture the after plan.
5. Report B: run the rewritten query, capture the after plan, run the EXCEPT proof.
6. Report C: capture the after plan (no new index).
7. Confirm `SELECT indexname FROM pg_indexes WHERE tablename = 'plays';` matches `indexes.sql`.
