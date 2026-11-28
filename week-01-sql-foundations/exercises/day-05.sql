-- Week 1, Day 5 exercises: subqueries, CTEs and temp tables
-- Expected answers are stated. Do not open the solutions until you have tried all 9.

-- ---------------------------------------------------------------------------
-- 1. Using a scalar subquery, count Active listings priced BELOW the Active
--    average price. Expected: 192



-- ---------------------------------------------------------------------------
-- 2. Rewrite exercise 1 as a CTE. Same answer.
--    In a comment: which version would you put in a report, and why?



-- ---------------------------------------------------------------------------
-- 3. Using a CORRELATED subquery, count Active listings priced above the
--    average for their OWN bedroom count. Expected: 149
--    In a comment: why is this a better question than exercise 1?



-- ---------------------------------------------------------------------------
-- 4. Using exists, count Active listings in a neighborhood whose walk_score is
--    70 or more. Expected: 67



-- ---------------------------------------------------------------------------
-- 5. Using not exists, list the neighborhoods with no Active listings at all.
--    Expected: 1 row, Morningside.
--    Then write the same query with not in, and explain the risk in a comment.



-- ---------------------------------------------------------------------------
-- 6. A 2 stage CTE: compute per_room for Active listings, then return only
--    those under 1,000, cheapest first.
--    Expected: 14 rows, cheapest room is 905.



-- ---------------------------------------------------------------------------
-- 7. A 3 stage CTE producing one row per neighborhood: name, walk_score, count
--    of Active homes, cheapest room, average days on market.
--    All 12 neighborhoods must appear. Morningside must show 0 homes.



-- ---------------------------------------------------------------------------
-- 8. Create a temp table of Active homes with 3 or more bedrooms, including a
--    per_room column. Then run THREE queries against it IN THE SAME RUN:
--      a) a count                        Expected: 291
--      b) a group by city
--      c) the 5 cheapest rooms
--    Remember: Supabase starts a new session per Run. All of this is one Run.



-- ---------------------------------------------------------------------------
-- 9. Pick the right tool. For each, name which of
--    (scalar subquery / exists / not exists / CTE / temp table) you would use
--    and why, in a comment. Do NOT write the queries.
--
--    a. The percentage of Active homes above the market median.
--    b. Listing offices with at least one home over 90 days on market.
--    c. Neighborhoods with no Brightline station and no listings.
--    d. A 5 stage pipeline producing the final neighborhood cards.
--    e. An expensive join result you need to slice 6 different ways this
--       afternoon.



