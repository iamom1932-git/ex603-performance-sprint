# EX 603 Unit 7: Performance Sprint (Cadence "Year in Music")

**Om Pandey** | EX 603 | PostgreSQL | Teammates: none (solo, non-attendee async attempt)

Cadence's "Year in Music" feature has two reports that must load quickly for any listener, plus a bonus. The queries already return correct answers on the scaled-up data (3,000,000 plays, 50,000 listeners) but are slow. For each report I read the `EXPLAIN (ANALYZE, BUFFERS)` plan, found why it was slow, fixed it, and kept the before and after plans as evidence.

## Summary of fixes

| Report | Why it was slow | Fix | Index kept |
|---|---|---|---|
| **A**: Top songs this year (user 1) | Parallel Seq Scan on `plays`; the only index (`played_at`) covers half the table for a 2025 range, so it is ignored | Composite covering index, equality column first: `(user_id, played_at) INCLUDE (track_id)` | `idx_plays_user_played_at_inc` |
| **B**: Top listeners in December | `DATE(p.played_at)` wraps the indexed column, so the predicate is not SARGable and `idx_plays_played_at` cannot be used | Rewrite as a half-open range: `played_at >= '2025-12-01' AND played_at < '2026-01-01'` (proved identical in `report_b/verify_equivalence.sql`) | `idx_plays_played_at` (already existed) |
| **C** (bonus): Recent listening | Walks `idx_plays_played_at` backwards and filters out other listeners' rows until it finds 50 of user 1's | No new index: the Report A index is sorted by `played_at` within each `user_id`, so it reads the last 50 entries directly | none new |

## My results (fill in from your own plans)

| Report | Before: node, index, est. vs actual rows | Before ms | After: node, index, est. vs actual rows | After ms | Buffers before / after |
|---|---|---|---|---|---|
| A | | | | | |
| B | | | | | |
| C | | | | | |

## Repo layout

```
report_a/         before_plan.txt  fix.sql  after_plan.txt   (+ before_query.sql)
report_b/         before_plan.txt  fix.sql  after_plan.txt   (+ before_query.sql, verify_equivalence.sql)
report_c_bonus/   before_plan.txt  fix.sql  after_plan.txt   (+ before_query.sql)
indexes.sql                 every index I am keeping, one line of reasoning each
schema_recommendation.md    region decision, four to six sentences
scripts/00_start.sql        sprint starting point
scripts/capture.sh          runs a file and saves its EXPLAIN (ANALYZE, BUFFERS) plan
```

## How to reproduce (order matters)

1. Run the Unit 4 DDL, the Unit 4 data load, then `load_data_unit7_scaleup.sql` (auto-commit ON). Check about 3,000,226 rows in `plays`.
2. Run `scripts/00_start.sql` so you start with only `plays_pkey` and `idx_plays_played_at`.
3. **Capture all three before plans first**, before any new index exists (Report C's before plan is wrong once the Report A index is there):
   ```bash
   bash scripts/capture.sh report_a/before_query.sql report_a/before_plan.txt
   bash scripts/capture.sh report_b/before_query.sql report_b/before_plan.txt
   bash scripts/capture.sh report_c_bonus/before_query.sql report_c_bonus/before_plan.txt
   ```
4. Apply each fix and capture the after plans (Report A first, since C reuses its index):
   ```bash
   bash scripts/capture.sh report_a/fix.sql report_a/after_plan.txt
   bash scripts/capture.sh report_b/fix.sql report_b/after_plan.txt
   bash scripts/capture.sh report_c_bonus/fix.sql report_c_bonus/after_plan.txt
   ```
   Set the connection with `PGHOST`, `PGUSER`, `PGPASSWORD`, or `PSQL="psql -X -h localhost -U <user> -d ex603_data"`.
   **DataGrip instead:** open the query file, put `EXPLAIN (ANALYZE, BUFFERS)` in front of the final SELECT, run it, and paste the plan text into the matching `.txt` file.
5. Run `report_b/verify_equivalence.sql` (expect `only_orig = only_fixed = 0`).
6. Run the overlap check at the bottom of `indexes.sql` and confirm only the two kept indexes (plus `plays_pkey`) exist.

Run each plan once to warm the cache, then capture, so the before and after timings compare fairly. Plans must come from your own database.

## What to look for when reading each plan

Node type (Seq Scan, Bitmap Heap Scan, Index Only Scan), the index name, estimated rows next to actual rows, `Heap Fetches` on index-only scans (should be 0 after the `VACUUM ANALYZE`), the `Buffers:` totals, and the `Execution Time` line.

## Limitations

The data is synthetic and seeded (`setseed(0.603)`), with user 1 deliberately heavy (20,000 plays). A typical listener has far fewer plays, so Reports A and C would be even faster for them. Timings depend on the machine and on cache warmth, so compare plan shapes and buffer counts, not only milliseconds.
