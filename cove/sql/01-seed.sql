-- Cove sandbox seed. 400 synthetic listings shaped like the real 7,199.
-- Deterministic: setseed means you and everyone else get the same 400 rows,
-- so a solution file can quote an exact answer.
-- SYNTHETIC DATA ONLY. No real address, owner or listing is in here.

begin;

truncate public.quiz_responses, public.rentcast_pulls, public.rental_listings, public.neighborhoods;

insert into public.neighborhoods (slug, name, walk_score, nightlife, quiet, value, brightline, blurb) values
  ('coral-gables',  'Coral Gables',  72, 45, 78, 48, false, 'Banyan streets, Mediterranean houses, the quietest of the close-in options.'),
  ('coconut-grove', 'Coconut Grove', 78, 62, 70, 52, false, 'Sailing, shade and a village centre. The most walkable house neighborhood.'),
  ('brickell',      'Brickell',      92, 88, 30, 35, true,  'Towers and transit. Almost no houses, which is why Cove has little here.'),
  ('wynwood',       'Wynwood',       80, 95, 25, 44, false, 'Murals and late nights. Warehouses turning into homes.'),
  ('mimo',          'MiMo',          68, 58, 62, 71, false, 'Mid-century motels on Biscayne. The best value per bedroom in the set.'),
  ('little-havana', 'Little Havana', 76, 66, 48, 82, false, 'Ventanitas, small houses, the cheapest rooms Cove can list.'),
  ('downtown',      'Downtown',      88, 72, 28, 40, true,  'Brightline, the arena and the river. Thin on shareable homes.'),
  ('key-biscayne',  'Key Biscayne',  44, 22, 92, 18, false, 'An island with a causeway toll. Expensive, calm, car dependent.'),
  ('south-miami',   'South Miami',   70, 38, 80, 62, false, 'Hospital adjacent, family houses, easy for shift workers.'),
  ('aventura',      'Aventura',      62, 40, 72, 55, true,  'North county, mall anchored, lots of 3 and 4 bedroom houses.'),
  ('kendall',       'Kendall',       48, 30, 84, 88, false, 'Suburban, the largest supply of big houses and the lowest price per room.'),
  -- Newly mapped, no listings tagged to it yet. This row is deliberate: it is
  -- the only way to learn what a LEFT JOIN is for, and it is realistic. A
  -- neighborhood gets added to the map before supply shows up in it.
  ('morningside',   'Morningside',   64, 34, 86, 58, false, 'Just mapped. Historic houses off Biscayne, no listings tagged to it yet.');

-- 400 listings. ~30% carry a Cove neighborhood tag, mirroring production where
-- 1,201 of 7,199 are tagged and 5,998 are not.
select setseed(0.42);

insert into public.rental_listings (
    id, formatted_address, city, state, zip_code, latitude, longitude,
    property_type, bedrooms, bathrooms, square_footage, price,
    days_on_market, listed_date, status, hood, listing_office, mls_number, raw
)
with base as (
    select
        n,
        random() as r1, random() as r2, random() as r3, random() as r4,
        random() as r5, random() as r6, random() as r7, random() as r8
    from generate_series(1, 400) as g(n)
),
shaped as (
    select
        n,
        -- 74% of homes have 3 or more bedrooms, as in production
        case
            when r1 < 0.08 then 1
            when r1 < 0.26 then 2
            when r1 < 0.62 then 3
            when r1 < 0.88 then 4
            when r1 < 0.97 then 5
            else 6
        end as beds,
        case when r2 < 0.74 then 'House' when r2 < 0.96 then 'Townhome' else 'Villa' end as ptype,
        case
            when r3 < 0.30 then (array['coral-gables','coconut-grove','mimo','little-havana',
                                       'south-miami','kendall','aventura','wynwood',
                                       'downtown','brickell','key-biscayne'])[1 + floor(r4 * 11)::int]
            else null
        end as hood_slug,
        r5, r6, r7, r8
    from base
),
priced as (
    select
        s.*,
        -- rent scales with bedrooms, then shifts by neighborhood value score
        round((
            1250
            + beds * 820
            + (r5 - 0.5) * 900
            + case
                  when hood_slug in ('key-biscayne','coral-gables','coconut-grove') then 1400
                  when hood_slug in ('brickell','downtown','wynwood') then 700
                  when hood_slug in ('mimo','south-miami','aventura') then 150
                  when hood_slug in ('little-havana','kendall') then -450
                  else 0
              end
        ) / 25.0) * 25 as rent
    from shaped s
)
select
    'RC-' || lpad(n::text, 5, '0'),
    (100 + (n * 37) % 8900)::text || ' '
        || (array['SW','NW','SE','NE'])[1 + (n % 4)] || ' '
        || (1 + (n * 13) % 180)::text
        || (array[' St',' Ave',' Ter',' Ct',' Dr'])[1 + (n % 5)]
        || ', ' || coalesce(nb.name, (array['Homestead','Hialeah','Hollywood','Boca Raton',
                                            'Cutler Bay','Doral','Miami Gardens'])[1 + (n % 7)])
        || ', FL',
    coalesce(nb.name, (array['Homestead','Hialeah','Hollywood','Boca Raton',
                             'Cutler Bay','Doral','Miami Gardens'])[1 + (n % 7)]),
    'FL',
    (33000 + (n * 17) % 199)::text,
    round((25.55 + r6 * 0.72)::numeric, 6),
    round((-80.42 + r7 * 0.34)::numeric, 6),
    ptype,
    beds,
    (case when beds = 1 then 1.0 when beds <= 3 then 2.0 when beds = 4 then 2.5 else 3.0 end)::numeric
        + case when r8 < 0.25 then 0.5 else 0 end,
    (620 + beds * 390 + round(r5 * 500))::int,
    rent::int,
    floor(power(r6, 2.0) * 180)::int,
    current_date - (floor(power(r6, 2.0) * 180)::int),
    case when r8 < 0.91 then 'Active' else 'Inactive' end,
    hood_slug,
    (array['Coldwell Banker Realty','Compass Florida','LoKation Real Estate','eXp Realty',
           'Keyes Company','Douglas Elliman','BHHS EWM Realty','Avanti Way',
           'United Realty Group','Cervera Real Estate'])[1 + floor(r5 * 10)::int],
    'A' || (11000000 + n * 491)::text,
    jsonb_build_object(
        'id', 'RC-' || lpad(n::text, 5, '0'),
        'propertyType', ptype,
        'bedrooms', beds,
        'price', rent::int,
        'hoa', case when r8 < 0.3 then jsonb_build_object('fee', round(r8 * 400)) else null end,
        'photos', '[]'::jsonb,
        'source', 'synthetic-sandbox'
    )
from priced p
left join public.neighborhoods nb on nb.slug = p.hood_slug;

-- Three pull log entries. Note the quota arithmetic: a full pull is about 16 requests.
insert into public.rentcast_pulls (pulled_at, endpoint, params, requests, rows_seen, rows_upserted, notes) values
  (now() - interval '21 days', '/v1/listings/rental/long-term',
   '{"propertyType":"Townhome","limit":500}', 2, 612, 612, 'townhomes first, as always'),
  (now() - interval '21 days', '/v1/listings/rental/long-term',
   '{"propertyType":"House","limit":500}', 14, 6587, 6587, 'full house sweep'),
  (now() - interval '3 days',  '/v1/listings/rental/long-term',
   '{"propertyType":"House","limit":500,"city":"Coral Gables"}', 2, 141, 141, 'top-up for the Gables cards');

-- 260 quiz responses with a realistic drop-off curve. Week 2 funnel practice.
select setseed(0.77);

insert into public.quiz_responses (
    submitted_at, source, last_question, completed, budget_max, move_month,
    hood_shortlist, tidiness, social, schedule, contact_ok
)
select
    now() - (random() * interval '60 days'),
    case when random() < 0.78 then 'quiz' else 'finder' end,
    q,
    q = 21 and random() < 0.72,
    (array[1000,1200,1400,1600,1800,2200,3000])[1 + floor(random() * 7)::int],
    (date_trunc('month', current_date) + (floor(random() * 5)::int || ' months')::interval)::date,
    case
        when q < 9 then null
        else (case floor(random() * 4)::int
                  when 0 then array['coral-gables','mimo']
                  when 1 then array['coconut-grove']
                  when 2 then array['kendall','south-miami','little-havana']
                  else        array['brickell','downtown']
              end)
    end,
    case when q >= 5  then 1 + floor(random() * 5)::int end,
    case when q >= 7  then 1 + floor(random() * 5)::int end,
    case when q >= 11 then (array['9 to 5','night shift','rotating','remote'])[1 + floor(random() * 4)::int] end,
    q = 21 and random() < 0.72
from (
    select
        -- the curve: most leave early, a core finishes
        case
            when r < 0.18 then 1 + floor(r * 16)::int
            when r < 0.42 then 4  + floor(r * 10)::int
            when r < 0.66 then 9  + floor(r *  8)::int
            when r < 0.84 then 14 + floor(r *  5)::int
            else 21
        end as q
    from (select random() as r from generate_series(1, 260)) s
) t;

commit;

-- Sanity check. Expect 12 neighborhoods, 400 listings, 3 pulls, 260 responses.
-- 11 of the 12 neighborhoods have listings. Morningside has none, on purpose.
select 'neighborhoods' as t, count(*) from public.neighborhoods
union all select 'rental_listings', count(*) from public.rental_listings
union all select 'rentcast_pulls', count(*) from public.rentcast_pulls
union all select 'quiz_responses', count(*) from public.quiz_responses;
