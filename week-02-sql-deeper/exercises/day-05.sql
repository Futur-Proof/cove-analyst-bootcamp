-- Week 2, Day 5 exercises: schema design, views, materialized views, RLS, upsert
-- Runs against the 400 row sandbox, not listings_big.

-- ---------------------------------------------------------------------------
-- 1. A full description of rental_listings: every column with its type and
--    nullability, and every constraint with its definition.
--    Use information_schema.columns and pg_constraint.



-- ---------------------------------------------------------------------------
-- 2. Trigger all FOUR failures and record the exact error text for each:
--      a) the property_type check constraint
--      b) the hood foreign key
--      c) a not null violation
--      d) the primary key
--    Paste the real error messages as comments.



-- ---------------------------------------------------------------------------
-- 3. List the nullable columns in rental_listings. There are 12.
--    For each, say in a comment why it is nullable rather than not null, and
--    what a fabricated default would have broken.
--    Group them: nullable because the SOURCE may omit the field, versus
--    nullable because "unknown" is genuinely different from any substitute.



-- ---------------------------------------------------------------------------
-- 4. An upsert that refreshes price, days_on_market, status and updated_at for
--    one listing and leaves everything else alone.
--    Run it twice. Prove the row count did not change.



-- ---------------------------------------------------------------------------
-- 5. An upsert that INCORRECTLY omits days_on_market from its do update set.
--    Run it with a changed value and show the stale value survives.
--    In a comment: how would you catch this in production?



-- ---------------------------------------------------------------------------
-- 6. Demonstrate BOTH permission failures:
--      a) permission denied for table
--      b) silent zero rows
--    Record both. In a comment: the 2 line diagnostic you would use to tell
--    them apart.



-- ---------------------------------------------------------------------------
-- 7. A materialized view of median price per room by bedroom count, with a
--    unique index. Then: change the underlying data, show the view is stale,
--    refresh it concurrently, show it is current.



-- ---------------------------------------------------------------------------
-- 8. Design the table for the "List your room" host form, which does not exist
--    yet. It needs:
--      - a host name and email
--      - a link to the home the room is in
--      - the room's monthly rent
--      - whether the host has been verified
--      - when it was submitted
--      - photo URLs
--    Write the create table with types, nullability, keys, constraints and
--    comments. In a comment: justify every nullability decision and every check.



-- ---------------------------------------------------------------------------
-- 9. THE WEEK 2 DELIVERABLE.
--    Write docs/data-dictionary.md: one row per column of rental_listings (21
--    of them) with the column name, type, nullable, plain-words meaning, its
--    source field in the RentCast payload (look inside the raw column), and
--    its known gaps.
--
--    Then 3 paragraphs:
--      - which columns you would not trust without checking, and why
--      - what the 283 untagged rows mean for any neighborhood figure
--      - which columns go stale between pulls



