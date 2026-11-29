# EX 603 Unit 7 Performance Sprint: Cadence "Year in Music"

**Name:** Om Pandey  
**Teammates:** none (completed solo / async)  
**Database:** PostgreSQL, `ex603_data`

## How I ran it (order matters)

1. Unit 4 DDL, Unit 4 data, then `load_data_unit7_scaleup.sql` (auto-commit ON).
2. Starting point: `CREATE INDEX IF NOT EXISTS idx_plays_played_at ON plays (played_at); ANALYZE plays;`
3. **Capture all three BEFORE plans first** (A, B, C), twice each, keeping the second run. Report C's before plan must be taken before the Report A index exists.
4. Report A: run `report_a/fix.sql` (creates the index, vacuums), capture the after plan.
5. Report B: run the rewritten query, capture the after plan, run the EXCEPT proof.
6. Report C: capture the after plan (no new index).
7. Confirm `SELECT indexname FROM pg_indexes WHERE tablename = 'plays';` matches `indexes.sql`.
8. 
