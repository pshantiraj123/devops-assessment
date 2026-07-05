-- 002_indexes.sql
--
-- Target query:
--   SELECT org_id, status, COUNT(*), SUM(amount)
--   FROM hotel_bookings
--   WHERE city = 'delhi'
--     AND created_at >= NOW() - INTERVAL '30 days'
--   GROUP BY org_id, status;
--
-- Without an index, Postgres has to sequential-scan the whole table, filter
-- by city, then filter by created_at, then sort/group in memory. That gets
-- slow fast as the table grows.
--
-- Index choice: a composite B-tree on (city, created_at) with org_id,
-- status, amount carried as INCLUDE columns.
--   - city is an equality filter, so it should be the leading column.
--   - created_at is a range filter, so it comes second (equality-then-range
--     is the standard rule for multi-column B-tree ordering).
--   - org_id, status, amount are only ever read, never filtered/sorted on
--     here, so they go in INCLUDE rather than the key. That keeps the
--     index smaller than putting them in the key, while still letting
--     Postgres satisfy the whole query from the index alone
--     (an index-only scan), without touching the heap/table at all,
--     as long as the visibility map is up to date (i.e. table is VACUUMed).
CREATE INDEX IF NOT EXISTS idx_hotel_bookings_city_created_at
    ON hotel_bookings (city, created_at)
    INCLUDE (org_id, status, amount);

-- Keep the planner's row estimates fresh after seeding.
ANALYZE hotel_bookings;
