-- Week 2, Day 2 exercises: medians, percentiles, distributions
-- Run against homes_for_rent (364 Active homes).

-- 1. In one row: mean, median and mode of price, plus mean minus median.
--    Expected: 4135 / 4075 / 3475



-- 2. The full 6 number distribution of per_room: count, min, q1, median, q3,
--    max. Then write the one-sentence plain-English reading in a comment.
--    Expected: 364 / 905 / 1113 / 1225 / 1375 / 3175



-- 3. p10 and p90 of per_room. Expected: 1044 and 1650
--    Then count how many homes are above p90. Expected: 36
--    In a comment: why is it 36 and not 36.4?



-- 4. Median per_room by neighborhood with a count, for neighborhoods with 8 or
--    more Active homes. Cheapest first.
--    Expected: 9 rows, Kendall first at 983



-- 5. Add the mean and a mean-minus-median column to exercise 4.
--    Which neighborhood has the biggest gap, and what does that say about its
--    listings? Expected: Brickell, +209



-- 6. Median per_room by bedroom count.
--    Expected: 6 rows, 2075 down to 1015
--    In a comment: the sentence you would put in front of the owner.



-- 7. A histogram of price from 2,000 to 6,000 in 8 buckets.
--    Expected: 10 buckets, not 8. Bucket 0 holds 7 homes, bucket 9 holds 23.
--    In a comment: why did you check both ends?



-- 8. Using a CTE and a join, the 10 rooms furthest BELOW their own
--    neighborhood's median, excluding neighborhoods with fewer than 8 homes.



-- 9. The judgement call. Write median per_room by neighborhood twice: with no
--    minimum group size, and with a floor of 8.
--    In a comment: state your floor, justify it, say what goes on the card for
--    a suppressed neighborhood, and write the full provenance sentence you
--    would send with the figures.



