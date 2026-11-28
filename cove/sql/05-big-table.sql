-- Week 2, day 4 only. A 200,000 row copy of the listings shape so EXPLAIN has
-- something to think about.
--
-- With 400 rows Postgres reads the whole table every time, because that is
-- genuinely faster than any index. You cannot learn indexing on 400 rows: the
-- planner correctly ignores every index you build and you learn the wrong
-- lesson. 200,000 rows is enough for the difference to be unmissable and small
-- enough to build in a few seconds.
--
-- Run this once, at the start of week 2 day 4. It is still synthetic.

begin;

drop table if exists public.listings_big;

create table public.listings_big (
    id            bigint      primary key,
    city          text        not null,
    hood          text,
    property_type text        not null,
    bedrooms      integer     not null,
    price         integer     not null,
    per_room      integer,
    days_on_market integer    not null,
    listed_date   date        not null,
    status        text        not null,
    latitude      numeric(9,6),
    longitude     numeric(9,6),
    listing_office text       not null,
    address       text        not null
);

select setseed(0.19);

-- Note the shape of this insert: the random draws happen in a CTE, one row per
-- generated number, and later stages read those columns. An earlier version of
-- this file put the draws in a lateral subquery, and Postgres evaluated it ONCE
-- and gave all 200,000 rows the same price. That is a real class of bug worth
-- knowing about: a random() that the planner can treat as constant is folded,
-- and you get a perfectly uniform dataset with no error to tell you.

insert into public.listings_big (
    id, city, hood, property_type, bedrooms, price, per_room,
    days_on_market, listed_date, status, latitude, longitude,
    listing_office, address
)
with base as (
    select
        g,
        random() as r1, random() as r2, random() as r3, random() as r4,
        random() as r5, random() as r6, random() as r7, random() as r8
    from generate_series(1, 200000) as g
),
shaped as (
    select
        g, r3, r4, r5, r6, r7, r8,
        case
            when r1 < 0.08 then 1
            when r1 < 0.26 then 2
            when r1 < 0.62 then 3
            when r1 < 0.88 then 4
            when r1 < 0.97 then 5
            else 6
        end as beds,
        case when r2 < 0.74 then 'House' when r2 < 0.96 then 'Townhome' else 'Villa' end as ptype
    from base
),
priced as (
    select
        s.*,
        (round((1250 + s.beds * 820 + (s.r3 - 0.5) * 900) / 25.0) * 25)::int as rent
    from shaped s
)
select
    g,
    (array['Miami','Hialeah','Hollywood','Coral Gables','Kendall','Doral','Homestead',
           'Aventura','Cutler Bay','Miami Gardens','Boca Raton','Brickell'])[1 + (g % 12)],
    case when r4 < 0.17
         then (array['coral-gables','coconut-grove','brickell','wynwood','mimo','little-havana',
                     'downtown','key-biscayne','south-miami','aventura','kendall'])[1 + floor(r5 * 11)::int]
    end,
    ptype,
    beds,
    rent,
    (rent / beds)::int,
    floor(power(r6, 2.0) * 180)::int,
    current_date - floor(power(r6, 2.0) * 180)::int,
    case when r7 < 0.91 then 'Active' else 'Inactive' end,
    round((25.40 + r8 * 0.95)::numeric, 6),
    round((-80.50 + r5 * 0.45)::numeric, 6),
    (array['Coldwell Banker Realty','Compass Florida','LoKation Real Estate','eXp Realty',
           'Keyes Company','Douglas Elliman','BHHS EWM Realty','Avanti Way',
           'United Realty Group','Cervera Real Estate'])[1 + floor(r7 * 10)::int],
    (100 + (g * 37) % 8900)::text || ' '
        || (array['SW','NW','SE','NE'])[1 + (g % 4)] || ' '
        || (1 + (g * 13) % 180)::text
        || (array[' St',' Ave',' Ter',' Ct',' Dr'])[1 + (g % 5)]
from priced;

commit;

-- No indexes yet, on purpose. You build them yourself in the lesson, and
-- measure before and after. Starting with indexes in place would hide the
-- entire point.

analyze public.listings_big;

select count(*) as rows_loaded from public.listings_big;
