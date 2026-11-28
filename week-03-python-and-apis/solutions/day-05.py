"""Week 3, Day 5 solution: the loader.

The same file as cove/scripts/load_listings.py, which is the reference
implementation. Write your own first; read this afterwards to compare.

What it does, in order:
  1. refuses to start if the request budget cannot cover the plan
  2. pages the API with a hard request guard
  3. rejects records the database would reject anyway, and counts why
  4. upserts on the primary key, so running it twice changes nothing
  5. writes one row to rentcast_pulls recording what happened

Run it:
    python cove/scripts/load_listings.py --dry-run
    python cove/scripts/load_listings.py

Environment (from .env, which is git-ignored):
    COVE_LOCAL_DB_URL   postgresql://localhost:5432/cove_local
    RENTCAST_API_KEY    optional. Omit it to use the local stand-in.
"""

import argparse
import json
import os
import pathlib
import sys
import time
from collections import Counter

import psycopg
from psycopg.types.json import Jsonb

# The fake API lives in cove/scripts/, two levels up from this solutions folder.
ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(ROOT / "cove" / "scripts"))

import fake_rentcast as api        # noqa: E402  the local stand-in

PATH = "/v1/listings/rental/long-term"
VALID_PROPERTY_TYPES = ("House", "Townhome", "Villa")

PAGE_SIZE = 100
PLANNED_REQUESTS = 6          # pages, plus an empty final page, plus retries
MAX_ATTEMPTS = 3

# The columns the loader OWNS. Anything not in this list is never written, and
# that is deliberate: `hood` is assigned editorially by Cove, so a loader that
# set it would erase every neighborhood tag on every pull.
COLUMNS = [
    "id", "formatted_address", "city", "state", "zip_code",
    "latitude", "longitude", "property_type", "bedrooms", "bathrooms",
    "square_footage", "price", "days_on_market", "listed_date",
    "status", "listing_office", "mls_number", "raw",
]

# Columns refreshed when a row already exists. `id` is the conflict key, so it
# is excluded. Deriving this list from COLUMNS means the insert and the update
# can never drift apart, which is the bug week 2 day 5 exercise 5 demonstrated.
UPDATE_COLUMNS = [c for c in COLUMNS if c != "id"]


# ---------------------------------------------------------------------------
# Reading

def check_budget(planned):
    """Refuse to start when the month's remaining quota cannot cover the plan."""
    usage = api.usage()
    if usage["remaining"] < planned:
        raise SystemExit(
            f"need {planned} requests, only {usage['remaining']} left of "
            f"{usage['limit']} this month. Not starting."
        )
    return usage


def get_with_retry(params, headers, max_attempts=MAX_ATTEMPTS, sleep=time.sleep):
    """GET with retries for 429 and 5xx only. Never retries another 4xx."""
    resp = None
    for attempt in range(1, max_attempts + 1):
        resp = api.get(PATH, params=params, headers=headers)

        if resp.status_code == 200:
            return resp
        if resp.status_code == 429:
            wait = int(resp.headers.get("Retry-After", 2)) * attempt
            print(f"  429 on attempt {attempt}/{max_attempts}, waiting {wait}s")
            sleep(wait)
            continue
        if resp.status_code >= 500:
            wait = 2 ** attempt
            print(f"  {resp.status_code} on attempt {attempt}/{max_attempts}, "
                  f"waiting {wait}s")
            sleep(wait)
            continue
        return resp        # another 4xx: permanent, stop now
    return resp


def fetch_all(key, page_size=PAGE_SIZE, max_requests=PLANNED_REQUESTS):
    """Every record, paging until a short page. Returns (rows, requests_made)."""
    headers = {"X-Api-Key": key}
    rows, offset, made = [], 0, 0

    while True:
        if made >= max_requests:
            raise SystemExit(
                f"budget guard: stopped after {max_requests} requests with "
                f"{len(rows)} rows at offset {offset}"
            )

        resp = get_with_retry({"limit": page_size, "offset": offset}, headers)
        made += 1

        if resp.status_code != 200:
            raise SystemExit(f"HTTP {resp.status_code} at offset {offset}: "
                             f"{resp.text[:160]}")

        page = resp.json()
        rows.extend(page)
        print(f"  offset {offset:>5}: {len(page):>3} records "
              f"(running total {len(rows)})")

        if len(page) < page_size:
            break
        offset += page_size

    return rows, made


# ---------------------------------------------------------------------------
# Cleaning

def reject_reason(raw):
    """Why this record cannot be loaded, or None.

    Every reason mirrors a constraint the database enforces. Rejecting here
    means the pull reports "10 condos skipped" instead of aborting the whole
    transaction on a failed insert.
    """
    if not raw.get("id"):
        return "no id"
    if raw.get("price") is None:
        return "no price"
    if raw["price"] <= 0:
        return "price not positive"
    ptype = raw.get("propertyType")
    if ptype not in VALID_PROPERTY_TYPES:
        return f"property type {ptype}"
    return None


def _text(value):
    """Strip a text field. An empty result becomes None, not ''."""
    if value is None:
        return None
    cleaned = str(value).strip()
    return cleaned or None


def clean_record(raw):
    """One API record -> one row dict keyed by database column name."""
    return {
        "id": raw["id"],
        "formatted_address": _text(raw.get("formattedAddress")),
        "city": _text(raw.get("city")),
        "state": _text(raw.get("state")) or "FL",
        "zip_code": _text(raw.get("zipCode")),
        "latitude": raw.get("latitude"),
        "longitude": raw.get("longitude"),
        "property_type": raw["propertyType"],
        "bedrooms": raw.get("bedrooms"),
        "bathrooms": raw.get("bathrooms"),
        "square_footage": raw.get("squareFootage"),
        "price": raw["price"],
        "days_on_market": raw.get("daysOnMarket"),
        "listed_date": raw.get("listedDate"),
        "status": _text(raw.get("status")) or "Active",
        "listing_office": _text((raw.get("listingOffice") or {}).get("name")),
        "mls_number": _text(raw.get("mlsNumber")),
        "raw": Jsonb(raw),
    }


def clean_all(raw_records):
    """-> (rows, Counter of rejection reasons, duplicate_count).

    Deduplicates on id, keeping the LAST occurrence, because later pages are
    more recent reads and the last copy is the freshest.
    """
    rejected = Counter()
    by_id = {}
    duplicates = 0

    for raw in raw_records:
        reason = reject_reason(raw)
        if reason:
            rejected[reason] += 1
            continue
        row = clean_record(raw)
        if row["id"] in by_id:
            duplicates += 1
        by_id[row["id"]] = row

    rows = list(by_id.values())

    assert len(rows) + sum(rejected.values()) + duplicates == len(raw_records), \
        "rows do not reconcile with what was received"

    return rows, rejected, duplicates


# ---------------------------------------------------------------------------
# Writing

def build_upsert_sql():
    """The upsert, generated from COLUMNS so insert and update cannot drift."""
    cols = ", ".join(COLUMNS)
    placeholders = ", ".join(f"%({c})s" for c in COLUMNS)
    updates = ", ".join(f"{c} = excluded.{c}" for c in UPDATE_COLUMNS)
    return (
        f"insert into public.rental_listings ({cols})\n"
        f"values ({placeholders})\n"
        f"on conflict (id) do update set {updates}, updated_at = now()"
    )


def upsert(conn, rows, batch_size=500):
    """Write rows. Safe to run twice: the primary key makes it an update."""
    sql = build_upsert_sql()
    written = 0
    with conn.cursor() as cur:
        for start in range(0, len(rows), batch_size):
            batch = rows[start:start + batch_size]
            cur.executemany(sql, batch)
            written += len(batch)
    return written


def log_pull(conn, params, requests_made, rows_seen, rows_upserted, notes):
    """One row in rentcast_pulls. The only thing that can explain an old number."""
    with conn.cursor() as cur:
        cur.execute(
            """
            insert into public.rentcast_pulls
                (endpoint, params, requests, rows_seen, rows_upserted, notes)
            values (%s, %s, %s, %s, %s, %s)
            returning pull_id
            """,
            (PATH, Jsonb(params), requests_made, rows_seen, rows_upserted, notes),
        )
        return cur.fetchone()[0]


# ---------------------------------------------------------------------------
# Orchestration

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dry-run", action="store_true",
                        help="fetch and clean, write nothing")
    parser.add_argument("--page-size", type=int, default=PAGE_SIZE)
    args = parser.parse_args()

    db_url = os.environ.get("COVE_LOCAL_DB_URL")
    if not db_url:
        raise SystemExit("COVE_LOCAL_DB_URL is not set. Copy .env.example to .env.")

    key = os.environ.get("RENTCAST_API_KEY") or "demo-key"
    if key == "demo-key":
        print("using the local stand-in (no RENTCAST_API_KEY set)")

    usage = check_budget(PLANNED_REQUESTS)
    print(f"budget: {usage['remaining']} of {usage['limit']} remaining, "
          f"planning {PLANNED_REQUESTS}")

    print("fetching:")
    raw_records, requests_made = fetch_all(key, page_size=args.page_size)

    rows, rejected, duplicates = clean_all(raw_records)

    note_parts = []
    if rejected:
        note_parts.append(", ".join(f"{n} {why}"
                                    for why, n in rejected.most_common()))
    if duplicates:
        note_parts.append(f"{duplicates} duplicate ids, last kept")
    if not note_parts:
        note_parts.append("clean pull")
    notes = "; ".join(note_parts)

    print(f"received {len(raw_records)}, loadable {len(rows)}, "
          f"rejected {sum(rejected.values())}, duplicates {duplicates}")
    print(f"notes: {notes}")

    if args.dry_run:
        print("dry run: nothing written")
        print(json.dumps({
            "requests": requests_made,
            "rows_seen": len(raw_records),
            "rows_upserted": 0,
            "notes": notes,
        }, indent=2))
        return

    with psycopg.connect(db_url) as conn:
        written = upsert(conn, rows)
        pull_id = log_pull(conn, {"limit": args.page_size}, requests_made,
                           len(raw_records), written, notes)
        conn.commit()

    print(f"upserted {written} rows, logged as pull {pull_id}")
    print(f"quota used this run: {api.usage()['used']}")


if __name__ == "__main__":
    main()


# ---------------------------------------------------------------------------
# Notes on the decisions in this file, which are the actual solution.
#
# 2. THE THREE COLUMNS DELIBERATELY EXCLUDED FROM `COLUMNS`
#
#    hood        Assigned editorially by Cove. RentCast has never heard of it.
#                If it were in COLUMNS, clean_record would supply None (because
#                the API sends nothing) and the upsert would write that None
#                over the real tag. EVERY PULL WOULD ERASE ALL 117 (1,201 in
#                production) neighborhood assignments, and the script would
#                report success. Prove it: count(hood) must still be 117 after
#                two runs.
#
#    created_at  Has a database default of now(). A loader that wrote it would
#                reset the "first seen" date on every pull, destroying the only
#                record of how long Cove has known about a home.
#
#    updated_at  Set in the upsert itself with now(), not from the payload. If
#                it came from the API the column would record RentCast's clock,
#                not ours, and "when did we last touch this row" would be
#                unanswerable.
#
#    The general rule: a loader owns the columns its source is authoritative
#    for, and nothing else. Any column maintained by a human, by another
#    system, or derived in the database is not yours to write. Write that list
#    down in the file, because the next person will add a column without
#    thinking about it.
#
#
# 3. WHY THE F-STRING IN build_upsert_sql IS ACCEPTABLE
#
#    The interpolated text is COLUMN NAMES taken from COLUMNS, a constant
#    defined in this file. No value, and nothing from the API, the database or
#    a user, is ever interpolated. The data still travels as %(name)s
#    placeholders, which the driver quotes and types.
#
#    The rule is not "never use an f-string near SQL". It is "never interpolate
#    data". Identifiers you control are fine, and here they are necessary:
#    placeholders cannot stand in for column names.
#
#    The moment COLUMNS came from anywhere outside this file, this would be an
#    injection hole and would need psycopg.sql.Identifier instead.
#
#
# 6. THE THREE NUMBERS THAT PROVE IDEMPOTENCY
#
#    count(*) from rental_listings    unchanged at 400
#        The upsert UPDATED 232 existing rows instead of inserting. The fixture
#        ids (RC-00001 to RC-00250) already exist in the sandbox, so there is
#        nothing to insert. This is the no-duplicates proof.
#
#    count(hood) from rental_listings unchanged at 117
#        hood is not in COLUMNS, so the editorial tags survived. This is the
#        "the loader stays in its lane" proof.
#
#    count(*) from rentcast_pulls     up by exactly 1 per run
#        Every run is recorded, including one that changed no listing data,
#        because every run cost 3 requests of the monthly 50. This is the
#        "nothing is invisible" proof.
#
#    Note the deliberate asymmetry: the listings table is STATE and must not
#    grow on a repeat run. The pull log is a LOG and must grow, every time.
#    Confusing those two is how pull logs end up useless.
#
#
# 9. THE THREE BREAKAGES
#
#    a) hood in COLUMNS -> select count(hood) returns 0. 117 editorial
#       assignments gone, exit code 0, "upserted 232 rows" printed. The most
#       expensive one-word mistake available in this file. Recover by re-running
#       cove/sql/01-seed.sql.
#
#    b) No conn.commit() -> the script prints "upserted 232 rows, logged as
#       pull N" and the table is untouched. psycopg rolls back when the
#       connection closes. No error, no warning, nothing in the output to
#       suggest anything is wrong. Twenty minutes of anyone first week.
#
#    c) No reject_reason -> psycopg.errors.CheckViolation on the first Condo
#       ("violates check constraint rental_listings_property_type_check"), and
#       because the whole load is one transaction, ZERO of the 250 rows are
#       written. Not 240, zero. That is the entire argument for filtering in
#       Python: it turns a total batch failure into a counted line in a report.
#
#
# 10. THE HANDOVER NOTE
#
#    load_listings.py pulls long-term rental listings and upserts them into
#    public.rental_listings.
#
#    RUN IT
#        python cove/scripts/load_listings.py --dry-run     # always first
#        python cove/scripts/load_listings.py
#    Needs COVE_LOCAL_DB_URL in .env. RENTCAST_API_KEY is optional: without it
#    the script uses the local stand-in in cove/scripts/fake_rentcast.py, which
#    returns 250 recorded records and needs no network.
#
#    WHAT IT OWNS
#        The 18 columns in COLUMNS. It refreshes all of them except id on every
#        run.
#
#    WHAT IT DOES NOT OWN
#        hood, which is editorial and must never be written here.
#        created_at, which is the database default.
#        updated_at, which it sets with now(), not from the payload.
#
#    COST
#        3 requests at page size 100 for 250 records. Production is about 16 at
#        page size 500 for 7,199. The plan allows roughly 50 a month, so about
#        3 full pulls. The script refuses to start if fewer than 6 requests
#        remain, and a hard guard stops any paging loop at 6 requests so a bug
#        cannot spend the month.
#
#    RUNNING IT TWICE
#        Safe. The upsert conflicts on the primary key, so a repeat run updates
#        the same rows rather than inserting. Row count and hood count are
#        unchanged. rentcast_pulls gains one row per run, deliberately, because
#        each run costs quota.
#
#    THE THREE THINGS THAT WOULD BREAK IT
#        1. Adding hood (or any editorial column) to COLUMNS. Silent data loss.
#        2. Removing the reject_reason filter. One condo aborts the whole
#           transaction and loads nothing.
#        3. Raising MAX_ATTEMPTS or PLANNED_REQUESTS without doing the quota
#           arithmetic. The guards are the only thing between a retry bug and a
#           month with no data refresh.
