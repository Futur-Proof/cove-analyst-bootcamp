# Week 3: Python and APIs

5 lessons, 3 hours each. Enough Python to be useful, and the full path from a third-party API to a row
in the database.

| Day | Lesson | What it covers |
| --- | --- | --- |
| 1 | [Python for people who know Excel](lessons/day-01-python-fundamentals.md) | Variables, types, `None`, indentation as syntax, f-strings, counting from 0, floats and money, paths |
| 2 | [Lists, dicts, loops and functions](lessons/day-02-data-structures-and-functions.md) | Lists, dicts, comprehensions, `Counter`, sets, functions, `try`/`except`, the mutable default trap |
| 3 | [APIs, status codes and pagination](lessons/day-03-apis-and-pagination.md) | HTTP, headers, keys, the codes that matter, paging, retries, backoff, quota arithmetic |
| 4 | [pandas, and when it is the wrong tool](lessons/day-04-pandas-and-reshaping.md) | DataFrames, `json_normalize`, `groupby`, `merge`, `melt`, and the "if 2 people need it, use SQL" rule |
| 5 | [The loader](lessons/day-05-the-loader.md) | Writing to Postgres, `on conflict do update`, idempotency, the pull log, secrets |

**Deliverable:** a loader that pulls a paged API and upserts it into Postgres, safe to run twice with
no duplicates, writing a row to the pull log with how much quota it burned.

## No API key and no network needed

`cove/scripts/fake_rentcast.py` is a local stand-in for the RentCast API. It behaves like the real
thing in every way the lessons need:

- pages with `limit` and `offset`, and a short page means you are done
- returns real status codes, including 401, 404, 400 and 429
- counts your requests against a 50 request monthly quota, and `api.usage()` shows it
- `api.reset(force_429_every=3)` makes every 3rd request rate-limit, so you can actually test retries
- its 250 recorded records carry the same potholes as real data

**Read that file.** It is 120 lines and it will teach you as much about how APIs behave as the lessons
do.

## The potholes in the recorded data, on purpose

| Problem | Count of 250 | Teaches |
| --- | --- | --- |
| `bedrooms: null` | 22 | `None + 1` is a `TypeError`, and never fabricate a 0 |
| `squareFootage` **absent entirely** | 14 | `KeyError` versus a null value. Different facts |
| `propertyType: "Condo"` | 10 | The database's check constraint. Filter or the batch aborts |
| `price: null` | 8 | `not null` exists for a reason |
| `listingOffice: null` | 8 | `'NoneType' object is not subscriptable`, the dangerous one |
| A zip code padded with spaces | 6 | `.strip()`, and 2 values that look identical and never match |

## Scope, stated deliberately

**In:** call an API, page it, reshape the result, upsert it, handle the errors that actually happen,
keep the key out of the browser.

**Out:** classes, decorators, async, type generics, packaging, web frameworks. You can have a whole
analytics career without them, and chasing them now costs SQL practice you cannot afford to lose.

## Before you start

- [ ] `Python: Create Environment` run, and `cove/scripts/check_setup.py` prints `setup complete`
- [ ] [Excel to Python](../docs/04-excel-to-python.md) read
- [ ] `COVE_LOCAL_DB_URL` in your `.env` for day 5

## Friday

- [ ] All 5 cards in **Done**
- [ ] 15 log entries read back
- [ ] From memory: explain why the loader can be run twice safely, and what would happen if `hood` were
      in `COLUMNS`
- [ ] The [week 3 exit check](../docs/09-assessment.md#week-3-python-and-apis): 45 minutes
