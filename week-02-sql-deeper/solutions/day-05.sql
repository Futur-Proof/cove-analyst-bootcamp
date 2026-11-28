-- Week 2, Day 5 solutions

-- ---------------------------------------------------------------------------
-- 1. Describing the table.
select
    c.ordinal_position as pos,
    c.column_name,
    c.data_type,
    c.is_nullable,
    c.column_default,
    col_description('public.rental_listings'::regclass, c.ordinal_position) as comment
from information_schema.columns c
where c.table_schema = 'public'
  and c.table_name   = 'rental_listings'
order by c.ordinal_position;
-- 21 columns.

select conname, contype, pg_get_constraintdef(oid) as definition
from pg_constraint
where conrelid = 'public.rental_listings'::regclass
order by contype, conname;
-- contype: p = primary key, f = foreign key, c = check
--
-- In psql, "\d rental_listings" gives all of this in one go and is what you
-- would actually use day to day. The information_schema version is here
-- because it works anywhere, including the Supabase SQL editor, which has no
-- backslash commands.


-- ---------------------------------------------------------------------------
-- 2. The four failures.

-- a) Check constraint
insert into rental_listings (id, formatted_address, city, property_type, bedrooms, price)
values ('X1', 'a', 'b', 'Condo', 2, 2000);
-- ERROR:  new row for relation "rental_listings" violates check constraint
--         "rental_listings_property_type_check"
-- DETAIL:  Failing row contains (X1, a, b, FL, null, null, null, Condo, 2,
--          null, null, 2000, null, null, Active, null, null, null, null, ...).

-- b) Foreign key
insert into rental_listings (id, formatted_address, city, property_type, price, hood)
values ('X2', 'a', 'b', 'House', 3000, 'coral gables');
-- ERROR:  insert or update on table "rental_listings" violates foreign key
--         constraint "rental_listings_hood_fkey"
-- DETAIL:  Key (hood)=(coral gables) is not present in table "neighborhoods".

-- c) Not null
insert into rental_listings (id, formatted_address, city, property_type, bedrooms)
values ('X3', 'a', 'b', 'House', 3);
-- ERROR:  null value in column "price" of relation "rental_listings" violates
--         not-null constraint

-- d) Primary key
insert into rental_listings (id, formatted_address, city, property_type, bedrooms, price)
values ('RC-00001', 'a', 'b', 'House', 3, 3000);
-- ERROR:  duplicate key value violates unique constraint "rental_listings_pkey"
-- DETAIL:  Key (id)=(RC-00001) already exists.

-- Worth noticing about all 4: each one NAMES the constraint and most give you
-- the failing value. That is enough to debug without reproducing anything,
-- which is the argument for naming your constraints yourself. An unnamed check
-- becomes "rental_listings_check1" and in a file with 4 of them you will not
-- know which fired.
--
-- Also notice the (b) typo: 'coral gables' with a space instead of
-- 'coral-gables'. Without the foreign key that row would have been stored, the
-- join to neighborhoods would silently not match it, and the home would vanish
-- from every neighborhood figure with nothing to indicate why. One line of
-- schema prevents a class of bug that is extremely hard to find afterwards.


-- ---------------------------------------------------------------------------
-- 3. The 12 nullable columns.
select column_name, data_type
from information_schema.columns
where table_schema = 'public' and table_name = 'rental_listings'
  and is_nullable = 'YES'
order by ordinal_position;

-- zip_code, latitude, longitude, bedrooms, bathrooms, square_footage,
-- days_on_market, listed_date, hood, listing_office, mls_number, raw
--
-- GROUP A: nullable because the SOURCE may omit the field. RentCast does not
-- guarantee every field on every listing, and a loader that refused incomplete
-- rows would throw away real homes.
--
--   zip_code        A home with no zip is still a home at an address.
--   latitude        No coordinates means it cannot appear on the map, which is
--   longitude       a display limitation, not a reason to reject the listing.
--                   Fabricating 0,0 would put it in the Atlantic, and a map
--                   pin in the Gulf of Guinea is worse than no pin.
--   bathrooms       Missing from some listings. A default of 0 would be read
--                   as "a home with no bathroom", which is a different claim.
--   square_footage  Frequently absent. A 0 here would make price per square
--                   foot infinite and poison any average silently.
--   listing_office  Some listings are by owner. A placeholder like "Unknown"
--                   would appear in the outreach list as an office to call.
--   mls_number      Not every rental is on the MLS.
--   days_on_market  May be absent on a brand new listing.
--   listed_date     Same.
--   raw             Should always be present, but a loader bug should degrade
--                   to a row without the payload rather than lose the home.
--
-- GROUP B: nullable because UNKNOWN is a genuinely different answer.
--
--   bedrooms        THE important one. A default of 0 would mean
--                   price / bedrooms divides by zero (which you met in week 1
--                   day 1 and is why nullif exists), and it would silently
--                   enter "0 bedrooms" into the bedroom distribution, making
--                   the 74%-have-3-or-more figure wrong. NULL propagates
--                   correctly: per_room comes out NULL, the row is visibly
--                   excluded from price-per-room work, and nothing is
--                   fabricated.
--
--   hood            283 of 400 rows. These homes are NOT in "no neighborhood",
--                   they are outside the 11 Cove has mapped. A placeholder like
--                   'other' would turn an absence of editorial coverage into an
--                   apparent neighborhood with 283 homes and a median rent,
--                   which someone would then quote. NULL forces every
--                   neighborhood query to confront the gap, which is exactly
--                   the right outcome.
--
-- The general principle: a nullable column is a trap you accepted ON PURPOSE,
-- because the fabricated alternative was worse. Every NULL in this table is
-- there because a default would have been a lie.


-- ---------------------------------------------------------------------------
-- 4. A correct upsert, run twice.
select count(*) as before_count from rental_listings;   -- 400
select id, price, days_on_market, status, updated_at
from rental_listings where id = 'RC-00001';

insert into rental_listings (
    id, formatted_address, city, property_type, bedrooms, price,
    days_on_market, status
)
values ('RC-00001', 'ignored', 'Hialeah', 'House', 3, 4250, 12, 'Active')
on conflict (id) do update
set price          = excluded.price,
    days_on_market = excluded.days_on_market,
    status         = excluded.status,
    updated_at     = now();

-- Run it again, byte for byte identical.
insert into rental_listings (
    id, formatted_address, city, property_type, bedrooms, price,
    days_on_market, status
)
values ('RC-00001', 'ignored', 'Hialeah', 'House', 3, 4250, 12, 'Active')
on conflict (id) do update
set price          = excluded.price,
    days_on_market = excluded.days_on_market,
    status         = excluded.status,
    updated_at     = now();

select count(*) as after_count from rental_listings;    -- still 400

-- Restore.
update rental_listings set price = 4175, days_on_market = 76 where id = 'RC-00001';

-- Two runs, no duplicate, no error. That property is called IDEMPOTENCE: the
-- result of running the job once and running it five times is the same. It is
-- the difference between a pipeline you can retry without thinking and one you
-- have to reason about at 2am after a timeout.
--
-- The only thing that changed between the runs is updated_at, which is correct:
-- the row was touched, and now you can tell when.


-- ---------------------------------------------------------------------------
-- 5. The upsert that forgets a column.
select id, price, days_on_market from rental_listings where id = 'RC-00002';

insert into rental_listings (
    id, formatted_address, city, property_type, bedrooms, price, days_on_market, status
)
values ('RC-00002', 'x', 'Hollywood', 'House', 3, 4500, 999, 'Active')
on conflict (id) do update
set price      = excluded.price,     -- updated
    updated_at = now();              -- days_on_market is NOT listed

select id, price, days_on_market from rental_listings where id = 'RC-00002';
-- price is now 4500. days_on_market is UNCHANGED, not 999.

update rental_listings set price = 4025 where id = 'RC-00002';   -- restore

-- The value supplied in the insert was simply discarded, with no error and no
-- warning. The row looks updated (updated_at moved) and one of its columns is
-- silently frozen at whatever it was when the row was first created.
--
-- Why this is nasty: days_on_market would stay at its ORIGINAL value forever,
-- through every future pull, while updated_at kept moving. Every "homes sitting
-- past 45 days" query would be wrong, the pull log would say the load
-- succeeded, and there would be nothing in any error report.
--
-- How to catch it in production, cheapest first:
--
--   1. A post-load assertion in the loader. After the upsert, check that the
--      columns you intended to refresh actually match what you sent:
--        select count(*) from rental_listings
--        where updated_at > now() - interval '5 minutes'
--          and days_on_market is null;
--      More generally, compare a sample of rows against the payload you just
--      sent and fail the job on a mismatch.
--
--   2. A freshness query in the daily check. For each column you believe is
--      refreshed every pull, look at the distribution of how long since it
--      changed. A column that never changes while its neighbours do is the
--      signature of this bug.
--
--   3. Generate the upsert's column list from one place. If the insert column
--      list and the do-update set are both built from the same array of column
--      names in the loader, they cannot drift apart. This is the real fix and
--      week 3 day 5 builds it that way.
--
--   4. Review the upsert as a diff. The insert lists 8 columns and the update
--      sets 2. Any reviewer who counts will ask why, and that question is the
--      whole defence.


-- ---------------------------------------------------------------------------
-- 6. Both permission failures.

-- a) No grant: LOUD
set role anon;
select count(*) from public.rentcast_pulls;
-- ERROR:  permission denied for table rentcast_pulls
reset role;

-- b) Grant, RLS enabled, no policy: SILENT
grant select on public.quiz_responses to anon;
set role anon;
select count(*) from public.quiz_responses;   -- 0
reset role;
select count(*) from public.quiz_responses;   -- 260
revoke select on public.quiz_responses from anon;

-- The 2 line diagnostic:
--
--   -- Does the role have the grant at all?
--   select grantee, privilege_type from information_schema.role_table_grants
--   where table_name = 'quiz_responses';
--
--   -- Is RLS on, and is there a policy for this role?
--   select relname, relrowsecurity from pg_class where relname = 'quiz_responses';
--   select polname, polroles::regrole[], pg_get_expr(polqual, polrelid)
--   from pg_policy where polrelid = 'public.quiz_responses'::regclass;
--
-- How to read it:
--   no grant                     -> "permission denied". Grant select.
--   grant, RLS on, no policy     -> 0 rows, silently. Add a policy.
--   grant, RLS on, policy exists -> read the using clause. It is filtering.
--   grant, RLS off               -> everything visible. If that is a public
--                                   key, that is a security incident.
--
-- The silent case is the one that costs time, because zero rows is
-- indistinguishable from an empty table. It is also exactly why Cove's
-- rentcast_pulls "looks empty from the public API": that is security
-- functioning correctly, and the documentation says so to stop the next
-- analyst debugging a non-problem.
--
-- And the inverse failure, which is far worse: a table with a grant and RLS
-- OFF is fully readable by anyone holding the publishable key, which is in the
-- browser, which means the public. Checking relrowsecurity on every table that
-- anon can touch is a 10 second query and should be part of any review.


-- ---------------------------------------------------------------------------
-- 7. A materialized view, going stale and being refreshed.
create materialized view mv_per_room_by_beds as
select
    beds,
    count(*)                                              as homes,
    percentile_cont(0.5) within group (order by per_room)  as median_per_room
from homes_for_rent
group by beds;

create unique index mv_per_room_by_beds_beds_idx on mv_per_room_by_beds (beds);

select * from mv_per_room_by_beds order by beds;

-- Change the underlying data: take the 6 bedroom homes out of circulation.
update rental_listings set status = 'Inactive' where bedrooms = 6;

select * from mv_per_room_by_beds where beds = 6;
-- Still shows 16 homes. The materialized view does not know.

select beds, count(*) from homes_for_rent where beds = 6 group by beds;
-- 0 rows. The live view is correct.

refresh materialized view concurrently mv_per_room_by_beds;
select * from mv_per_room_by_beds where beds = 6;
-- 0 rows now. Current.

-- Restore and refresh.
update rental_listings set status = 'Active' where bedrooms = 6;
refresh materialized view concurrently mv_per_room_by_beds;

-- The unique index is not optional for "concurrently". Drop it and try:
--   ERROR: cannot refresh materialized view "..." concurrently
--   HINT:  Create a unique index with no WHERE clause on one or more columns.
--
-- And the non-concurrent form takes an ACCESS EXCLUSIVE lock, so every reader
-- blocks until it finishes. On a materialized view that backs a web page, a
-- 10 second refresh is a 10 second outage. The index exists so that the
-- refresh can be invisible.
--
-- For Cove this is the right tool for the neighborhood cards specifically:
-- a percentile over a join, changing at most twice a month when a pull lands,
-- read on every page view. One "refresh materialized view concurrently" line
-- at the end of the loader and the cards are both fast and never more stale
-- than the data itself.


-- ---------------------------------------------------------------------------
-- 8. The host form table.
create table public.room_listings (
    room_id         bigserial    primary key,
    submitted_at    timestamptz  not null default now(),

    -- Host identity. Email is the contact of record, so it is required.
    host_name       text         not null,
    host_email      text         not null,
    host_phone      text,

    -- Where the room is. Either it is in a home we already know about, or the
    -- host typed an address we have never seen. Both are legitimate, so both
    -- columns are nullable and a check enforces that at least one is present.
    listing_id      text         references public.rental_listings (id),
    address_text    text,
    hood            text         references public.neighborhoods (slug),

    -- The commercial terms. Rent is the point of the form, so it is required.
    monthly_rent    integer      not null,
    deposit         integer,
    available_from  date,
    min_stay_months integer,

    -- Trust. Defaults to false: a host is unverified until somebody has
    -- actually spoken to them.
    verified        boolean      not null default false,
    verified_at     timestamptz,
    verified_by     text,

    status          text         not null default 'pending',
    photo_urls      text[]       not null default '{}',
    notes           text,

    constraint room_listings_rent_positive
        check (monthly_rent > 0 and monthly_rent < 20000),
    constraint room_listings_deposit_sane
        check (deposit is null or (deposit >= 0 and deposit <= monthly_rent * 3)),
    constraint room_listings_status_check
        check (status in ('pending', 'verifying', 'live', 'rejected', 'rented')),
    constraint room_listings_email_shape
        check (host_email like '%_@_%._%'),
    constraint room_listings_has_a_location
        check (listing_id is not null or address_text is not null),
    constraint room_listings_verified_has_a_timestamp
        check ((verified = false) or (verified = true and verified_at is not null)),
    constraint room_listings_min_stay_sane
        check (min_stay_months is null or min_stay_months between 1 and 24)
);

comment on table  public.room_listings is 'Host submissions from the "List your room" form. One row per room offered. Supply side of the marketplace.';
comment on column public.room_listings.listing_id is 'FK to a known RentCast listing when the host''s home is already in our data. NULL when the host typed an address we have never seen, which is the common case for owner-occupied homes.';
comment on column public.room_listings.monthly_rent is 'Asking rent for THIS ROOM, per month, in whole dollars. Not the whole home. Compare against homes_for_rent.per_room, never against price.';
comment on column public.room_listings.verified is 'True only after a human has completed the verification call. Never set by the form.';
comment on column public.room_listings.photo_urls is 'Ordered list of photo URLs in Supabase Storage. Empty array, never NULL, so the site can iterate without a null check.';
comment on column public.room_listings.status is 'pending on submission, verifying during outreach, live once shown on the site, rejected or rented when it leaves.';

-- Justifications.
--
-- NULLABILITY
--   host_name, host_email NOT NULL: a submission with no way to contact the
--     host is worthless, so reject it at the door rather than storing lead
--     dust.
--   host_phone nullable: plenty of people will not give one, and demanding it
--     costs real submissions on the form that is Cove's main supply channel.
--   listing_id nullable: most hosts are owner-occupiers whose home has never
--     been listed for rent, so it is not in rental_listings at all. Making
--     this required would reject exactly the hosts Cove wants most.
--   address_text nullable: unnecessary when listing_id is set.
--   hood nullable: same reasoning as rental_listings.hood. The room may be
--     outside the mapped neighborhoods, and a placeholder would invent a
--     neighborhood.
--   monthly_rent NOT NULL: it is the single number the form exists to collect.
--   deposit, available_from, min_stay_months nullable: genuinely optional
--     terms. A 0 deposit and an unknown deposit are different facts.
--   verified_at, verified_by nullable: meaningless until verification happens.
--   photo_urls NOT NULL default '{}': an EMPTY ARRAY, not NULL. The site can
--     then write "for each photo" with no null check, and a missing-photo bug
--     cannot crash a card. This is the one place a default is better than NULL,
--     because "no photos" and "unknown photos" are not meaningfully different
--     here.
--
-- CHECKS
--   rent between 1 and 20000: catches a cents/dollars mix-up (a host typing
--     120000 for $1,200) and a fat-fingered 0. The upper bound is deliberately
--     generous: it is a typo guard, not a business rule, because a business
--     rule in a check constraint becomes a failed submission the day pricing
--     changes.
--   deposit <= rent * 3: Florida practice. Catches a deposit typed in the rent
--     field.
--   status in (...): the state machine, enforced. Prevents a typo creating a
--     phantom state that no code path handles, which is how rooms get stuck.
--   email like '%_@_%._%': a shape check, not validation. Real validation
--     needs a confirmation email. This only stops obvious garbage, and the
--     underscores matter: they require at least one character on each side.
--   has_a_location: the cross-column rule. Either a listing_id or an address,
--     never neither. A check constraint can see several columns at once, and
--     this is exactly what that is for. Neither column alone can be NOT NULL,
--     so the rule has to live here.
--   verified implies verified_at: stops "verified, but nobody knows when or by
--     whom", which is the kind of gap that matters when the thing being
--     verified is who lives in somebody's house.
--
-- WHAT IS DELIBERATELY NOT HERE
--   No photo table. text[] is right until photos need their own metadata
--     (caption, order, moderation state), at which point it becomes a child
--     table. Starting with the array is correct; pretending it will never
--     change is not.
--   No surrogate key on the host. If hosts get accounts, host identity moves
--     to its own table and this gets a host_id FK. That is a later migration,
--     and over-designing for it now would add a join to every query for a
--     feature that may not ship.


-- ---------------------------------------------------------------------------
-- 9. The data dictionary.
--
-- The deliverable is docs/data-dictionary.md, not SQL. Generate the skeleton
-- with this, then fill in the meaning, the source field and the gaps by hand.
-- The hand-written columns are the ones with value: a dictionary that only
-- restates the types is something the database already tells you.

select
    c.ordinal_position                                                    as pos,
    c.column_name                                                         as column,
    c.data_type                                                           as type,
    c.is_nullable                                                         as nullable,
    coalesce(col_description('public.rental_listings'::regclass, c.ordinal_position), '') as existing_comment
from information_schema.columns c
where c.table_schema = 'public' and c.table_name = 'rental_listings'
order by c.ordinal_position;

-- To find the source field for each column, look inside the payload:
select jsonb_pretty(raw) from rental_listings where id = 'RC-00001';

-- And to measure the gaps, for every nullable column:
select
    count(*)                                              as rows,
    count(*) - count(zip_code)                            as missing_zip,
    count(*) - count(latitude)                            as missing_coords,
    count(*) - count(bedrooms)                            as missing_beds,
    count(*) - count(bathrooms)                           as missing_baths,
    count(*) - count(square_footage)                      as missing_sqft,
    count(*) - count(days_on_market)                      as missing_dom,
    count(*) - count(hood)                                as missing_hood,
    count(*) - count(listing_office)                      as missing_office,
    count(*) - count(mls_number)                          as missing_mls
from rental_listings;
-- That single row is the most useful thing in the dictionary. It turns "this
-- column can be NULL" into "this column IS NULL 283 times out of 400", which
-- is the difference between a schema description and a warning.
--
-- The 3 paragraphs, in outline:
--
-- COLUMNS I WOULD NOT TRUST WITHOUT CHECKING
--   days_on_market, because it was computed by RentCast at pull time and goes
--   stale by one day per day. square_footage, because it is self-reported by
--   the listing agent and unverified. per_room, because it assumes every
--   bedroom is rentable and ignores room size, so a 6 bedroom house with 2 box
--   rooms shows the same per-room price as one with 6 good ones.
--
-- WHAT THE 283 UNTAGGED ROWS MEAN
--   Any figure grouped by neighborhood covers 117 of 400 listings, 29%. The
--   other 283 are not errors or missing data: they are homes outside the 11
--   neighborhoods Cove has chosen to map, in Homestead, Hialeah, Boca Raton and
--   elsewhere. So a neighborhood median is a statement about Cove's editorial
--   coverage, not about Miami. Production is worse at 1,201 of 7,199, 17%.
--   Every neighborhood number needs the population named in the same sentence.
--
-- WHICH COLUMNS GO STALE BETWEEN PULLS
--   days_on_market and status are frozen at pull time. With a 50 request
--   monthly quota and about 16 requests per full pull, there are at most 3 full
--   refreshes a month, so both can be up to 10 days out of date. price can
--   also move without us knowing. listed_date, address, bedrooms, bathrooms
--   and square_footage are properties of the home and do not drift. The
--   practical rule: compute anything time-related from listed_date, treat
--   status as "as of the last pull", and report the pull date alongside any
--   figure that depends on either.
