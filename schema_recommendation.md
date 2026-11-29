# Schema Recommendation: Adding Region

**Choice: Normalize.** Create a `regions` table (`region_code`, display name, `parent_region`) and add a `region_id` column to `listeners`, not to `plays`.

<!-- DRAFT: rewrite in YOUR OWN words and replace the bracketed numbers with the
     sizes from your own database (pg_relation_size). Keep it at 4-6 sentences. -->

`plays` gets a new row for every play and already holds 3 million rows, so a `region_code` copied onto each row would widen every insert and repeat the same few values millions of times, and it would go stale whenever a listener changes region. A region belongs to the listener, so storing it once on `listeners` (about 50,000 rows) means one row to update, and the sub-region hierarchy lives once in `regions` instead of in every play. The cost is one more join when the card runs (plays to listeners to regions), but `listeners` and `regions` are small, so that join is cheap compared with scanning the plays. Fixing Report A showed me that indexes on `plays` are the expensive part: my covering index on `(user_id, played_at)` is [about 116 MB] against a [172 MB] table, so a region index on `plays` would add another large structure and slow every write. If the card is still too slow at scale, I would add a small pre-aggregated table of plays per region and song rather than put `region_code` on `plays`.
