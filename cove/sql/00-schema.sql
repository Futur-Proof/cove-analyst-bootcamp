-- Cove sandbox schema.
-- A faithful copy of the shape of Cove production, small enough to rebuild in a second.
-- Run order: 00-schema, 01-seed, 02-views, 03-indexes, 04-roles-and-rls.

begin;

drop view if exists public.homes_for_rent;
drop table if exists public.quiz_responses;
drop table if exists public.rentcast_pulls;
drop table if exists public.rental_listings;
drop table if exists public.neighborhoods;

-- The 11 neighborhoods Cove maps editorially. Everything else is untagged.
-- This is the table you will JOIN against all through week 1.
create table public.neighborhoods (
    slug            text primary key,
    name            text        not null,
    walk_score      integer     not null check (walk_score between 0 and 100),
    nightlife       integer     not null check (nightlife between 0 and 100),
    quiet           integer     not null check (quiet between 0 and 100),
    value           integer     not null check (value between 0 and 100),
    brightline      boolean     not null default false,
    blurb           text
);

comment on table  public.neighborhoods is 'Editorial neighborhood scores shown on /neighborhood. Not measured, not sourced.';
comment on column public.neighborhoods.walk_score is 'Editorial 0 to 100. Leads the finder ranking. Not the Walk Score (R) product.';
comment on column public.neighborhoods.brightline is 'True when a Brightline station is inside or adjacent to the neighborhood.';

-- One row per RentCast long-term rental listing.
create table public.rental_listings (
    id                text        primary key,
    formatted_address text        not null,
    city              text        not null,
    state             text        not null default 'FL',
    zip_code          text,
    latitude          numeric(9,6),
    longitude         numeric(9,6),
    property_type     text        not null,
    bedrooms          integer,
    bathrooms         numeric(3,1),
    square_footage    integer,
    price             integer     not null,
    days_on_market    integer,
    listed_date       date,
    status            text        not null default 'Active',
    hood              text        references public.neighborhoods (slug),
    listing_office    text,
    mls_number        text,
    raw               jsonb,
    created_at        timestamptz not null default now(),
    updated_at        timestamptz not null default now(),

    -- Cove only ever lists homes people can share a roof in. Enforced, not assumed.
    constraint rental_listings_property_type_check
        check (property_type in ('House', 'Townhome', 'Villa')),
    constraint rental_listings_status_check
        check (status in ('Active', 'Inactive')),
    constraint rental_listings_price_positive
        check (price > 0),
    constraint rental_listings_bedrooms_sane
        check (bedrooms is null or bedrooms between 0 and 12)
);

comment on table  public.rental_listings is 'Whole homes for rent from RentCast. One row per listing ID. Loaded by upsert, so a reload refreshes in place.';
comment on column public.rental_listings.id is 'The RentCast listing ID. Primary key, which is why reloading never duplicates a home.';
comment on column public.rental_listings.price is 'Asking rent for the WHOLE home, per month, in whole US dollars.';
comment on column public.rental_listings.hood is 'Cove neighborhood slug, or NULL when the home sits outside the 11 mapped neighborhoods. In production 5,998 of 7,199 rows are NULL here.';
comment on column public.rental_listings.raw is 'The complete RentCast record as returned. Keep it: the day a column looks wrong, the answer is in here.';

-- A log of every RentCast pull. Quota is about 50 requests a month, so this matters.
create table public.rentcast_pulls (
    pull_id      bigserial    primary key,
    pulled_at    timestamptz  not null default now(),
    endpoint     text         not null,
    params       jsonb,
    requests     integer      not null,
    rows_seen    integer      not null,
    rows_upserted integer     not null,
    notes        text
);

comment on table public.rentcast_pulls is 'Quota ledger. In production this table has no public policy, so it reads as empty through the anon key. That is row-level security, not a bug.';

-- Quiz answers. In production these arrive as Google Sheet rows. Here they are a table
-- so you can practise funnel and drop-off analysis in week 2.
create table public.quiz_responses (
    response_id   bigserial    primary key,
    submitted_at  timestamptz  not null,
    source        text         not null default 'quiz',
    last_question integer      not null check (last_question between 1 and 21),
    completed     boolean      not null,
    budget_max    integer,
    move_month    date,
    hood_shortlist text[],
    tidiness      integer check (tidiness between 1 and 5),
    social        integer check (social between 1 and 5),
    schedule      text,
    contact_ok    boolean      not null default false
);

comment on column public.quiz_responses.last_question is 'The highest question number reached. 21 means they reached the contact step.';
comment on column public.quiz_responses.completed is 'True only when the contact step was submitted with consent.';

commit;
