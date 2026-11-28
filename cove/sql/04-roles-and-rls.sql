-- Roles and row-level security, the Supabase way, reproduced locally.
--
-- The point of this file: the browser holds a key that maps to a role, and the
-- database decides what that role can see. Production hides rentcast_pulls from
-- the public key this way, which is why the log "looks empty" through the API.

begin;

do $$
begin
    if not exists (select 1 from pg_roles where rolname = 'anon') then
        create role anon nologin;
    end if;
end
$$;

grant usage on schema public to anon;

-- anon reads listings and neighborhoods, and nothing else.
grant select on public.rental_listings to anon;
grant select on public.neighborhoods   to anon;
grant select on public.homes_for_rent  to anon;
grant select on public.neighborhood_stats to anon;

-- No grant at all on the pull log or the quiz table. anon cannot touch them.
revoke all on public.rentcast_pulls  from anon;
revoke all on public.quiz_responses  from anon;

alter table public.rental_listings enable row level security;
alter table public.rentcast_pulls  enable row level security;
alter table public.quiz_responses  enable row level security;

drop policy if exists listings_public_read on public.rental_listings;
create policy listings_public_read
    on public.rental_listings
    for select
    to anon
    using (status = 'Active');

-- rentcast_pulls and quiz_responses get RLS enabled and NO policy. With RLS on
-- and no policy, the answer is zero rows. Not an error, not a permission
-- message, just an empty result. Remember this the first time a table "loses"
-- its data.

commit;

-- Prove it to yourself:
--   set role anon;
--   select count(*) from public.rental_listings;   -- Active homes only
--   select count(*) from public.rentcast_pulls;    -- error or 0 rows, never 3
--   reset role;
