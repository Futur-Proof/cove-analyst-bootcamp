-- The public read surface. The website never queries rental_listings directly.

begin;

create or replace view public.homes_for_rent as
select
    l.id,
    l.formatted_address,
    l.city,
    l.zip_code,
    l.latitude,
    l.longitude,
    l.property_type,
    l.bedrooms            as beds,
    l.bathrooms           as baths,
    l.square_footage      as sqft,
    l.price,
    -- Price per room is the number Cove is actually about. NULLIF guards the
    -- divide-by-zero on a studio: 0 bedrooms gives NULL, not an error.
    round(l.price::numeric / nullif(l.bedrooms, 0), 0) as per_room,
    l.days_on_market,
    l.listed_date,
    l.hood,
    n.name                as hood_name,
    n.walk_score,
    l.listing_office,
    l.mls_number
from public.rental_listings l
left join public.neighborhoods n on n.slug = l.hood
where l.status = 'Active'
order by l.listed_date desc nulls last;

comment on view public.homes_for_rent is
    'Public read surface for /homes. Active listings only, public columns only, newest first. per_room is derived here, never stored.';

-- A second view for the neighborhood cards you build in week 4.
create or replace view public.neighborhood_stats as
select
    n.slug,
    n.name,
    n.walk_score,
    n.brightline,
    count(h.id)                                                   as homes,
    count(*) filter (where h.beds >= 3)                           as homes_3plus,
    percentile_cont(0.5) within group (order by h.price)          as median_price,
    percentile_cont(0.5) within group (order by h.per_room)       as median_per_room,
    min(h.per_room)                                               as min_per_room,
    percentile_cont(0.5) within group (order by h.days_on_market) as median_days_on_market
from public.neighborhoods n
left join public.homes_for_rent h on h.hood = n.slug
group by n.slug, n.name, n.walk_score, n.brightline;

comment on view public.neighborhood_stats is
    'Counts and medians per mapped neighborhood. Covers TAGGED homes only. Untagged homes are not in any row here.';

commit;
