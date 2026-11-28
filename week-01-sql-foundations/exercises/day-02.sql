-- Week 1, Day 2 exercises: filtering, and what NULL does to every answer
--
-- Write your query under each question. Expected answers are stated.
-- Do not open solutions/day-02.sql until you have attempted all 8.

-- ---------------------------------------------------------------------------
-- 1. How many Active listings are houses with 4 or more bedrooms?
--    Expected: 108



-- ---------------------------------------------------------------------------
-- 2. How many listings are priced from 3,000 to 4,000?
--    Write it twice: once with "between 3000 and 4000", once with
--    ">= 3000 and < 4000". Expected: 134 and 131.
--    In a comment: explain the difference and how many homes sit on the boundary.



-- ---------------------------------------------------------------------------
-- 3. Count the listings that are NOT townhomes, counting a NULL property_type
--    as not-a-townhome. Expected: 304
--    In a comment: how did you confirm property_type is never NULL here, and
--    which operator would you use if it could be?



-- ---------------------------------------------------------------------------
-- 4. Return id, city, price and hood for Active 3 bedroom homes under 4,000 in
--    any of coral-gables, coconut-grove or south-miami. Cheapest first.
--    Expected: 3 rows, all South Miami, cheapest is RC-00147 at 3675.



-- ---------------------------------------------------------------------------
-- 5. Count addresses containing "ter" three ways:
--      like '%ter%'    Expected: 0
--      like '%Ter%'    Expected: 80
--      ilike '%ter%'   Expected: 80
--    In a comment: explain the first result, and explain why ilike '%ter%'
--    would be a bad filter on a table of 7 million addresses even though it is
--    correct here.



-- ---------------------------------------------------------------------------
-- 6. Produce a 2 row result labelling every listing as 'tagged' or 'untagged',
--    with a count of each. The two counts MUST add up to 400.
--    Expected: untagged 283, tagged 117



-- ---------------------------------------------------------------------------
-- 7. Count Active listings on the market longer than 45 days, two ways:
--      a) using days_on_market
--      b) using listed_date against current_date
--    Expected: both give 181 here.
--    In a comment: why do they agree in this sandbox but are not guaranteed to
--    agree in production, and which one would you publish?



-- ---------------------------------------------------------------------------
-- 8. The one that catches everyone.
--    Return every listing whose hood is not 'kendall' and not 'mimo', such that
--    your count plus the "in ('kendall','mimo')" count of 26 equals 400.
--    Expected: 374



