-- Week 2, Day 3 exercises: dates, time on market, and a forecast
-- Run against homes_for_rent.

-- 1. First and last listed_date, and the span in days.
--    Expected: 2026-06-02 to 2026-11-28, 179 days



-- 2. Monthly listing counts, chronologically.
--    Then write it again grouping by to_char(listed_date,'Mon YYYY') and
--    explain in a comment why the second version is unusable.



-- 3. Weekly listing counts on a gap-filled spine, from the first listing to
--    the current week, with zeros where there is no data. Expected: 26 rows



-- 4. Add a 4 week moving average to exercise 3, plus a column showing how many
--    weeks each average is actually based on.
--    In a comment: what do you do with the first 3 rows?



-- 5. In one row: median days_on_market, mean days_on_market, and the median
--    computed from listed_date instead. Expected: 42, 62, 42
--    In a comment: why do the two medians agree here but not in production,
--    and which would you publish?



-- 6. "Rooms added this week", three ways:
--      a) calendar week starting Monday          Expected: 74
--      b) trailing 7 days including today        Expected: 86
--      c) trailing 7 days ending yesterday       Expected: 61
--    In a comment: which goes on the homepage, and why?



-- 7. The age distribution of current stock: 6 buckets from 0 to 180 days, with
--    the youngest and oldest age in each bucket.



-- 8. The regression on weekly counts, excluding the partial current week.
--    Report the slope (as change per week) and the R squared.



-- 9. The real deliverable. In a comment, write the paragraph you would send in
--    reply to "can you chart our listing growth over the last 6 months?".
--    It must: give them something real, explain why the obvious chart would
--    mislead, name the bias, and say exactly what the business would need to
--    start recording to answer the question properly.



