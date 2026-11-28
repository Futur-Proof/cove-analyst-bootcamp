-- Week 2, Day 1 exercises: window functions
-- Run against homes_for_rent (364 Active homes) unless told otherwise.
-- Expected answers are stated.

-- 1. Every home with its price, the average price for its bedroom count, and
--    the difference. Most over-priced-for-its-size first.
--    Expected: top row RC-00340, 1689 over.



-- 2. Rank homes within each neighborhood by per_room ascending, with a proper
--    tiebreaker. Return only the single cheapest room per neighborhood.
--    Expected: 11 rows.



-- 3. The 3 cheapest rooms in each neighborhood. Expected: 33 rows.



-- 4. Using rank(), find every home that is the most expensive in its
--    neighborhood.
--    In a comment: what changes if two homes tie, and which function would you
--    use if the requirement were "exactly one per neighborhood"?



-- 5. Ordered by listed_date then id, add the previous home's price and the
--    change. Then count how many homes were listed at a HIGHER price than the
--    home before them. Expected: 191



-- 6. Daily listing count and a running total, ordered by date.
--    The final running total must be 364.



-- 7. For each neighborhood, each home with its share of that neighborhood's
--    total rent, as a percentage. Percentages within one neighborhood must sum
--    to 100.



-- 8. The trap. Try to return only homes in the top 3 of their neighborhood
--    WITHOUT a CTE or subquery. Record the exact error text.
--    Then fix it, and in a comment explain the error using the execution order.



-- 9. Rewrite week 1 day 5 exercise 3 (homes above the average for their own
--    bedroom count) using a window function instead of a correlated subquery.
--    Expected: 149.
--    In a comment: which version would you ship, and why?



