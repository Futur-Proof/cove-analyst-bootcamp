-- Week 1, Day 3 exercises: aggregates and group by
-- Expected answers are stated. Do not open the solutions until you have tried all 9.

-- ---------------------------------------------------------------------------
-- 1. For each property_type: count, average price rounded, cheapest, dearest.
--    Expected: House 289 / 4032 / 1700 / 7375



-- ---------------------------------------------------------------------------
-- 2. For each bedroom count: homes and average price, ordered by bedrooms.
--    Expected: 3 beds = 150 homes, avg 3852



-- ---------------------------------------------------------------------------
-- 3. In ONE row: total listings, how many have a hood, how many distinct hoods.
--    Expected: 400, 117, 11



-- ---------------------------------------------------------------------------
-- 4. Using filter, in ONE row: all homes, Active homes, Active homes with 3+
--    bedrooms, Active homes over 45 days on market.
--    Expected: 400, 364, 291, 181



-- ---------------------------------------------------------------------------
-- 5. Every city with at least 20 listings: city, count, average price.
--    Dearest first. Expected: 7 rows, Hollywood first at 4033.



-- ---------------------------------------------------------------------------
-- 6. Group by hood using coalesce so untagged homes get their own labelled row.
--    Count and average price, largest group first.
--    Expected: untagged 283 / 3875



-- ---------------------------------------------------------------------------
-- 7. Total monthly rent across all Active listings. Expected: 1505225
--    In a comment: why is this number close to meaningless, and what would you
--    report instead?



-- ---------------------------------------------------------------------------
-- 8. The outreach list. For each listing office with 20 or more ACTIVE homes:
--    office, home count, count over 45 days on market, percent stale as a
--    whole number, average price. Most stale first.
--    Expected: 10 rows, Keyes Company first at 64 percent.
--    Watch the integer division.



-- ---------------------------------------------------------------------------
-- 9. The trap. For each property_type, the average days_on_market AND the
--    count of homes that average is based on.
--    In a comment: what would you have to check before publishing this in
--    production, where the column can be NULL?



