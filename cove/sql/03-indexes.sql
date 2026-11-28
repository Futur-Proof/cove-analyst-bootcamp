-- Indexes. Week 2 day 4 is where you learn why each of these exists and how to
-- prove it with EXPLAIN. Read them now, understand them then.

begin;

-- The /homes filter bar: neighborhood, then price, then price per room.
create index if not exists rental_listings_hood_idx        on public.rental_listings (hood);
create index if not exists rental_listings_price_idx       on public.rental_listings (price);
create index if not exists rental_listings_beds_price_idx  on public.rental_listings (bedrooms, price);

-- "Newest first" is the default sort, and nearly every page does it.
create index if not exists rental_listings_listed_date_idx on public.rental_listings (listed_date desc);

-- The map asks "which homes are inside the box I am looking at". Two columns,
-- one index, because a bounding box filters both at once.
create index if not exists rental_listings_lat_lng_idx     on public.rental_listings (latitude, longitude);

-- Partial index: the site only ever shows Active homes, so only index those.
-- Smaller index, same answer, and it is the single best trick in this file.
create index if not exists rental_listings_active_price_idx
    on public.rental_listings (price)
    where status = 'Active';

-- Searching inside the raw RentCast payload. GIN is the index type for jsonb.
create index if not exists rental_listings_raw_gin_idx      on public.rental_listings using gin (raw);

commit;
