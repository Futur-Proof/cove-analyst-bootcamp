-- Week 1, Day 1 exercises: reading a table
--
-- Write your query under each question. Run it in the Supabase SQL editor.
-- The expected answer is stated so you can check yourself without help.
-- Do not open solutions/day-01.sql until you have attempted all 7.

-- ---------------------------------------------------------------------------
-- 1. List every distinct city, alphabetically.
--    Expected: 18 rows, the first is Aventura.



-- ---------------------------------------------------------------------------
-- 2. Return id, formatted_address and price for the 3 cheapest listings,
--    cheapest first.
--    Expected: RC-00017 at 1675, then RC-00341 at 1700, then RC-00295 at 1725.



-- ---------------------------------------------------------------------------
-- 3. Return id, bedrooms, bathrooms and price for the 10 homes with the most
--    bedrooms. Break ties by price, highest first.
--    Expected: first row is RC-00168, 6 beds, 3.0 baths, 7375.



-- ---------------------------------------------------------------------------
-- 4. Add a column called annual_rent holding the yearly cost of each home.
--    Show the 5 highest.
--    Expected: the top value is 88500.



-- ---------------------------------------------------------------------------
-- 5. Add a correctly calculated per_room column (price divided by bedrooms,
--    rounded to a whole number, guarded against division by zero) and return
--    the 5 homes with the LOWEST price per room.
--    Expected: the cheapest room is 905.
--    Two traps here. Both were covered in the Concepts block.



-- ---------------------------------------------------------------------------
-- 6. In one query, how many distinct listing_office values are there, and how
--    many distinct zip_code values?
--    Expected: 10 offices, 199 zip codes.



-- ---------------------------------------------------------------------------
-- 7. Using limit and offset, return rows 11 to 20 of all listings ordered by
--    listed_date descending.
--    Then, in a comment, explain why this is unreliable as a stable "page 2"
--    and what you would add to the query to fix it.



