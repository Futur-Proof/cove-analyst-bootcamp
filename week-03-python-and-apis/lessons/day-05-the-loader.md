# Week 3, Day 5: The loader

**3 hours.** Everything from this week in one script, built to a standard you would let run on a
schedule.

---

## 0:00 to 0:10, Why this matters at Cove

This is the script the database depends on. If it is wrong, every number you produced in weeks 1 and
2 is wrong, and nobody will know.

Four specific disasters it has to be incapable of:

1. **Duplicating listings.** 7,199 becomes 14,398, every count doubles, and the fix involves deciding
   which copy to delete.
2. **Erasing the editorial neighborhood tags.** Somebody at Cove assigned 1,201 homes to 11
   neighborhoods by hand. One careless column in an upsert sets `hood` to NULL on all of them, every
   pull, and the `/neighborhood` page goes blank.
3. **Aborting the whole batch because 10 records were condos.** One failed insert inside a
   transaction rolls back all 7,199.
4. **Spending the monthly quota.** 50 requests. A retry loop with a bug spends them in under a
   minute, and then nobody can refresh listings until the 1st.

By the end of today you will have written a loader that cannot do any of those, and you will have
**proved** it by running it twice and checking the counts.

---

## 0:10 to 1:00, Concepts

### Writing to Postgres from Python

```python
import os
import psycopg

with psycopg.connect(os.environ["COVE_LOCAL_DB_URL"]) as conn:
    with conn.cursor() as cur:
        cur.execute("select count(*) from rental_listings")
        print(cur.fetchone()[0])
    conn.commit()
```

- `psycopg.connect(url)` opens a connection. The `with` closes it, even on an error.
- A **cursor** runs statements and holds results.
- `cur.fetchone()` returns one row as a tuple. `fetchall()` returns a list.
- **`conn.commit()` is required for writes.** Without it, psycopg rolls back when the connection
  closes and your inserts vanish with no error.

**Gotcha 1: no commit means no data, and no complaint.** The script prints "upserted 232 rows", exits
0, and the table is unchanged. This is the most frustrating 20 minutes in anyone's first week with a
database driver.

### Parameters, and the one rule you must never break

```python
# NEVER. Not once, not for an internal script, not "just this time".
cur.execute(f"select * from rental_listings where city = '{city}'")

# Always.
cur.execute("select * from rental_listings where city = %s", (city,))
```

**Gotcha 2: building SQL with an f-string is SQL injection**, and it is not only a security problem.
A city called `O'Brien` breaks the query outright, because the apostrophe ends the string literal.
Even with data you trust, string formatting is wrong.

Two placeholder styles:

```python
cur.execute("... where city = %s and price < %s", (city, 4000))                 # positional
cur.execute("... where city = %(city)s", {"city": "Kendall"})                   # named
```

**Named placeholders with a dict are what a loader wants**, because your `clean_record()` already
returns a dict keyed by column name, so it maps straight onto `%(id)s`, `%(price)s` and the rest.

**Gotcha 3: a single-element tuple needs the trailing comma.** `(city)` is just `city` in brackets.
`(city,)` is a tuple. Leave it out and you get
`TypeError: not all arguments converted during string formatting`.

**Gotcha 4: the placeholder is always `%s`, whatever the type.** Not `'%s'` with quotes, and not
`%d` for a number. The driver handles quoting and types. Adding quotes yourself produces the string
`"%s"` in the database.

### `jsonb`, dates and types

```python
from psycopg.types.json import Jsonb

row["raw"] = Jsonb(raw_record)       # a dict -> a jsonb column
```

**Gotcha 5: a plain dict passed to a `jsonb` column fails** with
`ProgrammingError: cannot adapt type 'dict'`. Wrap it in `Jsonb`.

Dates are easier than you expect: psycopg converts a Python `date` to a Postgres `date` and back
automatically. A **string** like `"2026-11-28"` also works, because Postgres parses it. A string like
`"28/11/2026"` does not, and the error is a confusing one about input syntax.

### `executemany`, and why batching matters

```python
sql = "insert into rental_listings (...) values (%(id)s, %(price)s, ...)"
cur.executemany(sql, rows)           # rows is a list of dicts
```

One call, many rows. The alternative, a Python loop calling `execute` per row, means one network round
trip per row: on 7,199 rows that is 7,199 round trips and it is noticeably slow even on localhost.

For very large loads there is `COPY`, which is an order of magnitude faster again. It cannot do an
upsert, so the pattern is: `COPY` into a temporary table, then one `insert ... select ... on conflict`
from it. At Cove's 7,199 rows, `executemany` in batches of 500 is plenty, and the simpler code is
worth more than the speed.

### The upsert, generated rather than typed

Week 2 day 5 taught you `on conflict do update`. Here is the part that lesson warned about:

> **Gotcha: `do update set` only updates the columns you list.** A loader that forgets a column keeps
> a stale value forever, with no error.

The fix is to never type the 2 lists separately:

```python
COLUMNS = ["id", "formatted_address", "city", ..., "raw"]
UPDATE_COLUMNS = [c for c in COLUMNS if c != "id"]

def build_upsert_sql():
    cols = ", ".join(COLUMNS)
    placeholders = ", ".join(f"%({c})s" for c in COLUMNS)
    updates = ", ".join(f"{c} = excluded.{c}" for c in UPDATE_COLUMNS)
    return (
        f"insert into public.rental_listings ({cols})\n"
        f"values ({placeholders})\n"
        f"on conflict (id) do update set {updates}, updated_at = now()"
    )
```

Now the insert list and the update list are derived from **one** list, so they cannot drift apart. Add
a column to `COLUMNS` and both halves update.

**Note this is the one acceptable use of an f-string in SQL**: the interpolated values are **column
names from a constant in your own code**, never data. The data still travels as `%(name)s`
placeholders. If `COLUMNS` ever came from user input, this would be an injection hole.

### The column a loader must not own

```python
COLUMNS = [..., "status", "listing_office", "mls_number", "raw"]
# NOTE: no "hood"
```

`hood` is assigned editorially by Cove. RentCast knows nothing about it. If `hood` were in `COLUMNS`,
`clean_record` would set it to `None` (since the API never sends it), and the upsert would write that
`None` over the real tag. **Every pull would erase all 1,201 neighborhood assignments.**

The script would report success. The `/neighborhood` page would go blank. Nobody would connect the 2
events, because the loader "worked".

**Gotcha 6: decide explicitly which columns a loader owns, and write the list down.** Any column
maintained by a human, by another system, or derived in the database is not yours to write. For Cove
that is `hood`, and `created_at`, which has a default and must never be overwritten on an update.

**Today's proof:** after you run your loader twice,
`select count(hood) from rental_listings` must still be **117**. If it is 0, you put `hood` in the
list.

### Transactions

```python
with psycopg.connect(url) as conn:       # a transaction begins
    upsert(conn, rows)
    log_pull(conn, ...)
    conn.commit()                        # both, or neither
```

Everything between the connection opening and `commit()` is one transaction. Either all of it happens
or none of it does.

That is exactly what you want here: it is impossible to end up with the listings written and no pull
log, or a pull log claiming rows that were not written.

**Gotcha 7: one failed insert in a transaction aborts the whole transaction.** Not just that
statement. Everything after it fails with
`InFailedSqlTransaction: current transaction is aborted, commands ignored until end of transaction
block`.

**This is the real reason `reject_reason` exists.** Without it, 10 condos would abort the batch and
load **0** of 7,199 rows. Filtering in Python turns a total failure into a line in a report.

### Idempotency, and how to prove it

A job is **idempotent** when running it twice has the same effect as running it once. It is the single
most valuable property a data job can have, because it means a timeout, a retry or an accidental
double-click is harmless.

The upsert gives you it. **Proving it is the exercise:**

```sql
-- before
select count(*) from rental_listings;                 -- 400
select count(hood) from rental_listings;              -- 117
select max(updated_at) from rental_listings;
```

Run the loader. Run it again. Then:

```sql
select count(*) from rental_listings;                 -- 400, unchanged
select count(hood) from rental_listings;              -- 117, unchanged
select count(*) from rentcast_pulls;                  -- 2 more than before
```

Three assertions, and each one proves a different thing:

| Check | Proves |
| --- | --- |
| Row count unchanged | The upsert updated rather than inserted. No duplicates |
| `count(hood)` unchanged | The loader does not own `hood`, and did not erase it |
| Pull log grew by 1 per run | Every run is recorded, even when it changed nothing |

That last one is deliberate: **the pull log is a log, not a state table.** 2 identical runs should
produce 2 rows, because they cost 2 lots of quota and you need to see that.

### Logging the pull

```python
def log_pull(conn, params, requests_made, rows_seen, rows_upserted, notes):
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
```

`returning pull_id` makes the insert hand back the generated key, which saves a second query.

**The fields that matter and why:**

| Field | Answers |
| --- | --- |
| `requests` | What this pull cost of the 50 |
| `rows_seen` | What the API offered |
| `rows_upserted` | What we kept |
| The gap between those 2 | **The thing nobody can see any other way** |
| `notes` | *Why* there is a gap, named |
| `params` | What was asked for, so the pull can be reproduced |

`notes` saying `"10 property type Condo, 8 no price"` is the difference between a log and a
decoration. "Success" tells you nothing you could not have assumed.

### `--dry-run`, which is not optional

```python
parser.add_argument("--dry-run", action="store_true",
                    help="fetch and clean, write nothing")
```

Fetch, clean, count, print, write nothing. Run this first, every time, before any real run against
anything you care about.

It costs the same quota as a real run (the fetch is the expensive part), and it tells you what the
write would do before it does it. On a production database that distinction has saved more data than
any backup.

### Secrets

```python
db_url = os.environ.get("COVE_LOCAL_DB_URL")
if not db_url:
    raise SystemExit("COVE_LOCAL_DB_URL is not set. Copy .env.example to .env.")
```

- Read from the environment, never hardcode.
- **Fail loudly and early** when a variable is missing. A loader that falls back to a default
  connection string will one day write to the wrong database.
- A connection string contains a password. So it never goes in a commit, a log line, an error message,
  or a screenshot. **Never `print(db_url)`**, not even while debugging, because that line gets
  committed.

**Gotcha 8: `.gitignore` only protects files you have not already committed.** If `.env` is in the
history, the password is leaked and must be rotated, not deleted.

### Structuring a script you would hand to someone

```python
def check_budget(planned):   ...
def get_with_retry(...):     ...
def fetch_all(...):          ...
def reject_reason(raw):      ...
def clean_record(raw):       ...
def clean_all(records):      ...
def build_upsert_sql():      ...
def upsert(conn, rows):      ...
def log_pull(conn, ...):     ...

def main():
    # orchestration only. No logic.
    ...

if __name__ == "__main__":
    main()
```

Three properties worth copying:

1. **One function, one job.** `clean_record` does not call the API. `upsert` does not clean. Each one
   can be tested on its own, which means each one actually gets tested.
2. **`main()` is orchestration only.** Reading it tells you what the script does, in order, with no
   detail. That is the documentation nobody has to write.
3. **`if __name__ == "__main__":`** means the file can be imported (to reuse `clean_record` from a
   notebook, or from a test) without running the whole pull. Without it, importing the module fires
   the API.

> **Finish the "How a request becomes a row" artifact today.** Everything on it is now built. Four
> lanes, solid arrows, the secret key stopping at your laptop, the publishable key reaching the
> browser, and the pull log hanging off the write step. Then add one line under it: what happens when
> the job is run twice. That sentence is the thing to be able to say in an interview.

---

## 1:00 to 1:45, Walk through

The reference implementation is at `cove/scripts/load_listings.py`. **Do not read it yet.** Work
through this, write your own, then compare.

Set `COVE_LOCAL_DB_URL` in your `.env`. Then, in Supabase or `psql`, record your starting point:

```sql
select count(*) as listings from rental_listings;         -- 400
select count(hood) as tagged from rental_listings;        -- 117
select count(*) as pulls from rentcast_pulls;             -- 3
```

Now build it up, running after each step.

```python
"""Week 3 day 5 walk through: building the loader one piece at a time."""

import json
import os
import pathlib
import sys
from collections import Counter

import psycopg
from psycopg.types.json import Jsonb

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "cove" / "scripts"))
import fake_rentcast as api

PATH = "/v1/listings/rental/long-term"
DB_URL = os.environ["COVE_LOCAL_DB_URL"]

# 1. Can you even connect? Answer this before writing anything else.
with psycopg.connect(DB_URL) as conn:
    with conn.cursor() as cur:
        cur.execute("select count(*) from rental_listings")
        print("listings before:", cur.fetchone()[0])          # 400
        cur.execute("select count(hood) from rental_listings")
        print("tagged before:", cur.fetchone()[0])            # 117

# 2. Parameters, and the f-string you must never write
with psycopg.connect(DB_URL) as conn:
    with conn.cursor() as cur:
        cur.execute("select count(*) from rental_listings where city = %s",
                    ("Hialeah",))
        print("Hialeah:", cur.fetchone()[0])

        # Break gotcha 3 on purpose. Note the error.
        try:
            cur.execute("select count(*) from rental_listings where city = %s",
                        ("Hialeah"))        # no comma: not a tuple
        except TypeError as e:
            print("TypeError:", e)

# 3. The columns the loader owns. Write this list deliberately.
COLUMNS = [
    "id", "formatted_address", "city", "state", "zip_code",
    "latitude", "longitude", "property_type", "bedrooms", "bathrooms",
    "square_footage", "price", "days_on_market", "listed_date",
    "status", "listing_office", "mls_number", "raw",
]
UPDATE_COLUMNS = [c for c in COLUMNS if c != "id"]

print("hood in COLUMNS?", "hood" in COLUMNS)      # False. On purpose.
# RentCast does not know about hood. If it were in this list, clean_record
# would set it to None and every pull would erase 117 editorial tags.

# 4. Generate the SQL, so insert and update cannot drift apart
def build_upsert_sql():
    cols = ", ".join(COLUMNS)
    placeholders = ", ".join(f"%({c})s" for c in COLUMNS)
    updates = ", ".join(f"{c} = excluded.{c}" for c in UPDATE_COLUMNS)
    return (
        f"insert into public.rental_listings ({cols})\n"
        f"values ({placeholders})\n"
        f"on conflict (id) do update set {updates}, updated_at = now()"
    )

print(build_upsert_sql())
# Read it. 18 columns in, 17 refreshed, id as the conflict key, updated_at set
# by now() rather than by the payload.

# 5. Reuse this week's functions
VALID = ("House", "Townhome", "Villa")

def reject_reason(raw):
    if not raw.get("id"):
        return "no id"
    if raw.get("price") is None:
        return "no price"
    if raw["price"] <= 0:
        return "price not positive"
    if raw.get("propertyType") not in VALID:
        return f"property type {raw.get('propertyType')}"
    return None

def _text(v):
    if v is None:
        return None
    return str(v).strip() or None

def clean_record(raw):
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
        "raw": Jsonb(raw),       # gotcha 5: a plain dict would fail
    }

# 6. Fetch and clean
api.reset()
headers = {"X-Api-Key": "demo-key"}
raw_records, offset, made = [], 0, 0
while True:
    if made >= 6:
        raise SystemExit("budget guard")
    r = api.get(PATH, params={"limit": 100, "offset": offset}, headers=headers)
    made += 1
    if r.status_code != 200:
        raise SystemExit(f"HTTP {r.status_code}")
    page = r.json()
    raw_records.extend(page)
    if len(page) < 100:
        break
    offset += 100

print(f"fetched {len(raw_records)} in {made} requests")   # 250 in 3

rejected = Counter()
by_id = {}
for raw in raw_records:
    reason = reject_reason(raw)
    if reason:
        rejected[reason] += 1
        continue
    row = clean_record(raw)
    by_id[row["id"]] = row          # last one wins, dedup for free

rows = list(by_id.values())
print(f"{len(rows)} loadable, {sum(rejected.values())} rejected: {dict(rejected)}")
# 232 loadable, 18 rejected: {'property type Condo': 10, 'no price': 8}

assert len(rows) + sum(rejected.values()) == len(raw_records), "does not reconcile"

# 7. Write it, with the log, in one transaction
sql = build_upsert_sql()
notes = ", ".join(f"{n} {why}" for why, n in rejected.most_common())

with psycopg.connect(DB_URL) as conn:
    with conn.cursor() as cur:
        cur.executemany(sql, rows)
        cur.execute(
            """
            insert into public.rentcast_pulls
                (endpoint, params, requests, rows_seen, rows_upserted, notes)
            values (%s, %s, %s, %s, %s, %s)
            returning pull_id
            """,
            (PATH, Jsonb({"limit": 100}), made, len(raw_records), len(rows), notes),
        )
        pull_id = cur.fetchone()[0]
    conn.commit()              # GOTCHA 1. Comment this out once and watch.

print(f"upserted {len(rows)} rows, pull {pull_id}")

# 8. Prove it. Three checks, three different properties.
with psycopg.connect(DB_URL) as conn:
    with conn.cursor() as cur:
        cur.execute("select count(*) from rental_listings")
        print("listings after:", cur.fetchone()[0])        # 400, UNCHANGED
        cur.execute("select count(hood) from rental_listings")
        print("tagged after:", cur.fetchone()[0])          # 117, UNCHANGED
        cur.execute("select count(*) from rentcast_pulls")
        print("pulls:", cur.fetchone()[0])                 # 1 more than before

# 400 unchanged: the upsert UPDATED 232 existing rows rather than inserting.
#   The fixture ids are RC-00001 to RC-00250, which already exist in the
#   sandbox, so there is nothing to insert. No duplicates.
# 117 unchanged: hood was not in COLUMNS, so the editorial tags survived.
# pulls +1: every run is recorded, including one that changed nothing.

# 9. Now run steps 6, 7 and 8 again, unchanged.
#    Expect: 400 listings, 117 tagged, pulls +1 again.
#    That is idempotency, demonstrated rather than claimed.

# 10. Break it on purpose, then put it back.
#     a) Add "hood" to COLUMNS and add "hood": None to clean_record.
#        Run it. Then: select count(hood) from rental_listings;  -> 0
#        You just erased every editorial neighborhood tag, and the script said
#        it succeeded. Restore the sandbox with 01-seed.sql.
#
#     b) Comment out conn.commit(). Run it. The script prints success and the
#        data is unchanged. Gotcha 1, in the wild.
#
#     c) Remove reject_reason and load all 250 records.
#        -> CheckViolation on the first Condo, and because it is one
#           transaction, ZERO of the 250 are written. That is why the filter
#           exists.
```

---

## 1:45 to 2:40, Your turn

`week-03-python-and-apis/exercises/day-05.py`. Write the loader yourself. The reference is
`cove/scripts/load_listings.py` and you open it at 2:40, not before.

1. Connect, and print the 3 starting numbers: listings, tagged, pulls. **400, 117, 3.**
2. Write `COLUMNS` and `UPDATE_COLUMNS`. In a comment, name every column you deliberately excluded and
   say why for each. **There are 3.**
3. Write `build_upsert_sql()` generating the statement from `COLUMNS`. Print it and read it. In a
   comment, explain why the f-string here is acceptable when an f-string around a value never is.
4. Write `reject_reason`, `clean_record` and `clean_all`. `clean_all` returns
   `(rows, Counter, duplicate_count)` and asserts that they reconcile. **232 / 18 / 0.**
5. Write `upsert(conn, rows)` using `executemany` in batches. Return the number written.
6. Write `log_pull(...)` returning the new `pull_id` with `returning`.
7. Write `main()` with a `--dry-run` flag. Orchestration only, no logic. Run the dry run first.
8. Run it for real, then run it again. Report all 3 numbers after each run. **Expected: 400 and 117
   both unchanged, pulls up by 1 each time.**
9. **Break it 3 ways, then fix each.** Record what happened for each:
   a. Add `hood` to `COLUMNS` with a `None` value. What does `count(hood)` become? Restore from
      `01-seed.sql`.
   b. Remove `conn.commit()`. What does the script report, and what is in the table?
   c. Remove the `reject_reason` filter and load all 250. What error, and how many rows were written?
10. **The deliverable.** In a comment at the end of your file, write the handover note for the next
    analyst: what the script does, how to run it, what it owns and does not own, what it costs in
    quota, what happens if it is run twice, and the 3 things that would break it. Under 300 words.

---

## 2:40 to 2:55, Check yourself

`solutions/day-05.py`, and `cove/scripts/load_listings.py` for the full version with retries and a CLI.

### Common mistakes

| What you did | What you saw | Why |
| --- | --- | --- |
| Forgot `conn.commit()` | "Success", and an unchanged table | psycopg rolls back on close. No error |
| Built SQL with an f-string around a value | Worked, until a name had an apostrophe | SQL injection. Use `%s` placeholders |
| `("Hialeah")` instead of `("Hialeah",)` | `TypeError: not all arguments converted` | One element needs a trailing comma |
| `'%s'` with quotes | The literal string `%s` in the database | The driver adds quoting |
| Passed a dict to a `jsonb` column | `ProgrammingError: cannot adapt type 'dict'` | Wrap it in `Jsonb` |
| Put `hood` in `COLUMNS` | `count(hood)` became 0 | The loader erased 117 editorial tags, silently |
| Typed the insert and update lists separately | A column froze at its original value | Derive both from one list |
| Loaded without `reject_reason` | `CheckViolation`, and 0 of 250 rows written | One failure aborts the transaction |
| A `for` loop of `execute` calls | Noticeably slow | One round trip per row. Use `executemany` |
| No `--dry-run` | Found out what it would do by doing it | Always a dry run first |
| `print(db_url)` while debugging | A password in the terminal, and then in a commit | Never print a connection string |
| Hardcoded the connection string | One day it pointed at the wrong database | Read it from the environment, fail loudly if absent |
| Logged only "success" | Nobody could see 18 records were dropped | Log rows seen, rows written, and why they differ |

### Gotcha review

1. What happens if you forget `conn.commit()`, and how would you notice?
2. Why is `cur.execute(f"... where city = '{city}'")` wrong even with trusted data?
3. Which 3 columns does the Cove loader deliberately not own, and what breaks if it does?
4. Why generate the upsert SQL instead of typing it?
5. Why does `reject_reason` exist, given the database would reject those rows anyway?
6. What are the 3 numbers that prove idempotency, and what does each one prove?
7. Why should 2 identical runs produce 2 rows in `rentcast_pulls`?
8. What is the one acceptable use of an f-string in SQL?

---

## 2:55 to 3:00, Done when

- [ ] All 10 exercises done, including all 3 deliberate breakages
- [ ] My loader runs twice with 400 listings and 117 tags unchanged
- [ ] My `rentcast_pulls` row names every rejection reason
- [ ] `hood` is not in my `COLUMNS`, and I can say why in one sentence
- [ ] The handover note is written, under 300 words
- [ ] The "How a request becomes a row" artifact is finished, with both keys marked
- [ ] `Confidence` and `Actual` set on the card
- [ ] 3 lines in `my-answers/log.md`

**Week 3 review, 20 minutes:**

- [ ] All 5 cards in **Done**
- [ ] Filter the board for `Confidence: Shaky`
- [ ] Read your 15 log entries back. Write a paragraph on what changed
- [ ] From memory: explain to an imaginary colleague why the loader can be run twice safely, and what
      would happen if `hood` were in `COLUMNS`. If you can do that without notes, week 3 worked.

### Next week

You ship. A spec, a phased build, a responsive page, metadata search engines can read, and proof in
Search Console that Google can see it.
