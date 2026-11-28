-- Week 1, Day 4 exercises: joins
-- Expected answers are stated. Do not open the solutions until you have tried all 9.

-- ---------------------------------------------------------------------------
-- 1. Join rental_listings to neighborhoods with an inner join and count rows.
--    Then do it with a left join and count again. Expected: 117 and 400.
--    In a comment: exactly which rows did the inner join drop, and why?



-- ---------------------------------------------------------------------------
-- 2. Return id, city, price, neighborhood name and walk_score for the 10 Active
--    homes in the most walkable neighborhoods, most walkable first.
--    Do NOT lose homes that have no neighborhood.



-- ---------------------------------------------------------------------------
-- 3. The neighborhood card data: one row per neighborhood with name, walk_score
--    and the count of Active homes.
--    All 12 neighborhoods must appear. Morningside must show 0.



-- ---------------------------------------------------------------------------
-- 4. Now write the BROKEN version on purpose: same query but with
--    "where l.status = 'Active'" instead of putting it in the on clause.
--    Count the rows. Expected: 11.
--    In a comment: what happened to Morningside, step by step?



-- ---------------------------------------------------------------------------
-- 5. Which neighborhoods have fewer than 8 Active homes? Use the correct join.
--    Expected: 3 rows. Morningside 0, Aventura 5, Coconut Grove 6.



-- ---------------------------------------------------------------------------
-- 6. How many ACTIVE listings carry no neighborhood tag?
--    Answer it with an anti-join, not with "where hood is null".
--    Expected: 257



-- ---------------------------------------------------------------------------
-- 7. For each neighborhood with a walk_score of 70 or more: the count of Active
--    homes and the average price.
--    Think carefully about where the walk_score condition goes, and why.



-- ---------------------------------------------------------------------------
-- 8. Row multiplication. Write a cross join between neighborhoods and
--    rentcast_pulls and count the result. Expected: 36
--    In a comment: why is a cross join almost always a bug, and what does an
--    unexpected row count after a NORMAL join tell you?



-- ---------------------------------------------------------------------------
-- 9. Reconcile. One query returning 3 numbers: total listings, listings that
--    match a neighborhood, listings that do not.
--    The second and third must add up to the first.
--    Expected: 400, 117, 283



