-- Week 2, Day 4 exercises: indexes and EXPLAIN
--
-- Runs against listings_big (200,000 rows). Build it first with
-- cove/sql/05-big-table.sql if you have not.
--
-- For every exercise, record BOTH plans: the scan type, the Index Cond or
-- Filter, Rows Removed by Filter, and the Execution Time. The before and after
-- is the answer, not the final number.

-- ---------------------------------------------------------------------------
-- 1. Reset. Drop every index you created in the walk through, then analyze.
--    Run the price range query and record the baseline.
--    In a comment: the Rows Removed by Filter number, and the ratio of useful
--    to wasted work it represents.

-- drop index if exists lb_price_idx, lb_beds_price_idx, lb_listed_idx,
--                      lb_address_idx, lb_address_pat_idx, lb_active_price_idx;
-- analyze listings_big;



-- ---------------------------------------------------------------------------
-- 2. Make this fast with the MINIMUM number of indexes, and prove it:
--      where hood = 'kendall' and bedrooms >= 3 order by price limit 24
--    In a comment: justify your column order.



-- ---------------------------------------------------------------------------
-- 3. Write a query filtering on listing_office AND days_on_market that shows a
--    large Rows Removed by Filter. Then fix it with ONE index.
--    Record both times.



-- ---------------------------------------------------------------------------
-- 4. Build an index that makes a query SLOWER, and show it in the plan.
--    In a comment: explain what happened.
--    The function trap is one route. Find a different one.



-- ---------------------------------------------------------------------------
-- 5. Make this use an index: where address like 'Ter%'
--    In a comment: why did the obvious index not work?



-- ---------------------------------------------------------------------------
-- 6. Make a "contains" search on address fast: where address like '%NW 14%'
--    You will need an extension.
--    Record the index size with pg_size_pretty(pg_relation_size('...')).
--    In a comment: what did you trade away?



-- ---------------------------------------------------------------------------
-- 7. The real /homes query. Build a PARTIAL index for:
--      where status = 'Active' and price between 2500 and 3500 order by price
--    Compare it against the equivalent FULL index: both plans, both times, and
--    both index sizes.



-- ---------------------------------------------------------------------------
-- 8. Run the unused index query. List every index with idx_scan = 0.
--    In a comment: which would you drop, which would you keep anyway, and why?



-- ---------------------------------------------------------------------------
-- 9. The deliverable. Open cove/sql/03-indexes.sql. For each of its 7 indexes
--    write one line: which query shape it serves, whether the column order is
--    right, and whether it is justified.
--    Name at least one you would change or remove, with evidence from today.



